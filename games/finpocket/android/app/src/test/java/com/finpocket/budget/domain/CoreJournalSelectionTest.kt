package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test
class CoreJournalSelectionTest {
    private val day=LocalDate.of(2026,12,15)
    private fun fixture():DemoBook=DemoBook().copy(
        categories=DemoBook().categories+Category("child",EntryKind.EXPENSE,"food"),
        entries=listOf(
            Entry("i",EntryKind.INCOME,"cash",Money(10000,"AZN"),day,"salary"),
            Entry("e",EntryKind.EXPENSE,"cash",Money(2500,"AZN"),day,"child"),
            Entry("t",EntryKind.TRANSFER,"cash",Money(1000,"AZN"),day,null,"card"),
            Entry("u",EntryKind.EXPENSE,"usd",Money(500,"USD"),day.minusDays(1),"other")
        )
    )
    @Test fun initialStockNotIncomeAndStableIdentity(){
        val command=JournalCommand.AddAccount("New","AZN",12345,"new-wallet")
        val original=DemoBook()
        val next=command.applyTo(original)
        assertEquals(next,command.applyTo(original))
        assertEquals(12345L,next.ledger.balance(command.id).minor)
        assertEquals(0L,next.ledger.totals("AZN",day,day.plusDays(1)).income.minor)
        assertTrue(runCatching{command.applyTo(next)}.isFailure)
        assertTrue(runCatching{next.deleteAccount(command.id)}.isFailure)
    }
    @Test fun signedOpeningParsing(){
        assertEquals(-1234L,DemoBook.parseOpening("-12,34","AZN"))
        assertEquals(0L,DemoBook.parseOpening("","AZN"))
        assertTrue(runCatching{DemoBook.parseOpening("1.001","AZN")}.isFailure)
        assertTrue(runCatching{DemoBook.parseOpening("10000000000","AZN")}.isFailure)
    }
    @Test fun inclusiveDatesAndDescendants(){
        assertEquals(listOf("e"),JournalSelection(categoryId="food",start=day,end=day).select(fixture()).map{it.id})
        assertEquals(listOf("e","i","t"),JournalSelection(start=day,end=day).select(fixture()).map{it.id})
        assertTrue(runCatching{JournalSelection(start=day,end=day.minusDays(1))}.isFailure)
    }
    @Test fun transferIncludedForBothWalletsButNotIncomeOrExpense(){
        val rows=JournalSelection(accountId="card").select(fixture())
        assertEquals(listOf("t"),rows.map{it.id})
        assertEquals(0L,selectionTotals(rows).single().net.minor)
    }
    @Test fun totalsNeverMixCurrencies(){
        val totals=selectionTotals(JournalSelection().select(fixture()))
        assertEquals(listOf("AZN","USD"),totals.map{it.currency})
        assertEquals(7500L,totals[0].net.minor)
        assertEquals(-500L,totals[1].net.minor)
    }
}
