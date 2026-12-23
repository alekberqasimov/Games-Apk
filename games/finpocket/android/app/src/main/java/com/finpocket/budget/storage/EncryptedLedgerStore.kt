package com.finpocket.budget.storage

import android.content.Context
import androidx.room.Room
import androidx.room.RoomDatabase
import com.finpocket.budget.domain.*
import org.json.JSONObject
import java.time.LocalDate
import java.time.Instant
import java.util.concurrent.Callable
import java.util.UUID

/**
 * Encrypted local storage. Debug and closed end-user UAT share the same command boundary.
 * Call off the main thread. All mutations are validated and audited in one
 * transaction. No destructive migration or plaintext fallback is configured.
 */
internal class EncryptedLedgerStore private constructor(
    private val db:StorageDatabase,
    private val secret:ByteArray,
    private val syntheticCaptureTest:Boolean
): AutoCloseable {
    private var closed=false
    @Synchronized private fun <T> tx(block:()->T):T {
        check(!closed) { "Storage closed" }
        return db.runInTransaction(Callable { block() })
    }
    private fun ledger():Ledger {
        val dao=db.dao()
        return Ledger(dao.accounts().map{it.domain()},dao.categories().map{it.domain()},dao.entries().map{it.domain()})
    }
    fun seed(account:Account, category:Category) = tx {
        require(db.dao().accounts().size < 30 && db.dao().categories().size < 80)
        db.dao().insertAccount(StoredAccount(account.id,account.currency,account.openingMinor))
        db.dao().insertCategory(StoredCategory(category.id,category.kind.name,category.parentId,category.archived))
        ledger()
        Unit
    }
    private fun cleanLabel(raw:String):String=raw.trim().also {
        require(it.isNotEmpty() && it.length<=48 && it.none(Char::isISOControl))
    }
    fun accounts():List<StoredAccount> = tx { db.dao().accounts() }
    fun categories():List<StoredCategory> = tx { db.dao().categories() }
    fun addAccount(account:Account,label:String) = tx {
        val dao=db.dao()
        require(dao.accounts().size<30 && account.currency in setOf("AZN","USD","EUR"))
        require(account.openingMinor in -100_000_000_000L..100_000_000_000L)
        dao.insertAccount(StoredAccount(account.id,account.currency,account.openingMinor,cleanLabel(label)))
        ledger()
        Unit
    }
    fun addCategory(category:Category,label:String) = tx {
        val dao=db.dao()
        val categories=dao.categories()
        require(categories.size<80 && !category.archived)
        if(category.parentId!=null) require(categories.any{it.id==category.parentId && !it.archived && it.kind==category.kind.name})
        dao.insertCategory(StoredCategory(category.id,category.kind.name,category.parentId,false,cleanLabel(label)))
        ledger()
        Unit
    }
    fun renameAccount(id:String,label:String) = tx { require(db.goalLinkDao().wallets().none{it.accountId==id}); check(db.dao().renameAccount(id,cleanLabel(label))==1) }
    fun renameCategory(id:String,label:String) = tx { check(db.dao().renameCategory(id,cleanLabel(label))==1) }
    private fun readFields():List<DemoField> {
        val dao=db.dao()
        val options=dao.allOptions().groupBy{it.fieldId}
        return dao.fields().map{row->row.domain(options[row.id].orEmpty().map{it.value})}
    }
    fun fields():List<DemoField> = tx { readFields() }
    fun values(entryId:String):Map<String,String> = tx {
        db.dao().values(entryId).associate{it.fieldId to it.value}
    }
    fun addField(categoryId:String,label:String,required:Boolean,type:FieldType=FieldType.TEXT,optionInput:String=""):String=tx {
        val dao=db.dao()
        require(dao.fields().size<80 && dao.categories().any{it.id==categoryId && !it.archived})
        val options=if(type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT)) FieldValidation.options(optionInput) else emptyList()
        require(type in setOf(FieldType.SELECT,FieldType.MULTI_SELECT) || optionInput.isBlank())
        val id=UUID.randomUUID().toString()
        dao.insertField(StoredField(id,categoryId,cleanLabel(label),type.name,required,false))
        if(options.isNotEmpty()) dao.insertOptions(options.mapIndexed{index,value->StoredOption(id,index,value)})
        id
    }
    fun renameField(id:String,label:String)=tx { check(db.dao().renameField(id,cleanLabel(label))==1) }
    fun archiveField(id:String)=tx { check(db.dao().archiveField(id)==1) }
    // Field definitions with historical references are retained. No destructive field deletion.
    private fun fieldSnapshot(values:Map<String,String>,fields:List<DemoField>):String {
        val byId=fields.associateBy{it.id}
        val json=JSONObject()
        values.toSortedMap().forEach{(id,value)->
            val field=requireNotNull(byId[id])
            json.put(id,JSONObject().put("label",field.label).put("type",field.type.name).put("value",value))
        }
        return json.toString()
    }
    fun put(entry:Entry,input:Map<String,String> = emptyMap()) = putInternal(entry,input,false)

    private fun putInternal(entry:Entry,input:Map<String,String>,linked:Boolean,scheduled:Boolean=false) = tx {
        if(scheduled) {
            require(!linked && entry.id.startsWith("scheduled:") && db.dao().entries().none{it.id==entry.id} && db.dao().audit().none{it.entryId==entry.id})
        } else {
            require(!entry.id.startsWith("scheduled:") && db.scheduleDao().resolutions().none{it.entryId==entry.id})
        }
        val reserves=db.goalLinkDao().wallets().map{it.accountId}.toSet()
        if(!linked) {
            require(entry.accountId !in reserves && entry.destinationId !in reserves)
            require(db.goalLinkDao().transfers().none{it.entryId==entry.id})
        }else {
            require((entry.accountId in reserves)!=(entry.destinationId in reserves))
            require(db.dao().entries().none{it.id==entry.id})
        }
        require(entry.date.year in 1900..2100 && entry.amount.minor <= 100_000_000_000L)
        val dao=db.dao()
        val existing=dao.entries()
        val prior=existing.firstOrNull{it.id==entry.id}
        require(prior?.kind!=EntryKind.REFUND.name && existing.none{it.refundOf==entry.id})
        if(entry.kind==EntryKind.REFUND){
            require(!linked&&!scheduled&&prior==null&&dao.audit().none{it.entryId==entry.id})
            require(entry.date<=LocalDate.now())
            val original=requireNotNull(entry.refundOf)
            require(!original.startsWith("scheduled:") && db.scheduleDao().resolutions().none{it.entryId==original})
            require(db.goalLinkDao().transfers().none{it.entryId==original})
        }
        require(existing.size<500 || prior!=null)
        val categories=dao.categories().map{it.domain()}
        val category=categories.firstOrNull{it.id==entry.categoryId}
        if(category?.archived==true && entry.kind!=EntryKind.REFUND) require(prior?.categoryId==entry.categoryId)
        val accounts=dao.accounts().map{it.domain()}
        val next=Ledger(accounts,categories,existing.filterNot{it.id==entry.id}.map{it.domain()}+entry)
        accounts.forEach { next.balance(it.id) }
        accounts.map{it.currency}.distinct().forEach { next.totals(it,LocalDate.of(1900,1,1),LocalDate.of(2101,1,1)) }
        val fields=readFields()
        val active=fields.filter{entry.kind!=EntryKind.REFUND && it.categoryId==entry.categoryId && !it.archived}
        val activeIds=active.map{it.id}.toSet()
        require(input.keys.all{it in activeIds})
        val normalized=input.mapValues{(id,value)->FieldValidation.normalize(active.first{it.id==id},value)}
            .filterValues{it.isNotEmpty()}
        require(active.filter{it.required}.all{it.id in normalized})
        val beforeValues=dao.values(entry.id).associate{it.fieldId to it.value}
        // Preserve archived and previous-category values on edits.
        val afterValues=beforeValues.filterKeys{it !in activeIds}+normalized
        require(dao.auditCount()<2000)
        val row=StoredEntry.from(entry)
        val beforeSnapshot=if(prior==null) null else fieldSnapshot(beforeValues,fields)
        val afterSnapshot=fieldSnapshot(afterValues,fields)
        dao.upsertEntry(row)
        dao.clearValues(entry.id)
        if(afterValues.isNotEmpty()) dao.insertValues(afterValues.map{(id,value)->StoredValue(entry.id,id,value)})
        dao.insertAudit(StoredAudit(entryId=entry.id,action=if(prior==null)"CREATE" else "UPDATE",atMillis=System.currentTimeMillis(),beforeJson=prior?.snapshot(),afterJson=row.snapshot(),beforeFieldsJson=beforeSnapshot,afterFieldsJson=afterSnapshot))
        Unit
    }
    fun delete(id:String) = tx {
        val dao=db.dao()
        require(db.goalLinkDao().transfers().none{it.entryId==id})
        require(db.scheduleDao().resolutions().none{it.entryId==id})
        val prior=requireNotNull(dao.entries().firstOrNull{it.id==id})
        require(prior.kind!=EntryKind.REFUND.name && dao.entries().none{it.refundOf==id})
        require(dao.auditCount()<2000)
        val beforeFields=fieldSnapshot(dao.values(id).associate{it.fieldId to it.value},readFields())
        // Field values cascade with the entry; historical snapshots remain.
        check(dao.deleteEntry(id)==1)
        dao.insertAudit(StoredAudit(entryId=id,action="DELETE",atMillis=System.currentTimeMillis(),beforeJson=prior.snapshot(),afterJson=null,beforeFieldsJson=beforeFields))
        Unit
    }
    /** Initialize a genuinely empty sandbox, never replace a partial ledger. */
    fun loadJournal():DemoBook=tx {
        val dao=db.dao()
        if(dao.accounts().isEmpty()) {
            check(dao.categories().isEmpty() && dao.entries().isEmpty() && dao.fields().isEmpty() && dao.auditCount()==0)
            check(db.plannerDao().budgets().isEmpty() && db.plannerDao().goals().isEmpty() && db.plannerDao().movements().isEmpty())
            check(db.goalLinkDao().wallets().isEmpty() && db.goalLinkDao().transfers().isEmpty())
            check(db.scheduleDao().payments().isEmpty() && db.scheduleDao().resolutions().isEmpty())
            val defaults=DemoBook()
            defaults.accounts.forEach{dao.insertAccount(StoredAccount(it.id,it.currency,it.openingMinor))}
            defaults.categories.forEach{dao.insertCategory(StoredCategory(it.id,it.kind.name,it.parentId,it.archived))}
        }
        readJournal()
    }

    private fun readJournal():DemoBook {
        val dao=db.dao()
        val accounts=dao.accounts()
        val categories=dao.categories()
        val entries=dao.entries().map{it.domain()}
        val groupedValues=dao.allValues().groupBy{it.entryId}
        val book=DemoBook(
            accounts=accounts.map{it.domain()},
            categories=categories.map{it.domain()},
            entries=entries,
            accountNames=accounts.mapNotNull{a->a.label?.let{a.id to it}}.toMap(),
            categoryNames=categories.mapNotNull{c->c.label?.let{c.id to it}}.toMap(),
            fields=readFields(),
            values=entries.associate{entry->entry.id to groupedValues[entry.id].orEmpty().associate{it.fieldId to it.value}},
            audit=dao.audit().map{it.toDemoAudit()}
        )
        check(book.accounts.isNotEmpty())
        val ledger=book.ledger
        book.accounts.forEach{ledger.balance(it.id)}
        book.accounts.map{it.currency}.distinct().forEach{
            ledger.totals(it,LocalDate.of(1900,1,1),LocalDate.of(2101,1,1))
        }
        return book
    }

    /**
     * Optimistic state check and exactly one command in a single Room transaction.
     * Domain rules also protect metadata referenced by historical audit rows.
     * Never delete/reinsert the complete database or overwrite a stale snapshot.
     */
    fun execute(expected:DemoBook,command:JournalCommand):DemoBook=tx {
        val current=readJournal()
        require(current==expected) { "Stale journal; reload required" }
        assembleFinance(current,readPlanning(current)).checkJournalCommand(command)
        val next=command.applyTo(current)
        val dao=db.dao()
        when(command) {
            is JournalCommand.AddAccount -> {
                val row=next.accounts.last()
                dao.insertAccount(StoredAccount(row.id,row.currency,row.openingMinor,next.accountNames.getValue(row.id)))
            }
            is JournalCommand.RenameAccount -> check(dao.renameAccount(command.id,next.accountNames.getValue(command.id))==1)
            is JournalCommand.DeleteAccount -> check(dao.deleteAccount(command.id)==1)
            is JournalCommand.AddCategory -> {
                val row=next.categories.last()
                dao.insertCategory(StoredCategory(row.id,row.kind.name,row.parentId,row.archived,next.categoryNames.getValue(row.id)))
            }
            is JournalCommand.RenameCategory -> check(dao.renameCategory(command.id,next.categoryNames.getValue(command.id))==1)
            is JournalCommand.ArchiveCategory -> check(dao.archiveCategory(command.id)==1)
            is JournalCommand.RestoreCategory -> check(dao.restoreCategory(command.id)==1)
            is JournalCommand.ReassignEntries -> {
                command.entryIds.sorted().forEach{id->
                    val entry=next.entries.single{it.id==id}
                    val active=next.fields.filter{it.categoryId==entry.categoryId&&!it.archived}.map{it.id}.toSet()
                    put(entry,next.values[id].orEmpty().filterKeys{it in active})
                }
            }
            is JournalCommand.DeleteCategory -> check(dao.deleteCategory(command.id)==1)
            is JournalCommand.AddField -> {
                val row=next.fields.last()
                dao.insertField(StoredField(row.id,row.categoryId,row.label,row.type.name,row.required,row.archived))
                if(row.options.isNotEmpty()) dao.insertOptions(row.options.mapIndexed{i,v->StoredOption(row.id,i,v)})
            }
            is JournalCommand.RenameField -> check(dao.renameField(command.id,next.fields.first{it.id==command.id}.label)==1)
            is JournalCommand.ArchiveField -> check(dao.archiveField(command.id)==1)
            is JournalCommand.DeleteField -> check(dao.deleteField(command.id)==1)
            is JournalCommand.PutEntry -> put(command.entry,command.values)
            is JournalCommand.AddRefund -> put(current.refundEntry(command),emptyMap())
            is JournalCommand.DeleteEntry -> delete(command.id)
            is JournalCommand.CorrectFromAudit -> {
                val (entry,fields)=current.correctionInput(command.index,command.id)
                put(entry,fields)
            }
            is JournalCommand.LoadSample -> next.entries.forEach{put(it,emptyMap())}
        }
        val actual=readJournal()
        check(actual.sameJournalContent(next)) { "Journal reconciliation failed" }
        actual
    }

    private fun readPlanning(journal:DemoBook):PlanningBook {
        val dao=db.plannerDao()
        val budgets=dao.budgets().map{it.domain()}
        val goals=dao.goals().map{it.domain()}
        val movements=dao.movements().map{it.domain()}
        check(budgets.size<=100 && goals.size<=50 && movements.size<=2000)
        check(budgets.all{b->b.ceiling.currency in setOf("AZN","USD","EUR") &&
            (b.categoryId==null || journal.categories.any{it.id==b.categoryId && it.kind==EntryKind.EXPENSE})})
        check(goals.all{it.target.currency in setOf("AZN","USD","EUR")})
        check(movements.all{m->goals.any{it.id==m.goalId}})
        goals.forEach{goal->
            val history=movements.filter{it.goalId==goal.id}
            GoalMath.evaluate(goal,history,maxOf(goal.due,history.maxOfOrNull{it.date}?:goal.start))
        }
        return PlanningBook(budgets,goals,movements)
    }

    fun loadPlanning():PlanningBook=tx { readPlanning(readJournal()) }

    private fun assembleFinance(journal:DemoBook,planner:PlanningBook):FinanceSnapshot =
        FinanceSnapshot(journal,planner,db.goalLinkDao().wallets().map{it.domain()},
            db.goalLinkDao().transfers().map{it.domain()}).validateLinks()

    fun loadFinance():FinanceSnapshot=tx {
        val journal=loadJournal()
        assembleFinance(journal,readPlanning(journal))
    }
    private fun readFinance():FinanceSnapshot {
        val journal=readJournal()
        return assembleFinance(journal,readPlanning(journal))
    }

    fun executeFinance(expected:FinanceSnapshot,command:JournalCommand):FinanceSnapshot=tx {
        val current=readFinance()
        require(current==expected) { "Stale finance snapshot; reload required" }
        current.checkJournalCommand(command)
        execute(current.journal,command)
        val actual=readFinance()
        check(actual.planner==current.planner && actual.walletLinks==current.walletLinks && actual.transferLinks==current.transferLinks)
        actual
    }
    fun executeFinance(expected:FinanceSnapshot,command:PlanningCommand):FinanceSnapshot=tx {
        val current=readFinance()
        require(current==expected) { "Stale finance snapshot; reload required" }
        current.checkPlanningCommand(command)
        executePlanning(current.planner,command)
        val actual=readFinance()
        check(actual.journal==current.journal && actual.walletLinks==current.walletLinks && actual.transferLinks==current.transferLinks)
        actual
    }

    /** Linked reserve, movement, transfer and audit are committed or rolled back together. */
    fun executeFinance(expected:FinanceSnapshot,command:GoalWalletCommand):FinanceSnapshot=tx {
        val current=readFinance()
        require(current==expected) { "Stale finance snapshot; reload required" }
        val next=current.apply(command)
        when(command) {
            is GoalWalletCommand.Create -> {
                val account=next.journal.accounts.single{it.id==command.reserveId}
                db.dao().insertAccount(StoredAccount(account.id,account.currency,0L,next.journal.accountNames.getValue(account.id)))
                persistPlanning(current.planner,next.planner)
                db.goalLinkDao().insertWallet(StoredGoalWallet(command.goal.id,account.id))
            }
            is GoalWalletCommand.Move -> {
                val entry=next.journal.entries.single{it.id==command.movementId}
                putInternal(entry,emptyMap(),true)
                persistPlanning(current.planner,next.planner)
                db.goalLinkDao().insertTransfer(StoredGoalTransfer(command.movementId,entry.id))
            }
        }
        val actual=readFinance()
        check(actual.journal.sameJournalContent(next.journal))
        check(actual.planner.budgets.toSet()==next.planner.budgets.toSet() &&
            actual.planner.goals.toSet()==next.planner.goals.toSet() && actual.planner.movements==next.planner.movements)
        check(actual.walletLinks.toSet()==next.walletLinks.toSet() && actual.transferLinks.toSet()==next.transferLinks.toSet())
        actual
    }

    /** Row-level planner changes, always called inside the enclosing transaction. */
    private fun persistPlanning(current:PlanningBook,next:PlanningBook) {
        val dao=db.plannerDao()
        val previous=current.budgets.map{StoredBudget.from(it)}.associateBy{it.identity()}
        val desired=next.budgets.map{StoredBudget.from(it)}.associateBy{it.identity()}
        check(desired.size==next.budgets.size)
        previous.filterKeys{it !in desired}.values.forEach{check(dao.deleteBudget(it)==1)}
        desired.forEach{(key,row)->
            val prior=previous[key]
            if(prior==null)dao.insertBudget(row) else if(prior!=row)check(dao.updateBudget(row)==1)
        }
        val oldGoals=current.goals.associateBy{it.id}
        check(next.goals.map{it.id}.containsAll(oldGoals.keys))
        next.goals.forEach{goal->
            val prior=oldGoals[goal.id]
            if(prior==null)dao.insertGoal(StoredGoal.from(goal))
            else if(prior!=goal)check(dao.updateGoal(StoredGoal.from(goal))==1)
        }
        check(next.movements.take(current.movements.size)==current.movements)
        next.movements.drop(current.movements.size).forEach{dao.insertMovement(StoredGoalMovement.from(it))}
    }

    fun executePlanning(expected:PlanningBook,command:PlanningCommand):PlanningBook=tx {
        val journal=readJournal()
        val current=readPlanning(journal)
        require(current==expected) { "Stale planner; reload required" }
        val finance=assembleFinance(journal,current)
        val next=finance.apply(command).planner
        persistPlanning(current,next)
        val actual=readFinance()
        check(actual.planner.budgets.toSet()==next.budgets.toSet() &&
            actual.planner.goals.toSet()==next.goals.toSet() && actual.planner.movements==next.movements)
        check(actual.journal==journal)
        actual.planner
    }

    private fun readCalendar():CalendarSnapshot {
        val dao=db.scheduleDao()
        return CalendarSnapshot(readFinance(),dao.payments().map{it.domain()},dao.resolutions().map{it.domain()})
    }

    fun loadCalendar():CalendarSnapshot=tx {
        loadJournal()
        readCalendar()
    }

    /** All UI mutations share the same optimistic calendar/finance snapshot and transaction. */
    fun executeCalendar(expected:CalendarSnapshot,command:JournalCommand):CalendarSnapshot=tx {
        val current=readCalendar()
        require(current==expected) { "Stale calendar snapshot; reload required" }
        current.checkJournalCommand(command)
        executeFinance(current.finance,command)
        readCalendar().also{check(it.payments==current.payments && it.resolutions==current.resolutions)}
    }

    fun executeCalendar(expected:CalendarSnapshot,command:PlanningCommand):CalendarSnapshot=tx {
        val current=readCalendar()
        require(current==expected) { "Stale calendar snapshot; reload required" }
        executeFinance(current.finance,command)
        readCalendar().also{check(it.payments==current.payments && it.resolutions==current.resolutions)}
    }

    fun executeCalendar(expected:CalendarSnapshot,command:GoalWalletCommand):CalendarSnapshot=tx {
        val current=readCalendar()
        require(current==expected) { "Stale calendar snapshot; reload required" }
        executeFinance(current.finance,command)
        readCalendar().also{check(it.payments==current.payments && it.resolutions==current.resolutions)}
    }

    /** Manual confirmation only. Entry, custom fields, audit and occurrence decision share one transaction. */
    fun executeCalendar(expected:CalendarSnapshot,command:CalendarCommand,now:Instant=Instant.now()):CalendarSnapshot=tx {
        val current=readCalendar()
        require(current==expected) { "Stale calendar snapshot; reload required" }
        val preview=current.applyPreview(command,now) // Validate before writing.
        val dao=db.scheduleDao()
        fun record(id:String,date:LocalDate,decision:ScheduleDecision,entryId:String?) {
            dao.insertResolution(StoredResolution.from(ScheduleResolution(id,date,decision,entryId,now.toEpochMilli())))
        }
        when(command) {
            is CalendarCommand.Add -> {
                current.validateNew(command.payment)
                dao.insertPayment(StoredPayment.from(command.payment))
            }
            is CalendarCommand.Enable -> check(dao.enable(command.id,command.enabled)==1)
            is CalendarCommand.ReviseSubscription -> {
                val (old,next)=current.subscriptionRevision(command,now)
                check(dao.endAt(old.id,requireNotNull(old.endInclusive).toEpochDay())==1)
                dao.insertPayment(StoredPayment.from(next))
            }
            is CalendarCommand.Post -> {
                val review=current.target(command.id,command.date,now)
                val occurrence=review.occurrence
                require(occurrence.due<=now)
                require(occurrence.state==OccurrenceState.DUE ||
                    (occurrence.state==OccurrenceState.CONFLICT && review.possibleMatches.isNotEmpty() && command.confirmSeparate))
                require(current.finance.journal.entries.none{it.id==occurrence.entry.id})
                putInternal(occurrence.entry,command.values,false,scheduled=true)
                record(command.id,command.date,ScheduleDecision.POSTED,occurrence.entry.id)
            }
            is CalendarCommand.Match -> {
                val review=current.target(command.id,command.date,now)
                require(review.occurrence.due<=now && review.occurrence.state==OccurrenceState.CONFLICT)
                require(review.possibleMatches.any{it.id==command.entryId})
                record(command.id,command.date,ScheduleDecision.MATCHED,command.entryId)
            }
            is CalendarCommand.Skip -> {
                val review=current.target(command.id,command.date,now)
                require(current.finance.journal.entries.none{it.id==review.occurrence.entry.id})
                record(command.id,command.date,ScheduleDecision.SKIPPED,null)
            }
        }
        val actual=readCalendar()
        if(command !is CalendarCommand.Post) check(actual.finance==current.finance)
        if(command is CalendarCommand.ReviseSubscription) check(actual==preview)
        if(command is CalendarCommand.Post) {
            check(actual.finance.journal.entries.size==current.finance.journal.entries.size+1)
            check(actual.finance.journal.audit.size==current.finance.journal.audit.size+1)
            check(actual.finance.planner==current.finance.planner && actual.finance.walletLinks==current.finance.walletLinks &&
                actual.finance.transferLinks==current.finance.transferLinks)
        }
        actual
    }

    /** Staged storage contract: synthetic instrumentation only until an actual consent,
     * permission and lock authority is integrated. Caller booleans are NOT authorization.
     */
    private fun checkCaptureFixture(){check(syntheticCaptureTest){"Capture activation not available"}}
    private fun readCapture():CaptureInboxReview.State{
        val dao=db.captureDao()
        return CaptureInboxReview.State(dao.pending().map{it.domain()},dao.tombstones().associate{it.token to it.expiresAt})
    }
    private fun saveCapture(before:CaptureInboxReview.State,after:CaptureInboxReview.State){
        val dao=db.captureDao()
        val old=before.pending.associateBy{it.token}
        val next=after.pending.associateBy{it.token}
        (old.keys-next.keys).forEach{check(dao.deletePending(it)==1)}
        (next.keys-old.keys).forEach{dao.insertPending(StoredCapturePending.from(next.getValue(it)))}
        require((old.keys intersect next.keys).all{old[it]==next[it]})
        (before.tombstones.keys-after.tombstones.keys).forEach{check(dao.deleteTombstone(it)==1)}
        (after.tombstones.keys-before.tombstones.keys).forEach{dao.insertTombstone(StoredCaptureTombstone(it,after.tombstones.getValue(it)))}
        require((before.tombstones.keys intersect after.tombstones.keys).all{before.tombstones[it]==after.tombstones[it]})
        val saved=readCapture()
        check(saved.pending.toSet()==after.pending.toSet()&&saved.tombstones==after.tombstones)
    }
    /** Domain-separated keyed delivery token. Only opaque synthetic event IDs allowed in this stage. */
    private fun captureToken(profile:String,eventId:String):String{
        require(profile=="synthetic-v1"&&eventId.matches(Regex("[A-Za-z0-9_-]{1,128}")))
        val mac=javax.crypto.Mac.getInstance("HmacSHA256")
        mac.init(javax.crypto.spec.SecretKeySpec(secret,"HmacSHA256"))
        val derived=mac.doFinal("finpocket/capture-token-key/v1".toByteArray(Charsets.UTF_8))
        return try{
            val tokenMac=javax.crypto.Mac.getInstance("HmacSHA256")
            tokenMac.init(javax.crypto.spec.SecretKeySpec(derived,"HmacSHA256"))
            tokenMac.doFinal((profile+":"+eventId).toByteArray(Charsets.UTF_8)).joinToString(""){"%02x".format(it.toInt() and 255)}
        }finally{derived.fill(0)}
    }
    fun captureFixtureState():CaptureInboxReview.State=tx{checkCaptureFixture();readCapture()}
    fun captureFixtureIngest(gate:CaptureInboxReview.Gate,ticket:Long,eventId:String,candidate:CaptureRuleReview.Candidate,observedAt:Long,now:Long):CaptureInboxReview.Outcome=tx{
        checkCaptureFixture()
        val before=readCapture()
        val token=captureToken(candidate.sourceProfile,eventId)
        val result=CaptureInboxReview.ingest(before,gate,ticket,CaptureInboxReview.Pending(token,observedAt,candidate),now)
        saveCapture(before,result.state)
        result.outcome
    }
    fun captureFixtureReject(token:String,now:Long)=tx{
        checkCaptureFixture()
        val before=readCapture()
        saveCapture(before,CaptureInboxReview.reject(before,token,now))
    }
    fun captureFixtureClear(now:Long)=tx{
        checkCaptureFixture()
        val before=readCapture()
        saveCapture(before,CaptureInboxReview.clearPending(before,now))
    }
    fun captureFixtureRules():List<CaptureRuleReview.Rule> = tx{checkCaptureFixture();db.captureDao().rules().map{it.domain()}}
    fun captureFixturePutRule(rule:CaptureRuleReview.Rule,expectedVersion:Int?)=tx{
        checkCaptureFixture()
        require(rule.sourceProfile=="synthetic-v1")
        val current=db.captureDao().rules()
        val prior=current.singleOrNull{it.id==rule.id}
        require(prior?.version==expectedVersion)
        require(if(prior==null) current.size<100&&rule.version==1 else rule.version==Math.addExact(prior.version,1))
        val finance=readCalendar().finance
        if(rule.enabled){
            require(finance.journal.accounts.any{it.id==rule.accountId&&it.currency==rule.currency}&&rule.accountId !in finance.reserveIds)
            require(finance.journal.categories.any{it.id==rule.categoryId&&it.kind==rule.kind&&!it.archived})
        }
        db.captureDao().putRule(StoredCaptureRule.from(rule))
    }
    /** Explicit synthetic confirmation, never a live posting API. Entry + audit + tombstone atomic. */
    fun captureFixtureConfirm(expected:CalendarSnapshot,gate:CaptureInboxReview.Gate,ticket:Long,token:String,
        accountId:String,categoryId:String,values:Map<String,String>,confirmSeparate:Boolean,now:Long):CalendarSnapshot=tx{
        checkCaptureFixture()
        val before=readCapture()
        val clean=CaptureInboxReview.prune(before,now)
        val item=requireNotNull(clean.pending.singleOrNull{it.token==token})
        val c=item.candidate
        require(gate.admits(ticket,c.sourceProfile)&&now>=item.observedAt)
        val current=readCalendar()
        require(current==expected)
        val id="capture:"+token
        val book=current.finance.journal
        require(book.entries.none{it.id==id}&&book.audit.none{it.entryId==id})
        require(accountId !in current.finance.reserveIds)
        require(book.categories.any{it.id==categoryId&&it.kind==c.kind&&!it.archived})
        val entry=Entry(id,c.kind,accountId,c.amount,c.date,categoryId)
        require(confirmSeparate||EntryReview.duplicates(book,entry).isEmpty())
        val saved=executeCalendar(current,JournalCommand.PutEntry(entry,values))
        saveCapture(before,CaptureInboxReview.reject(clean,token,now))
        check(saved.finance.journal.entries.size==book.entries.size+1&&saved.finance.journal.audit.size==book.audit.size+1)
        saved
    }

    /** One consistent validated logical snapshot; schema-specific allowlist. */
    fun portablePayload(expected:CalendarSnapshot):ByteArray=tx {
        require(readCalendar()==expected) { "Stale backup snapshot" }
        val sql=db.openHelper.writableDatabase
        val rows=LogicalBackup.tables.associate{table->
            val values=mutableListOf<List<Any?>>()
            val columns=table.columns.joinToString(","){it.name}
            val keys=table.keys.joinToString(",")
            sql.query("SELECT $columns FROM ${table.name} ORDER BY $keys").use{cursor->
                while(cursor.moveToNext()){
                    require(values.size<table.maxRows)
                    values+=table.columns.mapIndexed{index,column->
                        when{
                            cursor.isNull(index)->null
                            column.integer->cursor.getLong(index)
                            else->cursor.getString(index)
                        }
                    }
                }
            }
            table.name to values
        }
        LogicalBackup.encode(rows)
    }
    /** One encrypted SQLite transaction. Only default empty destination is allowed.
     * Any failed FK/domain/readback check rolls back all inserted rows and default deletion. */
    fun restorePortable(expected:CalendarSnapshot,payload:ByteArray):CalendarSnapshot=tx{
        val current=readCalendar()
        require(current==expected&&current.isEmptyRestoreDestination())
        // Capture state is deliberately excluded from portable backups. Never silently
        // activate or remap local pending/rules against replacement financial records.
        require(db.captureDao().pending().isEmpty()&&db.captureDao().rules().isEmpty())
        val decoded=LogicalBackup.decode(payload)
        val sql=db.openHelper.writableDatabase
        LogicalBackup.tables.asReversed().forEach{table->sql.execSQL("DELETE FROM ${table.name}")}
        LogicalBackup.tables.forEach{table->
            val columns=table.columns.joinToString(","){it.name}
            val placeholders=table.columns.joinToString(","){"?"}
            decoded.insertionRows(table).forEach{row->
                sql.execSQL("INSERT INTO ${table.name} ($columns) VALUES ($placeholders)",row.toTypedArray())
            }
        }
        sql.query("PRAGMA foreign_key_check").use{require(!it.moveToFirst())}
        val restored=readCalendar()
        validateRestored(restored)
        // Roundtrip every table, including audit, not just the account/entry counts.
        val roundtrip=portablePayload(restored)
        try{
            val actual=LogicalBackup.decode(roundtrip)
            require(LogicalBackup.tables.all{table->
                actual.rows.getValue(table.name).toSet()==decoded.rows.getValue(table.name).toSet()
            })
        }finally{roundtrip.fill(0)}
        restored
    }
    fun csvExport(expected:CalendarSnapshot):ByteArray=tx{
        val current=readCalendar();require(current==expected);JournalCsv.export(current.finance.journal)
    }
    fun importCsv(expected:CalendarSnapshot,bytes:ByteArray):CalendarSnapshot=tx{
        var current=readCalendar();require(current==expected)
        val plan=JournalCsv.preview(current,bytes)
        require(plan.additions.isNotEmpty())
        plan.additions.forEach{entry->current=executeCalendar(current,JournalCommand.PutEntry(entry,emptyMap()))}
        current
    }
    fun balance(accountId:String):Money=tx { ledger().balance(accountId) }
    fun entries():List<Entry> = tx { db.dao().entries().map{it.domain()} }
    fun audit():List<StoredAudit> = tx { db.dao().audit() }
    @Synchronized override fun close() {
        if(closed) return
        // Keep the singleton occupied if close fails; never start a second
        // instance against a potentially live connection.
        db.close()
        secret.fill(0)
        closed=true
        synchronized(Companion){active=false}
    }

    companion object {
        private var active=false

        /** Read-only test assertion. Never releases or forcibly closes a connection. */
        @Synchronized internal fun assertClosedForInstrumentation(context:Context) {
            check(com.finpocket.budget.BuildConfig.DEBUG && !com.finpocket.budget.BuildConfig.END_USER_UI)
            check(context.packageName=="com.finpocket.budget.test")
            check(!active) { "Refuse fixture cleanup while encrypted storage is open" }
        }

        @Synchronized fun open(context:Context):EncryptedLedgerStore {
            check(!active) { "Storage already open" }
            System.loadLibrary("sqlcipher")
            val passphrase=LedgerKeyVault.obtain(context)
            var opened:StorageDatabase?=null
            try {
                val database=Room.databaseBuilder(context.applicationContext,StorageDatabase::class.java,LedgerKeyVault.DB_NAME)
                    .openHelperFactory(PreservingCipherFactory(passphrase))
                    .addMigrations(MIGRATION_1_2,MIGRATION_2_3,MIGRATION_3_4,MIGRATION_4_5,MIGRATION_5_6,MIGRATION_6_7)
                    .setJournalMode(RoomDatabase.JournalMode.TRUNCATE)
                    .build()
                opened=database
                database.openHelper.writableDatabase.query("PRAGMA cipher_version").use { cursor ->
                    check(cursor.moveToFirst() && !cursor.getString(0).isNullOrBlank()) { "Encrypted engine unavailable" }
                }
                active=true
                return EncryptedLedgerStore(database,passphrase,com.finpocket.budget.BuildConfig.DEBUG && context.packageName in setOf("com.finpocket.budget.test","com.finpocket.budget.devtest"))
            } catch(e:Exception) {
                try { opened?.close() } finally { passphrase.fill(0) }
                throw e
            }
        }
    }
}
private fun StoredEntry.snapshot():String = JSONObject()
    .put("id",id).put("kind",kind).put("accountId",accountId).put("minor",minor)
    .put("currency",currency).put("epochDay",epochDay)
    .put("categoryId",categoryId ?: JSONObject.NULL).put("destinationId",destinationId ?: JSONObject.NULL).put("refundOf",refundOf ?: JSONObject.NULL)
    .toString()

