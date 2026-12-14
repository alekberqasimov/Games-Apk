package com.finpocket.budget.domain

import java.time.LocalDate
import java.util.UUID

/** Pure planner model. Linked wallet effects are mediated by FinanceSnapshot. */
internal data class PlanningBook(
    val budgets:List<BudgetLimit> = emptyList(),
    val goals:List<SavingGoal> = emptyList(),
    val movements:List<GoalMovement> = emptyList()
) {
    private fun BudgetLimit.sameScope(other:BudgetLimit):Boolean =
        period==other.period && ceiling.currency==other.ceiling.currency && categoryId==other.categoryId
    fun addBudget(limit:BudgetLimit):PlanningBook {
        require(budgets.size<100 && budgets.none{it.sameScope(limit)})
        return copy(budgets=budgets+limit)
    }
    fun editBudget(original:BudgetLimit,ceiling:Money):PlanningBook {
        require(original in budgets && ceiling.currency==original.ceiling.currency)
        return copy(budgets=budgets.map{if(it==original)it.copy(ceiling=ceiling) else it})
    }
    fun deleteBudget(limit:BudgetLimit):PlanningBook {
        require(limit in budgets)
        return copy(budgets=budgets-limit)
    }
    fun nextBudget(limit:BudgetLimit,book:DemoBook,carry:Boolean,today:LocalDate):PlanningBook {
        require(limit in budgets && (!carry || today>=limit.period.endExclusive))
        val usage=BudgetMath.evaluate(limit,book.accounts,book.categories,book.entries)
        return addBudget(BudgetMath.nextLimit(usage,carry))
    }
    fun addGoal(goal:SavingGoal):PlanningBook {
        require(goals.size<50 && goals.none{it.id==goal.id})
        return copy(goals=goals+goal)
    }
    fun setMode(id:String,mode:GoalMode):PlanningBook {
        val goal=goals.single{it.id==id}
        require(goal.mode!=GoalMode.ARCHIVED)
        return copy(goals=goals.map{if(it.id==id)it.copy(mode=mode) else it})
    }
    fun recordMovement(id:String,kind:SavingMovement,amount:Money,today:LocalDate,movementId:String=UUID.randomUUID().toString()):PlanningBook {
        val goal=goals.single{it.id==id}
        require(goal.mode==GoalMode.ACTIVE && movements.size<2000 && today>=goal.start)
        val sequence=Math.addExact(movements.maxOfOrNull{it.sequence}?:0L,1L)
        require(movements.none{it.id==movementId})
        val movement=GoalMovement(movementId,id,sequence,today,kind,amount)
        val next=movements+movement
        GoalMath.evaluate(goal,next.filter{it.goalId==id},today)
        return copy(movements=next)
    }
}
