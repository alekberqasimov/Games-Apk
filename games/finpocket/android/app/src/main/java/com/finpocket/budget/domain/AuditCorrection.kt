package com.finpocket.budget.domain

/** Exact previous snapshot as a new audited write, never erase history. */
internal fun DemoBook.correctionInput(index:Int,id:String):Pair<Entry,Map<String,String>>{
    val event=requireNotNull(audit.getOrNull(index))
    require(event.entryId==id && audit.indexOfLast{it.entryId==id}==index)
    require(event.action==AuditAction.UPDATE || event.action==AuditAction.DELETE)
    require(!id.startsWith("scheduled:"))
    val prior=requireNotNull(event.before)
    require(prior.kind!=EntryKind.REFUND && event.after?.kind!=EntryKind.REFUND && entries.none{it.refundOf==id})
    require(entries.singleOrNull{it.id==id}==event.after)
    require(values[id].orEmpty()==event.afterFields)
    val active=fields.filter{it.categoryId==prior.categoryId&&!it.archived}.map{it.id}.toSet()
    return prior to event.beforeFields.filterKeys{it in active}
}
internal fun DemoBook.applyCorrection(index:Int,id:String):DemoBook{
    val (prior,input)=correctionInput(index,id)
    val next=putEntry(prior,input)
    require(next.values[id].orEmpty()==audit[index].beforeFields)
    return next
}

/** Proposed standalone refund contract. Not persisted or included in reports yet. */
internal data class ExpenseRefund(val id:String,val originalId:String,val received:Money,val date:java.time.LocalDate)
internal object RefundRules{
    fun validate(entries:List<Entry>,refunds:List<ExpenseRefund>){
        val byId=entries.associateBy{it.id}
        require(byId.size==entries.size && refunds.map{it.id}.toSet().size==refunds.size)
        refunds.groupBy{it.originalId}.forEach{(id,rows)->
            val original=requireNotNull(byId[id])
            require(original.kind==EntryKind.EXPENSE)
            var sum=0L
            rows.forEach{refund->
                require(refund.id.isNotBlank()&&refund.id !in byId&&refund.received.currency==original.amount.currency)
                require(refund.received.minor>0&&refund.date>=original.date&&refund.date.year in 1900..2100)
                sum=Math.addExact(sum,refund.received.minor)
            }
            require(sum<=original.amount.minor)
        }
    }
}

/** Actual received refund; initial implementation credits the original ordinary wallet. */
internal fun DemoBook.refundEntry(command:JournalCommand.AddRefund):Entry{
    val original=requireNotNull(entries.singleOrNull{it.id==command.originalId})
    require(original.kind==EntryKind.EXPENSE && !original.id.startsWith("scheduled:"))
    require(command.date.year in 1900..2100 && command.date>=original.date && command.date<=java.time.LocalDate.now())
    require(command.amount.currency==original.amount.currency && command.amount.minor in 1..100_000_000_000L)
    require(entries.none{it.id==command.id} && audit.none{it.entryId==command.id})
    val already=entries.filter{it.refundOf==original.id}.fold(0L){sum,e->Math.addExact(sum,e.amount.minor)}
    require(command.amount.minor<=Math.subtractExact(original.amount.minor,already))
    return Entry(command.id,EntryKind.REFUND,original.accountId,command.amount,command.date,original.categoryId,refundOf=original.id)
}
