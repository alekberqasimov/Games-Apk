package com.finpocket.budget.domain

/** Compare only an authoritative reloaded snapshot, never the optimistic preview. */
internal enum class JournalWriteOutcome { COMMITTED, UNCHANGED, CHANGED_RELOAD, UNAVAILABLE }

internal fun failedJournalWrite(before:CalendarSnapshot,reloaded:CalendarSnapshot?):JournalWriteOutcome =
    when {
        reloaded==null -> JournalWriteOutcome.UNAVAILABLE
        reloaded==before -> JournalWriteOutcome.UNCHANGED
        else -> JournalWriteOutcome.CHANGED_RELOAD
    }
