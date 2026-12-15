package com.finpocket.budget

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.finpocket.budget.domain.DeviceLockState
import com.finpocket.budget.domain.LockPurpose

/** Optional OS-authenticated UI lock. Does not change or claim to bind the SQLCipher key. */
internal class DeviceLockController(private val activity:ComponentActivity,private val onAccessRevoked:()->Unit={}){
    private val prefs=activity.getSharedPreferences("device_lock_policy",Context.MODE_PRIVATE)
    private val keyguard=activity.getSystemService(KeyguardManager::class.java)
    var state by mutableStateOf(DeviceLockState(enabled=prefs.getBoolean("enabled",false)))
        private set
    var message by mutableStateOf<Int?>(null)
        private set
    private var signal:CancellationSignal?=null
    private var legacyToken:Long?=null
    private val legacy=activity.registerForActivityResult(ActivityResultContracts.StartActivityForResult()){result->
        val token=legacyToken
        legacyToken=null
        if(token!=null)finish(token,result.resultCode==Activity.RESULT_OK)
    }
    init{applyWindowPolicy()}
    private fun secureDevice()=keyguard?.isDeviceSecure==true
    private fun applyWindowPolicy(){
        if(state.enabled)activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
    fun resume(){
        state=state.resume()
        if(state.enabled && !secureDevice()){
            invalidate()
            message=R.string.fp_lock_setup_required
        }
    }
    fun pause(){
        state=state.copy(foreground=false)
    }
    fun stop(){
        state=state.background()
        if(state.enabled)onAccessRevoked()
    }
    fun lockNow(){invalidate()}
    fun destroy(){invalidate();legacyToken=null}
    private fun invalidate(){
        state=state.lockNow()
        if(state.enabled)onAccessRevoked()
        signal?.cancel()
        signal=null
    }
    fun request(purpose:LockPurpose){
        if(!secureDevice()){message=R.string.fp_lock_setup_required;return}
        if(state.challenge!=null)return
        val next=runCatching{state.begin(purpose)}.getOrElse{return}
        state=next
        if(purpose==LockPurpose.DISABLE)onAccessRevoked()
        message=null
        val token=next.challenge!!.token
        try{
            if(Build.VERSION.SDK_INT>=30){
                val allowed=BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.DEVICE_CREDENTIAL
                val manager=activity.getSystemService(BiometricManager::class.java)
                if(manager?.canAuthenticate(allowed)!=BiometricManager.BIOMETRIC_SUCCESS){
                    finish(token,false);return
                }
                val cancellation=CancellationSignal()
                signal=cancellation
                BiometricPrompt.Builder(activity)
                    .setTitle(activity.getString(R.string.fp_lock_title))
                    .setSubtitle(activity.getString(R.string.fp_lock_prompt))
                    .setAllowedAuthenticators(allowed)
                    .build()
                    .authenticate(cancellation,activity.mainExecutor,object:BiometricPrompt.AuthenticationCallback(){
                        override fun onAuthenticationSucceeded(result:BiometricPrompt.AuthenticationResult){finish(token,true)}
                        override fun onAuthenticationError(errorCode:Int,errString:CharSequence){finish(token,false)}
                    })
            }else{
                @Suppress("DEPRECATION")
                val intent=keyguard?.createConfirmDeviceCredentialIntent(activity.getString(R.string.fp_lock_title),activity.getString(R.string.fp_lock_prompt))
                if(intent==null){finish(token,false);return}
                legacyToken=token
                legacy.launch(intent)
            }
        }catch(_:RuntimeException){legacyToken=null;finish(token,false)}
    }
    private fun finish(token:Long,success:Boolean){
        val request=state.challenge ?: return
        if(request.token!=token)return
        val secure=secureDevice()
        val persist=if(success && secure && request.purpose!=LockPurpose.UNLOCK)
            prefs.edit().putBoolean("enabled",request.purpose==LockPurpose.ENABLE).commit()
        else true
        state=state.complete(token,success,secure,persist)
        signal=null
        applyWindowPolicy()
        message=when{
            !secure->R.string.fp_lock_setup_required
            !persist->R.string.fp_lock_save_failed
            !success->R.string.fp_lock_auth_failed
            else->null
        }
    }
}
