from pages import pages
from pathlib import Path
import html,re
def rich(t):
 t=html.escape(t)
 return re.sub(r'(?<![A-Za-z])(?:[+-]?\d+(?:[,\-]\d+)*(?:[%$])?|#\d*|/?[A-Za-z]+\d*)',lambda m:'<bdi dir="ltr">'+m[0]+'</bdi>',t)
def code(t):
 if re.fullmatch('[a-zA-Z/0-9]+',t):return '<bdi class="en" dir="ltr">'+t+'</bdi>'
 return rich(t)
logo='<svg width="35" height="35" viewBox="0 0 40 40"><rect width="40" height="40" rx="12" fill="#134a40"/><path d="M10 20h20M15 15h10M20 10v10M15 27h10" fill="none" stroke="#dfefa9" stroke-width="3" stroke-linecap="round"/></svg>'
def page(n,title,intro,contents):
 return f'''<section id="p{n}" class="s{n}">
 <article><nav><div>{logo} مصاريفي</div><span>دليل الأوامر　 /　 <bdi>V3.1</bdi></span></nav>
 <h1>{title}</h1><p class="intro">{rich(intro)}</p>{contents}</article>
 <footer><a href="#p1">الرجوع للفهرس</a><i></i><bdi>{n:02}　/　{len(pages)+1:02}</bdi></footer></section>'''
toc=''.join(f'<a href="#p{i}"><bdi>{i:02}</bdi>{v[0]}<span>←</span></a>' for i,v in enumerate(pages,2))
body=page(1,'دليل أوامر مصاريفي','شنو تدز للبوت وشنو يصير بعدها؟ اضغط على اسم أي موضوع حتى تنتقل مباشرة لصفحته.',f'''
<div class="quick"><div><bdi dir="ltr">-5000</bdi> <b>صرفت</b><small>البوت يسألك عن سبب الصرف</small></div>
<div><bdi dir="ltr">+5000</bdi> <b>حصلت</b><small>البوت يسألك عن سبب الإيداع</small></div></div>
<div class="toc">{toc}</div>
<div class="aside"><b>أسهل طريقة للتصحيح</b>قبل تسجيل السبب اكتب «إلغاء». بعد التسجيل اكتب «تراجع» لآخر حركة، أو «حذف 5» إذا رقم العملية 5.</div>''')
for i,(title,intro,groups,tip,detail) in enumerate(pages,2):
 parts=''
 for group,rows in groups:
  parts+=f'<h2>{group}</h2>'
  for a,b in rows:
   parts+=f'<div class="row"><div class="cmd">{code(a)}</div><div>{rich(b)}</div></div>'
 parts+='<div class="aside"><b>'+tip+'</b>'+rich(detail)+'</div>'
 body+=page(i,title,intro,parts)
doc='''<!DOCTYPE html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>دليل أوامر مصاريفي | الإصدار 3.1</title><style>'''+Path('styles.css').read_text()+'</style><body>'+body+'</body></html>'
Path('guide.html').write_text(doc)
