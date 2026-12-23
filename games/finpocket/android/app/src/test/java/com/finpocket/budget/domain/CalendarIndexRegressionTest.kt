package com.finpocket.budget.domain

import java.time.*
import org.junit.Assert.*
import org.junit.Test

class CalendarIndexRegressionTest {
    private val day=LocalDate.of(2026,12,1)
    private val now=Instant.parse("2026-12-15T12:00:00Z")
    private val window=DateWindow(day,day.plusMonths(1))
    private val book=DemoBook()
    private fun plan(id:String,amount:Long=100L)=ScheduledPayment(id,"Synthetic "+id,EntryKind.EXPENSE,
        "cash","food",Money(amount,"AZN"),day,LocalTime.NOON,ZoneOffset.UTC,Recurrence.MONTHLY)

    @Test fun hundredPlansAndFiveHundredEntriesReconcileExactly(){
        val rows=(0 until 500).map{Entry("manual-$it",EntryKind.EXPENSE,"cash",Money(1,"AZN"),day,"food")}
        val journal=book.copy(entries=rows)
        val plans=(0 until 100).map{plan("plan-$it")}
        val snapshot=CalendarSnapshot(FinanceSnapshot(journal,PlanningBook()),plans)
        val review=snapshot.review(window,now)
        assertEquals(100,review.size)
        assertTrue(review.all{it.occurrence.state==OccurrenceState.DUE})
        val forecast=snapshot.forecast("AZN",window,now)
        assertEquals(500L,forecast.actual.expenses.minor)
        assertEquals(10000L,forecast.scheduled.expenses.minor)
        assertEquals(10500L,forecast.projected.expenses.minor)
        assertEquals(review,snapshot.review(window,now))
    }

    @Test fun newSnapshotNeverReusesOldMatchOrResolutionIndex(){
        val p=plan("rent")
        val base=CalendarSnapshot(FinanceSnapshot(book,PlanningBook()),listOf(p))
        assertEquals(OccurrenceState.DUE,base.review(window,now).single().occurrence.state)
        val manual=Entry("manual",EntryKind.EXPENSE,"cash",Money(100,"AZN"),day,"food")
        val changed=base.applyPreview(JournalCommand.PutEntry(manual, emptyMap()))
        val match=changed.review(window,now).single()
        assertEquals(OccurrenceState.CONFLICT,match.occurrence.state)
        assertEquals(listOf(manual),match.possibleMatches)
        val resolved=changed.applyPreview(CalendarCommand.Match("rent",day,"manual"),now)
        assertEquals(OccurrenceState.POSTED,resolved.review(window,now).single().occurrence.state)
        assertEquals(0L,resolved.forecast("AZN",window,now).scheduled.expenses.minor)
        assertEquals(OccurrenceState.DUE,base.review(window,now).single().occurrence.state)
    }

    @Test fun reusedIndexKeepsBoundaryValidationAndClockSemantics(){
        val p=plan("a")
        val context=CalendarMath.OccurrenceIndex(book.accounts,book.categories,emptyList())
        assertEquals(OccurrenceState.UPCOMING,context.occurrences(p,window,Instant.EPOCH).single().state)
        assertEquals(OccurrenceState.DUE,context.occurrences(p,window,now).single().state)
        assertEquals(OccurrenceState.BLOCKED,context.occurrences(p,window,now,setOf("cash")).single().state)
        assertTrue(context.occurrences(p.copy(enabled=false),window,now).isEmpty())
        assertTrue(runCatching{CalendarMath.OccurrenceIndex(book.accounts,book.categories,listOf(
            Entry("invalid",EntryKind.EXPENSE,"missing",Money(1,"AZN"),day,"food")
        ))}.isFailure)
    }
}
