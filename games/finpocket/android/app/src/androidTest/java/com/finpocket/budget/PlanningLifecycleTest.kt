package com.finpocket.budget

import android.content.Context
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.domain.*
import com.finpocket.budget.storage.EncryptedLedgerStore
import com.finpocket.budget.storage.LedgerKeyVault
import org.junit.After
import org.junit.Assert.*
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class PlanningLifecycleTest {
    @get:Rule val compose=createEmptyComposeRule()
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext

    private fun forget() {
        awaitIdleAndForget(instrumentation)
    }
    private fun clear() {
        check(context.packageName=="com.finpocket.budget.test" && BuildConfig.PERSISTENT_PREVIEW)
        forget()
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit().clear().commit())
    }
    @Before fun prepare() {
        clear()
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit()
            .putBoolean("onboarded",true).putString("language","en").commit())
    }
    @After fun cleanup()=clear()

    private fun waitTag(tag:String) {
        compose.waitUntil(timeoutMillis=30_000){compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()}
    }
    private fun click(tag:String,scroll:Boolean=false) {
        waitTag(tag)
        val node=compose.onNodeWithTag(tag)
        if(scroll)node.performScrollTo()
        node.performClick()
    }
    private fun type(tag:String,value:String) {
        waitTag(tag)
        compose.onNodeWithTag(tag).performScrollTo().performTextReplacement(value)
    }
    private fun waitText(tag:String,text:String) {
        compose.waitUntil(timeoutMillis=30_000){
            compose.onAllNodes(hasTestTag(tag) and hasText(text,substring=true)).fetchSemanticsNodes().isNotEmpty()
        }
    }

    @Test fun budgetGoalAndJournalPersistAsOneSnapshot() {
        ActivityScenario.launch(MainActivity::class.java).use{scenario->
            waitTag("journal-ready")
            click("sample-load",true)
            waitTag("journal-ready")
            click("home-budget",true)
            type("budget-amount","1000")
            click("budget-save",true)
            waitText("budget-usage","1050.00 AZN / 1000.00 AZN")
            click("nav-2")
            click("goal-link-toggle",true) // Existing standalone fixture remains explicitly unlinked.
            type("goal-name","Synthetic laptop")
            type("goal-target","3000")
            type("goal-initial","1200")
            click("goal-save",true)
            waitText("goal-progress","1200.00 AZN / 3000.00 AZN")
            type("goal-movement","300")
            click("goal-deposit",true)
            waitText("goal-progress","1500.00 AZN / 3000.00 AZN")
            scenario.recreate()
            waitText("goal-progress","1500.00 AZN / 3000.00 AZN")
            click("nav-4")
            click("lang-az",true)
            compose.waitUntil(timeoutMillis=30_000){
                compose.onAllNodesWithText("Ayarlar").fetchSemanticsNodes().isNotEmpty()
            }
            click("nav-0")
            click("home-budget",true)
            waitText("budget-usage","1050.00 AZN / 1000.00 AZN")
        }
        forget()
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("journal-ready")
            click("nav-2")
            waitText("goal-progress","1500.00 AZN / 3000.00 AZN")
        }
        EncryptedLedgerStore.open(context).use{store->
            val snapshot=store.loadFinance()
            assertEquals(4,snapshot.journal.entries.size)
            assertEquals(4,snapshot.journal.audit.size)
            assertEquals(145000L,snapshot.journal.ledger.balance("cash").minor+snapshot.journal.ledger.balance("card").minor)
            assertEquals(1,snapshot.planner.budgets.size)
            assertEquals(1,snapshot.planner.goals.size)
            assertEquals(1,snapshot.planner.movements.size)
            val goal=snapshot.planner.goals.single()
            assertEquals(150000L,GoalMath.evaluate(goal,snapshot.planner.movements,LocalDate.now()).saved.minor)
        }
    }

    @Test fun linkedGoalUiTransfersAndReloadsWithoutExtraExpense() {
        ActivityScenario.launch(MainActivity::class.java).use{scenario->
            waitTag("journal-ready")
            click("sample-load",true)
            waitTag("journal-ready")
            click("nav-2")
            type("goal-name","Synthetic reserve")
            type("goal-target","3000")
            click("goal-save",true)
            waitText("goal-progress","0.00 AZN / 3000.00 AZN")
            type("goal-movement","50")
            click("goal-deposit",true)
            waitText("goal-progress","50.00 AZN / 3000.00 AZN")
            type("goal-movement","20")
            click("goal-withdraw",true)
            waitText("goal-progress","30.00 AZN / 3000.00 AZN")
            scenario.recreate()
            waitText("goal-progress","30.00 AZN / 3000.00 AZN")
        }
        forget()
        val linkedIds=EncryptedLedgerStore.open(context).use{store->
            val actual=store.loadFinance()
            val reserve=actual.walletLinks.single().accountId
            val today=LocalDate.now()
            assertEquals(3000L,actual.journal.ledger.balance(reserve).minor)
            assertEquals(145000L,actual.journal.accounts.filter{it.currency=="AZN"}.sumOf{actual.journal.ledger.balance(it.id).minor})
            assertEquals(105000L,actual.journal.ledger.totals("AZN",today.withDayOfMonth(1),today.plusMonths(1).withDayOfMonth(1)).expenses.minor)
            assertEquals(2,actual.transferLinks.size)
            assertEquals(6,actual.journal.entries.size)
            assertEquals(6,actual.journal.audit.size)
            actual.linkedEntryIds.sorted().also{assertEquals(2,it.size)}
        }
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("journal-ready")
            click("nav-2")
            waitText("goal-progress","30.00 AZN / 3000.00 AZN")
            click("nav-1")
            linkedIds.forEach{entryId->
                click("journal-row-$entryId",true)
                waitText("journal-managed-$entryId","Managed from savings goals")
                compose.onNodeWithTag("journal-managed-$entryId").assertTextEquals("Managed from savings goals")
                compose.onNodeWithTag("edit-$entryId").assertDoesNotExist()
                compose.onNodeWithTag("delete-$entryId").assertDoesNotExist()
            }
        }
    }

    @Test fun staleCrossModuleWriteDoesNotChangeEitherAggregate() {
        EncryptedLedgerStore.open(context).use{store->
            val original=store.loadFinance()
            val today=LocalDate.now()
            val limit=BudgetLimit(BudgetPeriod(BudgetCycle.MONTH,today.withDayOfMonth(1)),Money(100000,"AZN"),"food")
            val withBudget=store.executeFinance(original,PlanningCommand.AddBudget(limit))
            assertTrue(runCatching{store.executeFinance(original,JournalCommand.LoadSample(today))}.isFailure)
            assertTrue(runCatching{store.executeFinance(withBudget,JournalCommand.DeleteCategory("food"))}.isFailure)
            assertEquals(withBudget,store.loadFinance())
            val withSample=store.executeFinance(withBudget,JournalCommand.LoadSample(today))
            assertEquals(withBudget.planner,withSample.planner)
            assertTrue(runCatching{store.executeFinance(withBudget,PlanningCommand.DeleteBudget(limit))}.isFailure)
            assertEquals(withSample,store.loadFinance())
        }
    }
}
