extends "res://features/weapon_step1/AmmoStore.gd"
## Мост для частичного пополнения: InventoryModel.consume_ammo либо снимает ровно n, либо ничего.
const InventoryModel = preload("res://features/weapon_step1/StageInventory.gd")
var inventory: InventoryModel
var service: bool

func available(token: StringName) -> int:
	return inventory.get_ammo(token,service) if inventory != null else 0

func withdraw(token: StringName, requested: int) -> int:
	if inventory == null or requested <= 0: return 0
	var n := mini(requested,available(token))
	return n if n > 0 and inventory.consume_ammo(token,n,service) else 0
