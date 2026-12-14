package com.finpocket.budget.storage

import android.content.Context
import androidx.room.Room
import androidx.room.RoomDatabase
import com.finpocket.budget.domain.*
import org.json.JSONObject
import java.time.LocalDate
import java.util.concurrent.Callable

/**
 * Isolated synthetic-only storage integration; not connected to screens.
 * Call off the main thread. All mutations are validated and audited in one
 * transaction. No destructive migration or plaintext fallback is configured.
 */
internal class EncryptedLedgerStore private constructor(
    private val db:StorageDatabase,
    private val secret:ByteArray
): AutoCloseable {
    private var closed=false
    @Synchronized private fun <T> tx(block:()->T):T {
        check(!closed) { "Storage closed" }
        return db.runInTransaction(Callable { block() })
    }
    private fun ledger():Ledger {
        val dao=db.dao()
        return Ledger(dao.accounts().map{it.domain()},dao.categories().map{it.domain()},dao.entries().map{it.domain()})
    }
    fun seed(account:Account, category:Category) = tx {
        require(db.dao().accounts().size < 30 && db.dao().categories().size < 80)
        db.dao().insertAccount(StoredAccount(account.id,account.currency,account.openingMinor))
        db.dao().insertCategory(StoredCategory(category.id,category.kind.name,category.parentId,category.archived))
        ledger()
        Unit
    }
    fun put(entry:Entry) = tx {
        require(entry.date.year in 1900..2100 && entry.amount.minor <= 100_000_000_000L)
        val dao=db.dao()
        val existing=dao.entries()
        val prior=existing.firstOrNull{it.id==entry.id}
        require(existing.size<500 || prior!=null)
        val categories=dao.categories().map{it.domain()}
        val category=categories.firstOrNull{it.id==entry.categoryId}
        if(category?.archived==true) require(prior?.categoryId==entry.categoryId)
        val accounts=dao.accounts().map{it.domain()}
        val next=Ledger(accounts,categories,existing.filterNot{it.id==entry.id}.map{it.domain()}+entry)
        accounts.forEach { next.balance(it.id) }
        accounts.map{it.currency}.distinct().forEach { next.totals(it,LocalDate.of(1900,1,1),LocalDate.of(2101,1,1)) }
        val row=StoredEntry.from(entry)
        dao.upsertEntry(row)
        dao.insertAudit(StoredAudit(entryId=entry.id,action=if(prior==null)"CREATE" else "UPDATE",atMillis=System.currentTimeMillis(),beforeJson=prior?.snapshot(),afterJson=row.snapshot()))
        Unit
    }
    fun delete(id:String) = tx {
        val dao=db.dao()
        val prior=requireNotNull(dao.entries().firstOrNull{it.id==id})
        check(dao.deleteEntry(id)==1)
        dao.insertAudit(StoredAudit(entryId=id,action="DELETE",atMillis=System.currentTimeMillis(),beforeJson=prior.snapshot(),afterJson=null))
        Unit
    }
    fun balance(accountId:String):Money=tx { ledger().balance(accountId) }
    fun entries():List<Entry> = tx { db.dao().entries().map{it.domain()} }
    fun audit():List<StoredAudit> = tx { db.dao().audit() }
    @Synchronized override fun close() {
        if(closed) return
        // Keep the singleton occupied if close fails; never start a second
        // instance against a potentially live connection.
        db.close()
        secret.fill(0)
        closed=true
        synchronized(Companion){active=false}
    }

    companion object {
        private var active=false
        @Synchronized fun open(context:Context):EncryptedLedgerStore {
            check(!active) { "Storage already open" }
            System.loadLibrary("sqlcipher")
            val passphrase=LedgerKeyVault.obtain(context)
            var opened:StorageDatabase?=null
            try {
                val database=Room.databaseBuilder(context.applicationContext,StorageDatabase::class.java,LedgerKeyVault.DB_NAME)
                    .openHelperFactory(PreservingCipherFactory(passphrase))
                    .setJournalMode(RoomDatabase.JournalMode.TRUNCATE)
                    .build()
                opened=database
                database.openHelper.writableDatabase.query("PRAGMA cipher_version").use { cursor ->
                    check(cursor.moveToFirst() && !cursor.getString(0).isNullOrBlank()) { "Encrypted engine unavailable" }
                }
                active=true
                return EncryptedLedgerStore(database,passphrase)
            } catch(e:Exception) {
                try { opened?.close() } finally { passphrase.fill(0) }
                throw e
            }
        }
    }
}
private fun StoredEntry.snapshot():String = JSONObject()
    .put("id",id).put("kind",kind).put("accountId",accountId).put("minor",minor)
    .put("currency",currency).put("epochDay",epochDay)
    .put("categoryId",categoryId ?: JSONObject.NULL).put("destinationId",destinationId ?: JSONObject.NULL)
    .toString()
