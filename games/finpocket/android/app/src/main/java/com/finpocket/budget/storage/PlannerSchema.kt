package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.*
import java.time.LocalDate

/** A non-null scopeKey makes even all-expenses budgets unique in SQLite. */
@Entity(tableName="budgets",primaryKeys=["cycle","startDay","currency","scopeKey"],
    foreignKeys=[ForeignKey(entity=StoredCategory::class,parentColumns=["id"],childColumns=["categoryId"],onDelete=ForeignKey.RESTRICT)],
    indices=[Index("categoryId")])
internal data class StoredBudget(val cycle:String,val startDay:Long,val currency:String,val scopeKey:String,
    val categoryId:String?,val ceilingMinor:Long,val carryMinor:Long) {
    fun domain():BudgetLimit {
        check(scopeKey==categoryId.orEmpty())
        return BudgetLimit(BudgetPeriod(BudgetCycle.valueOf(cycle),LocalDate.ofEpochDay(startDay)),
            Money(ceilingMinor,currency),categoryId,Money(carryMinor,currency))
    }
    companion object {
        fun from(b:BudgetLimit)=StoredBudget(b.period.cycle.name,b.period.start.toEpochDay(),b.ceiling.currency,
            b.categoryId.orEmpty(),b.categoryId,b.ceiling.minor,b.carryIn.minor)
    }
    fun identity()=listOf(cycle,startDay.toString(),currency,scopeKey)
}

@Entity(tableName="saving_goals",indices=[Index(value=["id","currency"],unique=true)])
internal data class StoredGoal(@PrimaryKey val id:String,val name:String,val currency:String,val targetMinor:Long,
    val initialMinor:Long,val startDay:Long,val dueDay:Long,val frequency:String,val customDays:Int,val priority:String,val mode:String) {
    fun domain()=SavingGoal(id,name,Money(targetMinor,currency),Money(initialMinor,currency),LocalDate.ofEpochDay(startDay),
        LocalDate.ofEpochDay(dueDay),SavingSchedule(SavingFrequency.valueOf(frequency),customDays),GoalPriority.valueOf(priority),GoalMode.valueOf(mode))
    companion object {
        fun from(g:SavingGoal)=StoredGoal(g.id,g.name,g.target.currency,g.target.minor,g.initialSaved.minor,
            g.start.toEpochDay(),g.due.toEpochDay(),g.schedule.frequency.name,g.schedule.customDays,g.priority.name,g.mode.name)
    }
}

@Entity(tableName="goal_movements",foreignKeys=[ForeignKey(entity=StoredGoal::class,parentColumns=["id","currency"],
    childColumns=["goalId","currency"],onDelete=ForeignKey.RESTRICT)],
    indices=[Index(value=["goalId","currency"]),Index(value=["sequence"],unique=true)])
internal data class StoredGoalMovement(@PrimaryKey val id:String,val goalId:String,val currency:String,val sequence:Long,
    val epochDay:Long,val kind:String,val amountMinor:Long) {
    fun domain()=GoalMovement(id,goalId,sequence,LocalDate.ofEpochDay(epochDay),SavingMovement.valueOf(kind),Money(amountMinor,currency))
    companion object {
        fun from(m:GoalMovement)=StoredGoalMovement(m.id,m.goalId,m.amount.currency,m.sequence,m.date.toEpochDay(),m.kind.name,m.amount.minor)
    }
}

@Dao
internal interface PlannerDao {
    @Query("SELECT * FROM budgets ORDER BY cycle,startDay,currency,scopeKey") fun budgets():List<StoredBudget>
    @Query("SELECT * FROM saving_goals ORDER BY id") fun goals():List<StoredGoal>
    @Query("SELECT * FROM goal_movements ORDER BY sequence") fun movements():List<StoredGoalMovement>
    @Insert fun insertBudget(row:StoredBudget)
    @Update fun updateBudget(row:StoredBudget):Int
    @Delete fun deleteBudget(row:StoredBudget):Int
    @Insert fun insertGoal(row:StoredGoal)
    @Update fun updateGoal(row:StoredGoal):Int
    @Insert fun insertMovement(row:StoredGoalMovement)
}
