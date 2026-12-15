package com.finpocket.budget

/** Catalogued source identity only; not permission to parse or create transactions. */
internal object NotificationSourceConfig{
    const val GOOGLE_WALLET_PACKAGE="com.google.android.apps.walletnfcrel"
    fun matchesWallet(packageName:String?)=packageName==GOOGLE_WALLET_PACKAGE
}
