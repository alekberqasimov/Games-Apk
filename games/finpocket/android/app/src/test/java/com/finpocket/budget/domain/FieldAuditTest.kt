package com.finpocket.budget.domain

import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class FieldAuditTest {
    private val e=Entry("e",EntryKind.EXPENSE,"cash",Money(1000,"AZN"),LocalDate.of(2026,12,14),"food")
    @Test fun typedValuesAndAudit() {
        val a=DemoBook().addField("food","Quantity",true,FieldType.NUMBER)
            .addField("food","Date",false,FieldType.DATE)
            .addField("food","Confirmed",true,FieldType.BOOLEAN)
            .addField("food","Place",true,FieldType.SELECT,"One|Two")
        val (n,d,b,s)=a.fields.map{it.id}
        val x=a.putEntry(e,mapOf(n to "12,50",d to "2026-12-14",b to "false",s to "Two"))
        assertEquals("12.5",x.values["e"]?.get(n))
        assertEquals("false",x.values["e"]?.get(b))
        val y=x.putEntry(e.copy(amount=Money(2000,"AZN")),mapOf(n to "10",b to "true",s to "One"))
        val z=y.deleteEntry("e")
        assertEquals(listOf(AuditAction.CREATE,AuditAction.UPDATE,AuditAction.DELETE),z.audit.map{it.action})
        assertEquals(1000L,z.audit[1].before?.amount?.minor)
        assertEquals(2000L,z.audit[1].after?.amount?.minor)
        assertEquals("12.5",z.audit[1].beforeFields[n])
        assertTrue(z.entries.isEmpty())
        assertEquals(0L,z.ledger.balance("cash").minor)
        assertTrue(runCatching{z.deleteField(n)}.isFailure)
        assertTrue(runCatching{z.deleteCategory("food")}.isFailure)
        assertTrue(runCatching{z.deleteAccount("cash")}.isFailure)
    }
    @Test fun rejectsInvalidTypedValues() {
        val book=DemoBook().addField("food","Date",true,FieldType.DATE)
        val id=book.fields.last().id
        assertTrue(runCatching{book.putEntry(e,mapOf(id to "2026-02-30"))}.isFailure)
        assertTrue(runCatching{FieldValidation.options("A|A")}.isFailure)
        val b=DemoBook().addField("food","Bool",true,FieldType.BOOLEAN)
        assertTrue(runCatching{b.putEntry(e,mapOf(b.fields.last().id to "yes"))}.isFailure)
        val n=DemoBook().addField("food","Number",true,FieldType.NUMBER)
        assertTrue(runCatching{n.putEntry(e,mapOf(n.fields.last().id to "1e10"))}.isFailure)
        val s=DemoBook().addField("food","Choice",true,FieldType.SELECT,"A|B")
        assertTrue(runCatching{s.putEntry(e,mapOf(s.fields.last().id to "C"))}.isFailure)
    }
    @Test fun renameAndDeleteUnused() {
        val b=DemoBook().renameAccount("usd","Test USD").deleteAccount("card").addField("food","Before",false)
        val id=b.fields.last().id
        assertEquals("Test USD",b.accountNames["usd"])
        assertEquals(2,b.accounts.size)
        assertEquals("After",b.renameField(id,"After").fields.last().label)
        assertTrue(b.deleteField(id).fields.isEmpty())
    }
}
