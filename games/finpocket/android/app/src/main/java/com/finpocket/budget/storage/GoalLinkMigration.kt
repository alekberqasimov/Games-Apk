package com.finpocket.budget.storage

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** V3 standalone plans remain standalone. Never synthesize money or historical transfers. */
internal val MIGRATION_3_4=object:Migration(3,4) {
    override fun migrate(db:SupportSQLiteDatabase) {
        db.execSQL("CREATE TABLE IF NOT EXISTS goal_wallet_links (goalId TEXT NOT NULL, accountId TEXT NOT NULL, PRIMARY KEY(goalId), FOREIGN KEY(goalId) REFERENCES saving_goals(id) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY(accountId) REFERENCES accounts(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_goal_wallet_links_accountId ON goal_wallet_links(accountId)")
        db.execSQL("CREATE TABLE IF NOT EXISTS goal_transfer_links (movementId TEXT NOT NULL, entryId TEXT NOT NULL, PRIMARY KEY(movementId), FOREIGN KEY(movementId) REFERENCES goal_movements(id) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY(entryId) REFERENCES entries(id) ON UPDATE NO ACTION ON DELETE RESTRICT)")
        db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_goal_transfer_links_entryId ON goal_transfer_links(entryId)")
    }
}
