package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test

class CaptureInboxReviewTest {
    private val gate=CaptureInboxReview.Gate(7,true,true,true,true,true,true,setOf("synthetic-v1"))
    private val candidate=CaptureRuleReview.parseSynthetic("synthetic-v1","EXPENSE 12.34 AZN 2026-01-01")
    private val now=1_800_000_000_000L
    private fun item(i:Int,time:Long=now)=CaptureInboxReview.Pending(i.toString(16).padStart(64,'0'),time,candidate)
    private val empty=CaptureInboxReview.State()
    @Test fun consentPermissionLockAndGenerationFailClosed(){
        val gates=listOf(gate.copy(enabled=false),gate.copy(osGranted=false),gate.copy(connected=false),gate.copy(unlocked=false),gate.copy(storageReady=false),gate.copy(profiles=emptySet()),gate.revoke())
        gates.forEach{assertEquals(CaptureInboxReview.Outcome.CLOSED,CaptureInboxReview.ingest(empty,it,7,item(1),now).outcome)}
        assertEquals(CaptureInboxReview.Outcome.CLOSED,CaptureInboxReview.ingest(empty,gate,6,item(1),now).outcome)
    }
    @Test fun repeatAndRejectKeepOnlyOpaqueToken(){
        val first=CaptureInboxReview.ingest(empty,gate,7,item(1),now)
        assertEquals(CaptureInboxReview.Outcome.ADDED,first.outcome)
        assertEquals(CaptureInboxReview.Outcome.DUPLICATE,CaptureInboxReview.ingest(first.state,gate,7,item(1),now).outcome)
        val rejected=CaptureInboxReview.reject(first.state,item(1).token,now)
        assertTrue(rejected.pending.isEmpty())
        assertEquals(setOf(item(1).token),rejected.tombstones.keys)
        assertEquals(CaptureInboxReview.Outcome.DUPLICATE,CaptureInboxReview.ingest(rejected,gate,7,item(1),now).outcome)
        assertEquals(rejected,CaptureInboxReview.reject(rejected,item(1).token,now))
    }
    @Test fun boundedQueueNeverDropsExistingPending(){
        var state=empty
        repeat(CaptureInboxReview.MAX_PENDING){state=CaptureInboxReview.ingest(state,gate,7,item(it),now).state}
        val full=CaptureInboxReview.ingest(state,gate,7,item(999),now)
        assertEquals(CaptureInboxReview.Outcome.CAPACITY,full.outcome)
        assertEquals(state,full.state)
    }
    @Test fun expiryAndClearMinimizeData(){
        val first=CaptureInboxReview.ingest(empty,gate,7,item(1),now).state
        val expired=CaptureInboxReview.prune(first,now+30L*86_400_000)
        assertTrue(expired.pending.isEmpty())
        assertTrue(item(1).token in expired.tombstones)
        assertEquals(empty,CaptureInboxReview.prune(expired,now+120L*86_400_000))
        val cleared=CaptureInboxReview.clearPending(first,now)
        assertTrue(cleared.pending.isEmpty())
        assertEquals(1,cleared.tombstones.size)
        assertEquals(CaptureInboxReview.Outcome.INVALID_TIME,CaptureInboxReview.ingest(empty,gate,7,item(2,now+1),now).outcome)
    }
}
