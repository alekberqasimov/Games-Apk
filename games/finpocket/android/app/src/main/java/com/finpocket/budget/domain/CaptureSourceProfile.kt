package com.finpocket.budget.domain

/** Explicit profile registry. Synthetic inputs are never treated as OS notifications.
 * An empty live allowlist is deliberate until source ownership, fixtures and privacy
 * acceptance are reviewed. Do not add a generic fallback parser.
 */
internal object CaptureSourceProfile {
    const val SYNTHETIC="synthetic-v1"
    enum class Channel { MANUAL_FIXTURE, ANDROID_NOTIFICATION }
    data class Profile(val id:String,val version:Int,val channel:Channel,val packageName:String?)
    private val fixture=Profile(SYNTHETIC,1,Channel.MANUAL_FIXTURE,null)
    private val liveProfiles:List<Profile> = emptyList()

    fun resolve(channel:Channel,packageName:String?,selected:Set<String>):Profile? =
        when(channel){
            Channel.MANUAL_FIXTURE->fixture.takeIf{packageName==null&&it.id in selected}
            Channel.ANDROID_NOTIFICATION->liveProfiles.singleOrNull{
                it.channel==channel&&it.packageName==packageName&&it.id in selected
            }
        }

    /** The payload supplier is never invoked for an unapproved source or closed gate. */
    fun review(channel:Channel,packageName:String?,gate:CaptureInboxReview.Gate,ticket:Long,
        payload:()->String):CaptureRuleReview.Candidate?{
        val p=resolve(channel,packageName,gate.profiles)?:return null
        if(!gate.admits(ticket,p.id))return null
        return when(p.channel){
            Channel.MANUAL_FIXTURE->try{CaptureRuleReview.parseSynthetic(p.id,payload())}
                catch(_:IllegalArgumentException){null}
                catch(_:ArithmeticException){null}
            Channel.ANDROID_NOTIFICATION->null
        }
    }
}
