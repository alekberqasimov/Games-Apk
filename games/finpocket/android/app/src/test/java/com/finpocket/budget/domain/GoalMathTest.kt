package com.finpocket.budget.domain
import org.junit.Test
class GoalMathTest {
    @Test fun exactContribution() = GoalMathContract.exactContribution()
    @Test fun cadence() = GoalMathContract.cadence()
    @Test fun movementsAndHistoricalView() = GoalMathContract.movementsAndHistoricalView()
    @Test fun lifecycle() = GoalMathContract.lifecycle()
    @Test fun validationAndOverflow() = GoalMathContract.validationAndOverflow()
    @Test fun fullRangeAndMultipleGoals() = GoalMathContract.fullRangeAndMultipleGoals()
}
