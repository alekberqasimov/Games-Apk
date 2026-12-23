package com.finpocket.budget

import android.content.Context
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.storage.EncryptedLedgerStore
import com.finpocket.budget.storage.LedgerKeyVault
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore

@RunWith(AndroidJUnit4::class)
class CaptureLabUiTest{
    @get:Rule val compose=createEmptyComposeRule()
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private fun clear(){
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(instrumentation)
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit().clear().commit())
    }
    @Before fun prepare(){clear();check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit()
        .putBoolean("onboarded",true).putString("language","en").commit())}
    @After fun cleanup()=clear()
    private fun click(tag:String,scroll:Boolean=false){
        compose.waitUntil(30_000){compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()}
        val node=compose.onNodeWithTag(tag)
        if(scroll)node.performScrollTo()
        node.performClick()
    }
    private fun status(text:String){
        compose.waitUntil(30_000){compose.onAllNodesWithText(text).fetchSemanticsNodes().isNotEmpty()}
        compose.onNodeWithTag("capture-lab-status").assertTextEquals(text)
    }
    @Test fun reviewAndRulePersistWithoutDuplicatePosting(){
        ActivityScenario.launch(MainActivity::class.java).use{
            click("nav-4")
            click("capture-lab-open",true)
            status("Loaded")
            click("capture-lab-add",true)
            status("Sample added")
            click("capture-lab-add",true)
            status("Repeated sample ignored")
            click("capture-lab-rule-add",true)
            status("Rule saved")
            click("capture-lab-confirm",true)
            status("Fictional entry confirmed")
        }
        awaitIdleAndForget(instrumentation)
        EncryptedLedgerStore.open(context).use{store->
            val book=store.loadCalendar().finance.journal
            assertEquals(1,book.entries.size)
            assertEquals(1234L,book.entries.single().amount.minor)
            assertEquals(1,book.audit.size)
            assertTrue(store.captureFixtureState().pending.isEmpty())
            assertEquals(1,store.captureFixtureState().tombstones.size)
            assertEquals(1,store.captureFixtureRules().size)
        }
    }
}
