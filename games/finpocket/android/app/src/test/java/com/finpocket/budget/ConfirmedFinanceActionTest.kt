package com.finpocket.budget
import com.finpocket.budget.domain.JournalWriteOutcome
import org.junit.Assert.*
import org.junit.Test
class ConfirmedFinanceActionTest {
    @Test fun onlyCommittedClearsDraftAndPendingBlocksRepeatedAction(){
        val gate=ConfirmedFinanceAction()
        var complete:((JournalWriteOutcome)->Unit)?=null
        var writes=0
        var cleared=0
        val submit:(Int,(JournalWriteOutcome)->Unit)->Unit={_,done->writes++;complete=done}
        gate.run({1},submit){cleared++}
        gate.run({2},submit){cleared++}
        assertEquals(1,writes)
        assertTrue(gate.pending)
        assertEquals(0,cleared)
        complete!!(JournalWriteOutcome.COMMITTED)
        assertFalse(gate.pending)
        assertEquals(1,cleared)
    }
    @Test fun unchangedAllowsExplicitRetryButUncertainBlocksScreen(){
        val gate=ConfirmedFinanceAction()
        var writes=0
        var cleared=0
        gate.run({1},{_,done->writes++;done(JournalWriteOutcome.UNCHANGED)}){cleared++}
        assertFalse(gate.reviewRequired)
        gate.run({1},{_,done->writes++;done(JournalWriteOutcome.CHANGED_RELOAD)}){cleared++}
        assertTrue(gate.reviewRequired)
        gate.run({1},{_,done->writes++;done(JournalWriteOutcome.COMMITTED)}){cleared++}
        assertEquals(2,writes)
        assertEquals(0,cleared)
    }
    @Test fun invalidCommandDoesNotSubmit(){
        val gate=ConfirmedFinanceAction()
        var writes=0
        gate.run<Int>({throw IllegalArgumentException("invalid")},{_,_->writes++})
        assertEquals(0,writes)
        assertFalse(gate.pending)
        assertEquals(R.string.demo_invalid,gate.message)
    }
}
