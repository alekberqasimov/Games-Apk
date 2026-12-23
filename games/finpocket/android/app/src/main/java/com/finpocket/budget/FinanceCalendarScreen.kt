package com.finpocket.budget

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import java.time.*
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.UUID
import kotlinx.coroutines.delay

/** Synthetic preview. No operating-system alarms, bank transfers or automatic journal posts. */
@Composable internal fun FinanceCalendarScreen(snapshot:CalendarSnapshot,mode:Int,onMode:(Int)->Unit,
    anchor:LocalDate,onAnchor:(LocalDate)->Unit,submit:(CalendarCommand,(JournalWriteOutcome)->Unit)->Unit) {
    var now by remember { mutableStateOf(Instant.now()) }
    val actionState=remember{ConfirmedFinanceAction()}
    LaunchedEffect(Unit) { while(true) { delay(60_000); now=Instant.now() } }
    val change:(CalendarCommand,()->Unit)->Unit={cmd,done->
        actionState.run({cmd},submit,done)
    }
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(4.dp)) {
        listOf(R.string.fp_cal_calendar,R.string.fp_cal_analysis,R.string.fp_cal_schedules).forEachIndexed { i,label->
            FilterChip(selected=mode==i,onClick={actionState.clear();onMode(i)},label={Text(stringResource(label),style=MaterialTheme.typography.labelSmall)},modifier=Modifier.weight(1f).testTag(listOf("cal-calendar-tab","cal-analytics-tab","cal-schedules-tab")[i]))
        }
    }
    OutlinedButton(onClick={actionState.clear();onMode(3)},modifier=Modifier.fillMaxWidth().testTag("cal-subscriptions")){Text(stringResource(R.string.fp_subscriptions))}
    actionState.message?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error,modifier=Modifier.testTag("cal-error"))}
    when(mode) {
        0->CalendarMonth(snapshot,anchor,onAnchor,now,change,actionState)
        1->CalendarAnalytics(snapshot,anchor,onAnchor,now)
        2->ScheduleList(snapshot,anchor,change,actionState)
        else->ScheduleList(snapshot,anchor,change,actionState,subscriptions=true,now=now)
    }
}

@Composable private fun CalPicker(label:String,selected:String,items:List<Pair<String,String>>,onPick:(String)->Unit,tag:String="") {
    var open by remember { mutableStateOf(false) }
    Text(label,style=MaterialTheme.typography.labelMedium)
    Box {
        OutlinedButton(onClick={open=true},enabled=items.isNotEmpty(),modifier=Modifier.fillMaxWidth().testTag(tag)) {
            Text(items.firstOrNull{it.first==selected}?.second ?: stringResource(R.string.demo_choose))
        }
        DropdownMenu(expanded=open,onDismissRequest={open=false}) {
            items.forEach{(value,title)->DropdownMenuItem(text={Text(title)},onClick={open=false;onPick(value)})}
        }
    }
}

@Composable private fun PeriodNav(title:String,previous:()->Unit,next:()->Unit,today:()->Unit) {
    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
        OutlinedButton(onClick=previous,modifier=Modifier.testTag("cal-prev")) { Text("‹",style=MaterialTheme.typography.titleLarge) }
        Text(title,Modifier.weight(1f).padding(horizontal=4.dp),textAlign=TextAlign.Center,style=MaterialTheme.typography.titleMedium)
        OutlinedButton(onClick=next,modifier=Modifier.testTag("cal-next")) { Text("›",style=MaterialTheme.typography.titleLarge) }
    }
    TextButton(onClick=today,modifier=Modifier.testTag("cal-today")) { Text(stringResource(R.string.fp_cal_today)) }
}

