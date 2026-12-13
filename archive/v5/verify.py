from playwright.sync_api import sync_playwright
from pathlib import Path
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
 for w in [375,320,1080]:
  t=b.new_page(viewport={'width':w,'height':810})
  t.set_default_timeout(2100)
  e=[]
  t.on('pageerror',lambda error:(print(error),e.append(str(error))))
  t.set_content(Path('Masarefi-5-demo.html').read_text())
  def click(label):
   t.get_by_role('button',name=label,exact=True).click()
   assert t.evaluate("document.body.scrollWidth<=window.innerWidth && (!modal.open||modal.scrollWidth<=modal.clientWidth+1)"),label
  def item(label): t.locator('.item').filter(has_text=label).first.click()
  def bal(n): assert t.evaluate("M.total")==n,(t.evaluate('M.total'),n,t.locator('dialog').inner_text())
  def snap(s):
   if w==375:t.screenshot(path='v5/'+s+'.png')
  assert not e
  bal(190000);snap('home')
  if w==375:
   for btn in ['available','calendar','subs','insights','alerts','split']:
    t.evaluate("go('"+btn+"')");snap('doc-'+btn)
   t.evaluate("go('home')")

  item('غداء');click('حذف العملية');click('تأكيد الحذف');bal(195000);click('تراجع عن الحذف');bal(190000)
  item('غداء');click('المبلغ');click('8');click('000');click('التالي');click('تأكيد الحفظ');bal(187000)
  item('غداء');click('التصنيف');click('قهوة');click('تأكيد الحفظ');bal(187000)
  click('صرف');click('10,000');click('التالي');click('نقل');click('زين كاش');click('تأكيد الحفظ');bal(177000)
  click('الديون');snap('loans');item('أحمد');click('قبض جزء');click('25,000');click('التالي');click('تأكيد الحفظ');bal(202000)
  item('أحمد');snap('loan');click('قبض الكل');click('تأكيد الحفظ');bal(252000)
  item('مكتب');click('تسديد الكل');click('تأكيد الحفظ');bal(212000)
  click('دين');t.locator('#name').fill('علي');click('اختيار المبلغ');click('10,000');click('التالي');click('تأكيد الحفظ');bal(212000)
  click('الاشتراكات');snap('subs');item('الإنترنت');click('تسجيل دفع الاشتراك');click('تأكيد الحفظ');bal(177000)
  item('الإنترنت');assert t.get_by_text('تسجيل دفع الاشتراك').count()==0;click('إغلاق')
  click('اشتراك');t.locator('#name').fill('نادي');click('اختيار المبلغ');click('50,000');click('التالي');click('تأكيد الحفظ');bal(177000)
  item('نادي');click('إيقاف الاشتراك');click('تأكيد');click('المتوقفة');item('نادي');click('إغلاق')
  click('المزيد');click('المستحقات');item('صيانة');click('قبض جزء');click('5,000');click('التالي');click('تأكيد الحفظ');click('تم');bal(182000)
  click('المزيد');click('التقارير');click('الشهر');click('العمليات');item('اشتراك');click('حذف العملية');click('تأكيد الحذف');bal(217000);click('تم')
  click('المحذوفة');item('اشتراك');click('استرجاع العملية');bal(182000)
  click('المزيد');click('التوفير');click('هدف جديد');t.locator('#goal').fill('حاسبة');click('اختيار المبلغ');click('50,000');click('التالي');click('تأكيد الحفظ');click('ادّخر');click('10,000');click('التالي');click('تأكيد الحفظ');bal(182000)
  click('المزيد');click('الإعدادات');click('إيقاف النسخ الأسبوعي');click('تأكيد الحفظ');click('سعر الدولار · 1500');click('1');click('5');click('0');click('0');click('التالي');click('تأكيد الحفظ')
  click('الرئيسية');t.locator('.planLink').click()
  snap('available');click('تعديل الحجز');t.locator('#hold').fill('15000');click('حفظ الحجز')
  assert t.evaluate('M.plan.savings')==15000
  click('التقويم المالي');snap('calendar');click('التالي');click('السابق');click('اليوم')
  click('المزيد');click('تحليل الصرف');snap('analysis')
  click('المزيد');click('توزيع الدخل');click('تعديل النسب');t.locator('.pct5').first.fill('45');assert t.locator('#save5').is_disabled()
  t.locator('.pct5').last.fill('15');click('حفظ النسب')
  assert t.evaluate('M.prefs.percent')==[45,20,20,15]
  click('الرئيسية');click('إيداع');click('10,000');click('التالي');click('تصميم');click('تأكيد الحفظ');snap('split');click('تم');bal(192000)
  click('المزيد');click('التنبيهات');click('إيقاف رسائل التنبيه');assert t.evaluate('!M.prefs.alerts')
  click('مواعيد الأجور');item('صيانة');click('تغيير موعد الأجر');t.locator('#feeDate').fill('2026-12-01');click('حفظ الموعد')
  assert t.evaluate("M.fees[0].due")=='2026-12-01'
  click('الاشتراكات');click('اشتراك');t.locator('#name').fill('اشتراك جديد');t.locator('#cur').select_option('USD');click('اختيار المبلغ')
  t.locator('#usd5').fill('٩٫٩٩');click('التالي');click('تأكيد الحفظ');item('اشتراك جديد');snap('usd')
  click('تسجيل دفع الاشتراك');click('دولار');click('تأكيد الحفظ');bal(177015)
  assert t.evaluate("M.balances['دولار']")==-9.99
  assert not e,e
  print(w,'OK')
 b.close()
