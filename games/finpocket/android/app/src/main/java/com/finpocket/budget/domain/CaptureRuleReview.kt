package com.finpocket.budget.domain

import java.time.LocalDate

/**
 * Pure suggestion-only contracts for future capture profiles.
 * No listener, storage, permission, network or ledger mutation.
 */
internal object CaptureRuleReview {
    private val currencies=setOf("AZN","USD","EUR")
    private fun validId(s:String)=s.length in 1..128 && s.matches(Regex("[A-Za-z0-9_.:-]+"))
    private fun validDirection(kind:EntryKind)=kind==EntryKind.INCOME||kind==EntryKind.EXPENSE

    data class Candidate(val sourceProfile:String,val kind:EntryKind,val amount:Money,val date:LocalDate){
        init{
            require(validId(sourceProfile)&&validDirection(kind))
            require(amount.currency in currencies && amount.minor in 1..100_000_000_000L)
            require(date.year in 1900..2100)
        }
    }
    data class Rule(val id:String,val version:Int,val enabled:Boolean,val priority:Int,
                    val sourceProfile:String,val kind:EntryKind,val currency:String,
                    val minMinor:Long,val maxMinor:Long,val accountId:String,val categoryId:String){
        init{
            require(validId(id)&&version>0&&priority in 0..1000)
            require(validId(sourceProfile)&&validDirection(kind)&&currency in currencies)
            require(minMinor in 1..100_000_000_000L && maxMinor in minMinor..100_000_000_000L)
            require(accountId.isNotBlank()&&accountId.length<=128&&categoryId.isNotBlank()&&categoryId.length<=128)
        }
    }
    sealed interface Result{
        data object None:Result
        data object Conflict:Result
        data object InvalidTarget:Result
        data class Suggestion(val ruleId:String,val version:Int,val accountId:String,val categoryId:String):Result
    }
    /** Highest priority wins; ties with different targets require manual review.
     * An invalid highest-priority target never falls through silently.
     */
    fun evaluate(candidate:Candidate,rules:List<Rule>,book:DemoBook,reserveIds:Set<String>):Result{
        require(rules.size<=100 && rules.map{it.id}.distinct().size==rules.size)
        val matches=rules.filter{it.enabled&&it.sourceProfile==candidate.sourceProfile&&it.kind==candidate.kind&&
            it.currency==candidate.amount.currency&&candidate.amount.minor in it.minMinor..it.maxMinor}
        val top=matches.maxOfOrNull{it.priority}?:return Result.None
        val winners=matches.filter{it.priority==top}
        if(winners.any{r->book.accounts.none{it.id==r.accountId&&it.currency==r.currency}||
                r.accountId in reserveIds||book.categories.none{it.id==r.categoryId&&it.kind==r.kind&&!it.archived}})
            return Result.InvalidTarget
        if(winners.map{it.accountId to it.categoryId}.distinct().size!=1)return Result.Conflict
        val r=winners.minBy{it.id}
        return Result.Suggestion(r.id,r.version,r.accountId,r.categoryId)
    }
    /** Deliberately synthetic/explicit format only. Real bank source grammars require review. */
    fun parseSynthetic(profile:String,raw:String):Candidate{
        require(profile=="synthetic-v1")
        val parsed=EntryReview.parsePasted(raw)
        return Candidate(profile,parsed.kind,parsed.amount,parsed.date)
    }
}