@Composable private fun CalendarMonth(snapshot:CalendarSnapshot,anchor:LocalDate,onAnchor:(LocalDate)->Unit,now:Instant,change:(CalendarCommand,()->Unit)->Unit,actionState:ConfirmedFinanceAction) {
    val month=YearMonth.from(anchor)
    val locale=LocalConfiguration.current.locales[0]
    val window=analyticsWindow(anchor,AnalyticsPeriod.MONTH)
    val reviews=remember(snapshot,window,now){runCatching{snapshot.review(window,now)}.getOrNull()}
    PeriodNav(month.format(DateTimeFormatter.ofPattern("LLLL yyyy",locale)),
        {onAnchor(moveAnalyticsAnchor(anchor,AnalyticsPeriod.MONTH,-1))},
        {onAnchor(moveAnalyticsAnchor(anchor,AnalyticsPeriod.MONTH,1))},{onAnchor(boundedFinanceDay(LocalDate.now()))})
    if(reviews==null) { Text(stringResource(R.string.fp_cal_unavailable));return }
    val byDay=reviews.groupBy{it.occurrence.date}
    val due=reviews.count{it.occurrence.state==OccurrenceState.DUE}
    val conflicts=reviews.count{it.occurrence.state==OccurrenceState.CONFLICT}
    Text(stringResource(R.string.fp_cal_month_signal,due,conflicts),style=MaterialTheme.typography.bodyMedium)
    Text(stringResource(R.string.fp_cal_reminder_notice),style=MaterialTheme.typography.bodySmall)
    Row(Modifier.fillMaxWidth()) {
        DayOfWeek.values().forEach{d->Text(d.getDisplayName(TextStyle.SHORT,locale),Modifier.weight(1f),textAlign=TextAlign.Center,style=MaterialTheme.typography.labelSmall)}
    }
    val offset=month.atDay(1).dayOfWeek.value-1
    repeat((offset+month.lengthOfMonth()+6)/7){week->
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(2.dp)) {
            repeat(7){col->
                val n=week*7+col-offset+1
                if(n !in 1..month.lengthOfMonth()) Spacer(Modifier.weight(1f))
                else {
                    val day=month.atDay(n)
                    val entries=byDay[day].orEmpty()
                    Surface(onClick={onAnchor(day)},modifier=Modifier.weight(1f).heightIn(min=48.dp).testTag("cal-day-$day"),
                        shape=MaterialTheme.shapes.small,color=if(day==anchor)MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant) {
                        Column(Modifier.padding(vertical=4.dp),horizontalAlignment=Alignment.CenterHorizontally) {
                            Text(n.toString(),style=MaterialTheme.typography.bodyMedium)
                            if(entries.isNotEmpty()) Text(entries.size.toString(),style=MaterialTheme.typography.labelSmall,
                                color=if(entries.any{it.occurrence.state==OccurrenceState.CONFLICT})MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)
                        }
                    }
                }
            }
        }
    }
    Text(anchor.toString(),style=MaterialTheme.typography.titleLarge)
    val selected=byDay[anchor].orEmpty()
    if(selected.isEmpty()) Text(stringResource(R.string.fp_cal_no_day))
    selected.forEach{review->
        key(review.occurrence.entry.id) {
            val payment=snapshot.payments.first{it.id==review.occurrence.paymentId}
            OccurrenceCard(snapshot,payment,review,now,change,actionState)
        }
    }
}

@Composable private fun stateLabel(state:OccurrenceState):String=stringResource(when(state) {
    OccurrenceState.UPCOMING->R.string.fp_cal_upcoming
    OccurrenceState.DUE->R.string.fp_cal_due
    OccurrenceState.POSTED->R.string.fp_cal_posted
    OccurrenceState.CONFLICT->R.string.fp_cal_conflict
    OccurrenceState.REMOVED->R.string.fp_cal_skipped
    OccurrenceState.BLOCKED->R.string.fp_cal_blocked
})
@Composable private fun recurrenceLabel(value:Recurrence):String=stringResource(when(value){
    Recurrence.ONCE->R.string.fp_cal_once
    Recurrence.DAILY->R.string.fp_cal_daily
    Recurrence.WEEKLY->R.string.fp_cal_weekly
    Recurrence.MONTHLY->R.string.fp_cal_monthly
    Recurrence.YEARLY->R.string.fp_cal_yearly
})
@Composable private fun periodLabel(value:AnalyticsPeriod):String=stringResource(when(value){
    AnalyticsPeriod.DAY->R.string.fp_cal_daily
    AnalyticsPeriod.WEEK->R.string.fp_cal_weekly
    AnalyticsPeriod.MONTH->R.string.fp_cal_monthly
    AnalyticsPeriod.YEAR->R.string.fp_cal_yearly
})

