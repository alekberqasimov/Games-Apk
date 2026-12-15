package com.finpocket.budget.domain

import java.time.LocalDate

/** Commands are the shared boundary for the memory preview and encrypted debug sandbox. */
internal sealed interface JournalCommand {
    data class AddAccount(val label:String,val currency:String,val openingMinor:Long=0L,val id:String=java.util.UUID.randomUUID().toString()):JournalCommand
    data class RenameAccount(val id:String,val label:String):JournalCommand
    data class DeleteAccount(val id:String):JournalCommand
    data class AddCategory(val label:String,val kind:EntryKind,val parentId:String?,val id:String=java.util.UUID.randomUUID().toString()):JournalCommand
    data class RenameCategory(val id:String,val label:String):JournalCommand
    data class ArchiveCategory(val id:String):JournalCommand
    data class RestoreCategory(val id:String):JournalCommand
    data class ReassignEntries(val sourceId:String,val targetId:String,val entryIds:Set<String>):JournalCommand
    data class DeleteCategory(val id:String):JournalCommand
    data class AddField(val categoryId:String,val label:String,val required:Boolean,val type:FieldType,val options:String):JournalCommand
    data class RenameField(val id:String,val label:String):JournalCommand
    data class ArchiveField(val id:String):JournalCommand
    data class DeleteField(val id:String):JournalCommand
    data class PutEntry(val entry:Entry,val values:Map<String,String>):JournalCommand
    data class DeleteEntry(val id:String):JournalCommand
    data class CorrectFromAudit(val index:Int,val id:String):JournalCommand
    data class AddRefund(val originalId:String,val amount:Money,val date:LocalDate,val id:String=java.util.UUID.randomUUID().toString()):JournalCommand
    data class LoadSample(val today:LocalDate=LocalDate.now()):JournalCommand
}

internal fun DemoBook.isPristine():Boolean {
    val defaults=DemoBook()
    return accounts.toSet()==defaults.accounts.toSet() && categories.toSet()==defaults.categories.toSet() &&
        accountNames.isEmpty() && categoryNames.isEmpty() && entries.isEmpty() &&
        fields.isEmpty() && values.isEmpty() && audit.isEmpty()
}

internal fun JournalCommand.applyTo(book:DemoBook):DemoBook = when(this) {
    is JournalCommand.AddAccount -> book.addAccount(label,currency,openingMinor,id)
    is JournalCommand.RenameAccount -> book.renameAccount(id,label)
    is JournalCommand.DeleteAccount -> book.deleteAccount(id)
    is JournalCommand.AddCategory -> book.addCategory(label,kind,parentId,id)
    is JournalCommand.RenameCategory -> book.renameCategory(id,label)
    is JournalCommand.ArchiveCategory -> book.archiveCategory(id)
    is JournalCommand.RestoreCategory -> book.restoreCategory(id)
    is JournalCommand.ReassignEntries -> book.reassignEntries(this)
    is JournalCommand.DeleteCategory -> book.deleteCategory(id)
    is JournalCommand.AddField -> book.addField(categoryId,label,required,type,options)
    is JournalCommand.RenameField -> book.renameField(id,label)
    is JournalCommand.ArchiveField -> book.archiveField(id)
    is JournalCommand.DeleteField -> book.deleteField(id)
    is JournalCommand.PutEntry -> {require(entry.kind!=EntryKind.REFUND);book.putEntry(entry,values)}
    is JournalCommand.AddRefund -> book.putEntry(book.refundEntry(this),emptyMap())
    is JournalCommand.DeleteEntry -> book.deleteEntry(id)
    is JournalCommand.CorrectFromAudit -> book.applyCorrection(index,id)
    is JournalCommand.LoadSample -> {
        require(book.isPristine()) { "Sample data requires a pristine sandbox" }
        PreviewFixture.create(today)
    }
}
