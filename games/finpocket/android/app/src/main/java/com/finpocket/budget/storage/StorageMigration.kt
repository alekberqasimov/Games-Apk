package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** Additive migration. V1 entries, accounts, categories and audit rows remain intact. */
internal val MIGRATION_1_2 = object : Migration(1,2) {
    override fun migrate(db:SupportSQLiteDatabase) {
        db.execSQL("ALTER TABLE accounts ADD COLUMN label TEXT")
        db.execSQL("ALTER TABLE categories ADD COLUMN label TEXT")
        db.execSQL("ALTER TABLE entry_audit ADD COLUMN beforeFieldsJson TEXT")
        db.execSQL("ALTER TABLE entry_audit ADD COLUMN afterFieldsJson TEXT")
        db.execSQL("CREATE TABLE IF NOT EXISTS field_definitions (id TEXT NOT NULL, categoryId TEXT NOT NULL, label TEXT NOT NULL, type TEXT NOT NULL, required INTEGER NOT NULL, archived INTEGER NOT NULL, PRIMARY KEY(id), FOREIGN KEY(categoryId) REFERENCES categories(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_field_definitions_categoryId ON field_definitions(categoryId)")
        db.execSQL("CREATE TABLE IF NOT EXISTS field_options (fieldId TEXT NOT NULL, position INTEGER NOT NULL, value TEXT NOT NULL, PRIMARY KEY(fieldId,position), FOREIGN KEY(fieldId) REFERENCES field_definitions(id) ON UPDATE NO ACTION ON DELETE CASCADE)")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_field_options_fieldId_value ON field_options(fieldId,value)")
        db.execSQL("CREATE TABLE IF NOT EXISTS field_values (entryId TEXT NOT NULL, fieldId TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY(entryId,fieldId), FOREIGN KEY(entryId) REFERENCES entries(id) ON UPDATE NO ACTION ON DELETE CASCADE, FOREIGN KEY(fieldId) REFERENCES field_definitions(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_field_values_fieldId ON field_values(fieldId)")
    }
}
