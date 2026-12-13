from pathlib import Path
from base64 import b64encode
from playwright.sync_api import sync_playwright
import fitz
d=Path('v5')
pages=[
('home','تحديث البوت من V4','استخدم مشروع مصاريفي نفسه حتى يبقى جدولك ورابط الاستقبال السريع.',[
 ('١  احفظ نسخة من الكود','كمّل أي عملية معلّقة. افتح مشروعك في Google Apps Script واستبدل محتوى Code.gs بكل الملف Masarefi-5.txt واحفظه.'),
 ('٢  شغّل setupV5','اضغط Run وانتظر Execution completed. أول تشغيل ينسخ ورقتَي السجل والحركات داخل نفس الجدول.'),
 ('٣  حدّث النشر الحالي','من Deploy اختَر Manage deployments. اضغط القلم، ثم من Version اختَر New version واضغط Deploy.'),
 ('٤  فعّل الاستقبال','شغّل enableFast. دز /start ثم اضغط «سرعة». افتح «مصاريفي» وقارن الرصيد وآخر عملياتك.')],
 'خَلِّ WEB_APP_URL على رابط النشر نفسه المنتهي بـ /exec. إذا التوكن السابق اللي شاركته بعده فعّال، بدّله من @BotFather وحدّث BOT_TOKEN بخصائص المشروع قبل التشغيل. لا تشارك رابط الفتح الخاص.'),
('doc-available','شكد تگدر تصرف؟','من الرئيسية اضغط «المتاح للصرف». الفترة تبدأ اليوم وتشمل 30 يوم بتوقيت بغداد.',[
 ('رصيد كل المحافظ','ينجمع النقد والبطاقات وما يعادل رصيد الدولار بالدينار. ما ينضاف أي أجر أو دين إلك قبل استلامه.'),
 ('حجز الدفعات','ينطرح المتأخر واللي يستحق بالفترة من الاشتراكات والديون عليك. الديون بدون موعد محجوزة افتراضياً.'),
 ('تعديل الحجز','الحجز التلقائي يساوي المدّخر بالهدف الحالي. تگدر تستبدله برقم ثابت أو صفر إذا مدّخراتك خارج المحافظ.'),
 ('الحصة اليومية','المتاح الموجب ينقسم على 30 ويُقرّب للأسفل. إذا عندك عجز يظهر بالسالب ويصير المقترح اليومي صفر.')],
 'مثال بمليون دينار، اطرح 100 ألف اشتراكات و200 ألف ديون و150 ألف توفير. يبقى 550 ألف، أي 18,333 دينار باليوم. سجّل الدفعات من سجلاتها حتى تنفك الحجوزات.'),
('doc-split','اقتراح توزيع الدخل','بعد كل إيداع أو قبض أجر تشوف اقتراح توزيع بالدينار. التقسيم ما ينقل الفلوس بين محافظك.',[
 ('تغيير النسب','من «المزيد» اضغط «توزيع الدخل» ثم «تعديل النسب». اختَر أعداد صحيحة من صفر إلى 100 مجموعها 100%.'),
 ('النسب الأولية','50% للمصاريف، 20% للتوفير، 20% لتطوير الشغل و10% للطوارئ. زر الرجوع للنسب الأصلية يرجع هذي القيم.'),
 ('إيداع سابق','اضغط على إيداع مسجّل أو افتح آخر الإيداعات. يعاد حساب الاقتراح حسب نسبك الحالية.'),
 ('شنو ينحسب؟','يشمل الإيداعات الشخصية وأجور الشغل المقبوضة. التحويل الداخلي وتحصيل دين مرتبط بسجل الديون خارج التقسيم.')],
 'إذا حبيت تحجز جزء من المبلغ، اختَر «التوفير» وسجّل ادّخار بالهدف الحالي، أو حدّد حجز ثابت بصفحة المتاح. الاقتراح وحده ما يغيّر الرصيد.'),
('doc-subs','الاشتراكات بالدينار والدولار','من «الاشتراكات» حدّد سعر الدولار عندك، ثم اضغط «+ اشتراك» واختَر العملة.',[
 ('سجّل الموعد الصحيح','اختَر شهري أو سنوي وحط تاريخ أول دفعة غير مسجّلة. إذا دافع حالياً، اختَر تاريخ التجديد الجاي.'),
 ('تسجيل الدفع','وقت الاستحقاق اضغط على الاشتراك ثم تسجيل الدفع. اختَر محفظة بالدينار أو محفظة الدولار لاشتراك بالدولار.'),
 ('سعر الصرف','المبلغ بالدولار يقبل كسور مثل 9.99. التقديرات تتغيّر حسب آخر سعر تدخله، والحركة السابقة تحتفظ بسعر دفعها.'),
 ('كلفة الإلغاء','اضغط الاشتراك وشوف التوفير المحتمل لسنة كاملة إذا تلغيه. المعدّل الشهري يساوي الكلفة السنوية مقسومة على 12.')],
 'الإيقاف يوقف التتبّع داخل البوت فقط. إلغاء الخدمة الفعلية يتم عند المزوّد. ماكو دفع تلقائي أو خصم من البنك، ولا تحتاج تسجّل نفس الدفعة بالسالب.'),
('doc-calendar','التقويم المالي','من «التقويم» اضغط يوم حتى تشوف التفاصيل. استخدم السابق والتالي لتغيير الشهر، واليوم للرجوع.',[
 ('الأخضر والأحمر','الأخضر يشير للوارد، والأحمر للصادر. اضغط على الحركة حتى تشوف التفاصيل أو تعدّلها.'),
 ('الذهبي','اشتراك غير مسدّد. إذا يوم التجديد 31 والشهر أقصر، يظهر بآخر يوم ويرجع إلى 31 بأول شهر يسمح بذلك.'),
 ('البنفسجي والأزرق','البنفسجي موعد دين إلك أو عليك. الأزرق موعد قبض أجر. تگدر تفتح السجل مباشرة من تفاصيل اليوم.'),
 ('بعد الدفع','الدفعة الكاملة ترفع الاستحقاق، وتظهر حركة فعلية بتاريخ تسجيل الدفع. إذا دفعت جزء يبقى المبلغ المتبقّي بموعده.')],
 'السجلات بدون موعد ما تظهر كتاريخ بالتقويم. إذا عندك أجر مسجّل من قبل، افتح «مستحقاتي» ثم الأجر واضغط «تحديد موعد الأجر».'),
('doc-insights','تحليل الصرف والأرباح','افتح «التحليل» من الرئيسية حتى تعرف وين تروح فلوسك وشلون تتغيّر مصاريفك.',[
 ('أكبر بند','التصنيفات مرتبة حسب مصروف الشهر الحالي. الحركات المحذوفة مستبعدة، والتسديدات تدخل ضمن الصادر.'),
 ('مقارنة عادلة','قارن آخر 7 أيام بالـ7 اللي قبلها. بالشهور تشوف إجمالي كل شهر والصرف لنفس عدد الأيام، مع تنبيه إذا السجل جزئي.'),
 ('التكرار','يعرض الأوصاف اللي تكررت بثلاثة أيام مختلفة أو أكثر خلال 90 يوم. استخدم اسم ثابت حتى تتجمع بشكل صحيح.'),
 ('أفضل شغل','يعتمد على المقبوض ناقص التكاليف. سجّل مثلاً «تصميم / متجر» بنفس الاسم بالدخل والمصروف المرتبط بالمشروع.')],
 'يُصنّف الدخل المعتاد كشغل حسب الوصف. استخدم «شخصي» ببداية وصف الإيداعات الشخصية لتمييزها عن الأرباح. ترتيب أفضل الأعمال يستبعد أجورك غير المقبوضة.'),
('doc-alerts','التنبيهات الذكية','تظهر التنبيهات الحالية من زر «التنبيهات». تگدر توقف رسائلها وتخلي ملخص الليل شغّال.',[
 ('موعد الإرسال','عند أول فحص من 9 الصبح بتوقيت بغداد، ينرسل ملخص واحد إذا أكو تنبيهات. يعتمد على مشغّل Google Apps Script.'),
 ('مواعيد الدفع والقبض','قبل التجديد بثلاثة أيام، وعند الاستحقاق أو التأخير. موعد الأجر المتأخر يبيّن الباقي بعد أي قبض جزئي.'),
 ('زيادة الصرف','يظهر التنبيه إذا صرف آخر 7 أيام زاد 25% أو أكثر عن الأيام السبعة السابقة، بشرط توفر أسبوعين وصرف سابق موجب.'),
 ('اقتراب نفاد المتاح','عند العجز أو نفاد المتاح، أو إذا يكفي 10 أيام أو أقل حسب معدل آخر 30 يوم من الصرف العادي، بعد أسبوع من التسجيل.')],
 'التنبيهات تقديرية. ما تنحسب دفعات الديون والاشتراكات المرتبطة مرة ثانية بمعدّل الصرف العادي. إذا تعذّر تأكيد حفظ حركة، افتح السجل وتحقق منها قبل تكرارها.')]
