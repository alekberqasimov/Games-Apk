#!/usr/bin/env bash
# Returns success only for a recognized pre-instrumentation UTP dependency outage.
# A generic Gradle task failure is not evidence of an executed device test.
can_retry_utp_failure() {
    local log=$1 results=$2 xml
    if [ -d "$results" ]; then
        xml=$(find "$results" -type f -name '*.xml' -print -quit) || return 1
        [ -z "$xml" ] || return 1
    fi
    if grep -Eiq 'Starting [1-9][0-9]* tests|Tests on .* failed|There were failing tests|INSTRUMENTATION_(STATUS|RESULT|CODE)|(^|[[:space:]])Test failed([[:space:][:punct:]]|$)|tests completed, [1-9][0-9]* failed|^[^>]+ > .+ FAILED[[:space:]]*$' "$log"; then
        return 1
    fi
    grep -Eq 'Could not resolve all files for configuration.*_internal-unified-test-platform|Could not resolve .*utp|Could not resolve .*testing.platform' "$log" &&
        grep -Eq 'status code (429|502|503|504)|Too Many Requests' "$log"
}
