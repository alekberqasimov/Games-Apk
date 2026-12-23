package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test
class AuditCorrectionTest{
    private val date=LocalDate.of(2026,12,15)
    private val expense=Entry("manual",EntryKind.EXPENSE,"cash",Money(5000,"AZN"),date,"food")
    @Test fun restoreDeletedPreservesHistoryAndBalance(){
        val deleted=DemoBook().putEntry(expense,emptyMap()).deleteEntry(expense.id)
        val restored=deleted.applyCorrection(1,expense.id)
        assertEquals(listOf(expense),restored.entries)
        assertEquals(-5000L,restored.ledger.balance("cash").minor)
        assertEquals(deleted.audit,restored.audit.take(2))
        assertEquals(3,restored.audit.size)
        assertTrue(runCatching{restored.applyCorrection(1,expense.id)}.isFailure)
    }
    @Test fun correctLatestEditButRejectStaleEvent(){
        val changed=DemoBook().putEntry(expense,emptyMap()).putEntry(expense.copy(amount=Money(2000,"AZN")),emptyMap())
        val result=changed.applyCorrection(1,expense.id)
        assertEquals(expense,result.entries.single())
        assertEquals(-5000L,result.ledger.balance("cash").minor)
        assertTrue(runCatching{result.applyCorrection(1,expense.id)}.isFailure)
    }
    @Test fun archivedCategoryOrNewRequiredFieldBlocksUnsafeRestore(){
        val deleted=DemoBook().putEntry(expense,emptyMap()).deleteEntry(expense.id)
        assertTrue(runCatching{deleted.archiveCategory("food").applyCorrection(1,expense.id)}.isFailure)
        assertTrue(runCatching{deleted.addField("food","Required",true).applyCorrection(1,expense.id)}.isFailure)
    }
    @Test fun reservedScheduleIdentityCannotBeCorrected(){
        val scheduled=expense.copy(id="scheduled:test")
        val deleted=DemoBook().putEntry(scheduled,emptyMap()).deleteEntry(scheduled.id)
        assertTrue(runCatching{deleted.applyCorrection(1,scheduled.id)}.isFailure)
    }
    @Test fun refundContractAllowsPartialAndFullButNotExcess(){
        val a=ExpenseRefund("r1",expense.id,Money(2000,"AZN"),date)
        val b=ExpenseRefund("r2",expense.id,Money(3000,"AZN"),date.plusDays(1))
        RefundRules.validate(listOf(expense),listOf(a,b))
        assertTrue(runCatching{RefundRules.validate(listOf(expense),listOf(a,b.copy(received=Money(3001,"AZN"))))}.isFailure)
        assertTrue(runCatching{RefundRules.validate(listOf(expense),listOf(a,a))}.isFailure)
    }
    @Test fun refundContractRejectsWrongCurrencyAndEarlierDate(){
        val a=ExpenseRefund("r1",expense.id,Money(100,"USD"),date)
        assertTrue(runCatching{RefundRules.validate(listOf(expense),listOf(a))}.isFailure)
        assertTrue(runCatching{RefundRules.validate(listOf(expense),listOf(a.copy(received=Money(100,"AZN"),date=date.minusDays(1))))}.isFailure)
    }
}
