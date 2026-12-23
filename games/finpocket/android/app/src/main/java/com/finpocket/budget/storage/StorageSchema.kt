package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.*
import java.time.LocalDate

@Entity(tableName="accounts")
internal data class StoredAccount(@PrimaryKey val id:String, val currency:String, val openingMinor:Long, val label:String?=null) {
    fun domain()=Account(id,currency,openingMinor)
}
@Entity(tableName="categories",foreignKeys=[ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["parentId"],onDelete=ForeignKey.RESTRICT)],indices=[Index("parentId")])
internal data class StoredCategory(@PrimaryKey val id:String,val kind:String,val parentId:String?,val archived:Boolean,val label:String?=null) {
    fun domain()=Category(id,EntryKind.valueOf(kind),parentId,archived)
}
@Entity(tableName="entries",foreignKeys=[
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["accountId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["destinationId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["categoryId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index("accountId"),Index("destinationId"),Index("categoryId"),Index(value=["currency","epochDay"]),Index("refundOf")])
internal data class StoredEntry(@PrimaryKey val id:String,val kind:String,val accountId:String,val minor:Long,val currency:String,val epochDay:Long,val categoryId:String?,val destinationId:String?,val refundOf:String?=null) {
    fun domain()=Entry(id,EntryKind.valueOf(kind),accountId,Money(minor,currency),LocalDate.ofEpochDay(epochDay),categoryId,destinationId,refundOf)
    companion object {
        fun from(e:Entry)=StoredEntry(e.id,e.kind.name,e.accountId,e.amount.minor,e.amount.currency,e.date.toEpochDay(),e.categoryId,e.destinationId,e.refundOf)
    }
}
@Entity(tableName="entry_audit",indices=[Index("entryId")])
internal data class StoredAudit(@PrimaryKey(autoGenerate=true) val sequence:Long=0,val entryId:String,val action:String,val atMillis:Long,val beforeJson:String?,val afterJson:String?,val beforeFieldsJson:String?=null,val afterFieldsJson:String?=null)

@Entity(tableName="field_definitions",foreignKeys=[ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["categoryId"],onDelete=ForeignKey.RESTRICT)],indices=[Index("categoryId")])
internal data class StoredField(@PrimaryKey val id:String,val categoryId:String,val label:String,val type:String,val required:Boolean,val archived:Boolean) {
    fun domain(options:List<String>)=DemoField(id,categoryId,label,required,archived,FieldType.valueOf(type),options)
}
@Entity(tableName="field_options",primaryKeys=["fieldId","position"],foreignKeys=[ForeignKey(entity=StoredField::class,parentColumns=["id"],childColumns=["fieldId"],onDelete=ForeignKey.CASCADE)],indices=[Index(value=["fieldId","value"],unique=true)])
internal data class StoredOption(val fieldId:String,val position:Int,val value:String)
@Entity(tableName="field_values",primaryKeys=["entryId","fieldId"],foreignKeys=[
    ForeignKey(entity=StoredEntry::class,parentColumns=["id"],childColumns=["entryId"],onDelete=ForeignKey.CASCADE),
    ForeignKey(entity=StoredField::class,parentColumns=["id"],childColumns=["fieldId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index("fieldId")])
internal data class StoredValue(val entryId:String,val fieldId:String,val value:String)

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
    @Query("SELECT COUNT(*) FROM entry_audit") fun auditCount():Int
    @Query("UPDATE accounts SET label=:label WHERE id=:id") fun renameAccount(id:String,label:String):Int
    @Query("UPDATE categories SET label=:label WHERE id=:id") fun renameCategory(id:String,label:String):Int
    @Query("SELECT * FROM field_definitions ORDER BY id") fun fields():List<StoredField>
    @Query("SELECT * FROM field_options WHERE fieldId=:id ORDER BY position") fun options(id:String):List<StoredOption>
    @Query("SELECT * FROM field_values WHERE entryId=:id ORDER BY fieldId") fun values(id:String):List<StoredValue>
    @Query("SELECT * FROM field_values ORDER BY entryId,fieldId") fun allValues():List<StoredValue>
    @Query("SELECT * FROM field_options ORDER BY fieldId,position") fun allOptions():List<StoredOption>
    @Insert fun insertField(row:StoredField)
    @Insert fun insertOptions(rows:List<StoredOption>)
    @Insert fun insertValues(rows:List<StoredValue>)
    @Query("UPDATE field_definitions SET label=:label WHERE id=:id") fun renameField(id:String,label:String):Int
    @Query("UPDATE field_definitions SET archived=1 WHERE id=:id") fun archiveField(id:String):Int
    @Query("DELETE FROM field_values WHERE entryId=:id") fun clearValues(id:String)
    @Query("DELETE FROM accounts WHERE id=:id") fun deleteAccount(id:String):Int
    @Query("UPDATE categories SET archived=1 WHERE id=:id") fun archiveCategory(id:String):Int
    @Query("UPDATE categories SET archived=0 WHERE id=:id") fun restoreCategory(id:String):Int
    @Query("DELETE FROM categories WHERE id=:id") fun deleteCategory(id:String):Int
    @Query("DELETE FROM field_definitions WHERE id=:id") fun deleteField(id:String):Int
}

@Database(entities=[StoredAccount::class,StoredCategory::class,StoredEntry::class,StoredAudit::class,StoredField::class,StoredOption::class,StoredValue::class,StoredBudget::class,StoredGoal::class,StoredGoalMovement::class,StoredGoalWallet::class,StoredGoalTransfer::class,StoredPayment::class,StoredResolution::class,StoredCapturePending::class,StoredCaptureTombstone::class,StoredCaptureRule::class],version=7,exportSchema=true)
internal abstract class StorageDatabase:RoomDatabase() {
    abstract fun dao():StorageDao
    abstract fun plannerDao():PlannerDao
    abstract fun goalLinkDao():GoalLinkDao
    abstract fun scheduleDao():ScheduleDao
    abstract fun captureDao():CaptureDao
}
