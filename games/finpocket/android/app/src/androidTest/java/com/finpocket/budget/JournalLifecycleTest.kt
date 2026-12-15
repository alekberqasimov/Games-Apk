package com.finpocket.budget

import android.content.Context
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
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

@RunWith(AndroidJUnit4::class)
class JournalLifecycleTest {
    @get:Rule val compose=createEmptyComposeRule()
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private val wrapped get()=File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)
    private val database get()=context.getDatabasePath(LedgerKeyVault.DB_NAME)

    private fun forget() {
        awaitIdleAndForget(instrumentation)
    }

    private fun clear() {
        check(context.packageName=="com.finpocket.budget.test" && BuildConfig.PERSISTENT_PREVIEW)
        forget()
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(wrapped).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit().clear().commit())
    }

    @Before fun prepare() {
        clear()
        check(context.getSharedPreferences("appearance",Context.MODE_PRIVATE).edit()
            .putBoolean("onboarded",true).putString("language","en").commit())
    }
    @After fun cleanup() = clear()

    private fun waitTag(tag:String) {
        compose.waitUntil(timeoutMillis=30_000) {
            compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
        }
    }
    private fun click(tag:String) {
        waitTag(tag)
        compose.onNodeWithTag(tag).performClick()
    }
    private fun waitAmount(value:String) {
        compose.waitUntil(timeoutMillis=30_000) {
            compose.onAllNodesWithText(value,substring=true).fetchSemanticsNodes().isNotEmpty()
        }
    }

    @Test fun sampleEditRecreateLanguageAndReload() {
        ActivityScenario.launch(MainActivity::class.java).use { scenario ->
            waitTag("journal-ready")
            waitTag("sample-load")
            compose.onNodeWithTag("sample-load").performScrollTo().performClick()
            waitTag("journal-ready")
            click("nav-1")
            waitAmount("2500.00 AZN")
            waitTag("journal-row-sample-1")
            compose.onNodeWithTag("journal-row-sample-1").performScrollTo().performClick()
            waitTag("edit-sample-1")
            compose.onNodeWithTag("edit-sample-1").performScrollTo().performClick()
            compose.onNodeWithTag("entry-amount").performScrollTo().performTextReplacement("2600")
            compose.onNodeWithTag("entry-save").performScrollTo().performClick()
            waitTag("journal-ready")
            waitAmount("2600.00 AZN")
            scenario.recreate()
            waitTag("journal-ready")
            click("nav-1")
            waitAmount("2600.00 AZN")
            click("nav-4")
            compose.onNodeWithTag("lang-ru").performScrollTo().performClick()
            compose.waitUntil(timeoutMillis=30_000) {
                compose.onAllNodesWithText("Настройки").fetchSemanticsNodes().isNotEmpty()
            }
            click("nav-1")
            waitAmount("2600.00 AZN")
        }
        // Clear only the cached snapshot, not the actual DB. The next Activity
        // launch must reload from storage. A real process-kill test is separate.
        forget()
        ActivityScenario.launch(MainActivity::class.java).use {
            waitTag("journal-ready")
            click("nav-1")
            waitAmount("2600.00 AZN")
            compose.onAllNodesWithText("Журнал").fetchSemanticsNodes().also{assertTrue(it.isNotEmpty())}
        }
        EncryptedLedgerStore.open(context).use {
            val book=it.loadJournal()
            assertEquals(4,book.entries.size)
            assertEquals(260000L,book.entries.single{e->e.id=="sample-1"}.amount.minor)
            assertEquals(5,book.audit.size)
        }
    }

    @Test fun corruptedEnvelopeShowsRecoveryWithoutReset() {
        EncryptedLedgerStore.open(context).use{it.loadJournal()}
        val original=database.readBytes()
        val key=wrapped.readBytes()
        key[key.lastIndex]=(key.last().toInt() xor 1).toByte()
        wrapped.writeBytes(key)
        ActivityScenario.launch(MainActivity::class.java).use {
            waitTag("storage-failed")
            compose.onNodeWithTag("journal-ready").assertDoesNotExist()
            click("storage-reload")
            waitTag("storage-failed")
            compose.onNodeWithTag("journal-ready").assertDoesNotExist()
        }
        assertArrayEquals(original,database.readBytes())
        assertArrayEquals(key,wrapped.readBytes())
    }
}
