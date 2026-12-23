package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test

class RefundIntegrationTest{
    private val day=LocalDate.of(2025,1,31)
    private val purchase=Entry("purchase",EntryKind.EXPENSE,"cash",Money(10000,"AZN"),day,"food")
    private fun book()=DemoBook().putEntry(purchase,emptyMap())
    private fun refund(b:DemoBook,amount:Long,date:LocalDate=day.plusDays(1),id:String="refund")=
        JournalCommand.AddRefund(purchase.id,Money(amount,"AZN"),date,id).applyTo(b)
    @Test fun partialRefundCreditsWalletAndReducesExpenseNotIncome(){
        val b=refund(book(),3000,day)
        assertEquals(-7000L,b.ledger.balance("cash").minor)
        val t=b.ledger.totals("AZN",day,day.plusDays(1))
        assertEquals(0L,t.income.minor)
        assertEquals(7000L,t.expenses.minor)
        assertEquals(-7000L,t.net.minor)
        assertEquals(purchase.id,b.entries.single{it.kind==EntryKind.REFUND}.refundOf)
        assertEquals(2,b.audit.size)
    }
    @Test fun receiptMonthAndBudgetCannotCreateExtraCredit(){
        val b=refund(book(),3000)
        val window=DateWindow(day.plusDays(1),day.plusMonths(1).plusDays(1))
        val report=AnalyticsMath.report(b.accounts,b.categories,b.entries,"AZN",window,AnalyticsPeriod.MONTH)
        assertEquals(-3000L,report.actual.expenses.minor)
        assertEquals(3000L,report.actual.net.minor)
        assertEquals(-3000L,report.categories.single().amount.minor)
        val limit=BudgetLimit(BudgetPeriod(BudgetCycle.MONTH,day.plusDays(1)),Money(10000,"AZN"),"food")
        val usage=BudgetMath.evaluate(limit,b.accounts,b.categories,b.entries)
        assertEquals(0L,usage.spent.minor)
        assertEquals(10000L,usage.remaining.minor)
        assertEquals(-3000L,selectionTotals(JournalSelection(kind=EntryKind.REFUND).select(b)).single().expenses.minor)
        assertEquals(-3000L,CalendarMath.forecast("AZN",window,b.accounts,b.categories,b.entries,emptyList()).actual.expenses.minor)
    }
    @Test fun cumulativeCapIdentityAndImmutability(){
        val b=refund(book(),3000)
        val full=refund(b,7000,id="second")
        assertEquals(0L,full.ledger.balance("cash").minor)
        assertTrue(runCatching{refund(b,7001,id="excess")}.isFailure)
        assertTrue(runCatching{refund(b,100,id="refund")}.isFailure)
        assertTrue(runCatching{refund(full,1,id="third")}.isFailure)
        assertTrue(runCatching{b.deleteEntry(purchase.id)}.isFailure)
        assertTrue(runCatching{b.deleteEntry("refund")}.isFailure)
        assertTrue(runCatching{b.putEntry(purchase.copy(amount=Money(9000,"AZN")),emptyMap())}.isFailure)
    }
    @Test fun invalidCurrencyDateAndMissingOriginalRejected(){
        assertTrue(runCatching{JournalCommand.AddRefund(purchase.id,Money(100,"USD"),day).applyTo(book())}.isFailure)
        assertTrue(runCatching{refund(book(),100,day.minusDays(1))}.isFailure)
        assertTrue(runCatching{refund(book(),100,LocalDate.now().plusDays(1))}.isFailure)
        assertTrue(runCatching{refund(DemoBook(),100)}.isFailure)
    }
}
