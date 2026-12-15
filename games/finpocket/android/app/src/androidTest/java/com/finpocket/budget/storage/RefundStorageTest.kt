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
class RefundStorageTest{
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
    @Test fun migrateV5ThenRecordRefundAndReopen(){
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/5.json").bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try{
            val callback=object:SupportSQLiteOpenHelper.Callback(5){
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
            assertEquals(10000L,before.finance.journal.entries.single().amount.minor)
            assertNull(before.finance.journal.entries.single().refundOf)
            val command=JournalCommand.AddRefund("purchase",Money(3000,"AZN"),day.plusDays(1),"refund")
            saved=store.executeCalendar(before,command)
            assertEquals(-7000L,saved.finance.journal.ledger.balance("cash").minor)
            assertTrue(runCatching{store.executeCalendar(saved,command)}.isFailure)
            assertTrue(runCatching{store.executeCalendar(saved,JournalCommand.AddRefund("purchase",Money(7001,"AZN"),day.plusDays(1),"excess"))}.isFailure)
            assertEquals(saved,store.loadCalendar())
            val payload=store.portablePayload(saved)
            try{assertEquals(2,LogicalBackup.inspect(payload).entries)}finally{payload.fill(0)}
        }
        EncryptedLedgerStore.open(context).use{store->assertEquals(saved,store.loadCalendar())}
    }
}
