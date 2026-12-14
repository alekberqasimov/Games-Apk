package com.finpocket.budget.domain
import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class PlanningBookTest {
    private val start=LocalDate.of(2026,12,1)
    @Test fun duplicateBudgetAndRollover() {
        val limit=BudgetLimit(BudgetPeriod(BudgetCycle.MONTH,start),Money(100000,"AZN"))
        val planning=PlanningBook().addBudget(limit)
        assertTrue(runCatching{planning.addBudget(limit.copy(ceiling=Money(200000,"AZN")))}.isFailure)
        assertTrue(runCatching{planning.nextBudget(limit,DemoBook(),true,start)}.isFailure)
        val next=planning.nextBudget(limit,DemoBook(),true,start.plusMonths(1))
        assertEquals(200000L,next.budgets.last().available.minor)
        assertTrue(runCatching{next.nextBudget(limit,DemoBook(),false,start)}.isFailure)
        assertEquals(200000L,planning.editBudget(limit,Money(200000,"AZN")).budgets.single().ceiling.minor)
    }
    @Test fun goalAllocationIsIndependentOfJournal() {
        val journal=PreviewFixture.create(start)
        val goal=SavingGoal("g","Synthetic",Money(100000,"AZN"),Money(10000,"AZN"),start,start.plusMonths(3),SavingSchedule(SavingFrequency.MONTHLY))
        val base=PlanningBook().addGoal(goal)
        val next=base.recordMovement("g",SavingMovement.DEPOSIT,Money(20000,"AZN"),start)
        assertEquals(30000L,GoalMath.evaluate(goal,next.movements,start).saved.minor)
        assertEquals(145000L,journal.ledger.totals("AZN",start,start.plusMonths(1)).net.minor)
        assertTrue(runCatching{next.recordMovement("g",SavingMovement.WITHDRAWAL,Money(30001,"AZN"),start)}.isFailure)
        assertTrue(runCatching{next.setMode("g",GoalMode.PAUSED).recordMovement("g",SavingMovement.DEPOSIT,Money(100,"AZN"),start)}.isFailure)
        assertTrue(runCatching{next.setMode("g",GoalMode.ARCHIVED).setMode("g",GoalMode.ACTIVE)}.isFailure)
    }
}
