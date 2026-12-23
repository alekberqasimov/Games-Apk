package com.finpocket.budget.domain

import java.time.*

internal object CalendarAnalyticsContract {
    private val start=LocalDate.of(2026,12,1)
    private val window=DateWindow(start,start.plusMonths(1))
    private val accounts=listOf(Account("cash","AZN"),Account("card","AZN"),Account("usd","USD"))
    private val categories=listOf(Category("salary",EntryKind.INCOME),Category("food",EntryKind.EXPENSE),Category("old",EntryKind.EXPENSE,archived=true))
    private val entries=listOf(Entry("i",EntryKind.INCOME,"cash",Money(250000,"AZN"),start,"salary"),Entry("e",EntryKind.EXPENSE,"cash",Money(15000,"AZN"),start.plusDays(7),"food"),Entry("old",EntryKind.EXPENSE,"cash",Money(90000,"AZN"),start.plusDays(14),"old"),Entry("t",EntryKind.TRANSFER,"cash",Money(10000,"AZN"),start,destinationId="card"),Entry("u",EntryKind.EXPENSE,"usd",Money(1200,"USD"),start,"food"),Entry("outside",EntryKind.EXPENSE,"cash",Money(5,"AZN"),window.endExclusive,"food"))
    private fun payment(recurrence:Recurrence=Recurrence.MONTHLY,day:LocalDate=start,zone:ZoneId=ZoneId.of("Asia/Baku"),time:LocalTime=LocalTime.of(9,0))=
        ScheduledPayment("rent","Rent",EntryKind.EXPENSE,"cash","food",Money(30000,"AZN"),day,time,zone,recurrence)
    private fun occurrences(p:ScheduledPayment,w:DateWindow=window,now:Instant=Instant.parse("2026-12-14T12:00:00Z"),rows:List<Entry> = entries,removed:Set<String> = emptySet(),reserved:Set<String> = emptySet())=
        CalendarMath.occurrences(p,w,now,accounts,categories,rows,reserved,removed)
    fun reconciliation() {
        for(period in AnalyticsPeriod.entries) {
            val report=AnalyticsMath.report(accounts,categories,entries,"AZN",window,period)
            check(report.actual.income.minor==250000L && report.actual.expenses.minor==105000L && report.actual.net.minor==145000L)
            check(report.categories.size==3 && report.categories.any{it.categoryId=="old" && it.amount.minor==90000L})
            check(report.buckets.first().window.start==start && report.buckets.last().window.endExclusive==window.endExclusive)
        }
        val usd=AnalyticsMath.report(accounts,categories,entries,"USD",window,AnalyticsPeriod.MONTH)
        check(usd.actual.expenses.minor==1200L && usd.actual.income.minor==0L)
        val weeks=AnalyticsMath.report(accounts,categories,entries,"AZN",window,AnalyticsPeriod.WEEK)
        check(weeks.buckets.first().window.endExclusive==LocalDate.of(2026,12,7))
    }
    fun calendarAnchors() {
        val jan=LocalDate.of(2028,1,31)
        val months=occurrences(payment(day=jan),DateWindow(jan,LocalDate.of(2028,5,1)))
        check(months.map{it.date}==listOf(jan,LocalDate.of(2028,2,29),LocalDate.of(2028,3,31),LocalDate.of(2028,4,30)))
        val leap=LocalDate.of(2028,2,29)
        check(payment(Recurrence.YEARLY,leap).dateAt(1)==LocalDate.of(2029,2,28))
        check(payment(Recurrence.YEARLY,leap).dateAt(4)==LocalDate.of(2032,2,29))
        check(occurrences(payment(Recurrence.ONCE)).size==1)
        check(occurrences(payment(Recurrence.WEEKLY).copy(interval=2)).map{it.date}==listOf(start,start.plusDays(14),start.plusDays(28)))
        check(occurrences(payment(Recurrence.DAILY).copy(endInclusive=start.plusDays(2))).size==3)
        check(occurrences(payment().copy(enabled=false)).isEmpty())
    }
    fun timezone() {
        val ny=ZoneId.of("America/New_York")
        val spring=LocalDate.of(2026,3,8)
        val fall=LocalDate.of(2026,11,1)
        val gap=occurrences(payment(Recurrence.ONCE,spring,ny,LocalTime.of(2,30)),DateWindow(spring,spring.plusDays(1))).single()
        val overlap=occurrences(payment(Recurrence.ONCE,fall,ny,LocalTime.of(1,30)),DateWindow(fall,fall.plusDays(1))).single()
        check(gap.due==Instant.parse("2026-03-08T07:30:00Z"))
        check(overlap.due==Instant.parse("2026-11-01T05:30:00Z"))
        val baku=occurrences(payment()).single()
        check(baku.due==Instant.parse("2026-12-01T05:00:00Z"))
        check(occurrences(payment(zone=ZoneId.of("UTC"))).single().entry.id==baku.entry.id)
    }
    fun occurrenceIdentity() {
        val p=payment();val due=occurrences(p).single()
        check(due.state==OccurrenceState.DUE)
        check(occurrences(p,now=due.due.minusSeconds(1)).single().state==OccurrenceState.UPCOMING)
        check(occurrences(p,rows=entries+due.entry).single().state==OccurrenceState.POSTED)
        check(occurrences(p.copy(amount=Money(31000,"AZN")),rows=entries+due.entry).single().state==OccurrenceState.CONFLICT)
        check(occurrences(p,removed=setOf(due.entry.id)).single().state==OccurrenceState.REMOVED)
        check(occurrences(p.copy(categoryId="old")).single().state==OccurrenceState.BLOCKED)
        check(occurrences(p,reserved=setOf("cash")).single().state==OccurrenceState.BLOCKED)
        check(occurrences(p.copy(accountId="usd")).single().state==OccurrenceState.BLOCKED)
        check(occurrences(p,rows=entries+due.entry.copy(id="manual-rent")).single().state==OccurrenceState.DUE)
    }
    fun forecast() {
        val due=occurrences(payment()).single()
        val f=CalendarMath.forecast("AZN",window,accounts,categories,entries,listOf(due))
        check(f.actual.expenses.minor==105000L && f.scheduled.expenses.minor==30000L && f.projected.net.minor==115000L)
        val posted=entries+due.entry
        val g=CalendarMath.forecast("AZN",window,accounts,categories,posted,occurrences(payment(),rows=posted))
        check(g.scheduled.expenses.minor==0L && g.projected.net.minor==115000L)
        check(CalendarMath.forecast("USD",window,accounts,categories,entries,listOf(due)).scheduled.expenses.minor==0L)
        check(CalendarMath.forecast("AZN",window,accounts,categories,entries,occurrences(payment().copy(categoryId="old"))).blockedCount==1)
        check(runCatching{CalendarMath.forecast("AZN",window,accounts,categories,entries,listOf(due,due))}.isFailure)
    }
    fun invalidAndOverflow() {
        check(runCatching{payment().copy(interval=0)}.isFailure)
        check(runCatching{payment().copy(kind=EntryKind.TRANSFER)}.isFailure)
        check(runCatching{DateWindow(start,start)}.isFailure)
        check(runCatching{AnalyticsMath.report(accounts,categories,entries,"AZN",DateWindow(LocalDate.of(1900,1,1),start),AnalyticsPeriod.DAY)}.isFailure)
        val overflow=listOf(Entry("a",EntryKind.INCOME,"cash",Money(Long.MAX_VALUE,"AZN"),start,"salary"),Entry("b",EntryKind.INCOME,"cash",Money(1,"AZN"),start,"salary"))
        check(runCatching{AnalyticsMath.report(accounts,categories,overflow,"AZN",window,AnalyticsPeriod.MONTH)}.isFailure)
    }
}
