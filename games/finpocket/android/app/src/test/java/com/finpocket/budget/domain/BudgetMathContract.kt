package com.finpocket.budget.domain

import java.time.LocalDate

/** Shared pure JVM contracts; no Android context or database. */
object BudgetMathContract {
    private val date = LocalDate.of(2026,12,1)
    private val period = BudgetPeriod(BudgetCycle.MONTH,date)
    private val accounts = listOf(Account("cash","AZN"),Account("card","AZN"),Account("usd","USD"))
    private val categories = listOf(Category("food",EntryKind.EXPENSE),Category("cafe",EntryKind.EXPENSE,"food",true),Category("other",EntryKind.EXPENSE),Category("salary",EntryKind.INCOME))
    private fun limit(amount:Long=10000, category:String?=null)=BudgetLimit(period,Money(amount,"AZN"),category)
    private fun usage(amount:Long, cap:Long=10000)=BudgetUsage(limit(cap),Money(amount,"AZN"))
    private fun expense(id:String,amount:Long,category:String="food",day:LocalDate=date,account:String="cash",currency:String="AZN")=Entry(id,EntryKind.EXPENSE,account,Money(amount,currency),day,category)
    private fun fails(block:()->Unit) { check(runCatching(block).isFailure) }

    fun thresholds() {
        for ((n,band) in listOf(0L to BudgetBand.BELOW_75,7499L to BudgetBand.BELOW_75,7500L to BudgetBand.AT_75,8999L to BudgetBand.AT_75,9000L to BudgetBand.AT_90,9999L to BudgetBand.AT_90,10000L to BudgetBand.AT_100,10001L to BudgetBand.AT_100)) check(usage(n).band==band)
        check(!usage(10000).overspent && usage(10001).overspent)
        check(usage(10001).remaining.minor == -1L)
        check(usage(9999).displayPercent.toPlainString()=="99.9")
        check(usage(3,3).band==BudgetBand.AT_100)
        check(usage(Long.MAX_VALUE-1,Long.MAX_VALUE).band==BudgetBand.AT_90)
        check(usage(Long.MAX_VALUE,Long.MAX_VALUE).band==BudgetBand.AT_100)
    }
    fun reconciliation() {
        val rows=listOf(expense("food",2500),expense("cafe",1250,"cafe"),expense("other",500,"other"),expense("usd",900,account="usd",currency="USD"),expense("prev",999,day=date.minusDays(1)),expense("next",999,day=period.endExclusive),Entry("salary",EntryKind.INCOME,"cash",Money(20000,"AZN"),date,"salary"),Entry("transfer",EntryKind.TRANSFER,"cash",Money(7000,"AZN"),date,destinationId="card"))
        val scoped=BudgetMath.evaluate(limit(category="food"),accounts,categories,rows)
        check(scoped.spent.minor==3750L)
        val total=BudgetMath.evaluate(limit(),accounts,categories,rows)
        check(total.spent.minor==4250L)
        check(total.spent==Ledger(accounts,categories,rows).totals("AZN",date,period.endExclusive).expenses)
    }
    fun calendar() {
        check(period.next().start==LocalDate.of(2027,1,1))
        check(BudgetPeriod(BudgetCycle.MONTH,LocalDate.of(2028,2,1)).contains(LocalDate.of(2028,2,29)))
        val year=BudgetPeriod(BudgetCycle.YEAR,LocalDate.of(2026,1,1))
        check(year.contains(date) && !year.contains(LocalDate.of(2027,1,1)))
        check(year.next().start==LocalDate.of(2027,1,1))
        fails { BudgetPeriod(BudgetCycle.YEAR,date) }
        fails { BudgetPeriod(BudgetCycle.MONTH,date.plusDays(1)) }
    }
    fun rollover() {
        check(BudgetMath.nextLimit(usage(2500),false).available.minor==10000L)
        val next=BudgetMath.nextLimit(usage(2500),true)
        check(next.ceiling.minor==10000L && next.carryIn.minor==7500L && next.available.minor==17500L)
        val after=BudgetMath.nextLimit(BudgetUsage(next,Money(5000,"AZN")),true)
        check(after.ceiling.minor==10000L && after.carryIn.minor==12500L && after.available.minor==22500L)
        check(BudgetMath.nextLimit(BudgetUsage(next,Money(5000,"AZN")),false).available.minor==10000L)
        check(BudgetMath.nextLimit(usage(12500),true).available.minor==10000L)
        fails { BudgetMath.nextLimit(usage(0,Long.MAX_VALUE),true) }
    }
    fun invalidAndOverflow() {
        fails { limit(0) }
        fails { BudgetMath.evaluate(limit(category="salary"),accounts,categories,emptyList()) }
        fails { BudgetMath.evaluate(limit(),accounts,categories,listOf(expense("bad",1,account="missing"))) }
        fails { BudgetMath.evaluate(limit(),accounts,categories,listOf(expense("dupe",1),expense("dupe",2))) }
        fails { BudgetMath.evaluate(limit(),accounts,categories,listOf(expense("max",Long.MAX_VALUE),expense("one",1))) }
    }
}
