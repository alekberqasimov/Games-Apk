package com.finpocket.budget

import android.net.Uri
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import com.finpocket.budget.domain.CalendarSnapshot
import com.finpocket.budget.storage.LogicalBackup

internal enum class DataMode { RESTORE, CSV_IMPORT, CSV_EXPORT }
internal data class DataPreview(val digest:ByteArray,val before:CalendarSnapshot,val summary:LogicalBackup.Summary?=null,val additions:Int=0,val duplicates:Int=0,val rows:List<com.finpocket.budget.domain.Entry> = emptyList())
internal data class DataResult(val message:Int,val preview:DataPreview?=null)
internal class DataTransferSelection(activity:ComponentActivity){
    data class Target(val uri:Uri,val mode:DataMode)
    var target by mutableStateOf<Target?>(null)
        private set
    var preview by mutableStateOf<DataPreview?>(null)
        private set
    var message by mutableStateOf<Int?>(null)
        private set
    private val restore=activity.registerForActivityResult(ActivityResultContracts.OpenDocument()){uri->target=uri?.let{Target(it,DataMode.RESTORE)}}
    private val input=activity.registerForActivityResult(ActivityResultContracts.OpenDocument()){uri->target=uri?.let{Target(it,DataMode.CSV_IMPORT)}}
    private val output=activity.registerForActivityResult(ActivityResultContracts.CreateDocument("text/csv")){uri->target=uri?.let{Target(it,DataMode.CSV_EXPORT)}}
    fun choose(mode:DataMode){
        clear()
        when(mode){
            DataMode.RESTORE->restore.launch(arrayOf("application/octet-stream","application/*"))
            DataMode.CSV_IMPORT->input.launch(arrayOf("text/*","application/octet-stream"))
            DataMode.CSV_EXPORT->output.launch("FinPocket-transactions.csv")
        }
    }
    fun clear(){target=null;preview=null;message=null}
    fun finish(result:DataResult){message=result.message;preview=result.preview;if(result.preview==null)target=null}
}

@Composable internal fun DataTransferSettings(selection:DataTransferSelection,emptyDestination:Boolean,onRun:(DataTransferSelection.Target,DataPreview?,CharArray)->Unit){
    val target=selection.target
    val preview=selection.preview
    var secret by remember(target,preview){mutableStateOf("")}
    var accepted by remember(target,preview){mutableStateOf(false)}
    val busy=SyntheticJournalSession.journalWriteInFlight
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)){
            Text(stringResource(R.string.fp_data_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_data_restore_scope),style=MaterialTheme.typography.bodySmall)
            OutlinedButton(onClick={selection.choose(DataMode.RESTORE)},enabled=!busy&&emptyDestination,modifier=Modifier.fillMaxWidth().testTag("restore-select")){Text(stringResource(R.string.fp_data_restore))}
            Text(stringResource(R.string.fp_data_csv_warning),style=MaterialTheme.typography.bodySmall)
            OutlinedButton(onClick={selection.choose(DataMode.CSV_EXPORT)},enabled=!busy,modifier=Modifier.fillMaxWidth().testTag("csv-export-select")){Text(stringResource(R.string.fp_data_csv_export))}
            OutlinedButton(onClick={selection.choose(DataMode.CSV_IMPORT)},enabled=!busy,modifier=Modifier.fillMaxWidth().testTag("csv-import-select")){Text(stringResource(R.string.fp_data_csv_import))}
            if(target!=null){
                val isRestore=target.mode==DataMode.RESTORE
                val export=target.mode==DataMode.CSV_EXPORT
                if(isRestore)OutlinedTextField(secret,{secret=it.take(128)},label={Text(stringResource(R.string.fp_backup_password))},visualTransformation=PasswordVisualTransformation(),keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Password),singleLine=true,modifier=Modifier.fillMaxWidth())
                preview?.summary?.let{s->Text(stringResource(R.string.fp_backup_summary,s.accounts,s.entries,s.budgets,s.goals,s.plans))}
                if(preview!=null&&!isRestore){
                    Text(stringResource(R.string.fp_data_csv_preview,preview.additions,preview.duplicates))
                    preview.rows.take(10).forEach{entry->
                        Text(entry.date.toString()+" · "+kindLabel(entry.kind)+" · "+money(entry.amount)+" · "+entry.accountId+" / "+entry.categoryId.orEmpty(),style=MaterialTheme.typography.bodySmall)
                    }
                    if(preview.rows.size>10)Text("… +"+(preview.rows.size-10),style=MaterialTheme.typography.bodySmall)
                }
                if(preview!=null||export){
                    Row(verticalAlignment=androidx.compose.ui.Alignment.CenterVertically){
                        Checkbox(accepted,{accepted=it},enabled=!busy)
                        Text(stringResource(if(export)R.string.fp_data_confirm_plaintext else R.string.fp_data_confirm_apply))
                    }
                }
                Button(onClick={
                    val chars=secret.toCharArray();secret="";accepted=false
                    try{onRun(target,preview,chars)}finally{chars.fill('\u0000')}
                },enabled=!busy&&(!isRestore||(secret.length in 12..128&&secret.any{!it.isWhitespace()}))&&((preview==null&&!export)||accepted)&&(!isRestore||emptyDestination)&&(preview==null||isRestore||preview.additions>0),
                    modifier=Modifier.fillMaxWidth().testTag("data-run")){
                    Text(stringResource(if(export)R.string.fp_data_csv_export else if(preview==null)R.string.fp_data_preview else R.string.fp_data_apply))
                }
                TextButton(onClick={selection.clear();secret="";accepted=false},enabled=!busy){Text(stringResource(R.string.demo_cancel))}
            }
            selection.message?.let{Text(stringResource(it),color=if(it==R.string.fp_data_failed||it==R.string.fp_write_uncertain||it==R.string.fp_write_unavailable)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)}
        }
    }
}
