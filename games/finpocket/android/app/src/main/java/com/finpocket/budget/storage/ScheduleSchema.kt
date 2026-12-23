package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.*
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

@Entity(tableName="scheduled_payments",foreignKeys=[
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["accountId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["categoryId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index("accountId"),Index("categoryId")])
internal data class StoredPayment(@PrimaryKey val id:String,val label:String,val kind:String,
    val accountId:String,val categoryId:String,val minor:Long,val currency:String,
    val startDay:Long,val localTime:String,val zone:String,val recurrence:String,
    val interval:Int,val endDay:Long?,val enabled:Boolean) {
    fun domain()=ScheduledPayment(id,label,EntryKind.valueOf(kind),accountId,categoryId,Money(minor,currency),
        LocalDate.ofEpochDay(startDay),LocalTime.parse(localTime),ZoneId.of(zone),Recurrence.valueOf(recurrence),
        interval,endDay?.let{LocalDate.ofEpochDay(it)},enabled)
    companion object {
        fun from(p:ScheduledPayment)=StoredPayment(p.id,p.label,p.kind.name,p.accountId,p.categoryId,p.amount.minor,
            p.amount.currency,p.start.toEpochDay(),p.time.toString(),p.zone.id,p.recurrence.name,p.interval,
            p.endInclusive?.toEpochDay(),p.enabled)
    }
}

@Entity(tableName="scheduled_resolutions",primaryKeys=["paymentId","epochDay"],foreignKeys=[
    ForeignKey(entity=StoredPayment::class,parentColumns=["id"],childColumns=["paymentId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredEntry::class,parentColumns=["id"],childColumns=["entryId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index("paymentId"),Index(value=["entryId"],unique=true)])
internal data class StoredResolution(val paymentId:String,val epochDay:Long,val decision:String,
    val entryId:String?,val atMillis:Long) {
    fun domain()=ScheduleResolution(paymentId,LocalDate.ofEpochDay(epochDay),ScheduleDecision.valueOf(decision),entryId,atMillis)
    companion object {
        fun from(r:ScheduleResolution)=StoredResolution(r.paymentId,r.date.toEpochDay(),r.decision.name,r.entryId,r.atMillis)
    }
}

@Dao
internal interface ScheduleDao {
    @Query("SELECT * FROM scheduled_payments ORDER BY id") fun payments():List<StoredPayment>
    @Query("SELECT * FROM scheduled_resolutions ORDER BY paymentId,epochDay") fun resolutions():List<StoredResolution>
    @Insert fun insertPayment(row:StoredPayment)
    @Insert fun insertResolution(row:StoredResolution)
    @Query("UPDATE scheduled_payments SET enabled=:enabled WHERE id=:id") fun enable(id:String,enabled:Boolean):Int
    @Query("UPDATE scheduled_payments SET endDay=:endDay WHERE id=:id") fun endAt(id:String,endDay:Long):Int
}
