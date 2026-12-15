package com.finpocket.budget.domain

import java.time.Instant

/** Split future terms without altering historical occurrence identities, entries or decisions.
 * The new date is an explicit new recurrence anchor; the old plan is bounded before it.
 * No bank-side cancellation, billing or transfer is implied.
 */
internal fun CalendarSnapshot.subscriptionRevision(command:CalendarCommand.ReviseSubscription,now:Instant):Pair<ScheduledPayment,ScheduledPayment>{
    val prior=payments.single{it.id==command.id}
    require(prior.isSubscription()&&prior.enabled)
    val effective=command.effective
    require(effective>now.atZone(prior.zone).toLocalDate()&&effective>prior.start&&effective<=LAST_FINANCE_DAY)
    require(prior.endInclusive==null||effective<=prior.endInclusive)
    require(command.amount.currency==prior.amount.currency&&command.amount!=prior.amount)
    require(resolutions.none{it.paymentId==prior.id&&it.date>=effective})
    val old=prior.copy(endInclusive=effective.minusDays(1))
    val next=prior.copy(id=command.newId,start=effective,amount=command.amount)
    validateNew(next)
    return old to next
}
