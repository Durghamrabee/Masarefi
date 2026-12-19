# مصاريفي · Android

[الرئيسية](../README.md) · [دليل المستخدم](../README.ar.md) · [Architecture](docs/ARCHITECTURE.md) · [Tests](docs/TESTING.md) · [سجل التطوير](docs/HISTORY.ar.md) · [التوقيع والتحديث](docs/RELEASE.ar.md)

**`1.0.0-rc.6+20`** is the version in [pubspec.yaml](pubspec.yaml). The independently installable Android app uses Flutter, Kotlin and a local SQLCipher database. Package ID `com.durghamrabee.masarefi`. Database schema 4.

<div dir="rtl">

ابدأ من هذا المجلد لبناء التطبيق. يتولّى [سكربت التهيئة](scripts/bootstrap_android.sh) إنشاء مشروع Android ونسخ ملفات Kotlin والموارد إليه. تبقى المصادر الأصلية في [lib](lib/) و[native](native/). لا تعدّل النسخة المولّدة داخل `android/` لأن Git يتجاهلها.

</div>

## Build from a clean checkout

Use Flutter **3.50.3**, JDK **17**, an Android SDK configured for Flutter, Python 3 and Bash. The workflows use Linux. On Windows, use Git Bash with `python3` on the path. No Telegram token, Google project or signing secret is required for debug builds.

Run from the repository root. Resolve Android toolchain errors reported by `flutter doctor` before proceeding.

```bash
cd android-app
flutter doctor -v
bash scripts/bootstrap_android.sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

The APK is written to `android-app/build/app/outputs/flutter-apk/app-debug.apk` relative to the repository root. To run on a test device, use `flutter devices` and `flutter run -d DEVICE_ID` from the app directory.

### Subsequent builds

- **Dart edits** — reuse the generated folder. Run `flutter pub get` after a dependency change, then analyze, test and build.
- **Kotlin, resource, bootstrap or Flutter template changes** — regenerate the Android project. The bootstrap script refuses to overwrite an existing `android/`. Use a clean checkout or move the generated directory outside the project first, preserving any local changes.
- **CI builds** — open [Masarefi Android](https://github.com/Durghamrabee/Masarefi/actions/workflows/android-app.yml), select a successful run for the intended revision and look under **Artifacts → Masarefi-Android-debug**. Artifacts expire. An archive from the Code menu contains source files.

## Working with the project

| Task | Entry point |
|---|---|
| Trace a transaction from Flutter to SQLite | [Architecture](docs/ARCHITECTURE.md) |
| Run unit, widget, Android and Lean checks | [Verification](docs/TESTING.md) |
| Bring balances across from the Telegram bot | [V5 migration](migration/README.md) |
| Prepare an update with the original signing identity | [Release guide](docs/RELEASE.ar.md) |
| Inspect changes by version | [Build history](../CHANGELOG.md#android) · [Review of rc.6](docs/REVIEW.ar.md) |

Keep personal ledgers, exports, receipts and key material outside the repository. Test imports on an empty emulator. Restoring an app backup replaces the destination ledger.
