package com.finpocket.budget.domain

import java.time.LocalDate

/** Suggestions are deterministic, local and never create or change financial records. */
internal object EntryReview {
    data class Suggestion(val categoryId:String,val sampleCount:Int)
    fun suggest(book:DemoBook,kind:EntryKind,wallet:String,amount:Money,date:LocalDate):Suggestion?{
        if(kind!=EntryKind.INCOME&&kind!=EntryKind.EXPENSE)return null
        if(book.accounts.none{it.id==wallet&&it.currency==amount.currency})return null
        val start=date.minusDays(90)
        val rows=book.entries.filter{it.kind==kind&&it.accountId==wallet&&it.amount==amount&&it.date>=start&&it.date<date}
        val dates=rows.map{it.date}.distinct()
        if(dates.size<2)return null
        val category=rows.map{it.categoryId}.distinct().singleOrNull()?:return null
        if(book.categories.none{it.id==category&&it.kind==kind&&!it.archived})return null
        return Suggestion(category,dates.size)
    }
    /** An exact date/amount/direction/wallet match is a warning, not proof of duplication.
     * Category differences must not hide possible duplicate payments.
     */
    fun duplicates(book:DemoBook,entry:Entry):List<Entry> =
        book.entries.filter{it.id!=entry.id&&it.kind==entry.kind&&it.accountId==entry.accountId&&
            it.amount==entry.amount&&it.date==entry.date&&it.destinationId==entry.destinationId}
            .sortedBy{it.id}

    data class Pasted(val kind:EntryKind,val amount:Money,val date:LocalDate)
    /** Explicit, documented exchange format; NOT a bank notification parser.
     * Reject extra text, merchant/card identifiers, OTPs, and ambiguous dates.
     */
    fun parsePasted(raw:String):Pasted{
        require(raw.length<=100&&raw.none(Char::isISOControl))
        val parts=raw.trim().split(Regex(" +"))
        require(parts.size==4)
        val kind=when(parts[0]){"INCOME"->EntryKind.INCOME;"EXPENSE"->EntryKind.EXPENSE;else->throw IllegalArgumentException("Unsupported direction")}
        require(parts[1].matches(Regex("[0-9]{1,12}([.,][0-9]{1,2})?")))
        require(parts[2] in setOf("AZN","USD","EUR"))
        require(parts[3].matches(Regex("[0-9]{4}-[0-9]{2}-[0-9]{2}")))
        val date=try{LocalDate.parse(parts[3])}catch(_:java.time.DateTimeException){throw IllegalArgumentException("Invalid date")}
        require(date.year in 1900..2100)
        return Pasted(kind,DemoBook.parseAmount(parts[1],parts[2]),date)
    }
}
