package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Test
import org.junit.Assert.*
class DemoBookTest {
    private val date=LocalDate.of(2026,12,14)
    private fun expense(id:String="a",category:String="food")=Entry(id,EntryKind.EXPENSE,"cash",Money(1250,"AZN"),date,category)
    @Test fun createEditDelete() {
        val b=DemoBook().putEntry(expense(),emptyMap())
        assertEquals(-1250L,b.ledger.balance("cash").minor)
        val c=b.putEntry(expense().copy(amount=Money(500,"AZN")),emptyMap())
        assertEquals(1,c.entries.size)
        assertEquals(-500L,c.ledger.balance("cash").minor)
        assertEquals(0L,c.deleteEntry("a").ledger.balance("cash").minor)
    }
    @Test fun customFieldAndArchive() {
        val b=DemoBook().addCategory("Test",EntryKind.EXPENSE)
        val id=b.categories.last().id
        val c=b.addField(id,"Test code",true)
        val field=c.fields.last().id
        val d=c.putEntry(expense(category=id),mapOf(field to "SYN-1"))
        val archived=d.archiveField(field).archiveCategory(id)
        assertEquals("SYN-1",archived.values["a"]?.get(field))
        assertEquals("SYN-1",archived.putEntry(expense(category=id),emptyMap()).values["a"]?.get(field))
    }
    @Test(expected=IllegalArgumentException::class) fun requiredField() {
        DemoBook().addField("food","Required test",true).putEntry(expense(),emptyMap())
    }
    @Test(expected=IllegalArgumentException::class) fun referencedCategoryCannotDelete() {
        DemoBook().putEntry(expense(),emptyMap()).deleteCategory("food")
    }
    @Test(expected=IllegalArgumentException::class) fun referencedFieldCannotDelete() {
        val b=DemoBook().addField("food","Field",false)
        val field=b.fields.last().id
        b.putEntry(expense(),mapOf(field to "Synthetic")).deleteField(field)
    }
    @Test(expected=IllegalArgumentException::class) fun archivedCategoryRejectsNewEntry() {
        DemoBook().archiveCategory("food").putEntry(expense(),emptyMap())
    }
    @Test fun amountExact() { assertEquals(1299L,DemoBook.parseAmount("12,99","AZN").minor) }
    @Test(expected=ArithmeticException::class) fun noSilentRounding() { DemoBook.parseAmount("1.001","AZN") }
}
