package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

class SessionEpochTest {
    @Test fun oldCompletionCannotBecomeCurrentAfterReauthentication(){
        val gate=SessionEpoch()
        val old=gate.capture()
        assertTrue(gate.isCurrent(old))
        gate.revoke()
        val next=gate.capture()
        assertFalse(gate.isCurrent(old))
        assertTrue(gate.isCurrent(next))
        gate.revoke()
        assertFalse(gate.isCurrent(next))
    }
    @Test fun revocationVisibleToWorker(){
        val gate=SessionEpoch()
        val ticket=gate.capture()
        val worker=Executors.newSingleThreadExecutor()
        try{
            assertTrue(worker.submit<Boolean>{gate.isCurrent(ticket)}.get(5,TimeUnit.SECONDS))
            gate.revoke()
            assertFalse(worker.submit<Boolean>{gate.isCurrent(ticket)}.get(5,TimeUnit.SECONDS))
        }finally{worker.shutdownNow()}
    }
}
