package com.finpocket.budget.domain

import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.temporal.TemporalAdjusters

/** Shared preview/validation boundary. Only the encrypted repository commits durable records. */
internal fun CalendarSnapshot.checkJournalCommand(command:JournalCommand) {
    finance.checkJournalCommand(command)
    when(command) {
        is JournalCommand.DeleteAccount -> require(payments.none{it.accountId==command.id})
        is JournalCommand.DeleteCategory -> require(payments.none{it.categoryId==command.id})
        is JournalCommand.DeleteEntry -> require(command.id !in scheduledEntryIds)
        is JournalCommand.ReassignEntries -> require(command.entryIds.none{it in scheduledEntryIds || it.startsWith("scheduled:")})
        is JournalCommand.AddRefund -> require(command.originalId !in scheduledEntryIds && !command.originalId.startsWith("scheduled:"))
        is JournalCommand.CorrectFromAudit -> require(command.id !in scheduledEntryIds && !command.id.startsWith("scheduled:"))
        is JournalCommand.PutEntry -> require(command.entry.id !in scheduledEntryIds && !command.entry.id.startsWith("scheduled:"))
        else -> Unit
    }
}

internal fun CalendarSnapshot.applyPreview(command:JournalCommand):CalendarSnapshot {
    checkJournalCommand(command)
    return copy(finance=finance.apply(command))
}
internal fun CalendarSnapshot.applyPreview(command:PlanningCommand):CalendarSnapshot=copy(finance=finance.apply(command))
internal fun CalendarSnapshot.applyPreview(command:GoalWalletCommand):CalendarSnapshot=copy(finance=finance.apply(command))

/** All decisions are explicitly confirmed; never post on a timer or upon opening the screen. */
internal fun CalendarSnapshot.applyPreview(command:CalendarCommand,now:Instant=Instant.now()):CalendarSnapshot {
    fun resolved(id:String,date:LocalDate,decision:ScheduleDecision,entryId:String?,next:FinanceSnapshot=finance):CalendarSnapshot {
        val row=ScheduleResolution(id,date,decision,entryId,now.toEpochMilli())
        return copy(finance=next,resolutions=(resolutions+row).sortedWith(compareBy({it.paymentId},{it.date})))
    }
    return when(command) {
        is CalendarCommand.Add -> {
            validateNew(command.payment)
            copy(payments=(payments+command.payment).sortedBy{it.id})
        }
        is CalendarCommand.Enable -> {
            require(payments.any{it.id==command.id})
            copy(payments=payments.map{if(it.id==command.id)it.copy(enabled=command.enabled) else it})
        }
        is CalendarCommand.ReviseSubscription -> {
            val (old,next)=subscriptionRevision(command,now)
            copy(payments=(payments.map{if(it.id==old.id)old else it}+next).sortedBy{it.id})
        }
        is CalendarCommand.Post -> {
            val review=target(command.id,command.date,now)
            val occ=review.occurrence
            require(occ.due<=now)
            require(occ.state==OccurrenceState.DUE ||
                (occ.state==OccurrenceState.CONFLICT && review.possibleMatches.isNotEmpty() && command.confirmSeparate))
            require(finance.journal.entries.none{it.id==occ.entry.id} && finance.journal.audit.none{it.entryId==occ.entry.id})
            // The normal journal boundary validates amounts, accounts, fields and audit.
            val next=finance.apply(JournalCommand.PutEntry(occ.entry,command.values))
            resolved(command.id,command.date,ScheduleDecision.POSTED,occ.entry.id,next)
        }
        is CalendarCommand.Match -> {
            val review=target(command.id,command.date,now)
            require(review.occurrence.due<=now && review.occurrence.state==OccurrenceState.CONFLICT)
            require(review.possibleMatches.any{it.id==command.entryId})
            resolved(command.id,command.date,ScheduleDecision.MATCHED,command.entryId)
        }
        is CalendarCommand.Skip -> {
            val review=target(command.id,command.date,now)
            require(finance.journal.entries.none{it.id==review.occurrence.entry.id})
            resolved(command.id,command.date,ScheduleDecision.SKIPPED,null)
        }
    }
}

internal val FIRST_FINANCE_DAY:LocalDate=LocalDate.of(1900,1,1)
internal val LAST_FINANCE_DAY:LocalDate=LocalDate.of(2100,12,31)
internal fun boundedFinanceDay(day:LocalDate)=day.coerceIn(FIRST_FINANCE_DAY,LAST_FINANCE_DAY)

internal fun analyticsWindow(anchor:LocalDate,period:AnalyticsPeriod):DateWindow {
    val day=boundedFinanceDay(anchor)
    val start=when(period) {
        AnalyticsPeriod.DAY->day
        AnalyticsPeriod.WEEK->day.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
        AnalyticsPeriod.MONTH->day.withDayOfMonth(1)
        AnalyticsPeriod.YEAR->day.withDayOfYear(1)
    }
    val end=when(period) {
        AnalyticsPeriod.DAY->start.plusDays(1)
        AnalyticsPeriod.WEEK->start.plusWeeks(1)
        AnalyticsPeriod.MONTH->start.plusMonths(1)
        AnalyticsPeriod.YEAR->start.plusYears(1)
    }
    return DateWindow(maxOf(start,FIRST_FINANCE_DAY),minOf(end,LAST_FINANCE_DAY.plusDays(1)))
}
internal fun moveAnalyticsAnchor(anchor:LocalDate,period:AnalyticsPeriod,delta:Long):LocalDate=boundedFinanceDay(when(period) {
    AnalyticsPeriod.DAY->anchor.plusDays(delta)
    AnalyticsPeriod.WEEK->anchor.plusWeeks(delta)
    AnalyticsPeriod.MONTH->anchor.plusMonths(delta)
    AnalyticsPeriod.YEAR->anchor.plusYears(delta)
})

/** Exact category (not descendants). Match candidates are calculated against the entire journal before filtering. */
internal fun CalendarSnapshot.filteredReport(currency:String,window:DateWindow,period:AnalyticsPeriod,categoryId:String?):AnalyticsReport {
    val book=finance.journal
    return AnalyticsMath.report(book.accounts,book.categories,book.entries.filter{categoryId==null || it.categoryId==categoryId},currency,window,period)
}
internal fun CalendarSnapshot.filteredForecast(currency:String,window:DateWindow,now:Instant,categoryId:String?):Forecast {
    val book=finance.journal
    val occurrences=review(window,now).map{it.occurrence}.filter{categoryId==null || it.entry.categoryId==categoryId}
    return CalendarMath.forecast(currency,window,book.accounts,book.categories,
        book.entries.filter{categoryId==null || it.categoryId==categoryId},occurrences)
}
