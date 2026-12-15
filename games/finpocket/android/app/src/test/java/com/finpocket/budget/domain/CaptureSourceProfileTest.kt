package com.finpocket.budget.domain
import org.junit.Assert.*
import org.junit.Test

class CaptureSourceProfileTest{
    private val gate=CaptureInboxReview.Gate(1,true,true,true,true,true,true,setOf("synthetic-v1"))
    @Test fun androidSourcesNeverReadPayload(){
        for(pkg in listOf("com.finpocket.budget.test","com.example.bank","com.finpocket.budget.devtest",null)){
            assertNull(CaptureSourceProfile.review(CaptureSourceProfile.Channel.ANDROID_NOTIFICATION,pkg,gate,1){error("Unapproved payload read")})
        }
    }
    @Test fun staleConsentAndSourceMismatchNeverReadPayload(){
        val channel=CaptureSourceProfile.Channel.MANUAL_FIXTURE
        assertNull(CaptureSourceProfile.review(channel,null,gate.revoke(),1){error("Revoked payload read")})
        assertNull(CaptureSourceProfile.review(channel,null,gate,0){error("Stale payload read")})
        assertNull(CaptureSourceProfile.review(channel,"com.example.bank",gate,1){error("Mismatched channel")})
        assertNull(CaptureSourceProfile.review(channel,null,gate.copy(unlocked=false),1){error("Locked payload read")})
    }
    @Test fun manualFixtureIsStrictlyParsed(){
        val channel=CaptureSourceProfile.Channel.MANUAL_FIXTURE
        val accepted=CaptureSourceProfile.review(channel,null,gate,1){"EXPENSE 12.34 AZN 2026-12-15"}
        assertEquals(1234L,accepted?.amount?.minor)
        assertNull(CaptureSourceProfile.review(channel,null,gate,1){"OTP 1234"})
        assertNull(CaptureSourceProfile.review(channel,null,gate,1){"EXPENSE 999999999999.99 AZN 2026-12-15"})
        assertNull(CaptureSourceProfile.review(channel,null,gate,1){"EXPENSE 12.34 AZN 2026-12-15 card 1234"})
    }
}
