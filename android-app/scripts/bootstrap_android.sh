set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flutter create --platforms=android --org com.durghamrabee --project-name masarefi --no-pub "$tmp"
if [ -e android ]; then
  echo "android already exists; remove only if you intend to regenerate it" >&2
  exit 1
fi
cp -R "$tmp/android" ./android
cp native/MainActivity.kt android/app/src/main/kotlin/com/durghamrabee/masarefi/MainActivity.kt
python3 - <<'PY'
from pathlib import Path
p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text().replace('android:label="masarefi"', 'android:label="مصاريفي"')
s = s.replace('<application', '<application android:allowBackup="false"', 1)
p.write_text(s)
PY
