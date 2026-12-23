package com.finpocket.budget.domain

import org.junit.Assert.assertEquals
import org.junit.Test

class JournalWriteOutcomeTest {
    private val before=CalendarSnapshot(FinanceSnapshot(DemoBook(),PlanningBook()))
    @Test fun failedWriteWithIdenticalReloadCanBeRetriedExplicitly(){
        assertEquals(JournalWriteOutcome.UNCHANGED,failedJournalWrite(before,before.copy()))
    }
    @Test fun failedWriteWithChangedReloadRequiresInspection(){
        val changed=before.copy(finance=before.finance.copy(journal=before.finance.journal.renameAccount("cash","Changed")))
        assertEquals(JournalWriteOutcome.CHANGED_RELOAD,failedJournalWrite(before,changed))
    }
    @Test fun failedReloadIsNotSuccess(){
        assertEquals(JournalWriteOutcome.UNAVAILABLE,failedJournalWrite(before,null))
    }
}
