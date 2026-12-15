package com.finpocket.budget

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import com.finpocket.budget.storage.EncryptedLedgerStore
import java.time.LocalDate
import java.util.UUID

internal fun captureLabAvailable(packageName:String)=BuildConfig.DEBUG &&
    packageName in setOf("com.finpocket.budget.test","com.finpocket.budget.devtest")

internal enum class CaptureLabStatus { LOADED, ADDED, DUPLICATE, REJECTED, CLEARED, RULE_SAVED, CONFIRMED, ERROR }
internal sealed interface CaptureLabCommand {
    data object Load:CaptureLabCommand
    data object AddSample:CaptureLabCommand
    data class Reject(val token:String):CaptureLabCommand
    data object Clear:CaptureLabCommand
    data class PutRule(val rule:CaptureRuleReview.Rule,val expectedVersion:Int?):CaptureLabCommand
    data class Confirm(val token:String,val account:String,val category:String,val separate:Boolean):CaptureLabCommand
}
internal data class CaptureLabResult(val calendar:CalendarSnapshot?,val inbox:CaptureInboxReview.State?,
    val rules:List<CaptureRuleReview.Rule>,val status:CaptureLabStatus)

/** Fictional fixture gate only, never reports actual Android consent or listener status. */
internal fun executeCaptureLab(store:EncryptedLedgerStore,before:CalendarSnapshot,command:CaptureLabCommand):CaptureLabStatus{
    val now=System.currentTimeMillis()
    val fixture=CaptureInboxReview.Gate(0,true,true,true,true,true,true,setOf("synthetic-v1"))
    require(store.loadCalendar()==before)
    return when(command){
        CaptureLabCommand.Load->CaptureLabStatus.LOADED
        CaptureLabCommand.AddSample->{
            val day=LocalDate.now()
            val c=requireNotNull(CaptureSourceProfile.review(CaptureSourceProfile.Channel.MANUAL_FIXTURE,null,fixture,0){"EXPENSE 12.34 AZN $day"})
            when(store.captureFixtureIngest(fixture,0,"lab-"+day,c,now,now)){
                CaptureInboxReview.Outcome.ADDED->CaptureLabStatus.ADDED
                CaptureInboxReview.Outcome.DUPLICATE->CaptureLabStatus.DUPLICATE
                else->CaptureLabStatus.ERROR
            }
        }
        is CaptureLabCommand.Reject->{store.captureFixtureReject(command.token,now);CaptureLabStatus.REJECTED}
        CaptureLabCommand.Clear->{store.captureFixtureClear(now);CaptureLabStatus.CLEARED}
        is CaptureLabCommand.PutRule->{store.captureFixturePutRule(command.rule,command.expectedVersion);CaptureLabStatus.RULE_SAVED}
        is CaptureLabCommand.Confirm->{
            store.captureFixtureConfirm(before,fixture,0,command.token,command.account,command.category,emptyMap(),command.separate,now)
            CaptureLabStatus.CONFIRMED
        }
    }
}
@Composable private fun labStatus(status:CaptureLabStatus)=stringResource(when(status){
    CaptureLabStatus.LOADED->R.string.fp_lab_loaded
    CaptureLabStatus.ADDED->R.string.fp_lab_added
    CaptureLabStatus.DUPLICATE->R.string.fp_lab_duplicate
    CaptureLabStatus.REJECTED->R.string.fp_lab_rejected
    CaptureLabStatus.CLEARED->R.string.fp_lab_cleared
    CaptureLabStatus.RULE_SAVED->R.string.fp_lab_rule_saved
    CaptureLabStatus.CONFIRMED->R.string.fp_lab_confirmed
    CaptureLabStatus.ERROR->R.string.fp_lab_error
})
@Composable internal fun CaptureLabPanel(finance:FinanceSnapshot,busy:Boolean,
    submit:(CaptureLabCommand,(CaptureLabResult)->Unit)->Unit){
    var expanded by remember{mutableStateOf(false)}
    var result by remember{mutableStateOf<CaptureLabResult?>(null)}
    var localError by remember{mutableStateOf(false)}
    var clearConfirm by remember{mutableStateOf(false)}
    fun send(command:CaptureLabCommand){
        localError=false
        try{submit(command){result=it}}catch(_:IllegalArgumentException){localError=true;result=null}
        catch(_:IllegalStateException){localError=true;result=null}
    }
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_lab_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_lab_notice),style=MaterialTheme.typography.bodySmall)
            OutlinedButton(onClick={expanded=!expanded;if(expanded)send(CaptureLabCommand.Load)else result=null},
                enabled=!busy,modifier=Modifier.fillMaxWidth().testTag("capture-lab-open")){
                Text(stringResource(if(expanded)R.string.fp_lab_close else R.string.fp_lab_open))
            }
            if(expanded){
                if(localError)Text(stringResource(R.string.fp_lab_error),color=MaterialTheme.colorScheme.error)
                result?.let{Text(labStatus(it.status),modifier=Modifier.testTag("capture-lab-status"))}
                OutlinedButton(onClick={send(CaptureLabCommand.Load)},enabled=!busy,modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_lab_reload))}
                Button(onClick={send(CaptureLabCommand.AddSample)},enabled=!busy&&result?.inbox!=null,modifier=Modifier.fillMaxWidth().testTag("capture-lab-add")){Text(stringResource(R.string.fp_lab_sample))}
                val inbox=result?.inbox
                if(inbox!=null){
                    Text(stringResource(R.string.fp_lab_pending,inbox.pending.size),style=MaterialTheme.typography.titleMedium)
                    if(inbox.pending.isEmpty())Text(stringResource(R.string.fp_lab_empty))
                    // Bounded rendering; show one record at a time without materializing all cards.
                    val item=inbox.pending.firstOrNull()
                    if(item!=null)key(item.token){
                        val c=item.candidate
                        val book=finance.journal
                        val accounts=book.accounts.filter{it.currency==c.amount.currency&&it.id !in finance.reserveIds}
                        val categories=book.categories.filter{it.kind==c.kind&&!it.archived}
                        var selectedAccount by remember{mutableStateOf(accounts.firstOrNull()?.id.orEmpty())}
                        var selectedCategory by remember{mutableStateOf(categories.firstOrNull()?.id.orEmpty())}
                        var separate by remember{mutableStateOf(false)}
                        var targetOpen by remember{mutableStateOf(false)}
                        val suggestion=CaptureRuleReview.evaluate(c,result?.rules.orEmpty(),book,finance.reserveIds)
                        Text("${money(c.amount)} · ${c.date}",style=MaterialTheme.typography.titleMedium)
                        when(suggestion){
                            is CaptureRuleReview.Result.Suggestion->OutlinedButton(onClick={selectedAccount=suggestion.accountId;selectedCategory=suggestion.categoryId},enabled=!busy){
                                Text(stringResource(R.string.fp_lab_use_rule))
                            }
                            CaptureRuleReview.Result.Conflict->Text(stringResource(R.string.fp_lab_conflict))
                            CaptureRuleReview.Result.InvalidTarget->Text(stringResource(R.string.fp_lab_invalid_target))
                            else->Unit
                        }
                        Text(stringResource(R.string.fp_lab_target,book.accountNames[selectedAccount]?:selectedAccount,book.categoryNames[selectedCategory]?:selectedCategory))
                        TextButton(onClick={targetOpen=!targetOpen},enabled=!busy){Text(stringResource(R.string.fp_lab_choose))}
                        if(targetOpen){
                            accounts.forEach{a->Row{RadioButton(selectedAccount==a.id,{selectedAccount=a.id;separate=false},enabled=!busy);Text(book.accountNames[a.id]?:a.id)}}
                            categories.forEach{cat->Row{RadioButton(selectedCategory==cat.id,{selectedCategory=cat.id;separate=false},enabled=!busy);Text(book.categoryNames[cat.id]?:cat.id)}}
                        }
                        val valid=accounts.any{it.id==selectedAccount}&&categories.any{it.id==selectedCategory}
                        val required=book.fields.any{it.categoryId==selectedCategory&&!it.archived&&it.required}
                        if(required)Text(stringResource(R.string.fp_lab_required),color=MaterialTheme.colorScheme.error)
                        Row{Checkbox(separate,{separate=it},enabled=!busy);Text(stringResource(R.string.fp_lab_separate),modifier=Modifier.padding(top=12.dp))}
                        Button(onClick={send(CaptureLabCommand.Confirm(item.token,selectedAccount,selectedCategory,separate))},enabled=valid&&!required&&!busy,modifier=Modifier.fillMaxWidth().testTag("capture-lab-confirm")){Text(stringResource(R.string.fp_lab_confirm))}
                        OutlinedButton(onClick={send(CaptureLabCommand.Reject(item.token))},enabled=!busy,modifier=Modifier.fillMaxWidth().testTag("capture-lab-reject")){Text(stringResource(R.string.fp_lab_reject))}
                        OutlinedButton(onClick={
                            val rule=CaptureRuleReview.Rule(UUID.randomUUID().toString(),1,true,10,c.sourceProfile,c.kind,c.amount.currency,c.amount.minor,c.amount.minor,selectedAccount,selectedCategory)
                            send(CaptureLabCommand.PutRule(rule,null))
                        },enabled=valid&&!busy&&(result?.rules?.size?:0)<100,modifier=Modifier.fillMaxWidth().testTag("capture-lab-rule-add")){Text(stringResource(R.string.fp_lab_rule_add))}
                    }
                    if(inbox.pending.isNotEmpty()){
                        Row{Checkbox(clearConfirm,{clearConfirm=it},enabled=!busy);Text(stringResource(R.string.fp_lab_clear_check),modifier=Modifier.padding(top=12.dp))}
                        OutlinedButton(onClick={clearConfirm=false;send(CaptureLabCommand.Clear)},enabled=clearConfirm&&!busy){Text(stringResource(R.string.fp_lab_clear))}
                    }
                    Text(stringResource(R.string.fp_lab_rules,result?.rules?.size?:0),style=MaterialTheme.typography.titleMedium)
                    result?.rules.orEmpty().forEach{rule->
                        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                            Text("${rule.currency} ${rule.minMinor}–${rule.maxMinor} · ${rule.accountId} / ${rule.categoryId}",modifier=Modifier.weight(1f))
                            Switch(rule.enabled,{enabled->send(CaptureLabCommand.PutRule(rule.copy(version=Math.addExact(rule.version,1),enabled=enabled),rule.version))},enabled=!busy)
                        }
                    }
                }
            }
        }
    }
}
