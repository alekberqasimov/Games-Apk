#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/utp_retry_policy.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
log="$tmp/gradle.log"
results="$tmp/results"
mkdir "$results"
remote_failure() {
    printf '%s\n' '> Task :app:connectedDebugAndroidTest FAILED' "Could not resolve all files for configuration ':app:_internal-unified-test-platform-android-test-plugin-host-additional-test-output'." 'Received status code 429 from server: Too Many Requests' > "$log"
}
assert_blocked() {
    if can_retry_utp_failure "$log" "$results"; then
        echo "Unexpected retry: $1" >&2
        exit 1
    fi
}
remote_failure
can_retry_utp_failure "$log" "$results"
for marker in 'Starting 1 tests on emulator' 'INSTRUMENTATION_STATUS: test=example' 'Test failed: assertion' 'com.example.StorageTest > migration[emulator] FAILED' '10 tests completed, 1 failed' 'There were failing tests'; do
    remote_failure
    printf '%s\n' "$marker" >> "$log"
    assert_blocked "$marker"
done
remote_failure
touch "$results/TEST-Storage.xml"
assert_blocked 'existing XML'
rm "$results/TEST-Storage.xml"
printf '%s\n' '> Task :app:connectedDebugAndroidTest FAILED' 'Received status code 429' > "$log"
assert_blocked 'unrelated HTTP failure'
printf '%s\n' 'Could not resolve all files for configuration _internal-unified-test-platform' 'status code 401' > "$log"
assert_blocked 'not transient'
echo 'UTP retry policy: 10/10 cases passed'