html='''<!doctype html><html dir="rtl" lang="ar"><meta charset="utf-8"><title>مصاريفي | الإصدار الخامس</title><style>
@page{size:740px 1020px;margin:0}
*{box-sizing:border-box}body{margin:0;print-color-adjust:exact;-webkit-print-color-adjust:exact;font:17px/1.65 "Noto Sans Arabic",sans-serif;color:#153733}
section{height:1020px;padding:30px 37px;position:relative;break-after:page}section:last-child{break-after:auto}
nav,footer,article{display:flex;justify-content:space-between;align-items:center;gap:26px}nav,footer{font-size:14px;color:#30695e}nav{border-bottom:1px solid #bccfc8;padding-bottom:12px}nav strong{font-size:19px}footer{position:absolute;bottom:23px;left:37px;right:37px;border-top:1px solid #bccfc8;padding-top:12px}b{font-family:Arial;color:#156b59;letter-spacing:1px}
h1,h2,p{margin:0}h1{font:700 31px "Noto Kufi Arabic";margin-top:17px}header{font-size:18px;margin-top:4px;color:#3a625b;min-height:63px}article{margin-top:11px;align-items:flex-start}article img{width:247px;border-radius:20px;border:1px solid #dbe6e1}article h2{font-size:19px;color:#08604e;margin:0 0 3px}article p{margin-bottom:14px}aside{border-right:5px solid #e3ad45;border-radius:13px;padding:14px 17px;background:#fdf6e8;margin-top:17px;font-size:16px}p{overflow-wrap:anywhere}
</style>'''
def bidi(text):
 for word in ('Masarefi-5.txt','/start','/exec','@BotFather','WEB_APP_URL','BOT_TOKEN','Code.gs','setupV5','enableFast','Execution completed','Manage deployments','New version','Google Apps Script'):
  text=text.replace(word,'<bdi style="white-space:nowrap" dir="ltr">'+word+'</bdi>')
 return text
