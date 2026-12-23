package com.finpocket.budget

import android.net.Uri
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import com.finpocket.budget.storage.LogicalBackup

/** Selection survives system picker, but never process recreation or saved state. */
internal class BackupSelection(activity:ComponentActivity){
    data class Target(val uri:Uri,val export:Boolean)
    var target by mutableStateOf<Target?>(null)
        private set
    var message by mutableStateOf<Int?>(null)
        private set
    var summary by mutableStateOf<LogicalBackup.Summary?>(null)
        private set
    private val create=activity.registerForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")){uri->
        target=uri?.let{Target(it,true)}
    }
    private val inspect=activity.registerForActivityResult(ActivityResultContracts.OpenDocument()){uri->
        target=uri?.let{Target(it,false)}
    }
    fun choose(export:Boolean){
        target=null;message=null;summary=null
        if(export)create.launch("FinPocket-backup.fpb")else inspect.launch(arrayOf("application/octet-stream","application/*"))
    }
    fun clear(){target=null;message=null;summary=null}
    fun finish(result:LogicalBackup.Summary?,export:Boolean){
        target=null;summary=result
        message=if(result==null)R.string.fp_backup_failed else if(export)R.string.fp_backup_verified else R.string.fp_backup_inspected
    }
}
@Composable internal fun BackupSettings(selection:BackupSelection,onRun:(BackupSelection.Target,CharArray)->Unit){
    val target=selection.target
    var password by remember(target){mutableStateOf("")}
    var confirmation by remember(target){mutableStateOf("")}
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)){
            Text(stringResource(R.string.fp_backup_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_backup_explain),style=MaterialTheme.typography.bodySmall)
            Button(onClick={selection.choose(true)},modifier=Modifier.fillMaxWidth().testTag("backup-create")){Text(stringResource(R.string.fp_backup_create))}
            OutlinedButton(onClick={selection.choose(false)},modifier=Modifier.fillMaxWidth().testTag("backup-inspect")){Text(stringResource(R.string.fp_backup_inspect))}
            if(target!=null){
                Text(stringResource(if(target.export)R.string.fp_backup_export_ready else R.string.fp_backup_inspect_ready))
                OutlinedTextField(password,{password=it.take(128)},label={Text(stringResource(R.string.fp_backup_password))},visualTransformation=PasswordVisualTransformation(),singleLine=true,modifier=Modifier.fillMaxWidth().testTag("backup-password"))
                if(target.export)OutlinedTextField(confirmation,{confirmation=it.take(128)},label={Text(stringResource(R.string.fp_backup_confirm))},visualTransformation=PasswordVisualTransformation(),singleLine=true,modifier=Modifier.fillMaxWidth())
                Button(onClick={
                    val chars=password.toCharArray()
                    password="";confirmation=""
                    try{onRun(target,chars)}finally{chars.fill(' ')}
                },enabled=password.length in 12..128 && password.any{!it.isWhitespace()} && (!target.export||password==confirmation),modifier=Modifier.fillMaxWidth().testTag("backup-run")){Text(stringResource(if(target.export)R.string.fp_backup_create else R.string.fp_backup_inspect))}
                TextButton(onClick={selection.clear();password="";confirmation=""}){Text(stringResource(R.string.demo_cancel))}
            }
            selection.message?.let{Text(stringResource(it),color=if(it==R.string.fp_backup_failed)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)}
            selection.summary?.let{s->Text(stringResource(R.string.fp_backup_summary,s.accounts,s.entries,s.budgets,s.goals,s.plans))}
        }
    }
}
