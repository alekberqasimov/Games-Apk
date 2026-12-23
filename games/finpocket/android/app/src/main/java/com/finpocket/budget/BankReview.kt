package com.finpocket.budget

import androidx.compose.runtime.*
import androidx.compose.material3.*
import androidx.compose.foundation.layout.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource

internal data class BankAmount(val minor:Long,val currency:String)
internal object BankParser {
    private val deny=Regex("""otp|password|passcode|verification|confirm|approve|pin\b|cvv|cvc|3d.secure|code|код|парол|подтвер|отклон|отказ|declin|fail|pending|request|unsuccessful|cancel|отмен|təsdiq|şifrə|kod|uğursuz|imtina|ləğv|sorğu|təklif|cashback offer""", RegexOption.IGNORE_CASE)
    private val debit=Regex("""paid|purchase|payment|spent|debited|оплат|покупк|списан|расход|ödəniş|alış|məxaric|silindi|çıxarış""",RegexOption.IGNORE_CASE)
    private val credit=Regex("""received|credited|refund|поступ|зачисл|возврат|mədaxil|daxil oldu|geri qaytar""",RegexOption.IGNORE_CASE)
    private val money=Regex("""(?<![\d.,])(\d{1,8})(?:[.,](\d{1,2}))?\s*(AZN|₼|USD|EUR)(?!\p{L})""",RegexOption.IGNORE_CASE)
    fun parse(text:String):BankAmount? {
        if(text.length !in 1..1024 || deny.containsMatchIn(text))return null
        val line=text.split(Regex("""balance|баланс|остаток|balans|qalıq""",RegexOption.IGNORE_CASE),limit=2)[0]
        val out=debit.containsMatchIn(line)
        if(out==credit.containsMatchIn(line))return null
        val m=money.findAll(line).singleOrNull()?.groupValues?:return null
        val value=m[1].toLong()*100+m[2].padEnd(2,'0').toLong()
        if(value==0L)return null
        return BankAmount(if(out)-value else value,m[3].uppercase().replace("₼","AZN"))
    }
}

internal object BankReview {
    val names=mapOf("az.kapitalbank.mbanking" to "Birbank","iba.mobilbank" to "ABB mobile",NotificationSourceConfig.GOOGLE_WALLET_PACKAGE to "Google Wallet")
    val selected=mutableStateListOf<String>()
    var active by mutableStateOf(false)
        private set
    private var since=0L
    data class Row(val source:String,val amount:BankAmount,val time:Long,val id:Int)
    val rows=mutableStateListOf<Row>()
    fun stop(){active=false;rows.clear();selected.clear()}
    fun start(){if(selected.isNotEmpty()){since=System.currentTimeMillis();active=true}}
    fun accept(pkg:String,time:Long,id:Int,body:()->String){
        if(!active||time<since||pkg !in selected)return
        val source=names[pkg]?:return
        val amount=BankParser.parse(body())?:return
        val item=Row(source,amount,time,id)
        if(rows.any{it.source==source&&it.id==id&&it.amount==amount&&kotlin.math.abs(time-it.time)<30000})return
        rows.add(0,item)
        if(rows.size>20)rows.removeAt(20)
    }
}

@Composable internal fun BankPanel(c:NotificationProbeController){
    val state=BankReview
    state.names.forEach{(pkg,name)->
        Row(Modifier.fillMaxWidth(),verticalAlignment=androidx.compose.ui.Alignment.CenterVertically){
            Text(name,Modifier.weight(1f))
            Switch(pkg in state.selected,{if(it)state.selected.add(pkg) else state.selected.remove(pkg)},enabled=!state.active)
        }
    }
    if(state.active){
        Button(onClick={state.stop()}){Text(stringResource(R.string.bank_stop))}
        state.rows.toList().forEach{row->
            val v=kotlin.math.abs(row.amount.minor)
            val sign=if(row.amount.minor<0)"−" else "+"
            val time=java.text.SimpleDateFormat("HH:mm",java.util.Locale.ROOT).format(java.util.Date(row.time))
            Text("$time  "+row.source+"  $sign"+(v/100)+"."+(v%100).toString().padStart(2,'0')+" "+row.amount.currency)
            TextButton(onClick={state.rows.remove(row)}){Text(stringResource(R.string.bank_remove))}
        }
    }else{
        Text(stringResource(R.string.fp_probe_no_capture),Modifier.testTag("probe-no-capture"))
        Button(onClick={c.refresh();if(c.granted&&c.consent&&NotificationProbeConnection.connected)state.start()},
            enabled=c.consent&&c.granted&&NotificationProbeConnection.connected&&state.selected.isNotEmpty()){
            Text(stringResource(R.string.bank_start))
        }
    }
}
