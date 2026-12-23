package com.finpocket.budget

import android.content.Context
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.storage.LedgerKeyVault
import org.junit.*
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore

@RunWith(AndroidJUnit4::class)
class IndigoHomeUiTest{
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
        .remove("interface_mode").remove("visual_skin").putBoolean("onboarded",true).putString("language","en").commit())}
    @After fun cleanup()=clear()
    private fun waitTag(tag:String){
        compose.waitUntil(30_000){compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()}
    }
    @Test fun defaultHomeAndScanAreReachable(){
        ActivityScenario.launch(MainActivity::class.java).use{
            waitTag("home-scan")
            compose.onNodeWithTag("indigo-balance").assertIsDisplayed()
            compose.onNodeWithTag("home-scan").performScrollTo().assertIsDisplayed().performClick()
            waitTag("receipt-camera")
            compose.onNodeWithTag("receipt-camera").assertIsDisplayed()
            compose.onNodeWithTag("receipt-picker").assertIsDisplayed()
            compose.onNodeWithTag("nav-0").performClick()
            waitTag("home-scan")
            compose.onNodeWithTag("nav-scan").performClick()
            waitTag("receipt-picker")
            compose.onNodeWithTag("receipt-picker").assertIsDisplayed()
        }
    }
}
