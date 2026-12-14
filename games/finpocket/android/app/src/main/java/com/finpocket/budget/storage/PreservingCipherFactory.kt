package com.finpocket.budget.storage

import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.db.SupportSQLiteOpenHelper
import net.zetetic.database.DatabaseErrorHandler
import net.zetetic.database.sqlcipher.SQLiteDatabase
import net.zetetic.database.sqlcipher.SQLiteOpenHelper

/**
 * SQLCipher v4.17.0 Room adapter with an explicit non-destructive error handler.
 * The passphrase is held for the lifetime of the helper; caller clears it after close.
 * This is not a custom encryption algorithm. The library performs all DB crypto.
 */
internal class PreservingCipherFactory(private val passphrase: ByteArray) : SupportSQLiteOpenHelper.Factory {
    override fun create(configuration: SupportSQLiteOpenHelper.Configuration): SupportSQLiteOpenHelper {
        val handler = DatabaseErrorHandler { _, _ ->
            throw IllegalStateException("Encrypted storage unavailable; recovery required")
        }
        val delegate = object : SQLiteOpenHelper(
            configuration.context, configuration.name, passphrase, null,
            configuration.callback.version, 0, handler, null, false
        ) {
            override fun onCreate(db: SQLiteDatabase) = configuration.callback.onCreate(db)
            override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) =
                configuration.callback.onUpgrade(db,oldVersion,newVersion)
            override fun onDowngrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) =
                configuration.callback.onDowngrade(db,oldVersion,newVersion)
            override fun onOpen(db: SQLiteDatabase) = configuration.callback.onOpen(db)
            override fun onConfigure(db: SQLiteDatabase) = configuration.callback.onConfigure(db)
        }
        return object : SupportSQLiteOpenHelper {
            override val databaseName: String? get() = delegate.databaseName
            override val writableDatabase: SupportSQLiteDatabase get() = delegate.writableDatabase
            override val readableDatabase: SupportSQLiteDatabase get() = delegate.readableDatabase
            override fun setWriteAheadLoggingEnabled(enabled: Boolean) =
                delegate.setWriteAheadLoggingEnabled(enabled)
            override fun close() = delegate.close()
        }
    }
}
