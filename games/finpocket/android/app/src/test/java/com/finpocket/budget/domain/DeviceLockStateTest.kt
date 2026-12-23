package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test

class DeviceLockStateTest {
    @Test fun enabledStartsLockedAndBackgroundRevokesAccess(){
        val locked=DeviceLockState(true).resume()
        assertFalse(locked.canAccess)
        val waiting=locked.begin(LockPurpose.UNLOCK)
        val opened=waiting.complete(waiting.challenge!!.token,true,true)
        assertTrue(opened.canAccess)
        assertFalse(opened.background().resume().canAccess)
    }
    @Test fun cancelOrInsecureDeviceNeverDisablesPolicy(){
        val open=DeviceLockState(true,foreground=true,unlocked=true)
        val pending=open.begin(LockPurpose.DISABLE)
        assertFalse(pending.canAccess)
        assertTrue(pending.complete(pending.challenge!!.token,false,true).enabled)
        assertTrue(pending.complete(pending.challenge!!.token,true,false).enabled)
        assertTrue(pending.complete(pending.challenge!!.token,true,true,false).enabled)
    }
    @Test fun staleChallengeCannotUnlock(){
        val pending=DeviceLockState(true,foreground=true).begin(LockPurpose.UNLOCK)
        val token=pending.challenge!!.token
        val locked=pending.lockNow()
        assertEquals(locked,locked.complete(token,true,true))
    }
    @Test fun explicitEnableAndDisableRequireSuccessfulChallenge(){
        val pending=DeviceLockState(false,foreground=true).begin(LockPurpose.ENABLE)
        val enabled=pending.complete(pending.challenge!!.token,true,true)
        assertTrue(enabled.enabled)
        assertTrue(enabled.canAccess)
        val disable=enabled.begin(LockPurpose.DISABLE)
        assertFalse(disable.complete(disable.challenge!!.token,true,true).enabled)
    }
    @Test fun authenticatedResultWhileBackgroundStillMasksContent(){
        val pending=DeviceLockState(true,foreground=true).begin(LockPurpose.UNLOCK).background()
        val result=pending.complete(pending.challenge!!.token,true,true)
        assertFalse(result.canAccess)
    }
}
