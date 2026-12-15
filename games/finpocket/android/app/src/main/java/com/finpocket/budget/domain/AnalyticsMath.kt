package com.finpocket.budget.domain

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.TemporalAdjusters
import java.util.Currency

internal enum class AnalyticsPeriod { DAY, WEEK, MONTH, YEAR }
internal data class DateWindow(val start:LocalDate,val endExclusive:LocalDate) {
    init {
        require(start.year in 1900..2100 && endExclusive<=LocalDate.of(2101,1,1) && start<endExclusive)
    }
    fun contains(day:LocalDate)=day>=start && day<endExclusive
}
internal data class CashFlowBucket(val window:DateWindow,val totals:PeriodTotals)
internal data class CategoryCashFlow(val categoryId:String,val kind:EntryKind,val amount:Money)
internal data class AnalyticsReport(val currency:String,val window:DateWindow,val actual:PeriodTotals,
    val buckets:List<CashFlowBucket>,val categories:List<CategoryCashFlow>)

internal object AnalyticsMath {
    private fun boundary(day:LocalDate,period:AnalyticsPeriod):LocalDate=when(period) {
        AnalyticsPeriod.DAY->day.plusDays(1)
        AnalyticsPeriod.WEEK->day.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)).plusWeeks(1)
        AnalyticsPeriod.MONTH->day.withDayOfMonth(1).plusMonths(1)
        AnalyticsPeriod.YEAR->day.withDayOfYear(1).plusYears(1)
    }
    fun report(accounts:List<Account>,categories:List<Category>,entries:List<Entry>,currency:String,
               window:DateWindow,period:AnalyticsPeriod):AnalyticsReport {
        require(Currency.getInstance(currency).defaultFractionDigits>=0)
        val ledger=Ledger(accounts,categories,entries)
        val buckets=mutableListOf<CashFlowBucket>()
        var start=window.start
        while(start<window.endExclusive) {
            require(buckets.size<4000) { "Choose a shorter window or larger period" }
            val end=minOf(boundary(start,period),window.endExclusive)
            val slice=DateWindow(start,end)
            buckets+=CashFlowBucket(slice,ledger.totals(currency,start,end))
            start=end
        }
        val actual=ledger.totals(currency,window.start,window.endExclusive)
        val breakdown=entries.filter{it.amount.currency==currency && window.contains(it.date) && it.kind!=EntryKind.TRANSFER}
            .groupBy{requireNotNull(it.categoryId)}.map{(id,rows)->
                CategoryCashFlow(id,categories.single{it.id==id}.kind,rows.fold(Money(0,currency)){a,e->if(e.kind==EntryKind.REFUND)a-e.amount else a+e.amount})
            }.sortedBy{it.categoryId}
        check(buckets.fold(Money(0,currency)){a,b->a+b.totals.income}==actual.income)
        check(buckets.fold(Money(0,currency)){a,b->a+b.totals.expenses}==actual.expenses)
        check(breakdown.filter{it.kind==EntryKind.EXPENSE}.fold(Money(0,currency)){a,b->a+b.amount}==actual.expenses)
        return AnalyticsReport(currency,window,actual,buckets,breakdown)
    }
}
