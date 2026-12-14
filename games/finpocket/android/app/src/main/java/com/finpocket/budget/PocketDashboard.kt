package com.finpocket.budget

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.*
import java.time.YearMonth
import java.time.format.DateTimeFormatter
import androidx.compose.ui.platform.LocalConfiguration

@Composable internal fun PocketDashboard(
    book: DemoBook, onJournal: () -> Unit, onQuick: (EntryKind) -> Unit,
    onSample: (() -> Unit)? = null, analyticsOnly: Boolean = false
) {
    val currencies = book.accounts.map { it.currency }.distinct().sorted()
    var selected by remember { mutableStateOf(if ("AZN" in currencies) "AZN" else currencies.first()) }
    val currency = selected.takeIf { it in currencies } ?: currencies.first()
    var period by remember { mutableStateOf(YearMonth.now()) }
    val ledger = book.ledger
    val total = book.accounts.filter { it.currency == currency }.fold(Money(0,currency)) { acc, account -> acc + ledger.balance(account.id) }
    val totals = ledger.totals(currency,period.atDay(1),period.plusMonths(1).atDay(1))
    val locale = LocalConfiguration.current.locales[0]
    val month = period.format(DateTimeFormatter.ofPattern("LLLL yyyy",locale))
    val positive = MaterialTheme.colorScheme.primary
    val negative = MaterialTheme.colorScheme.error
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
        currencies.forEach { code ->
            FilterChip(selected=currency==code,onClick={selected=code},label={Text(code)})
        }
    }
    if(!analyticsOnly) {
        Card(Modifier.fillMaxWidth(),shape=RoundedCornerShape(26.dp),colors=CardDefaults.cardColors(containerColor=Color(0xFF174735),contentColor=Color.White)) {
            Column(Modifier.padding(22.dp),verticalArrangement=Arrangement.spacedBy(12.dp)) {
                Text(stringResource(R.string.balance),color=Color(0xFFC2E2D2),style=MaterialTheme.typography.labelLarge)
                Text(money(total),style=MaterialTheme.typography.headlineLarge,fontWeight=FontWeight.SemiBold)
                HorizontalDivider(color=Color(0xFF517462))
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(12.dp)) {
                    Column(Modifier.weight(1f)) { Text(stringResource(R.string.demo_accounts),color=Color(0xFFC2E2D2),style=MaterialTheme.typography.labelMedium);Text(book.accounts.count{it.currency==currency}.toString(),style=MaterialTheme.typography.titleLarge) }
                    Column(Modifier.weight(1f)) { Text(stringResource(R.string.dashboard_count),color=Color(0xFFC2E2D2),style=MaterialTheme.typography.labelMedium);Text(book.entries.count{it.amount.currency==currency}.toString(),style=MaterialTheme.typography.titleLarge) }
                }
            }
        }
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)) {
            listOf(EntryKind.INCOME to "+",EntryKind.EXPENSE to "−",EntryKind.TRANSFER to "↔").forEach { (kind,symbol) ->
                OutlinedCard(onClick={onQuick(kind)},modifier=Modifier.weight(1f),shape=RoundedCornerShape(18.dp)) {
                    Column(Modifier.fillMaxWidth().padding(vertical=14.dp,horizontal=5.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(5.dp)) {
                        Text(symbol,style=MaterialTheme.typography.headlineSmall,color=if(kind==EntryKind.EXPENSE) negative else positive)
                        Text(kindLabel(kind),style=MaterialTheme.typography.labelMedium)
                    }
                }
            }
        }
    }
    Card(Modifier.fillMaxWidth(),colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surface)) {
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(14.dp)) {
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.SpaceBetween) {
                IconButton(onClick={period=period.minusMonths(1)},enabled=period.year>1900 || period.monthValue>1) { Text("‹",style=MaterialTheme.typography.headlineMedium) }
                Text(month,style=MaterialTheme.typography.titleMedium,fontWeight=FontWeight.SemiBold,modifier=Modifier.weight(1f),textAlign=androidx.compose.ui.text.style.TextAlign.Center)
                IconButton(onClick={period=period.plusMonths(1)},enabled=period.year<2100 || period.monthValue<12) { Text("›",style=MaterialTheme.typography.headlineMedium) }
            }
            val max = maxOf(1L,totals.income.minor,totals.expenses.minor)
            AmountBar(stringResource(R.string.demo_income),money(totals.income),totals.income.minor.toFloat()/max.toFloat(),positive)
            AmountBar(stringResource(R.string.demo_expense),money(totals.expenses),totals.expenses.minor.toFloat()/max.toFloat(),negative)
            HorizontalDivider()
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                Text(stringResource(R.string.dashboard_net),Modifier.weight(1f),style=MaterialTheme.typography.bodyMedium)
                Text(money(totals.net),fontWeight=FontWeight.SemiBold,color=if(totals.net.minor<0) negative else positive)
            }
        }
    }
    if(!analyticsOnly) {
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
            Text(stringResource(R.string.dashboard_recent),Modifier.weight(1f),style=MaterialTheme.typography.titleLarge)
            TextButton(onClick=onJournal){Text(stringResource(R.string.dashboard_all))}
        }
        val recent = book.entries.filter{it.amount.currency==currency}.sortedByDescending{it.date}.take(5)
        if(recent.isEmpty()) {
            Text(stringResource(R.string.demo_no_entries),color=MaterialTheme.colorScheme.onSurfaceVariant)
            if(onSample!=null) OutlinedButton(onClick=onSample,modifier=Modifier.fillMaxWidth().testTag("sample-load")){Text(stringResource(R.string.dashboard_sample))}
        } else Card(colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surface)) {
            Column(Modifier.padding(horizontal=14.dp)) {
                recent.forEachIndexed { index,e ->
                    Row(Modifier.fillMaxWidth().padding(vertical=13.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)) {
                        val tint=if(e.kind==EntryKind.EXPENSE) negative else positive
                        Surface(shape=RoundedCornerShape(12.dp),color=MaterialTheme.colorScheme.surfaceVariant) {
                            Text(when(e.kind){EntryKind.INCOME->"+";EntryKind.EXPENSE->"−";EntryKind.TRANSFER->"↔"},Modifier.padding(12.dp),color=tint,fontWeight=FontWeight.Bold)
                        }
                        Column(Modifier.weight(1f)) {
                            Text(e.categoryId?.let{book.categoryLabel(it)}?:kindLabel(e.kind),style=MaterialTheme.typography.titleSmall)
                            Text(book.accountLabel(e.accountId)+" · "+e.date.toString(),style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Text((when(e.kind){EntryKind.INCOME->"+";EntryKind.EXPENSE->"−";EntryKind.TRANSFER->""})+money(e.amount),style=MaterialTheme.typography.labelLarge,color=tint)
                    }
                    if(index<recent.lastIndex) HorizontalDivider()
                }
            }
        }
    }
}
@Composable private fun AmountBar(label: String, amount: String, fraction: Float, color: Color) {
    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
        Text(label,Modifier.weight(1f),style=MaterialTheme.typography.bodyMedium)
        Text(amount,style=MaterialTheme.typography.titleSmall,fontWeight=FontWeight.SemiBold)
    }
    Box(Modifier.fillMaxWidth().height(8.dp).background(MaterialTheme.colorScheme.surfaceVariant,RoundedCornerShape(8.dp))) {
        Box(Modifier.fillMaxWidth(fraction.coerceIn(0f,1f)).fillMaxHeight().background(color,RoundedCornerShape(8.dp)))
    }
}
