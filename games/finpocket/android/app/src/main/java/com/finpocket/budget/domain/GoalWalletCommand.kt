package com.finpocket.budget.domain

import java.time.LocalDate
import java.util.UUID

internal data class GoalWalletLink(val goalId:String,val accountId:String)
internal data class GoalTransferLink(val movementId:String,val entryId:String)

internal sealed interface GoalWalletCommand {
    data class Create(val goal:SavingGoal,val reserveId:String=UUID.randomUUID().toString()):GoalWalletCommand
    data class Move(val goalId:String,val walletId:String,val kind:SavingMovement,val amount:Money,val date:LocalDate,
                    val movementId:String=UUID.randomUUID().toString()):GoalWalletCommand
}

/** Validate the entire linkage; never infer or create missing historical transfers. */
internal fun FinanceSnapshot.validateLinks():FinanceSnapshot {
    require(walletLinks.map{it.goalId}.toSet().size==walletLinks.size)
    require(walletLinks.map{it.accountId}.toSet().size==walletLinks.size)
    require(transferLinks.map{it.movementId}.toSet().size==transferLinks.size)
    require(transferLinks.map{it.entryId}.toSet().size==transferLinks.size)
    val reserved=reserveIds
    require(walletLinks.isEmpty() || journal.accounts.any{it.id !in reserved})
    val bound=walletLinks.associateBy{it.goalId}
    val movements=planner.movements.associateBy{it.id}
    require(movements.size==planner.movements.size)
    val entries=journal.entries.associateBy{it.id}
    val linked=transferLinks.associateBy{it.movementId}
    require(linked.keys==planner.movements.filter{it.goalId in bound}.map{it.id}.toSet())
    require(journal.entries.filter{it.accountId in reserved || it.destinationId in reserved}.map{it.id}.toSet()==linkedEntryIds)
    for(link in walletLinks) {
        val goal=requireNotNull(planner.goals.firstOrNull{it.id==link.goalId})
        val account=requireNotNull(journal.accounts.firstOrNull{it.id==link.accountId})
        require(goal.initialSaved.minor==0L && account.openingMinor==0L && account.currency==goal.target.currency)
        val history=planner.movements.filter{it.goalId==goal.id}
        val end=maxOf(goal.due,history.maxOfOrNull{it.date}?:goal.start)
        val progress=GoalMath.evaluate(goal,history,end)
        require(journal.ledger.balance(account.id)==progress.saved)
        require(goal.mode!=GoalMode.ARCHIVED || progress.saved.minor==0L)
    }
    for(link in transferLinks) {
        val movement=requireNotNull(movements[link.movementId])
        val binding=requireNotNull(bound[movement.goalId])
        val entry=requireNotNull(entries[link.entryId])
        require(link.entryId==link.movementId && entry.kind==EntryKind.TRANSFER && entry.amount==movement.amount && entry.date==movement.date && entry.categoryId==null)
        if(movement.kind==SavingMovement.DEPOSIT)
            require(entry.destinationId==binding.accountId && entry.accountId !in reserved)
        else require(entry.accountId==binding.accountId && entry.destinationId!=null && entry.destinationId !in reserved)
        val audit=journal.audit.filter{it.entryId==entry.id}
        require(audit.size==1 && audit.single().action==AuditAction.CREATE && audit.single().before==null && audit.single().after==entry)
    }
    return this
}

internal fun FinanceSnapshot.applyLinked(command:GoalWalletCommand):FinanceSnapshot {
    validateLinks()
    val next=when(command) {
        is GoalWalletCommand.Create -> {
            val goal=command.goal
            require(goal.initialSaved.minor==0L && journal.accounts.size<30)
            require(journal.accounts.none{it.id==command.reserveId})
            val plans=PlanningCommand.AddGoal(goal).applyTo(planner,journal)
            val reserve=Account(command.reserveId,goal.target.currency)
            val label=goal.name.trim().take(48)
            require(label.isNotBlank())
            val book=journal.copy(accounts=journal.accounts+reserve,accountNames=journal.accountNames+(reserve.id to label))
            copy(journal=book,planner=plans,walletLinks=walletLinks+GoalWalletLink(goal.id,reserve.id))
        }
        is GoalWalletCommand.Move -> {
            val binding=requireNotNull(walletLinks.firstOrNull{it.goalId==command.goalId})
            val goal=planner.goals.single{it.id==command.goalId}
            require(command.walletId !in reserveIds)
            val wallet=requireNotNull(journal.accounts.firstOrNull{it.id==command.walletId})
            require(wallet.currency==goal.target.currency && command.amount.currency==goal.target.currency)
            require(command.amount.minor in 1..100_000_000_000L)
            require(journal.entries.none{it.id==command.movementId} && journal.audit.none{it.entryId==command.movementId})
            val from=if(command.kind==SavingMovement.DEPOSIT)wallet.id else binding.accountId
            val to=if(command.kind==SavingMovement.DEPOSIT)binding.accountId else wallet.id
            val dated=Ledger(journal.accounts,journal.categories,journal.entries.filter{it.date<=command.date})
            require(dated.balance(from).minor>=command.amount.minor && journal.ledger.balance(from).minor>=command.amount.minor) { "Insufficient funds" }
            val plans=planner.recordMovement(goal.id,command.kind,command.amount,command.date,command.movementId)
            val entry=Entry(command.movementId,EntryKind.TRANSFER,from,command.amount,command.date,destinationId=to)
            val book=journal.putEntry(entry,emptyMap())
            copy(journal=book,planner=plans,transferLinks=transferLinks+GoalTransferLink(command.movementId,entry.id))
        }
    }
    return next.validateLinks()
}