private fun String?.entrySnapshot():Entry? {
    if(this==null) return null
    val j=JSONObject(this)
    fun optional(key:String):String?=if(j.isNull(key)) null else j.getString(key)
    return Entry(j.getString("id"),EntryKind.valueOf(j.getString("kind")),j.getString("accountId"),
        Money(j.getLong("minor"),j.getString("currency")),LocalDate.ofEpochDay(j.getLong("epochDay")),
        optional("categoryId"),optional("destinationId"),optional("refundOf"))
}

private fun String?.fieldValues():Map<String,String> {
    if(this==null) return emptyMap() // v1 audit did not have fields.
    val j=JSONObject(this)
    return j.keys().asSequence().associateWith{j.getJSONObject(it).getString("value")}
}

private fun StoredAudit.toDemoAudit():DemoAudit {
    val a=AuditAction.valueOf(action)
    val before=beforeJson.entrySnapshot()
    val after=afterJson.entrySnapshot()
    check(before==null || before.id==entryId)
    check(after==null || after.id==entryId)
    check(when(a){
        AuditAction.CREATE->before==null && after!=null
        AuditAction.UPDATE->before!=null && after!=null
        AuditAction.DELETE->before!=null && after==null
    })
    return DemoAudit(a,entryId,Instant.ofEpochMilli(atMillis),before,after,beforeFieldsJson.fieldValues(),afterFieldsJson.fieldValues())
}

// Ordering is not financial state; database audit timestamps have millisecond precision.
// Existing rows retain their original timestamp and snapshots in the database.
private fun DemoBook.sameJournalContent(other:DemoBook):Boolean =
    accounts.toSet()==other.accounts.toSet() && categories.toSet()==other.categories.toSet() &&
    entries.toSet()==other.entries.toSet() && accountNames==other.accountNames &&
    categoryNames==other.categoryNames && fields.toSet()==other.fields.toSet() &&
    values.filterValues{it.isNotEmpty()}==other.values.filterValues{it.isNotEmpty()} &&
    audit.map{it.copy(at=Instant.EPOCH)}==other.audit.map{it.copy(at=Instant.EPOCH)}
