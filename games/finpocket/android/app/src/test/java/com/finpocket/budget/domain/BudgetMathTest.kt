package com.finpocket.budget.domain
import org.junit.Test
class BudgetMathTest {
    @Test fun thresholds() = BudgetMathContract.thresholds()
    @Test fun reconciliation() = BudgetMathContract.reconciliation()
    @Test fun calendar() = BudgetMathContract.calendar()
    @Test fun rollover() = BudgetMathContract.rollover()
    @Test fun invalidAndOverflow() = BudgetMathContract.invalidAndOverflow()
}
