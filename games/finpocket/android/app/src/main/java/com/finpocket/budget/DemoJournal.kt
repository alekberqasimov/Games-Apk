package com.finpocket.budget

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.clickable
import androidx.compose.ui.Alignment
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import java.math.BigDecimal
import java.time.LocalDate
import java.time.YearMonth
import java.util.Currency
import java.util.UUID

@Composable internal fun DemoBook.accountLabel(id: String): String = accountNames[id] ?: when(id) {
    "cash" -> stringResource(R.string.demo_cash)
    "card" -> stringResource(R.string.demo_card)
    "usd" -> stringResource(R.string.demo_usd)
    else -> id
}
@Composable internal fun DemoBook.categoryLabel(id: String): String = categoryNames[id] ?: when(id) {
    "salary" -> stringResource(R.string.demo_salary)
    "food" -> stringResource(R.string.demo_food)
    "other" -> stringResource(R.string.demo_other)
    else -> id
}
@Composable internal fun kindLabel(kind: EntryKind): String = stringResource(when(kind) {
    EntryKind.INCOME -> R.string.demo_income
    EntryKind.EXPENSE -> R.string.demo_expense
    EntryKind.TRANSFER -> R.string.demo_transfer
    EntryKind.REFUND -> R.string.fp_refund
})
@Composable private fun fieldLabel(type: FieldType): String = stringResource(when(type) {
    FieldType.TEXT -> R.string.field_text
    FieldType.NUMBER -> R.string.field_number
    FieldType.DATE -> R.string.field_date
    FieldType.BOOLEAN -> R.string.field_boolean
    FieldType.SELECT -> R.string.field_select
    FieldType.MULTI_SELECT -> R.string.fp_field_multi
    FieldType.RATING -> R.string.fp_field_rating
    FieldType.DATE_TIME -> R.string.fp_field_datetime
    FieldType.AMOUNT -> R.string.fp_field_amount
    FieldType.URL -> R.string.fp_field_url
    FieldType.NOTES -> R.string.fp_field_notes
})
@Composable private fun auditLabel(action: AuditAction): String = stringResource(when(action) {
    AuditAction.CREATE -> R.string.audit_create
    AuditAction.UPDATE -> R.string.audit_update
    AuditAction.DELETE -> R.string.audit_delete
})
private fun decimal(m: Money): String = BigDecimal.valueOf(m.minor, Currency.getInstance(m.currency).defaultFractionDigits).toPlainString()
internal fun money(m: Money): String = "${decimal(m)} ${m.currency}"

