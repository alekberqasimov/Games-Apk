package com.finpocket.budget

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import java.time.ZonedDateTime
import java.util.Locale

/** Generic daily review reminder only. No amount, wallet, plan, or DB access in receiver. */
internal object LocalReminder{
    const val ACTION="com.finpocket.budget.DAILY_REVIEW"
    private const val CHANNEL="finance_review"
    private fun prefs(c:Context)=c.getSharedPreferences("local_reminder",Context.MODE_PRIVATE)
    fun enabled(c:Context)=prefs(c).getBoolean("enabled",false)
    fun hour(c:Context)=prefs(c).getInt("hour",9).coerceIn(0,23)
    fun permitted(c:Context)= (Build.VERSION.SDK_INT<33||c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)==PackageManager.PERMISSION_GRANTED) &&
        (c.getSystemService(NotificationManager::class.java)?.let{it.areNotificationsEnabled()&&it.getNotificationChannel(CHANNEL)?.importance!=NotificationManager.IMPORTANCE_NONE}==true)
    private fun pending(c:Context)=PendingIntent.getBroadcast(c,803,Intent(c,ReminderReceiver::class.java).setAction(ACTION),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    fun configure(c:Context,enabled:Boolean,hour:Int):Boolean{
        require(hour in 0..23)
        if(enabled&&!permitted(c))return false
        if(!prefs(c).edit().putBoolean("enabled",enabled).putInt("hour",hour).commit())return false
        return rearm(c)
    }
    fun rearm(c:Context):Boolean{
        val alarms=c.getSystemService(AlarmManager::class.java)?:return false
        return try{
            alarms.cancel(pending(c))
            if(enabled(c)&&permitted(c)){
                val now=ZonedDateTime.now()
                var next=now.toLocalDate().atTime(hour(c),0).atZone(now.zone)
                if(!next.isAfter(now))next=now.toLocalDate().plusDays(1).atTime(hour(c),0).atZone(now.zone)
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,next.toInstant().toEpochMilli(),pending(c))
            }
            true
        }catch(_:RuntimeException){false}
    }
    fun show(c:Context){
        if(!enabled(c)||!permitted(c))return
        val lang=c.getSharedPreferences("appearance",Context.MODE_PRIVATE).getString("language",null)
        val configuration=Configuration(c.resources.configuration)
        if(lang in setOf("az","ru","en"))configuration.setLocale(Locale.forLanguageTag(lang!!))
        val localized=c.createConfigurationContext(configuration)
        val manager=c.getSystemService(NotificationManager::class.java)?:return
        manager.createNotificationChannel(NotificationChannel(CHANNEL,localized.getString(R.string.fp_reminder_title),NotificationManager.IMPORTANCE_DEFAULT))
        val open=PendingIntent.getActivity(c,804,Intent(c,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val notification=Notification.Builder(c,CHANNEL).setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(localized.getString(R.string.fp_reminder_title)).setContentText(localized.getString(R.string.fp_reminder_text))
            .setVisibility(Notification.VISIBILITY_PRIVATE).setContentIntent(open).setAutoCancel(true).build()
        if(permitted(c))try{manager.notify(805,notification)}catch(_:SecurityException){}
    }
    fun cancelVisible(c:Context){c.getSystemService(NotificationManager::class.java)?.cancel(805)}
}
class ReminderReceiver:BroadcastReceiver(){
    override fun onReceive(context:Context,intent:Intent){
        when(intent.action){
            LocalReminder.ACTION->{LocalReminder.show(context);LocalReminder.rearm(context)}
            Intent.ACTION_BOOT_COMPLETED,Intent.ACTION_TIME_CHANGED,Intent.ACTION_TIMEZONE_CHANGED,Intent.ACTION_MY_PACKAGE_REPLACED->LocalReminder.rearm(context)
        }
    }
}
