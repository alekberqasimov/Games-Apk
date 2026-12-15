package com.finpocket.budget.domain

/** Explicit batch of manual records. No automatic changes to budgets, plans or archived history.
 * Existing field values are retained; target required values must be supplied individually first. */
internal fun DemoBook.reassignmentCandidates(sourceId:String,targetId:String):List<Entry>{
    val source=requireNotNull(categories.singleOrNull{it.id==sourceId})
    val target=requireNotNull(categories.singleOrNull{it.id==targetId})
    require(source.id!=target.id && source.kind==target.kind && !target.archived)
    return entries.filter{it.categoryId==sourceId && it.kind==source.kind && !it.id.startsWith("scheduled:") && entries.none{r->r.refundOf==it.id}}
}
internal fun DemoBook.reassignEntries(command:JournalCommand.ReassignEntries):DemoBook{
    val candidates=reassignmentCandidates(command.sourceId,command.targetId).associateBy{it.id}
    require(command.entryIds.isNotEmpty() && command.entryIds.size<=500 && command.entryIds.all{it in candidates})
    require(audit.size+command.entryIds.size<=2000)
    var result=this
    command.entryIds.sorted().forEach{id->
        val entry=candidates.getValue(id)
        val active=fields.filter{it.categoryId==command.targetId&&!it.archived}.map{it.id}.toSet()
        val input=values[id].orEmpty().filterKeys{it in active}
        result=result.putEntry(entry.copy(categoryId=command.targetId),input)
        require(result.values[id].orEmpty()==values[id].orEmpty())
    }
    return result
}
