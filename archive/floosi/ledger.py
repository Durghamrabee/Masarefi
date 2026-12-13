"""Personal IQD ledger. Dates are Baghdad calendar days. Amounts are integers."""
import csv
import io
import re
import sqlite3
from collections import Counter
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

MONTHS = "كانون الثاني|شباط|آذار|نيسان|أيار|حزيران|تموز|آب|أيلول|تشرين الأول|تشرين الثاني|كانون الأول".split("|")
CATEGORIES = {
    "طعام": "غداء غدا عشا عشاء ريوق فطور قهوة قهوه چاي شاي اكل أكل مطعم سندويچ عصير كباب فلافل بيتزا",
    "نقل": "تكسي تاكسي كيا باص اجرة أجرة بنزين وقود نقل مواصلات توصيل",
    "بيت وتسوق": "ايجار إيجار بيت بقالة بقاله سوق تسوق خضرة خضره ملابس سوبرماركت",
    "فواتير": "كهرباء مولدة مولده ماء مي انترنت إنترنت نت رصيد فاتورة اشتراك",
    "صحة": "دواء طبيب صيدلية علاج مستشفى دكتور",
    "دراسة": "كتب كتاب جامعة جامعه دراسة قرطاسية استنساخ",
    "ترفيه": "سينما العاب ألعاب طلعة سفر",
}
DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹٫٬", "01234567890123456789.,")
NUMBER = r"(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?"
AMOUNT = re.compile(rf"({NUMBER})\s*(ألف|الف|الاف|آلاف|ألاف|الآف|مليون|ملايين|[kK])?(?:\s*و\s*(نص|نصف|ربع))?(?:\s*(?:دينار(?: عراقي)?|د\.ع))?")
USAGE = "حط الإشارة قبل المبلغ. للمصروف اكتب ‎-5000 وللدخل ‎+5000. راح أسألك عن السبب."
SIGNS = str.maketrans({"−":"-", "﹣":"-", "－":"-", "＋":"+", "➕":"+", "➖":"-",
                       "\u200e":None, "\u200f":None, "\u061c":None, "\ufe0f":None})
def clean(text):
    return " ".join(text.translate(DIGITS).replace("ـ", "").split())

def money(n):
    return f"{n:,} د.ع"

def amount(match):
    number, unit, fraction = match.groups()
    if len(number) > 18 or (fraction and not unit) or ("." in number and not unit):
        raise ValueError("اكتب الدينار كعدد صحيح مثل ٥٠٠٠، أو اكتب ٥٫٥ ألف.")
    factor = 1_000_000 if unit in ("مليون", "ملايين") else 1000 if unit else 1
    value = (Decimal(number.replace(",", "")) + Decimal({None:"0", "ربع":"0.25"}.get(fraction,"0.5"))) * factor
    if not 1 <= value <= 10**12 or value != int(value):
        raise ValueError("المبلغ لازم يكون بين دينار وترليون دينار، بدون كسور بالدينار.")
    return int(value)

def parse_date(s, today):
    try:
        day = date.fromisoformat(s)
    except ValueError:
        raise ValueError("تأكد من التاريخ، مثلاً 2027-02-28.") from None
    if day > today:
        raise ValueError("هذا التاريخ بعده ما إجا. سجّل العملية بيومها.")
    return day

def parse_entries(text, today):
    s = text.translate(DIGITS).replace("ـ", "").strip()
    s = re.sub(r"(?<=\d)\s+و(?:نص|نصف)\s+(ألف|الف|الاف|آلاف|ألاف|مليون|ملايين)\b", r" \1 ونص", s)
    day = today
    head = re.match(r"(امس|أمس|البارحة|البارحه|اليوم|\d{4}-\d{2}-\d{2})\s+", s)
    if head:
        word = head[1]
        day = parse_date(word, today) if "-" in word else today - timedelta(days=int(word != "اليوم"))
        s = s[head.end():]
    s = s.translate(SIGNS).strip()
    if s.startswith(("+","-")):
        income = s[0] == "+"
        body = s[1:].strip()
        if not re.match(r"^[0-9]",body) or re.search(r"[+\-\n]",body):
            raise ValueError(USAGE)
        bare = AMOUNT.fullmatch(body)
        if bare:
            return [(day.isoformat(), "دخل" if income else "أخرى", None, amount(bare))]
        if re.search(r"[،؛;]|,(?!\d)",body) or len(list(AMOUNT.finditer(body))) != 1:
            raise ValueError(USAGE)
        s = body
    elif re.search(r"[+-]\s*[0-9]",s):
        raise ValueError(USAGE)
    else:
        income = bool(re.match(r"(?:دخل|استلمت|راتب|راتبي)\s+", s))
        s = re.sub(r"^(?:صرفت|دفعت|مصروف|دخل|استلمت)\s+", "", s)
    # Split on Arabic list punctuation or a conjunction before a new amount.
    pieces = re.split(r"\s*(?:[،؛;\n+]|,(?!\d))\s*|\s+و\s*(?=\d)|(?<=\d)و\s*(?=\d)", s)
    # Also support description-first pairs such as غداء ٥ آلاف وتكسي ٣ آلاف.
    expanded = []
    for piece in pieces:
        if not piece[:1].isdigit() and len(list(AMOUNT.finditer(piece))) > 1:
            expanded.extend(re.split(r"\s+و\s*(?=[^\d\s])(?!(?:نص|نصف|ربع)\b)", piece))
        else:
            expanded.append(piece)
    pieces = expanded
    entries = []
    if len(pieces) > 12:
        raise ValueError("سجّل بحد أقصى ١٢ عملية بالرسالة.")
    for part in pieces:
        part = clean(part)
        matches = list(AMOUNT.finditer(part))
        if len(matches) != 1:
            raise ValueError(USAGE)
        m = matches[0]
        if m.start() and (not part[m.start()-1].isspace() or m.end() != len(part)):
            raise ValueError(USAGE)
        if not m.start() and m.end() < len(part) and not part[m.end()-1].isspace() and not part[m.end()].isspace():
            raise ValueError(USAGE)
        note = (part[:m.start()] + part[m.end():]).strip()
        note = re.sub(r"^على\s+", "", note)
        if not 1 <= len(note) <= 70 or not any(c.isalpha() for c in note) or note[0] in "=+-@/.,$" or re.search(r"دولار|\$|يورو|€", note):
            raise ValueError(USAGE + "\nالمبالغ بالدينار العراقي فقط.")
        entries.append((day.isoformat(), "دخل" if income else category_for(note), note, amount(m)))
    return entries

