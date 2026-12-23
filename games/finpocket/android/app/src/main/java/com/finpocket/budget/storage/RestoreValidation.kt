package com.finpocket.budget.storage

import com.finpocket.budget.domain.*

/** Restore is deliberately restricted to the default empty destination. Existing data never replaced. */
internal fun CalendarSnapshot.isEmptyRestoreDestination():Boolean{
    val b=finance.journal
    val defaults=DemoBook()
    return b.accounts.toSet()==defaults.accounts.toSet() && b.categories.toSet()==defaults.categories.toSet() &&
        b.accountNames.isEmpty() && b.categoryNames.isEmpty() && b.entries.isEmpty() && b.audit.isEmpty() &&
        b.fields.isEmpty() && b.values.values.all{it.isEmpty()} &&
        finance.planner.budgets.isEmpty() && finance.planner.goals.isEmpty() && finance.planner.movements.isEmpty() &&
        finance.walletLinks.isEmpty() && finance.transferLinks.isEmpty() && payments.isEmpty() && resolutions.isEmpty()
}
internal fun LogicalBackup.Decoded.insertionRows(table:LogicalBackup.Table):List<List<Any?>>{
    val rows=this.rows.getValue(table.name)
    if(table.name!="categories")return rows
    val remaining=rows.toMutableList()
    val added=mutableSetOf<String>()
    val ordered=mutableListOf<List<Any?>>()
    while(remaining.isNotEmpty()){
        val ready=remaining.filter{it[2]==null||it[2] in added}
        require(ready.isNotEmpty())
        ready.forEach{row->require(added.add(row[0] as String));ordered.add(row)}
        remaining.removeAll(ready.toSet())
    }
    return ordered
}
/** Additional semantic validation for data received from outside this installation. */
internal fun validateRestored(snapshot:CalendarSnapshot){
    val b=snapshot.finance.journal
    fun validLabel(s:String)=s.isNotBlank()&&s==s.trim()&&s.length<=48&&s.none(Char::isISOControl)
    require(b.accounts.size in 1..30&&b.categories.size<=80&&b.fields.size<=80&&b.entries.size<=500&&b.audit.size<=2000)
    require(b.accounts.all{it.currency in setOf("AZN","USD","EUR")&&it.openingMinor in -100_000_000_000L..100_000_000_000L})
    require(b.accounts.any{it.id !in snapshot.finance.reserveIds})
    require(b.accountNames.values.all(::validLabel)&&b.categoryNames.values.all(::validLabel))
    val fields=b.fields.associateBy{it.id}
    require(fields.size==b.fields.size)
    b.fields.forEach{field->
        require(field.id.isNotBlank()&&field.id.length<=128&&validLabel(field.label))
        require(b.categories.any{it.id==field.categoryId})
        if(field.type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT))
            require(FieldValidation.options(field.options.joinToString("|"))==field.options)
        else require(field.options.isEmpty())
    }
    fun checkValues(values:Map<String,String>){
        values.forEach{(id,value)->require(value.isNotEmpty()&&FieldValidation.normalize(requireNotNull(fields[id]),value)==value)}
    }
    fun checkEntry(e:Entry){
        require(e.amount.minor in 1..100_000_000_000L&&e.date.year in 1900..2100)
        require(b.accounts.any{it.id==e.accountId&&it.currency==e.amount.currency})
        require(e.destinationId==null||b.accounts.any{it.id==e.destinationId&&it.currency==e.amount.currency})
        // Validate historical snapshots as well as the current ledger.
        when(e.kind){
            EntryKind.TRANSFER -> require(e.categoryId==null && e.destinationId!=null && e.destinationId!=e.accountId)
            EntryKind.INCOME, EntryKind.EXPENSE -> {
                require(e.destinationId==null && b.categories.any{it.id==e.categoryId && it.kind==e.kind})
            }
            EntryKind.REFUND -> {
                require(e.destinationId==null && b.categories.any{it.id==e.categoryId && it.kind==EntryKind.EXPENSE})
                val original=requireNotNull(b.entries.singleOrNull{it.id==e.refundOf})
                require(original.kind==EntryKind.EXPENSE && original.accountId==e.accountId &&
                    original.categoryId==e.categoryId && original.amount.currency==e.amount.currency &&
                    e.date>=original.date && e.amount.minor<=original.amount.minor)
            }
        }
    }
    b.entries.forEach(::checkEntry)
    b.values.values.forEach(::checkValues)
    val latest=mutableMapOf<String,Pair<Entry?,Map<String,String>>>()
    b.audit.forEach{event->
        require(event.at.toEpochMilli()>=0)
        event.before?.let(::checkEntry);event.after?.let(::checkEntry)
        require(event.before!=null || event.beforeFields.isEmpty())
        require(event.after!=null || event.afterFields.isEmpty())
        checkValues(event.beforeFields);checkValues(event.afterFields)
        latest[event.entryId]?.let{require(it.first==event.before&&it.second==event.beforeFields)}
        latest[event.entryId]=event.after to event.afterFields
    }
    b.entries.forEach{e->val last=requireNotNull(latest[e.id]);require(last.first==e&&last.second==b.values[e.id].orEmpty())}
    latest.forEach{(id,last)->require(last.first==b.entries.singleOrNull{it.id==id})}
    require(b.entries.filter{it.kind==EntryKind.REFUND}.none{it.refundOf in snapshot.scheduledEntryIds || it.refundOf in snapshot.finance.linkedEntryIds})
}
