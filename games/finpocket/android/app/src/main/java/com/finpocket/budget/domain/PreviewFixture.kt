package com.finpocket.budget.domain
import java.time.LocalDate

/** Opt-in, clearly labeled synthetic scenario. Never merges into a user ledger. */
object PreviewFixture {
    fun create(today: LocalDate = LocalDate.now()): DemoBook {
        val date = today.withDayOfMonth(1)
        return DemoBook()
            .putEntry(Entry("sample-1",EntryKind.INCOME,"cash",Money(250000,"AZN"),date,"salary"),emptyMap())
            .putEntry(Entry("sample-2",EntryKind.EXPENSE,"cash",Money(15000,"AZN"),date,"food"),emptyMap())
            .putEntry(Entry("sample-3",EntryKind.EXPENSE,"cash",Money(90000,"AZN"),date,"other"),emptyMap())
            .putEntry(Entry("sample-4",EntryKind.TRANSFER,"cash",Money(10000,"AZN"),date,destinationId="card"),emptyMap())
    }
}
