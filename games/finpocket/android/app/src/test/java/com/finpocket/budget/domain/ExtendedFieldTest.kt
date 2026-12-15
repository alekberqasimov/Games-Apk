package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test

class ExtendedFieldTest {
    private fun field(type:FieldType)=DemoField("f","food","Custom",true,type=type)
    @Test fun amountUsesExplicitCurrencyAndExactMinorUnits(){
        val f=field(FieldType.AMOUNT)
        assertEquals("12.30 AZN",FieldValidation.normalize(f,"12,3 AZN"))
        assertEquals("0.01 USD",FieldValidation.normalize(f,"0.01 USD"))
        listOf("12","12 AZN USD","0 AZN","1.001 EUR","-1 AZN","1 GBP","1e2 AZN").forEach{
            assertTrue(runCatching{FieldValidation.normalize(f,it)}.isFailure)
        }
    }
    @Test fun urlIsInertHttpsWithoutCredentials(){
        val f=field(FieldType.URL)
        assertEquals("https://example.org/invoice",FieldValidation.normalize(f,"https://example.org/invoice"))
        listOf("http://example.org","javascript:alert(1)","file:///tmp/a","https://u:p@example.org","https://example.org:8080","https:///a").forEach{
            assertTrue(runCatching{FieldValidation.normalize(f,it)}.isFailure)
        }
    }
    @Test fun notesAndAmountDoNotChangeLedgerAndRemainAudited(){
        val b=DemoBook().copy(fields=listOf(field(FieldType.AMOUNT),field(FieldType.NOTES).copy(id="n")))
        val e=Entry("x",EntryKind.EXPENSE,"cash",Money(500,"AZN"),LocalDate.of(2026,1,1),"food")
        val next=b.putEntry(e,mapOf("f" to "12.30 USD","n" to "Example note"))
        assertEquals(-500L,next.ledger.balance("cash").minor)
        assertEquals("12.30 USD",next.values.getValue("x").getValue("f"))
        assertEquals(next.values.getValue("x"),next.audit.single().afterFields)
        assertTrue(runCatching{b.putEntry(e,mapOf("f" to "12.30 USD"))}.isFailure)
        assertTrue(runCatching{FieldValidation.normalize(field(FieldType.NOTES),"x".repeat(161))}.isFailure)
    }
}
