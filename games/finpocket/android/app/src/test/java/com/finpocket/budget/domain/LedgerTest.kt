package com.finpocket.budget.domain

import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Test

class LedgerTest {
    private val day = LocalDate.of(2026,12,14)
    private val accounts = listOf(Account("cash","AZN"), Account("savings","AZN"), Account("usd","USD"))
    private val categories = listOf(Category("salary",EntryKind.INCOME), Category("food",EntryKind.EXPENSE,archived=true))
    private val income = Entry("1",EntryKind.INCOME,"cash",Money(250000,"AZN"),day,"salary")
    private val expense = Entry("2",EntryKind.EXPENSE,"cash",Money(105000,"AZN"),day,"food")
    private val transfer = Entry("3",EntryKind.TRANSFER,"cash",Money(10000,"AZN"),day,destinationId="savings")
    @Test fun transferIsNotExpense() {
        val l = Ledger(accounts,categories,listOf(income,expense,transfer))
        assertEquals(Money(135000,"AZN"),l.balance("cash"))
        assertEquals(Money(10000,"AZN"),l.balance("savings"))
        assertEquals(Money(145000,"AZN"),l.totals("AZN",day,day.plusDays(1)).net)
    }
    @Test fun currencyAndPeriodIsolation() {
        val l = Ledger(accounts,categories,listOf(income,expense, income.copy(id="4",accountId="usd",amount=Money(200,"USD")),expense.copy(id="5",date=day.plusDays(1))))
        assertEquals(Money(105000,"AZN"),l.totals("AZN",day,day.plusDays(1)).expenses)
        assertEquals(Money(200,"USD"),l.totals("USD",day,day.plusDays(1)).income)
    }
    @Test(expected=IllegalArgumentException::class) fun duplicateRejected() { Ledger(accounts,categories,listOf(income,income)) }
    @Test(expected=IllegalArgumentException::class) fun crossCurrencyRejected() { Ledger(accounts,categories,listOf(transfer.copy(destinationId="usd"))) }
    @Test(expected=IllegalArgumentException::class) fun categoryMismatchRejected() { Ledger(accounts,categories,listOf(income.copy(categoryId="food"))) }
    @Test(expected=IllegalArgumentException::class) fun categoryCycleRejected() { Ledger(accounts,listOf(Category("a",EntryKind.EXPENSE,"b"),Category("b",EntryKind.EXPENSE,"a")),emptyList()) }
}
