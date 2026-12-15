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
import java.time.LocalDate
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneOffset
import org.json.JSONObject

@RunWith(AndroidJUnit4::class)
class DataRestoreStorageTest{
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    @Before @After fun clear(){
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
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

    @Test fun fullFinancialBackupPreservesRefundBudgetGoalCalendarAndAudit(){
        val day=LocalDate.of(2025,1,1)
        val now=Instant.parse("2025-01-01T12:00:00Z")
        lateinit var source:CalendarSnapshot
        val payload=EncryptedLedgerStore.open(context).use{store->
            var state=store.loadCalendar()
            fun apply(command:JournalCommand){state=store.executeCalendar(state,command)}
            apply(JournalCommand.AddCategory("Synthetic groceries",EntryKind.EXPENSE,"food","groceries"))
            apply(JournalCommand.AddField("groceries","Synthetic reference",true,FieldType.TEXT,""))
            val field=state.finance.journal.fields.single().id
            apply(JournalCommand.PutEntry(Entry("income",EntryKind.INCOME,"cash",Money(100000,"AZN"),day,"salary"),emptyMap()))
            apply(JournalCommand.PutEntry(Entry("purchase",EntryKind.EXPENSE,"cash",Money(12000,"AZN"),day,"groceries"),mapOf(field to "Synthetic")))
            apply(JournalCommand.AddRefund("purchase",Money(4000,"AZN"),day,"partial-refund"))
            apply(JournalCommand.PutEntry(Entry("transfer",EntryKind.TRANSFER,"cash",Money(10000,"AZN"),day,destinationId="card"),emptyMap()))
            apply(JournalCommand.PutEntry(Entry("usd-income",EntryKind.INCOME,"usd",Money(2000,"USD"),day,"salary"),emptyMap()))
            val budget=BudgetLimit(BudgetPeriod(BudgetCycle.MONTH,day),Money(50000,"AZN"),"food")
            state=store.executeCalendar(state,PlanningCommand.AddBudget(budget))
            val goal=SavingGoal("goal","Synthetic goal",Money(300000,"AZN"),Money(0,"AZN"),day,day.plusMonths(3),SavingSchedule(SavingFrequency.MONTHLY))
            state=store.executeCalendar(state,GoalWalletCommand.Create(goal,"reserve"))
            state=store.executeCalendar(state,GoalWalletCommand.Move("goal","cash",SavingMovement.DEPOSIT,Money(5000,"AZN"),day,"goal-move"))
            val payment=ScheduledPayment("rent","Synthetic rent",EntryKind.EXPENSE,"cash","other",Money(1500,"AZN"),day,LocalTime.of(10,0),ZoneOffset.UTC,Recurrence.DAILY)
            state=store.executeCalendar(state,CalendarCommand.Add(payment),now)
            state=store.executeCalendar(state,CalendarCommand.Post("rent",day),now)
            state=store.executeCalendar(state,CalendarCommand.Skip("rent",day.plusDays(1)),now)
            source=state
            store.portablePayload(source)
        }
        val pass="synthetic-restore-test".toCharArray()
        var sealed:ByteArray?=null
        var opened:ByteArray?=null
        try{
            val file=PortableBackup.seal(payload,pass)
            sealed=file
            val decoded=PortableBackup.open(file,pass)
            opened=decoded
            assertArrayEquals(payload,decoded)
            clear()
            EncryptedLedgerStore.open(context).use{store->
                val fresh=store.loadCalendar()
                val restored=store.restorePortable(fresh,decoded)
                assertEquals(source,restored)
                val journal=restored.finance.journal
                assertEquals(75500L,journal.ledger.balance("cash").minor)
                assertEquals(10000L,journal.ledger.balance("card").minor)
                assertEquals(5000L,journal.ledger.balance("reserve").minor)
                assertEquals(2000L,journal.ledger.balance("usd").minor)
                val totals=journal.ledger.totals("AZN",day,day.plusMonths(1))
                assertEquals(100000L,totals.income.minor)
                assertEquals(9500L,totals.expenses.minor)
                assertEquals(90500L,totals.net.minor)
                assertEquals("purchase",journal.entries.single{it.id=="partial-refund"}.refundOf)
                assertEquals(1,restored.finance.planner.budgets.size)
                assertEquals(1,restored.finance.walletLinks.size)
                assertEquals(1,restored.finance.transferLinks.size)
                assertEquals(2,restored.resolutions.size)
                assertEquals(source.finance.journal.audit,journal.audit)
                assertEquals(source.finance.journal.values,journal.values)
            }
            EncryptedLedgerStore.open(context).use{assertEquals(source,it.loadCalendar())}
        }finally{
            payload.fill(0);pass.fill('\u0000');sealed?.fill(0);opened?.fill(0)
        }
    }
    @Test fun invalidHistoricalAuditRollsBackAfterStructuralValidation(){
        val day=LocalDate.of(2025,1,1)
        val original=EncryptedLedgerStore.open(context).use{store->
            val fresh=store.loadCalendar()
            val entry=Entry("deleted-expense",EntryKind.EXPENSE,"cash",Money(500,"AZN"),day,"food")
            val created=store.executeCalendar(fresh,JournalCommand.PutEntry(entry,emptyMap()))
            val deleted=store.executeCalendar(created,JournalCommand.DeleteEntry(entry.id))
            store.portablePayload(deleted)
        }
        var invalid:ByteArray?=null
        try{
            val rows=LogicalBackup.decode(original).rows.toMutableMap()
            // Keep CREATE/DELETE chain internally consistent, but make both historical
            // snapshots INCOME against an EXPENSE category. No live entry exposes it.
            rows["entry_audit"]=rows.getValue("entry_audit").map{row->
                row.toMutableList().apply{
                    for(index in listOf(4,5)){
                        val json=this[index] as? String ?: continue
                        this[index]=JSONObject(json).put("kind","INCOME").toString()
                    }
                }
            }
            val bad=LogicalBackup.encode(rows)
            invalid=bad
            assertEquals(0,LogicalBackup.inspect(bad).entries)
            clear()
            EncryptedLedgerStore.open(context).use{store->
                val fresh=store.loadCalendar()
                assertTrue(runCatching{store.restorePortable(fresh,bad)}.isFailure)
                assertEquals(fresh,store.loadCalendar())
                // Same installation must still be writable after rollback.
                val restored=store.restorePortable(fresh,original)
                assertEquals(2,restored.finance.journal.audit.size)
                assertTrue(restored.finance.journal.entries.isEmpty())
            }
        }finally{original.fill(0);invalid?.fill(0)}
    }
    @Test fun extendedFieldsPersistAndRestoreWithAudit(){
        val entry=Entry("typed-restore",EntryKind.EXPENSE,"cash",Money(500,"AZN"),LocalDate.of(2025,1,1),"food")
        lateinit var source:CalendarSnapshot
        val payload=EncryptedLedgerStore.open(context).use{store->
            var state=store.loadCalendar()
            for(type in listOf(FieldType.AMOUNT,FieldType.URL,FieldType.NOTES)){
                state=store.executeCalendar(state,JournalCommand.AddField("food","Synthetic "+type.name,true,type,""))
            }
            val ids=state.finance.journal.fields.associate{it.type to it.id}
            val amount=ids.getValue(FieldType.AMOUNT)
            val url=ids.getValue(FieldType.URL)
            val note=ids.getValue(FieldType.NOTES)
            val input=mapOf(amount to "12,3 USD",url to "https://example.org/invoice",note to "Synthetic note")
            assertTrue(runCatching{store.executeCalendar(state,JournalCommand.PutEntry(entry,input- note))}.isFailure)
            assertTrue(runCatching{store.executeCalendar(state,JournalCommand.PutEntry(entry,input+(url to "file:///tmp/test")))}.isFailure)
            assertEquals(state,store.loadCalendar())
            state=store.executeCalendar(state,JournalCommand.PutEntry(entry,input))
            val original=state.finance.journal
            assertEquals("12.30 USD",original.values.getValue(entry.id).getValue(amount))
            assertEquals(-500L,original.ledger.balance("cash").minor)
            state=store.executeCalendar(state,JournalCommand.ArchiveField(note))
            state=store.executeCalendar(state,JournalCommand.PutEntry(entry.copy(amount=Money(600,"AZN")),mapOf(amount to "13.00 USD",url to "https://example.org/invoice")))
            val updated=state.finance.journal
            assertEquals("Synthetic note",updated.values.getValue(entry.id).getValue(note))
            assertEquals("12.30 USD",updated.audit.last().beforeFields.getValue(amount))
            assertEquals("13.00 USD",updated.audit.last().afterFields.getValue(amount))
            assertEquals(-600L,updated.ledger.balance("cash").minor)
            source=state
            store.portablePayload(source)
        }
        val pass="synthetic-fields-backup".toCharArray()
        var sealed:ByteArray?=null
        var decoded:ByteArray?=null
        try{
            EncryptedLedgerStore.open(context).use{assertEquals(source,it.loadCalendar())}
            val encrypted=PortableBackup.seal(payload,pass)
            sealed=encrypted
            val opened=PortableBackup.open(encrypted,pass)
            decoded=opened
            clear()
            EncryptedLedgerStore.open(context).use{store->
                assertEquals(source,store.restorePortable(store.loadCalendar(),opened))
            }
            EncryptedLedgerStore.open(context).use{assertEquals(source,it.loadCalendar())}
        }finally{
            payload.fill(0);pass.fill('\u0000');sealed?.fill(0);decoded?.fill(0)
        }
    }

}
