  click('الرئيسية');click('المتاح للصرف · 30 يوم 57,000 د.ع') if False else t.locator('.planLink').click()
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
