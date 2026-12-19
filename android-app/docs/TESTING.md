# Verification · الاختبارات

[Android](../README.md) · [Architecture](ARCHITECTURE.md) · [Release checklist](RELEASE.ar.md) · [Repository checks](../../docs/TESTS.md)

## Which check covers my change?

| Change | Test or workflow | What it exercises |
|---|---|---|
| Arithmetic and planning | [Domain tests](../test/domain/) | IQD amounts, transfers, allocations, savings, debt limits, currency exchange and month review |
| Wallet form | [Widget tests](../test/ui/wallet_dialog_test.dart) | Save, cancel, reopen, rename, reject duplicate names and finish the route animation |
| Reports | [Row tests](../test/reports/monthly_report_test.dart) | Arabic headers, column order, totals, transfer fees, empty months, deleted entries and classification |
| Bot import | [V5 tests](../test/storage/v5_import_test.dart) | Reconcile the IQD and USD snapshot and reject an inconsistent total |
| Android storage and rendering | [Device test](../integration_test/storage_test.dart) | SQLCipher migration, backup round trip, rejected restores, linked payments, exchange reversal and PDF page rendering |
| Financial identities | [Lean model](../formal/Finance.lean) | Arithmetic propositions about transfers, fees, reserves, daily budget, reversals and payments |

## Local commands

After [bootstrapping Android](../README.md), run from `android-app/` with Flutter 3.50.3 and JDK 17.

```bash
flutter analyze --no-fatal-infos
flutter test
flutter test test/reports/monthly_report_test.dart
```

Run the integration test **only on a clean, disposable emulator**. The test creates a ledger, restores synthetic data and checks that invalid input leaves the previous state intact. The automated job uses Android API 35, Google APIs and x86_64. Confirm the test emulator ID with `flutter devices` and replace the example ID when needed.

```bash
flutter devices
flutter test integration_test/storage_test.dart -d emulator-5554
```

For the independent arithmetic model, use the Lean version in [lean-toolchain](../formal/lean-toolchain). From `android-app/` with Elan installed, run the following commands.

```bash
cd formal
lean --version
lean Finance.lean
```

## Continuous integration

Open [Actions](https://github.com/Durghamrabee/Masarefi/actions) and match the commit SHA before using a result. A successful debug build and a production signing check are separate outcomes.

| Workflow | Output |
|---|---|
| [Masarefi Android](../../.github/workflows/android-app.yml) | Analysis, Flutter tests and the temporary debug APK |
| [Android device tests](../../.github/workflows/android-device-test.yml) | One end-to-end test on the emulator |
| [Formal rules](../../.github/workflows/android-formal.yml) | Lean compilation and a check for proof placeholders |
| [Repository checks](../../.github/workflows/repository.yml) | Guide links, version references, archive integrity, offline tests, rebuilds and browser demos |
| [Signed release candidate](../../.github/workflows/android-release.yml) | Runs on the `android-app` branch with private configuration and verifies the three Android checks for the same commit |

Run the repository checks from the **repository root**. The first three commands use Python 3.12 and Node 24. For the optional browser suite see the [Chrome and Playwright requirements](../../docs/TESTS.md#rebuild).

```bash
python3 tools/check_repo.py
python3 tools/check.py
python3 tools/rebuild.py
```

## Baseline · مرجع المقارنة

تخص هذه النتائج [المصدر الأصلي للبناء 20](https://github.com/Durghamrabee/Masarefi/commit/027d0d2e47b34869b50cea7008ff6e69dcca4cc1) قبل إعادة ترتيب الملفات.

- نجح [بناء Debug والتحليل و26 اختباراً](https://github.com/Durghamrabee/Masarefi/actions/runs/49537765232) و[فحص Lean](https://github.com/Durghamrabee/Masarefi/actions/runs/49537765319).
- تعذّر تشغيل خدمة Dart في المحاولة الأولى، ثم نجح [اختبار المحاكي عند الإعادة](https://github.com/Durghamrabee/Masarefi/actions/runs/49537765667/attempts/2) في 19 كانون الأول 2026.
- توقف [مسار التوقيع](https://github.com/Durghamrabee/Masarefi/actions/runs/49537765288) عند خطوة التحقق من إعداد المفتاح الخاص. لا تتضمن هذه النتائج اعتماد نسخة توزيع.

للمراجعة الحالية راجع نتائج المعرّف نفسه في [سجل الفحوص](https://github.com/Durghamrabee/Masarefi/actions). تحقّق على هاتف اختباري من التحديث فوق إصدار سابق واستعادة نسخة مشفرة وظهور العربية في PDF وExcel والتنبيهات والكتابة إلى مزود الملفات. يغطي نموذج Lean القواعد الرياضية المكتوبة فيه فقط.
