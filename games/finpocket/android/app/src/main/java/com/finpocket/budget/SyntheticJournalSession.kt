package com.finpocket.budget

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.net.Uri
import com.finpocket.budget.storage.PortableBackup
import com.finpocket.budget.storage.LogicalBackup
import com.finpocket.budget.storage.isEmptyRestoreDestination
import java.security.MessageDigest
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.finpocket.budget.domain.SessionEpoch
import com.finpocket.budget.domain.CalendarSnapshot
import com.finpocket.budget.domain.CalendarCommand
import com.finpocket.budget.domain.applyPreview
import com.finpocket.budget.domain.JournalCommand
import com.finpocket.budget.domain.JournalWriteOutcome
import com.finpocket.budget.domain.failedJournalWrite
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
    var journalWriteInFlight by mutableStateOf(false)
        private set
    fun canReset()=!journalWriteInFlight && state !is State.Busy
    private val epoch=SessionEpoch()
    /** Revoke delivery from the old protected UI and discard its published snapshot.
     * An already-started atomic DB write or provider write may finish. Never replay it. */
    fun revokeProtectedSession(context:Context){
        assertUi(context)
        epoch.revoke()
        if(state !is State.Busy)state=State.Idle
    }
    private val handler=Handler(Looper.getMainLooper())
    private val worker=Executors.newSingleThreadExecutor()

    private fun assertUi(context:Context) {
        check(Looper.myLooper()==Looper.getMainLooper())
        check(BuildConfig.PERSISTENT_PREVIEW && context.packageName==BuildConfig.APPLICATION_ID)
    }

    fun load(context:Context) {
        assertUi(context)
        if(journalWriteInFlight || state is State.Busy || state is State.Ready) return
        perform(context){it.loadCalendar()}
    }

    fun submit(context:Context,command:JournalCommand) {
        assertUi(context)
        require(!journalWriteInFlight) { "Journal write pending" }
        require(!BuildConfig.END_USER_UI || command !is JournalCommand.LoadSample) { "Sample data disabled in end-user mode" }
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Journal is busy")
        before.applyPreview(command) // Validate without mutating UI state.
        perform(context){it.executeCalendar(before,command)}
    }
    fun submit(context:Context,command:PlanningCommand) {
        assertUi(context)
        require(!journalWriteInFlight) { "Journal write pending" }
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner is busy")
        before.applyPreview(command)
        perform(context){it.executeCalendar(before,command)}
    }

    fun submit(context:Context,command:GoalWalletCommand) {
        assertUi(context)
        require(!journalWriteInFlight) { "Journal write pending" }
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner is busy")
        before.applyPreview(command)
        perform(context){it.executeCalendar(before,command)}
    }

    fun submit(context:Context,command:CalendarCommand) {
        assertUi(context)
        require(!journalWriteInFlight) { "Journal write pending" }
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Calendar is busy")
        val now=java.time.Instant.now()
        before.applyPreview(command,now)
        perform(context){it.executeCalendar(before,command,now)}
    }

    /**
     * Confirmed journal write. Preserve the last committed UI snapshot and its in-memory
     * editor during the write. No optimistic success, background retry or plaintext draft.
     * A failed/uncertain commit is followed by a read, never by replaying the command.
     */
    fun submitJournalConfirmed(context:Context,command:JournalCommand,onResult:(JournalWriteOutcome)->Unit) {
        assertUi(context)
        require(!journalWriteInFlight) { "Journal write pending" }
        require(!BuildConfig.END_USER_UI || command !is JournalCommand.LoadSample)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Journal unavailable")
        before.applyPreview(command)
        confirmWrite(context,before,onResult){it.executeCalendar(before,command)}
    }
    fun submitConfirmed(context:Context,command:PlanningCommand,onResult:(JournalWriteOutcome)->Unit){
        assertUi(context)
        require(!journalWriteInFlight)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner unavailable")
        before.applyPreview(command)
        confirmWrite(context,before,onResult){it.executeCalendar(before,command)}
    }
    fun submitConfirmed(context:Context,command:GoalWalletCommand,onResult:(JournalWriteOutcome)->Unit){
        assertUi(context)
        require(!journalWriteInFlight)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Planner unavailable")
        before.applyPreview(command)
        confirmWrite(context,before,onResult){it.executeCalendar(before,command)}
    }
    fun submitConfirmed(context:Context,command:CalendarCommand,onResult:(JournalWriteOutcome)->Unit){
        assertUi(context)
        require(!journalWriteInFlight)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Calendar unavailable")
        val now=java.time.Instant.now()
        before.applyPreview(command,now)
        confirmWrite(context,before,onResult){it.executeCalendar(before,command,now)}
    }
    private fun confirmWrite(context:Context,before:CalendarSnapshot,onResult:(JournalWriteOutcome)->Unit,action:(EncryptedLedgerStore)->CalendarSnapshot){
        val app=context.applicationContext
        val ticket=epoch.capture()
        journalWriteInFlight=true
        worker.execute {
            val committed=try {
                check(epoch.isCurrent(ticket))
                EncryptedLedgerStore.open(app).use{store->check(epoch.isCurrent(ticket));action(store)}
            }catch(_:Exception){null}catch(_:LinkageError){null}
            val reloaded=committed ?: if(epoch.isCurrent(ticket))try {
                EncryptedLedgerStore.open(app).use{it.loadCalendar()}
            }catch(_:Exception){null}catch(_:LinkageError){null}else null
            val outcome=if(committed!=null)JournalWriteOutcome.COMMITTED else failedJournalWrite(before,reloaded)
            handler.post{
                val current=epoch.isCurrent(ticket)
                state=if(!current)State.Idle else if(reloaded!=null)State.Ready(reloaded)else State.Failed
                journalWriteInFlight=false
                if(current)onResult(outcome)
            }
        }
    }

    /** Explicit selected URI, bounded authenticated data; never replay or modify ledger. */
    fun backup(context:Context,uri:Uri,password:CharArray,export:Boolean,onResult:(LogicalBackup.Summary?)->Unit){
        assertUi(context)
        require(!journalWriteInFlight)
        require(PortableBackup.validPassword(password))
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Storage unavailable")
        journalWriteInFlight=true
        val app=context.applicationContext
        val secret=password.copyOf()
        val ticket=epoch.capture()
        worker.execute{
            var payload:ByteArray?=null
            var sealed:ByteArray?=null
            val summary=try{
                check(epoch.isCurrent(ticket))
                val resolver=app.contentResolver
                if(export){
                    val data=EncryptedLedgerStore.open(app).use{it.portablePayload(before)}
                    payload=data
                    val file=PortableBackup.seal(data,secret)
                    sealed=file
                    check(epoch.isCurrent(ticket))
                    requireNotNull(resolver.openOutputStream(uri,"wt")).use{it.write(file);it.flush()}
                    val readback=requireNotNull(resolver.openInputStream(uri)).use{PortableBackup.readBounded(it)}
                    try{
                        check(MessageDigest.isEqual(file,readback))
                        val reopened=PortableBackup.open(readback,secret)
                        try{check(MessageDigest.isEqual(data,reopened));LogicalBackup.inspect(reopened)}finally{reopened.fill(0)}
                    }finally{readback.fill(0)}
                }else{
                    val file=requireNotNull(resolver.openInputStream(uri)).use{PortableBackup.readBounded(it)}
                    sealed=file
                    val data=PortableBackup.open(file,secret)
                    payload=data
                    LogicalBackup.inspect(data)
                }
            }catch(_:Exception){null}catch(_:LinkageError){null}
            finally{payload?.fill(0);sealed?.fill(0);secret.fill('\u0000')}
            handler.post{
                journalWriteInFlight=false
                if(epoch.isCurrent(ticket))onResult(summary)else state=State.Idle
            }
        }
    }

    fun dataTransfer(context:Context,target:DataTransferSelection.Target,preview:DataPreview?,password:CharArray,onResult:(DataResult)->Unit){
        assertUi(context)
        require(!journalWriteInFlight)
        val before=(state as? State.Ready)?.calendar ?: throw IllegalArgumentException("Storage unavailable")
        if(target.mode==DataMode.RESTORE){
            require(before.isEmptyRestoreDestination())
            require(PortableBackup.validPassword(password))
        }
        if(preview!=null)require(preview.before==before)
        journalWriteInFlight=true
        val app=context.applicationContext
        val secret=password.copyOf()
        val ticket=epoch.capture()
        worker.execute{
            var data:ByteArray?=null
            var plain:ByteArray?=null
            var mutationStarted=false
            var committed:CalendarSnapshot?=null
            val result=try{
                check(epoch.isCurrent(ticket))
                val resolver=app.contentResolver
                if(target.mode==DataMode.CSV_EXPORT){
                    val bytes=EncryptedLedgerStore.open(app).use{it.csvExport(before)}
                    plain=bytes
                    check(epoch.isCurrent(ticket))
                    requireNotNull(resolver.openOutputStream(target.uri,"wt")).use{it.write(bytes);it.flush()}
                    val readback=requireNotNull(resolver.openInputStream(target.uri)).use{com.finpocket.budget.storage.JournalCsv.readBounded(it)}
                    try{require(MessageDigest.isEqual(bytes,readback))}finally{readback.fill(0)}
                    DataResult(R.string.fp_data_exported)
                }else{
                    val bytes=requireNotNull(resolver.openInputStream(target.uri)).use{
                        if(target.mode==DataMode.RESTORE)PortableBackup.readBounded(it)else com.finpocket.budget.storage.JournalCsv.readBounded(it)
                    }
                    data=bytes
                    val digest=MessageDigest.getInstance("SHA-256").digest(bytes)
                    if(preview!=null)require(MessageDigest.isEqual(digest,preview.digest))
                    if(target.mode==DataMode.RESTORE){
                        val payload=PortableBackup.open(bytes,secret);plain=payload
                        val summary=LogicalBackup.inspect(payload)
                        if(preview==null)DataResult(R.string.fp_data_restore_preview,DataPreview(digest,before,summary=summary))
                        else{
                            require(summary==preview.summary)
                            check(epoch.isCurrent(ticket))
                            mutationStarted=true
                            committed=EncryptedLedgerStore.open(app).use{store->check(epoch.isCurrent(ticket));store.restorePortable(before,payload)}
                            DataResult(R.string.fp_data_restored)
                        }
                    }else{
                        val plan=com.finpocket.budget.storage.JournalCsv.preview(before,bytes)
                        if(preview==null)DataResult(R.string.fp_data_csv_checked,DataPreview(digest,before,additions=plan.additions.size,duplicates=plan.duplicates,rows=plan.additions))
                        else{
                            require(plan.additions.size==preview.additions&&plan.duplicates==preview.duplicates)
                            check(epoch.isCurrent(ticket))
                            mutationStarted=true
                            committed=EncryptedLedgerStore.open(app).use{store->check(epoch.isCurrent(ticket));store.importCsv(before,bytes)}
                            DataResult(R.string.fp_data_imported)
                        }
                    }
                }
            }catch(_:Exception){DataResult(R.string.fp_data_failed)}catch(_:LinkageError){DataResult(R.string.fp_data_failed)}
            finally{data?.fill(0);plain?.fill(0);secret.fill('\u0000')}
            val reloaded=if(mutationStarted&&committed==null&&epoch.isCurrent(ticket))try{EncryptedLedgerStore.open(app).use{it.loadCalendar()}}catch(_:Exception){null}catch(_:LinkageError){null}else committed
            val finalResult=if(mutationStarted&&committed==null)when(failedJournalWrite(before,reloaded)){
                JournalWriteOutcome.UNCHANGED->result
                JournalWriteOutcome.UNAVAILABLE->DataResult(R.string.fp_write_unavailable)
                else->DataResult(R.string.fp_write_uncertain)
            }else result
            handler.post{
                val current=epoch.isCurrent(ticket)
                if(!current)state=State.Idle
                else if(mutationStarted)state=if(reloaded!=null)State.Ready(reloaded)else State.Failed
                journalWriteInFlight=false
                if(current)onResult(finalResult)
            }
        }
    }

    /** Explicit fictional-data lab, serialized with all finance operations.
     * No Android notification access or real capture authority. Never exposed in release/UAT.
     */
    fun captureLab(context:Context,command:CaptureLabCommand,onResult:(CaptureLabResult)->Unit){
        assertUi(context)
        check(captureLabAvailable(context.packageName))
        require(!journalWriteInFlight && state is State.Ready)
        val before=(state as State.Ready).calendar
        val ticket=epoch.capture()
        val app=context.applicationContext
        journalWriteInFlight=true
        worker.execute{
            val result=try{
                check(epoch.isCurrent(ticket))
                EncryptedLedgerStore.open(app).use{store->
                    check(epoch.isCurrent(ticket))
                    val status=executeCaptureLab(store,before,command)
                    CaptureLabResult(store.loadCalendar(),store.captureFixtureState(),store.captureFixtureRules(),status)
                }
            }catch(_:Exception){null}catch(_:LinkageError){null}
            // Reload on uncertainty; never repeat a command automatically.
            val reloaded=if(result==null&&epoch.isCurrent(ticket))try{
                EncryptedLedgerStore.open(app).use{it.loadCalendar()}
            }catch(_:Exception){null}catch(_:LinkageError){null}else result?.calendar
            handler.post{
                val current=epoch.isCurrent(ticket)
                state=if(!current)State.Idle else if(reloaded!=null)State.Ready(reloaded)else State.Failed
                journalWriteInFlight=false
                if(current)onResult(result?:CaptureLabResult(reloaded,null,emptyList(),CaptureLabStatus.ERROR))
            }
        }
    }

    /** Only instrumentation uses this to discard the process-local snapshot; DB stays untouched. */
    internal fun forgetSnapshotForInstrumentation(context:Context) {
        assertUi(context)
        check(BuildConfig.DEBUG && !BuildConfig.END_USER_UI)
        check(state !is State.Busy && !journalWriteInFlight)
        state=State.Idle
    }

    private fun perform(context:Context,action:(EncryptedLedgerStore)->CalendarSnapshot) {
        val app=context.applicationContext
        val ticket=epoch.capture()
        state=State.Busy
        worker.execute {
            val result:State=try {
                check(epoch.isCurrent(ticket))
                State.Ready(EncryptedLedgerStore.open(app).use{store->check(epoch.isCurrent(ticket));action(store)})
            } catch(_:Exception) {
                // Reload only on explicit retry. Never blindly replay an uncertain write.
                State.Failed
            } catch(_:LinkageError) {
                State.Failed
            }
            handler.post{state=if(epoch.isCurrent(ticket))result else State.Idle}
        }
    }
}
