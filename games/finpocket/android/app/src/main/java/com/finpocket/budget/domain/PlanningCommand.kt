package com.finpocket.budget.domain

import java.time.LocalDate

/** Durable planner actions. Apply only to the current transaction snapshot. */
internal sealed interface PlanningCommand {
    data class AddBudget(val limit:BudgetLimit):PlanningCommand
    data class EditBudget(val original:BudgetLimit,val ceiling:Money):PlanningCommand
    data class DeleteBudget(val limit:BudgetLimit):PlanningCommand
    data class CopyBudget(val limit:BudgetLimit,val carry:Boolean,val today:LocalDate):PlanningCommand
    data class AddGoal(val goal:SavingGoal):PlanningCommand
    data class SetMode(val id:String,val mode:GoalMode):PlanningCommand
    data class RecordMovement(val id:String,val kind:SavingMovement,val amount:Money,val today:LocalDate):PlanningCommand
}

internal fun PlanningCommand.applyTo(planning:PlanningBook,journal:DemoBook):PlanningBook {
    fun validateScope(limit:BudgetLimit) {
        require(limit.ceiling.currency in setOf("AZN","USD","EUR"))
        require(limit.ceiling.minor<=100_000_000_000L)
        require(limit.categoryId==null || journal.categories.any{it.id==limit.categoryId && it.kind==EntryKind.EXPENSE && !it.archived})
    }
    return when(this) {
        is PlanningCommand.AddBudget -> {
            validateScope(limit)
            require(limit.carryIn.minor==0L)
            planning.addBudget(limit)
        }
        is PlanningCommand.EditBudget -> {
            require(ceiling.minor<=100_000_000_000L)
            planning.editBudget(original,ceiling)
        }
        is PlanningCommand.DeleteBudget -> planning.deleteBudget(limit)
        is PlanningCommand.CopyBudget -> {
            validateScope(limit)
            planning.nextBudget(limit,journal,carry,today)
        }
        is PlanningCommand.AddGoal -> {
            require(goal.target.currency in setOf("AZN","USD","EUR"))
            require(goal.target.minor<=100_000_000_000L && goal.initialSaved.minor<=100_000_000_000L && goal.mode==GoalMode.ACTIVE)
            planning.addGoal(goal)
        }
        is PlanningCommand.SetMode -> planning.setMode(id,mode)
        is PlanningCommand.RecordMovement -> {
            require(amount.minor<=100_000_000_000L)
            planning.recordMovement(id,kind,amount,today)
        }
    }
}
