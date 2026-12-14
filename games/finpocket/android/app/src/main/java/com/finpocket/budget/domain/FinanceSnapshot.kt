package com.finpocket.budget.domain

/** Coherent journal and planner snapshot, returned only after a successful transaction. */
internal data class FinanceSnapshot(val journal:DemoBook,val planner:PlanningBook) {
    fun apply(command:JournalCommand):FinanceSnapshot {
        if(command is JournalCommand.DeleteCategory)
            require(planner.budgets.none{it.categoryId==command.id}) { "Category is used by a budget" }
        return copy(journal=command.applyTo(journal))
    }
    fun apply(command:PlanningCommand):FinanceSnapshot =
        copy(planner=command.applyTo(planner,journal))
}
