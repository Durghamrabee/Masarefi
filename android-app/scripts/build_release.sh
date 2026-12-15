#!/usr/bin/env bash
set -euo pipefail
: "${MASAREFI_RELEASE_KEYSTORE:?Missing private keystore path}"
: "${MASAREFI_STORE_PASSWORD:?Missing store password}"
: "${MASAREFI_KEY_ALIAS:?Missing signing alias}"
: "${MASAREFI_KEY_PASSWORD:?Missing key password}"
: "${MASAREFI_CERT_SHA256:?Missing expected certificate SHA256}"
test -f "$MASAREFI_RELEASE_KEYSTORE"
# The Flutter template is patched to never sign release builds with a debug key.
if [ ! -d android ]; then bash scripts/bootstrap_android.sh; fi
grep -Fq 'signingConfigs.findByName("masarefiRelease")' android/app/build.gradle.kts
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
apk=build/app/outputs/flutter-apk/app-release.apk
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
test -n "$sdk"
apksigner=$(find "$sdk/build-tools" -type f -name apksigner | sort -V | tail -1)
test -x "$apksigner"
report=$("$apksigner" verify --verbose --print-certs "$apk")
actual=$(printf '%s\n' "$report" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | tr '[:upper:]' '[:lower:]' | tr -d ':\r')
expected=$(printf '%s' "$MASAREFI_CERT_SHA256" | tr '[:upper:]' '[:lower:]' | tr -d ':[:space:]')
[[ "$expected" =~ ^[0-9a-f]{64}$ ]]
if [ "$actual" != "$expected" ]; then
  rm -f "$apk"
  echo "Release certificate mismatch" >&2
  exit 1
fi
mkdir -p dist
cp "$apk" dist/masarefi-release.apk
printf '%s\n' "$report" > dist/signature.txt
(cd dist && sha256sum masarefi-release.apk > SHA256SUMS)
