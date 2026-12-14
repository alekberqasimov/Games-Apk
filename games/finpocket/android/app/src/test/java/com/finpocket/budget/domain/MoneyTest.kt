package com.finpocket.budget.domain
import org.junit.Assert.assertEquals
import org.junit.Test
class MoneyTest {
    @Test fun exampleBudget() { assertEquals(Money(145000,"AZN"), Money(250000,"AZN")-Money(105000,"AZN")) }
    @Test fun goal() { assertEquals(Money(87500,"AZN"), SavingsMath.requiredPerPeriod(Money(1500000,"AZN"),Money(450000,"AZN"),12)) }
    @Test fun roundUp() { assertEquals(Money(4,"AZN"), SavingsMath.requiredPerPeriod(Money(10,"AZN"),Money(0,"AZN"),3)) }
    @Test(expected=IllegalArgumentException::class) fun mixedCurrency() { Money(10,"AZN")+Money(10,"USD") }
}
