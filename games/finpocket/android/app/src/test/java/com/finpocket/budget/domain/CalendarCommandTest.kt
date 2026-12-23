package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test
import java.time.*

class CalendarCommandTest {
    private val date=LocalDate.of(2026,12,14)
    private val now=Instant.parse("2026-12-14T12:00:00Z")
    private val window=DateWindow(date,date.plusDays(2))
    private fun schedule(id:String="rent")=ScheduledPayment(id,"Synthetic rent",EntryKind.EXPENSE,"cash","other",
        Money(1500,"AZN"),date,LocalTime.of(10,0),ZoneOffset.UTC,Recurrence.DAILY)
    private fun initial()=CalendarSnapshot(FinanceSnapshot(DemoBook(),PlanningBook()))

    @Test fun memoryPostAndSkipReconcileWithoutAutomaticPosting() {
        val ready=initial().applyPreview(CalendarCommand.Add(schedule()),now)
        assertTrue(ready.finance.journal.entries.isEmpty())
        assertEquals(3000L,ready.filteredForecast("AZN",window,now,null).projected.expenses.minor)
        assertTrue(runCatching{ready.applyPreview(CalendarCommand.Post("rent",date.plusDays(1)),now)}.isFailure)
        val posted=ready.applyPreview(CalendarCommand.Post("rent",date),now)
        assertEquals(1500L,posted.filteredReport("AZN",window,AnalyticsPeriod.DAY,null).actual.expenses.minor)
        assertEquals(3000L,posted.filteredForecast("AZN",window,now,null).projected.expenses.minor)
        assertTrue(runCatching{posted.applyPreview(CalendarCommand.Post("rent",date),now)}.isFailure)
        val skipped=posted.applyPreview(CalendarCommand.Skip("rent",date.plusDays(1)),now)
        assertEquals(1500L,skipped.filteredForecast("AZN",window,now,null).projected.expenses.minor)
        assertEquals(0L,skipped.filteredReport("USD",window,AnalyticsPeriod.DAY,null).actual.expenses.minor)
        assertEquals(1,skipped.finance.journal.audit.size)
        assertEquals(setOf("scheduled:rent:2026-12-14"),skipped.scheduledEntryIds)
    }

    @Test fun exactCategoryAndManualMatchingUseWholeJournal() {
        val manual=Entry("manual",EntryKind.EXPENSE,"cash",Money(1500,"AZN"),date,"other")
        val withManual=initial().applyPreview(JournalCommand.PutEntry(manual,emptyMap()))
        val ready=withManual.applyPreview(CalendarCommand.Add(schedule()),now)
        assertEquals(OccurrenceState.CONFLICT,ready.review(window,now).first().occurrence.state)
        assertEquals(1500L,ready.filteredReport("AZN",window,AnalyticsPeriod.DAY,"other").actual.expenses.minor)
        assertEquals(0L,ready.filteredForecast("AZN",window,now,"food").projected.expenses.minor)
        assertTrue(runCatching{ready.applyPreview(CalendarCommand.Post("rent",date),now)}.isFailure)
        val matched=ready.applyPreview(CalendarCommand.Match("rent",date,"manual"),now)
        assertEquals(withManual.finance,matched.finance)
        assertTrue(runCatching{matched.applyPreview(JournalCommand.DeleteEntry("manual"))}.isFailure)
        assertTrue(runCatching{matched.applyPreview(JournalCommand.DeleteAccount("cash"))}.isFailure)
        val paused=matched.applyPreview(CalendarCommand.Enable("rent",false),now)
        assertEquals(1,paused.resolutions.size)
        assertTrue(paused.review(window,now).isEmpty())
    }

    @Test fun boundedPeriodWindowsAndLeapDay() {
        val leap=LocalDate.of(2024,2,29)
        assertEquals(DateWindow(LocalDate.of(2024,2,1),LocalDate.of(2024,3,1)),analyticsWindow(leap,AnalyticsPeriod.MONTH))
        assertEquals(LocalDate.of(2024,2,26),analyticsWindow(leap,AnalyticsPeriod.WEEK).start)
        assertEquals(LocalDate.of(2025,2,28),moveAnalyticsAnchor(leap,AnalyticsPeriod.YEAR,1))
        assertEquals(LocalDate.of(2101,1,1),analyticsWindow(LAST_FINANCE_DAY,AnalyticsPeriod.WEEK).endExclusive)
        assertEquals(FIRST_FINANCE_DAY,moveAnalyticsAnchor(FIRST_FINANCE_DAY,AnalyticsPeriod.YEAR,-1))
        assertEquals(LAST_FINANCE_DAY,moveAnalyticsAnchor(LAST_FINANCE_DAY,AnalyticsPeriod.MONTH,1))
    }
}
