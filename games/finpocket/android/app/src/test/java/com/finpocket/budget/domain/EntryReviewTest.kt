package com.finpocket.budget.domain

import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test

class EntryReviewTest{
    private val day=LocalDate.of(2025,4,10)
    private fun expense(id:String,date:LocalDate=day,category:String="food",wallet:String="cash")=
        Entry(id,EntryKind.EXPENSE,wallet,Money(1234,"AZN"),date,category)
    @Test fun consistentHistorySuggestsOnlyAfterTwoDistinctDates(){
        val b=DemoBook().copy(entries=listOf(expense("a",day.minusDays(1)),expense("b",day.minusDays(2))))
        assertEquals(EntryReview.Suggestion("food",2),EntryReview.suggest(b,EntryKind.EXPENSE,"cash",Money(1234,"AZN"),day))
        val repeated=b.copy(entries=listOf(expense("a",day.minusDays(1)),expense("b",day.minusDays(1))))
        assertNull(EntryReview.suggest(repeated,EntryKind.EXPENSE,"cash",Money(1234,"AZN"),day))
    }
    @Test fun ambiguousArchivedOrWrongWalletHistoryDoesNotSuggest(){
        val b=DemoBook().copy(entries=listOf(expense("a",day.minusDays(1)),expense("b",day.minusDays(2),"other")))
        assertNull(EntryReview.suggest(b,EntryKind.EXPENSE,"cash",Money(1234,"AZN"),day))
        val consistent=b.copy(entries=listOf(expense("a",day.minusDays(1)),expense("b",day.minusDays(2))))
        assertNull(EntryReview.suggest(consistent.archiveCategory("food"),EntryKind.EXPENSE,"cash",Money(1234,"AZN"),day))
        assertNull(EntryReview.suggest(consistent,EntryKind.EXPENSE,"card",Money(1234,"AZN"),day))
    }
    @Test fun duplicateWarningIgnoresCategoryButNotDirectionDateOrWallet(){
        val draft=expense("draft")
        val b=DemoBook().copy(entries=listOf(draft,expense("duplicate",category="other"),expense("wallet",wallet="card"),expense("old",day.minusDays(1))))
        assertEquals(listOf("duplicate"),EntryReview.duplicates(b,draft).map{it.id})
    }
    @Test fun structuredInputAcceptsOnlyExplicitFormat(){
        val parsed=EntryReview.parsePasted("EXPENSE 12.34 AZN 2025-04-10")
        assertEquals(EntryReview.Pasted(EntryKind.EXPENSE,Money(1234,"AZN"),day),parsed)
        listOf("PAYMENT 12 AZN 2025-04-10","EXPENSE 12 AZN 10/04/2025","EXPENSE 12.345 AZN 2025-04-10","EXPENSE 12 AZN 2025-02-30","EXPENSE 12 AZN 2025-04-10 123456","EXPENSE 0 AZN 2025-04-10").forEach{
            assertTrue(it,runCatching{EntryReview.parsePasted(it)}.isFailure)
        }
    }
    @Test fun indexedRangeTotalsPreserveDatesCurrenciesAndRefunds(){
        val rows=listOf(expense("old",day.minusDays(1)),expense("today"),expense("future",day.plusDays(1)),
            Entry("r",EntryKind.REFUND,"cash",Money(234,"AZN"),day,"food",refundOf="old"),
            Entry("usd",EntryKind.EXPENSE,"usd",Money(500,"USD"),day,"food"))
        val b=DemoBook().copy(entries=rows)
        assertEquals(1000L,b.ledger.totals("AZN",day,day.plusDays(1)).expenses.minor)
        assertEquals(500L,b.ledger.totals("USD",day,day.plusDays(1)).expenses.minor)
        assertEquals(0L,b.ledger.totals("EUR",day,day.plusDays(1)).expenses.minor)
        assertEquals(3468L,b.ledger.totals("AZN",day.minusDays(1),day.plusDays(2)).expenses.minor)
    }
}
