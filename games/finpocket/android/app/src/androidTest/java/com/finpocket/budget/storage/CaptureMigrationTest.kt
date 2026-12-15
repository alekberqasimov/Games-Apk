package com.finpocket.budget.storage
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.awaitIdleAndForget
import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.db.SupportSQLiteOpenHelper
import com.finpocket.budget.domain.*
import org.json.JSONObject
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
class CaptureMigrationTest{
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private val day=LocalDate.of(2025,1,31)
    @Before @After fun clear(){
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun migrateV6PreservesLedgerAndStartsEmptyCapture(){
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/6.json").bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try{
            val callback=object:SupportSQLiteOpenHelper.Callback(6){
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
                db.execSQL("INSERT INTO accounts(id,currency,openingMinor) VALUES('cash','AZN',0)")
                db.execSQL("INSERT INTO categories(id,kind,parentId,archived) VALUES('food','EXPENSE',NULL,0)")
                db.execSQL("INSERT INTO entries(id,kind,accountId,minor,currency,epochDay,categoryId,destinationId) VALUES('purchase','EXPENSE','cash',10000,'AZN',${day.toEpochDay()},'food',NULL)")
            }
        }finally{passphrase.fill(0)}
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            val before=store.loadCalendar()
            val book=before.finance.journal
            assertEquals("purchase",book.entries.single().id)
            assertEquals(-10000L,book.ledger.balance("cash").minor)
            assertTrue(store.captureFixtureState().pending.isEmpty())
            assertTrue(store.captureFixtureState().tombstones.isEmpty())
            assertTrue(store.captureFixtureRules().isEmpty())
            val gate=CaptureInboxReview.Gate(0,true,true,true,true,true,true,setOf("synthetic-v1"))
            val candidate=CaptureRuleReview.parseSynthetic("synthetic-v1","EXPENSE 12.34 AZN 2025-01-31")
            val now=1_800_000_000_000L
            assertEquals(CaptureInboxReview.Outcome.ADDED,store.captureFixtureIngest(gate,0,"migration-fixture",candidate,now,now))
            assertEquals(before,store.loadCalendar())
            saved=before
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadCalendar())
            assertEquals(1,store.captureFixtureState().pending.size)
        }
    }
}