@Composable internal fun DemoOverview(book: DemoBook, openJournal: () -> Unit) {
    val period = YearMonth.now()
    val ledger = book.ledger
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(stringResource(R.string.demo_balances), style = MaterialTheme.typography.titleLarge)
            book.accounts.groupBy { it.currency }.forEach { (currency, accounts) ->
                val total = accounts.fold(Money(0,currency)) { a,b -> a + ledger.balance(b.id) }
                Text(money(total), style = MaterialTheme.typography.headlineSmall)
            }
            Text(stringResource(R.string.demo_period, period.toString()))
            book.accounts.map { it.currency }.distinct().forEach { currency ->
                val totals = ledger.totals(currency,period.atDay(1),period.plusMonths(1).atDay(1))
                Text("${stringResource(R.string.demo_income)}: ${money(totals.income)}")
                Text("${stringResource(R.string.demo_expense)}: ${money(totals.expenses)}")
            }
            Button(onClick = openJournal, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.journal)) }
        }
    }
}
@Composable internal fun DemoJournal(book: DemoBook, initialKind: EntryKind? = null, initialSection:Int=0, persistent:Boolean=false,reserveIds:Set<String> = emptySet(),linkedEntryIds:Set<String> = emptySet(),scheduledEntryIds:Set<String> = emptySet(), confirmedUpdate:((JournalCommand,(JournalWriteOutcome)->Unit)->Unit)?=null, update: (JournalCommand) -> Unit) {
    var section by remember(initialSection) { mutableIntStateOf(initialSection.coerceIn(0,4)) }
    var editor by remember { mutableStateOf(initialKind != null) }
    var draftKind by remember { mutableStateOf(initialKind ?: EntryKind.EXPENSE) }
    var editing by remember { mutableStateOf<Entry?>(null) }
    var error by remember { mutableStateOf(false) }
    var writeMessage by remember { mutableStateOf<Int?>(null) }
    var pending by remember { mutableStateOf(false) }
    var reviewRequired by remember { mutableStateOf(false) }
    fun change(command:JournalCommand,after:()->Unit={}) {
        if(pending||reviewRequired)return
        error=false;writeMessage=null
        try {
            if(confirmedUpdate==null){update(command);after()}
            else{
                pending=true
                confirmedUpdate(command){outcome->
                    pending=false
                    when(outcome){
                        JournalWriteOutcome.COMMITTED->after()
                        JournalWriteOutcome.UNCHANGED->writeMessage=R.string.fp_write_unchanged
                        JournalWriteOutcome.CHANGED_RELOAD->{reviewRequired=true;editor=false;writeMessage=R.string.fp_write_uncertain}
                        JournalWriteOutcome.UNAVAILABLE->{reviewRequired=true;editor=false;writeMessage=R.string.fp_write_unavailable}
                    }
                }
            }
        }catch(_:IllegalArgumentException){pending=false;error=true}catch(_:ArithmeticException){pending=false;error=true}
    }
    if(!BuildConfig.END_USER_UI) Text(stringResource(if(persistent) R.string.persistent_notice else R.string.demo_notice), color = MaterialTheme.colorScheme.error)
    Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        listOf(R.string.journal,R.string.demo_accounts,R.string.demo_categories,R.string.demo_fields,R.string.demo_audit).forEachIndexed { i, label ->
            FilterChip(selected = section == i, onClick = { section = i; editor = false; error = false }, label = { Text(stringResource(label), style = MaterialTheme.typography.labelSmall) })
        }
    }
    if (error && !editor) Text(stringResource(R.string.demo_invalid), color = MaterialTheme.colorScheme.error)
    if(!editor)writeMessage?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error,modifier=Modifier.testTag("journal-write-message"))}
    when(section) {
        0 -> {
            var search by remember { mutableStateOf("") }
            var filterOpen by remember { mutableStateOf(false) }
            var filterKind by remember { mutableStateOf("") }
            var filterCurrency by remember { mutableStateOf("") }
            var filterWallet by remember { mutableStateOf("") }
            var filterCategory by remember { mutableStateOf("") }
            var from by remember { mutableStateOf<LocalDate?>(null) }
            var through by remember { mutableStateOf<LocalDate?>(null) }
            var visibleCount by remember(search,filterKind,filterCurrency,filterWallet,filterCategory,from,through){mutableIntStateOf(40)}
            val filterInvalid=from!=null && through!=null && from!!>through!!
            val anyFilter=filterKind.isNotEmpty()||filterCurrency.isNotEmpty()||filterWallet.isNotEmpty()||filterCategory.isNotEmpty()||from!=null||through!=null
            val ctx=LocalContext.current
            fun chooseDate(initial:LocalDate?,onPick:(LocalDate)->Unit){
                val day=initial?:LocalDate.now()
                android.app.DatePickerDialog(ctx,{_,y,m,d->onPick(LocalDate.of(y,m+1,d))},day.year,day.monthValue-1,day.dayOfMonth).show()
            }
            var refundTarget by remember { mutableStateOf<Entry?>(null) }
            refundTarget?.let{target->
                val remaining=target.amount.minor-book.entries.filter{it.refundOf==target.id}.sumOf{it.amount.minor}
                var amount by remember(target.id){mutableStateOf("")}
                var refundDate by remember(target.id){mutableStateOf(LocalDate.now())}
                val id=remember(target.id){UUID.randomUUID().toString()}
                AlertDialog(onDismissRequest={if(!pending)refundTarget=null},title={Text(stringResource(R.string.fp_refund))},
                    text={Column(Modifier.verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(8.dp)){
                        Text(stringResource(R.string.fp_refund_notice))
                        Text(stringResource(R.string.fp_refund_remaining,money(Money(remaining,target.amount.currency))))
                        OutlinedTextField(amount,{amount=it.take(18)},singleLine=true,label={Text(stringResource(R.string.demo_amount))},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Decimal),modifier=Modifier.fillMaxWidth().testTag("refund-amount"))
                        OutlinedButton(onClick={chooseDate(refundDate){refundDate=it}},modifier=Modifier.fillMaxWidth()){Text(refundDate.toString())}
                        if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
                        writeMessage?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
                    }},
                    confirmButton={Button(onClick={
                        try{
                            val value=DemoBook.parseAmount(amount,target.amount.currency)
                            change(JournalCommand.AddRefund(target.id,value,refundDate,id)){refundTarget=null}
                        }catch(_:IllegalArgumentException){error=true}catch(_:ArithmeticException){error=true}
                    },enabled=!pending&&!reviewRequired&&remaining>0,modifier=Modifier.testTag("refund-save")){Text(stringResource(R.string.demo_save))}},
                    dismissButton={TextButton(onClick={refundTarget=null},enabled=!pending){Text(stringResource(R.string.demo_cancel))}})
            }
            var deleteTarget by remember { mutableStateOf<Entry?>(null) }
            deleteTarget?.let{target->
                AlertDialog(onDismissRequest={deleteTarget=null},title={Text(stringResource(R.string.demo_delete))},
                    text={Text(stringResource(R.string.fp_confirm_delete,money(target.amount)))},
                    confirmButton={TextButton(onClick={change(JournalCommand.DeleteEntry(target.id)){deleteTarget=null;if(editing?.id==target.id)editor=false}},modifier=Modifier.testTag("entry-delete-confirm")){Text(stringResource(R.string.demo_delete),color=MaterialTheme.colorScheme.error)}},
                    dismissButton={TextButton(onClick={deleteTarget=null}){Text(stringResource(R.string.demo_cancel))}})
            }
            Button(onClick = { editing = null; draftKind=EntryKind.EXPENSE;error=false;writeMessage=null; editor = true }, modifier = Modifier.fillMaxWidth().heightIn(min=50.dp).testTag("journal-add")) {
                Icon(painterResource(R.drawable.fp_action_add),contentDescription=null);Spacer(Modifier.width(8.dp));Text(stringResource(R.string.demo_add_entry))
            }
            if(editor) key(editing?.id ?: "new") {
                Dialog(onDismissRequest={if(!pending)editor=false},properties=DialogProperties(usePlatformDefaultWidth=false,dismissOnBackPress=!pending,dismissOnClickOutside=!pending)){
                    Surface(Modifier.fillMaxSize(),color=MaterialTheme.colorScheme.background){
                        Column(Modifier.fillMaxSize().padding(16.dp)){
                            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
                                Text(stringResource(if(editing==null)R.string.demo_add_entry else R.string.demo_edit),Modifier.weight(1f),style=MaterialTheme.typography.titleLarge)
                                TextButton(onClick={editor=false},enabled=!pending){Text(stringResource(R.string.demo_cancel))}
                            }
                            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(8.dp)){
                                if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
                                writeMessage?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error,modifier=Modifier.testTag("entry-write-message"))}
                                EntryEditor(book,editing,draftKind,reserveIds,saving=pending,onCancel={editor=false},onSave={ e, fields ->
                                    change(JournalCommand.PutEntry(e,fields.toMap())) { editor=false }
                                })
                            }
                        }
                    }
                }
            }
            OutlinedTextField(search,{search=it.take(64)},label={Text(stringResource(R.string.fp_journal_search))},singleLine=true,modifier=Modifier.fillMaxWidth().testTag("journal-search"))
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
                OutlinedButton(onClick={filterOpen=!filterOpen},modifier=Modifier.weight(1f).testTag("journal-filters")){Text(stringResource(if(anyFilter)R.string.fp_filters_active else R.string.fp_filters))}
                if(anyFilter)TextButton(onClick={filterKind="";filterCurrency="";filterWallet="";filterCategory="";from=null;through=null}){Text(stringResource(R.string.fp_filter_clear))}
            }
            if(filterOpen){
                Text(stringResource(R.string.fp_filter_kind))
                Pick(filterKind,listOf("" to stringResource(R.string.fp_filter_all))+EntryKind.entries.map{it.name to kindLabel(it)}){filterKind=it;filterCategory=""}
                Text(stringResource(R.string.plan_currency))
                Pick(filterCurrency,listOf("" to stringResource(R.string.fp_filter_all))+listOf("AZN","USD","EUR").map{it to it}){filterCurrency=it;filterWallet=""}
                Text(stringResource(R.string.demo_accounts))
                Pick(filterWallet,listOf("" to stringResource(R.string.fp_filter_all))+book.accounts.filter{filterCurrency.isEmpty()||it.currency==filterCurrency}.map{it.id to book.accountLabel(it.id)}){filterWallet=it}
                Text(stringResource(R.string.demo_categories))
                Pick(filterCategory,listOf("" to stringResource(R.string.fp_filter_all))+book.categories.filter{filterKind.isEmpty()||it.kind.name==filterKind||(filterKind=="REFUND"&&it.kind==EntryKind.EXPENSE)}.map{it.id to book.categoryLabel(it.id)}){filterCategory=it}
                OutlinedButton(onClick={chooseDate(from){from=it}},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_filter_from)+": "+(from?.toString()?:stringResource(R.string.fp_filter_all)))}
                OutlinedButton(onClick={chooseDate(through){through=it}},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_filter_to)+": "+(through?.toString()?:stringResource(R.string.fp_filter_all)))}
                if(filterInvalid)Text(stringResource(R.string.fp_filter_invalid),color=MaterialTheme.colorScheme.error)
            }
            val filtered=if(filterInvalid)emptyList()else JournalSelection(filterKind.takeIf{it.isNotEmpty()}?.let{EntryKind.valueOf(it)},filterCurrency.ifEmpty{null},filterWallet.ifEmpty{null},filterCategory.ifEmpty{null},from,through).select(book)
            val display=filtered.map{entry->
                val title=if(entry.destinationId!=null)book.accountLabel(entry.accountId)+" → "+book.accountLabel(entry.destinationId!!) else entry.categoryId?.let{book.categoryLabel(it)}?:kindLabel(entry.kind)
                Triple(entry,title,book.accountLabel(entry.accountId))
            }.filter{(entry,title,wallet)->search.isBlank()||listOf(title,wallet,entry.date.toString(),money(entry.amount)).any{it.contains(search.trim(),ignoreCase=true)}}
            if(anyFilter||search.isNotBlank()){
                Text(stringResource(R.string.fp_filter_count,display.size),style=MaterialTheme.typography.labelLarge)
                selectionTotals(display.map{it.first}).forEach{total->
                    Text(stringResource(R.string.fp_filter_totals,money(total.income),money(total.expenses),money(total.net)),style=MaterialTheme.typography.bodyMedium)
                }
            }
            if(display.isEmpty())Text(stringResource(if(book.entries.isEmpty())R.string.demo_no_entries else R.string.fp_no_results))
            var expandedId by remember { mutableStateOf<String?>(null) }
            display.take(visibleCount).forEach { (entry,title,wallet) ->
                OutlinedCard(Modifier.fillMaxWidth()){
                    Column(Modifier.padding(horizontal=12.dp,vertical=8.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
                        Row(Modifier.fillMaxWidth().testTag("journal-row-${entry.id}").clickable{expandedId=if(expandedId==entry.id)null else entry.id}.heightIn(min=48.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                            if(entry.kind==EntryKind.TRANSFER)EntryKindIcon(entry.kind,Modifier.size(30.dp)) else CategoryBadge(entry.categoryId,40.dp)
                            Column(Modifier.weight(1f)){
                                Text(title,style=MaterialTheme.typography.titleMedium,maxLines=2)
                                Text(wallet+" · "+entry.date.toString(),style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            Column(horizontalAlignment=Alignment.End){
                                Text((when(entry.kind){EntryKind.INCOME,EntryKind.REFUND->"+";EntryKind.EXPENSE->"−";EntryKind.TRANSFER->""})+money(entry.amount),fontWeight=FontWeight.SemiBold,color=if(entry.kind==EntryKind.EXPENSE)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface)
                                Text(kindLabel(entry.kind),style=MaterialTheme.typography.labelSmall)
                            }
                        }
                        if(expandedId==entry.id){
                            HorizontalDivider()
                            book.values[entry.id].orEmpty().forEach{(id,value)->book.fields.firstOrNull{it.id==id}?.let{Text("${it.label}: $value")}}
                            if(entry.id in linkedEntryIds)Text(stringResource(R.string.goal_managed),modifier=Modifier.testTag("journal-managed-${entry.id}"))
                            else if(entry.id in scheduledEntryIds)Text(stringResource(R.string.fp_cal_managed),modifier=Modifier.testTag("journal-managed-${entry.id}"))
                            else if(entry.kind==EntryKind.REFUND){
                                Text(stringResource(R.string.fp_refund_link,entry.refundOf.orEmpty().takeLast(8)))
                                Text(stringResource(R.string.fp_refund_locked))
                            }else{
                                val refunded=book.entries.filter{it.refundOf==entry.id}.sumOf{it.amount.minor}
                                if(entry.kind==EntryKind.EXPENSE && refunded<entry.amount.minor && entry.accountId !in reserveIds){
                                    OutlinedButton(onClick={error=false;writeMessage=null;refundTarget=entry},enabled=!pending&&!reviewRequired,modifier=Modifier.fillMaxWidth().testTag("refund-${entry.id}")){Text(stringResource(R.string.fp_refund))}
                                }
                                if(refunded>0){
                                    Text(stringResource(R.string.fp_refund_paid,money(Money(refunded,entry.amount.currency))))
                                    Text(stringResource(R.string.fp_refund_locked))
                                }else Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.End){
                                TextButton(onClick={editing=entry;error=false;writeMessage=null;editor=true},modifier=Modifier.testTag("edit-${entry.id}")){Icon(painterResource(R.drawable.fp_action_edit),null,Modifier.size(18.dp));Spacer(Modifier.width(4.dp));Text(stringResource(R.string.demo_edit))}
                                TextButton(onClick={deleteTarget=entry},modifier=Modifier.testTag("delete-${entry.id}")){Icon(painterResource(R.drawable.fp_action_delete),null,Modifier.size(18.dp));Spacer(Modifier.width(4.dp));Text(stringResource(R.string.demo_delete))}
                                }
                            }
                        }
                    }
                }
            }
            if(display.size>visibleCount)OutlinedButton(onClick={visibleCount+=40},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_more_entries,display.size-visibleCount))}
        }
        1 -> {
            var name by remember { mutableStateOf("") }
            var currency by remember { mutableStateOf("AZN") }
            var opening by remember { mutableStateOf("") }
            var renameAccount by remember { mutableStateOf<String?>(null) }
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            if(renameAccount == null){
                Pick(currency,listOf("AZN" to "AZN","USD" to "USD","EUR" to "EUR")){currency=it;opening=""}
                OutlinedTextField(opening,{opening=it.take(18)},label={Text(stringResource(R.string.fp_opening_balance)+" ($currency)")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Text),singleLine=true,modifier=Modifier.fillMaxWidth().testTag("wallet-opening"))
                Text(stringResource(R.string.fp_opening_hint),style=MaterialTheme.typography.bodySmall)
            }
            Button(onClick={
                try{
                    val command=renameAccount?.let{JournalCommand.RenameAccount(it,name)}?:JournalCommand.AddAccount(name,currency,DemoBook.parseOpening(opening,currency))
                    change(command){name="";renameAccount=null;opening=""}
                }catch(_:IllegalArgumentException){error=true}catch(_:ArithmeticException){error=true}
            },enabled=!pending){Text(stringResource(if(renameAccount==null) R.string.demo_add_account else R.string.demo_save))}
            if(renameAccount!=null) TextButton(onClick={renameAccount=null;name=""}){Text(stringResource(R.string.demo_cancel))}
            book.accounts.forEach { account ->
                val label=book.accountLabel(account.id)
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {
                    Text(label);Text(money(book.ledger.balance(account.id)),style=MaterialTheme.typography.titleLarge)
                    Text(stringResource(R.string.fp_opening_balance)+": "+money(Money(account.openingMinor,account.currency)),style=MaterialTheme.typography.bodySmall)
                    if(account.id in reserveIds)Text(stringResource(R.string.goal_managed),style=MaterialTheme.typography.labelMedium)
                    else Row {
                        TextButton(onClick={renameAccount=account.id;name=label}){Text(stringResource(R.string.demo_edit))}
                        TextButton(onClick={change(JournalCommand.DeleteAccount(account.id)) { if(renameAccount==account.id){renameAccount=null;name=""} }}){Text(stringResource(R.string.demo_delete))}
                    }
                } }
            }
        }
        2 -> {
            var name by remember { mutableStateOf("") }
            var kind by remember { mutableStateOf(EntryKind.EXPENSE) }
            var parent by remember { mutableStateOf("") }
            var rename by remember { mutableStateOf<String?>(null) }
            var reassignSource by remember { mutableStateOf<String?>(null) }
            reassignSource?.let{sourceId->
                val source=book.categories.singleOrNull{it.id==sourceId}
                if(source!=null){
                    var targetId by remember(sourceId){mutableStateOf("")}
                    val candidates=if(targetId.isEmpty())emptyList()else runCatching{book.reassignmentCandidates(sourceId,targetId)}.getOrDefault(emptyList()).filter{it.id !in linkedEntryIds && it.id !in scheduledEntryIds}
                    AlertDialog(onDismissRequest={if(!pending)reassignSource=null},title={Text(stringResource(R.string.fp_category_reassign))},
                        text={Column(Modifier.verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(8.dp)){
                            Text(stringResource(R.string.fp_category_reassign_notice))
                            Pick(targetId,listOf("" to stringResource(R.string.demo_choose))+book.categories.filter{it.id!=sourceId&&it.kind==source.kind&&!it.archived}.map{it.id to book.categoryLabel(it.id)}){targetId=it}
                            Text(stringResource(R.string.fp_filter_count,candidates.size))
                            if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
                            writeMessage?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
                        }},
                        confirmButton={Button(onClick={change(JournalCommand.ReassignEntries(sourceId,targetId,candidates.map{it.id}.toSet())){reassignSource=null}},enabled=candidates.isNotEmpty()&&!pending&&!reviewRequired){Text(stringResource(R.string.demo_save))}},
                        dismissButton={TextButton(onClick={reassignSource=null},enabled=!pending){Text(stringResource(R.string.demo_cancel))}})
                }
            }
            val iconStore=LocalCategoryIcons.current
            var newIcon by remember { mutableStateOf("other") }
            var pickNewIcon by remember { mutableStateOf(false) }
            if(pickNewIcon) IconPickerDialog(newIcon,if(name.isBlank())stringResource(R.string.demo_categories) else name,{pickNewIcon=false},{key->newIcon=key;pickNewIcon=false})
            var iconTarget by remember { mutableStateOf<String?>(null) }
            iconTarget?.let{id->if(book.categories.any{it.id==id})CategoryIconDialog(id,book.categoryLabel(id)){iconTarget=null}}
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            if(rename == null) {
                Pick(kind.name,listOf(EntryKind.INCOME.name to kindLabel(EntryKind.INCOME),EntryKind.EXPENSE.name to kindLabel(EntryKind.EXPENSE))){kind=EntryKind.valueOf(it);parent=""}
                Pick(parent,listOf("" to stringResource(R.string.demo_no_parent))+book.categories.filter{it.kind==kind&&!it.archived}.map{it.id to book.categoryLabel(it.id)}){parent=it}
                OutlinedCard(onClick={pickNewIcon=true},modifier=Modifier.fillMaxWidth().testTag("new-category-icon")){
                    Row(Modifier.padding(12.dp),verticalAlignment=androidx.compose.ui.Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                        CategoryKeyBadge(newIcon);Text(stringResource(R.string.fp_icon_choose),Modifier.weight(1f))
                    }
                }
            }
            Button(onClick={
                val command=rename?.let{JournalCommand.RenameCategory(it,name)}?:JournalCommand.AddCategory(name,kind,parent.ifEmpty{null})
                change(command){if(command is JournalCommand.AddCategory)iconStore?.set(command.id,newIcon);name="";rename=null;newIcon="other"}
            }) {Text(stringResource(if(rename==null) R.string.demo_add_category else R.string.demo_save))}
            if(rename!=null) TextButton(onClick={rename=null;name=""}){Text(stringResource(R.string.demo_cancel))}
            Text(stringResource(R.string.fp_icon_hint),style=MaterialTheme.typography.bodySmall)
            book.categories.forEach { c ->
                val label = book.categoryLabel(c.id)
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {
                    Row(verticalAlignment=androidx.compose.ui.Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){CategoryBadge(c.id);Text(label,Modifier.weight(1f),style=MaterialTheme.typography.titleMedium)}
                    TextButton(onClick={iconTarget=c.id},modifier=Modifier.testTag("category-icon-${c.id}")){Text(stringResource(R.string.fp_icon_choose))}
                    Text(kindLabel(c.kind) + (if(c.archived) " · " + stringResource(R.string.demo_archived) else ""))
                    c.parentId?.let { Text("${stringResource(R.string.demo_parent)}: ${book.categoryLabel(it)}") }
                    if(book.entries.any{it.categoryId==c.id})OutlinedButton(onClick={error=false;writeMessage=null;reassignSource=c.id},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_category_reassign))}
                    Row {
                        TextButton(onClick={rename=c.id;name=label}){Text(stringResource(R.string.demo_edit))}
                        if(!c.archived) TextButton(onClick={change(JournalCommand.ArchiveCategory(c.id))}){Text(stringResource(R.string.demo_archive))}
                        else TextButton(onClick={change(JournalCommand.RestoreCategory(c.id))}){Text(stringResource(R.string.fp_category_restore))}
                        TextButton(onClick={change(JournalCommand.DeleteCategory(c.id))}){Text(stringResource(R.string.demo_delete))}
                    }
                } }
            }
        }
        3 -> {
            var name by remember { mutableStateOf("") }
            var category by remember { mutableStateOf("") }
            var required by remember { mutableStateOf(false) }
            var type by remember { mutableStateOf(FieldType.TEXT) }
            var options by remember { mutableStateOf("") }
            var renameField by remember { mutableStateOf<String?>(null) }
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            if(renameField==null) {
                Pick(category,listOf("" to stringResource(R.string.demo_choose))+book.categories.filterNot{it.archived}.map{it.id to book.categoryLabel(it.id)}){category=it}
                Pick(type.name,FieldType.entries.map{it.name to fieldLabel(it)}){type=FieldType.valueOf(it);options=""}
                if(type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT)) OutlinedTextField(options,{options=it.take(800)},label={Text(stringResource(R.string.field_options))},modifier=Modifier.fillMaxWidth())
                Row { Checkbox(required,{required=it});Text(stringResource(R.string.demo_required),Modifier.padding(top=14.dp)) }
            }
            Button(onClick={change(renameField?.let { JournalCommand.RenameField(it,name) } ?: JournalCommand.AddField(category,name,required,type,options)) { name="";renameField=null;options="" }}){Text(stringResource(if(renameField==null) R.string.demo_add_field else R.string.demo_save))}
            if(renameField!=null) TextButton(onClick={renameField=null;name=""}){Text(stringResource(R.string.demo_cancel))}
            book.fields.forEach { field ->
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {
                    Text(field.label,style=MaterialTheme.typography.titleMedium)
                    Text(book.categoryLabel(field.categoryId) + " · " + fieldLabel(field.type))
                    if(field.type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT)) Text(field.options.joinToString(" · "))
                    if(field.required) Text(stringResource(R.string.demo_required))
                    if(field.archived) Text(stringResource(R.string.demo_archived))
                    Row {
                        TextButton(onClick={renameField=field.id;name=field.label}){Text(stringResource(R.string.demo_edit))}
                        if(!field.archived) TextButton(onClick={change(JournalCommand.ArchiveField(field.id))}){Text(stringResource(R.string.demo_archive))}
                        TextButton(onClick={change(JournalCommand.DeleteField(field.id))}){Text(stringResource(R.string.demo_delete))}
                    }
                } }
            }
        }
        4 -> {
            if(book.audit.isEmpty()) Text(stringResource(R.string.audit_empty))
            var correctionIndex by remember { mutableStateOf<Int?>(null) }
            correctionIndex?.let{index->
                val event=book.audit.getOrNull(index)
                if(event!=null)AlertDialog(onDismissRequest={if(!pending)correctionIndex=null},title={Text(stringResource(R.string.fp_audit_correct))},
                    text={Column(verticalArrangement=Arrangement.spacedBy(8.dp)){
                        Text(stringResource(R.string.fp_audit_correct_notice))
                        event.before?.let{Text(stringResource(R.string.audit_before,money(it.amount)))}
                        if(error)Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
                        writeMessage?.let{Text(stringResource(it),color=MaterialTheme.colorScheme.error)}
                    }},
                    confirmButton={Button(onClick={change(JournalCommand.CorrectFromAudit(index,event.entryId)){correctionIndex=null}},enabled=!pending&&!reviewRequired,modifier=Modifier.testTag("audit-correct-confirm")){Text(stringResource(R.string.demo_save))}},
                    dismissButton={TextButton(onClick={correctionIndex=null},enabled=!pending){Text(stringResource(R.string.demo_cancel))}})
            }
            val latest=book.audit.withIndex().associate{it.value.entryId to it.index}
            book.audit.indices.reversed().forEach { index ->
                val event=book.audit[index]
                val canCorrect=latest[event.entryId]==index && event.action!=AuditAction.CREATE && event.before?.kind!=EntryKind.REFUND && book.entries.none{it.refundOf==event.entryId} && event.entryId !in linkedEntryIds && event.entryId !in scheduledEntryIds && !event.entryId.startsWith("scheduled:")
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(4.dp)) {
                    Text(auditLabel(event.action),style=MaterialTheme.typography.titleMedium)
                    Text(event.at.toString(),style=MaterialTheme.typography.bodySmall)
                    event.before?.let { Text(stringResource(R.string.audit_before,money(it.amount))) }
                    event.after?.let { Text(stringResource(R.string.audit_after,money(it.amount))) }
                    if(event.beforeFields!=event.afterFields) Text(stringResource(R.string.audit_fields_changed))
                    if(canCorrect)TextButton(onClick={error=false;writeMessage=null;correctionIndex=index},enabled=!pending&&!reviewRequired,modifier=Modifier.testTag("audit-correct-$index")){Text(stringResource(R.string.fp_audit_correct))}
                } }
            }
        }
    }
}
@Composable private fun Pick(value: String, items: List<Pair<String,String>>, onPick: (String)->Unit) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        OutlinedButton(onClick={expanded=true},modifier=Modifier.fillMaxWidth()){Text(items.firstOrNull{it.first==value}?.second ?: stringResource(R.string.demo_choose))}
        DropdownMenu(expanded=expanded,onDismissRequest={expanded=false}) {
            items.forEach{ (id,label)-> DropdownMenuItem(text={Text(label)},onClick={expanded=false;onPick(id)}) }
        }
    }
}
@Composable private fun EntryEditor(book: DemoBook, editing: Entry?, defaultKind: EntryKind,reserveIds:Set<String>, saving:Boolean=false, onCancel:()->Unit, onSave:(Entry,Map<String,String>)->Unit) {
    val draftId=remember { editing?.id?:UUID.randomUUID().toString() }
    var kind by remember { mutableStateOf(editing?.kind ?: defaultKind) }
    val ordinary=book.accounts.filter{it.id !in reserveIds}
    if(ordinary.isEmpty()){
        Text(stringResource(R.string.fp_no_wallet))
        TextButton(onClick=onCancel){Text(stringResource(R.string.demo_cancel))}
        return
    }
    var account by remember { mutableStateOf(editing?.accountId?.takeIf{id->ordinary.any{it.id==id}} ?: ordinary.first().id) }
    var category by remember { mutableStateOf(editing?.categoryId.orEmpty()) }
    var dest by remember { mutableStateOf(editing?.destinationId.orEmpty()) }
    var amount by remember { mutableStateOf(editing?.amount?.let(::decimal).orEmpty()) }
    var date by remember { mutableStateOf(editing?.date?.toString() ?: LocalDate.now().toString()) }
    var inputs by remember { mutableStateOf(editing?.let{book.values[it.id]}.orEmpty()) }
    var invalid by remember { mutableStateOf(false) }
    val currency = book.accounts.first{it.id==account}.currency
    val activeFields = book.fields.filter{it.categoryId==category&&!it.archived&&kind!=EntryKind.TRANSFER}
    val parsedAmount=remember(amount,currency){runCatching{DemoBook.parseAmount(amount,currency)}.getOrNull()}
    val parsedDate=remember(date){runCatching{LocalDate.parse(date)}.getOrNull()}
    val draft=remember(draftId,kind,account,category,dest,parsedAmount,parsedDate){
        if(parsedAmount!=null&&parsedDate!=null)runCatching{
            Entry(draftId,kind,account,parsedAmount,parsedDate,if(kind==EntryKind.TRANSFER)null else category,
                if(kind==EntryKind.TRANSFER)dest else null)
        }.getOrNull()else null
    }
    val matches=remember(book,draft){if(draft!=null)EntryReview.duplicates(book,draft)else emptyList()}
    var separateConfirmed by remember(draft,matches){mutableStateOf(false)}
    val suggestion=remember(book,editing,kind,account,parsedAmount,parsedDate){
        if(editing==null&&parsedAmount!=null&&parsedDate!=null)EntryReview.suggest(book,kind,account,parsedAmount,parsedDate)else null
    }
    var pasteOpen by remember{mutableStateOf(false)}
    var pasted by remember{mutableStateOf("")}
    var pasteError by remember{mutableStateOf(false)}
    ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(8.dp)) {
        Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(6.dp)){
            EntryKind.entries.filter{it!=EntryKind.REFUND}.forEach{choice->FilterChip(selected=kind==choice,onClick={if(kind!=choice){kind=choice;category="";dest=""}},label={Text(kindLabel(choice))},modifier=Modifier.testTag("entry-kind-${choice.name}"))}
        }
        OutlinedTextField(amount,{amount=it.take(18)},label={Text("${stringResource(R.string.demo_amount)} ($currency)")},textStyle=MaterialTheme.typography.headlineMedium,keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Decimal),singleLine=true,modifier=Modifier.fillMaxWidth().testTag("entry-amount"))
        if(editing==null){
            TextButton(onClick={pasteOpen=!pasteOpen;pasted="";pasteError=false},enabled=!saving){Text(stringResource(R.string.fp_review_paste))}
            if(pasteOpen){
                Text(stringResource(R.string.fp_review_paste_notice),style=MaterialTheme.typography.bodySmall)
                OutlinedTextField(pasted,{pasted=it.take(100);pasteError=false},singleLine=true,label={Text("EXPENSE 12.34 AZN 2025-01-01")},modifier=Modifier.fillMaxWidth().testTag("review-paste"))
                OutlinedButton(onClick={
                    try{
                        val value=EntryReview.parsePasted(pasted)
                        require(value.amount.currency==currency)
                        kind=value.kind;amount=decimal(value.amount);date=value.date.toString();category="";dest="";inputs=emptyMap()
                        pasted="";pasteOpen=false;pasteError=false
                    }catch(_:IllegalArgumentException){pasteError=true}catch(_:ArithmeticException){pasteError=true}
                },enabled=!saving,modifier=Modifier.fillMaxWidth().testTag("review-paste-apply")){Text(stringResource(R.string.fp_data_preview))}
                if(pasteError)Text(stringResource(R.string.fp_review_paste_invalid),color=MaterialTheme.colorScheme.error)
            }
        }
        Text(stringResource(R.string.demo_accounts),style=MaterialTheme.typography.labelMedium)
        Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(6.dp)){
            ordinary.forEach{wallet->FilterChip(selected=account==wallet.id,onClick={account=wallet.id;dest=""},label={Text(book.accountLabel(wallet.id)+" · "+wallet.currency)},modifier=Modifier.testTag("entry-wallet-${wallet.id}"))}
        }
        if(kind==EntryKind.TRANSFER) {
            Pick(dest,listOf("" to stringResource(R.string.demo_choose))+ordinary.filter{it.id!=account&&it.currency==currency}.map{it.id to book.accountLabel(it.id)}){dest=it}
        } else {
            if(suggestion!=null&&category!=suggestion.categoryId){
                OutlinedButton(onClick={category=suggestion.categoryId},enabled=!saving,modifier=Modifier.fillMaxWidth().testTag("review-suggestion")){
                    Text(stringResource(R.string.fp_review_suggest,book.categoryLabel(suggestion.categoryId),suggestion.sampleCount))
                }
            }
            QuickCategoryPicker(book,category,book.categories.filter{it.kind==kind&&(!it.archived||it.id==editing?.categoryId)}){category=it}
        }
        val context=LocalContext.current
        OutlinedButton(onClick={
            val chosen=runCatching{LocalDate.parse(date)}.getOrDefault(LocalDate.now())
            android.app.DatePickerDialog(context,{_,year,month,day->date=LocalDate.of(year,month+1,day).toString()},chosen.year,chosen.monthValue-1,chosen.dayOfMonth).show()
        },modifier=Modifier.fillMaxWidth().heightIn(min=48.dp).testTag("entry-date")){
            Icon(painterResource(R.drawable.fp_action_calendar),null);Spacer(Modifier.width(8.dp));Text(stringResource(R.string.demo_date)+": "+date)
        }
        activeFields.forEach { field ->
            val label=field.label+if(field.required) " *" else ""
            when(field.type) {
                FieldType.BOOLEAN -> {
                    Text(label)
                    val choices = listOf(
                        "" to stringResource(R.string.demo_choose),
                        "true" to stringResource(R.string.field_yes),
                        "false" to stringResource(R.string.field_no)
                    )
                    Pick(inputs[field.id].orEmpty(), choices) { selected ->
                        inputs = inputs + (field.id to selected)
                    }
                }
                FieldType.SELECT -> {
                    Text(label)
                    Pick(inputs[field.id].orEmpty(),listOf("" to stringResource(R.string.demo_choose))+field.options.map{it to it}){inputs=inputs+(field.id to it)}
                }
                FieldType.MULTI_SELECT -> {
                    Text(label)
                    val selected=inputs[field.id].orEmpty().split('|').filter{it.isNotEmpty()}.toSet()
                    field.options.forEach{option->
                        Row(verticalAlignment=Alignment.CenterVertically){
                            Checkbox(option in selected,{checked->
                                val next=if(checked)selected+option else selected-option
                                val encoded=field.options.filter{it in next}.joinToString("|")
                                if(encoded.length<=160)inputs=inputs+(field.id to encoded)
                            })
                            Text(option)
                        }
                    }
                }
                FieldType.RATING -> {
                    Text(label)
                    Pick(inputs[field.id].orEmpty(),listOf("" to stringResource(R.string.demo_choose))+(1..5).map{it.toString() to it.toString()}){inputs=inputs+(field.id to it)}
                }
                FieldType.DATE_TIME -> OutlinedTextField(inputs[field.id].orEmpty(),{inputs=inputs+(field.id to it.take(16))},label={Text(label+" (YYYY-MM-DDTHH:mm)")},singleLine=true,modifier=Modifier.fillMaxWidth())
                FieldType.AMOUNT -> OutlinedTextField(inputs[field.id].orEmpty(),{inputs=inputs+(field.id to it.take(32))},label={Text(label+" (12.34 AZN)")},singleLine=true,modifier=Modifier.fillMaxWidth())
                FieldType.URL -> OutlinedTextField(inputs[field.id].orEmpty(),{inputs=inputs+(field.id to it.take(160))},label={Text(label+" (https://)")},singleLine=true,keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Uri),modifier=Modifier.fillMaxWidth())
                FieldType.NOTES -> OutlinedTextField(inputs[field.id].orEmpty(),{inputs=inputs+(field.id to it.take(160))},label={Text(label)},minLines=2,modifier=Modifier.fillMaxWidth())
                else -> OutlinedTextField(inputs[field.id].orEmpty(),{v->inputs=inputs+(field.id to v.take(160))},label={Text(label+if(field.type==FieldType.DATE) " (YYYY-MM-DD)" else "")},keyboardOptions=KeyboardOptions(keyboardType=if(field.type==FieldType.NUMBER) KeyboardType.Decimal else KeyboardType.Text),modifier=Modifier.fillMaxWidth())
            }
        }
        if(matches.isNotEmpty()){
            Text(stringResource(R.string.fp_review_duplicate,matches.size),color=MaterialTheme.colorScheme.error)
            matches.take(3).forEach{match->
                Text(match.date.toString()+" · "+money(match.amount)+" · "+(match.categoryId?.let{book.categoryLabel(it)}?:kindLabel(match.kind)),style=MaterialTheme.typography.bodySmall)
            }
            Row(verticalAlignment=Alignment.CenterVertically){
                Checkbox(separateConfirmed,{separateConfirmed=it},enabled=!saving,modifier=Modifier.testTag("review-separate"))
                Text(stringResource(R.string.fp_review_separate))
            }
        }
        if(invalid) Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
        Row {
            Button(onClick={
                try {
                    val e=Entry(draftId,kind,account,DemoBook.parseAmount(amount,currency),LocalDate.parse(date),if(kind==EntryKind.TRANSFER)null else category,if(kind==EntryKind.TRANSFER)dest else null)
                    require(EntryReview.duplicates(book,e).isEmpty()||separateConfirmed)
                    onSave(e,inputs.filterKeys{id->activeFields.any{it.id==id}})
                    invalid=false
                } catch (_: Exception) {invalid=true}
            },enabled=!saving&&(matches.isEmpty()||separateConfirmed),modifier=Modifier.weight(1f).heightIn(min=52.dp).testTag("entry-save")){Text(stringResource(R.string.demo_save))}
            TextButton(onClick=onCancel,enabled=!saving){Text(stringResource(R.string.demo_cancel))}
        }
    } }
}
