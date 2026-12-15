#!/usr/bin/env bash
# R8, non-debuggable UAT APK only. Ephemeral signature is solely for CI emulator.
set -euo pipefail
: "$ANDROID_HOME" "$ANDROID_SERIAL" "$RUNNER_TEMP" "$FINPOCKET_RC_VERSION_CODE" "$FINPOCKET_RC_VERSION_NAME"
TOOLS="$ANDROID_HOME/build-tools/36.0.0"
ADB="$ANDROID_HOME/platform-tools/adb"
PKG=com.finpocket.budget.uat
INPUT=app/build/outputs/apk/userAcceptance/app-userAcceptance-unsigned.apk
TMP="$(mktemp -d "$RUNNER_TEMP/finpocket-rc-smoke.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
test -s "$INPUT"
"$TOOLS/aapt" dump badging "$INPUT" > "$TMP/manifest.txt"
grep -F "package: name='$PKG' versionCode='$FINPOCKET_RC_VERSION_CODE' versionName='$FINPOCKET_RC_VERSION_NAME'" "$TMP/manifest.txt"
! grep -q application-debuggable "$TMP/manifest.txt"
# Generate disposable key; never export APK/key and never use production ID.
keytool -genkeypair -keystore "$TMP/ci.p12" -storetype PKCS12 -storepass ci-emulator-only -keypass ci-emulator-only -alias ci -keyalg RSA -keysize 2048 -validity 2 -dname "CN=FinPocket disposable emulator only" >/dev/null 2>&1
"$TOOLS/apksigner" sign --ks "$TMP/ci.p12" --ks-pass pass:ci-emulator-only --out "$TMP/uat.apk" "$INPUT"
"$TOOLS/apksigner" verify --verbose "$TMP/uat.apk"
"$ADB" -s "$ANDROID_SERIAL" install "$TMP/uat.apk"
python3 ci/rc_smoke_ui.py
"$ADB" -s "$ANDROID_SERIAL" uninstall "$PKG"
echo "PASS: non-debuggable R8 UAT first launch, budget write, process restart and persistent budget"
