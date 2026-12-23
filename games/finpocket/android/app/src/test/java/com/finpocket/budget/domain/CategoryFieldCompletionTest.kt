package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test
class CategoryFieldCompletionTest{
    private val expense=Entry("test",EntryKind.EXPENSE,"cash",Money(1000,"AZN"),LocalDate.of(2025,1,1),"food")
    @Test fun reassignPreservesBalanceAndAudit(){
        val b=DemoBook().putEntry(expense,emptyMap())
        val next=b.reassignEntries(JournalCommand.ReassignEntries("food","other",setOf("test")))
        assertEquals("other",next.entries.single().categoryId)
        assertEquals(b.ledger.balance("cash"),next.ledger.balance("cash"))
        assertEquals(b.audit,next.audit.take(1))
        assertEquals(2,next.audit.size)
    }
    @Test fun protectedAndRequiredFieldsBlockBatch(){
        val b=DemoBook().putEntry(expense,emptyMap()).addField("other","Required",true)
        assertTrue(runCatching{b.reassignEntries(JournalCommand.ReassignEntries("food","other",setOf("test")))}.isFailure)
        assertTrue(runCatching{b.reassignEntries(JournalCommand.ReassignEntries("food","salary",setOf("test")))}.isFailure)
    }
    @Test fun restoreArchivedCategory(){
        val b=DemoBook().archiveCategory("food").restoreCategory("food")
        assertFalse(b.categories.single{it.id=="food"}.archived)
    }
    @Test fun typedFieldsNormalizeAndRejectInvalid(){
        val multi=DemoField("m","food","Choices",true,type=FieldType.MULTI_SELECT,options=listOf("A","B","C"))
        assertEquals("A|C",FieldValidation.normalize(multi,"C|A"))
        assertTrue(runCatching{FieldValidation.normalize(multi,"A|A")}.isFailure)
        assertTrue(runCatching{FieldValidation.normalize(multi,"D")}.isFailure)
        val rating=multi.copy(type=FieldType.RATING)
        assertEquals("5",FieldValidation.normalize(rating,"5"))
        assertTrue(runCatching{FieldValidation.normalize(rating,"6")}.isFailure)
        val dateTime=multi.copy(type=FieldType.DATE_TIME)
        assertEquals("2025-02-01T09:30",FieldValidation.normalize(dateTime,"2025-02-01T09:30"))
        assertTrue(runCatching{FieldValidation.normalize(dateTime,"2025-02-30T09:30")}.isFailure)
    }
}