@Composable private fun OccurrenceCard(snapshot:CalendarSnapshot,payment:ScheduledPayment,review:CalendarReview,now:Instant,change:(CalendarCommand,()->Unit)->Unit,actionState:ConfirmedFinanceAction) {
    val occ=review.occurrence
    val book=snapshot.finance.journal
    var dialog by remember { mutableStateOf("") }
    var matchId by remember { mutableStateOf("") }
    val values=remember { mutableStateMapOf<String,String>() }
    val fields=book.fields.filter{it.categoryId==payment.categoryId && !it.archived}
    val finished=occ.state in setOf(OccurrenceState.POSTED,OccurrenceState.REMOVED)
    val canPost=occ.due<=now && (occ.state==OccurrenceState.DUE || (occ.state==OccurrenceState.CONFLICT && review.possibleMatches.isNotEmpty()))
    val canSkip=!finished && book.entries.none{it.id==occ.entry.id}
    ElevatedCard(Modifier.fillMaxWidth().testTag("cal-occ-${payment.id}")) {
        Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(5.dp)) {
            Text(payment.label,style=MaterialTheme.typography.titleMedium)
            Text("${kindLabel(payment.kind)} · ${money(payment.amount)}")
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                CategoryBadge(payment.categoryId,34.dp)
                Text("${book.accountLabel(payment.accountId)} · ${book.categoryLabel(payment.categoryId)}",Modifier.weight(1f))
            }
            Text("${occ.date} · ${payment.time} · ${payment.zone.id}",style=MaterialTheme.typography.bodySmall)
            Text(stateLabel(occ.state),modifier=Modifier.testTag("cal-state-${payment.id}"),color=if(occ.state==OccurrenceState.CONFLICT || occ.state==OccurrenceState.BLOCKED) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)
            if(canPost) Button(onClick={dialog="post"},modifier=Modifier.fillMaxWidth().testTag("cal-post-${payment.id}")) {
                Text(stringResource(if(occ.state==OccurrenceState.CONFLICT)R.string.fp_cal_separate else R.string.fp_cal_record))
            }
            if(occ.due<=now && occ.state==OccurrenceState.CONFLICT) {
                review.possibleMatches.forEach{entry->
                    OutlinedButton(onClick={matchId=entry.id;dialog="match"},modifier=Modifier.fillMaxWidth().testTag("cal-match-${payment.id}-${entry.id}")) {
                        Text(stringResource(R.string.fp_cal_match_ref,entry.id.takeLast(8)))
                    }
                }
            }
            if(canSkip) TextButton(onClick={dialog="skip"},modifier=Modifier.testTag("cal-skip-${payment.id}")) {Text(stringResource(R.string.fp_cal_skip))}
        }
    }
    if(dialog!="") AlertDialog(onDismissRequest={if(!actionState.pending)dialog=""},properties=androidx.compose.ui.window.DialogProperties(dismissOnBackPress=!actionState.pending,dismissOnClickOutside=!actionState.pending),title={Text(stringResource(when(dialog){
        "post"->if(occ.state==OccurrenceState.CONFLICT)R.string.fp_cal_separate else R.string.fp_cal_record
        "match"->R.string.fp_cal_match
        else->R.string.fp_cal_skip
    }))},text={
        Column(Modifier.heightIn(max=360.dp).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(6.dp)){
            actionState.message?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
            Text("${payment.label} · ${money(payment.amount)} · ${occ.date}")
            Text(stringResource(when(dialog){
                "post"->if(occ.state==OccurrenceState.CONFLICT)R.string.fp_cal_separate_notice else R.string.fp_cal_post_notice
                "match"->R.string.fp_cal_match_notice
                else->R.string.fp_cal_skip_notice
            }))
            if(dialog=="match") {
                Text(stringResource(R.string.fp_cal_match_ref,matchId.takeLast(8)))
                book.values[matchId].orEmpty().forEach{(id,value)->book.fields.firstOrNull{it.id==id}?.let{Text("${it.label}: $value")}}
            }
            if(dialog=="post") fields.forEach{field->
                val label=if(field.required)"${field.label} · ${stringResource(R.string.demo_required)}" else field.label
                when(field.type){
                    FieldType.BOOLEAN->CalPicker(label,values[field.id].orEmpty(),listOf("" to stringResource(R.string.demo_choose),"true" to stringResource(R.string.fp_cal_yes),"false" to stringResource(R.string.fp_cal_no)),{values[field.id]=it})
                    FieldType.SELECT->CalPicker(label,values[field.id].orEmpty(),listOf("" to stringResource(R.string.demo_choose))+field.options.map{it to it},{values[field.id]=it})
                    else->OutlinedTextField(values[field.id].orEmpty(),{values[field.id]=it.take(160)},label={Text(label)},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("cal-field-${field.id}"))
                }
            }
        }
    },confirmButton={
        Button(onClick={
            val cmd=when(dialog){
                "post"->CalendarCommand.Post(payment.id,occ.date,values.toMap(),occ.state==OccurrenceState.CONFLICT)
                "match"->CalendarCommand.Match(payment.id,occ.date,matchId)
                else->CalendarCommand.Skip(payment.id,occ.date)
            }
            change(cmd){dialog="";values.clear()}
        },enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.testTag("cal-confirm")){Text(stringResource(R.string.fp_cal_confirm))}
    },dismissButton={TextButton(onClick={dialog=""},enabled=!actionState.pending){Text(stringResource(R.string.demo_cancel))}})
}

