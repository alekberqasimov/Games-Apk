package com.finpocket.budget

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import java.math.BigDecimal
import java.time.LocalDate
import java.time.YearMonth
import java.util.Currency
import java.util.UUID

@Composable private fun PlannerPicker(label:String,selected:String,choices:List<Pair<String,String>>,onSelect:(String)->Unit) {
    var expanded by remember{mutableStateOf(false)}
    Text(label,style=MaterialTheme.typography.labelMedium,color=MaterialTheme.colorScheme.onSurfaceVariant)
    Box {
        OutlinedButton(onClick={expanded=true},modifier=Modifier.fillMaxWidth()){
            Text(choices.firstOrNull{it.first==selected}?.second?:stringResource(R.string.demo_choose))
        }
        DropdownMenu(expanded=expanded,onDismissRequest={expanded=false}) {
            choices.forEach{(id,title)->DropdownMenuItem(text={Text(title)},onClick={expanded=false;onSelect(id)})}
        }
    }
}
@Composable private fun PlannerAmount(value:String,onChange:(String)->Unit,label:String,tag:String) {
    OutlinedTextField(value,{onChange(it.take(18))},label={Text(label)},singleLine=true,
        keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Decimal),modifier=Modifier.fillMaxWidth().testTag(tag))
}
@Composable private fun PlannerProgress(value:Long,maximum:Long,color:Color) {
    val ratio=animatedFraction(if(maximum>0L)(value.toDouble()/maximum.toDouble()).toFloat()else 0f)
    Box(Modifier.fillMaxWidth().height(9.dp).background(MaterialTheme.colorScheme.surfaceVariant,RoundedCornerShape(8.dp))) {
        Box(Modifier.fillMaxWidth(ratio).fillMaxHeight().background(color,RoundedCornerShape(8.dp)))
    }
}
@Composable private fun Metric(label:String,value:String,modifier:Modifier=Modifier) {
    Column(modifier,verticalArrangement=Arrangement.spacedBy(3.dp)) {
        Text(label,style=MaterialTheme.typography.labelMedium,color=MaterialTheme.colorScheme.onSurfaceVariant)
        Text(value,style=MaterialTheme.typography.titleMedium,fontWeight=FontWeight.SemiBold)
    }
}
private fun rawMoney(m:Money)=BigDecimal.valueOf(m.minor,Currency.getInstance(m.currency).defaultFractionDigits).toPlainString()
private fun initialMoney(raw:String,currency:String):Money {
    val value=raw.trim()
    return if(value.isEmpty()||value.matches(Regex("0+([.,]0+)?"))) Money(0,currency) else DemoBook.parseAmount(value,currency)
}
private inline fun attempt(action:()->Unit,onError:()->Unit) {
    try{action()}catch(_:IllegalArgumentException){onError()}catch(_:ArithmeticException){onError()}catch(_:java.time.DateTimeException){onError()}
}
@Composable internal fun BudgetPlanner(book:DemoBook,planning:PlanningBook,persistent:Boolean,update:(PlanningCommand,(JournalWriteOutcome)->Unit)->Unit) {
    val today=LocalDate.now()
    var cycle by remember{mutableStateOf(BudgetCycle.MONTH)}
    var currency by remember{mutableStateOf("AZN")}
    var period by remember{mutableStateOf(YearMonth.from(today).toString())}
    var category by remember{mutableStateOf("")}
    var amount by remember{mutableStateOf("")}
    var editing by remember{mutableStateOf<BudgetLimit?>(null)}
    val actionState=remember{ConfirmedFinanceAction()}
    var error by remember{mutableStateOf(false)}
    fun change(action:()->PlanningCommand,after:()->Unit={}) {
        error=false
        actionState.run(action,update,after)
    }
    if(!BuildConfig.END_USER_UI) Text(stringResource(if(persistent)R.string.planner_persistent_notice else R.string.planner_notice),style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
    Text(stringResource(R.string.budget_policy),style=MaterialTheme.typography.bodySmall)
    Card(Modifier.fillMaxWidth(),colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surface)) {
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
            Text(stringResource(if(editing==null)R.string.budget_create else R.string.demo_edit),style=MaterialTheme.typography.titleLarge)
            if(editing==null) {
                Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                    listOf(BudgetCycle.MONTH to R.string.plan_month,BudgetCycle.YEAR to R.string.plan_year).forEach{(c,label)->
                        FilterChip(selected=cycle==c,onClick={cycle=c;period=if(c==BudgetCycle.MONTH)YearMonth.from(today).toString() else today.year.toString()},label={Text(stringResource(label))})
                    }
                }
                OutlinedTextField(period,{period=it.take(7)},label={Text(stringResource(if(cycle==BudgetCycle.MONTH)R.string.plan_period_month else R.string.plan_period_year))},singleLine=true,modifier=Modifier.fillMaxWidth())
                PlannerPicker(stringResource(R.string.plan_currency),currency,listOf("AZN","USD","EUR").map{it to it}){currency=it}
                val options=listOf("" to stringResource(R.string.budget_all_categories))+book.categories.filter{it.kind==EntryKind.EXPENSE&&!it.archived}.map{it.id to book.categoryLabel(it.id)}
                PlannerPicker(stringResource(R.string.demo_categories),category,options){category=it}
            }
            PlannerAmount(amount,{amount=it},stringResource(R.string.budget_limit)+" ("+currency+")","budget-amount")
            Button(onClick={
                change({
                    val ceiling=DemoBook.parseAmount(amount,currency)
                    val prior=editing
                    if(prior!=null)PlanningCommand.EditBudget(prior,ceiling)
                    else {
                        val start=if(cycle==BudgetCycle.MONTH)YearMonth.parse(period).atDay(1) else LocalDate.of(period.toInt(),1,1)
                        val scope=category.ifEmpty{null}
                        require(scope==null||book.categories.any{it.id==scope&&it.kind==EntryKind.EXPENSE&&!it.archived})
                        PlanningCommand.AddBudget(BudgetLimit(BudgetPeriod(cycle,start),ceiling,scope))
                    }
                }){editing=null;amount=""}
            },enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.fillMaxWidth().testTag("budget-save")){Text(stringResource(R.string.demo_save))}
            if(editing!=null)TextButton(onClick={editing=null;amount=""}){Text(stringResource(R.string.demo_cancel))}
        }
    }
    if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
    actionState.message?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
    if(planning.budgets.isEmpty())Text(stringResource(R.string.budget_no_limits))
    planning.budgets.sortedBy{it.period.start}.forEach{limit->
        val usage=runCatching{BudgetMath.evaluate(limit,book.accounts,book.categories,book.entries)}.getOrNull()
        ElevatedCard(Modifier.fillMaxWidth().testTag("budget-card")) {
            Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
                val label=limit.categoryId?.let{id->if(book.categories.any{it.id==id})book.categoryLabel(id)else stringResource(R.string.budget_unavailable)}?:stringResource(R.string.budget_all_categories)
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    CategoryBadge(limit.categoryId,36.dp)
                    Text(label,Modifier.weight(1f),style=MaterialTheme.typography.titleLarge,fontWeight=FontWeight.SemiBold)
                }
                Text((if(limit.period.cycle==BudgetCycle.MONTH)YearMonth.from(limit.period.start).toString()else limit.period.start.year.toString())+" · "+limit.ceiling.currency,style=MaterialTheme.typography.bodySmall)
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(12.dp)) {
                    Metric(stringResource(R.string.budget_limit),money(limit.ceiling),Modifier.weight(1f))
                    Metric(stringResource(R.string.budget_carry),money(limit.carryIn),Modifier.weight(1f))
                }
                if(usage!=null){
                    val tint=when(usage.band){BudgetBand.AT_100->MaterialTheme.colorScheme.error;BudgetBand.AT_90,BudgetBand.AT_75->MaterialTheme.colorScheme.tertiary;else->MaterialTheme.colorScheme.primary}
                    Text(money(usage.spent)+" / "+money(limit.available),style=MaterialTheme.typography.headlineSmall,modifier=Modifier.testTag("budget-usage"))
                    PlannerProgress(usage.spent.minor,limit.available.minor,tint)
                    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                        Text(usage.displayPercent.toPlainString()+"%",color=tint,fontWeight=FontWeight.SemiBold,modifier=Modifier.weight(1f))
                        Text(stringResource(when(usage.band){BudgetBand.BELOW_75->R.string.budget_on_track;BudgetBand.AT_75->R.string.budget_warning;BudgetBand.AT_90->R.string.budget_critical;BudgetBand.AT_100->if(usage.overspent)R.string.budget_overspent else R.string.budget_exhausted}),color=tint)
                    }
                    Metric(stringResource(R.string.plan_remaining),money(usage.remaining))
                    OutlinedButton(onClick={change({PlanningCommand.CopyBudget(limit,false,today)})},modifier=Modifier.fillMaxWidth(),enabled=limit.period.endExclusive.year<=2100){Text(stringResource(R.string.budget_copy))}
                    OutlinedButton(onClick={change({PlanningCommand.CopyBudget(limit,true,today)})},modifier=Modifier.fillMaxWidth(),enabled=today>=limit.period.endExclusive&&limit.period.endExclusive.year<=2100){Text(stringResource(R.string.budget_rollover))}
                }else Text(stringResource(R.string.budget_unavailable),color=MaterialTheme.colorScheme.error)
                Row {
                    TextButton(onClick={editing=limit;currency=limit.ceiling.currency;amount=rawMoney(limit.ceiling)}){Text(stringResource(R.string.demo_edit))}
                    TextButton(onClick={change({PlanningCommand.DeleteBudget(limit)}){if(editing==limit){editing=null;amount=""}}}){Text(stringResource(R.string.demo_delete))}
                }
            }
        }
    }
}
@Composable private fun frequencyLabel(frequency:SavingFrequency)=stringResource(when(frequency){
    SavingFrequency.DAILY->R.string.plan_daily
    SavingFrequency.WEEKLY->R.string.plan_weekly
    SavingFrequency.MONTHLY->R.string.plan_monthly
    SavingFrequency.CUSTOM_DAYS->R.string.plan_custom
})
@Composable private fun priorityLabel(priority:GoalPriority)=stringResource(when(priority){
    GoalPriority.LOW->R.string.plan_low
    GoalPriority.NORMAL->R.string.plan_normal
    GoalPriority.HIGH->R.string.plan_high
})
@Composable internal fun GoalPlanner(finance:FinanceSnapshot,persistent:Boolean,update:(PlanningCommand,(JournalWriteOutcome)->Unit)->Unit,linkedUpdate:(GoalWalletCommand,(JournalWriteOutcome)->Unit)->Unit) {
    val planning=finance.planner
    val journal=finance.journal
    val today=LocalDate.now()
    var linked by remember{mutableStateOf(true)}
    var name by remember{mutableStateOf("")}
    var target by remember{mutableStateOf("")}
    var initial by remember{mutableStateOf("")}
    var currency by remember{mutableStateOf("AZN")}
    var deadline by remember{mutableStateOf(today.plusMonths(3).toString())}
    var frequency by remember{mutableStateOf(SavingFrequency.MONTHLY)}
    var custom by remember{mutableStateOf("14")}
    var priority by remember{mutableStateOf(GoalPriority.NORMAL)}
    val actionState=remember{ConfirmedFinanceAction()}
    var error by remember{mutableStateOf(false)}
    fun change(action:()->PlanningCommand,after:()->Unit={}) {
        error=false
        actionState.run(action,update,after)
    }
    if(!BuildConfig.END_USER_UI) Text(stringResource(if(persistent)R.string.planner_persistent_notice else R.string.planner_notice),style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
    Text(stringResource(R.string.goal_link_notice),style=MaterialTheme.typography.bodySmall)
    Card(Modifier.fillMaxWidth(),colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surface)) {
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
            Text(stringResource(R.string.goal_create),style=MaterialTheme.typography.titleLarge)
            OutlinedTextField(name,{name=it.take(80)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("goal-name"))
            PlannerPicker(stringResource(R.string.plan_currency),currency,listOf("AZN","USD","EUR").map{it to it}){currency=it}
            PlannerAmount(target,{target=it},stringResource(R.string.goal_target),"goal-target")
            Row(verticalAlignment=Alignment.CenterVertically) {
                Checkbox(checked=linked,onCheckedChange={linked=it;initial=""},modifier=Modifier.testTag("goal-link-toggle"))
                Text(stringResource(R.string.goal_link_toggle))
            }
            if(linked)Text(stringResource(R.string.goal_link_zero),style=MaterialTheme.typography.bodySmall)
            else {
                Text(stringResource(R.string.goal_allocation_notice),style=MaterialTheme.typography.bodySmall)
                PlannerAmount(initial,{initial=it},stringResource(R.string.goal_initial),"goal-initial")
            }
            OutlinedTextField(deadline,{deadline=it.take(10)},label={Text(stringResource(R.string.goal_due))},singleLine=true,modifier=Modifier.fillMaxWidth())
            PlannerPicker(stringResource(R.string.goal_frequency),frequency.name,SavingFrequency.entries.map{it.name to frequencyLabel(it)}){frequency=SavingFrequency.valueOf(it)}
            if(frequency==SavingFrequency.CUSTOM_DAYS)OutlinedTextField(custom,{custom=it.take(3)},label={Text(stringResource(R.string.goal_custom_days))},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Number),singleLine=true,modifier=Modifier.fillMaxWidth())
            PlannerPicker(stringResource(R.string.goal_priority),priority.name,GoalPriority.entries.map{it.name to priorityLabel(it)}){priority=GoalPriority.valueOf(it)}
            Button(onClick={
                attempt({
                    val schedule=SavingSchedule(frequency,if(frequency==SavingFrequency.CUSTOM_DAYS)custom.toInt()else 1)
                    val goal=SavingGoal(UUID.randomUUID().toString(),name.trim(),DemoBook.parseAmount(target,currency),
                        if(linked)Money(0,currency)else initialMoney(initial,currency),today,LocalDate.parse(deadline),schedule,priority)
                    val done={name="";target="";initial="";Unit}
                    error=false
                    if(linked)actionState.run({GoalWalletCommand.Create(goal)},linkedUpdate,done)
                    else actionState.run({PlanningCommand.AddGoal(goal)},update,done)
                },{error=true})
            },enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.fillMaxWidth().testTag("goal-save")){Text(stringResource(R.string.demo_save))}
        }
    }
    if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
    actionState.message?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
    if(planning.goals.isEmpty())Text(stringResource(R.string.goal_no_goals))
    planning.goals.sortedWith(compareBy<SavingGoal>{it.mode==GoalMode.ARCHIVED}.thenByDescending{it.priority.ordinal}.thenBy{it.due}).forEach{goal->
        key(goal.id) {
            val movements=planning.movements.filter{it.goalId==goal.id}
            val progress=GoalMath.evaluate(goal,movements,maxOf(today,goal.start))
            var movementAmount by remember{mutableStateOf("")}
            val binding=finance.walletLinks.firstOrNull{it.goalId==goal.id}
            val wallets=journal.accounts.filter{it.currency==goal.target.currency && it.id !in finance.reserveIds}
            var selectedWallet by remember{mutableStateOf("")}
            val walletId=wallets.firstOrNull{it.id==selectedWallet}?.id?:wallets.firstOrNull()?.id.orEmpty()
            fun move(kind:SavingMovement) {
                attempt({
                    val amount=DemoBook.parseAmount(movementAmount,goal.target.currency)
                    val done={movementAmount="";Unit}
                    error=false
                    if(binding!=null)actionState.run({GoalWalletCommand.Move(goal.id,walletId,kind,amount,today)},linkedUpdate,done)
                    else actionState.run({PlanningCommand.RecordMovement(goal.id,kind,amount,today)},update,done)
                },{error=true})
            }
            ElevatedCard(Modifier.fillMaxWidth().testTag("goal-card")) {
                Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
                    Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                        CategoryKeyBadge("savings",48.dp)
                        Text(goal.name,Modifier.weight(1f),style=MaterialTheme.typography.titleLarge,fontWeight=FontWeight.SemiBold)
                    }
                    Text(stringResource(if(binding!=null)R.string.goal_linked else R.string.goal_standalone),style=MaterialTheme.typography.labelMedium)
                    val status=stringResource(when(progress.state){GoalState.ACTIVE->R.string.goal_active;GoalState.PAUSED->R.string.goal_paused;GoalState.COMPLETED->R.string.goal_completed;GoalState.OVERDUE->R.string.goal_overdue;GoalState.ARCHIVED->R.string.demo_archived})
                    Text(status+" · "+priorityLabel(goal.priority)+" · "+frequencyLabel(goal.schedule.frequency),color=if(progress.state==GoalState.OVERDUE)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)
                    Text(money(progress.saved)+" / "+money(goal.target),style=MaterialTheme.typography.headlineSmall,modifier=Modifier.testTag("goal-progress"))
                    PlannerProgress(progress.saved.minor,goal.target.minor,MaterialTheme.colorScheme.primary)
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(12.dp)) {
                        Metric(stringResource(R.string.plan_remaining),money(progress.remaining),Modifier.weight(1f))
                        Metric(stringResource(R.string.goal_due_short),goal.due.toString(),Modifier.weight(1f))
                    }
                    progress.requiredPerSlot?.let{Metric(stringResource(R.string.goal_per_slot),money(it))}
                    if(progress.slots>0)Text(stringResource(R.string.goal_slots,progress.slots))
                    progress.nextDate?.let{Text(stringResource(R.string.goal_next,it.toString()))}
                    if(goal.mode==GoalMode.ACTIVE) {
                        HorizontalDivider()
                        if(binding!=null) {
                            if(wallets.isEmpty())Text(stringResource(R.string.goal_no_wallet),color=MaterialTheme.colorScheme.error)
                            else PlannerPicker(stringResource(R.string.goal_source_wallet),walletId,wallets.map{it.id to (journal.accountLabel(it.id)+" · "+money(journal.ledger.balance(it.id)))}){selectedWallet=it}
                        }
                        PlannerAmount(movementAmount,{movementAmount=it},stringResource(R.string.demo_amount)+" ("+goal.target.currency+")","goal-movement")
                        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                            Button(onClick={move(SavingMovement.DEPOSIT)},enabled=!actionState.pending&&!actionState.reviewRequired&&(binding==null||walletId.isNotEmpty()),modifier=Modifier.weight(1f).testTag("goal-deposit")){Text(stringResource(R.string.goal_deposit))}
                            OutlinedButton(onClick={move(SavingMovement.WITHDRAWAL)},enabled=!actionState.pending&&!actionState.reviewRequired&&(binding==null||walletId.isNotEmpty()),modifier=Modifier.weight(1f).testTag("goal-withdraw")){Text(stringResource(R.string.goal_withdraw))}
                        }
                    }
                    if(movements.isNotEmpty()){
                        Text(stringResource(R.string.demo_audit),style=MaterialTheme.typography.titleSmall)
                        movements.sortedByDescending{it.sequence}.take(5).forEach{movement->
                            Text(movement.date.toString()+" · "+(if(movement.kind==SavingMovement.DEPOSIT)"+"else "−")+money(movement.amount),style=MaterialTheme.typography.bodySmall)
                        }
                    }
                    if(goal.mode!=GoalMode.ARCHIVED)Row {
                        TextButton(onClick={change({PlanningCommand.SetMode(goal.id,if(goal.mode==GoalMode.PAUSED)GoalMode.ACTIVE else GoalMode.PAUSED)})}){Text(stringResource(if(goal.mode==GoalMode.PAUSED)R.string.goal_resume else R.string.goal_pause))}
                        TextButton(onClick={change({PlanningCommand.SetMode(goal.id,GoalMode.ARCHIVED)})},enabled=binding==null||journal.ledger.balance(binding.accountId).minor==0L){Text(stringResource(R.string.demo_archive))}
                    }
                }
            }
        }
    }
}
