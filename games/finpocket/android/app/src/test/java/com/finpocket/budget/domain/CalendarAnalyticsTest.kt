package com.finpocket.budget.domain

import org.junit.Test

class CalendarAnalyticsTest {
    @Test fun reconciliation()=CalendarAnalyticsContract.reconciliation()
    @Test fun calendarAnchors()=CalendarAnalyticsContract.calendarAnchors()
    @Test fun timezone()=CalendarAnalyticsContract.timezone()
    @Test fun occurrenceIdentity()=CalendarAnalyticsContract.occurrenceIdentity()
    @Test fun forecast()=CalendarAnalyticsContract.forecast()
    @Test fun invalidAndOverflow()=CalendarAnalyticsContract.invalidAndOverflow()
}
