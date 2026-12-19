# Android architecture · بنية التطبيق

[Android](../README.md) · [الاختبارات](TESTING.md) · [التوثيق](../../docs/README.md)

The app runs on the phone. Flutter reads and writes a local ledger through `Store`. Kotlin provides Android-specific services. The optional V5 importer reads an exported file. There is no live dependency on the bot.

```mermaid
flowchart TD
  A["Flutter app"] --> H["Home and dialogs"]
  H --> S["Store"]
  H --> D["Financial rules"]
  H --> R["Monthly report rows"]
  S --> D
  S --> DB["SQLCipher"]
  S -->|Database key| N["Android bridge"]
  R --> D
  H -->|Reports and backups| N
  N --> K["Kotlin services"]
```

## خريطة المصدر

| المسؤولية | الملفات | متى تُعدّلها؟ |
|---|---|---|
| بدء التطبيق | [main.dart](../lib/main.dart) · [appearance.dart](../lib/ui/appearance.dart) | اللغة العربية والمظهر وتهيئة Flutter |
| الواجهة | [home_page.dart](../lib/ui/home_page.dart) · [dialogs](../lib/ui/dialogs/) · [التقويم](../lib/ui/calendar_page.dart) | التنقل والنماذج وعرض حالة السجل |
| قواعد الحساب | [finance.dart](../lib/domain/finance.dart) · [planning.dart](../lib/domain/planning.dart) · [extras.dart](../lib/domain/extras.dart) | رصيد المحافظ والعمولة والاستحقاقات والأهداف |
| العملة والمراجعة | [foreign.dart](../lib/domain/foreign.dart) · [safety.dart](../lib/domain/safety.dart) · [review.dart](../lib/domain/review.dart) | التحويل إلى الدينار، كشف التكرار، البحث ومراجعة الشهر |
| التخزين | [store.dart](../lib/storage/store.dart) | فتح القاعدة وترحيلها، حفظ الحركات والتدقيق والاستعادة |
| النقل من البوت | [export_v5.gs](../migration/export_v5.gs) · [v5_import.dart](../lib/storage/v5_import.dart) | مطابقة الإجمالي وتحويل الأرصدة إلى قيود افتتاحية أو تسويات |
| التقارير | [monthly_report.dart](../lib/reports/monthly_report.dart) · [ReportWriter.kt](../native/ReportWriter.kt) · [FinancialPdf.kt](../native/FinancialPdf.kt) | أعمدة التصدير، ملف Excel، تخطيط PDF والتصنيفات |
| خدمات أندرويد | [native_tools.dart](../lib/platform/native_tools.dart) · [MainActivity.kt](../native/MainActivity.kt) | طرفا قناة Flutter المسماة `com.durghamrabee.masarefi/tools` |
| النسخ والخصوصية | [DeviceSecrets.kt](../native/DeviceSecrets.kt) · [BackupCrypto.kt](../native/BackupCrypto.kt) · [AutoBackup.kt](../native/AutoBackup.kt) | مفتاح الجهاز والنسخة المحمولة والكتابة في مستند يختاره المستخدم |
| التكامل مع النظام | [ReminderReceiver.kt](../native/ReminderReceiver.kt) · [FinanceWidget.kt](../native/FinanceWidget.kt) · [res](../native/res/) | التذكيرات وأداة الشاشة والأيقونة |

## Follow one transfer

1. [EntryDialog](../lib/ui/dialogs/entry.dart) collects the amount, source, destination, date and fee. [Home](../lib/ui/home_page.dart) passes the resulting entry to `saveChecked`.
2. [Store.save](../lib/storage/store.dart) checks the active wallets, duplicate candidates and available balance on the transaction date and today. One database transaction stores the transfer. Audit triggers run in that transaction.
3. [balances](../lib/domain/finance.dart) debits the source by principal plus fee and credits the destination by principal. Only the fee enters spending. Deleted entries contribute zero.
4. `refresh` reloads the ledger and settings. The [calendar](../lib/ui/calendar_page.dart) and [export mapper](../lib/reports/monthly_report.dart) use the same entry model.

## Compatibility boundaries

- **Data** — schema 4 contains `wallets`, `entries`, `commitments`, `payments`, `settings` and `audit`. The app reads backup versions 2, 3 and 4. Keep the restore checks and [migration tests](../integration_test/storage_test.dart) aligned with schema changes.
- **V5 import** — the [cutover](../migration/README.md) creates a version 3 backup for the existing restore path. The app requests an empty ledger. The original export can contain private transaction history.
- **Reports** — both writers consume eight columns, an Arabic header, rows for the selected month and two totals. Change the [contract tests](../test/reports/monthly_report_test.dart) and native writers together if this layout changes.
- **Platform** — [bootstrap_android.sh](../scripts/bootstrap_android.sh) generates the Android project and copies Kotlin and resources. Changes under the generated directory disappear on regeneration. Keep the package ID and signing identity consistent across app updates.