@Composable private fun ScheduleList(snapshot:CalendarSnapshot,anchor:LocalDate,change:(CalendarCommand,()->Unit)->Unit,actionState:ConfirmedFinanceAction,subscriptions:Boolean=false,now:Instant=Instant.now()) {
    val book=snapshot.finance.journal
    var adding by remember { mutableStateOf(false) }
    var revising by remember { mutableStateOf<String?>(null) }
    val plans=if(subscriptions)snapshot.payments.filter{it.isSubscription()}else snapshot.payments
    Button(onClick={adding=true},enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.fillMaxWidth().testTag("cal-new")) { Text(stringResource(if(subscriptions)R.string.fp_sub_new else R.string.fp_cal_new)) }
    if(adding) ScheduleEditor(snapshot,anchor,{adding=false},{payment->change(CalendarCommand.Add(payment)){adding=false}},subscription=subscriptions)
    Text(stringResource(if(subscriptions)R.string.fp_sub_notice else R.string.fp_cal_schedule_notice),style=MaterialTheme.typography.bodySmall)
    if(plans.isEmpty()) Text(stringResource(R.string.fp_cal_empty))
    plans.forEach{p->
        key(p.id) {
            ElevatedCard(Modifier.fillMaxWidth().testTag("cal-schedule-${p.id}")){
                Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
                    Text(p.label,style=MaterialTheme.typography.titleMedium)
                    Text("${kindLabel(p.kind)} · ${money(p.amount)} · ${recurrenceLabel(p.recurrence)}")
                    Text("${book.accountLabel(p.accountId)} · ${book.categoryLabel(p.categoryId)}")
                    Text("${p.start} · ${p.time} · ${p.zone.id}")
                    Text(stringResource(R.string.fp_cal_interval_value,p.interval))
                    p.endInclusive?.let{Text(stringResource(R.string.fp_cal_end_value,it.toString()))}
                    Text(stringResource(if(p.enabled)R.string.fp_cal_active else R.string.fp_cal_paused))
                    if(subscriptions){
                        Text(stringResource(R.string.fp_sub_next,snapshot.nextSubscriptionDate(p,now)?.toString()?:stringResource(R.string.fp_sub_none)))
                        val tomorrow=now.atZone(p.zone).toLocalDate().plusDays(1)
                        val earliest=maxOf(tomorrow,p.start.plusDays(1))
                        if(p.enabled && earliest<=LAST_FINANCE_DAY && (p.endInclusive==null || earliest<=p.endInclusive)){
                            OutlinedButton(onClick={revising=p.id},enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.testTag("sub-revise-${p.id}")){
                                Text(stringResource(R.string.fp_sub_revise))
                            }
                        }
                        if(revising==p.id)SubscriptionRevisionDialog(snapshot,p,now,actionState,{revising=null}){cmd->change(cmd){revising=null}}
                    }
                    OutlinedButton(onClick={change(CalendarCommand.Enable(p.id,!p.enabled)){}},modifier=Modifier.testTag("cal-enable-${p.id}")){
                        Text(stringResource(if(p.enabled)R.string.goal_pause else R.string.goal_resume))
                    }
                }
            }
        }
    }
    Text(stringResource(R.string.fp_cal_history),style=MaterialTheme.typography.titleLarge)
    val history=snapshot.resolutions.filter{r->plans.any{it.id==r.paymentId}}
    if(history.isEmpty()) Text(stringResource(R.string.fp_cal_empty_history))
    history.sortedWith(compareByDescending<ScheduleResolution>{it.atMillis}.thenByDescending{it.date}).take(50).forEach{r->
        val name=snapshot.payments.firstOrNull{it.id==r.paymentId}?.label ?: r.paymentId
        Text("${r.date} · $name · ${stringResource(when(r.decision){
            ScheduleDecision.POSTED->R.string.fp_cal_posted
            ScheduleDecision.MATCHED->R.string.fp_cal_matched
            ScheduleDecision.SKIPPED->R.string.fp_cal_skipped
        })}",style=MaterialTheme.typography.bodyMedium)
    }
}

