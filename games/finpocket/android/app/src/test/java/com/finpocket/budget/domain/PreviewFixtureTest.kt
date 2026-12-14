package com.finpocket.budget.domain
import org.junit.Test
import org.junit.Assert.assertEquals
import java.time.LocalDate
class PreviewFixtureTest {
    @Test fun sampleReconciles() {
        val d=LocalDate.of(2026,12,14)
        val book=PreviewFixture.create(d)
        assertEquals(4,book.entries.size)
        assertEquals(135000L,book.ledger.balance("cash").minor)
        assertEquals(10000L,book.ledger.balance("card").minor)
        assertEquals(145000L,book.ledger.totals("AZN",d.withDayOfMonth(1),d.plusMonths(1).withDayOfMonth(1)).net.minor)
        assertEquals(0L,book.ledger.balance("usd").minor)
    }
}
