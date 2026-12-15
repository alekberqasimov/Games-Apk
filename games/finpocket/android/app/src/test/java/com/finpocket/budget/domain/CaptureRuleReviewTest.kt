package com.finpocket.budget.domain
import java.time.LocalDate
import org.junit.Assert.*
import org.junit.Test

class CaptureRuleReviewTest{
    private val c=CaptureRuleReview.Candidate("synthetic-v1",EntryKind.EXPENSE,Money(1234,"AZN"),LocalDate.of(2026,1,1))
    private val r=CaptureRuleReview.Rule("a",1,true,10,"synthetic-v1",EntryKind.EXPENSE,"AZN",1000,2000,"cash","food")
    @Test fun exactBoundedSyntheticParser(){
        assertEquals(c,CaptureRuleReview.parseSynthetic("synthetic-v1","EXPENSE 12.34 AZN 2026-01-01"))
        listOf("OTP 1234","EXPENSE 12 AZN 2026-01-01 card 1234","EXPENSE 12.345 AZN 2026-01-01").forEach{
            assertTrue(runCatching{CaptureRuleReview.parseSynthetic("synthetic-v1",it)}.isFailure)
        }
        assertTrue(runCatching{CaptureRuleReview.parseSynthetic("unknown","EXPENSE 12.34 AZN 2026-01-01")}.isFailure)
    }
    @Test fun exactRuleIsSuggestionNotWrite(){
        val b=DemoBook()
        assertEquals(CaptureRuleReview.Result.Suggestion("a",1,"cash","food"),CaptureRuleReview.evaluate(c,listOf(r),b,emptySet()))
        assertTrue(b.entries.isEmpty())
        assertEquals(CaptureRuleReview.Result.None,CaptureRuleReview.evaluate(c,listOf(r.copy(enabled=false)),b,emptySet()))
        assertEquals(CaptureRuleReview.Result.None,CaptureRuleReview.evaluate(c,listOf(r.copy(currency="USD")),b,emptySet()))
    }
    @Test fun priorityAndConflicts(){
        val b=DemoBook()
        val second=r.copy(id="b",categoryId="other")
        assertEquals(CaptureRuleReview.Result.Conflict,CaptureRuleReview.evaluate(c,listOf(r,second),b,emptySet()))
        assertEquals(CaptureRuleReview.Result.Suggestion("b",1,"cash","other"),CaptureRuleReview.evaluate(c,listOf(r,second.copy(priority=11)),b,emptySet()))
        assertEquals(CaptureRuleReview.Result.Suggestion("a",1,"cash","food"),CaptureRuleReview.evaluate(c,listOf(r.copy(id="z"),r),b,emptySet()))
    }
    @Test fun invalidTargetNeverFallsBack(){
        val b=DemoBook()
        assertEquals(CaptureRuleReview.Result.InvalidTarget,CaptureRuleReview.evaluate(c,listOf(r),b,setOf("cash")))
        assertEquals(CaptureRuleReview.Result.InvalidTarget,CaptureRuleReview.evaluate(c,listOf(r,r.copy(id="b",priority=11,categoryId="salary")),b,emptySet()))
        assertEquals(CaptureRuleReview.Result.InvalidTarget,CaptureRuleReview.evaluate(c,listOf(r),b.archiveCategory("food"),emptySet()))
    }
}
