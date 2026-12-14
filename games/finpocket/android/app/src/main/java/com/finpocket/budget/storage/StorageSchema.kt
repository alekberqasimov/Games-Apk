package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.*
import java.time.LocalDate

@Entity(tableName="accounts")
internal data class StoredAccount(@PrimaryKey val id:String, val currency:String, val openingMinor:Long) {
    fun domain()=Account(id,currency,openingMinor)
}
@Entity(tableName="categories",foreignKeys=[ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["parentId"],onDelete=ForeignKey.RESTRICT)],indices=[Index("parentId")])
internal data class StoredCategory(@PrimaryKey val id:String,val kind:String,val parentId:String?,val archived:Boolean) {
    fun domain()=Category(id,EntryKind.valueOf(kind),parentId,archived)
}
@Entity(tableName="entries",foreignKeys=[
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["accountId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["destinationId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["categoryId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index("accountId"),Index("destinationId"),Index("categoryId"),Index(value=["currency","epochDay"])])
internal data class StoredEntry(@PrimaryKey val id:String,val kind:String,val accountId:String,val minor:Long,val currency:String,val epochDay:Long,val categoryId:String?,val destinationId:String?) {
    fun domain()=Entry(id,EntryKind.valueOf(kind),accountId,Money(minor,currency),LocalDate.ofEpochDay(epochDay),categoryId,destinationId)
    companion object {
        fun from(e:Entry)=StoredEntry(e.id,e.kind.name,e.accountId,e.amount.minor,e.amount.currency,e.date.toEpochDay(),e.categoryId,e.destinationId)
    }
}
@Entity(tableName="entry_audit",indices=[Index("entryId")])
internal data class StoredAudit(@PrimaryKey(autoGenerate=true) val sequence:Long=0,val entryId:String,val action:String,val atMillis:Long,val beforeJson:String?,val afterJson:String?)

@Dao
internal interface StorageDao {
    @Query("SELECT * FROM accounts ORDER BY id") fun accounts():List<StoredAccount>
    @Query("SELECT * FROM categories ORDER BY id") fun categories():List<StoredCategory>
    @Query("SELECT * FROM entries ORDER BY epochDay,id") fun entries():List<StoredEntry>
    @Query("SELECT * FROM entry_audit ORDER BY sequence") fun audit():List<StoredAudit>
    @Insert fun insertAccount(row:StoredAccount)
    @Insert fun insertCategory(row:StoredCategory)
    @Upsert fun upsertEntry(row:StoredEntry)
    @Query("DELETE FROM entries WHERE id=:id") fun deleteEntry(id:String):Int
    @Insert fun insertAudit(row:StoredAudit)
}

@Database(entities=[StoredAccount::class,StoredCategory::class,StoredEntry::class,StoredAudit::class],version=1,exportSchema=true)
internal abstract class StorageDatabase:RoomDatabase() {
    abstract fun dao():StorageDao
}
