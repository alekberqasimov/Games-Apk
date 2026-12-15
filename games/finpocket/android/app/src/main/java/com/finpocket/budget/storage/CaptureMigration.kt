package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** Additive storage only. Existing financial and audit tables are unchanged. */
internal val MIGRATION_6_7=object:Migration(6,7){
    override fun migrate(db:SupportSQLiteDatabase){
        db.execSQL("CREATE TABLE IF NOT EXISTS capture_pending (token TEXT NOT NULL, observedAt INTEGER NOT NULL, profile TEXT NOT NULL, kind TEXT NOT NULL, minor INTEGER NOT NULL, currency TEXT NOT NULL, epochDay INTEGER NOT NULL, PRIMARY KEY(token))")
        db.execSQL("CREATE TABLE IF NOT EXISTS capture_tombstones (token TEXT NOT NULL, expiresAt INTEGER NOT NULL, PRIMARY KEY(token))")
        db.execSQL("CREATE TABLE IF NOT EXISTS capture_rules (id TEXT NOT NULL, version INTEGER NOT NULL, enabled INTEGER NOT NULL, priority INTEGER NOT NULL, profile TEXT NOT NULL, kind TEXT NOT NULL, currency TEXT NOT NULL, minMinor INTEGER NOT NULL, maxMinor INTEGER NOT NULL, accountId TEXT NOT NULL, categoryId TEXT NOT NULL, PRIMARY KEY(id))")
    }
}
