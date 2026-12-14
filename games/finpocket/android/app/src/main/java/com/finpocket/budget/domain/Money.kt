package com.finpocket.budget.domain

/** Money is stored as integer minor units. Cross-currency arithmetic is forbidden. */
data class Money(val minor: Long, val currency: String) {
    init { require(currency.matches(Regex("[A-Z]{3}"))) }
    operator fun plus(other: Money): Money {
        require(currency == other.currency)
        return copy(minor = Math.addExact(minor, other.minor))
    }
    operator fun minus(other: Money): Money {
        require(currency == other.currency)
        return copy(minor = Math.subtractExact(minor, other.minor))
    }
}
object SavingsMath {
    fun remaining(target: Money, saved: Money): Money {
        require(target.minor > 0 && saved.minor >= 0)
        return (target - saved).let { it.copy(minor = maxOf(0L, it.minor)) }
    }
    /** Ceiling of remaining minor units / periods, with no addition overflow. */
    fun requiredPerPeriod(target: Money, saved: Money, periods: Int): Money {
        require(periods > 0)
        val r = remaining(target, saved)
        val q = r.minor / periods
        return r.copy(minor = q + if (r.minor % periods == 0L) 0L else 1L)
    }
}
