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
import java.time.*

@RunWith(AndroidJUnit4::class)
class CalendarLifecycleTest {
    @get:Rule val compose=createEmptyComposeRule()
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private fun forget(){awaitIdleAndForget(instrumentation)}
    private fun clear(){
        check(context.packageName=="com.finpocket.budget.test" && BuildConfig.PERSISTENT_PREVIEW)
        forget()
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit().clear().commit())
    }
    @Before fun prepare(){
        clear()
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit()
            .putBoolean("onboarded",true).putString("language","en").commit())
    }
    @After fun cleanup()=clear()
    private fun waitTag(tag:String){
        compose.waitUntil(timeoutMillis=30_000){compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()}
    }
    private fun waitText(text:String){
        compose.waitUntil(timeoutMillis=30_000){compose.onAllNodesWithText(text,substring=true).fetchSemanticsNodes().isNotEmpty()}
    }
    private fun click(tag:String,scroll:Boolean=false){
        waitTag(tag)
        val node=compose.onNodeWithTag(tag)
        if(scroll)node.performScrollTo()
        node.performClick()
    }
    private fun type(tag:String,value:String){
        waitTag(tag)
        compose.onNodeWithTag(tag).performScrollTo().performTextReplacement(value)
    }

    @Test fun createSchedulePostAndReportSurviveReopen(){
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("journal-ready")
            click("nav-3")
            click("cal-schedules-tab")
            click("cal-new",true)
            type("cal-name","Synthetic bill")
            type("cal-amount","15")
            click("cal-save",true)
            // A form text field can already contain the label before the write commits.
            compose.waitUntil(timeoutMillis=30_000){compose.onAllNodesWithTag("cal-name").fetchSemanticsNodes().isEmpty()}
            waitText("Synthetic bill")
        }
        forget()
        val id=EncryptedLedgerStore.open(context).use{store->
            val state=store.loadCalendar()
            assertEquals(1,state.payments.size)
            assertTrue(state.finance.journal.entries.isEmpty())
            state.payments.single().id
        }
        ActivityScenario.launch(MainActivity::class.java).use{scenario->
            waitTag("journal-ready")
            click("nav-3")
            click("cal-post-$id",true)
            click("cal-confirm")
            waitText("Recorded")
            click("cal-analytics-tab",true)
            waitTag("cal-actual-expense")
            compose.onNodeWithTag("cal-actual-expense").assertTextContains("15.00 AZN",substring=true)
            scenario.recreate()
            waitTag("cal-actual-expense")
            compose.onNodeWithTag("cal-actual-expense").assertTextContains("15.00 AZN",substring=true)
        }
        forget()
        val postedId=EncryptedLedgerStore.open(context).use{store->
            val state=store.loadCalendar()
            assertEquals(1,state.finance.journal.entries.size)
            assertEquals(1,state.finance.journal.audit.size)
            assertEquals(1,state.resolutions.size)
            assertEquals(ScheduleDecision.POSTED,state.resolutions.single().decision)
            requireNotNull(state.resolutions.single().entryId)
        }
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("journal-ready")
            click("nav-1")
            click("journal-row-$postedId",true)
            waitTag("journal-managed-$postedId")
            compose.onNodeWithTag("journal-managed-$postedId").assertTextEquals("Managed from payment calendar")
            compose.onNodeWithTag("edit-$postedId").assertDoesNotExist()
            compose.onNodeWithTag("delete-$postedId").assertDoesNotExist()
        }
    }

    @Test fun matchExistingAndSkipDoNotChangeMoney(){
        val day=LocalDate.now()
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            store.put(Entry("manual",EntryKind.EXPENSE,"cash",Money(1500,"AZN"),day,"other"))
            val schedule=ScheduledPayment("rent","Synthetic rent",EntryKind.EXPENSE,"cash","other",Money(1500,"AZN"),
                day,LocalTime.MIDNIGHT,ZoneId.systemDefault(),Recurrence.ONCE)
            val first=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule))
            store.executeCalendar(first,CalendarCommand.Add(schedule.copy(id="skip",label="Synthetic skip",amount=Money(2000,"AZN"))))
        }
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("journal-ready")
            click("nav-3")
            click("cal-match-rent-manual",true)
            click("cal-confirm")
            waitText("Recorded")
            click("cal-skip-skip",true)
            click("cal-confirm")
            waitText("Skipped")
            click("cal-analytics-tab",true)
            waitTag("cal-actual-expense")
            compose.onNodeWithTag("cal-actual-expense").assertTextContains("15.00 AZN",substring=true)
        }
        forget()
        EncryptedLedgerStore.open(context).use{store->
            val state=store.loadCalendar()
            assertEquals(1,state.finance.journal.entries.size)
            assertEquals(1,state.finance.journal.audit.size)
            assertEquals(setOf(ScheduleDecision.MATCHED,ScheduleDecision.SKIPPED),state.resolutions.map{it.decision}.toSet())
        }
    }
}
