"""Handle messages only after Telegram identity and private chat checks."""
import re

from ledger import (AMOUNT, SIGNS, amount, category_for, budget_line, clean, describe, export_csv,
                    money, parse_date, parse_entries, rows, summary, totals)
from report import report

KEYS = [["📆 اليوم","📊 الشهر","🗓 السنة"],["🧾 آخر العمليات","🎯 الميزانية"],["📥 تصدير","📖 مساعدة"]]
HELP = """هلا بيك بفلوسي 👋
دز مصاريفك بالدينار العراقي، وأنا أجمعها إلك بتوقيت بغداد.

للمصروف دز ‎-5000
للدخل دز ‎+5000
راح أسألك عن السبب. دز السبب حتى أسجّل المبلغ أو اكتب «إلغاء».
إذا دزّيت السبب ويه المبلغ مثل ‎-5000 غداء أسجّله مباشرة.
اكتب «رصيد» حتى تشوف صافي السنة.

وإذا تحب تضيف تفاصيل
• صرفت ٥ آلاف غداء و٣ آلاف تكسي
• بنزين ٢٥٠٠٠
• أمس ٢٠٠٠ چاي
• 2027-01-05 قهوة ٣٠٠٠
• دخل ٩٠٠ ألف راتب

🎯 اكتب «ميزانية ٦٠٠ ألف» للشهر الحالي أو «ميزانية 2027-01 600000» لشهر محدد. استعمل صفر لإلغاء الحد.

📊 اكتب «يوم 2027-01-05» أو «شهر 2027-01» أو «سنة 2027».
«تصدير 2027» ينطيك ملف للجداول وتقرير تفتحه بالمتصفح.

↩️ اكتب «تراجع» لإلغاء آخر رسالة مصاريف أو دخل بكل عملياتها. «حذف 12» يلغي العملية رقم 12 وحدها. «استرجاع 12» يرجعها.
لتصحيح مبلغ الغِ العملية وسجّلها من جديد. تعديل رسالة تليغرام ما يغيّر السجل."""
ALIASES = dict(zip(sum(KEYS, []), ["اليوم","الشهر","السنة","السجل","ميزانية","تصدير","مساعدة"]))
ALIASES.update({"/today":"اليوم","/month":"شهر","/year":"سنة","/budget":"ميزانية","/export":"تصدير",
                "/recent":"السجل","/undo":"تراجع","/delete":"حذف","/restore":"استرجاع","/day":"يوم"})

def handle(db, message_id, text, today):
    """Return response text and optional files. Save mutations and receipt atomically."""
    with db:
        previous = db.execute("SELECT response FROM processed WHERE message=?", (message_id,)).fetchone()
        if previous:
            return previous[0], []
        try:
            result = process(db, message_id, text, today)
        except ValueError as e:
            return str(e), []
        if isinstance(result, tuple):
            return result
        db.execute("INSERT INTO processed VALUES(?,?)", (message_id, result))
        return result, []

def ask_reason(value):
    question = "🟢 شنو سبب الإيداع؟" if value > 0 else "🔴 شنو سبب الصرف؟"
    return f"{question}\nالمبلغ {money(abs(value))}\nدز السبب أو اكتب «إلغاء»."

