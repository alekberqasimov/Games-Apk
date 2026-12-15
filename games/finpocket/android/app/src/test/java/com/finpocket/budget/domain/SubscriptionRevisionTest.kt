package com.finpocket.budget.domain
import java.time.*
import org.junit.Assert.*
import org.junit.Test

class SubscriptionRevisionTest{
    private val day=LocalDate.of(2026,1,31)
    private val now=Instant.parse("2026-01-31T12:00:00Z")
    private val p=ScheduledPayment("old","Synthetic subscription",EntryKind.EXPENSE,"cash","food",Money(1000,"AZN"),day,LocalTime.MIDNIGHT,ZoneOffset.UTC,Recurrence.MONTHLY)
    private val base=CalendarSnapshot(FinanceSnapshot(DemoBook(),PlanningBook()),listOf(p))
    private val revision=CalendarCommand.ReviseSubscription("old","new",LocalDate.of(2026,2,28),Money(1500,"AZN"))
    @Test fun splitKeepsPostedHistoryAndDoesNotDoubleForecast(){
        val posted=base.applyPreview(CalendarCommand.Post("old",day),now)
        val next=posted.applyPreview(revision,now)
        assertEquals(posted.finance,next.finance)
        assertEquals(posted.resolutions,next.resolutions)
        assertEquals(LocalDate.of(2026,2,27),next.payments.single{it.id=="old"}.endInclusive)
        val window=DateWindow(LocalDate.of(2026,2,1),LocalDate.of(2026,4,1))
        assertEquals(listOf(LocalDate.of(2026,2,28),LocalDate.of(2026,3,28)),next.review(window,now).map{it.occurrence.date})
        assertEquals(3000L,next.forecast("AZN",window,now).scheduled.expenses.minor)
    }
    @Test fun rejectsPastDateCurrencyChangeAndRepeatedRevision(){
        for(cmd in listOf(revision.copy(effective=day),revision.copy(amount=Money(1500,"USD")),revision.copy(newId="old"),revision.copy(amount=p.amount))){
            assertTrue(runCatching{base.applyPreview(cmd,now)}.isFailure)
        }
        val next=base.applyPreview(revision,now)
        assertTrue(runCatching{next.applyPreview(revision,now)}.isFailure)
    }
    @Test fun rejectsAlreadyResolvedFutureOccurrence(){
        val skipped=base.applyPreview(CalendarCommand.Skip("old",revision.effective),now)
        assertTrue(runCatching{skipped.applyPreview(revision,now)}.isFailure)
    }
}
