package com.finpocket.budget.domain

import java.time.Instant
import java.time.LocalDate

internal enum class ScheduleDecision { POSTED, MATCHED, SKIPPED }

/** Durable, append-only user decision. SKIPPED is a tombstone, not a ledger entry. */
internal data class ScheduleResolution(
    val paymentId:String, val date:LocalDate, val decision:ScheduleDecision,
    val entryId:String?, val atMillis:Long
) {
    init {
        require(date.year in 1900..2100 && atMillis>=0)
        require((decision==ScheduleDecision.SKIPPED)==(entryId==null))
    }
}

internal data class CalendarReview(val occurrence:PaymentOccurrence,val possibleMatches:List<Entry>)

internal sealed interface CalendarCommand {
    data class Add(val payment:ScheduledPayment):CalendarCommand
    data class Enable(val id:String,val enabled:Boolean):CalendarCommand
    data class ReviseSubscription(val id:String,val newId:String,val effective:LocalDate,val amount:Money):CalendarCommand
    data class Post(val id:String,val date:LocalDate,val values:Map<String,String> = emptyMap(),
                    val confirmSeparate:Boolean=false):CalendarCommand
    data class Match(val id:String,val date:LocalDate,val entryId:String):CalendarCommand
    data class Skip(val id:String,val date:LocalDate):CalendarCommand
}

/** All dates/amounts are explicit. No automatic posting or external bank actions. */
internal data class CalendarSnapshot(
    val finance:FinanceSnapshot,val payments:List<ScheduledPayment> = emptyList(),
    val resolutions:List<ScheduleResolution> = emptyList()
) {
    private val journal get()=finance.journal
    val scheduledEntryIds:Set<String> = resolutions.mapNotNull{it.entryId}.toSet()
    private val linkedIds get()=scheduledEntryIds
    private val occurrenceIndex by lazy {
        CalendarMath.OccurrenceIndex(journal.accounts,journal.categories,journal.entries)
    }
    private val resolutionByOccurrence by lazy { resolutions.associateBy{it.paymentId to it.date} }
    private val resolvedDatesByPayment by lazy { resolutions.groupBy{it.paymentId}.mapValues{(_,rows)->rows.map{it.date}.toSet()} }
    internal fun resolvedDatesFor(paymentId:String):Set<LocalDate> = resolvedDatesByPayment[paymentId].orEmpty()
    private val refundedIds by lazy { journal.entries.mapNotNull{it.refundOf}.toSet() }
    private val historicalIds by lazy { journal.audit.map{it.entryId}.toSet() }
    private val matchIndex by lazy {
        val matchedOrGoal=linkedIds+finance.linkedEntryIds
        journal.entries.filter{it.id !in matchedOrGoal && !it.id.startsWith("scheduled:")}.groupBy{it.copy(id="match-key")}
    }
    init {
        require(payments.size<=100 && payments.map{it.id}.toSet().size==payments.size)
        require(resolutions.size<=2000 && resolutions.map{it.paymentId to it.date}.toSet().size==resolutions.size)
        require(resolutions.mapNotNull{it.entryId}.size==linkedIds.size)
        val entries=finance.journal.entries.associateBy{it.id}
        val byPayment=payments.associateBy{it.id}
        val audits=journal.audit.groupBy{it.entryId}
        payments.forEach{p->
            require(finance.journal.accounts.any{it.id==p.accountId && it.currency==p.amount.currency})
            require(p.accountId !in finance.reserveIds)
            require(finance.journal.categories.any{it.id==p.categoryId && it.kind==p.kind})
        }
        // Historical checks use an empty ledger to reconstruct the expected scheduled entry.
        // Validate that context once instead of rebuilding it for each resolution.
        val historicalIndex=if(resolutions.isEmpty())null else CalendarMath.OccurrenceIndex(journal.accounts,journal.categories,emptyList())
        val reserves=finance.reserveIds
        resolutions.forEach{r->
            val p=requireNotNull(byPayment[r.paymentId])
            val target=requireNotNull(historicalIndex).occurrences(p.copy(enabled=true),DateWindow(r.date,r.date.plusDays(1)),
                Instant.EPOCH,reserves).single().entry
            when(r.decision) {
                ScheduleDecision.SKIPPED -> require(target.id !in entries)
                ScheduleDecision.POSTED -> {
                    require(r.entryId==target.id && entries[r.entryId]==target)
                    val audit=audits[target.id].orEmpty()
                    require(audit.size==1 && audit.single().action==AuditAction.CREATE &&
                        audit.single().before==null && audit.single().after==target)
                }
                ScheduleDecision.MATCHED -> {
                    val entry=requireNotNull(entries[r.entryId])
                    require(!entry.id.startsWith("scheduled:") && entry.copy(id=target.id)==target)
                }
            }
        }
    }

    fun validateNew(payment:ScheduledPayment) {
        require(payments.size<100 && payments.none{it.id==payment.id} && payment.enabled)
        require(journal.accounts.any{it.id==payment.accountId && it.currency==payment.amount.currency})
        require(payment.accountId !in finance.reserveIds)
        require(journal.categories.any{it.id==payment.categoryId && it.kind==payment.kind && !it.archived})
    }

    fun review(window:DateWindow,now:Instant):List<CalendarReview> {
        val resolved=resolutionByOccurrence
        val refunded=refundedIds
        val matches=matchIndex
        val reserves=finance.reserveIds
        val out=mutableListOf<CalendarReview>()
        payments.forEach{payment->
            occurrenceIndex.occurrences(payment,window,now,reserves).forEach{occ->
                require(out.size<4000) { "Choose a shorter calendar window" }
                val decision=resolved[payment.id to occ.date]
                val same=if(decision==null && occ.state in setOf(OccurrenceState.DUE,OccurrenceState.UPCOMING))
                    matches[occ.entry.copy(id="match-key")].orEmpty() else emptyList()
                val candidates=same.filter{it.id !in refunded}
                val usedBefore=occ.entry.id in historicalIds
                val state=when {
                    decision?.decision==ScheduleDecision.SKIPPED->OccurrenceState.REMOVED
                    decision!=null->OccurrenceState.POSTED
                    occ.state==OccurrenceState.POSTED || usedBefore->OccurrenceState.CONFLICT // orphan or historical ID: never reuse
                    same.isNotEmpty()->OccurrenceState.CONFLICT
                    else->occ.state
                }
                out+=CalendarReview(occ.copy(state=state),candidates)
            }
        }
        return out.sortedWith(compareBy({it.occurrence.due},{it.occurrence.paymentId}))
    }

    fun target(id:String,date:LocalDate,now:Instant):CalendarReview {
        require(date.year in 1900..2100 && resolutions.size<2000 && resolutions.none{it.paymentId==id && it.date==date})
        return review(DateWindow(date,date.plusDays(1)),now).single{it.occurrence.paymentId==id}
    }

    fun report(currency:String,window:DateWindow,period:AnalyticsPeriod):AnalyticsReport =
        AnalyticsMath.report(journal.accounts,journal.categories,journal.entries,currency,window,period)

    fun forecast(currency:String,window:DateWindow,now:Instant):Forecast =
        CalendarMath.forecast(currency,window,journal.accounts,journal.categories,journal.entries,review(window,now).map{it.occurrence})
}
