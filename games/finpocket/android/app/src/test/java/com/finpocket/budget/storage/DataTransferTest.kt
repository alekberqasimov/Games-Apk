package com.finpocket.budget.storage
import com.finpocket.budget.domain.*
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test

class DataTransferTest{
    private val date=LocalDate.of(2025,1,1)
    private val entry=Entry("manual-1",EntryKind.EXPENSE,"cash",Money(1234,"AZN"),date,"food")
    private fun snapshot(b:DemoBook=DemoBook())=CalendarSnapshot(FinanceSnapshot(b,PlanningBook()))
    @Test fun csvRoundTripPreviewAndExactDuplicates(){
        val b=DemoBook().putEntry(entry,emptyMap())
        val bytes=JournalCsv.export(b)
        val fresh=JournalCsv.preview(snapshot(),bytes)
        assertEquals(listOf(entry),fresh.additions)
        assertEquals(0,fresh.duplicates)
        assertEquals(1,JournalCsv.preview(snapshot(b),bytes).duplicates)
    }
    @Test fun conflictingAndAmbiguousDuplicatesRejected(){
        val b=DemoBook().putEntry(entry,emptyMap())
        val conflict=DemoBook().putEntry(entry.copy(amount=Money(999,"AZN")),emptyMap())
        val other=DemoBook().putEntry(entry.copy(id="another"),emptyMap())
        assertTrue(runCatching{JournalCsv.preview(snapshot(b),JournalCsv.export(conflict))}.isFailure)
        assertTrue(runCatching{JournalCsv.preview(snapshot(b),JournalCsv.export(other))}.isFailure)
    }
    @Test fun importRejectsNewTransfersAndMalformedCsv(){
        val b=DemoBook().putEntry(Entry("t",EntryKind.TRANSFER,"cash",Money(100,"AZN"),date,destinationId="card"),emptyMap())
        assertTrue(runCatching{JournalCsv.preview(snapshot(),JournalCsv.export(b))}.isFailure)
        assertTrue(runCatching{JournalCsv.preview(snapshot(),"wrong,header".toByteArray())}.isFailure)
    }
    @Test fun onlyDefaultEmptyDestinationIsEligible(){
        assertTrue(snapshot().isEmptyRestoreDestination())
        assertFalse(snapshot(DemoBook().putEntry(entry,emptyMap())).isEmptyRestoreDestination())
        assertFalse(snapshot(DemoBook().renameAccount("cash","Changed")).isEmptyRestoreDestination())
    }
    @Test fun backupDecodingRejectsDuplicatePrimaryKeys(){
        val rows=LogicalBackup.tables.associate{it.name to emptyList<List<Any?>>()}.toMutableMap()
        rows["accounts"]=listOf(listOf("cash","AZN",0L,null),listOf("cash","AZN",1L,null))
        val bytes=LogicalBackup.encode(rows)
        assertTrue(runCatching{LogicalBackup.decode(bytes)}.isFailure)
    }
    @Test fun validateRestoredRejectsUntrackedLedger(){
        val b=DemoBook().copy(entries=listOf(entry))
        assertTrue(runCatching{validateRestored(snapshot(b))}.isFailure)
        validateRestored(snapshot(DemoBook().putEntry(entry,emptyMap())))
    }
}