@Composable private fun ScheduleEditor(snapshot:CalendarSnapshot,anchor:LocalDate,cancel:()->Unit,save:(ScheduledPayment)->Unit,subscription:Boolean=false) {
    val book=snapshot.finance.journal
    val accounts=book.accounts.filter{it.id !in snapshot.finance.reserveIds && it.currency in setOf("AZN","USD","EUR")}
    var name by remember { mutableStateOf("") }
    var amount by remember { mutableStateOf("") }
    var kind by remember { mutableStateOf(EntryKind.EXPENSE) }
    var account by remember { mutableStateOf(accounts.firstOrNull()?.id.orEmpty()) }
    var category by remember { mutableStateOf("") }
    var start by remember { mutableStateOf(anchor.toString()) }
    var time by remember { mutableStateOf("00:00") }
    var zone by remember { mutableStateOf(ZoneId.systemDefault().id) }
    var interval by remember { mutableStateOf("1") }
    var end by remember { mutableStateOf("") }
    var recurrence by remember { mutableStateOf(if(subscription)Recurrence.MONTHLY else Recurrence.ONCE) }
    var error by remember { mutableStateOf(false) }
    val categories=book.categories.filter{it.kind==kind && !it.archived}
    val chosen=accounts.firstOrNull{it.id==account}
    val selected=categories.firstOrNull{it.id==category} ?: categories.firstOrNull()
    ElevatedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            OutlinedTextField(name,{name=it.take(80)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("cal-name"))
            if(!subscription)CalPicker(stringResource(R.string.fp_cal_kind),kind.name,listOf(EntryKind.INCOME,EntryKind.EXPENSE).map{it.name to kindLabel(it)},{kind=EntryKind.valueOf(it);category=""})
            CalPicker(stringResource(R.string.demo_accounts),account,accounts.map{it.id to "${book.accountLabel(it.id)} · ${it.currency}"},{account=it})
            CalPicker(stringResource(R.string.demo_categories),selected?.id.orEmpty(),categories.map{it.id to book.categoryLabel(it.id)},{category=it})
            OutlinedTextField(amount,{amount=it.take(24)},label={Text("${stringResource(R.string.demo_amount)} (${chosen?.currency.orEmpty()})")},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("cal-amount"))
            OutlinedTextField(start,{start=it.take(10)},label={Text(stringResource(R.string.demo_date))},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("cal-start"))
            OutlinedTextField(time,{time=it.take(5)},label={Text(stringResource(R.string.fp_cal_time))},singleLine=true,modifier=Modifier.fillMaxWidth())
            OutlinedTextField(zone,{zone=it.take(80)},label={Text(stringResource(R.string.fp_cal_zone))},singleLine=true,modifier=Modifier.fillMaxWidth())
            CalPicker(stringResource(R.string.fp_cal_frequency),recurrence.name,Recurrence.entries.filter{!subscription||it!=Recurrence.ONCE}.map{it.name to recurrenceLabel(it)},{recurrence=Recurrence.valueOf(it);interval="1"})
            if(recurrence!=Recurrence.ONCE) OutlinedTextField(interval,{interval=it.take(3)},label={Text(stringResource(R.string.fp_cal_interval))},singleLine=true,modifier=Modifier.fillMaxWidth())
            OutlinedTextField(end,{end=it.take(10)},label={Text(stringResource(R.string.fp_cal_end))},singleLine=true,modifier=Modifier.fillMaxWidth())
            if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
            Button(enabled=chosen!=null && selected!=null,onClick={
                try{
                    val p=ScheduledPayment(UUID.randomUUID().toString(),name.trim(),kind,requireNotNull(chosen).id,requireNotNull(selected).id,
                        DemoBook.parseAmount(amount,chosen.currency),LocalDate.parse(start),LocalTime.parse(time),ZoneId.of(zone.trim()),recurrence,
                        if(recurrence==Recurrence.ONCE)1 else interval.toInt(),end.takeIf{it.isNotBlank()}?.let{LocalDate.parse(it)})
                    snapshot.validateNew(p);error=false;save(p)
                }catch(_:IllegalArgumentException){error=true}catch(_:ArithmeticException){error=true}catch(_:DateTimeException){error=true}
            },modifier=Modifier.fillMaxWidth().testTag("cal-save")) {Text(stringResource(R.string.demo_save))}
            TextButton(onClick=cancel){Text(stringResource(R.string.demo_cancel))}
        }
    }
}

