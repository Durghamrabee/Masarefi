# Masarefi · مصاريفي

**A personal Telegram ledger for irregular income and daily spending in Iraq.** Record money in or out, track what is still owed, and see how much you can spend over the next 30 days. V5 runs on Google Apps Script and Google Sheets, with an Arabic interface and Baghdad time.

**بوت تليغرام شخصي للدخل المتغيّر والمصاريف اليومية بالعراق.** سجّل المقبوض والمصروف، وتابع الديون والأجور والاشتراكات، وشوف شكد تگدر تصرف خلال 30 يوم. الإصدار الخامس يشتغل على Google Apps Script وGoogle Sheets بتوقيت بغداد.

[العربية](README.ar.md) · [English guide](docs/USAGE.en.md) · [دليل الاستخدام](docs/USAGE.ar.md) · [All versions / تنزيل كل النسخ](CHANGELOG.md#downloads) · [Tests / الاختبارات](docs/TESTS.md)

<p align="center">
  <img src="archive/v5/home.png" width="29%" alt="Wallet overview · رصيد المحافظ">
  <img src="archive/v5/doc-calendar.png" width="29%" alt="Cash calendar · التقويم المالي">
  <img src="archive/v5/doc-subs.png" width="29%" alt="Subscription costs · تكاليف الاشتراكات">
</p>

*Screenshots and demos use sample data. الصور والمعاينات ببيانات تجريبية.*

## Start here · ابدأ من هنا

| What you need · المطلوب | File · الملف |
|---|---|
| V5 download · حزمة الإصدار الخامس | [ZIP](archive/Masarefi-5.zip) |
| Source for an already paired project · كود مشروع مربوط سابقاً | [Code.gs](apps-script/Code.gs) · [TXT](archive/Masarefi-5.txt) |
| First-time pairing · أول ربط للبوت | [Floosi Mobile](archive/Floosi-Mobile.txt) |
| Illustrated Arabic guide · دليل مصوّر بالعربي | [7-page PDF](archive/Masarefi-5-Guide.pdf) |
| Offline demo · معاينة محلية | [Download HTML](https://raw.githubusercontent.com/Durghamrabee/Masarefi/main/archive/Masarefi-5-demo.html) |
| All preserved files · فهرس كل الملفات | [Archive index](docs/FILES.md) · [SHA-256](SHA256SUMS) |

Download the demo and open it in a browser. Nothing is sent to a bot. For a live installation, use the [English steps](docs/USAGE.en.md) or [الخطوات بالعربي](docs/USAGE.ar.md). **V5 expects a paired project.** Keep the token in your private Script Properties. Never upload tokens, pairing URLs, spreadsheets or backups here.

نزّل المعاينة وافتحها بالمتصفح. حتى تشغّل البوت فعلياً، اتبع [خطوات الربط والتحديث](docs/USAGE.ar.md). **نسخة V5 تحتاج مشروع مربوط مسبقاً.** خَلِّ التوكن بخصائص مشروعك الخاص، ولا تنشر روابط الربط أو الجدول أو النسخ الاحتياطية.

## Everyday use · الاستخدام اليومي

| Input or button | Result | النتيجة |
|---|---|---|
| `-5000` | Prompts for an expense reason | يسألك عن سبب الصرف |
| `+150000 تصميم / متجر` | Records income under a project | يسجّل دخل المشروع |
| `-25000 تصميم / متجر` | Records a project cost, leaving 125,000 IQD net in this example | يسجّل التكلفة ويبقى صافي المشروع 125 ألف دينار |
| العمليات | Edit, delete or restore an entry | اختَر العملية للتعديل أو الحذف أو الاسترجاع |
| مستحقاتي | Collect a partial or full fee | قبض جزء أو كل أجر الشغل |
| المتاح للصرف | See the 30-day plan after reserves | يعرض المتاح بعد الحجز |

**Record a linked payment once.** When you use a payment button, the wallet is updated. A second signed message would duplicate the movement. Payments here are records of transactions you have already made.

**سجّل الدفعة مرة وحدة.** أزرار القبض والتسديد تحدّث المحفظة. لا تكرر نفس الدفعة برسالة ثانية. البوت يسجّل دفعاتك وما ينفّذ تحويلات مصرفية.

## Project history · تاريخ المشروع

The [release timeline](CHANGELOG.md) starts with the Python and SQLite bot, follows both early Apps Script variants and the button prototype, and ends at V5. The archive preserves original names, code, ZIPs, guides, screenshots, design files, build scripts and tests. The Git commits reconstruct the available snapshots in order. Their dates reflect the import.

[سجل التغييرات](CHANGELOG.md) يبدأ من «فلوسي» ببايثون وSQLite، ويمر بنسختَي غوغل والهاتف ونموذج الأزرار، لحد V5. الملفات الأصلية محفوظة بأسمائها. رُتّبت نسخ الكود المتوفرة بتسلسل التطوير، وتواريخ Git تخص رفع الأرشيف.

```sh
python3 tools/check.py
python3 tools/rebuild.py
git log --oneline -- apps-script/Code.gs
```

[Verification instructions and results · خطوات الفحص والنتائج](docs/TESTS.md)
