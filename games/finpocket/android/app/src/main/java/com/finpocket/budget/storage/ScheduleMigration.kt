package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** V4 -> V5 adds empty schedule/decision tables; existing journal is not changed. */
internal val MIGRATION_4_5=object:Migration(4,5) {
    override fun migrate(db:SupportSQLiteDatabase) {
        db.execSQL("CREATE TABLE IF NOT EXISTS scheduled_payments (id TEXT NOT NULL, label TEXT NOT NULL, kind TEXT NOT NULL, accountId TEXT NOT NULL, categoryId TEXT NOT NULL, minor INTEGER NOT NULL, currency TEXT NOT NULL, startDay INTEGER NOT NULL, localTime TEXT NOT NULL, zone TEXT NOT NULL, recurrence TEXT NOT NULL, interval INTEGER NOT NULL, endDay INTEGER, enabled INTEGER NOT NULL, PRIMARY KEY(id), FOREIGN KEY(accountId) REFERENCES accounts(id) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY(categoryId) REFERENCES categories(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_scheduled_payments_accountId ON scheduled_payments(accountId)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_scheduled_payments_categoryId ON scheduled_payments(categoryId)")
        db.execSQL("CREATE TABLE IF NOT EXISTS scheduled_resolutions (paymentId TEXT NOT NULL, epochDay INTEGER NOT NULL, decision TEXT NOT NULL, entryId TEXT, atMillis INTEGER NOT NULL, PRIMARY KEY(paymentId,epochDay), FOREIGN KEY(paymentId) REFERENCES scheduled_payments(id) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY(entryId) REFERENCES entries(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_scheduled_resolutions_paymentId ON scheduled_resolutions(paymentId)")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_scheduled_resolutions_entryId ON scheduled_resolutions(entryId)")
    }
}
