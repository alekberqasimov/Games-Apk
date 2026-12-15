package com.finpocket.budget.storage

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import com.finpocket.budget.domain.*
import org.junit.Assert.*
import org.junit.Before
import org.junit.After
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class JournalIntegrationTest {
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    private val date=LocalDate.of(2026,12,14)
    private val wrapped get()=File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)
    @Before @After fun clearFixture() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(wrapped).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun journalCommandsPersistAcrossReopen() {
        var expected=DemoBook()
        EncryptedLedgerStore.open(context).use{store->
            var book=store.loadJournal()
            assertTrue(book.isPristine())
            fun execute(c:JournalCommand) { book=store.execute(book,c) }
            execute(JournalCommand.AddAccount("Synthetic wallet","AZN"))
            val wallet=book.accounts.single{book.accountNames[it.id]=="Synthetic wallet"}.id
            execute(JournalCommand.RenameAccount(wallet,"Renamed wallet"))
            execute(JournalCommand.AddCategory("Synthetic category",EntryKind.EXPENSE,"food"))
            val cat=book.categories.single{book.categoryNames[it.id]=="Synthetic category"}.id
            execute(JournalCommand.AddField(cat,"Reference",true,FieldType.SELECT,"Cash|Card"))
            val field=book.fields.single().id
            val entry=Entry("purchase",EntryKind.EXPENSE,wallet,Money(1234,"AZN"),date,cat)
            execute(JournalCommand.PutEntry(entry,mapOf(field to "Card")))
            execute(JournalCommand.RenameField(field,"Payment method"))
            execute(JournalCommand.ArchiveField(field))
            execute(JournalCommand.PutEntry(entry.copy(amount=Money(1500,"AZN")),emptyMap()))
            execute(JournalCommand.ArchiveCategory(cat))
            assertEquals("Card",book.values.getValue("purchase")[field])
            assertEquals(-1500L,book.ledger.balance(wallet).minor)
            assertEquals(2,book.audit.size)
            assertTrue(runCatching{store.execute(book,JournalCommand.DeleteField(field))}.isFailure)
            assertTrue(runCatching{store.execute(book,JournalCommand.DeleteAccount(wallet))}.isFailure)
            expected=book
        }
        EncryptedLedgerStore.open(context).use{store->
            val book=store.loadJournal()
            assertEquals(expected,book)
            val next=store.execute(book,JournalCommand.DeleteEntry("purchase"))
            assertTrue(next.entries.isEmpty())
            assertEquals(3,next.audit.size)
            assertEquals("Card",next.audit.last().beforeFields.values.single())
            assertTrue(runCatching{store.execute(next,JournalCommand.DeleteField(next.fields.single().id))}.isFailure)
        }
    }
    @Test fun staleCommandAndInvalidInputDoNotMutate() {
        EncryptedLedgerStore.open(context).use{store->
            val original=store.loadJournal()
            val current=store.execute(original,JournalCommand.AddField("salary","Required",true,FieldType.TEXT,""))
            assertTrue(runCatching{store.execute(original,JournalCommand.RenameAccount("cash","Stale"))}.isFailure)
            val entry=Entry("income",EntryKind.INCOME,"cash",Money(100,"AZN"),date,"salary")
            assertTrue(runCatching{store.execute(current,JournalCommand.PutEntry(entry,emptyMap()))}.isFailure)
            assertEquals(current,store.loadJournal())
            val saved=store.execute(current,JournalCommand.PutEntry(entry,mapOf(current.fields.single().id to "Synthetic")))
            assertEquals(1,saved.entries.size)
            assertEquals(1,saved.audit.size)
        }
    }
    @Test fun sampleIsAtomicAndCannotOverwriteExistingJournal() {
        EncryptedLedgerStore.open(context).use{store->
            val initial=store.loadJournal()
            val book=store.execute(initial,JournalCommand.LoadSample(date))
            assertEquals(4,book.entries.size)
            assertEquals(4,book.audit.size)
            assertEquals(145000L,book.ledger.totals("AZN",date.withDayOfMonth(1),date.plusMonths(1).withDayOfMonth(1)).net.minor)
            assertTrue(runCatching{store.execute(book,JournalCommand.LoadSample(date))}.isFailure)
            assertEquals(book,store.loadJournal())
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(4,store.loadJournal().entries.size)
        }
    }
    @Test fun missingDatabaseDoesNotSilentlyReinitialize() {
        EncryptedLedgerStore.open(context).use{it.loadJournal()}
        val envelope=wrapped.readBytes()
        assertTrue(context.deleteDatabase(LedgerKeyVault.DB_NAME))
        assertTrue(runCatching{EncryptedLedgerStore.open(context)}.isFailure)
        assertArrayEquals(envelope,wrapped.readBytes())
        assertFalse(context.getDatabasePath(LedgerKeyVault.DB_NAME).exists())
    }
}