@Composable private fun CalendarAnalytics(snapshot:CalendarSnapshot,anchor:LocalDate,onAnchor:(LocalDate)->Unit,now:Instant) {
    val book=snapshot.finance.journal
    val currencies=book.accounts.map{it.currency}.distinct().sorted()
    var currency by remember { mutableStateOf("AZN") }
    var category by remember { mutableStateOf("") }
    var period by remember { mutableStateOf(AnalyticsPeriod.MONTH) }
    val cur=currency.takeIf{it in currencies} ?: currencies.firstOrNull() ?: "AZN"
    val cat=category.takeIf{id->book.categories.any{it.id==id}}
    val window=analyticsWindow(anchor,period)
    val group=when(period){
        AnalyticsPeriod.DAY,AnalyticsPeriod.WEEK->AnalyticsPeriod.DAY
        AnalyticsPeriod.MONTH->AnalyticsPeriod.WEEK
        AnalyticsPeriod.YEAR->AnalyticsPeriod.MONTH
    }
    CalPicker(stringResource(R.string.fp_cal_period),period.name,AnalyticsPeriod.entries.map{it.name to periodLabel(it)},{period=AnalyticsPeriod.valueOf(it)},"cal-period")
    PeriodNav("${window.start} – ${window.endExclusive.minusDays(1)}",{onAnchor(moveAnalyticsAnchor(anchor,period,-1))},{onAnchor(moveAnalyticsAnchor(anchor,period,1))},{onAnchor(boundedFinanceDay(LocalDate.now()))})
    CalPicker(stringResource(R.string.fp_cal_currency),cur,currencies.map{it to it},{currency=it},"cal-currency")
    CalPicker(stringResource(R.string.demo_categories),cat.orEmpty(),listOf("" to stringResource(R.string.fp_cal_all_categories))+book.categories.map{it.id to book.categoryLabel(it.id)},{category=it},"cal-category")
    val report=remember(snapshot,cur,window,group,cat){runCatching{snapshot.filteredReport(cur,window,group,cat)}.getOrNull()}
    val forecast=remember(snapshot,cur,window,now,cat){runCatching{snapshot.filteredForecast(cur,window,now,cat)}.getOrNull()}
    if(report==null){Text(stringResource(R.string.fp_cal_unavailable));return}
    ElevatedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(14.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_cal_actual),style=MaterialTheme.typography.titleLarge)
            Text("${stringResource(R.string.demo_income)}: ${money(report.actual.income)}",modifier=Modifier.testTag("cal-actual-income"))
            Text("${stringResource(R.string.demo_expense)}: ${money(report.actual.expenses)}",modifier=Modifier.testTag("cal-actual-expense"))
            Text("${stringResource(R.string.fp_cal_net)}: ${money(report.actual.net)}",style=MaterialTheme.typography.titleMedium)
            Text(stringResource(R.string.fp_cal_forecast),style=MaterialTheme.typography.titleLarge)
            if(forecast==null)Text(stringResource(R.string.fp_cal_unavailable))
            else {
                Text("${stringResource(R.string.fp_cal_planned_income)}: ${money(forecast.scheduled.income)}")
                Text("${stringResource(R.string.fp_cal_planned_expense)}: ${money(forecast.scheduled.expenses)}")
                Text("${stringResource(R.string.fp_cal_projected_net)}: ${money(forecast.projected.net)}",modifier=Modifier.testTag("cal-projected-net"))
                Text(stringResource(R.string.fp_cal_excluded,forecast.blockedCount))
            }
            Text(stringResource(R.string.fp_cal_forecast_notice),style=MaterialTheme.typography.bodySmall)
        }
    }
    Text(stringResource(R.string.fp_cal_chart),style=MaterialTheme.typography.titleLarge)
    val maximum=maxOf(1L,report.buckets.maxOfOrNull{maxOf(it.totals.income.minor,it.totals.expenses.minor)}?:0L)
    report.buckets.forEach{bucket->
        Text(if(bucket.window.start.plusDays(1)==bucket.window.endExclusive)bucket.window.start.toString() else "${bucket.window.start} – ${bucket.window.endExclusive.minusDays(1)}",style=MaterialTheme.typography.labelMedium)
        CashBar(stringResource(R.string.demo_income),bucket.totals.income,maximum,MaterialTheme.colorScheme.primary)
        CashBar(stringResource(R.string.demo_expense),bucket.totals.expenses,maximum,MaterialTheme.colorScheme.tertiary)
    }
    Text(stringResource(R.string.fp_cal_categories),style=MaterialTheme.typography.titleLarge)
    val slices=report.categories.filter{it.kind==EntryKind.EXPENSE && it.amount.minor>0}
    val sum=slices.sumOf{it.amount.minor.toDouble()}
    val palette=listOf(Color(0xFF414CD6),Color(0xFF34BD94),Color(0xFFFFAF6B),Color(0xFFB6BDEC),Color(0xFFAF6793))
    if(sum>0){
        Box(Modifier.fillMaxWidth().padding(vertical=14.dp),contentAlignment=Alignment.Center){
            androidx.compose.foundation.Canvas(Modifier.size(206.dp)){
                var start=-90f
                slices.forEachIndexed{i,item->
                    val sweep=(360.0*item.amount.minor/sum).toFloat()
                    drawArc(palette[i%palette.size],start,sweep-minOf(1.5f,sweep*.05f),false,style=androidx.compose.ui.graphics.drawscope.Stroke(22.dp.toPx()))
                    start+=sweep
                }
            }
            Column(Modifier.widthIn(max=150.dp),horizontalAlignment=Alignment.CenterHorizontally){
                Text(stringResource(R.string.demo_expense),style=MaterialTheme.typography.labelMedium)
                Text(money(report.actual.expenses),style=MaterialTheme.typography.titleMedium)
            }
        }
    }
    report.categories.forEach{c->Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
        val idx=slices.indexOf(c)
        if(idx>=0)Box(Modifier.size(10.dp).background(palette[idx%palette.size],androidx.compose.foundation.shape.CircleShape))
        CategoryBadge(c.categoryId,34.dp);Text("${book.categoryLabel(c.categoryId)} · ${kindLabel(c.kind)} · ${money(c.amount)}",Modifier.weight(1f))
    }}
    if(report.categories.isEmpty())Text(stringResource(R.string.demo_no_entries))
}
@Composable private fun CashBar(label:String,amount:Money,max:Long,color:Color){
    Text("$label · ${money(amount)}",style=MaterialTheme.typography.bodySmall)
    val ratio=animatedFraction((amount.minor.toDouble()/max.toDouble()).toFloat())
    Box(Modifier.fillMaxWidth().height(8.dp).background(MaterialTheme.colorScheme.surfaceVariant,MaterialTheme.shapes.small)){
        if(ratio>0f) Box(Modifier.fillMaxWidth(ratio).fillMaxHeight().background(color,MaterialTheme.shapes.small))
    }
}

