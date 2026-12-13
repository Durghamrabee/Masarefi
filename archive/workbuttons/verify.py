from playwright.sync_api import sync_playwright
from pathlib import Path
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
 for w in [375,320,1080]:
  t=b.new_page(viewport={'width':w,'height':790})
  t.set_default_timeout(1700)
  e=[]
  t.on('pageerror',lambda error:e.append(str(error)))
  t.set_content(Path('Masarefi-Buttons.html').read_text())
  def click(label):
   t.get_by_role('button',name=label,exact=True).click()
   assert t.evaluate("document.body.scrollWidth<=window.innerWidth && (!modal.open||modal.scrollWidth<=modal.clientWidth+1)")
  def item(label): t.locator('.item').filter(has_text=label).first.click()
  def bal(n): assert t.evaluate("total()")==n
  bal(190000)
  if w==375:t.screenshot(path='workbuttons/main.png')
  item('غداء')
  click('حذف العملية')
  if w==375:t.screenshot(path='workbuttons/delete.png')
  click('إلغاء');bal(190000)
  item('غداء');click('حذف العملية');click('تأكيد الحذف');bal(195000)
  click('تراجع عن الحذف');bal(190000);click('تم')
  item('غداء');click('المبلغ');click('8');click('000');click('التالي');click('تأكيد الحفظ');click('تم');bal(187000)
  item('غداء');click('التصنيف');click('قهوة');click('تأكيد الحفظ');click('تم');bal(187000)
  item('قهوة');click('حذف العملية');click('تأكيد الحذف');click('تم');bal(195000)
  click('صرف');click('10,000');click('التالي');click('نقل');click('زين كاش');click('تأكيد الحفظ');click('تم');bal(185000)
  assert t.evaluate('active().map(r=>r.id)')==[1,2,4,5,6]
  click('العمليات');click('المحذوفة');item('قهوة');click('استرجاع العملية');click('تم');bal(177000)
  click('المستحقات');item('صيانة');click('قبض جزء');click('25,000');click('التالي');click('تأكيد الحفظ');click('تم');bal(202000)
  item('صيانة');click('قبض الكل');click('تأكيد الحفظ');click('تم');bal(252000)
  click('التقارير');click('الرئيسية');click('إعادة التجربة ↺');click('إعادة');bal(190000)
  assert not e,e
  print(w,'OK')
 b.close()
