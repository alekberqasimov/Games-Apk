package com.finpocket.budget

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.runtime.saveable.rememberSaveable
import com.finpocket.budget.domain.*
import java.time.LocalDate
import java.time.YearMonth

@Composable private fun modeTitle(mode:InterfaceMode)=stringResource(when(mode){
    InterfaceMode.EMERALD->R.string.fp_mode_emerald
    InterfaceMode.INTELLIGENCE->R.string.fp_mode_intelligence
    InterfaceMode.LIFESTYLE->R.string.fp_mode_lifestyle
    InterfaceMode.MINIMAL->R.string.fp_mode_minimal
})
@Composable private fun modeDescription(mode:InterfaceMode)=stringResource(when(mode){
    InterfaceMode.EMERALD->R.string.fp_mode_emerald_desc
    InterfaceMode.INTELLIGENCE->R.string.fp_mode_intelligence_desc
    InterfaceMode.LIFESTYLE->R.string.fp_mode_lifestyle_desc
    InterfaceMode.MINIMAL->R.string.fp_mode_minimal_desc
})
@Composable internal fun InterfaceModeSettings(current:InterfaceMode,onSelect:(InterfaceMode)->Unit){
    Text(stringResource(R.string.fp_mode_title),style=MaterialTheme.typography.titleLarge)
    Text(stringResource(R.string.fp_mode_notice),style=MaterialTheme.typography.bodySmall)
    InterfaceMode.entries.forEach{mode->
        val selected=mode==current
        OutlinedCard(Modifier.fillMaxWidth()){
            Row(Modifier.fillMaxWidth().testTag("layout-mode-${mode.key}").selectable(selected=selected,role=Role.RadioButton,onClick={onSelect(mode)})
                .padding(12.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                RadioButton(selected=selected,onClick=null)
                Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(3.dp)){
                    Text(modeTitle(mode),style=MaterialTheme.typography.titleMedium)
                    Text(modeDescription(mode),style=MaterialTheme.typography.bodySmall)
                }
            }
        }
    }
}

