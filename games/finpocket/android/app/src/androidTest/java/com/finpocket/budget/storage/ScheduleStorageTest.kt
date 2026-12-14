package com.finpocket.budget.storage

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.finpocket.budget.domain.*
import org.junit.After
import org.junit.Before
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.security.KeyStore
import java.time.*

@RunWith(AndroidJUnit4::class)
class ScheduleStorageTest {
    private val context get()=InstrumentationRegistry.getInstrumentation().targetContext
    private val date=LocalDate.of(2026,12,14)
    private val now=Instant.parse("2026-12-14T12:00:00Z")
    private val window=DateWindow(date,date.plusDays(2))
    private fun schedule(id:String="rent")=ScheduledPayment(id,"Synthetic rent",EntryKind.EXPENSE,"cash","other",
        Money(1500,"AZN"),date,LocalTime.of(10,0),ZoneOffset.UTC,Recurrence.DAILY)
    @Before @After fun clear() {
        check(context.packageName=="com.finpocket.budget.test")
        context.deleteDatabase(LedgerKeyVault.DB_NAME)
        android.util.AtomicFile(File(context.noBackupFilesDir,LedgerKeyVault.WRAPPED_NAME)).delete()
        KeyStore.getInstance("AndroidKeyStore").apply{load(null);deleteEntry(LedgerKeyVault.ALIAS)}
    }

    @Test fun postIsAtomicAndIdempotentAcrossReopen() {
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            val field=store.addField("other","Required note",true)
            val initial=store.loadCalendar()
            val ready=store.executeCalendar(initial,CalendarCommand.Add(schedule()),now)
            val post=CalendarCommand.Post("rent",date,mapOf(field to "Synthetic"))
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date),now)}.isFailure)
            assertEquals(ready,store.loadCalendar())
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date.plusDays(1),mapOf(field to "Future")),now)}.isFailure)
            saved=store.executeCalendar(ready,post,now)
            assertTrue(runCatching{store.executeCalendar(ready,post,now)}.isFailure)
            assertTrue(runCatching{store.executeCalendar(saved,post,now)}.isFailure)
            val entry=saved.finance.journal.entries.single()
            assertEquals("scheduled:rent:2026-12-14",entry.id)
            assertEquals(1,saved.finance.journal.audit.size)
            assertEquals("Synthetic",saved.finance.journal.values[entry.id]?.get(field))
            assertTrue(runCatching{store.put(entry.copy(amount=Money(1,"AZN")),mapOf(field to "Edit"))}.isFailure)
            assertTrue(runCatching{store.delete(entry.id)}.isFailure)
            assertEquals(1500L,saved.report("AZN",window,AnalyticsPeriod.DAY).actual.expenses.minor)
            assertEquals(1500L,saved.forecast("AZN",window,now).scheduled.expenses.minor)
            assertEquals(saved,store.loadCalendar())
        }
        EncryptedLedgerStore.open(context).use{store->
            assertEquals(saved,store.loadCalendar())
            assertEquals(OccurrenceState.POSTED,store.loadCalendar().review(window,now).first().occurrence.state)
        }
    }

    @Test fun manualMatchAndSkipDoNotInventMoney() {
        lateinit var saved:CalendarSnapshot
        EncryptedLedgerStore.open(context).use{store->
            store.loadCalendar()
            val manual=Entry("manual",EntryKind.EXPENSE,"cash",Money(1500,"AZN"),date,"other")
            store.put(manual)
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            val review=ready.review(window,now).first()
            assertEquals(OccurrenceState.CONFLICT,review.occurrence.state)
            assertEquals(listOf(manual),review.possibleMatches)
            assertTrue(runCatching{store.executeCalendar(ready,CalendarCommand.Post("rent",date),now)}.isFailure)
            val matched=store.executeCalendar(ready,CalendarCommand.Match("rent",date,"manual"),now)
            assertEquals(listOf(manual),matched.finance.journal.entries)
            assertTrue(runCatching{store.delete("manual")}.isFailure)
            assertTrue(runCatching{store.put(manual.copy(amount=Money(2000,"AZN")))}.isFailure)
            saved=store.executeCalendar(matched,CalendarCommand.Skip("rent",date.plusDays(1)),now)
            assertEquals(listOf(OccurrenceState.POSTED,OccurrenceState.REMOVED),saved.review(window,now).map{it.occurrence.state})
            assertEquals(1500L,saved.forecast("AZN",window,now).projected.expenses.minor)
            assertTrue(runCatching{store.executeCalendar(saved,CalendarCommand.Skip("rent",date.plusDays(1)),now)}.isFailure)
        }
        EncryptedLedgerStore.open(context).use{store->assertEquals(saved,store.loadCalendar())}
    }

    @Test fun archivedCategoryBlocksPostingAndDisabledScheduleStopsForecast() {
        EncryptedLedgerStore.open(context).use{store->
            val ready=store.executeCalendar(store.loadCalendar(),CalendarCommand.Add(schedule()),now)
            assertTrue(runCatching{store.executeFinance(ready.finance,JournalCommand.DeleteCategory("other"))}.isFailure)
            store.executeFinance(ready.finance,JournalCommand.ArchiveCategory("other"))
            val blocked=store.loadCalendar()
            assertEquals(OccurrenceState.BLOCKED,blocked.review(window,now).first().occurrence.state)
            assertTrue(runCatching{store.executeCalendar(blocked,CalendarCommand.Post("rent",date),now)}.isFailure)
            val disabled=store.executeCalendar(blocked,CalendarCommand.Enable("rent",false),now)
            assertTrue(disabled.review(window,now).isEmpty())
            assertEquals(0L,disabled.forecast("AZN",window,now).scheduled.expenses.minor)
        }
    }
}
