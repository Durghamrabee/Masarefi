<p align="center">
  <img src="docs/assets/masarefi.svg" width="82" alt="مصاريفي">
</p>
<h1 align="center">مصاريفي · Masarefi</h1>
<p align="center" dir="rtl">تطبيق أندرويد عربي لتسجيل الدخل والمصروفات ومتابعة المحافظ والالتزامات بالدينار العراقي.</p>
<p align="center">An offline Android ledger with an Arabic interface, wallet transfers and monthly reports.</p>
<p align="center">
  <strong><a href="README.ar.md">دليل الاستخدام</a></strong> ·
  <strong><a href="android-app/README.md">Build Android</a></strong> ·
  <a href="CHANGELOG.md#android">سجل الإصدارات</a> ·
  <a href="apps-script/README.md">Telegram V5</a>
</p>

## Android

**[1.0.0-rc.6+20](android-app/pubspec.yaml)** · Flutter · Kotlin · SQLCipher · [Source ZIP](https://github.com/Durghamrabee/Masarefi/archive/refs/heads/main.zip)

<div dir="rtl">

آخر نسخة في المصدر هي مرشح الإصدار السادس، رقم البناء 20. تشمل التحقق من الأرصدة عند استرجاع التحويل، وفحص النسخ الاحتياطية، وإظهار العمولات في التقويم. يعرض تقرير PDF ملخص الصرف حسب التصنيف.

**إذا كان التطبيق مثبتاً على هاتفك،** احتفظ بنسخة مشفرة خارج الهاتف قبل أي تحديث. حزمة المصدر تضم الكود، وملف Debug مخصص للاختبار. راجع [دليل التحديث والتوقيع](android-app/docs/RELEASE.ar.md) قبل تثبيت أي ملف فوق سجلك الحالي.

</div>

| ما الذي تريد فعله؟ | Where to start |
|:---|:---|
| [إضافة محفظة وتسجيل أول حركة](README.ar.md#start) | [Wallets and transactions](README.ar.md#start) |
| [مراجعة الشهر وتصدير تقرير](README.ar.md#reports) | [PDF and Excel](README.ar.md#reports) |
| [نسخ بيانات الهاتف واستعادتها](README.ar.md#backup) | [Backup and restore](README.ar.md#backup) |
| [نقل الأرصدة من بوت V5](android-app/migration/README.md) | [V5 balance migration](android-app/migration/README.md) |
| [بناء التطبيق وتشغيل الاختبارات](android-app/README.md) | [Build, test and locate the APK](android-app/README.md) |
| [معرفة مكان كل جزء من الكود](android-app/docs/ARCHITECTURE.md) | [Code map and data flow](android-app/docs/ARCHITECTURE.md) |

### Development

The [Android project](android-app/) runs independently of Telegram and Google Sheets. Its ledger stays on the device. A user-selected document provider can receive an encrypted backup. This is a one-way copy.

The current source is a **release candidate**. [Android builds](https://github.com/Durghamrabee/Masarefi/actions/workflows/android-app.yml) provide temporary debug artifacts. Check the revision and signing certificate before installing an update. [Release history](https://github.com/Durghamrabee/Masarefi/releases) is separate from CI artifacts.

[Verification guide](android-app/docs/TESTING.md) · [All workflows](https://github.com/Durghamrabee/Masarefi/actions) · [Project documentation](docs/README.md)

## Telegram and earlier versions · البوت والأرشيف

<div dir="rtl">

ما زالت ملفات البوت وأدلته متاحة بمساراتها الأصلية. يمكن تجربة واجهة V5 في المتصفح ببيانات تجريبية. صور ذلك الإصدار تخص البوت.

</div>

[Telegram V5](apps-script/README.md) · [دليل البوت](apps-script/README.ar.md) · [V5 ZIP](https://github.com/Durghamrabee/Masarefi/raw/refs/heads/main/archive/Masarefi-5.zip) · [Ten archived versions](CHANGELOG.md#downloads) · [File index](docs/FILES.md) · [Archive checks](docs/TESTS.md)
