# Release history · سجل الإصدارات

[Home](README.md) · [العربية](README.ar.md) · [Files / الملفات](docs/FILES.md) · [Tests / التجارب](docs/TESTS.md)

<a id="downloads"></a>

## Download by version · تنزيل كل نسخة

**[V5 package · حزمة V5](https://github.com/Durghamrabee/Masarefi/raw/refs/heads/main/archive/Masarefi-5.zip)** &nbsp; · &nbsp; [Full archive · الأرشيف الكامل](https://github.com/Durghamrabee/Masarefi/archive/refs/heads/main.zip)

Select a version for release notes or the file count to see what was added. **ZIP** includes the entire repository at that stage, including previous versions.

<p dir="rtl">اضغط على اسم النسخة لقراءة التعديلات، أو على عدد الملفات لتصفّح ما أُضيف فيها. ملف ZIP يضم المستودع كما كان بتلك المرحلة مع النسخ السابقة.</p>

| Version · النسخة | Files · الملفات | ZIP |
|:---|:---:|:---:|
| [Floosi Python · فلوسي بايثون](#floosi-python) | [12](docs/FILES.md#files-floosi-python) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/floosi-python.zip) |
| [Floosi Google · فلوسي غوغل](#floosi-google) | [4](docs/FILES.md#files-floosi-google) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/floosi-google.zip) |
| [Floosi Mobile · فلوسي للهاتف](#floosi-mobile) | [1](docs/FILES.md#files-floosi-mobile) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/floosi-mobile.zip) |
| [V2 · التسجيل والميزانية](#v2) | [4](docs/FILES.md#files-v2) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v2.zip) |
| [V3 · المحافظ والتقارير](#v3) | [13](docs/FILES.md#files-v3) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v3.zip) |
| [V3.1 · الرد السريع](#v31) | [31](docs/FILES.md#files-v3-1) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v3.1.zip) |
| [V3.2 · أرباح المشاريع](#v32) | [21](docs/FILES.md#files-v3-2) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v3.2.zip) |
| [Buttons · نموذج الأزرار](#buttons) | [5](docs/FILES.md#files-buttons-prototype) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/buttons-prototype.zip) |
| [V4 · الواجهة والاشتراكات](#v4) | [16](docs/FILES.md#files-v4) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v4.zip) |
| [V5 · التخطيط المالي](#v5) | [36](docs/FILES.md#files-v5) | [ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/tags/v5.zip) |

The commits show changes between saved versions. Their dates reflect the archive import. The original editing history between versions is unavailable. Compare the eight Apps Script versions using [the same file](apps-script/Code.gs). **Buttons** is an offline prototype.

<p dir="rtl">روابط التعديلات تعرض الفروقات بين النسخ المحفوظة. التواريخ تخص رفع الأرشيف، وسجلّ التعديلات بين النسخ غير متوفر. تگدر تقارن نسخ السكربت الثماني عبر ملف واحد. نموذج الأزرار يشتغل محلياً.</p>

## Floosi Python

Python and SQLite for a personal Telegram account. Signed amounts, pending reasons, Arabic numerals, budgeting, backups, CSV and calendar-year reports. Includes the launchers and service unit.

<p dir="rtl">بوت بايثون مع SQLite لحساب شخصي، الإشارات والأرقام العربية والسبب المعلّق والميزانية والنسخ الاحتياطي وتصدير التقارير السنوية.</p>

[Code · الكود](archive/floosi/floosi.py) · [Guide · الدليل](archive/floosi/README.md) · [PYZ](archive/Floosi.pyz) · [Demo · المعاينة](archive/Floosi-2027-example.html) · [Test · اختبار](archive/floosi/test_floosi.py)

[`floosi-python`](https://github.com/Durghamrabee/Masarefi/tree/floosi-python) · [Changes · التعديلات · 87f188f](https://github.com/Durghamrabee/Masarefi/commit/87f188f687ea9fa3a7761535fd85154848ee1c84) · [Files · الملفات](docs/FILES.md#files-floosi-python) · [↑](#downloads)

## Floosi Google

Spreadsheet-bound Apps Script, setup menu, private pairing and scheduled polling. The original ZIP includes both the Python files and this Google script.

<p dir="rtl">سكريبت مرتبط بجدول غوغل مع قائمة للإعداد وربط خاص وفحص دوري. تضم الحزمة أيضاً ملفات بايثون.</p>

[Code · الكود](archive/Floosi-Google.txt) · [Guide · الدليل](archive/floosi/README.md) · [ZIP](archive/Floosi-2027.zip) · [Test · اختبار](archive/floosi/test_google.cjs)

[`floosi-google`](https://github.com/Durghamrabee/Masarefi/tree/floosi-google) · [Changes · التعديلات · a0ba903](https://github.com/Durghamrabee/Masarefi/commit/a0ba90309e90d2f530280d81c1fdee437cec3fe3) · [Files · الملفات](docs/FILES.md#files-floosi-google) · [↑](#downloads)

## Floosi Mobile

Standalone setupMobile creates the private spreadsheet and establishes the project properties used by later upgrades.

<p dir="rtl">إعداد مشروع مستقل من الهاتف وإنشاء الجدول وربط المالك وحفظ خصائص المشروع للتحديثات التالية.</p>

[Code · الكود](archive/Floosi-Mobile.txt) · [Test · اختبار](tools/test-mobile.cjs)

[`floosi-mobile`](https://github.com/Durghamrabee/Masarefi/tree/floosi-mobile) · [Changes · التعديلات · 5643781](https://github.com/Durghamrabee/Masarefi/commit/564378171a49fcdd616d0f063edc2f56d5210eaf) · [Files · الملفات](docs/FILES.md#files-floosi-mobile) · [↑](#downloads)

## V2

Preserves the original Telegram message time in Baghdad. Adds category buttons, search, changes and reversals, budgets, goals, debt records and optional direct delivery.

<p dir="rtl">اعتماد توقيت رسالة المبلغ ببغداد وإضافة أزرار التصنيف والبحث والتعديل والاسترجاع والميزانية والأهداف والديون والاستقبال المباشر الاختياري.</p>

[Code · الكود](archive/Masarefi-V2.txt) · [Guide · الدليل](archive/Masarefi-Guide.txt) · [ZIP](archive/Masarefi-V2.zip) · [Test · اختبار](archive/Masarefi-test.cjs)

[`v2`](https://github.com/Durghamrabee/Masarefi/tree/v2) · [Changes · التعديلات · c87bf82](https://github.com/Durghamrabee/Masarefi/commit/c87bf823d8396f3f1e62efaa4ead02c26e3e2aad) · [Files · الملفات](docs/FILES.md#files-v2) · [↑](#downloads)

## V3

Multiple wallets, internal transfers, exchange rates, bills, dashboard, annual PDF, backups and optional media review.

<p dir="rtl">محافظ متعددة وتحويل داخلي وسعر صرف والتزامات ولوحة تحكم وملف سنوي ونسخ احتياطي ومراجعة وسائط اختيارية.</p>

[Code · الكود](archive/Masarefi-V3.txt) · [Guide · الدليل](archive/Masarefi-V3-Guide.txt) · [ZIP](archive/Masarefi-V3.zip) · [Demo · المعاينة](archive/Masarefi-Demo.html) · [Test · اختبار](archive/Masarefi-V3-test.cjs)

[`v3`](https://github.com/Durghamrabee/Masarefi/tree/v3) · [Changes · التعديلات · d783bad](https://github.com/Durghamrabee/Masarefi/commit/d783bad0da8fbae9b50e133292d8e875a9a20bc8) · [Files · الملفات](docs/FILES.md#files-v3) · [↑](#downloads)

## V3.1

Fast path for common signed entries, a short-lived balance cache, deployment checks, duplicate handling and the speed command.

<p dir="rtl">تسريع الإدخال وحفظ ملخص رصيد مؤقت وفحص النشر ومعالجة الرسائل المكررة وأمر سرعة.</p>

[Code · الكود](archive/Masarefi-Fast.txt) · [Guide · الدليل](archive/Masarefi-Fast-Guide.txt) · [ZIP](archive/Masarefi-Fast.zip) · [Test · اختبار](archive/Masarefi-Fast-test.cjs) · [Commands · الأوامر](archive/Masarefi-Commands-3.1.pdf)

[`v3.1`](https://github.com/Durghamrabee/Masarefi/tree/v3.1) · [Changes · التعديلات · 331d27b](https://github.com/Durghamrabee/Masarefi/commit/331d27bba9e1c4fe43bef4c8cd6292beb51600ed) · [Files · الملفات](docs/FILES.md#files-v3-1) · [↑](#downloads)

## V3.2

Work income by type and project, costs, receivables, partial collection and daily and monthly averages. Replaces the salary countdown with a spending estimate.

<p dir="rtl">مصادر الدخل وتكاليف المشاريع والأجور المستحقة والقبض الجزئي والمتوسطات وتقدير المدة اللي يكفيها الرصيد.</p>

[Code · الكود](archive/Masarefi-3.2.txt) · [Guide · الدليل](archive/Masarefi-3.2-Guide.txt) · [ZIP](archive/Masarefi-3.2.zip) · [Demo · المعاينة](archive/Masarefi-3.2-demo.html) · [Test · اختبار](archive/Masarefi-3.2-test.cjs) · [Commands · الأوامر](archive/Masarefi-Commands-3.2.pdf)

[`v3.2`](https://github.com/Durghamrabee/Masarefi/tree/v3.2) · [Changes · التعديلات · a573dcc](https://github.com/Durghamrabee/Masarefi/commit/a573dcce6b3d8d7b5baa42dd19da5baff8250b3c) · [Files · الملفات](docs/FILES.md#files-v3-2) · [↑](#downloads)

## Buttons

Offline interaction prototype with numbered records, numeric keypad, confirmation and undo. Includes the bot avatar.

<p dir="rtl">نموذج تفاعلي محلي بترقيم متسلسل ولوحة أرقام وتأكيد الحذف والتراجع، مع صورة البوت.</p>

[Code · الكود](archive/Masarefi-Buttons.html) · [Test · اختبار](archive/workbuttons/verify.py) · [Avatar · الصورة](archive/generated_images/exec-1d676e33-29e3-4c2f-8fb0-0619756e322e.png)

[`buttons-prototype`](https://github.com/Durghamrabee/Masarefi/tree/buttons-prototype) · [Changes · التعديلات · c726158](https://github.com/Durghamrabee/Masarefi/commit/c7261586fc87e1a9c5e5c4f4b9545136f934faab) · [Files · الملفات](docs/FILES.md#files-buttons-prototype) · [↑](#downloads)

## V4

Connects the button interface to the ledger. Adds private launch links, stable display numbers, linked installments, monthly and annual subscriptions, debt directions, restore checks and stale-session protection.

<p dir="rtl">ربط الأزرار بالسجل وإضافة روابط فتح خاصة وترقيم العمليات والدفعات الجزئية والاشتراكات الشهرية والسنوية والديون بالاتجاهين وفحص الاسترجاع والجلسات.</p>

[Code · الكود](archive/Masarefi-4.txt) · [Guide · الدليل](archive/Masarefi-4-Guide.txt) · [ZIP](archive/Masarefi-4.zip) · [Demo · المعاينة](archive/Masarefi-4-demo.html) · [Test · اختبار](archive/Masarefi-4-test.cjs)

[`v4`](https://github.com/Durghamrabee/Masarefi/tree/v4) · [Changes · التعديلات · 1a1f8ed](https://github.com/Durghamrabee/Masarefi/commit/1a1f8ed2706a2ef94df526b36baded60e4290232) · [Files · الملفات](docs/FILES.md#files-v4) · [↑](#downloads)

## V5

Adds a 30-day cash plan, spending comparisons, reminders, adjustable income allocation, an interactive calendar, USD subscriptions and savings estimates.

<p dir="rtl">إضافة المتاح لـ30 يوم وتحليل الصرف والتنبيهات وتوزيع الدخل والتقويم واشتراكات الدولار وتقدير التوفير.</p>

[Code · الكود](archive/Masarefi-5.txt) · [Guide · الدليل](archive/Masarefi-5-Guide.pdf) · [ZIP](archive/Masarefi-5.zip) · [Demo · المعاينة](archive/Masarefi-5-demo.html) · [Test · اختبار](archive/Masarefi-5-test.cjs)

[`v5`](https://github.com/Durghamrabee/Masarefi/tree/v5) · [Changes · التعديلات · a9e4b16](https://github.com/Durghamrabee/Masarefi/commit/a9e4b16f0ce6855b664b02bd5b645bc4842e5af8) · [Files · الملفات](docs/FILES.md#files-v5) · [↑](#downloads)

## Compare releases · مقارنة الإصدارات

```sh
git log --oneline -- apps-script/Code.gs
git diff 1a1f8ed a9e4b16 -- apps-script/Code.gs
git diff --no-index archive/Masarefi-Fast.txt archive/Masarefi-3.2.txt
```

The command PDFs reflect the versions named in each file. In V4 and V5, choose a record through the buttons for edits and deletions.

أدلّة الأوامر تخص النسخ المسمّاة بالملفات. من V4 فصاعداً اختَر الحركة من الأزرار للتعديل والحذف.
