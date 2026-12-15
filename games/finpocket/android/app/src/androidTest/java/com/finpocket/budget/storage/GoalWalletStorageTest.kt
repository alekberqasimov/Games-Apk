package com.finpocket.budget.storage

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.db.SupportSQLiteOpenHelper
import com.finpocket.budget.domain.*
import org.json.JSONObject
import org.junit.After
import org.junit.Before
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class GoalWalletStorageTest {
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private val date=LocalDate.of(2026,12,14)
    private val goal=SavingGoal("g","Laptop",Money(300000,"AZN"),Money(0,"AZN"),date,date.plusMonths(3),SavingSchedule(SavingFrequency.MONTHLY))
    @Before @After fun clear() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun linkedTransfersPersistAndAreAtomic() {
        lateinit var saved:FinanceSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val sample=store.executeFinance(store.loadFinance(),JournalCommand.LoadSample(date))
            val bound=store.executeFinance(sample,GoalWalletCommand.Create(goal,"reserve"))
            val deposit=GoalWalletCommand.Move("g","cash",SavingMovement.DEPOSIT,Money(30000,"AZN"),date,"m1")
            val funded=store.executeFinance(bound,deposit)
            assertTrue(runCatching{store.executeFinance(bound,deposit)}.isFailure)
            assertTrue(runCatching{store.executeFinance(funded,deposit)}.isFailure)
            assertTrue(runCatching{store.executeFinance(funded,GoalWalletCommand.Move("g","cash",SavingMovement.WITHDRAWAL,Money(30001,"AZN"),date,"bad"))}.isFailure)
            assertTrue(runCatching{store.delete("m1")}.isFailure)
            assertTrue(runCatching{store.put(Entry("rogue",EntryKind.TRANSFER,"cash",Money(1,"AZN"),date,destinationId="reserve"))}.isFailure)
            assertTrue(runCatching{store.executeFinance(funded,PlanningCommand.SetMode("g",GoalMode.ARCHIVED))}.isFailure)
            assertEquals(funded,store.loadFinance())
            saved=store.executeFinance(funded,GoalWalletCommand.Move("g","card",SavingMovement.WITHDRAWAL,Money(10000,"AZN"),date,"m2"))
            assertEquals(20000L,saved.journal.ledger.balance("reserve").minor)
            assertEquals(sample.journal.ledger.balance("cash").minor-30000L,saved.journal.ledger.balance("cash").minor)
            assertEquals(sample.journal.ledger.balance("card").minor+10000L,saved.journal.ledger.balance("card").minor)
            assertEquals(sample.journal.ledger.totals("AZN",date.withDayOfMonth(1),date.plusMonths(1).withDayOfMonth(1)),saved.journal.ledger.totals("AZN",date.withDayOfMonth(1),date.plusMonths(1).withDayOfMonth(1)))
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadFinance())
            assertEquals(2,saved.transferLinks.size)
            assertEquals(6,saved.journal.audit.size)
        }
    }
    @Test fun migrateV3StandaloneGoalsWithoutInventingTransfers() {
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/3.json").bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try {
            val callback=object:SupportSQLiteOpenHelper.Callback(3) {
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
                db.execSQL("INSERT INTO accounts(id,currency,openingMinor) VALUES('cash','AZN',100000)")
                db.execSQL("INSERT INTO saving_goals VALUES('old','Standalone','AZN',300000,120000,?,?,'MONTHLY',1,'NORMAL','ACTIVE')",arrayOf(date.toEpochDay(),date.plusMonths(3).toEpochDay()))
                db.execSQL("INSERT INTO goal_movements VALUES('old-m','old','AZN',1,?,'DEPOSIT',30000)",arrayOf(date.toEpochDay()))
            }
        }finally{passphrase.fill(0)}
        EncryptedLedgerStore.open(context).use{store->
            val state=store.loadFinance()
            assertEquals(150000L,GoalMath.evaluate(state.planner.goals.single(),state.planner.movements,date).saved.minor)
            assertEquals(100000L,state.journal.ledger.balance("cash").minor)
            assertTrue(state.walletLinks.isEmpty() && state.transferLinks.isEmpty() && state.journal.entries.isEmpty())
            assertEquals(1,state.journal.accounts.size)
        }
    }
}
