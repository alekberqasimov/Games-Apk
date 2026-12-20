extends Node
## Autoload-фасад. Личные/выданные экземпляры принадлежат текущей сцене Patrol и её исходному профилю.
signal inventory_changed
const Data = preload("res://features/weapon_step1/WeaponData.gd")
var _owner: WeakRef

func _gear():
	var game: Node=_owner.get_ref() as Node if _owner!=null else null
	return game.player_gear if is_instance_valid(game) and not game.is_queued_for_deletion() else null

func bind_game(game: Node) -> void:
	var old=_gear()
	if old!=null and old.inventory.inventory_changed.is_connected(_forward): old.inventory.inventory_changed.disconnect(_forward)
	_owner=weakref(game)
	game.player_gear.inventory.inventory_changed.connect(_forward)

func _forward() -> void:
	inventory_changed.emit()

func add_weapon(weapon_data: Data) -> bool:
	var gear=_gear()
	return gear!=null and gear.mutate_personal(func(): return gear.inventory.add_weapon(weapon_data))

func add_ammo(caliber: StringName,amount: int) -> int:
	var gear=_gear()
	if gear!=null and gear.mutate_personal(func(): return gear.inventory.add_ammo(caliber,amount)==amount and amount>0): return amount
	return 0

func get_ammo(caliber: StringName) -> int:
	var gear=_gear()
	return gear.inventory.get_ammo(caliber) if gear!=null else 0

func consume_ammo(caliber: StringName,amount: int) -> bool:
	var gear=_gear()
	return gear!=null and gear.mutate_personal(func(): return gear.inventory.consume_ammo(caliber,amount))

func has_weapon(id: StringName,from_armory: bool=false) -> bool:
	var gear=_gear()
	if gear==null: return false
	return gear.inventory.loaned.has(String(id)) if from_armory else gear.inventory.owned.has(String(id))
