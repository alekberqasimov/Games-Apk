package com.finpocket.budget
import org.junit.Assert.*
import org.junit.Test
class NotificationSourceConfigTest {
    @Test fun onlyExactWalletPackageMatches(){
        assertTrue(NotificationSourceConfig.matchesWallet("com.google.android.apps.walletnfcrel"))
        listOf(null,"com.google.android.apps.walletnfcrel.fake","com.google.android.gms","com.android.vending","com.example.bank","COM.GOOGLE.ANDROID.APPS.WALLETNFCREL").forEach{assertFalse(NotificationSourceConfig.matchesWallet(it))}
    }
}
