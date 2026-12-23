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
class StorageV2Test {
    private val instrumentation get()=InstrumentationRegistry.getInstrumentation()
    private val context get()=instrumentation.targetContext
    private val date=LocalDate.of(2026,12,14)

    @Before @After fun clearFixture() {
        check(context.packageName=="com.finpocket.budget.test")
        awaitIdleAndForget(InstrumentationRegistry.getInstrumentation())
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }
    @Test fun migrationPreservesV1RowsAndAllowsNewFields() {
        val schema=instrumentation.context.assets.open("com.finpocket.budget.storage.StorageDatabase/1.json")
            .bufferedReader().use{JSONObject(it.readText()).getJSONObject("database")}
        System.loadLibrary("sqlcipher")
        val passphrase=LedgerKeyVault.obtain(context)
        try {
            val callback=object:SupportSQLiteOpenHelper.Callback(1) {
                override fun onConfigure(db:SupportSQLiteDatabase) { db.setForeignKeyConstraintsEnabled(true) }
                override fun onCreate(db:SupportSQLiteDatabase) {
                    val entities=schema.getJSONArray("entities")
                    for(i in 0 until entities.length()) {
                        val entity=entities.getJSONObject(i)
                        val table=entity.getString("tableName")
                        db.execSQL(entity.getString("createSql").replace("\${TABLE_NAME}",table))
                        val indices=entity.optJSONArray("indices")?:continue
                        for(j in 0 until indices.length()) db.execSQL(indices.getJSONObject(j).getString("createSql").replace("\${TABLE_NAME}",table))
                    }
                    val setup=schema.getJSONArray("setupQueries")
                    for(i in 0 until setup.length()) db.execSQL(setup.getString(i))
                }
                override fun onUpgrade(db:SupportSQLiteDatabase,oldVersion:Int,newVersion:Int)=error("Unexpected fixture upgrade")
            }
            val config=SupportSQLiteOpenHelper.Configuration.builder(context).name(LedgerKeyVault.DB_NAME).callback(callback).build()
            PreservingCipherFactory(passphrase).create(config).use{helper->
                val db=helper.writableDatabase
                db.execSQL("INSERT INTO accounts(id,currency,openingMinor) VALUES('wallet','AZN',0)")
                db.execSQL("INSERT INTO categories(id,kind,parentId,archived) VALUES('salary','INCOME',NULL,0)")
                db.execSQL("INSERT INTO entries(id,kind,accountId,minor,currency,epochDay,categoryId,destinationId) VALUES('old','INCOME','wallet',25000,'AZN',20000,'salary',NULL)")
                db.execSQL("INSERT INTO entry_audit(entryId,action,atMillis,beforeJson,afterJson) VALUES('old','CREATE',1,NULL,'{}')")
            }
        } finally { passphrase.fill(0) }
        EncryptedLedgerStore.open(context).use { store ->
            assertEquals(25000L,store.balance("wallet").minor)
            assertEquals("old",store.entries().single().id)
            assertEquals("CREATE",store.audit().single().action)
            assertNull(store.audit().single().afterFieldsJson)
            assertNull(store.accounts().single().label)
            store.renameAccount("wallet","Main")
            val field=store.addField("salary","Reference",true)
            store.put(Entry("new",EntryKind.INCOME,"wallet",Money(5000,"AZN"),date,"salary"),mapOf(field to "ABC"))
            assertEquals("ABC",store.values("new")[field])
            assertEquals(30000L,store.balance("wallet").minor)
        }
        EncryptedLedgerStore.open(context).use { store ->
            assertEquals("Main",store.accounts().single().label)
            assertEquals(30000L,store.balance("wallet").minor)
            assertEquals(2,store.audit().size)
        }
    }
    @Test fun fieldTypesAndArchivePreserveAudit() {
        EncryptedLedgerStore.open(context).use { store ->
            store.addAccount(Account("wallet","AZN"),"Main")
            store.addCategory(Category("salary",EntryKind.INCOME),"Salary")
            val field=store.addField("salary","Source",true,FieldType.SELECT,"Cash|Card")
            val entry=Entry("e",EntryKind.INCOME,"wallet",Money(1000,"AZN"),date,"salary")
            assertTrue(runCatching{store.put(entry)}.isFailure)
            assertTrue(runCatching{store.put(entry,mapOf(field to "Other"))}.isFailure)
            assertTrue(store.entries().isEmpty())
            assertTrue(store.audit().isEmpty())
            store.put(entry,mapOf(field to "Cash"))
            store.renameField(field,"Source renamed")
            store.archiveField(field)
            store.put(entry.copy(amount=Money(1200,"AZN")))
            assertEquals("Cash",store.values("e")[field])
            assertEquals("Source",JSONObject(store.audit().first().afterFieldsJson!!).getJSONObject(field).getString("label"))
            assertEquals("Source renamed",JSONObject(store.audit().last().afterFieldsJson!!).getJSONObject(field).getString("label"))
            store.delete("e")
            assertTrue(store.values("e").isEmpty())
            assertEquals("Cash",JSONObject(store.audit().last().beforeFieldsJson!!).getJSONObject(field).getString("value"))
        }
        EncryptedLedgerStore.open(context).use { store ->
            assertTrue(store.fields().single().archived)
            assertEquals(listOf("Cash","Card"),store.fields().single().options)
            assertEquals(3,store.audit().size)
            assertEquals(0L,store.balance("wallet").minor)
        }
    }
    @Test fun numberBooleanAndCrossCategoryValidation() {
        EncryptedLedgerStore.open(context).use { store ->
            store.addAccount(Account("wallet","AZN"),"Main")
            store.addCategory(Category("salary",EntryKind.INCOME),"Salary")
            store.addCategory(Category("other",EntryKind.INCOME),"Other")
            val n=store.addField("salary","Number",true,FieldType.NUMBER)
            val b=store.addField("salary","Flag",true,FieldType.BOOLEAN)
            val d=store.addField("salary","Date",false,FieldType.DATE)
            val other=store.addField("other","Text",false)
            val entry=Entry("e",EntryKind.INCOME,"wallet",Money(1000,"AZN"),date,"salary")
            val valid=mapOf(n to "12,3400",b to "false",d to "2026-12-14")
            assertTrue(runCatching{store.put(entry,valid+(other to "wrong category"))}.isFailure)
            assertTrue(runCatching{store.put(entry,valid+(d to "2026-02-30"))}.isFailure)
            store.put(entry,valid)
            assertEquals("12.34",store.values("e")[n])
            assertEquals("false",store.values("e")[b])
            assertEquals("2026-12-14",store.values("e")[d])
            store.put(entry.copy(categoryId="other"),mapOf(other to "note"))
            assertEquals("12.34",store.values("e")[n])
            assertEquals("note",store.values("e")[other])
            assertEquals(2,store.audit().size)
        }
    }
}
