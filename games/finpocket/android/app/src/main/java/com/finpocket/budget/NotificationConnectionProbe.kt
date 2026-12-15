package com.finpocket.budget

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp

/** Connection-only probe. Never inspect payload, package, key, history or ranking. */
internal object NotificationProbeConnection{
    var connected by mutableStateOf(false)
        private set
    fun update(value:Boolean){connected=value}
}

class NotificationConnectionProbe:NotificationListenerService(){
    override fun onListenerConnected(){
        super.onListenerConnected()
        NotificationProbeConnection.update(captureLabAvailable(packageName))
    }
    override fun onListenerDisconnected(){
        NotificationProbeConnection.update(false)
        super.onListenerDisconnected()
    }
    override fun onDestroy(){
        NotificationProbeConnection.update(false)
        super.onDestroy()
    }
    override fun onNotificationPosted(sbn:StatusBarNotification?){
        // No source profiles approved. Discard all events, even own app events.
    }
    override fun onNotificationRemoved(sbn:StatusBarNotification?){}
}

/** Separate user consent and OS grant. No grant opens financial ingestion in this increment. */
internal class NotificationProbeController(private val activity:ComponentActivity){
    private val component=ComponentName(activity,NotificationConnectionProbe::class.java)
    val available=captureLabAvailable(activity.packageName)&&Build.VERSION.SDK_INT>=27
    var consent by mutableStateOf(false)
        private set
    var granted by mutableStateOf(false)
        private set
    var settingsFailed by mutableStateOf(false)
        private set
    fun refresh(){
        granted=if(available&&Build.VERSION.SDK_INT>=27)try{
            activity.getSystemService(NotificationManager::class.java)?.isNotificationListenerAccessGranted(component)==true
        }catch(_:RuntimeException){false}else false
    }
    fun acceptDisclosure(){if(available){consent=true;settingsFailed=false;refresh()}}
    fun revokeConsent(){consent=false}
    fun openSettings(revoke:Boolean=false){
        if(!available||(!revoke&&!consent))return
        settingsFailed=false
        val general=Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        try{
            if(Build.VERSION.SDK_INT>=30){
                val detail=Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                    .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,component.flattenToString())
                try{activity.startActivity(detail);return}catch(_:android.content.ActivityNotFoundException){}
            }
            activity.startActivity(general)
        }catch(_:RuntimeException){settingsFailed=true}
    }
}
@Composable internal fun NotificationProbePanel(controller:NotificationProbeController){
    OutlinedCard(Modifier.fillMaxWidth()){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
            Text(stringResource(R.string.fp_probe_title),style=MaterialTheme.typography.titleLarge)
            Text(stringResource(R.string.fp_probe_disclosure),style=MaterialTheme.typography.bodySmall)
            if(!controller.available){
                Text(stringResource(R.string.fp_probe_unavailable))
            }else{
                Row{
                    Checkbox(controller.consent,{if(it)controller.acceptDisclosure()else controller.revokeConsent()},modifier=Modifier.testTag("probe-consent"))
                    Text(stringResource(R.string.fp_probe_consent),modifier=Modifier.padding(top=12.dp))
                }
                Text(stringResource(if(controller.granted)R.string.fp_probe_granted else R.string.fp_probe_not_granted),modifier=Modifier.testTag("probe-grant"))
                Text(stringResource(if(NotificationProbeConnection.connected&&controller.granted)R.string.fp_probe_connected else R.string.fp_probe_disconnected))
                Text(stringResource(R.string.fp_probe_no_capture),modifier=Modifier.testTag("probe-no-capture"))
                Button(onClick={controller.openSettings()},enabled=controller.consent,modifier=Modifier.fillMaxWidth().testTag("probe-settings")){Text(stringResource(R.string.fp_probe_settings))}
                OutlinedButton(onClick={controller.revokeConsent();controller.openSettings(revoke=true)},enabled=controller.granted,modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_probe_revoke))}
                OutlinedButton(onClick={controller.refresh()},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_probe_refresh))}
                if(controller.settingsFailed)Text(stringResource(R.string.fp_probe_error),color=MaterialTheme.colorScheme.error)
            }
        }
    }
}