def process(db, message_id, text, today):
    s = clean(text)
    cmd, _, arg = ALIASES.get(s, s).partition(" ")
    cmd = ALIASES.get(cmd, cmd)
    year, month = str(today.year), today.isoformat()[:7]
    if cmd in ("/start", "/help", "مساعدة"):
        return HELP, []
    if cmd in ("رصيد","رصيدي","/balance"):
        return balance(db,year), []
    if cmd in ("يوم","اليوم"):
        period = parse_date(arg, today).isoformat() if arg else today.isoformat()
        return summary(db,period), []
    if cmd in ("شهر","الشهر"):
        period = arg or month
        check_month(period)
        return summary(db,period), []
    if cmd in ("سنة","السنة","السنه","تصدير"):
        period = arg or year
        if not re.fullmatch(r"[1-9][0-9]{3}",period):
            raise ValueError("اكتب السنة بأربع أرقام مثل 2027.")
        if cmd != "تصدير":
            return summary(db,period), []
        items = rows(db,period)
        if not items:
            return f"ما عندك عمليات بسنة {period}.", []
        return f"📥 سجل سنة {period} · {len(items)} عملية. احتفظ بالملفين بمكان خاص.", [
            (f"Floosi-{period}.csv", export_csv(items)), (f"Floosi-{period}.html", report(db,period))]
    if cmd == "السجل":
        recent = db.execute("SELECT * FROM entries WHERE removed=0 ORDER BY id DESC LIMIT 12").fetchall()
        return ("🧾 آخر العمليات المسجّلة\n" + "\n".join(f"{r['day']}  {describe(r)}" for r in recent)
                if recent else "بعدك ما سجّلت عمليات."), []
    if cmd == "ميزانية":
        if not arg:
            return summary(db,month)+"\n\nاكتب «ميزانية ٦٠٠ ألف» حتى تحدد سقف الشهر، أو «ميزانية 0» لإلغائه.", []
        if re.match(r"^\d{4}-",arg):
            month, _, arg = arg.partition(" ")
            check_month(month)
        m = AMOUNT.fullmatch(arg)
        if not m:
            raise ValueError("مثال للميزانية «ميزانية ٦٠٠ ألف».")
        cap = 0 if arg=="0" else amount(m)
        db.execute("INSERT OR REPLACE INTO budgets VALUES(?,?)", (month,cap))
        if not cap:
            return f"لغيت ميزانية {month}."
        return f"🎯 ميزانية {month} صارت {money(cap)}." + budget_line(db,month,totals(rows(db,month))[0])
    pending = db.execute("SELECT day,signed_amount FROM pending WHERE slot=1").fetchone()
    if s in ("إلغاء","الغاء","إلغاء العملية","/cancel") or (pending and cmd=="تراجع" and not arg):
        if not pending:
            return "ما عندك مبلغ بانتظار السبب.", []
        db.execute("DELETE FROM pending WHERE slot=1")
        return "ألغيت الطلب. الرصيد ما تغيّر."
    if cmd in ("حذف","استرجاع","تراجع"):
        if cmd == "تراجع":
            if arg:
                raise ValueError("اكتب «تراجع» وحدها أو «حذف 12» لعملية معينة.")
            records = db.execute("""SELECT * FROM entries WHERE removed=0 AND batch=(
                SELECT batch FROM entries WHERE removed=0 ORDER BY id DESC LIMIT 1)""").fetchall()
        else:
            if not re.fullmatch(r"#?[0-9]{1,16}",arg):
                raise ValueError(f"اكتب رقم العملية مثل «{cmd} 12».")
            records = db.execute("SELECT * FROM entries WHERE id=? AND removed=?", (int(arg.strip("#")),int(cmd=="استرجاع"))).fetchall()
        if not records:
            return "ما لكيت عملية تنطبق عليها هالخطوة.", []
        db.executemany("UPDATE entries SET removed=? WHERE id=?", [(int(cmd!="استرجاع"),r["id"]) for r in records])
        return ("رجّعت للسجل" if cmd=="استرجاع" else "لغيت من السجل") + "\n" + "\n".join(map(describe,records))
    if cmd.startswith("/"):
        return HELP, []
    if pending:
        value = pending["signed_amount"]
        note = s.translate(SIGNS).strip()
        if not note or not note[0].isalpha() or len(note)>70 or re.search(r"[+-]\s*\d",note):
            return "ما سجّلت شي جديد. بعدني أنتظر سبب المبلغ السابق.\n"+ask_reason(value), []
        entries = [(pending["day"], "دخل" if value>0 else category_for(note), note, abs(value))]
        db.execute("DELETE FROM pending WHERE slot=1")
    else:
        entries = parse_entries(text,today)
        if entries[0][2] is None:
            day, category, _, value = entries[0]
            if category!="دخل":
                value = -value
            db.execute("INSERT INTO pending VALUES(1,?,?)", (day,value))
            return ask_reason(value)
    day = entries[0][0]
    lines = ["✅ تسجّل بتاريخ " + day]
    for entry in entries:
        cur = db.execute("INSERT INTO entries(batch,day,category,note,amount) VALUES(?,?,?,?,?)", (message_id,*entry))
        verb = "حصلت" if entry[1]=="دخل" else "صرفت"
        detail = f" · {entry[2]}" + (f" · {entry[1]}" if entry[1]!="دخل" else "")
        lines.append(f"#{cur.lastrowid}  {verb} {money(entry[3])}{detail}")
    spent = totals(rows(db,day[:7]))[0]
    lines += ["", f"صرف اليوم المحدد  {money(totals(rows(db,day))[0])}", f"صرف الشهر  {money(spent)}"+budget_line(db,day[:7],spent)]
    lines.append(balance(db,day[:4]))
    return "\n".join(lines)

def balance(db,year):
    spent, income, _ = totals(rows(db,year))
    return f"صافي {year}  \u200e{money(income-spent)}"

def check_month(period):
    if not re.fullmatch(r"[1-9][0-9]{3}-(0[1-9]|1[0-2])", period):
        raise ValueError("اكتب الشهر مثل 2027-01.")
