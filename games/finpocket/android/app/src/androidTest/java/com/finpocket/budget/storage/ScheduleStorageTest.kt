package com.finpocket.budget.storage

import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.db.SupportSQLiteOpenHelper
import org.json.JSONObject
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import com.finpocket.budget.domain.*
import org.junit.After
import org.junit.Before
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.*

@RunWith(AndroidJUnit4::class)
class ScheduleStorageTest {
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    private val date=LocalDate.of(2026,12,14)
    private val now=Instant.parse("2026-12-14T12:00:00Z")
    private val window=DateWindow(date,date.plusDays(2))
    private fun schedule(id:String="rent")=ScheduledPayment(id,"Synthetic rent",EntryKind.EXPENSE,"cash","other",
        Money(1500,"AZN"),date,LocalTime.of(10,0),ZoneOffset.UTC,Recurrence.DAILY)
    @Before @After fun clear() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }

    @Test fun postIsAtomicAndIdempotentAcrossReopen() {
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            val field=store.addField("other","Required note",true)
            val initial=store.loadCalendar()
            val ready=store.executeCalendar(initial,CalendarCommand.Add(schedule()),now)
            val post=CalendarCommand.Post("rent",date,mapOf(field to "Synthetic"))
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date),now)}.isFailure)
            assertEquals(ready,store.loadCalendar())
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date.plusDays(1),mapOf(field to "Future")),now)}.isFailure)
            saved=store.executeCalendar(ready,post,now)
            assertTrue(runCatching{store.executeCalendar(ready,post,now)}.isFailure)
            assertTrue(runCatching{store.executeCalendar(saved,post,now)}.isFailure)
            val entry=saved.finance.journal.entries.single()
            assertEquals("scheduled:rent:2026-12-14",entry.id)
            assertEquals(1,saved.finance.journal.audit.size)
            assertEquals("Synthetic",saved.finance.journal.values[entry.id]?.get(field))
            assertTrue(runCatching{store.put(entry.copy(amount=Money(1,"AZN")),mapOf(field to "Edit"))}.isFailure)
            assertTrue(runCatching{store.delete(entry.id)}.isFailure)
            assertEquals(1500L,saved.report("AZN",window,AnalyticsPeriod.DAY).actual.expenses.minor)
            assertEquals(1500L,saved.forecast("AZN",window,now).scheduled.expenses.minor)
            assertEquals(saved,store.loadCalendar())
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadCalendar())
            assertEquals(OccurrenceState.POSTED,store.loadCalendar().review(window,now).first().occurrence.state)
        }
    }

    @Test fun manualMatchAndSkipDoNotInventMoney() {
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            val manual=Entry("manual",EntryKind.EXPENSE,"cash",Money(1500,"AZN"),date,"other")
            store.put(manual)
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            val review=ready.review(window,now).first()
            assertEquals(OccurrenceState.CONFLICT,review.occurrence.state)
            assertEquals(listOf(manual),review.possibleMatches)
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date),now)}.isFailure)
            val matched=store.executeCalendar(ready,CalendarCommand.Match("rent",date,"manual"),now)
            assertEquals(listOf(manual),matched.finance.journal.entries)
            assertTrue(runCatching{store.delete("manual")}.isFailure)
            assertTrue(runCatching{store.put(manual.copy(amount=Money(2000,"AZN")))}.isFailure)
            saved=store.executeCalendar(matched,CalendarCommand.Skip("rent",date.plusDays(1)),now)
            assertEquals(listOf(OccurrenceState.POSTED,OccurrenceState.REMOVED),saved.review(window,now).map{it.occurrence.state})
            assertEquals(1500L,saved.forecast("AZN",window,now).projected.expenses.minor)
            assertTrue(runCatching{store.executeCalendar(saved,CalendarCommand.Skip("rent",date.plusDays(1)),now)}.isFailure)
        }
        EncryptedLedgerStore.open(context).use{store->assertEquals(saved,store.loadCalendar())}
    }

    @Test fun archivedCategoryBlocksPostingAndDisabledScheduleStopsForecast() {
        EncryptedLedgerStore.open(context).use{store->
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            assertTrue(runCatching{store.executeFinance(ready.finance,JournalCommand.DeleteCategory("other"))}.isFailure)
            store.executeFinance(ready.finance,JournalCommand.ArchiveCategory("other"))
            val blocked=store.loadCalendar()
            assertEquals(OccurrenceState.BLOCKED,blocked.review(window,now).first().occurrence.state)
            assertTrue(runCatching{store.executeCalendar(blocked,CalendarCommand.Post("rent",date),now)}.isFailure)
            val disabled=store.executeCalendar(blocked,CalendarCommand.Enable("rent",false),now)
            assertTrue(disabled.review(window,now).isEmpty())
            assertEquals(0L,disabled.forecast("AZN",window,now).scheduled.expenses.minor)
        }
    }

    @Test fun migrateEncryptedV4PreservesLedgerPlannerAndLinks() {
        val instrumentation=InstrumentationRegistry.getInstrumentation()
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/4.json")
            .bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try {
            val callback=object:SupportSQLiteOpenHelper.Callback(4) {
                override fun onConfigure(db:SupportSQLiteDatabase){db.setForeignKeyConstraintsEnabled(true)}
                override fun onCreate(db:SupportSQLiteDatabase) {
                    val entities=schema.getJSONArray("entities")
                    for(i in 0 until entities.length()) {
                        val entity=entities.getJSONObject(i)
                        val table=entity.getString("tableName")
                        db.execSQL(entity.getString("createSql").replace("\${TABLE_NAME}",table))
                        val indices=entity.optJSONArray("indices")?:continue
                        for(j in 0 until indices.length())db.execSQL(indices.getJSONObject(j).getString("createSql").replace("\${TABLE_NAME}",table))
                    }
                    val setup=schema.getJSONArray("setupQueries")
                    for(i in 0 until setup.length())db.execSQL(setup.getString(i))
                }
                override fun onUpgrade(db:SupportSQLiteDatabase,oldVersion:Int,newVersion:Int)=error("Unexpected fixture upgrade")
            }
            val config=SupportSQLiteOpenHelper.Configuration.builder(context).name(LedgerKeyVault.DB_NAME).callback(callback).build()
            PreservingCipherFactory(passphrase).create(config).use{helper->
                val db=helper.writableDatabase
                val day=date.toEpochDay()
                db.execSQL("INSERT INTO accounts VALUES('cash','AZN',100000,'Cash')")
                db.execSQL("INSERT INTO accounts VALUES('reserve','AZN',0,'Reserve')")
                db.execSQL("INSERT INTO categories VALUES('other','EXPENSE',NULL,0,'Other')")
                db.execSQL("INSERT INTO field_definitions VALUES('f','other','Note','TEXT',1,0)")
                db.execSQL("INSERT INTO entries VALUES('old-expense','EXPENSE','cash',1500,'AZN',?,'other',NULL)",arrayOf(day))
                db.execSQL("INSERT INTO entries VALUES('m1','TRANSFER','cash',30000,'AZN',?,NULL,'reserve')",arrayOf(day))
                db.execSQL("INSERT INTO field_values VALUES('old-expense','f','Old note')")
                db.execSQL("INSERT INTO budgets VALUES('MONTH',?,'AZN','other','other',20000,0)",arrayOf(date.withDayOfMonth(1).toEpochDay()))
                db.execSQL("INSERT INTO saving_goals VALUES('g','Laptop','AZN',300000,0,?,?,'MONTHLY',1,'NORMAL','ACTIVE')",arrayOf(day,date.plusMonths(3).toEpochDay()))
                db.execSQL("INSERT INTO goal_movements VALUES('m1','g','AZN',1,?,'DEPOSIT',30000)",arrayOf(day))
                db.execSQL("INSERT INTO goal_wallet_links VALUES('g','reserve')")
                db.execSQL("INSERT INTO goal_transfer_links VALUES('m1','m1')")
                fun snapshot(id:String,kind:String,minor:Long,category:String?,destination:String?)=JSONObject()
                    .put("id",id).put("kind",kind).put("accountId","cash").put("minor",minor).put("currency","AZN")
                    .put("epochDay",day).put("categoryId",category?:JSONObject.NULL).put("destinationId",destination?:JSONObject.NULL).toString()
                val fields=JSONObject().put("f",JSONObject().put("label","Note").put("type","TEXT").put("value","Old note")).toString()
                db.execSQL("INSERT INTO entry_audit(entryId,action,atMillis,afterJson,afterFieldsJson) VALUES('old-expense','CREATE',?,?,?)",
                    arrayOf(now.toEpochMilli(),snapshot("old-expense","EXPENSE",1500,"other",null),fields))
                db.execSQL("INSERT INTO entry_audit(entryId,action,atMillis,afterJson,afterFieldsJson) VALUES('m1','CREATE',?,?,?)",
                    arrayOf(now.toEpochMilli(),snapshot("m1","TRANSFER",30000,null,"reserve"),"{}"))
            }
        }finally{passphrase.fill(0)}
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val migrated=store.loadCalendar()
            val finance=migrated.finance
            assertTrue(migrated.payments.isEmpty() && migrated.resolutions.isEmpty())
            assertEquals(2,finance.journal.entries.size)
            assertEquals(2,finance.journal.audit.size)
            assertEquals("Old note",finance.journal.values["old-expense"]?.get("f"))
            assertEquals(68500L,finance.journal.ledger.balance("cash").minor)
            assertEquals(30000L,finance.journal.ledger.balance("reserve").minor)
            assertEquals(20000L,finance.planner.budgets.single().ceiling.minor)
            assertEquals("g",finance.planner.goals.single().id)
            assertEquals(listOf(GoalWalletLink("g","reserve")),finance.walletLinks)
            assertEquals(listOf(GoalTransferLink("m1","m1")),finance.transferLinks)
            val ready=store.executeCalendar(migrated,CalendarCommand.Add(schedule()),now)
            saved=store.executeCalendar(ready,CalendarCommand.Match("rent",date,"old-expense"),now)
            assertEquals(finance,saved.finance)
        }
        EncryptedLedgerStore.open(context).use{store->assertEquals(saved,store.loadCalendar())}
    }

    @Test fun explicitSeparateConfirmationPreservesExistingManualEntry() {
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            val manual=Entry("manual",EntryKind.EXPENSE,"cash",Money(1500,"AZN"),date,"other")
            store.put(manual)
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            val separate=store.executeCalendar(ready,CalendarCommand.Post("rent",date,confirmSeparate=true),now)
            assertEquals(2,separate.finance.journal.entries.size)
            assertTrue(manual in separate.finance.journal.entries)
            assertEquals(3000L,separate.report("AZN",window,AnalyticsPeriod.DAY).actual.expenses.minor)
            assertEquals(ScheduleDecision.POSTED,separate.resolutions.single().decision)
        }
    }
    @Test fun futureSubscriptionRevisionPersistsWithoutChangingHistory(){
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            val posted=store.executeCalendar(ready,CalendarCommand.Post("rent",date),now)
            val command=CalendarCommand.ReviseSubscription("rent","rent-new",date.plusDays(1),Money(2200,"AZN"))
            saved=store.executeCalendar(posted,command,now)
            assertEquals(posted.finance,saved.finance)
            assertEquals(posted.resolutions,saved.resolutions)
            assertEquals(1500L,saved.forecast("AZN",window,now).actual.expenses.minor)
            assertEquals(2200L,saved.forecast("AZN",window,now).scheduled.expenses.minor)
            assertTrue(runCatching{store.executeCalendar(saved,command,now)}.isFailure)
            assertEquals(saved,store.loadCalendar())
        }
        EncryptedLedgerStore.open(context).use{store->assertEquals(saved,store.loadCalendar())}
    }

    @Test fun nativePageSizeMatchesRunnerAndEncryptedLedgerReopens(){
        val pageSize=android.system.Os.sysconf(android.system.OsConstants._SC_PAGESIZE)
        assertTrue("Unsupported process page size: $pageSize",pageSize in setOf(4096L,16384L))
        val expected=InstrumentationRegistry.getArguments().getString("finpocketExpectedPageSize")
        if(expected!=null)assertEquals("Process page size differs from requested profile",expected.toLong(),pageSize)
        val entry=Entry("native-page-check",EntryKind.EXPENSE,"cash",Money(1234,"AZN"),date,"other")
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val initial=store.loadCalendar()
            saved=store.executeCalendar(initial,JournalCommand.PutEntry(entry, emptyMap()))
            assertEquals(-1234L,saved.finance.journal.ledger.balance("cash").minor)
            assertEquals(1,saved.finance.journal.audit.size)
        }
        val header=ByteArray(16)
        java.io.DataInputStream(context.getDatabasePath(LedgerKeyVault.DB_NAME).inputStream()).use{it.readFully(header)}
        assertFalse("Encrypted DB must not have a plaintext SQLite header",header.contentEquals("SQLite format 3\u0000".toByteArray(Charsets.US_ASCII)))
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadCalendar())
        }
    }

}
