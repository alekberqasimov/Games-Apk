package com.finpocket.budget.domain

import java.time.LocalDate

object GoalMathContract {
    private val start = LocalDate.of(2026,12,1)
    private fun money(minor: Long, currency: String = "AZN") = Money(minor,currency)
    private fun goal(target: Long=100000, saved: Long=0, due: LocalDate=start.plusDays(30), schedule: SavingSchedule=SavingSchedule(SavingFrequency.DAILY)) =
        SavingGoal("g","Laptop",money(target),money(saved),start,due,schedule)
    private fun move(id:String, seq:Long, amount:Long, kind:SavingMovement=SavingMovement.DEPOSIT, date:LocalDate=start, goalId:String="g", currency:String="AZN") =
        GoalMovement(id,goalId,seq,date,kind,money(amount,currency))
    private fun rejects(block: () -> Unit) { check(runCatching(block).isFailure) }

    fun exactContribution() {
        val g=goal(target=10000,saved=1000,due=start.plusDays(6))
        val p=GoalMath.evaluate(g,emptyList(),start)
        check(p.slots==7 && p.requiredPerSlot==money(1286) && p.remaining==money(9000))
        check(p.nextDate==start)
        val last=GoalMath.evaluate(g,emptyList(),g.due)
        check(last.slots==1 && last.requiredPerSlot==money(9000))
        check(GoalMath.evaluate(g,emptyList(),g.due.plusDays(1)).state==GoalState.OVERDUE)
        check(GoalMath.evaluate(g,emptyList(),g.due.plusDays(1)).requiredPerSlot==null)
    }
    fun cadence() {
        val g=goal(due=start.plusDays(10),schedule=SavingSchedule(SavingFrequency.WEEKLY))
        check(GoalMath.remainingSlots(g,start)==(3 to start)) // 1, 8, 11 Dec
        check(GoalMath.remainingSlots(g,start.plusDays(2))==(2 to start.plusDays(7)))
        val custom=g.copy(schedule=SavingSchedule(SavingFrequency.CUSTOM_DAYS,3))
        check(GoalMath.remainingSlots(custom,start)==(5 to start))
        val jan=LocalDate.of(2028,1,31)
        val monthly=goal().copy(start=jan,due=LocalDate.of(2028,4,15),schedule=SavingSchedule(SavingFrequency.MONTHLY))
        check(monthly.schedule.dateAt(jan,1)==LocalDate.of(2028,2,29))
        check(monthly.schedule.dateAt(jan,2)==LocalDate.of(2028,3,31))
        check(GoalMath.remainingSlots(monthly,LocalDate.of(2028,2,1))==(3 to LocalDate.of(2028,2,29)))
    }
    fun movementsAndHistoricalView() {
        val g=goal(saved=1000)
        val entries=listOf(move("b",2,500,SavingMovement.WITHDRAWAL),move("a",1,4000),move("c",3,2000,date=start.plusDays(4)))
        val before=GoalMath.evaluate(g,entries,start)
        check(before.saved==money(4500) && before.remaining==money(95500))
        val after=GoalMath.evaluate(g,entries,start.plusDays(4))
        check(after.saved==money(6500))
        rejects { GoalMath.evaluate(g,listOf(move("bad",1,1001,SavingMovement.WITHDRAWAL)),start) }
    }
    fun lifecycle() {
        val g=goal(target=1000)
        val complete=listOf(move("deposit",1,1500))
        val p=GoalMath.evaluate(g,complete,start)
        check(p.state==GoalState.COMPLETED && p.remaining.minor==0L && p.requiredPerSlot==money(0))
        val reopened=GoalMath.evaluate(g,complete+move("withdraw",2,700,SavingMovement.WITHDRAWAL),start)
        check(reopened.state==GoalState.ACTIVE && reopened.remaining==money(200))
        check(GoalMath.evaluate(g.copy(mode=GoalMode.PAUSED),emptyList(),start).state==GoalState.PAUSED)
        check(GoalMath.evaluate(g.copy(mode=GoalMode.ARCHIVED),complete,start).state==GoalState.ARCHIVED)
        check(GoalMath.evaluate(g.copy(mode=GoalMode.PAUSED),emptyList(),start).requiredPerSlot==null)
    }
    fun validationAndOverflow() {
        val g=goal()
        rejects { goal(target=0) }
        rejects { goal(due=start.minusDays(1)) }
        rejects { SavingSchedule(SavingFrequency.CUSTOM_DAYS,0) }
        rejects { GoalMath.evaluate(g,listOf(move("a",1,1,goalId="other")),start) }
        rejects { GoalMath.evaluate(g,listOf(move("a",1,1,currency="USD")),start) }
        rejects { GoalMath.evaluate(g,listOf(move("a",1,1),move("a",2,1)),start) }
        rejects { GoalMath.evaluate(g,listOf(move("a",1,1),move("b",1,1)),start) }
        rejects { GoalMath.evaluate(g,listOf(move("a",1,1,date=start.minusDays(1))),start) }
        rejects { GoalMath.evaluate(goal(saved=Long.MAX_VALUE),listOf(move("a",1,1)),start) }
    }
    fun fullRangeAndMultipleGoals() {
        val g=goal().copy(start=LocalDate.of(1900,1,1),due=LocalDate.of(2100,12,31))
        val p=GoalMath.evaluate(g,emptyList(),g.start)
        check(p.slots==java.time.temporal.ChronoUnit.DAYS.between(g.start,g.due).toInt()+1)
        val a=GoalMath.evaluate(goal(),listOf(move("a",1,500)),start)
        val b=GoalMath.evaluate(goal().copy(id="g2"),listOf(move("b",1,100,goalId="g2")),start)
        check(a.saved==money(500) && b.saved==money(100))
    }
}
