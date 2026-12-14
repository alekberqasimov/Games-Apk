package com.finpocket.budget.storage

import androidx.room.*
import com.finpocket.budget.domain.GoalWalletLink
import com.finpocket.budget.domain.GoalTransferLink

@Entity(tableName="goal_wallet_links",foreignKeys=[
    ForeignKey(entity=StoredGoal::class,parentColumns=["id"],childColumns=["goalId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredAccount::class,parentColumns=["id"],childColumns=["accountId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index(value=["accountId"],unique=true)])
internal data class StoredGoalWallet(@PrimaryKey val goalId:String,val accountId:String) {
    fun domain()=GoalWalletLink(goalId,accountId)
}
@Entity(tableName="goal_transfer_links",foreignKeys=[
    ForeignKey(entity=StoredGoalMovement::class,parentColumns=["id"],childColumns=["movementId"],onDelete=ForeignKey.RESTRICT),
    ForeignKey(entity=StoredEntry::class,parentColumns=["id"],childColumns=["entryId"],onDelete=ForeignKey.RESTRICT)
],indices=[Index(value=["entryId"],unique=true)])
internal data class StoredGoalTransfer(@PrimaryKey val movementId:String,val entryId:String) {
    fun domain()=GoalTransferLink(movementId,entryId)
}

@Dao
internal interface GoalLinkDao {
    @Query("SELECT * FROM goal_wallet_links ORDER BY goalId") fun wallets():List<StoredGoalWallet>
    @Query("SELECT * FROM goal_transfer_links ORDER BY movementId") fun transfers():List<StoredGoalTransfer>
    @Insert fun insertWallet(row:StoredGoalWallet)
    @Insert fun insertTransfer(row:StoredGoalTransfer)
}
