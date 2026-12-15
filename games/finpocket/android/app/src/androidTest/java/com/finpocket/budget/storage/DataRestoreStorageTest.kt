package com.finpocket.budget.storage
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.domain.*
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class DataRestoreStorageTest{
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    @Before @After fun clear(){
        check(context.packageName=="com.finpocket.budget.test")
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun portableRestoreIntoFreshKeyAndNonemptyGuard(){
        val entry=Entry("restore-test",EntryKind.EXPENSE,"cash",Money(1234,"AZN"),LocalDate.of(2025,1,1),"food")
        lateinit var source:CalendarSnapshot
        val bytes=EncryptedLedgerStore.open(context).use{store->
            source=store.executeCalendar(store.loadCalendar(),JournalCommand.PutEntry(entry,emptyMap()))
            store.portablePayload(source)
        }
        try{
            clear()
            EncryptedLedgerStore.open(context).use{store->
                val empty=store.loadCalendar()
                assertTrue(empty.isEmptyRestoreDestination())
                assertTrue(runCatching{store.restorePortable(empty,bytes.copyOf(bytes.size-1))}.isFailure)
                assertEquals(empty,store.loadCalendar())
                val restored=store.restorePortable(empty,bytes)
                assertEquals(source,restored)
                assertTrue(runCatching{store.restorePortable(restored,bytes)}.isFailure)
                assertEquals(restored,store.loadCalendar())
            }
            EncryptedLedgerStore.open(context).use{assertEquals(source,it.loadCalendar())}
        }finally{bytes.fill(0)}
    }
    @Test fun csvImportIsAtomicAndIdempotent(){
        val entry=Entry("csv-test",EntryKind.INCOME,"cash",Money(1234,"AZN"),LocalDate.of(2025,1,1),"salary")
        val bytes=JournalCsv.export(DemoBook().putEntry(entry,emptyMap()))
        EncryptedLedgerStore.open(context).use{store->
            val saved=store.importCsv(store.loadCalendar(),bytes)
            assertEquals(listOf(entry),saved.finance.journal.entries)
            assertTrue(runCatching{store.importCsv(saved,bytes)}.isFailure)
            assertEquals(saved,store.loadCalendar())
        }
    }
}
