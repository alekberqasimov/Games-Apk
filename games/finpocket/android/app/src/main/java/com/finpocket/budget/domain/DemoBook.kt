package com.finpocket.budget.domain

import java.math.BigDecimal
import java.time.LocalDate
import java.util.Currency
import java.util.UUID

/** In-memory synthetic sandbox only. Never store this state in saved-state bundles or preferences. */
data class DemoField(val id: String, val categoryId: String, val label: String, val required: Boolean, val archived: Boolean = false, val type: FieldType = FieldType.TEXT, val options: List<String> = emptyList())
data class DemoBook(
    val accounts: List<Account> = listOf(Account("cash", "AZN"), Account("card", "AZN"), Account("usd", "USD")),
    val categories: List<Category> = listOf(Category("salary", EntryKind.INCOME), Category("food", EntryKind.EXPENSE), Category("other", EntryKind.EXPENSE)),
    val entries: List<Entry> = emptyList(),
    val accountNames: Map<String, String> = emptyMap(),
    val categoryNames: Map<String, String> = emptyMap(),
    val fields: List<DemoField> = emptyList(),
    val values: Map<String, Map<String, String>> = emptyMap(),
    val audit: List<DemoAudit> = emptyList()
) {
    val ledger: Ledger by lazy { Ledger(accounts, categories, entries) }

    fun addAccount(name:String,currency:String,openingMinor:Long=0L,id:String=UUID.randomUUID().toString()):DemoBook {
        require(accounts.size<30 && currency in setOf("AZN","USD","EUR"))
        require(openingMinor in -100_000_000_000L..100_000_000_000L)
        require(accounts.none{it.id==id})
        val next=copy(accounts=accounts+Account(id,currency,openingMinor),accountNames=accountNames+(id to cleanName(name)))
        next.ledger.balance(id)
        return next
    }
    fun addCategory(name: String, kind: EntryKind, parentId: String? = null, id:String=UUID.randomUUID().toString()): DemoBook {
        require(categories.size < 80 && kind in setOf(EntryKind.INCOME,EntryKind.EXPENSE))
        if (parentId != null) require(categories.any { it.id == parentId && it.kind == kind && !it.archived })
        require(id.isNotBlank() && id.length<=100 && categories.none{it.id==id})
        return copy(categories = categories + Category(id,kind,parentId), categoryNames = categoryNames + (id to cleanName(name)))
    }
    fun renameCategory(id: String, name: String): DemoBook {
        require(categories.any { it.id == id })
        return copy(categoryNames = categoryNames + (id to cleanName(name)))
    }
    fun archiveCategory(id: String): DemoBook {
        require(categories.any { it.id == id })
        require(categories.none { it.parentId == id && !it.archived })
        return copy(categories = categories.map { if (it.id == id) it.copy(archived = true) else it })
    }
    fun restoreCategory(id:String):DemoBook {
        val category=requireNotNull(categories.singleOrNull{it.id==id})
        require(category.archived)
        require(category.parentId==null||categories.any{it.id==category.parentId&&!it.archived})
        return copy(categories=categories.map{if(it.id==id)it.copy(archived=false)else it})
    }
    fun deleteCategory(id: String): DemoBook {
        require(categories.any { it.id == id })
        require(entries.none { it.categoryId == id } && categories.none { it.parentId == id } && fields.none { it.categoryId == id })
        require(audit.none { it.before?.categoryId == id || it.after?.categoryId == id })
        return copy(categories = categories.filterNot { it.id == id }, categoryNames = categoryNames - id)
    }
    fun addField(categoryId: String, name: String, required: Boolean, type: FieldType = FieldType.TEXT, optionInput: String = ""): DemoBook {
        require(fields.size < 80 && categories.any { it.id == categoryId && !it.archived })
        val options = if (type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT)) FieldValidation.options(optionInput) else emptyList()
        require(type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT)||optionInput.isBlank())
        return copy(fields = fields + DemoField(UUID.randomUUID().toString(), categoryId, cleanName(name), required, type=type, options=options))
    }
    fun renameField(id: String, name: String): DemoBook {
        require(fields.any { it.id == id })
        return copy(fields = fields.map { if (it.id == id) it.copy(label=cleanName(name)) else it })
    }
    fun renameAccount(id: String, name: String): DemoBook {
        require(accounts.any { it.id == id })
        return copy(accountNames = accountNames + (id to cleanName(name)))
    }
    fun deleteAccount(id: String): DemoBook {
        require(accounts.size > 1 && accounts.any { it.id == id && it.openingMinor == 0L })
        require(entries.none { it.accountId == id || it.destinationId == id })
        require(audit.none { e -> listOfNotNull(e.before,e.after).any { it.accountId == id || it.destinationId == id } })
        return copy(accounts = accounts.filterNot { it.id == id }, accountNames = accountNames - id)
    }
    fun archiveField(id: String): DemoBook {
        require(fields.any { it.id == id })
        return copy(fields = fields.map { if (it.id == id) it.copy(archived = true) else it })
    }
    fun deleteField(id: String): DemoBook {
        require(fields.any { it.id == id } && values.values.none { id in it })
        require(audit.none { id in it.beforeFields || id in it.afterFields })
        return copy(fields = fields.filterNot { it.id == id })
    }
    fun putEntry(entry: Entry, input: Map<String,String>): DemoBook {
        require(entries.size < 500 || entries.any { it.id == entry.id })
        require(entry.date.year in 1900..2100)
        val previous = entries.firstOrNull { it.id == entry.id }
        require(previous?.kind!=EntryKind.REFUND && entries.none{it.refundOf==entry.id})
        if(entry.kind==EntryKind.REFUND)require(previous==null && audit.none{it.entryId==entry.id})
        val category = categories.firstOrNull { it.id == entry.categoryId }
        if (category?.archived == true && entry.kind!=EntryKind.REFUND) require(previous?.categoryId == entry.categoryId)
        val active = fields.filter { entry.kind!=EntryKind.REFUND && it.categoryId == entry.categoryId && !it.archived }
        require(input.keys.all { id -> active.any { it.id == id } })
        val normalized = input.mapValues { (id,v) -> FieldValidation.normalize(active.first { it.id == id },v) }.filterValues { it.isNotEmpty() }
        require(active.filter { it.required }.all { it.id in normalized })
        // Archived and previous-category values remain attached as historical data.
        val historical = values[entry.id].orEmpty().filterKeys { id -> active.none { it.id == id } }
        val next = copy(entries = entries.filterNot { it.id == entry.id } + entry, values = values + (entry.id to (historical + normalized)))
        val l = next.ledger
        next.accounts.forEach { l.balance(it.id) }
        next.accounts.map { it.currency }.distinct().forEach { l.totals(it,LocalDate.of(1900,1,1),LocalDate.of(2101,1,1)) }
        val event = DemoAudit(if(previous == null) AuditAction.CREATE else AuditAction.UPDATE,entry.id,java.time.Instant.now(),previous,entry,values[entry.id].orEmpty().toMap(),next.values[entry.id].orEmpty().toMap())
        require(audit.size < 2000)
        return next.copy(audit = audit + event)
    }
    fun deleteEntry(id: String): DemoBook {
        val prior = requireNotNull(entries.firstOrNull { it.id == id })
        require(prior.kind!=EntryKind.REFUND && entries.none{it.refundOf==id})
        require(audit.size < 2000)
        val event = DemoAudit(AuditAction.DELETE,id,java.time.Instant.now(),prior,null,values[id].orEmpty().toMap(),emptyMap())
        return copy(entries = entries.filterNot { it.id == id }, values = values - id, audit = audit + event)
    }
    companion object {
        private fun cleanName(input: String): String = input.trim().also { require(it.isNotEmpty() && it.length <= 48 && it.none(Char::isISOControl)) }
        /** Initial wallet stock is not ordinary period income or expense. */
        fun parseOpening(text:String,currency:String):Long {
            require(currency in setOf("AZN","USD","EUR"))
            val raw=text.trim()
            if(raw.isEmpty())return 0L
            require(raw.length<=18 && raw.matches(Regex("-?[0-9]+([.,][0-9]+)?")))
            val minor=BigDecimal(raw.replace(',','.')).movePointRight(Currency.getInstance(currency).defaultFractionDigits).longValueExact()
            require(minor in -100_000_000_000L..100_000_000_000L)
            return minor
        }
        fun parseAmount(text: String, currency: String): Money {
            val raw = text.trim()
            require(raw.length <= 18 && raw.matches(Regex("[0-9]+([.,][0-9]+)?")))
            val digits = Currency.getInstance(currency).defaultFractionDigits
            require(digits in 0..3)
            val minor = BigDecimal(raw.replace(',', '.')).movePointRight(digits).longValueExact()
            require(minor in 1..100_000_000_000L)
            return Money(minor,currency)
        }
    }
}
