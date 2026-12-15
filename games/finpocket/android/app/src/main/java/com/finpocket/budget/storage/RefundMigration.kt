package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** Additive v5 -> v6; all existing entries retain null refund linkage. */
internal val MIGRATION_5_6=object:Migration(5,6){
    override fun migrate(db:SupportSQLiteDatabase){
        db.execSQL("ALTER TABLE entries ADD COLUMN refundOf TEXT")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_entries_refundOf ON entries(refundOf)")
    }
}
