package com.finpocket.budget.domain

import java.time.*
import org.junit.Assert.*
import org.junit.Test

class ReleaseFinanceRegressionTest{
    @Test fun oneHundredThousandSyntheticRowsReconcilePureLedger(){
        val start=LocalDate.of(2020,1,1)
        val accounts=listOf(Account("cash","AZN",12345),Account("card","AZN"),Account("usd","USD"))
        val categories=listOf(Category("food",EntryKind.EXPENSE),Category("salary",EntryKind.INCOME))
        val rows=(0 until 100000).map{i->
            val date=start.plusDays((i%365).toLong())
            when(i%4){
                0->Entry("e$i",EntryKind.INCOME,"cash",Money(500,"AZN"),date,"salary")
                1->Entry("e$i",EntryKind.EXPENSE,"cash",Money(200,"AZN"),date,"food")
                2->Entry("e$i",EntryKind.TRANSFER,"cash",Money(100,"AZN"),date,destinationId="card")
                else->Entry("e$i",EntryKind.EXPENSE,"usd",Money(50,"USD"),date,"food")
            }
        }
        val ledger=Ledger(accounts,categories,rows)
        assertEquals(5_012_345L,ledger.balance("cash").minor)
        assertEquals(2_500_000L,ledger.balance("card").minor)
        assertEquals(-1_250_000L,ledger.balance("usd").minor)
        val totals=ledger.totals("AZN",start,start.plusDays(365))
        assertEquals(12_500_000L,totals.income.minor)
        assertEquals(5_000_000L,totals.expenses.minor)
        val report=AnalyticsMath.report(accounts,categories,rows,"AZN",DateWindow(start,start.plusDays(365)),AnalyticsPeriod.DAY)
        assertEquals(totals,report.actual)
        assertEquals(365,report.buckets.size)
    }
    @Test fun refundLinkedPurchaseCannotResolveScheduleOrSilentlyPostAgain(){
        val date=LocalDate.of(2025,1,1)
        val now=Instant.parse("2025-01-01T12:00:00Z")
        val purchase=Entry("manual",EntryKind.EXPENSE,"cash",Money(1000,"AZN"),date,"food")
        val b=JournalCommand.AddRefund("manual",Money(200,"AZN"),date,"refund").applyTo(DemoBook().putEntry(purchase,emptyMap()))
        val p=ScheduledPayment("rent","Plan",EntryKind.EXPENSE,"cash","food",Money(1000,"AZN"),date,LocalTime.MIDNIGHT,ZoneOffset.UTC,Recurrence.MONTHLY)
        val snap=CalendarSnapshot(FinanceSnapshot(b,PlanningBook()),listOf(p))
        val review=snap.review(DateWindow(date,date.plusDays(1)),now).single()
        assertEquals(OccurrenceState.CONFLICT,review.occurrence.state)
        assertTrue(review.possibleMatches.isEmpty())
        assertTrue(runCatching{snap.applyPreview(CalendarCommand.Match(p.id,date,purchase.id),now)}.isFailure)
        assertTrue(runCatching{snap.applyPreview(CalendarCommand.Post(p.id,date),now)}.isFailure)
        assertEquals(b,snap.applyPreview(CalendarCommand.Skip(p.id,date),now).finance.journal)
    }
    @Test fun transferAndRefundBalancesConserveCurrencyTotals(){
        val d=LocalDate.of(2025,1,1)
        val b=DemoBook().putEntry(Entry("i",EntryKind.INCOME,"cash",Money(10000,"AZN"),d,"salary"),emptyMap())
            .putEntry(Entry("e",EntryKind.EXPENSE,"cash",Money(4000,"AZN"),d,"food"),emptyMap())
            .putEntry(Entry("t",EntryKind.TRANSFER,"cash",Money(2000,"AZN"),d,destinationId="card"),emptyMap())
        val next=JournalCommand.AddRefund("e",Money(1000,"AZN"),d,"r").applyTo(b)
        assertEquals(5000L,next.ledger.balance("cash").minor)
        assertEquals(2000L,next.ledger.balance("card").minor)
        assertEquals(7000L,next.ledger.totals("AZN",d,d.plusDays(1)).net.minor)
    }
}
