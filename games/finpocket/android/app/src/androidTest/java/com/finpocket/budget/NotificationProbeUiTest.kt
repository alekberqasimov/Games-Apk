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
class NotificationProbeUiTest{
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
    private fun waitTag(tag:String){
        compose.waitUntil(30_000){compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()}
    }
    @Test fun explicitConsentDoesNotGrantAndroidAccessOrEnableCapture(){
        ActivityScenario.launch(MainActivity::class.java).use{scenario->
            waitTag("nav-4");compose.onNodeWithTag("nav-4").performClick()
            waitTag("probe-settings");compose.onNodeWithTag("probe-settings").performScrollTo().assertIsNotEnabled()
            compose.onNodeWithTag("probe-grant").assertTextEquals("Android access: not granted")
            compose.onNodeWithTag("probe-consent").performScrollTo().performClick()
            compose.onNodeWithTag("probe-settings").assertIsEnabled()
            compose.onNodeWithTag("probe-grant").assertTextEquals("Android access: not granted")
            compose.onNodeWithTag("probe-no-capture").assertTextEquals("Import off")
            compose.onNodeWithText("Start import").assertIsNotEnabled()
            scenario.recreate()
            waitTag("probe-settings");compose.onNodeWithTag("probe-settings").assertIsNotEnabled()
        }
    }
}
