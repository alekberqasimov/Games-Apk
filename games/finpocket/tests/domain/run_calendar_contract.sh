#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
SRC=android/app/src/main/java/com/finpocket/budget/domain
TEST=android/app/src/test/java/com/finpocket/budget/domain
cat > "$TMP/Run.kt" <<'KOTLIN'
package com.finpocket.budget.domain
fun main() {
    val cases=listOf("reconciliation" to CalendarAnalyticsContract::reconciliation,"calendarAnchors" to CalendarAnalyticsContract::calendarAnchors,"timezone" to CalendarAnalyticsContract::timezone,"occurrenceIdentity" to CalendarAnalyticsContract::occurrenceIdentity,"forecast" to CalendarAnalyticsContract::forecast,"invalidAndOverflow" to CalendarAnalyticsContract::invalidAndOverflow)
    cases.forEach{(name,test)->test();println("PASS $name")}
    println("${cases.size}/${cases.size} passed")
}
KOTLIN
kotlinc "$SRC/Money.kt" "$SRC/Ledger.kt" "$SRC/AnalyticsMath.kt" "$SRC/CalendarMath.kt" "$TEST/CalendarAnalyticsContract.kt" "$TMP/Run.kt" -include-runtime -d "$TMP/smoke.jar"
java -jar "$TMP/smoke.jar"