@Composable private fun SubscriptionRevisionDialog(snapshot:CalendarSnapshot,payment:ScheduledPayment,now:Instant,
    actionState:ConfirmedFinanceAction,cancel:()->Unit,save:(CalendarCommand.ReviseSubscription)->Unit){
    val minimum=maxOf(now.atZone(payment.zone).toLocalDate().plusDays(1),payment.start.plusDays(1))
    var effective by remember(payment.id){mutableStateOf(maxOf(minimum,snapshot.nextSubscriptionDate(payment,now)?:minimum).toString())}
    var amount by remember(payment.id){mutableStateOf(java.math.BigDecimal.valueOf(payment.amount.minor,2).toPlainString())}
    var invalid by remember{mutableStateOf(false)}
    val newId=remember(payment.id){UUID.randomUUID().toString()}
    AlertDialog(onDismissRequest={if(!actionState.pending)cancel()},title={Text(stringResource(R.string.fp_sub_revise))},
        properties=androidx.compose.ui.window.DialogProperties(dismissOnBackPress=!actionState.pending,dismissOnClickOutside=!actionState.pending),
        text={Column(Modifier.heightIn(max=360.dp).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_sub_revise_notice))
            OutlinedTextField(effective,{effective=it.take(10);invalid=false},label={Text(stringResource(R.string.fp_sub_effective))},singleLine=true,modifier=Modifier.testTag("sub-effective"),enabled=!actionState.pending)
            OutlinedTextField(amount,{amount=it.take(18);invalid=false},label={Text("${stringResource(R.string.demo_amount)} (${payment.amount.currency})")},singleLine=true,modifier=Modifier.testTag("sub-new-amount"),enabled=!actionState.pending)
            if(invalid)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
            actionState.message?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
        }},confirmButton={Button(onClick={
            try{
                val cmd=CalendarCommand.ReviseSubscription(payment.id,newId,LocalDate.parse(effective),DemoBook.parseAmount(amount,payment.amount.currency))
                snapshot.subscriptionRevision(cmd,now)
                invalid=false;save(cmd)
            }catch(_:IllegalArgumentException){invalid=true}catch(_:ArithmeticException){invalid=true}catch(_:DateTimeException){invalid=true}
        },enabled=!actionState.pending&&!actionState.reviewRequired,modifier=Modifier.testTag("sub-revise-confirm")){Text(stringResource(R.string.fp_cal_confirm))}},
        dismissButton={TextButton(onClick=cancel,enabled=!actionState.pending){Text(stringResource(R.string.demo_cancel))}})
}
