package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** Additive migration; never rewrites v2 ledger, field or audit tables. */
internal val MIGRATION_2_3 = object : Migration(2,3) {
    override fun migrate(db:SupportSQLiteDatabase) {
        db.execSQL("CREATE TABLE IF NOT EXISTS budgets (cycle TEXT NOT NULL, startDay INTEGER NOT NULL, currency TEXT NOT NULL, scopeKey TEXT NOT NULL, categoryId TEXT, ceilingMinor INTEGER NOT NULL, carryMinor INTEGER NOT NULL, PRIMARY KEY(cycle,startDay,currency,scopeKey), FOREIGN KEY(categoryId) REFERENCES categories(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_budgets_categoryId ON budgets(categoryId)")
        db.execSQL("CREATE TABLE IF NOT EXISTS saving_goals (id TEXT NOT NULL, name TEXT NOT NULL, currency TEXT NOT NULL, targetMinor INTEGER NOT NULL, initialMinor INTEGER NOT NULL, startDay INTEGER NOT NULL, dueDay INTEGER NOT NULL, frequency TEXT NOT NULL, customDays INTEGER NOT NULL, priority TEXT NOT NULL, mode TEXT NOT NULL, PRIMARY KEY(id))")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_saving_goals_id_currency ON saving_goals(id,currency)")
        db.execSQL("CREATE TABLE IF NOT EXISTS goal_movements (id TEXT NOT NULL, goalId TEXT NOT NULL, currency TEXT NOT NULL, sequence INTEGER NOT NULL, epochDay INTEGER NOT NULL, kind TEXT NOT NULL, amountMinor INTEGER NOT NULL, PRIMARY KEY(id), FOREIGN KEY(goalId,currency) REFERENCES saving_goals(id,currency) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE INDEX IF NOT EXISTS index_goal_movements_goalId_currency ON goal_movements(goalId,currency)")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_goal_movements_sequence ON goal_movements(sequence)")
    }
}
