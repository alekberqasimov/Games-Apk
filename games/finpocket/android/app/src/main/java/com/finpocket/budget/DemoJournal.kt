package com.finpocket.budget

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import java.math.BigDecimal
import java.time.LocalDate
import java.time.YearMonth
import java.util.Currency
import java.util.UUID

@Composable private fun DemoBook.accountLabel(id: String): String = accountNames[id] ?: when(id) {
    "cash" -> stringResource(R.string.demo_cash)
    "card" -> stringResource(R.string.demo_card)
    "usd" -> stringResource(R.string.demo_usd)
    else -> id
}
@Composable private fun DemoBook.categoryLabel(id: String): String = categoryNames[id] ?: when(id) {
    "salary" -> stringResource(R.string.demo_salary)
    "food" -> stringResource(R.string.demo_food)
    "other" -> stringResource(R.string.demo_other)
    else -> id
}
@Composable private fun kindLabel(kind: EntryKind): String = stringResource(when(kind) {
    EntryKind.INCOME -> R.string.demo_income
    EntryKind.EXPENSE -> R.string.demo_expense
    EntryKind.TRANSFER -> R.string.demo_transfer
})
private fun decimal(m: Money): String = BigDecimal.valueOf(m.minor, Currency.getInstance(m.currency).defaultFractionDigits).toPlainString()
private fun money(m: Money): String = "${decimal(m)} ${m.currency}"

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
@Composable internal fun DemoJournal(book: DemoBook, update: (DemoBook) -> Unit) {
    var section by remember { mutableIntStateOf(0) }
    var editor by remember { mutableStateOf(false) }
    var editing by remember { mutableStateOf<Entry?>(null) }
    var error by remember { mutableStateOf(false) }
    fun change(block: () -> DemoBook) {
        try { update(block()); error = false } catch (_: IllegalArgumentException) { error = true } catch (_: ArithmeticException) { error = true }
    }
    Text(stringResource(R.string.demo_notice), color = MaterialTheme.colorScheme.error)
    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        listOf(R.string.journal,R.string.demo_accounts,R.string.demo_categories,R.string.demo_fields).forEachIndexed { i, label ->
            FilterChip(selected = section == i, onClick = { section = i; editor = false; error = false }, label = { Text(stringResource(label), style = MaterialTheme.typography.labelSmall) }, modifier = Modifier.weight(1f))
        }
    }
    if (error) Text(stringResource(R.string.demo_invalid), color = MaterialTheme.colorScheme.error)
    when(section) {
        0 -> {
            Button(onClick = { editing = null; editor = true }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.demo_add_entry)) }
            if(editor) key(editing?.id ?: "new") {
                EntryEditor(book,editing,onCancel={editor=false},onSave={ e, fields ->
                    change { book.putEntry(e,fields).also { editor=false } }
                })
            }
            if(book.entries.isEmpty()) Text(stringResource(R.string.demo_no_entries))
            book.entries.sortedByDescending { it.date }.forEach { entry ->
                ElevatedCard(Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text("${kindLabel(entry.kind)} · ${money(entry.amount)}",style=MaterialTheme.typography.titleMedium)
                        val destination = entry.destinationId
                        val category = entry.categoryId
                        Text(if(destination != null) "${book.accountLabel(entry.accountId)} → ${book.accountLabel(destination)}" else "${book.accountLabel(entry.accountId)} · ${category?.let { book.categoryLabel(it) } ?: ""}")
                        Text(entry.date.toString())
                        book.values[entry.id].orEmpty().forEach { (id,value) ->
                            book.fields.firstOrNull { it.id == id }?.let { Text("${it.label}: $value") }
                        }
                        Row {
                            TextButton(onClick={editing=entry; editor=true}) {Text(stringResource(R.string.demo_edit))}
                            TextButton(onClick={change { book.deleteEntry(entry.id) }; if(editing?.id==entry.id) editor=false}) {Text(stringResource(R.string.demo_delete))}
                        }
                    }
                }
            }
        }
        1 -> {
            var name by remember { mutableStateOf("") }
            var currency by remember { mutableStateOf("AZN") }
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            Pick(currency,listOf("AZN" to "AZN","USD" to "USD","EUR" to "EUR")){currency=it}
            Button(onClick={change { book.addAccount(name,currency).also { name="" } }}){Text(stringResource(R.string.demo_add_account))}
            book.accounts.forEach { account ->
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {Text(book.accountLabel(account.id));Text(money(book.ledger.balance(account.id)),style=MaterialTheme.typography.titleLarge)} }
            }
        }
        2 -> {
            var name by remember { mutableStateOf("") }
            var kind by remember { mutableStateOf(EntryKind.EXPENSE) }
            var parent by remember { mutableStateOf("") }
            var rename by remember { mutableStateOf<String?>(null) }
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            if(rename == null) {
                Pick(kind.name,listOf(EntryKind.INCOME.name to kindLabel(EntryKind.INCOME),EntryKind.EXPENSE.name to kindLabel(EntryKind.EXPENSE))){kind=EntryKind.valueOf(it);parent=""}
                Pick(parent,listOf("" to stringResource(R.string.demo_no_parent))+book.categories.filter{it.kind==kind&&!it.archived}.map{it.id to book.categoryLabel(it.id)}){parent=it}
            }
            Button(onClick={change { (rename?.let { book.renameCategory(it,name) } ?: book.addCategory(name,kind,parent.ifEmpty{null})).also { name="";rename=null } }}) {Text(stringResource(if(rename==null) R.string.demo_add_category else R.string.demo_save))}
            if(rename!=null) TextButton(onClick={rename=null;name=""}){Text(stringResource(R.string.demo_cancel))}
            book.categories.forEach { c ->
                val label = book.categoryLabel(c.id)
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {
                    Text(label,style=MaterialTheme.typography.titleMedium)
                    Text(kindLabel(c.kind) + (if(c.archived) " · " + stringResource(R.string.demo_archived) else ""))
                    c.parentId?.let { Text("${stringResource(R.string.demo_parent)}: ${book.categoryLabel(it)}") }
                    Row {
                        TextButton(onClick={rename=c.id;name=label}){Text(stringResource(R.string.demo_edit))}
                        if(!c.archived) TextButton(onClick={change{book.archiveCategory(c.id)}}){Text(stringResource(R.string.demo_archive))}
                        TextButton(onClick={change{book.deleteCategory(c.id)}}){Text(stringResource(R.string.demo_delete))}
                    }
                } }
            }
        }
        3 -> {
            var name by remember { mutableStateOf("") }
            var category by remember { mutableStateOf("") }
            var required by remember { mutableStateOf(false) }
            OutlinedTextField(name,{name=it.take(48)},label={Text(stringResource(R.string.demo_name))},singleLine=true,modifier=Modifier.fillMaxWidth())
            Pick(category,listOf("" to stringResource(R.string.demo_choose))+book.categories.filterNot{it.archived}.map{it.id to book.categoryLabel(it.id)}){category=it}
            Row { Checkbox(required,{required=it});Text(stringResource(R.string.demo_required),Modifier.padding(top=14.dp)) }
            Button(onClick={change{book.addField(category,name,required).also{name=""}}}){Text(stringResource(R.string.demo_add_field))}
            book.fields.forEach { field ->
                ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp)) {
                    Text(field.label,style=MaterialTheme.typography.titleMedium)
                    Text(book.categoryLabel(field.categoryId))
                    if(field.required) Text(stringResource(R.string.demo_required))
                    if(field.archived) Text(stringResource(R.string.demo_archived))
                    Row {
                        if(!field.archived) TextButton(onClick={change{book.archiveField(field.id)}}){Text(stringResource(R.string.demo_archive))}
                        TextButton(onClick={change{book.deleteField(field.id)}}){Text(stringResource(R.string.demo_delete))}
                    }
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
@Composable private fun EntryEditor(book: DemoBook, editing: Entry?, onCancel:()->Unit, onSave:(Entry,Map<String,String>)->Unit) {
    var kind by remember { mutableStateOf(editing?.kind ?: EntryKind.EXPENSE) }
    var account by remember { mutableStateOf(editing?.accountId ?: book.accounts.first().id) }
    var category by remember { mutableStateOf(editing?.categoryId.orEmpty()) }
    var dest by remember { mutableStateOf(editing?.destinationId.orEmpty()) }
    var amount by remember { mutableStateOf(editing?.amount?.let(::decimal).orEmpty()) }
    var date by remember { mutableStateOf(editing?.date?.toString() ?: LocalDate.now().toString()) }
    var inputs by remember { mutableStateOf(editing?.let{book.values[it.id]}.orEmpty()) }
    var invalid by remember { mutableStateOf(false) }
    val currency = book.accounts.first{it.id==account}.currency
    val activeFields = book.fields.filter{it.categoryId==category&&!it.archived&&kind!=EntryKind.TRANSFER}
    ElevatedCard(Modifier.fillMaxWidth()) { Column(Modifier.padding(12.dp),verticalArrangement=Arrangement.spacedBy(8.dp)) {
        Pick(kind.name,EntryKind.entries.map{it.name to kindLabel(it)}){kind=EntryKind.valueOf(it);category="";dest=""}
        Pick(account,book.accounts.map{it.id to "${book.accountLabel(it.id)} (${it.currency})"}){account=it;dest=""}
        if(kind==EntryKind.TRANSFER) {
            Pick(dest,listOf("" to stringResource(R.string.demo_choose))+book.accounts.filter{it.id!=account&&it.currency==currency}.map{it.id to book.accountLabel(it.id)}){dest=it}
        } else {
            Pick(category,listOf("" to stringResource(R.string.demo_choose))+book.categories.filter{it.kind==kind&&(!it.archived||it.id==editing?.categoryId)}.map{it.id to book.categoryLabel(it.id)}){category=it}
        }
        OutlinedTextField(amount,{amount=it.take(18)},label={Text("${stringResource(R.string.demo_amount)} ($currency)")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Decimal),singleLine=true,modifier=Modifier.fillMaxWidth())
        OutlinedTextField(date,{date=it.take(10)},label={Text(stringResource(R.string.demo_date))},singleLine=true,modifier=Modifier.fillMaxWidth())
        activeFields.forEach { field ->
            OutlinedTextField(inputs[field.id].orEmpty(),{v->inputs=inputs+(field.id to v.take(160))},label={Text(field.label+if(field.required) " *" else "")},modifier=Modifier.fillMaxWidth())
        }
        if(invalid) Text(stringResource(R.string.demo_invalid),color=MaterialTheme.colorScheme.error)
        Row {
            Button(onClick={
                try {
                    val e=Entry(editing?.id?:UUID.randomUUID().toString(),kind,account,DemoBook.parseAmount(amount,currency),LocalDate.parse(date),if(kind==EntryKind.TRANSFER)null else category,if(kind==EntryKind.TRANSFER)dest else null)
                    onSave(e,inputs.filterKeys{id->activeFields.any{it.id==id}})
                    invalid=false
                } catch (_: Exception) {invalid=true}
            }){Text(stringResource(R.string.demo_save))}
            TextButton(onClick=onCancel){Text(stringResource(R.string.demo_cancel))}
        }
    } }
}
