#!/usr/bin/env bash
# Disposable GitHub-hosted emulator. No personal device, signing key or ledger.
set -euo pipefail
: "$ANDROID_HOME" "$RUNNER_TEMP"
test -c /dev/kvm
sudo chown "$(id -u):$(id -g)" /dev/kvm
SDK="$ANDROID_HOME/cmdline-tools/latest/bin"
IMAGE="system-images;android-35;google_apis;x86_64"
"$SDK/sdkmanager" --sdk_root="$ANDROID_HOME" "platform-tools" "emulator" "$IMAGE"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
ADB="$ANDROID_HOME/platform-tools/adb"
EMU="$ANDROID_HOME/emulator/emulator"
test -x "$ADB"
test -x "$EMU"
"$ADB" version
"$ADB" start-server

# Both avdmanager and emulator must agree on the registry and content paths.
# Keep the current and legacy lookup paths unambiguous on hosted runners.
unset ANDROID_SDK_HOME
export ANDROID_USER_HOME="$RUNNER_TEMP/finpocket-android-user"
export ANDROID_EMULATOR_HOME="$ANDROID_USER_HOME"
export ANDROID_AVD_HOME="$ANDROID_USER_HOME/avd"
mkdir -p "$ANDROID_AVD_HOME"
AVD=finpocket_ci
AVD_DATA="$ANDROID_AVD_HOME/$AVD.avd"
export ANDROID_SERIAL=emulator-5554
printf '%s\n' no | "$SDK/avdmanager" create avd -n "$AVD" -k "$IMAGE" -p "$AVD_DATA" --force 2>&1 | tee "$RUNNER_TEMP/finpocket-avd-create.log"
"$SDK/avdmanager" list avd | tee "$RUNNER_TEMP/finpocket-avd-list.log"
"$EMU" -list-avds | tee "$RUNNER_TEMP/finpocket-emulator-list.log"
test -s "$ANDROID_AVD_HOME/$AVD.ini"
test -s "$AVD_DATA/config.ini"
grep -Fx "$AVD" "$RUNNER_TEMP/finpocket-emulator-list.log"
"$EMU" -accel-check

"$EMU" -avd "$AVD" -port 5554 -accel on -no-window -no-audio -no-boot-anim -no-snapshot -gpu software > "$RUNNER_TEMP/finpocket-emulator.log" 2>&1 &
EMU_PID=$!
cleanup() {
    local rc=$?
    trap - EXIT
    if [ "$rc" -ne 0 ]; then
        tail -n 120 "$RUNNER_TEMP/finpocket-emulator.log" >&2 || true
        "$ADB" devices -l >&2 || true
    fi
    timeout 15 "$ADB" -s "$ANDROID_SERIAL" logcat -d -s AndroidRuntime:E > "$RUNNER_TEMP/finpocket-runtime-errors.log" 2>&1 || true
    timeout 15 "$ADB" -s "$ANDROID_SERIAL" emu kill >/dev/null 2>&1 || true
    kill "$EMU_PID" 2>/dev/null || true
    wait "$EMU_PID" 2>/dev/null || true
    exit "$rc"
}
trap cleanup EXIT

# Reject a dead emulator immediately; wait only for the intended serial.
ready=false
for i in $(seq 1 120); do
    if ! kill -0 "$EMU_PID" 2>/dev/null; then
        echo "Emulator exited before boot; see emulator.log" >&2
        exit 1
    fi
    if [ "$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" get-state 2>/dev/null || true)" = device ] &&
       [ "$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)" = 1 ] &&
       timeout 10 "$ADB" -s "$ANDROID_SERIAL" shell pm path android | grep -q '^package:'; then
        ready=true
        break
    fi
    sleep 5
done
test "$ready" = true
{
    "$ADB" devices -l
    "$ADB" -s "$ANDROID_SERIAL" shell getprop ro.build.version.sdk
    "$ADB" -s "$ANDROID_SERIAL" shell getprop ro.product.cpu.abi
    "$ADB" -s "$ANDROID_SERIAL" shell getconf PAGE_SIZE
} | tee "$RUNNER_TEMP/finpocket-emulator-device.log"
"$ADB" -s "$ANDROID_SERIAL" shell input keyevent 82
"$ADB" -s "$ANDROID_SERIAL" shell settings put global window_animation_scale 0
"$ADB" -s "$ANDROID_SERIAL" shell settings put global transition_animation_scale 0
"$ADB" -s "$ANDROID_SERIAL" shell settings put global animator_duration_scale 0
gradle --no-daemon --console=plain :app:connectedDebugAndroidTest 2>&1 | tee "$RUNNER_TEMP/finpocket-instrumentation.log"
