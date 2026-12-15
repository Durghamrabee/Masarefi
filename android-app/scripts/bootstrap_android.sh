set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flutter create --platforms=android --org com.durghamrabee --project-name masarefi --no-pub "$tmp"
if [ -e android ]; then
  echo "android already exists; remove only if you intend to regenerate it" >&2
  exit 1
fi
cp -R "$tmp/android" ./android
cp native/*.kt android/app/src/main/kotlin/com/durghamrabee/masarefi/
cp -R native/res/. android/app/src/main/res/
python3 - <<'PY'
from pathlib import Path
p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text().replace('android:label="masarefi"', 'android:label="مصاريفي"')
s = s.replace('<application', '<application android:allowBackup="false"', 1)
s = s.replace('<application', '<uses-permission android:name="android.permission.USE_BIOMETRIC"/>\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n    <application', 1)
s = s.replace('</application>', '''<receiver android:name=".ReminderReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>
        <receiver android:name=".FinanceWidget" android:exported="false" android:label="مصاريفي">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/finance_widget_info"/>
        </receiver>
    </application>''')
p.write_text(s)
PY
