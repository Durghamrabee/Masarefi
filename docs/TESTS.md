# Telegram archive verification · فحوص أرشيف البوت

[Android tests · اختبارات تطبيق أندرويد](../android-app/docs/TESTING.md)

[Home](../README.md) · [سجل التعديلات](../CHANGELOG.md) · [Run log / سجل التشغيل](verification.txt) · [Checksums / البصمات](../SHA256SUMS)

[Summary · النتائج](#results) &nbsp; · &nbsp; [Live use · الاستخدام الفعلي](#live) &nbsp; · &nbsp; [Coverage · تفاصيل الفحوص](#coverage) &nbsp; · &nbsp; [Run locally · إعادة الفحص](#rebuild)

<a id="results"></a>

## Archive verification · فحص الأرشيف

**2026-12-14** · We checked the [ten Git tags](../CHANGELOG.md#downloads) against their original commits and reran the offline tests on [3347647](https://github.com/Durghamrabee/Masarefi/commit/334764730d3b4552975f753e13f68ed8547ad0c8). Each tag points to the intended snapshot. The eight versions of `apps-script/Code.gs` match their archived text files byte for byte.

**14 كانون الأول 2026** · طابقنا [الوسوم العشرة](../CHANGELOG.md#downloads) مع مراحل المشروع وأعدنا الاختبارات المحلية على النسخة [3347647](https://github.com/Durghamrabee/Masarefi/commit/334764730d3b4552975f753e13f68ed8547ad0c8). يشير كل وسم إلى المرحلة الصحيحة، وتتطابق نسخ `apps-script/Code.gs` الثماني مع ملفاتها النصية المؤرشفة بايتاً ببايت.

| Check | Result | الفحص والنتيجة |
|---|---|---|
| File inventory and SHA-256 | All 143 indexed files matched | تطابقت أسماء الملفات الـ143 وبصماتها مع الفهرس وسجل البصمات |
| Packages | 7 ZIPs and 1 PYZ passed | اجتازت الحزم السبع وملف بايثون التنفيذي فحص السلامة |
| Python | 14 tests passed from source and again from PYZ | نجحت الاختبارات الـ14 من المصدر ثم من الملف التنفيذي |
| Apps Script | All 8 passed syntax checks and simulations | نجحت فحوص الصياغة والمحاكاة للنسخ الثماني |
| Chromium | V3.2, Buttons, V4 and V5 passed | نجحت اختبارات الواجهات الأربع على قياسات الهاتف والحاسوب |
| Rebuild | 5 scripts and 2 demos matched exactly | تطابقت خمسة سكريبتات ومعاينتان مع الملفات الأصلية بعد إعادة البناء |

The rerun used sample data and local simulations. Live Telegram delivery and Google deployments were outside the test.

استخدمنا بيانات تجريبية ومحاكاة محلية. ما شمل الفحص إرسال رسائل فعلية عبر تليغرام أو النشر على غوغل.

<a id="live"></a>

## Reported use · التجربة الفعلية

The project owner reported successful operation across the releases. During the switch from polling to a webhook, one Telegram speed check reported **58 seconds** with polling and another reported **2 seconds** with the webhook. These are individual observations of time to **start processing**, excluding delivery of the reply. They are not averages or a guarantee.

أفاد صاحب المشروع بنجاح الإصدارات. عند الانتقال من الفحص الدوري إلى الاستقبال المباشر، سجّل البوت **58 ثانية** في تجربة الفحص الدوري و**ثانيتين** في تجربة Webhook. القياس من إرسال الرسالة إلى **بداية المعالجة**، وما يشمل توصيل الرد. هذي قراءات فردية وتختلف حسب ظروف الخدمة.

<a id="coverage"></a>

## Reproduced checks · الفحوص المعادة

All rows below passed during the archive import using synthetic data. The checks did not use a live bot token, access a personal spreadsheet or deploy to Google.

نجحت الفحوص التالية وقت أرشفة المشروع ببيانات تجريبية، بدون توكن حقيقي أو الوصول لجدول شخصي أو نشر السكربت بحساب غوغل.

| Scope / النطاق | Evidence / الدليل |
|---|---|
| Floosi Python | 14 unit tests for signs, pending input, year boundaries, duplicate messages, budgets, exports and privacy. نفس الاختبارات الـ14 نجحت من المصدر وملف PYZ. |
| Floosi Google + Mobile | Pairing and message simulations for both implementations. فحص الربط وقبول رسائل المالك والمبالغ العربية والتراجع وتغيير السنة. |
| Apps Script | All 8 scripts passed syntax and simulation checks. اجتازت نسخ غوغل والهاتف وV2 وV3 وV3.1 وV3.2 وV4 وV5 فحوص الصياغة والمحاكاة. |
| V3.1 / V3.2 | Fast two-step entries, webhook replay, project profit, partial and full receipts, and reversals. إدخال سريع، منع التكرار، الأرباح، قبض الأجور وإرجاعها. |
| V4 | Upgrade, launch tickets, stale sessions, linked debt payments, refunds, subscription renewals and month-end dates. فحص التحديث والروابط والجلسات والديون وتجديدات آخر الشهر. |
| V5 | Available funds, day 30 cutoff, arrears, fee alerts, weekly comparison, splits and exchange-rate history. حساب المتاح وحدود الفترة والمتأخرات وتنبيهات الأجر والتوزيع وسعر الصرف. |
| UI | V3.2 at 360 and 1080 px. Buttons, V4 and V5 at 320, 375 and 1080 px. فحص العرض والتفاعل بمتصفح Chromium ضمن قياسات هاتف وحاسوب. |
| Build | Five scripts and two demos rebuilt byte for byte. إعادة إنتاج كود V3 وV3.1 وV3.2 وV4 وV5 ومعاينتَي V4 وV5 بنفس البايتات. |
| Distribution | Seven ZIPs passed integrity checks and every member matched its archived file. The PYZ also passed integrity checks. سلامة الحزم السبع ومطابقة محتوياتها وملف بايثون التنفيذي. |

### Example · مثال حسابي

With IQD 1,000,000 in wallets, IQD 100,000 in unpaid subscriptions, IQD 200,000 payable and IQD 150,000 reserved, the available balance is **550,000 IQD**. The daily suggestion is **18,333 IQD**. Paying 80,000 toward a reserved debt lowers both wallet value and the obligation by 80,000, leaving available funds unchanged.

عند وجود مليون دينار بالمحافظ و100 ألف اشتراكات و200 ألف ديون عليك و150 ألف توفير، المتاح **550 ألف دينار** وحصة اليوم **18,333 دينار**. سداد 80 ألف من دين محجوز ينقص المحفظة والدين بنفس المقدار، ويبقى المتاح ثابت.

<a id="rebuild"></a>

## Reproduce · إعادة الفحص

From the repository root, use Python 3.12 and Node.js 24 or equivalent compatible versions. The core suite and rebuild need no API keys or third-party Python packages. Checkouts should preserve original bytes.

من المجلد الرئيسي للمستودع شغّل الأوامر التالية. الإصدارات المستخدمة Python 3.12.14 وNode.js 24.22.3. الفحوص الأساسية ما تحتاج مفاتيح اتصال أو مكتبات إضافية.

```sh
python3 tools/check.py
python3 tools/rebuild.py
sha256sum --check SHA256SUMS
```

The browser suite used Playwright 1.62.0 and Chromium 156 on Linux. It runs the archived checks in a temporary copy. Set `CHROMIUM` if your executable is elsewhere. The original UI scripts run Chromium with its sandbox disabled for the local fixtures. Run these only with trusted files in an isolated test environment.

لفحص الواجهات استخدم Playwright ومتصفح Chromium. تنفّذ الفحوص داخل نسخة مؤقتة حتى تبقى الملفات الأصلية محفوظة. غيّر مسار المتصفح حسب جهازك. سكريبتات الواجهات القديمة تشغّل المتصفح بدون عزل داخلي، فاستخدم بيئة اختبار منفصلة وملفات موثوقة فقط.

```sh
python3 -m pip install playwright==1.62.0
CHROMIUM=/usr/bin/chromium python3 tools/check.py --ui
```

The archived build scripts assume their original directory structure. Some patch scripts were one-time development steps. The rebuild helper runs only the builders in sequence and checks for byte differences without editing the repository.

ملفات التطوير تعتمد على ترتيب المجلدات الأصلي. أداة إعادة البناء تنفّذ خطوات التجميع المتسلسلة داخل نسخة مؤقتة وتقارن النتائج بدون تغيير ملفات المستودع.
