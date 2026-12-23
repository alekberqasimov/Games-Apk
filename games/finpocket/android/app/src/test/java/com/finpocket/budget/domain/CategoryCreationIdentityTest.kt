package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test

class CategoryCreationIdentityTest {
    @Test fun sameCommandUsesSameCategoryIdAcrossValidationAndWrite(){
        val original=DemoBook()
        val command=JournalCommand.AddCategory("Test",EntryKind.EXPENSE,null)
        val first=command.applyTo(original)
        val second=command.applyTo(original)
        assertEquals(first,second)
        assertEquals(command.id,first.categories.last().id)
        assertEquals("Test",first.categoryNames[command.id])
        assertEquals(original.entries,first.entries)
        assertEquals(original.audit,first.audit)
        assertTrue(runCatching{command.applyTo(first)}.isFailure)
    }

    @Test fun validChildUsesStableIdentityAndInvalidParentRejected(){
        val original=DemoBook()
        val child=JournalCommand.AddCategory("Groceries",EntryKind.EXPENSE,"food")
        assertEquals("food",child.applyTo(original).categories.last().parentId)
        assertEquals(child.id,child.applyTo(original).categories.last().id)
        assertTrue(runCatching{JournalCommand.AddCategory("Invalid",EntryKind.INCOME,"food").applyTo(original)}.isFailure)
    }
}
