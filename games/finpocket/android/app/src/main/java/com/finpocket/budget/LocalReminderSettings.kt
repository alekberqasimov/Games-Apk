package com.finpocket.budget

import android.Manifest
import android.os.Build
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp

internal class ReminderController(private val activity:ComponentActivity){
    var enabled by mutableStateOf(LocalReminder.enabled(activity))
        private set
    var hour by mutableIntStateOf(LocalReminder.hour(activity))
        private set
    var permitted by mutableStateOf(LocalReminder.permitted(activity))
        private set
    var failed by mutableStateOf(false)
        private set
    private var requestedHour:Int?=null
    private val request=activity.registerForActivityResult(ActivityResultContracts.RequestPermission()){granted->
        val selected=requestedHour;requestedHour=null
        if(granted&&selected!=null)apply(true,selected)else refresh()
    }
    fun refresh(){enabled=LocalReminder.enabled(activity);hour=LocalReminder.hour(activity);permitted=LocalReminder.permitted(activity)}
    fun save(on:Boolean,at:Int){
        if(on&&Build.VERSION.SDK_INT>=33&&activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=android.content.pm.PackageManager.PERMISSION_GRANTED){
            requestedHour=at;request.launch(Manifest.permission.POST_NOTIFICATIONS)
        }else apply(on,at)
    }
    private fun apply(on:Boolean,at:Int){
        failed=!LocalReminder.configure(activity,on,at)
        if(!on)LocalReminder.cancelVisible(activity)
        refresh()
    }
}
@Composable internal fun LocalReminderSettings(controller:ReminderController){
    var selected by remember(controller.hour){mutableIntStateOf(controller.hour)}
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_reminder_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_reminder_explain),style=MaterialTheme.typography.bodySmall)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){
                Text(stringResource(R.string.fp_reminder_hour,selected))
                Row{
                    TextButton(onClick={selected=(selected+23)%24}){Text("−")}
                    TextButton(onClick={selected=(selected+1)%24}){Text("+")}
                }
            }
            Text(stringResource(if(controller.enabled&&controller.permitted)R.string.fp_lock_on else R.string.fp_lock_off))
            if(!controller.permitted)Text(stringResource(R.string.fp_reminder_permission))
            if(controller.failed)Text(stringResource(R.string.fp_data_failed),color=MaterialTheme.colorScheme.error)
            Button(onClick={controller.save(true,selected)},modifier=Modifier.fillMaxWidth().testTag("reminder-enable")){Text(stringResource(R.string.fp_reminder_enable))}
            if(controller.enabled)OutlinedButton(onClick={controller.save(false,selected)},modifier=Modifier.fillMaxWidth().testTag("reminder-disable")){Text(stringResource(R.string.fp_reminder_disable))}
        }
    }
}
