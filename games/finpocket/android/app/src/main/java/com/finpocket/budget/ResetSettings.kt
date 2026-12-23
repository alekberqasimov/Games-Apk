package com.finpocket.budget

import android.app.Activity
import android.app.ActivityManager
import android.app.KeyguardManager
import android.content.Intent
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp

/** User-confirmed Android-managed app data reset. No manual partial deletion. */
internal class ResetController(private val activity:ComponentActivity){
    var failed by mutableStateOf(false)
        private set
    var pending by mutableStateOf(false)
        private set
    private val verify=activity.registerForActivityResult(ActivityResultContracts.StartActivityForResult()){result->
        if(pending&&result.resultCode==Activity.RESULT_OK)erase()else pending=false
    }
    fun request(){
        if(pending||!SyntheticJournalSession.canReset())return
        failed=false;pending=true
        val keyguard=activity.getSystemService(KeyguardManager::class.java)?:run{pending=false;failed=true;return}
        if(keyguard.isDeviceSecure){
            @Suppress("DEPRECATION")
            val intent=keyguard.createConfirmDeviceCredentialIntent(activity.getString(R.string.fp_reset_title),activity.getString(R.string.fp_reset_warning))
            if(intent==null){pending=false;failed=true;return}
            try{verify.launch(intent)}catch(_:RuntimeException){pending=false;failed=true}
        }else erase()
    }
    private fun erase(){
        if(!SyntheticJournalSession.canReset()){pending=false;failed=true;return}
        // No user-visible success before Android accepts the request; app may terminate.
        val accepted=try{activity.getSystemService(ActivityManager::class.java)?.clearApplicationUserData()==true}catch(_:RuntimeException){false}
        if(!accepted){failed=true;pending=false}
    }
}
@Composable internal fun ResetSettings(controller:ResetController){
    var open by remember{mutableStateOf(false)}
    var accepted by remember{mutableStateOf(false)}
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_reset_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_reset_warning),style=MaterialTheme.typography.bodySmall)
            OutlinedButton(onClick={accepted=false;open=true},enabled=!controller.pending&&SyntheticJournalSession.canReset(),modifier=Modifier.fillMaxWidth().testTag("reset-open")){
                Text(stringResource(R.string.fp_reset_title),color=MaterialTheme.colorScheme.error)
            }
            if(controller.failed)Text(stringResource(R.string.fp_data_failed),color=MaterialTheme.colorScheme.error)
        }
    }
    if(open)AlertDialog(onDismissRequest={open=false},title={Text(stringResource(R.string.fp_reset_title))},
        text={Column{
            Text(stringResource(R.string.fp_reset_warning))
            Row{Checkbox(accepted,{accepted=it});Text(stringResource(R.string.fp_reset_confirm))}
        }},
        confirmButton={Button(onClick={open=false;controller.request()},enabled=accepted&&SyntheticJournalSession.canReset(),colors=ButtonDefaults.buttonColors(containerColor=MaterialTheme.colorScheme.error),modifier=Modifier.testTag("reset-confirm")){Text(stringResource(R.string.fp_reset_title))}},
        dismissButton={TextButton(onClick={open=false}){Text(stringResource(R.string.demo_cancel))}})
}
