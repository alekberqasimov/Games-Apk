package com.finpocket.budget.storage

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import com.finpocket.budget.domain.*
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore

@RunWith(AndroidJUnit4::class)
class CaptureStorageTest{
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    private val gate=CaptureInboxReview.Gate(7,true,true,true,true,true,true,setOf("synthetic-v1"))
    private val candidate=CaptureRuleReview.parseSynthetic("synthetic-v1","EXPENSE 12.34 AZN 2026-01-01")
    private val now=1_800_000_000_000L
    @Before @After fun clear(){
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun encryptedInboxRuleAndAtomicConfirmation(){
        lateinit var token:String
        val rule=CaptureRuleReview.Rule("a",1,true,10,"synthetic-v1",EntryKind.EXPENSE,"AZN",1,2000,"cash","food")
        EncryptedLedgerStore.open(context).use{store->
            val original=store.loadCalendar()
            assertEquals(CaptureInboxReview.Outcome.CLOSED,store.captureFixtureIngest(gate.revoke(),7,"event1",candidate,now,now))
            assertEquals(CaptureInboxReview.Outcome.ADDED,store.captureFixtureIngest(gate,7,"event1",candidate,now,now))
            token=store.captureFixtureState().pending.single().token
            assertNotEquals("event1",token)
            store.captureFixturePutRule(rule,null)
            assertTrue(runCatching{store.captureFixturePutRule(rule,null)}.isFailure)
            assertEquals(original,store.loadCalendar())
        }
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val before=store.loadCalendar()
            assertEquals(token,store.captureFixtureState().pending.single().token)
            assertEquals(listOf(rule),store.captureFixtureRules())
            assertEquals(CaptureInboxReview.Outcome.DUPLICATE,store.captureFixtureIngest(gate,7,"event1",candidate,now,now))
            assertTrue(runCatching{store.captureFixtureConfirm(before,gate,7,token,"usd","food",emptyMap(),false,now)}.isFailure)
            assertEquals(before,store.loadCalendar())
            assertEquals(1,store.captureFixtureState().pending.size)
            saved=store.captureFixtureConfirm(before,gate,7,token,"cash","food",emptyMap(),false,now)
            assertEquals(-1234L,saved.finance.journal.ledger.balance("cash").minor)
            assertEquals(1,saved.finance.journal.audit.size)
            assertTrue(store.captureFixtureState().pending.isEmpty())
            assertTrue(token in store.captureFixtureState().tombstones)
            assertTrue(runCatching{store.captureFixtureConfirm(saved,gate,7,token,"cash","food",emptyMap(),false,now)}.isFailure)
            store.captureFixturePutRule(rule.copy(version=2,enabled=false),1)
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadCalendar())
            assertFalse(store.captureFixtureRules().single().enabled)
            assertEquals(CaptureInboxReview.Outcome.DUPLICATE,store.captureFixtureIngest(gate,7,"event1",candidate,now,now))
            val payload=store.portablePayload(saved)
            try{
                val decoded=LogicalBackup.decode(payload)
                assertTrue(decoded.rows.keys.none{it.startsWith("capture_")})
            }finally{payload.fill(0)}
        }
    }
}
