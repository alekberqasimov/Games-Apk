package com.finpocket.budget
import androidx.compose.runtime.*
import com.finpocket.budget.domain.JournalWriteOutcome

/** UI-only confirmation state. Never retries or persists drafts. An uncertain changed
 * snapshot requires leaving this screen and reviewing the ledger before another write. */
internal class ConfirmedFinanceAction {
    var pending by mutableStateOf(false)
        private set
    var message by mutableStateOf<Int?>(null)
        private set
    var reviewRequired by mutableStateOf(false)
        private set
    fun clear(){if(!pending&&!reviewRequired)message=null}
    fun <T> run(command:()->T,submit:(T,(JournalWriteOutcome)->Unit)->Unit,after:()->Unit={}){
        if(pending||reviewRequired)return
        message=null
        try{
            val value=command()
            pending=true
            submit(value){result->
                pending=false
                reviewRequired=result==JournalWriteOutcome.CHANGED_RELOAD||result==JournalWriteOutcome.UNAVAILABLE
                message=when(result){
                    JournalWriteOutcome.COMMITTED->null
                    JournalWriteOutcome.UNCHANGED->R.string.fp_write_unchanged
                    JournalWriteOutcome.CHANGED_RELOAD->R.string.fp_write_uncertain
                    JournalWriteOutcome.UNAVAILABLE->R.string.fp_write_unavailable
                }
                if(result==JournalWriteOutcome.COMMITTED)after()
            }
        }catch(_:IllegalArgumentException){pending=false;message=R.string.demo_invalid}
        catch(_:ArithmeticException){pending=false;message=R.string.demo_invalid}
        catch(_:java.time.DateTimeException){pending=false;message=R.string.demo_invalid}
    }
}
