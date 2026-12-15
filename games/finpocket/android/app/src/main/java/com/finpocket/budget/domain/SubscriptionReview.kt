package com.finpocket.budget.domain

import java.time.Instant
import java.time.LocalDate

/** A subscription is a view of a recurring expense plan, not a second ledger. */
internal fun ScheduledPayment.isSubscription()=kind==EntryKind.EXPENSE && recurrence!=Recurrence.ONCE

internal fun CalendarSnapshot.nextSubscriptionDate(payment:ScheduledPayment,now:Instant):LocalDate?{
    require(payment in payments && payment.isSubscription())
    if(!payment.enabled)return null
    val today=now.atZone(payment.zone).toLocalDate()
    val start=maxOf(today,payment.start)
    val end=minOf(LAST_FINANCE_DAY,payment.endInclusive?:LAST_FINANCE_DAY)
    if(start>end)return null
    val resolved=resolutions.filter{it.paymentId==payment.id}.map{it.date}.toSet()
    // Binary search the next occurrence without enumerating historical daily payments.
    var lo=0L;var hi=100_000L
    while(lo<hi){
        val mid=(lo+hi)/2
        if(payment.dateAt(mid)<start)lo=mid+1 else hi=mid
    }
    var index=lo
    repeat(resolved.size+1){
        val date=payment.dateAt(index++)
        if(date>end)return null
        if(date !in resolved)return date
    }
    return null
}
