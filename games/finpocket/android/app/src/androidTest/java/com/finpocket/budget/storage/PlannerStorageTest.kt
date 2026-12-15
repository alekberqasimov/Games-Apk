package com.finpocket.budget.storage

import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.db.SupportSQLiteOpenHelper
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import com.finpocket.budget.domain.*
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class PlannerStorageTest {
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private val date=LocalDate.of(2026,12,1)
    private val limit=BudgetLimit(BudgetPeriod(BudgetCycle.MONTH,date),Money(100000,"AZN"),"food")
    private val goal=SavingGoal("g","Synthetic",Money(300000,"AZN"),Money(120000,"AZN"),date,date.plusMonths(3),SavingSchedule(SavingFrequency.MONTHLY))
    @Before @After fun clear() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }

    @Test fun plansPersistAndDoNotMutateJournal() {
        var saved=PlanningBook()
        var journal=DemoBook()
        EncryptedLedgerStore.open(context).use{store->
            journal=store.execute(store.loadJournal(),JournalCommand.LoadSample(date))
            var plan=store.loadPlanning()
            fun apply(command:PlanningCommand){plan=store.executePlanning(plan,command)}
            apply(PlanningCommand.AddBudget(limit))
            apply(PlanningCommand.CopyBudget(limit,true,date.plusMonths(1)))
            val copied=plan.budgets.single{it.period.start==date.plusMonths(1)}
            assertEquals(85000L,copied.carryIn.minor)
            apply(PlanningCommand.EditBudget(limit,Money(110000,"AZN")))
            apply(PlanningCommand.AddGoal(goal))
            apply(PlanningCommand.RecordMovement(goal.id,SavingMovement.DEPOSIT,Money(30000,"AZN"),date))
            apply(PlanningCommand.RecordMovement(goal.id,SavingMovement.WITHDRAWAL,Money(10000,"AZN"),date))
            apply(PlanningCommand.SetMode(goal.id,GoalMode.PAUSED))
            assertEquals(140000L,GoalMath.evaluate(plan.goals.single(),plan.movements,date).saved.minor)
            assertEquals(journal,store.loadJournal())
            saved=plan
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadPlanning())
            assertEquals(journal,store.loadJournal())
            assertEquals(GoalMode.PAUSED,saved.goals.single().mode)
            assertEquals(2,saved.movements.size)
        }
    }
    @Test fun staleDuplicateWrongCurrencyAndUnsafeWithdrawalRejected() {
        EncryptedLedgerStore.open(context).use{store->
            val journal=store.loadJournal()
            val empty=store.loadPlanning()
            val budget=store.executePlanning(empty,PlanningCommand.AddBudget(limit))
            assertTrue(runCatching{store.executePlanning(empty,PlanningCommand.AddGoal(goal))}.isFailure)
            assertTrue(runCatching{store.executePlanning(budget,PlanningCommand.AddBudget(limit.copy(ceiling=Money(200000,"AZN"))))}.isFailure)
            assertTrue(runCatching{store.executePlanning(budget,PlanningCommand.CopyBudget(limit,true,date))}.isFailure)
            val plan=store.executePlanning(budget,PlanningCommand.AddGoal(goal))
            assertTrue(runCatching{store.executePlanning(plan,PlanningCommand.RecordMovement(goal.id,SavingMovement.DEPOSIT,Money(1,"USD"),date))}.isFailure)
            assertTrue(runCatching{store.executePlanning(plan,PlanningCommand.RecordMovement(goal.id,SavingMovement.WITHDRAWAL,Money(120001,"AZN"),date))}.isFailure)
            assertTrue(runCatching{store.execute(journal,JournalCommand.DeleteCategory("food"))}.isFailure)
            assertEquals(plan,store.loadPlanning())
            assertEquals(journal,store.loadJournal())
        }
    }
    @Test fun migrateEncryptedV2AndRetainLedgerFieldsAudit() {
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/2.json")
            .bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try {
            val callback=object:SupportSQLiteOpenHelper.Callback(2) {
                override fun onConfigure(db:SupportSQLiteDatabase){db.setForeignKeyConstraintsEnabled(true)}
                override fun onCreate(db:SupportSQLiteDatabase){
                    val entities=schema.getJSONArray("entities")
                    for(i in 0 until entities.length()){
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
                db.execSQL("INSERT INTO accounts(id,currency,openingMinor,label) VALUES('cash','AZN',0,'Synthetic cash')")
                db.execSQL("INSERT INTO categories(id,kind,archived,label) VALUES('food','EXPENSE',0,'Food')")
                val day=date.toEpochDay()
                db.execSQL("INSERT INTO entries(id,kind,accountId,minor,currency,epochDay,categoryId) VALUES('e','EXPENSE','cash',500,'AZN',?,'food')",arrayOf(day))
                db.execSQL("INSERT INTO field_definitions VALUES('f','food','Reference','TEXT',1,0)")
                db.execSQL("INSERT INTO field_values VALUES('e','f','Synthetic')")
                val snapshot=JSONObject().put("id","e").put("kind","EXPENSE").put("accountId","cash").put("minor",500).put("currency","AZN").put("epochDay",day).put("categoryId","food").put("destinationId",JSONObject.NULL).toString()
                val fields=JSONObject().put("f",JSONObject().put("label","Reference").put("type","TEXT").put("value","Synthetic")).toString()
                db.execSQL("INSERT INTO entry_audit(entryId,action,atMillis,afterJson,afterFieldsJson) VALUES('e','CREATE',1,?,?)",arrayOf(snapshot,fields))
            }
        } finally {passphrase.fill(0)}
        EncryptedLedgerStore.open(context).use{store->
            val journal=store.loadJournal()
            assertEquals(-500L,journal.ledger.balance("cash").minor)
            assertEquals("Synthetic",journal.values.getValue("e").getValue("f"))
            assertEquals("Synthetic",journal.audit.single().afterFields.getValue("f"))
            assertEquals("Synthetic cash",journal.accountNames["cash"])
            assertEquals(PlanningBook(),store.loadPlanning())
            val plan=store.executePlanning(store.loadPlanning(),PlanningCommand.AddBudget(limit))
            assertEquals(500L,BudgetMath.evaluate(plan.budgets.single(),journal.accounts,journal.categories,journal.entries).spent.minor)
            assertEquals(journal,store.loadJournal())
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(1,store.loadPlanning().budgets.size)
            assertEquals(1,store.loadJournal().audit.size)
        }
    }
}
