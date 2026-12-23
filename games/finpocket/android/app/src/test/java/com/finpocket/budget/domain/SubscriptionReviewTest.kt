package com.finpocket.budget.domain
import java.time.*
import org.junit.Assert.*
import org.junit.Test
class SubscriptionReviewTest{
    private val payment=ScheduledPayment("sub","Subscription",EntryKind.EXPENSE,"cash","food",Money(1000,"AZN"),LocalDate.of(2025,1,31),LocalTime.NOON,ZoneId.of("UTC"),Recurrence.MONTHLY)
    private val now=Instant.parse("2025-02-01T12:00:00Z")
    private fun snapshot(p:ScheduledPayment)=CalendarSnapshot(FinanceSnapshot(DemoBook(),PlanningBook()),listOf(p))
    @Test fun recurringExpenseIsSubscriptionAndMonthlyEndIsClamped(){
        assertTrue(payment.isSubscription())
        assertFalse(payment.copy(kind=EntryKind.INCOME).isSubscription())
        assertFalse(payment.copy(recurrence=Recurrence.ONCE).isSubscription())
        assertEquals(LocalDate.of(2025,2,28),snapshot(payment).nextSubscriptionDate(payment,now))
    }
    @Test fun pausedAndEndedPlansHaveNoNextDate(){
        val paused=payment.copy(enabled=false)
        val ended=payment.copy(endInclusive=payment.start)
        assertNull(snapshot(paused).nextSubscriptionDate(paused,now))
        assertNull(snapshot(ended).nextSubscriptionDate(ended,now))
    }
    @Test fun skippedOccurrenceNotShownAgain(){
        val next=LocalDate.of(2025,2,28)
        val snap=snapshot(payment).copy(resolutions=listOf(ScheduleResolution(payment.id,next,ScheduleDecision.SKIPPED,null,now.toEpochMilli())))
        assertEquals(LocalDate.of(2025,3,31),snap.nextSubscriptionDate(payment,now))
    }
}
