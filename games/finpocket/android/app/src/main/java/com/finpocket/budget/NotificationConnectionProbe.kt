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

/** Optional source-identification probe. Never inspect notification content, key, history or ranking.
 * Only the explicitly selected Wallet package is counted, in memory, while armed.
 */
internal object NotificationProbeConnection{
    var connected by mutableStateOf(false)
        private set
    var walletEvents by mutableIntStateOf(0)
        private set
    var armed by mutableStateOf(false)
        private set
    fun update(value:Boolean){connected=value;if(!value)stop()}
    fun start(){if(connected){walletEvents=0;armed=true}}
    fun stop(){BankReview.stop();armed=false;walletEvents=0}
    fun observe(pkg:String?){
        if(connected&&armed&&NotificationSourceConfig.matchesWallet(pkg))
            walletEvents=minOf(9999,walletEvents+1)
    }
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
        // Filter the selected source before accessing extras.
        if(!captureLabAvailable(packageName)||(!NotificationProbeConnection.armed&&!BankReview.active))return
        if(Build.VERSION.SDK_INT<27)return
        val component=ComponentName(this,NotificationConnectionProbe::class.java)
        val grant=try{getSystemService(NotificationManager::class.java)?.isNotificationListenerAccessGranted(component)==true}
            catch(_:RuntimeException){false}
        if(!grant){NotificationProbeConnection.stop();return}
        NotificationProbeConnection.observe(sbn?.packageName)
        if(sbn==null||!BankReview.active)return
        val n=sbn.notification
        if(n.flags and android.app.Notification.FLAG_GROUP_SUMMARY != 0)return
        try {
            BankReview.accept(sbn.packageName,sbn.postTime,sbn.id){
                val e=n.extras
                val title=e.getCharSequence("android.title")?:""
                val body=e.getCharSequence("android.bigText")?:e.getCharSequence("android.text")?:""
                "$title $body"
            }
        }catch(_:RuntimeException){return}
    }
    override fun onNotificationRemoved(sbn:StatusBarNotification?){}
}

/** Separate user consent and OS grant. Review also requires explicit start. */
internal class NotificationProbeController(private val activity:ComponentActivity){
    private val component=ComponentName(activity,NotificationConnectionProbe::class.java)
    private val config=activity.getSharedPreferences("notification_source_config",Context.MODE_PRIVATE)
    var walletSelected by mutableStateOf(config.getBoolean("google_wallet_selected",false))
        private set
    var configError by mutableStateOf(false)
        private set
    fun selectWallet(enabled:Boolean){
        if(!available)return
        NotificationProbeConnection.stop()
        val saved=config.edit().putBoolean("google_wallet_selected",enabled).commit()
        configError=!saved
        if(saved)walletSelected=enabled
    }
    fun startWalletCheck(){
        refresh()
        if(available&&consent&&granted&&walletSelected&&NotificationProbeConnection.connected)
            NotificationProbeConnection.start()
    }
    fun stopWalletCheck(){NotificationProbeConnection.stop()}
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
        if(!granted)NotificationProbeConnection.stop()
    }
    fun acceptDisclosure(){if(available){consent=true;settingsFailed=false;refresh()}}
    fun revokeConsent(){consent=false;NotificationProbeConnection.stop()}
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
                BankPanel(controller)
                HorizontalDivider()
                Text(stringResource(R.string.fp_sources_title),style=MaterialTheme.typography.titleMedium)
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){
                    Column(Modifier.weight(1f)){
                        Text("Google Wallet",style=MaterialTheme.typography.titleMedium)
                        Text(stringResource(R.string.fp_wallet_profile_status),style=MaterialTheme.typography.bodySmall)
                    }
                    Switch(controller.walletSelected,controller::selectWallet,modifier=Modifier.testTag("wallet-source-switch"))
                }
                Text(stringResource(R.string.fp_wallet_check_notice),style=MaterialTheme.typography.bodySmall)
                Text(stringResource(R.string.fp_wallet_event_count,NotificationProbeConnection.walletEvents),modifier=Modifier.testTag("wallet-event-count"))
                Button(onClick={controller.startWalletCheck()},enabled=controller.walletSelected&&controller.consent&&controller.granted&&NotificationProbeConnection.connected&&!NotificationProbeConnection.armed,modifier=Modifier.fillMaxWidth().testTag("wallet-check-start")){
                    Text(stringResource(R.string.fp_wallet_check_start))
                }
                OutlinedButton(onClick={controller.stopWalletCheck()},enabled=NotificationProbeConnection.armed,modifier=Modifier.fillMaxWidth()){
                    Text(stringResource(R.string.fp_wallet_check_stop))
                }
                if(controller.configError)Text(stringResource(R.string.fp_wallet_config_error),color=MaterialTheme.colorScheme.error)
                Button(onClick={controller.openSettings()},enabled=controller.consent,modifier=Modifier.fillMaxWidth().testTag("probe-settings")){Text(stringResource(R.string.fp_probe_settings))}
                OutlinedButton(onClick={controller.revokeConsent();controller.openSettings(revoke=true)},enabled=controller.granted,modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_probe_revoke))}
                OutlinedButton(onClick={controller.refresh()},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.fp_probe_refresh))}
                if(controller.settingsFailed)Text(stringResource(R.string.fp_probe_error),color=MaterialTheme.colorScheme.error)
            }
        }
    }
}
