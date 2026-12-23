package com.finpocket.budget.domain

import java.time.LocalDate

/** Filter journal records without rewriting them. End date inclusive for the user. */
internal data class JournalSelection(
    val kind:EntryKind?=null,val currency:String?=null,val accountId:String?=null,
    val categoryId:String?=null,val start:LocalDate?=null,val end:LocalDate?=null
){
    init{require(start==null||end==null||start<=end)}
    fun select(book:DemoBook):List<Entry>{
        val descendants=if(categoryId==null)emptySet()else{
            val ids=mutableSetOf(categoryId)
            repeat(book.categories.size){
                book.categories.filter{it.parentId in ids}.forEach{ids.add(it.id)}
            }
            ids
        }
        return book.entries.filter{e->
            (kind==null||e.kind==kind) &&
            (currency==null||e.amount.currency==currency) &&
            (accountId==null||e.accountId==accountId||e.destinationId==accountId) &&
            (categoryId==null||e.categoryId in descendants) &&
            (start==null||e.date>=start) &&
            (end==null||e.date<=end)
        }.sortedWith(compareByDescending<Entry>{it.date}.thenBy{it.id})
    }
}
internal data class SelectionTotals(val currency:String,val income:Money,val expenses:Money){
    val net:Money get()=income-expenses
}
internal fun selectionTotals(entries:List<Entry>):List<SelectionTotals> =
    entries.groupBy{it.amount.currency}.toSortedMap().map{(currency,rows)->
        val income=rows.filter{it.kind==EntryKind.INCOME}.fold(Money(0,currency)){sum,e->sum+e.amount}
        val expenses=rows.filter{it.kind in setOf(EntryKind.EXPENSE,EntryKind.REFUND)}.fold(Money(0,currency)){sum,e->if(e.kind==EntryKind.REFUND)sum-e.amount else sum+e.amount}
        SelectionTotals(currency,income,expenses)
    }
