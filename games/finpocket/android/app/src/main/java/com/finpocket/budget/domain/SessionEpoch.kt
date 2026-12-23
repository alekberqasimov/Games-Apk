package com.finpocket.budget.domain

import java.util.concurrent.atomic.AtomicLong

/**
 * Process-local delivery generation, not a cryptographic authorization token.
 * Revocation prevents delivery of stale results and allows best-effort checks
 * before work starts. It cannot interrupt an already-started atomic write.
 */
internal class SessionEpoch {
    private val generation=AtomicLong(0)
    fun capture():Long=generation.get()
    fun isCurrent(ticket:Long):Boolean=generation.get()==ticket
    fun revoke(){generation.incrementAndGet()}
}
