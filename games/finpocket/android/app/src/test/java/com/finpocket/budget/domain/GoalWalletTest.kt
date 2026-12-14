package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class GoalWalletTest {
    private val date=LocalDate.of(2026,12,14)
    private val goal=SavingGoal("g","Laptop",Money(300000,"AZN"),Money(0,"AZN"),date,date.plusMonths(3),SavingSchedule(SavingFrequency.MONTHLY))
    private fun base()=FinanceSnapshot(PreviewFixture.create(date),PlanningBook())
    private fun bound()=base().apply(GoalWalletCommand.Create(goal,"reserve"))
    private fun move(id:String,amount:Long,kind:SavingMovement=SavingMovement.DEPOSIT,wallet:String="cash",currency:String="AZN")=
        GoalWalletCommand.Move("g",wallet,kind,Money(amount,currency),date,id)
    private fun total(s:FinanceSnapshot)=s.journal.accounts.filter{it.currency=="AZN"}.sumOf{s.journal.ledger.balance(it.id).minor}
    @Test fun depositAndWithdrawalConserveBalanceAndExpense() {
        val before=bound()
        val after=before.apply(move("m1",30000)).apply(move("m2",10000,SavingMovement.WITHDRAWAL))
        assertEquals(20000L,after.journal.ledger.balance("reserve").minor)
        assertEquals(before.journal.ledger.balance("cash").minor-20000L,after.journal.ledger.balance("cash").minor)
        assertEquals(total(before),total(after))
        assertEquals(before.journal.ledger.totals("AZN",date.withDayOfMonth(1),date.plusMonths(1).withDayOfMonth(1)),after.journal.ledger.totals("AZN",date.withDayOfMonth(1),date.plusMonths(1).withDayOfMonth(1)))
        assertEquals(2,after.transferLinks.size)
        assertEquals(6,after.journal.entries.size)
        assertEquals(6,after.journal.audit.size)
        assertEquals(20000L,GoalMath.evaluate(goal,after.planner.movements,date).saved.minor)
    }
    @Test fun rejectsDuplicateInsufficientAndCrossCurrency() {
        val before=bound()
        val after=before.apply(move("m1",30000))
        assertTrue(runCatching{after.apply(move("m1",30000))}.isFailure)
        assertTrue(runCatching{after.apply(move("m2",30001,SavingMovement.WITHDRAWAL))}.isFailure)
        assertTrue(runCatching{after.apply(move("m2",Long.MAX_VALUE))}.isFailure)
        assertTrue(runCatching{after.apply(move("m2",1,wallet="usd",currency="USD"))}.isFailure)
        assertTrue(runCatching{after.apply(move("m2",1,wallet="reserve"))}.isFailure)
        assertTrue(runCatching{after.apply(move("m2",200000))}.isFailure)
        assertEquals(30000L,after.journal.ledger.balance("reserve").minor)
    }
    @Test fun reservesAndHistoryCannotBeEditedOutsideGoal() {
        val after=bound().apply(move("m",30000))
        val entry=after.journal.entries.single{it.id=="m"}
        listOf<JournalCommand>(JournalCommand.DeleteEntry("m"),JournalCommand.PutEntry(entry.copy(amount=Money(1,"AZN")),emptyMap()),JournalCommand.DeleteAccount("reserve"),JournalCommand.RenameAccount("reserve","Other"),
            JournalCommand.PutEntry(Entry("rogue",EntryKind.TRANSFER,"cash",Money(1,"AZN"),date,destinationId="reserve"),emptyMap())).forEach{assertTrue(runCatching{after.apply(it)}.isFailure)}
        assertTrue(runCatching{after.apply(PlanningCommand.RecordMovement("g",SavingMovement.DEPOSIT,Money(1,"AZN"),date))}.isFailure)
        assertTrue(runCatching{after.apply(PlanningCommand.SetMode("g",GoalMode.ARCHIVED))}.isFailure)
        assertTrue(runCatching{after.copy(transferLinks=emptyList()).validateLinks()}.isFailure)
        val drained=after.apply(move("m2",30000,SavingMovement.WITHDRAWAL))
        assertEquals(GoalMode.ARCHIVED,drained.apply(PlanningCommand.SetMode("g",GoalMode.ARCHIVED)).planner.goals.single().mode)
    }
    @Test fun lastOrdinaryWalletCannotBeDeleted() {
        val base=FinanceSnapshot(DemoBook(accounts=listOf(Account("cash","AZN"))),PlanningBook())
        val linked=base.apply(GoalWalletCommand.Create(goal,"reserve"))
        assertTrue(runCatching{linked.apply(JournalCommand.DeleteAccount("cash"))}.isFailure)
        assertTrue(runCatching{linked.apply(JournalCommand.DeleteAccount("reserve"))}.isFailure)
        assertEquals(2,linked.journal.accounts.size)
    }
    @Test fun existingStandalonePlanIsNotSilentlyConverted() {
        val standalone=base().apply(PlanningCommand.AddGoal(goal.copy(initialSaved=Money(1000,"AZN"))))
        assertTrue(standalone.walletLinks.isEmpty())
        val changed=standalone.apply(PlanningCommand.RecordMovement("g",SavingMovement.DEPOSIT,Money(1000,"AZN"),date))
        assertEquals(standalone.journal,changed.journal)
        assertTrue(runCatching{base().apply(GoalWalletCommand.Create(goal.copy(initialSaved=Money(1000,"AZN")),"reserve"))}.isFailure)
    }
}
