package com.finpocket.budget.domain

import java.time.LocalDate
import java.time.temporal.ChronoUnit
import java.util.Currency

enum class SavingFrequency { DAILY, WEEKLY, MONTHLY, CUSTOM_DAYS }
enum class GoalPriority { LOW, NORMAL, HIGH }
enum class GoalMode { ACTIVE, PAUSED, ARCHIVED }
enum class GoalState { ACTIVE, PAUSED, COMPLETED, OVERDUE, ARCHIVED }
enum class SavingMovement { DEPOSIT, WITHDRAWAL }

data class SavingSchedule(val frequency: SavingFrequency, val customDays: Int = 1) {
    init {
        require(customDays in 1..366)
        require(frequency == SavingFrequency.CUSTOM_DAYS || customDays == 1)
    }

    /** Calendar-month dates are anchored to the original start, not to the previous short month. */
    fun dateAt(start: LocalDate, index: Long): LocalDate {
        require(index >= 0)
        return when (frequency) {
            SavingFrequency.DAILY -> start.plusDays(index)
            SavingFrequency.WEEKLY -> start.plusWeeks(index)
            SavingFrequency.MONTHLY -> start.plusMonths(index)
            SavingFrequency.CUSTOM_DAYS -> start.plusDays(Math.multiplyExact(index, customDays.toLong()))
        }
    }
}

data class SavingGoal(
    val id: String, val name: String, val target: Money, val initialSaved: Money,
    val start: LocalDate, val due: LocalDate, val schedule: SavingSchedule,
    val priority: GoalPriority = GoalPriority.NORMAL, val mode: GoalMode = GoalMode.ACTIVE
) {
    init {
        require(id.isNotBlank() && id.length <= 128)
        require(name.isNotBlank() && name.length <= 80 && name.none(Char::isISOControl))
        require(target.minor > 0 && initialSaved.minor >= 0 && target.currency == initialSaved.currency)
        require(Currency.getInstance(target.currency).defaultFractionDigits >= 0)
        require(start.year in 1900..2100 && due.year in 1900..2100 && due >= start)
    }
}

/** A goal allocation is not itself an expense; future wallet integration must post a linked transfer once. */
data class GoalMovement(val id: String, val goalId: String, val sequence: Long,
                        val date: LocalDate, val kind: SavingMovement, val amount: Money) {
    init {
        require(id.isNotBlank() && id.length <= 128 && goalId.isNotBlank() && goalId.length <= 128)
        require(sequence > 0 && amount.minor > 0 && date.year in 1900..2100)
    }
}

data class GoalProgress(val saved: Money, val remaining: Money, val state: GoalState,
                        val slots: Int, val requiredPerSlot: Money?, val nextDate: LocalDate?)

object GoalMath {
    /** Includes today's slot and the deadline as a final slot when it falls off cadence. */
    fun remainingSlots(goal: SavingGoal, asOf: LocalDate): Pair<Int, LocalDate?> {
        require(asOf.year in 1900..2100 && asOf >= goal.start)
        if (asOf > goal.due) return 0 to null
        val firstIndex = when(goal.schedule.frequency) {
            SavingFrequency.DAILY -> ChronoUnit.DAYS.between(goal.start, asOf)
            SavingFrequency.WEEKLY -> ChronoUnit.DAYS.between(goal.start, asOf) / 7
            SavingFrequency.CUSTOM_DAYS -> ChronoUnit.DAYS.between(goal.start, asOf) / goal.schedule.customDays
            SavingFrequency.MONTHLY -> (asOf.year - goal.start.year).toLong() * 12 + asOf.monthValue - goal.start.monthValue
        }
        var index = firstIndex
        var next: LocalDate? = null
        var last: LocalDate? = null
        var count = 0
        while (true) {
            val date = goal.schedule.dateAt(goal.start, index++)
            if (date > goal.due) break
            if (date >= asOf) {
                if (next == null) next = date
                last = date
                count++
            }
        }
        if (last != goal.due) {
            if (next == null) next = goal.due
            count++
        }
        return count to next
    }

    /** Evaluate an as-of date, while validating the entire supplied movement history. */
    fun evaluate(goal: SavingGoal, movements: List<GoalMovement>, asOf: LocalDate): GoalProgress {
        require(asOf.year in 1900..2100 && asOf >= goal.start)
        require(movements.map { it.id }.toSet().size == movements.size)
        require(movements.map { it.sequence }.toSet().size == movements.size)
        require(movements.all { it.goalId == goal.id && it.amount.currency == goal.target.currency && it.date >= goal.start })
        var balance = goal.initialSaved
        var saved = balance
        for (movement in movements.sortedWith(compareBy<GoalMovement> { it.date }.thenBy { it.sequence })) {
            balance = when(movement.kind) {
                SavingMovement.DEPOSIT -> balance + movement.amount
                SavingMovement.WITHDRAWAL -> balance - movement.amount
            }
            require(balance.minor >= 0) { "Goal withdrawal exceeds available amount" }
            if (movement.date <= asOf) saved = balance
        }
        val remaining = SavingsMath.remaining(goal.target, saved)
        val state = when {
            goal.mode == GoalMode.ARCHIVED -> GoalState.ARCHIVED
            remaining.minor == 0L -> GoalState.COMPLETED
            goal.mode == GoalMode.PAUSED -> GoalState.PAUSED
            asOf > goal.due -> GoalState.OVERDUE
            else -> GoalState.ACTIVE
        }
        if (state != GoalState.ACTIVE) {
            return GoalProgress(saved, remaining, state, 0,
                if (remaining.minor == 0L) Money(0, goal.target.currency) else null, null)
        }
        val (slots, next) = remainingSlots(goal, asOf)
        check(slots > 0)
        return GoalProgress(saved, remaining, state, slots,
            SavingsMath.requiredPerPeriod(goal.target, saved, slots), next)
    }
}