@Composable internal fun AdaptiveFinanceHome(snapshot:CalendarSnapshot,mode:InterfaceMode,
    onQuick:(EntryKind)->Unit,onJournal:()->Unit,onBudget:()->Unit,onGoals:()->Unit,
    onReports:()->Unit,onCalendar:()->Unit,onSample:(()->Unit)?){
    val book=snapshot.finance.journal
    val planner=snapshot.finance.planner
    val day=LocalDate.now()
    val month=YearMonth.from(day)
    val currencies=remember(book){book.accounts.map{it.currency}.distinct().sorted()}
    var preferred by rememberSaveable{mutableStateOf("AZN")}
    val currency=preferred.takeIf{it in currencies} ?: currencies.firstOrNull() ?: "AZN"
    val ledger=book.ledger
    val total=remember(book,currency){book.accounts.filter{it.currency==currency}.fold(Money(0,currency)){a,w->a+ledger.balance(w.id)}}
    val totals=remember(book,currency,month){ledger.totals(currency,month.atDay(1),month.plusMonths(1).atDay(1))}
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(if(mode==InterfaceMode.MINIMAL)8.dp else 14.dp)){
        if(currencies.size>1) Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
            currencies.forEach{c->FilterChip(selected=currency==c,onClick={preferred=c},label={Text(c)})}
        }
        when(mode){
            InterfaceMode.INTELLIGENCE->{
                // Report-first workflow: three exact metrics, category breakdown, then shortcuts.
                Text(stringResource(R.string.fp_mode_month,month.toString()),style=MaterialTheme.typography.titleMedium)
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    ModeMetric(stringResource(R.string.demo_income),money(totals.income),Modifier.weight(1f))
                    ModeMetric(stringResource(R.string.demo_expense),money(totals.expenses),Modifier.weight(1f))
                }
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    ModeMetric(stringResource(R.string.fp_cal_net),money(totals.net),Modifier.weight(1f))
                    ModeMetric(stringResource(R.string.balance),money(total),Modifier.weight(1f))
                }
                val breakdown=remember(book,currency,month){book.entries.filter{it.amount.currency==currency && (it.kind==EntryKind.EXPENSE||it.kind==EntryKind.REFUND) && YearMonth.from(it.date)==month}
                    .groupBy{it.categoryId.orEmpty()}.map{(id,rows)->id to rows.fold(Money(0,currency)){a,e->if(e.kind==EntryKind.REFUND)a-e.amount else a+e.amount}}.sortedByDescending{it.second.minor}}
                ElevatedCard(Modifier.fillMaxWidth()){
                    Column(Modifier.padding(14.dp),verticalArrangement=Arrangement.spacedBy(9.dp)){
                        Text(stringResource(R.string.fp_cal_categories),style=MaterialTheme.typography.titleMedium)
                        if(breakdown.isEmpty())Text(stringResource(R.string.demo_no_entries))
                        breakdown.take(5).forEach{(id,value)->
                            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                                CategoryBadge(id,32.dp)
                                Text(book.categoryLabel(id),Modifier.weight(1f));Text(money(value))
                            }
                            val fraction=if(totals.expenses.minor<=0L)0f else (value.minor.toDouble()/totals.expenses.minor.toDouble()).toFloat().coerceIn(0f,1f)
                            LinearProgressIndicator(progress={fraction},modifier=Modifier.fillMaxWidth())
                        }
                    }
                }
                Button(onClick=onReports,modifier=Modifier.fillMaxWidth().testTag("layout-reports")){Text(stringResource(R.string.fp_cal_analysis))}
                ModeShortcuts(onBudget,onGoals,onCalendar)
                QuickActions(onQuick)
                RecentList(book,currency,onJournal,3)
            }
            InterfaceMode.LIFESTYLE->{
                // Planning-first workflow: current budgets, goals and upcoming obligations.
                Text(stringResource(R.string.fp_mode_plan_overview),style=MaterialTheme.typography.titleLarge)
                val currentLimits=remember(planner,currency,day){planner.budgets.filter{it.ceiling.currency==currency && it.period.contains(day)}}
                val activeGoals=remember(planner,currency){planner.goals.filter{it.target.currency==currency && it.mode!=GoalMode.ARCHIVED}}
                OutlinedCard(onClick=onBudget,modifier=Modifier.fillMaxWidth().testTag("home-budget")){
                    Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
                        Text(stringResource(R.string.budget),style=MaterialTheme.typography.titleMedium)
                        if(currentLimits.isEmpty())Text(stringResource(R.string.budget_no_limits))
                        currentLimits.take(3).forEach{limit->
                            val usage=remember(limit,book){runCatching{BudgetMath.evaluate(limit,book.accounts,book.categories,book.entries)}.getOrNull()}
                            Text(limit.categoryId?.let{book.categoryLabel(it)}?:stringResource(R.string.budget_all_categories),style=MaterialTheme.typography.bodyMedium)
                            if(usage!=null){
                                Text("${money(usage.spent)} / ${money(limit.available)}")
                                val fraction=(usage.spent.minor.toDouble()/limit.available.minor.toDouble()).toFloat().coerceIn(0f,1f)
                                LinearProgressIndicator(progress={fraction},modifier=Modifier.fillMaxWidth(),color=if(usage.overspent)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)
                            }else Text(stringResource(R.string.budget_unavailable))
                        }
                    }
                }
                OutlinedCard(onClick=onGoals,modifier=Modifier.fillMaxWidth().testTag("layout-goals")){
                    Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
                        Text(stringResource(R.string.goals),style=MaterialTheme.typography.titleMedium)
                        if(activeGoals.isEmpty())Text(stringResource(R.string.goal_no_goals))
                        activeGoals.take(3).forEach{goal->
                            val p=remember(goal,planner,day){runCatching{GoalMath.evaluate(goal,planner.movements,day)}.getOrNull()}
                            Text(goal.name,style=MaterialTheme.typography.bodyMedium)
                            if(p!=null){
                                Text("${money(p.saved)} / ${money(goal.target)}")
                                val fraction=(p.saved.minor.toDouble()/goal.target.minor.toDouble()).toFloat().coerceIn(0f,1f)
                                LinearProgressIndicator(progress={fraction},modifier=Modifier.fillMaxWidth())
                            }
                        }
                    }
                }
                val horizon=analyticsWindow(day,AnalyticsPeriod.MONTH)
                // These three states are displayed identically; their union does not change as time passes.
                val upcoming=remember(snapshot,horizon,currency){runCatching{snapshot.review(horizon,java.time.Instant.now()).filter{it.occurrence.entry.amount.currency==currency && it.occurrence.state in setOf(OccurrenceState.DUE,OccurrenceState.UPCOMING,OccurrenceState.CONFLICT)}}.getOrNull()}
                OutlinedCard(onClick=onCalendar,modifier=Modifier.fillMaxWidth().testTag("home-calendar")){
                    Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(5.dp)){
                        Text(stringResource(R.string.fp_cal_calendar),style=MaterialTheme.typography.titleMedium)
                        if(upcoming==null)Text(stringResource(R.string.fp_cal_unavailable))
                        else {
                            Text(stringResource(R.string.fp_mode_planned,upcoming.size))
                            upcoming.take(3).forEach{r->Text("${r.occurrence.date} · ${money(r.occurrence.entry.amount)}",style=MaterialTheme.typography.bodySmall)}
                        }
                    }
                }
                ModeMetric(stringResource(R.string.balance),money(total),Modifier.fillMaxWidth())
                QuickActions(onQuick)
                OutlinedButton(onClick=onReports,modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_cal_analysis))}
            }
            InterfaceMode.MINIMAL->{
                // Entry-first workflow: large actions, flat rows, no dashboard chart.
                Button(onClick={onQuick(EntryKind.EXPENSE)},modifier=Modifier.fillMaxWidth().heightIn(min=52.dp).testTag("layout-add-expense")){Text("+  "+stringResource(R.string.demo_expense))}
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    OutlinedButton(onClick={onQuick(EntryKind.INCOME)},modifier=Modifier.weight(1f)){Text(stringResource(R.string.demo_income))}
                    OutlinedButton(onClick={onQuick(EntryKind.TRANSFER)},modifier=Modifier.weight(1f)){Text(stringResource(R.string.demo_transfer))}
                }
                Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
                    Text(stringResource(R.string.balance),Modifier.weight(1f),style=MaterialTheme.typography.bodyMedium)
                    Text(money(total),style=MaterialTheme.typography.titleLarge,fontWeight=FontWeight.SemiBold)
                }
                HorizontalDivider()
                RecentList(book,currency,onJournal,10)
                ModeShortcuts(onBudget,onGoals,onCalendar)
                TextButton(onClick=onReports,modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_cal_analysis))}
            }
            else->error("Emerald uses the standard dashboard")
        }
        if(onSample!=null && book.entries.isEmpty())OutlinedButton(onClick=onSample,modifier=Modifier.fillMaxWidth().testTag("sample-load")){Text(stringResource(R.string.dashboard_sample))}
    }
}
@Composable private fun ModeMetric(label:String,value:String,modifier:Modifier){
    ElevatedCard(modifier){
        Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
            Text(label,style=MaterialTheme.typography.labelMedium)
            Text(value,style=MaterialTheme.typography.titleMedium,fontWeight=FontWeight.SemiBold)
        }
    }
}
@Composable private fun QuickActions(onQuick:(EntryKind)->Unit){
    Button(onClick={onQuick(EntryKind.EXPENSE)},modifier=Modifier.fillMaxWidth().testTag("layout-add-expense")){Text("+  "+stringResource(R.string.demo_expense))}
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
        OutlinedButton(onClick={onQuick(EntryKind.INCOME)},modifier=Modifier.weight(1f)){Text(stringResource(R.string.demo_income))}
        OutlinedButton(onClick={onQuick(EntryKind.TRANSFER)},modifier=Modifier.weight(1f)){Text(stringResource(R.string.demo_transfer))}
    }
}
@Composable private fun ModeShortcuts(onBudget:()->Unit,onGoals:()->Unit,onCalendar:()->Unit){
    OutlinedButton(onClick=onBudget,modifier=Modifier.fillMaxWidth().testTag("home-budget")){Text(stringResource(R.string.budget))}
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
        OutlinedButton(onClick=onGoals,modifier=Modifier.weight(1f)){Text(stringResource(R.string.goals))}
        OutlinedButton(onClick=onCalendar,modifier=Modifier.weight(1f).testTag("home-calendar")){Text(stringResource(R.string.fp_cal_calendar))}
    }
}
@Composable private fun RecentList(book:DemoBook,currency:String,onJournal:()->Unit,limit:Int){
    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
        Text(stringResource(R.string.dashboard_recent),Modifier.weight(1f),style=MaterialTheme.typography.titleMedium)
        TextButton(onClick=onJournal){Text(stringResource(R.string.dashboard_all))}
    }
    val recent=remember(book,currency,limit){book.entries.filter{it.amount.currency==currency}.sortedByDescending{it.date}.take(limit)}
    if(recent.isEmpty())Text(stringResource(R.string.demo_no_entries))
    recent.forEach{e->
        Row(Modifier.fillMaxWidth().padding(vertical=7.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
            CategoryBadge(e.categoryId,36.dp)
            Column(Modifier.weight(1f)){
                Text(e.categoryId?.let{book.categoryLabel(it)}?:kindLabel(e.kind),style=MaterialTheme.typography.bodyMedium)
                Text("${book.accountLabel(e.accountId)} · ${e.date}",style=MaterialTheme.typography.labelSmall)
            }
            val prefix=when(e.kind){EntryKind.INCOME,EntryKind.REFUND->"+";EntryKind.EXPENSE->"−";EntryKind.TRANSFER->""}
            Text(prefix+money(e.amount),style=MaterialTheme.typography.bodyMedium,color=if(e.kind==EntryKind.EXPENSE)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface)
        }
        HorizontalDivider()
    }
}
