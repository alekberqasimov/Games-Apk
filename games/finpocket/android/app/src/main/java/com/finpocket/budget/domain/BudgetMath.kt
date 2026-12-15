package com.finpocket.budget.domain

import java.math.BigDecimal
import java.math.BigInteger
import java.math.RoundingMode
import java.time.LocalDate
import java.util.Currency

enum class BudgetCycle { MONTH, YEAR }
enum class BudgetBand { BELOW_75, AT_75, AT_90, AT_100 }

/** Inclusive start, exclusive end; calendar boundaries, never fixed 30-day months. */
data class BudgetPeriod(val cycle: BudgetCycle, val start: LocalDate) {
    init {
        require(start.year in 1900..2100 && start.dayOfMonth == 1)
        require(cycle != BudgetCycle.YEAR || start.monthValue == 1)
    }
    val endExclusive: LocalDate get() = when (cycle) {
        BudgetCycle.MONTH -> start.plusMonths(1)
        BudgetCycle.YEAR -> start.plusYears(1)
    }
    fun next(): BudgetPeriod = BudgetPeriod(cycle, endExclusive)
    fun contains(date: LocalDate): Boolean = date >= start && date < endExclusive
}

data class BudgetLimit(val period: BudgetPeriod, val ceiling: Money, val categoryId: String? = null,
                       val carryIn: Money = Money(0, ceiling.currency)) {
    init {
        require(ceiling.minor > 0 && carryIn.minor >= 0 && carryIn.currency == ceiling.currency)
        ceiling + carryIn // Reject overflow at construction.
        require(Currency.getInstance(ceiling.currency).defaultFractionDigits >= 0)
        require(categoryId == null || categoryId.isNotBlank())
    }
    val available: Money get() = ceiling + carryIn
}

data class BudgetUsage(val limit: BudgetLimit, val spent: Money) {
    init { require(spent.currency == limit.ceiling.currency && spent.minor >= 0) }
    val remaining: Money get() = limit.available - spent
    val overspent: Boolean get() = remaining.minor < 0
    // Display ratio only. Alert comparisons use exact integer products below.
    val displayPercent: BigDecimal get() = BigDecimal.valueOf(spent.minor)
        .multiply(BigDecimal.valueOf(100)).divide(BigDecimal.valueOf(limit.available.minor), 1, RoundingMode.DOWN)
    val band: BudgetBand get() {
        val actual = BigInteger.valueOf(spent.minor).multiply(BigInteger.valueOf(100))
        val cap = BigInteger.valueOf(limit.available.minor)
        return when {
            actual >= cap.multiply(BigInteger.valueOf(100)) -> BudgetBand.AT_100
            actual >= cap.multiply(BigInteger.valueOf(90)) -> BudgetBand.AT_90
            actual >= cap.multiply(BigInteger.valueOf(75)) -> BudgetBand.AT_75
            else -> BudgetBand.BELOW_75
        }
    }
}

object BudgetMath {
    /** Expense-only aggregation. A category budget includes descendants, even archived historical ones. */
    fun evaluate(limit: BudgetLimit, accounts: List<Account>, categories: List<Category>, entries: List<Entry>): BudgetUsage {
        Ledger(accounts, categories, entries) // Reject duplicate IDs, invalid references, cycles and currency mismatch.
        val byId = categories.associateBy { it.id }
        if (limit.categoryId != null) require(byId[limit.categoryId]?.kind == EntryKind.EXPENSE)
        fun belongs(id: String?): Boolean {
            if (limit.categoryId == null) return true
            var current = id
            while (current != null) {
                if (current == limit.categoryId) return true
                current = byId[current]?.parentId
            }
            return false
        }
        var spent = Money(0, limit.ceiling.currency)
        entries.asSequence().filter {
            it.kind in setOf(EntryKind.EXPENSE,EntryKind.REFUND) && it.amount.currency == limit.ceiling.currency &&
                limit.period.contains(it.date) && belongs(it.categoryId)
        }.forEach { spent=if(it.kind==EntryKind.REFUND)spent-it.amount else spent+it.amount }
        // Refunds may reduce usage to zero but never create extra allowance or rollover credit.
        return BudgetUsage(limit,Money(maxOf(0L,spent.minor),spent.currency))
    }

    /** Explicit copy; rollover only adds positive unused allowance, never debt. */
    fun nextLimit(usage: BudgetUsage, carryUnused: Boolean): BudgetLimit {
        val carry = if (carryUnused) maxOf(0L, usage.remaining.minor) else 0L
        return usage.limit.copy(period = usage.limit.period.next(), carryIn = Money(carry, usage.spent.currency))
    }
}
