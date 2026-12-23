package com.finpocket.budget
import org.junit.Test
import org.junit.Assert.*
class BankReviewTest {
 @Test fun amounts(){
    assertEquals(BankAmount(-1234,"AZN"),BankParser.parse("Ödəniş 12,34 ₼ Balans 90 AZN"))
    assertEquals(BankAmount(500,"USD"),BankParser.parse("Зачисление 5 USD"))
    assertEquals(BankAmount(-450,"EUR"),BankParser.parse("Paid 4.5 EUR"))
 }
 @Test fun exclusions(){
    listOf("OTP Payment 20 AZN","Код оплаты 45 AZN","Ödəniş təsdiq 20 AZN","Paid 2 AZN 5 USD","Balance 1 AZN","Payment declined 9 AZN").forEach{assertNull(BankParser.parse(it))}
 }
 @Test fun consent(){
    val b=BankReview
    b.stop()
    val pkg=b.names.keys.first()
    b.accept(pkg,Long.MAX_VALUE,1){error("off")}
    b.selected.add(pkg);b.start()
    b.accept("unknown",Long.MAX_VALUE,1){error("wrong source")}
    repeat(2){b.accept(pkg,Long.MAX_VALUE,1){"Paid 1 AZN"}}
    assertEquals(1,b.rows.size)
    b.stop();assertTrue(b.rows.isEmpty())
 }
}