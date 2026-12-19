# Documentation · دليل المستودع

[مصاريفي](../README.md) · [تاريخ المشروع](../CHANGELOG.md)

## Android

| الهدف | الدليل |
|---|---|
| الاستخدام والنسخ الاحتياطي | [دليل التطبيق](../README.ar.md) |
| جلب أرصدة البوت إلى هاتف جديد | [ترحيل V5](../android-app/migration/README.md) |
| تشغيل التطبيق محلياً | [Flutter and Android build](../android-app/README.md) |
| العثور على الكود المسؤول عن ميزة | [خريطة المصدر](../android-app/docs/ARCHITECTURE.md) |
| تشغيل الفحوص ومعرفة حدودها | [Testing](../android-app/docs/TESTING.md) · [مراجعة rc.6](../android-app/docs/REVIEW.ar.md) |
| توقيع تطبيق قابل للتحديث | [دليل الإصدار](../android-app/docs/RELEASE.ar.md) |
| مقارنة نسختين | [فهرس الأبنية](../CHANGELOG.md#android) · [التغييرات التفصيلية](../android-app/docs/HISTORY.ar.md) |

## Telegram and Floosi

The files in this directory document the original bot. The Android guides live beside the [app source](../android-app/).

| الهدف | الدليل |
|---|---|
| تشغيل البوت | [V5 بالعربية](USAGE.ar.md) · [English](USAGE.en.md) · [Apps Script](../apps-script/README.md) |
| استعراض المراحل القديمة | [الإصدارات العشرة](../CHANGELOG.md#downloads) · [فهرس الملفات](FILES.md) |
| التحقق من الأرشيف | [الاختبارات وإعادة البناء](TESTS.md) · [سجل الفحص السابق](verification.txt) · [SHA-256](../SHA256SUMS) |

## Maintenance

The [root changelog](../CHANGELOG.md) links each Android build to its source snapshot. When changing the version, update the two root guides, the Android README and the changelog from [pubspec.yaml](../android-app/pubspec.yaml). Run `python3 tools/check_repo.py` from the root to check guide links, build references and the archived files. Keep imports and signing credentials outside the checkout.
