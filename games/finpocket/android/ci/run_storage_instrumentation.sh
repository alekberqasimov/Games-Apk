#!/usr/bin/env bash
# Disposable GitHub-hosted emulator. No personal device, signing key or ledger.
set -euo pipefail
CI_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$CI_DIR/utp_retry_policy.sh"
bash "$CI_DIR/test_utp_retry_policy.sh"
: "$ANDROID_HOME" "$RUNNER_TEMP"
test -c /dev/kvm
sudo chown "$(id -u):$(id -g)" /dev/kvm
SDK="$ANDROID_HOME/cmdline-tools/latest/bin"
EXPECTED_PAGE_SIZE="${FINPOCKET_EXPECTED_PAGE_SIZE:-4096}"
case "$EXPECTED_PAGE_SIZE" in
    4096) IMAGE_TAG=google_apis ;;
    16384) IMAGE_TAG=google_apis_ps16k ;;
    *) echo "Unsupported page-size test profile"; exit 1 ;;
esac
IMAGE="system-images;android-35;$IMAGE_TAG;x86_64"
# Retry only a failed official SDK archive download before the emulator starts.
# Keep the failure gate; never execute tests using a partially installed image.
SDK_LOG="$RUNNER_TEMP/finpocket-sdk-install.log"
for attempt in 1 2 3; do
    if "$SDK/sdkmanager" --sdk_root="$ANDROID_HOME" "platform-tools" "emulator" "$IMAGE" 2>&1 | tee "$SDK_LOG"; then
        break
    fi
    if [ "$attempt" -eq 3 ] || ! grep -Eiq 'Error on ZipFile|unknown archive|Connection reset|Read timed out|HTTP (429|502|503|504)|status code (429|502|503|504)|unexpected end of (file|stream)' "$SDK_LOG"; then
        echo "SDK installation failed; refusing to start instrumentation."
        exit 1
    fi
    cp "$SDK_LOG" "$RUNNER_TEMP/finpocket-sdk-install-attempt-$attempt.log"
    sleep "$((attempt * 30))"
done
test -s "$ANDROID_HOME/system-images/android-35/$IMAGE_TAG/x86_64/system.img"
test -s "$ANDROID_HOME/system-images/android-35/$IMAGE_TAG/x86_64/package.xml"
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
        # Disposable synthetic CI emulator only. Capture bounded OS crash / process
        # lifecycle evidence before shutdown. No notification payload or app data dump.
        timeout 15 "$ADB" -s "$ANDROID_SERIAL" logcat -b crash -d -t 500 > "$RUNNER_TEMP/finpocket-crash-buffer.log" 2>&1 || true
        timeout 15 "$ADB" -s "$ANDROID_SERIAL" logcat -b events -d -t 2000 -s am_crash am_anr am_kill am_proc_died am_low_memory > "$RUNNER_TEMP/finpocket-process-events.log" 2>&1 || true
        timeout 15 "$ADB" -s "$ANDROID_SERIAL" shell dumpsys activity exit-info com.finpocket.budget.test > "$RUNNER_TEMP/finpocket-test-exit-info.log" 2>&1 || true
        timeout 15 "$ADB" -s "$ANDROID_SERIAL" shell dumpsys activity exit-info com.finpocket.budget.uat > "$RUNNER_TEMP/finpocket-uat-exit-info.log" 2>&1 || true
        timeout 15 "$ADB" -s "$ANDROID_SERIAL" shell cat /proc/meminfo > "$RUNNER_TEMP/finpocket-emulator-memory.log" 2>&1 || true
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
    printf "Expected page size: %s\n" "$EXPECTED_PAGE_SIZE"
} | tee "$RUNNER_TEMP/finpocket-emulator-device.log"
ACTUAL_PAGE_SIZE="$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" shell getconf PAGE_SIZE | tr -d '\r[:space:]')"
ACTUAL_API="$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" shell getprop ro.build.version.sdk | tr -d '\r[:space:]')"
ACTUAL_ABI="$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" shell getprop ro.product.cpu.abi | tr -d '\r[:space:]')"
if [ "$ACTUAL_PAGE_SIZE" != "$EXPECTED_PAGE_SIZE" ] || [ "$ACTUAL_API" != 35 ] || [ "$ACTUAL_ABI" != x86_64 ]; then
    echo "Unexpected emulator environment; refusing runtime acceptance (page=$ACTUAL_PAGE_SIZE API=$ACTUAL_API ABI=$ACTUAL_ABI)."
    exit 1
fi
"$ADB" -s "$ANDROID_SERIAL" shell input keyevent 82
"$ADB" -s "$ANDROID_SERIAL" shell settings put global window_animation_scale 0
"$ADB" -s "$ANDROID_SERIAL" shell settings put global transition_animation_scale 0
"$ADB" -s "$ANDROID_SERIAL" shell settings put global animator_duration_scale 0
# The UTP host dependencies are resolved only when connected tests run.
# Retry only remote dependency failures BEFORE any instrumentation evidence.
# Preserve each attempt's log; do not refresh the already verified module cache.
LOG="$RUNNER_TEMP/finpocket-instrumentation.log"
RESULTS="app/build/outputs/androidTest-results/connected"
for attempt in 1 2 3; do
    ATTEMPT_LOG="$RUNNER_TEMP/finpocket-instrumentation-attempt-$attempt.log"
    if gradle --no-daemon --max-workers=1 --no-parallel --console=plain "-Pandroid.testInstrumentationRunnerArguments.finpocketExpectedPageSize=$EXPECTED_PAGE_SIZE" :app:connectedDebugAndroidTest 2>&1 | tee "$ATTEMPT_LOG"; then
        cp "$ATTEMPT_LOG" "$LOG"
        if [ "${FINPOCKET_RC_SMOKE:-0}" = 1 ]; then
            bash ci/run_end_user_smoke.sh 2>&1 | tee "$RUNNER_TEMP/finpocket-rc-smoke.log"
        fi
        exit 0
    fi
    cp "$ATTEMPT_LOG" "$LOG"
    # Retry only a classified pre-test dependency outage, never an actual or partial test.
    if ! can_retry_utp_failure "$LOG" "$RESULTS"; then
        echo "Test evidence or unclassified failure; refusing retry."
        exit 1
    fi
    if [ "$attempt" -eq 3 ]; then
        echo "Official UTP dependency resolution failed after three attempts."
        exit 1
    fi
    test "$(timeout 10 "$ADB" -s "$ANDROID_SERIAL" get-state)" = device
    sleep "$((attempt * 90))"
done
exit 1
