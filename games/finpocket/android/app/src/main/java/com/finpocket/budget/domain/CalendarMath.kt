package com.finpocket.budget.domain

import java.time.*
import java.time.temporal.ChronoUnit

internal enum class Recurrence { ONCE, DAILY, WEEKLY, MONTHLY, YEARLY }
internal enum class OccurrenceState { UPCOMING, DUE, POSTED, CONFLICT, REMOVED, BLOCKED }
internal data class ScheduledPayment(val id:String,val label:String,val kind:EntryKind,val accountId:String,
    val categoryId:String,val amount:Money,val start:LocalDate,val time:LocalTime,val zone:ZoneId,
    val recurrence:Recurrence,val interval:Int=1,val endInclusive:LocalDate?=null,val enabled:Boolean=true) {
    init {
        require(id.matches(Regex("[A-Za-z0-9_-]{1,80}")) && label.isNotBlank() && label.length<=80 && label.none(Char::isISOControl))
        require(kind in setOf(EntryKind.INCOME,EntryKind.EXPENSE) && amount.minor in 1..100_000_000_000L)
        require(amount.currency in setOf("AZN","USD","EUR") && accountId.isNotBlank() && categoryId.isNotBlank())
        require(start.year in 1900..2100 && interval in 1..366)
        require(recurrence!=Recurrence.ONCE || interval==1)
        require(endInclusive==null || (endInclusive>=start && endInclusive.year<=2100))
    }
    fun dateAt(index:Long):LocalDate {
        require(index>=0 && (recurrence!=Recurrence.ONCE || index==0L))
        val offset=Math.multiplyExact(index,interval.toLong())
        return when(recurrence) {
            Recurrence.ONCE,Recurrence.DAILY->start.plusDays(offset)
            Recurrence.WEEKLY->start.plusWeeks(offset)
            Recurrence.MONTHLY->start.plusMonths(offset)
            Recurrence.YEARLY->start.plusYears(offset)
        }
    }
}
internal data class PaymentOccurrence(val paymentId:String,val date:LocalDate,val due:Instant,val entry:Entry,val state:OccurrenceState)
internal data class Forecast(val actual:PeriodTotals,val scheduled:PeriodTotals,val projected:PeriodTotals,val blockedCount:Int)

internal object CalendarMath {
    /** Stable occurrence identity excludes zone, amount and mutable labels. No automatic posting. */
    private fun entryId(id:String,date:LocalDate)="scheduled:$id:$date"
    fun occurrences(payment:ScheduledPayment,window:DateWindow,now:Instant,accounts:List<Account>,categories:List<Category>,
                    entries:List<Entry>,reservedIds:Set<String> = emptySet(),removedIds:Set<String> = emptySet()):List<PaymentOccurrence> =
        OccurrenceIndex(accounts,categories,entries).occurrences(payment,window,now,reservedIds,removedIds)

    /** Validated, snapshot-scoped lookup tables. Reuse across plans; never reuse across writes. */
    internal class OccurrenceIndex(accounts:List<Account>,categories:List<Category>,entries:List<Entry>){
        init { Ledger(accounts,categories,entries) }
        private val accountsById=accounts.associateBy{it.id}
        private val categoriesById=categories.associateBy{it.id}
        private val existing=entries.associateBy{it.id}
        fun occurrences(payment:ScheduledPayment,window:DateWindow,now:Instant,
            reservedIds:Set<String> = emptySet(),removedIds:Set<String> = emptySet()):List<PaymentOccurrence> {
        if(!payment.enabled)return emptyList()
        val account=accountsById[payment.accountId]
        val category=categoriesById[payment.categoryId]
        val valid=account?.currency==payment.amount.currency && account.id !in reservedIds && category?.kind==payment.kind && !category.archived
        val from=maxOf(window.start,payment.start)
        if(from>=window.endExclusive)return emptyList()
        val delta=when(payment.recurrence) {
            Recurrence.ONCE->0L
            Recurrence.DAILY->ChronoUnit.DAYS.between(payment.start,from)
            Recurrence.WEEKLY->ChronoUnit.WEEKS.between(payment.start,from)
            Recurrence.MONTHLY->ChronoUnit.MONTHS.between(YearMonth.from(payment.start),YearMonth.from(from))
            Recurrence.YEARLY->(from.year-payment.start.year).toLong()
        }
        var index=delta/payment.interval
        val result=mutableListOf<PaymentOccurrence>()
        while(payment.recurrence!=Recurrence.ONCE || index==0L) {
            val day=payment.dateAt(index++)
            if(day>=window.endExclusive || payment.endInclusive?.let{day>it}==true)break
            if(day<from)continue
            require(result.size<4000) { "Choose a shorter calendar window" }
            // ZoneRules: gap moves forward by the gap; overlap uses earlier offset.
            val due=day.atTime(payment.time).atZone(payment.zone).toInstant()
            val row=Entry(entryId(payment.id,day),payment.kind,payment.accountId,payment.amount,day,payment.categoryId)
            val prior=existing[row.id]
            val state=when {
                prior!=null && prior==row && row.id !in removedIds->OccurrenceState.POSTED
                prior!=null->OccurrenceState.CONFLICT
                row.id in removedIds->OccurrenceState.REMOVED
                !valid->OccurrenceState.BLOCKED
                due<=now->OccurrenceState.DUE
                else->OccurrenceState.UPCOMING
            }
            result+=PaymentOccurrence(payment.id,day,due,row,state)
        }
        return result
        }
    }
    /** Only explicit known schedules; not a statistical prediction or guarantee. */
    fun forecast(currency:String,window:DateWindow,accounts:List<Account>,categories:List<Category>,entries:List<Entry>,
                 occurrences:List<PaymentOccurrence>):Forecast {
        require(occurrences.map{it.entry.id}.toSet().size==occurrences.size)
        val actual=Ledger(accounts,categories,entries).totals(currency,window.start,window.endExclusive)
        val ids=entries.map{it.id}.toSet()
        val selected=occurrences.filter{it.entry.amount.currency==currency && window.contains(it.date)}
        val planned=selected.filter{it.state in setOf(OccurrenceState.DUE,OccurrenceState.UPCOMING) && it.entry.id !in ids}
        val income=planned.filter{it.entry.kind==EntryKind.INCOME}.fold(Money(0,currency)){a,o->a+o.entry.amount}
        val expenses=planned.filter{it.entry.kind==EntryKind.EXPENSE}.fold(Money(0,currency)){a,o->a+o.entry.amount}
        val scheduled=PeriodTotals(income,expenses)
        val excluded=selected.count{it.state in setOf(OccurrenceState.BLOCKED,OccurrenceState.CONFLICT)}
        return Forecast(actual,scheduled,PeriodTotals(actual.income+income,actual.expenses+expenses),excluded)
    }
}
