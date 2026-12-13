"""A standalone, printable year report, with no script or remote assets."""
from html import escape
from ledger import MONTHS, rows, totals, budget

STYLE = """
*{box-sizing:border-box}
body{margin:0;background:#eff3f1;color:#173630;font:16px/1.65 Tahoma,Arial,sans-serif;font-variant-numeric:tabular-nums}
main{max-width:990px;margin:auto;padding:28px}
header,section,details{border-radius:20px;background:white;padding:24px;margin-bottom:18px}
header{background:#073e35;color:white;padding:28px 34px}
nav,article,summary{display:flex;align-items:center;justify-content:space-between;gap:12px}
nav{border-bottom:1px solid #ffffff35;padding-bottom:16px;margin-bottom:20px}
nav b{color:#baf299;font-size:25px}
header span,small{font-size:14px;color:#59716d}
header span{color:#d4e6e1}
strong{font-size:clamp(24px,5vw,46px);display:block;line-height:1.45}
strong small{color:#baf299;font-size:17px}
header article{flex-wrap:wrap;justify-content:start;gap:8px 42px}
header article b{display:block;font-size:20px}
h2{font-size:19px;margin:0 0 20px}
.grid{display:grid;grid-template-columns:1.23fr 1fr;gap:18px}
.row{display:grid;grid-template-columns:87px 1fr minmax(82px,auto);align-items:center;gap:9px;font-size:14px;margin:9px 0}
.row b{text-align:left;direction:ltr}
i{background:#edf2ee;border-radius:8px;overflow:hidden;height:9px}
i span{display:block;background:#198975;height:100%;border-radius:8px}
#cats i span{background:#d69430}
#cats .row{margin:14px 0}
summary{cursor:pointer;font-weight:bold}
summary::before{content:'＋';color:#198975}summary b{margin-right:auto}
details[open] summary::before{content:'−'}
details{margin-bottom:8px;padding:15px 22px}
details article{border-top:1px solid #edf2ee;padding-top:10px;margin-top:10px}
details article span{flex:1;overflow-wrap:anywhere}
details article b{direction:ltr}
.in{color:#117461}
footer{text-align:center;color:#59716d;margin-top:18px;font-size:13px}
@media(max-width:760px){.grid{display:block}main{padding:12px}header,section,details{padding:18px}details article{font-size:13px}nav span{font-size:12px}}
@media print{body{background:white}main{padding:0}header,i,i span{print-color-adjust:exact}section,details article{break-inside:avoid}}
"""

def bar(name, value, maximum):
    width = value / max(maximum, 1) * 100
    return f'<div class="row">{name}<i><span style="width:{width:.2f}%"></span></i><b>{value:,}</b></div>'

def report(db, year, demo=False):
    items = rows(db, year)
    spent, income, cats = totals(items)
    monthly = [[r for r in items if r["day"][5:7]==f"{i:02}"] for i in range(1,13)]
    costs = [totals(group)[0] for group in monthly]
    groups = "".join(bar(name, value, max(costs)) for name, value in zip(MONTHS, costs))
    categories = "".join(bar(cat, value, spent) for cat, value in cats.most_common())
    label = "مثال ببيانات افتراضية" if demo else "التقرير السنوي"
    details = []
    for index, group in enumerate(monthly):
        if not group:
            continue
        cap = budget(db, f"{year}-{index+1:02}")
        hint = f"<small>الميزانية {cap:,} د.ع · المتبقي {cap-costs[index]:,} د.ع</small>" if cap else ""
        parts = []
        for item in group:
            incoming = item["category"] == "دخل"
            sign, cls = ("+", "in") if incoming else ("−", "")
            parts.append(f"""<article><small dir="ltr">{item['day'][5:]}</small>
              <span>{escape(item['note'])}<br><small>{item['category']} · #{item['id']}</small></span>
              <b class="{cls}">{sign}{item['amount']:,}</b></article>""")
        details.append(f"""<details><summary>{MONTHS[index]}<b>{costs[index]:,} د.ع</b></summary>
                        {hint}{''.join(parts)}</details>""")
    return f"""<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>فلوسي | {year}</title><style>{STYLE}</style><main>
    <header><nav><b>فلوسي</b><span>{label} · {year}</span></nav>
    <span>مجموع المصاريف خلال السنة</span><strong>{spent:,} <small>د.ع</small></strong>
    <article><div><span>الدخل المسجّل</span><b>{income:,}</b></div>
    <div><span>الدخل ناقص المصاريف</span><b dir="ltr">{income-spent:,}</b></div>
    <div><span>عدد العمليات</span><b>{len(items)}</b></div></article></header>
    <div class="grid"><section><h2>الصرف حسب الشهر</h2>{groups}</section>
    <section id="cats"><h2>وين راحت فلوسك؟</h2>{categories or "ما مسجّل مصاريف."}
    <small>طول الشريط يمثّل حصة التصنيف من مصاريف السنة.</small></section></div>
    <h2>اضغط على الشهر لتشوف عملياته</h2>{''.join(details)}
    <footer>كل المبالغ بالدينار العراقي · توقيت بغداد · السنة الميلادية {year}</footer>
    </main></html>""".encode()
