package com.finpocket.budget.domain

internal enum class LockPurpose { ENABLE, UNLOCK, DISABLE }
internal data class LockChallenge(val token:Long,val purpose:LockPurpose)
/** Activity-local gate. Neither a persisted session nor a cryptographic key authorization. */
internal data class DeviceLockState(
    val enabled:Boolean,
    val foreground:Boolean=false,
    val unlocked:Boolean=false,
    val challenge:LockChallenge?=null,
    val generation:Long=0
) {
    val canAccess:Boolean get() = !enabled || (foreground && unlocked && challenge==null)
    fun begin(purpose:LockPurpose):DeviceLockState {
        require(challenge==null)
        require(when(purpose){
            LockPurpose.ENABLE->!enabled && foreground
            LockPurpose.UNLOCK->enabled && foreground && !unlocked
            LockPurpose.DISABLE->enabled && canAccess
        })
        val next=generation+1
        return copy(challenge=LockChallenge(next,purpose),generation=next)
    }
    fun background():DeviceLockState=copy(foreground=false,unlocked=false)
    fun resume():DeviceLockState=copy(foreground=true)
    fun lockNow():DeviceLockState=copy(unlocked=false,challenge=null,generation=generation+1)
    fun complete(token:Long,success:Boolean,deviceSecure:Boolean,persisted:Boolean=true):DeviceLockState {
        val request=challenge ?: return this
        if(request.token!=token)return this
        val cleared=copy(challenge=null)
        if(!success || !deviceSecure || !persisted)return cleared.copy(unlocked=false)
        return when(request.purpose){
            LockPurpose.ENABLE->cleared.copy(enabled=true,unlocked=true)
            LockPurpose.UNLOCK->cleared.copy(unlocked=true)
            LockPurpose.DISABLE->cleared.copy(enabled=false,unlocked=false)
        }
    }
}
