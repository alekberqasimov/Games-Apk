package com.finpocket.budget.domain

import java.time.LocalDate
import java.util.Currency

enum class EntryKind { INCOME, EXPENSE, TRANSFER, REFUND }
data class Account(val id: String, val currency: String, val openingMinor: Long = 0) {
    init {
        require(id.isNotBlank() && id.length <= 128)
        require(Currency.getInstance(currency).defaultFractionDigits >= 0)
    }
}
data class Category(val id: String, val kind: EntryKind, val parentId: String? = null, val archived: Boolean = false) {
    init { require(id.isNotBlank() && id.length <= 128); require(kind in setOf(EntryKind.INCOME,EntryKind.EXPENSE)); require(parentId != id) }
}
data class Entry(val id: String, val kind: EntryKind, val accountId: String, val amount: Money,
                 val date: LocalDate, val categoryId: String? = null, val destinationId: String? = null,val refundOf:String?=null) {
    init { require(id.isNotBlank() && id.length <= 128); require(amount.minor > 0);require((kind==EntryKind.REFUND)==(refundOf!=null)) }
}
data class PeriodTotals(val income: Money, val expenses: Money) {
    val net: Money get() = income - expenses
}

/** Pure calculations only. Never persists real transactions. Cross-currency transfers are not yet supported. */
class Ledger(accounts: List<Account>, categories: List<Category>, entries: List<Entry>) {
    private val accountById = accounts.associateBy { it.id }
    private val categoryById = categories.associateBy { it.id }
    private val records = entries.toList()
    private val byId=records.associateBy{it.id}
    private val datedByCurrency by lazy { records.groupBy{it.amount.currency}.mapValues{(_,rows)->rows.sortedBy{it.date}} }
    private fun lowerBound(rows:List<Entry>,day:LocalDate):Int{
        var low=0;var high=rows.size
        while(low<high){val mid=(low+high)/2;if(rows[mid].date<day)low=mid+1 else high=mid}
        return low
    }
    init {
        require(accountById.size == accounts.size)
        require(categoryById.size == categories.size)
        require(records.map { it.id }.toSet().size == records.size)
        categories.forEach { c ->
            val seen = mutableSetOf(c.id)
            var parent = c.parentId
            while (parent != null) {
                require(seen.add(parent))
                val p = requireNotNull(categoryById[parent])
                require(p.kind == c.kind)
                parent = p.parentId
            }
        }
        records.forEach { e ->
            val a = requireNotNull(accountById[e.accountId])
            require(e.amount.currency == a.currency)
            when (e.kind) {
                EntryKind.TRANSFER -> {
                    require(e.categoryId == null && e.destinationId != e.accountId)
                    val target = requireNotNull(accountById[e.destinationId])
                    require(target.currency == a.currency)
                }
                EntryKind.REFUND -> {
                    val original=requireNotNull(byId[e.refundOf])
                    require(e.date.year in 1900..2100 && original.kind==EntryKind.EXPENSE && e.accountId==original.accountId && e.categoryId==original.categoryId && e.amount.currency==original.amount.currency && e.date>=original.date && e.destinationId==null)
                }
                else -> {
                    require(e.destinationId == null)
                    require(requireNotNull(categoryById[e.categoryId]).kind == e.kind)
                    // Archived categories remain valid for historical records.
                }
            }
        }
        records.filter{it.kind==EntryKind.REFUND}.groupBy{it.refundOf}.forEach{(id,rows)->
            val original=requireNotNull(byId[id])
            require(rows.fold(0L){a,e->Math.addExact(a,e.amount.minor)}<=original.amount.minor)
        }
    }
    /** Compute all balances in one pass, preserving exact arithmetic and posting order. */
    private val balances:Map<String,Money> by lazy {
        val result=accountById.mapValues{(_,a)->Money(a.openingMinor,a.currency)}.toMutableMap()
        records.forEach{e->
            val value=result.getValue(e.accountId)
            result[e.accountId]=if(e.kind==EntryKind.INCOME||e.kind==EntryKind.REFUND)value+e.amount else value-e.amount
            if(e.kind==EntryKind.TRANSFER){
                val target=requireNotNull(e.destinationId)
                result[target]=result.getValue(target)+e.amount
            }
        }
        result.toMap()
    }
    fun balance(accountId:String):Money=requireNotNull(balances[accountId])
    fun totals(currency: String, start: LocalDate, endExclusive: LocalDate): PeriodTotals {
        require(start < endExclusive)
        require(Currency.getInstance(currency).defaultFractionDigits >= 0)
        var income = Money(0, currency)
        var expenses = Money(0, currency)
        val rows=datedByCurrency[currency].orEmpty()
        rows.subList(lowerBound(rows,start),lowerBound(rows,endExclusive)).forEach {
            when (it.kind) {
                EntryKind.INCOME -> income += it.amount
                EntryKind.EXPENSE -> expenses += it.amount
                EntryKind.REFUND -> expenses -= it.amount
                EntryKind.TRANSFER -> Unit
            }
        }
        return PeriodTotals(income, expenses)
    }
}