def category_for(note):
    words = set(note.split())
    return next((cat for cat, keys in CATEGORIES.items() if words.intersection(keys.split())), "أخرى")

def connect(path):
    db = sqlite3.connect(path)
    db.row_factory = sqlite3.Row
    db.executescript("""
    CREATE TABLE IF NOT EXISTS entries(
      id INTEGER PRIMARY KEY, batch INTEGER NOT NULL, day TEXT NOT NULL,
      category TEXT NOT NULL, note TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount>0),
      removed INTEGER NOT NULL DEFAULT 0);
    CREATE INDEX IF NOT EXISTS by_day ON entries(day);
    CREATE TABLE IF NOT EXISTS budgets(month TEXT PRIMARY KEY, amount INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS pending(
      slot INTEGER PRIMARY KEY CHECK(slot=1), day TEXT NOT NULL, signed_amount INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS processed(message INTEGER PRIMARY KEY, response TEXT NOT NULL);
    """)
    return db

def backup(db, folder, today):
    directory = Path(folder) / "backups"
    directory.mkdir(exist_ok=True)
    target = directory / f"floosi-{today}.sqlite3"
    temp = target.with_suffix(".tmp")
    dest = sqlite3.connect(temp)
    try:
        db.backup(dest)
    finally:
        dest.close()
    temp.replace(target)
    for old in sorted(directory.glob("floosi-????-??-??.sqlite3"))[:-31]:
        old.unlink()

def rows(db, period):
    return db.execute("SELECT * FROM entries WHERE removed=0 AND day LIKE ? ORDER BY day,id", (period+"%",)).fetchall()

def totals(items):
    cats = Counter()
    income = 0
    for item in items:
        if item["category"] == "دخل":
            income += item["amount"]
        else:
            cats[item["category"]] += item["amount"]
    return sum(cats.values()), income, cats

def budget(db, month):
    row = db.execute("SELECT amount FROM budgets WHERE month=?", (month,)).fetchone()
    return row[0] if row else 0

def budget_line(db, month, spent):
    cap = budget(db, month)
    if not cap:
        return ""
    remaining = cap - spent
    if remaining < 0:
        return f"\n🔴 تجاوزت الميزانية بمقدار {money(-remaining)}"
    return f"\n{'🟠' if remaining*5 <= cap else '🟢'} باقي من الميزانية {money(remaining)}"

def summary(db, period):
    items = rows(db, period)
    spent, income, cats = totals(items)
    lines = [f"📊 فلوسي  •  {period}", f"المصاريف  {money(spent)}"]
    if income:
        lines += [f"الدخل  {money(income)}", f"الفرق  {money(income-spent)}"]
    if len(period) == 7:
        lines[-1] += budget_line(db, period, spent)
    if not items:
        return lines[0] + "\nما عندك عمليات بهالفترة."
    if len(period) == 4:
        lines.append("\nالصرف حسب الشهر")
        for i, name in enumerate(MONTHS, 1):
            month = f"{period}-{i:02}"
            cost = totals([r for r in items if r["day"][:7] == month])[0]
            lines.append(f"{name}  ·  {money(cost)}")
    if spent:
        lines.append("\nوين راحت فلوسك؟")
        for cat, cost in cats.most_common():
            lines.append(f"{cat}  ·  {money(cost)}  ({cost/spent:.0%})")
    if len(period) == 10:
        lines.append("\nآخر العمليات بهاليوم")
        lines.extend(describe(item) for item in reversed(items[-12:]))
    return "\n".join(lines)

def describe(r):
    sign = "+" if r["category"] == "دخل" else "−"
    return f"#{r['id']}  {r['note']}  {sign}{money(r['amount'])}"

def export_csv(items):
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["الرقم","التاريخ","التصنيف","الوصف","مصروف (د.ع)","دخل (د.ع)"])
    for r in items:
        incoming = r["category"] == "دخل"
        note = r["note"]
        if note.lstrip().startswith(("=", "+", "-", "@")):
            note = "'" + note
        writer.writerow([r["id"],r["day"],r["category"],note,0 if incoming else r["amount"],r["amount"] if incoming else 0])
    return buf.getvalue().encode("utf-8-sig")
