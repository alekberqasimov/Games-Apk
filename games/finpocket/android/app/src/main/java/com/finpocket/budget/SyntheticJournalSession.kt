package com.finpocket.budget

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.finpocket.budget.domain.CalendarSnapshot
import com.finpocket.budget.domain.CalendarCommand
import com.finpocket.budget.domain.applyPreview
import com.finpocket.budget.domain.JournalCommand
import com.finpocket.budget.domain.PlanningCommand
import com.finpocket.budget.domain.GoalWalletCommand
import com.finpocket.budget.storage.EncryptedLedgerStore
import java.util.concurrent.Executors

/**
 * Process-local encrypted-ledger session. No financial data in preferences, Bundles or logs.
 * Each load/command opens and closes the encrypted repository on one worker.
 * Configuration changes retain the session; process restart reloads the DB.
 */
internal object SyntheticJournalSession {
    sealed interface State {
        data object Idle:State
        data object Busy:State
        data class Ready(val calendar:CalendarSnapshot):State {
            val finance get()=calendar.finance
        }
        data object Failed:State
    }
    var state:State by mutableStateOf(State.Idle)
        private set
    private val handler=Handler(Looper.getMainLooper())
    private val worker=Executors.newSingleThreadExecutor()

    private fun assertUi(context:Context) {
        check(Looper.myLooper()==Looper.getMainLooper())
        check(BuildConfig.PERSISTENT_PREVIEW && context.packageName==BuildConfig.APPLICATION_ID)
    }

    fun load(context:Context) {
        assertUi(context)
        if(state is State.Busy || state is State.Ready) return
        perform(context){it.loadCalendar()}
    }

    fun submit(context:Context,command:JournalCommand) {
        assertUi(context)
        require(!BuildConfig.END_USER_UI || command !is JournalCommand.LoadSample) { "Sample data disabled in end-user mode" }
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Journal is busy")
        before.applyPreview(command) // Validate without mutating UI state.
        perform(context){it.executeCalendar(before,command)}
    }
    fun submit(context:Context,command:PlanningCommand) {
        assertUi(context)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner is busy")
        before.applyPreview(command)
        perform(context){it.executeCalendar(before,command)}
    }

    fun submit(context:Context,command:GoalWalletCommand) {
        assertUi(context)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner is busy")
        before.applyPreview(command)
        perform(context){it.executeCalendar(before,command)}
    }

    fun submit(context:Context,command:CalendarCommand) {
        assertUi(context)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Calendar is busy")
        val now=java.time.Instant.now()
        before.applyPreview(command,now)
        perform(context){it.executeCalendar(before,command,now)}
    }

    /** Only instrumentation uses this to discard the process-local snapshot; DB stays untouched. */
    internal fun forgetSnapshotForInstrumentation(context:Context) {
        assertUi(context)
        check(BuildConfig.DEBUG && !BuildConfig.END_USER_UI)
        check(state !is State.Busy)
        state=State.Idle
    }

    private fun perform(context:Context,action:(EncryptedLedgerStore)->CalendarSnapshot) {
        val app=context.applicationContext
        state=State.Busy
        worker.execute {
            val result:State=try {
                State.Ready(EncryptedLedgerStore.open(app).use(action))
            } catch(_:Exception) {
                // Reload only on explicit retry. Never blindly replay an uncertain write.
                State.Failed
            } catch(_:LinkageError) {
                State.Failed
            }
            handler.post{state=result}
        }
    }
}
