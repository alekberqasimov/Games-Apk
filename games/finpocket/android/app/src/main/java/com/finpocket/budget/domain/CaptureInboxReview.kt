package com.finpocket.budget.domain

/**
 * Pure, bounded review-state contract for the future encrypted inbox.
 * Not an Android listener, persisted consent record or posting authorization.
 * Only synthetic profile is eligible until real profiles receive approval.
 * The storage adapter must supply opaque keyed tokens, persist atomically
 * and recheck OS permission / lock / generation inside its write boundary.
 */
internal object CaptureInboxReview {
    const val MAX_PENDING=500
    const val MAX_TOMBSTONES=2000
    private const val DAY=86_400_000L
    private const val RETENTION=30*DAY
    private const val DEDUP=90*DAY

    data class Gate(
        val generation:Long=0,val consent:Boolean=false,val enabled:Boolean=false,
        val osGranted:Boolean=false,val connected:Boolean=false,val unlocked:Boolean=false,
        val storageReady:Boolean=false,val profiles:Set<String> = emptySet()
    ){
        init{
            require(generation>=0)
            require(profiles.all{it=="synthetic-v1"})
            require(!enabled||consent)
        }
        fun admits(ticket:Long,profile:String):Boolean =
            ticket==generation&&consent&&enabled&&osGranted&&connected&&unlocked&&storageReady&&profile in profiles
        fun revoke():Gate=copy(generation=Math.addExact(generation,1L),consent=false,enabled=false,profiles=emptySet())
    }
    data class Pending(val token:String,val observedAt:Long,val candidate:CaptureRuleReview.Candidate){
        init{checkToken(token);require(observedAt>=0)}
    }
    data class State(
        val pending:List<Pending> = emptyList(),
        val tombstones:Map<String,Long> = emptyMap()
    ){
        init{
            require(pending.size<=MAX_PENDING&&tombstones.size<=MAX_TOMBSTONES)
            require(pending.map{it.token}.distinct().size==pending.size)
            require(pending.none{it.token in tombstones})
            require(tombstones.all{(token,expiry)->token.matches(Regex("[0-9a-f]{64}"))&&expiry>=0})
        }
    }
    enum class Outcome { ADDED, CLOSED, DUPLICATE, CAPACITY, INVALID_TIME }
    data class Ingest(val state:State,val outcome:Outcome)
    private fun checkToken(token:String){require(token.matches(Regex("[0-9a-f]{64}")))}
    fun ingest(state:State,gate:Gate,ticket:Long,item:Pending,now:Long):Ingest{
        require(now>=0)
        if(!gate.admits(ticket,item.candidate.sourceProfile))return Ingest(state,Outcome.CLOSED)
        if(item.observedAt>now||now-item.observedAt>=RETENTION)return Ingest(state,Outcome.INVALID_TIME)
        val clean=prune(state,now)
        if(item.token in clean.tombstones||clean.pending.any{it.token==item.token})return Ingest(clean,Outcome.DUPLICATE)
        // Reserve one terminal token per accepted pending item; never evict live dedup evidence.
        if(clean.pending.size>=MAX_PENDING||clean.pending.size+clean.tombstones.size>=MAX_TOMBSTONES)
            return Ingest(clean,Outcome.CAPACITY)
        return Ingest(clean.copy(pending=clean.pending+item),Outcome.ADDED)
    }
    fun reject(state:State,token:String,now:Long):State{
        checkToken(token);require(now>=0)
        val clean=prune(state,now)
        val item=clean.pending.singleOrNull{it.token==token}?:return clean
        require(now>=item.observedAt)
        return terminal(clean,listOf(item),now)
    }
    fun clearPending(state:State,now:Long):State{
        require(now>=0)
        val clean=prune(state,now)
        require(clean.pending.all{it.observedAt<=now})
        return terminal(clean,clean.pending,now)
    }
    fun prune(state:State,now:Long):State{
        require(now>=0)
        val clean=state.copy(tombstones=state.tombstones.filterValues{it>now})
        val expired=clean.pending.filter{it.observedAt<=now&&now-it.observedAt>=RETENTION}
        return terminal(clean,expired,now)
    }
    private fun terminal(state:State,items:List<Pending>,now:Long):State{
        if(items.isEmpty())return state
        val tokens=items.map{it.token}.toSet()
        val expiry=Math.addExact(now,DEDUP)
        // If an externally constructed legacy state cannot preserve tokens, fail closed.
        require(state.tombstones.size+tokens.size<=MAX_TOMBSTONES)
        return State(state.pending.filterNot{it.token in tokens},state.tombstones+tokens.associateWith{expiry})
    }
}