for i,(f,t,h,ls,n) in enumerate(pages):
 src=b64encode((d/(f+'.png')).read_bytes()).decode()
 html+=f'<section><nav><strong>مصاريفي</strong><span>دليل الاستخدام　 /　 <b>V5</b></span></nav><h1>{t}</h1><header>{h}</header><article><div>'+''.join(f'<h2>{bidi(a)}</h2><p>{bidi(b)}</p>' for a,b in ls)+f'</div><img src="data:image/png;base64,{src}"></article><aside>{bidi(n)}</aside><footer><span>الصور من المعاينة ببيانات تجريبية</span><b dir="ltr">{i+1:02} / 07</b></footer></section>'
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
 t=b.new_page(viewport={'width':740,'height':1020})
 t.emulate_media(media='print')
 t.set_content(html+'</html>')
 t.evaluate('document.fonts.ready')
 gaps=t.evaluate('Array.from(document.querySelectorAll("section")).map(s=>s.querySelector("footer").getBoundingClientRect().top-s.querySelector("aside").getBoundingClientRect().bottom)')
 print(gaps)
 assert min(gaps)>3
 t.pdf(path='Masarefi-5-Guide.pdf',print_background=True,prefer_css_page_size=True,tagged=True)
 b.close()
doc=fitz.open('Masarefi-5-Guide.pdf')
assert len(doc)==7
assert all(len(p.get_images()) for p in doc)
doc[0].get_pixmap().save('v5/manual1.png')
