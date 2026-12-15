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
class EncryptedStorageTest {
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    private val dbFile get()=context.getDatabasePath(LedgerKeyVault.DB_NAME)
    private val wrapped get()=File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)

    // Instrumentation tests own only this explicitly synthetic database/key.
    @Before @After fun clearFixture() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(wrapped).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun reopenAndAudit() {
        val entry=Entry("synthetic",EntryKind.INCOME,"wallet",Money(25000,"AZN"),LocalDate.of(2026,12,14),"salary")
        EncryptedLedgerStore.open(context).use { store ->
            store.seed(Account("wallet","AZN"),Category("salary",EntryKind.INCOME))
            store.put(entry)
            store.put(entry.copy(amount=Money(30000,"AZN")))
            assertEquals(30000L,store.balance("wallet").minor)
        }
        val header=ByteArray(16)
        java.io.DataInputStream(dbFile.inputStream()).use{it.readFully(header)}
        assertFalse(header.contentEquals("SQLite format 3\u0000".toByteArray()))
        EncryptedLedgerStore.open(context).use { store ->
            assertEquals(30000L,store.balance("wallet").minor)
            assertEquals(listOf("CREATE","UPDATE"),store.audit().map{it.action})
            assertTrue(runCatching{store.put(entry.copy(accountId="missing"))}.isFailure)
            assertEquals(2,store.audit().size)
            store.delete("synthetic")
            assertEquals(0L,store.balance("wallet").minor)
            assertEquals("DELETE",store.audit().last().action)
        }
    }
    @Test fun failedSeedRollsBackAccountAndPreservesExistingData() {
        val date=LocalDate.of(2026,12,14)
        EncryptedLedgerStore.open(context).use { store ->
            store.seed(Account("wallet","AZN"),Category("salary",EntryKind.INCOME))
            store.put(Entry("original",EntryKind.INCOME,"wallet",Money(25000,"AZN"),date,"salary"))
            // The account insert occurs before the duplicate category insert.
            assertTrue(runCatching {
                store.seed(Account("rollback","AZN"),Category("salary",EntryKind.INCOME))
            }.isFailure)
            assertTrue(runCatching { store.balance("rollback") }.isFailure)
            assertEquals(25000L,store.balance("wallet").minor)
            assertEquals(1,store.audit().size)
        }
        EncryptedLedgerStore.open(context).use { store ->
            assertTrue(runCatching { store.balance("rollback") }.isFailure)
            assertEquals(25000L,store.balance("wallet").minor)
        }
    }
    @Test fun fixtureCleanupGuardRefusesLiveStore() {
        EncryptedLedgerStore.assertClosedForInstrumentation(context)
        EncryptedLedgerStore.open(context).use {
            assertTrue(runCatching{EncryptedLedgerStore.assertClosedForInstrumentation(context)}.isFailure)
        }
        EncryptedLedgerStore.assertClosedForInstrumentation(context)
    }
    @Test fun repeatedCloseDoesNotReleaseNewStore() {
        val first=EncryptedLedgerStore.open(context)
        first.close()
        EncryptedLedgerStore.open(context).use { second ->
            first.close()
            assertTrue(runCatching{EncryptedLedgerStore.open(context)}.isFailure)
            assertTrue(runCatching{first.entries()}.isFailure)
            assertTrue(second.entries().isEmpty())
        }
    }
    @Test fun tamperedEnvelopePreservesDatabase() {
        EncryptedLedgerStore.open(context).use { it.seed(Account("wallet","AZN"),Category("salary",EntryKind.INCOME)) }
        val original=dbFile.readBytes()
        val envelope=wrapped.readBytes()
        envelope[envelope.lastIndex]=(envelope.last().toInt() xor 1).toByte()
        wrapped.writeBytes(envelope)
        assertTrue(runCatching{EncryptedLedgerStore.open(context)}.isFailure)
        assertArrayEquals(original,dbFile.readBytes())
    }
    @Test fun missingKeyPreservesDatabase() {
        EncryptedLedgerStore.open(context).use { it.seed(Account("wallet","AZN"),Category("salary",EntryKind.INCOME)) }
        val original=dbFile.readBytes()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
        assertTrue(runCatching{EncryptedLedgerStore.open(context)}.isFailure)
        assertArrayEquals(original,dbFile.readBytes())
        assertTrue(wrapped.exists())
    }
    @Test fun absentEnvelopeDoesNotCreateReplacement() {
        EncryptedLedgerStore.open(context).use { it.seed(Account("wallet","AZN"),Category("salary",EntryKind.INCOME)) }
        val original=dbFile.readBytes()
        android.util.AtomicFile(wrapped).delete()
        assertTrue(runCatching{EncryptedLedgerStore.open(context)}.isFailure)
        assertFalse(wrapped.exists())
        assertArrayEquals(original,dbFile.readBytes())
    }
}
