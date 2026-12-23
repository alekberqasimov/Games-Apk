package com.finpocket.budget.domain

/** Coherent journal/planner and reserved-wallet links returned after one transaction. */
internal data class FinanceSnapshot(
    val journal:DemoBook,val planner:PlanningBook,
    val walletLinks:List<GoalWalletLink> = emptyList(),val transferLinks:List<GoalTransferLink> = emptyList()
) {
    val reserveIds:Set<String> by lazy { walletLinks.map{it.accountId}.toSet() }
    val linkedEntryIds:Set<String> by lazy { transferLinks.map{it.entryId}.toSet() }

    fun checkJournalCommand(command:JournalCommand) {
        when(command) {
            is JournalCommand.DeleteCategory -> require(planner.budgets.none{it.categoryId==command.id})
            is JournalCommand.DeleteAccount -> {
                require(command.id !in reserveIds)
                require(journal.accounts.count{it.id !in reserveIds}>1) { "Keep one ordinary wallet" }
            }
            is JournalCommand.RenameAccount -> require(command.id !in reserveIds)
            is JournalCommand.DeleteEntry -> require(command.id !in linkedEntryIds)
            is JournalCommand.ReassignEntries -> require(command.entryIds.none{it in linkedEntryIds})
            is JournalCommand.AddRefund -> {
                val original=requireNotNull(journal.entries.singleOrNull{it.id==command.originalId})
                require(original.id !in linkedEntryIds && original.accountId !in reserveIds)
            }
            is JournalCommand.CorrectFromAudit -> {
                require(command.id !in linkedEntryIds)
                val (entry,_)=journal.correctionInput(command.index,command.id)
                require(entry.accountId !in reserveIds && entry.destinationId !in reserveIds)
            }
            is JournalCommand.PutEntry -> {
                require(command.entry.id !in linkedEntryIds)
                require(command.entry.accountId !in reserveIds && command.entry.destinationId !in reserveIds)
            }
            else -> Unit
        }
    }
    fun checkPlanningCommand(command:PlanningCommand) {
        when(command) {
            is PlanningCommand.RecordMovement -> require(walletLinks.none{it.goalId==command.id}) { "Use linked wallet transfer" }
            is PlanningCommand.SetMode -> if(command.mode==GoalMode.ARCHIVED) {
                walletLinks.firstOrNull{it.goalId==command.id}?.let{require(journal.ledger.balance(it.accountId).minor==0L)}
            }
            else -> Unit
        }
    }
    fun apply(command:JournalCommand):FinanceSnapshot {
        checkJournalCommand(command)
        return copy(journal=command.applyTo(journal)).validateLinks()
    }
    fun apply(command:PlanningCommand):FinanceSnapshot {
        checkPlanningCommand(command)
        return copy(planner=command.applyTo(planner,journal)).validateLinks()
    }
    fun apply(command:GoalWalletCommand):FinanceSnapshot=applyLinked(command)
}
