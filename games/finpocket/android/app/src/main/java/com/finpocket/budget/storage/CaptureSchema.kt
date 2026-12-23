package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.*
import java.time.LocalDate

/** No raw messages, bank identifiers, consent claims or plaintext persistence. */
@Entity(tableName="capture_pending")
internal data class StoredCapturePending(@PrimaryKey val token:String,val observedAt:Long,
    val profile:String,val kind:String,val minor:Long,val currency:String,val epochDay:Long){
    fun domain()=CaptureInboxReview.Pending(token,observedAt,CaptureRuleReview.Candidate(profile,
        EntryKind.valueOf(kind),Money(minor,currency),LocalDate.ofEpochDay(epochDay)))
    companion object{
        fun from(p:CaptureInboxReview.Pending)=StoredCapturePending(p.token,p.observedAt,p.candidate.sourceProfile,
            p.candidate.kind.name,p.candidate.amount.minor,p.candidate.amount.currency,p.candidate.date.toEpochDay())
    }
}
@Entity(tableName="capture_tombstones")
internal data class StoredCaptureTombstone(@PrimaryKey val token:String,val expiresAt:Long)

@Entity(tableName="capture_rules")
internal data class StoredCaptureRule(@PrimaryKey val id:String,val version:Int,val enabled:Boolean,
    val priority:Int,val profile:String,val kind:String,val currency:String,val minMinor:Long,
    val maxMinor:Long,val accountId:String,val categoryId:String){
    fun domain()=CaptureRuleReview.Rule(id,version,enabled,priority,profile,EntryKind.valueOf(kind),currency,minMinor,maxMinor,accountId,categoryId)
    companion object{
        fun from(r:CaptureRuleReview.Rule)=StoredCaptureRule(r.id,r.version,r.enabled,r.priority,r.sourceProfile,
            r.kind.name,r.currency,r.minMinor,r.maxMinor,r.accountId,r.categoryId)
    }
}

@Dao
internal interface CaptureDao{
    @Query("SELECT * FROM capture_pending ORDER BY observedAt,token") fun pending():List<StoredCapturePending>
    @Query("SELECT * FROM capture_tombstones ORDER BY token") fun tombstones():List<StoredCaptureTombstone>
    @Query("SELECT * FROM capture_rules ORDER BY id") fun rules():List<StoredCaptureRule>
    @Insert fun insertPending(row:StoredCapturePending)
    @Query("DELETE FROM capture_pending WHERE token=:token") fun deletePending(token:String):Int
    @Insert fun insertTombstone(row:StoredCaptureTombstone)
    @Query("DELETE FROM capture_tombstones WHERE token=:token") fun deleteTombstone(token:String):Int
    @Upsert fun putRule(row:StoredCaptureRule)
}
