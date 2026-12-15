package com.finpocket.budget

import android.app.Instrumentation
import android.os.Looper
import android.os.SystemClock
import com.finpocket.budget.storage.EncryptedLedgerStore

/**
 * Test-only synchronization barrier. Never clear the database or keystore while
 * a UI worker owns storage, and never weaken the app's reset/singleton guard.
 * Called on the instrumentation thread after the ActivityScenario and any direct repository handle have closed.
 */
internal fun awaitIdleAndForget(instrumentation:Instrumentation){
    val context=instrumentation.targetContext
    check(context.packageName=="com.finpocket.budget.test")
    check(Looper.myLooper()!=Looper.getMainLooper())
    val deadline=SystemClock.elapsedRealtime()+30_000L
    do{
        var cleared=false
        instrumentation.runOnMainSync{
            if(SyntheticJournalSession.canReset()){
                SyntheticJournalSession.forgetSnapshotForInstrumentation(context)
                cleared=true
            }
        }
        if(cleared){
            EncryptedLedgerStore.assertClosedForInstrumentation(context)
            return
        }
        SystemClock.sleep(50L)
    }while(SystemClock.elapsedRealtime()<deadline)
    error("Session worker did not reach idle; refuse destructive fixture cleanup")
}
