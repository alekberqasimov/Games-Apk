extends Marker3D
## Единственная необязательная точка связи с уже существующим пешим персонажем.
## Не читает ввод, не меняет камеру/анимации/старые предметы и не выдаёт экипировку.
const Patrol = preload("res://scripts/patrol.gd")
const Data = preload("res://features/weapon_step1/WeaponData.gd")
const Ammo = preload("res://features/weapon_step1/AmmoStore.gd")
const Weapon = preload("res://features/weapon_step1/Weapon.gd")
const Scene = preload("res://features/weapon_step1/Weapon.tscn")
const ANCHOR: StringName = &"StageOneWeaponBridge"
var _host: Patrol
var weapon: Weapon

static func install(host: Patrol):
	if not is_instance_valid(host) or not is_instance_valid(host.officer): return null
	var previous := host.officer.get_node_or_null(NodePath(ANCHOR))
	if previous != null: return previous if previous.has_method(&"equip") and previous.has_method(&"walk_available") else null
	var bridge := load("res://features/weapon_step1/PlayerWeaponBridge.gd").new() as Marker3D
	bridge.name = ANCHOR
	bridge.set("_host", host)
	bridge.position = Vector3(0, 1.30, 0)
	host.officer.add_child(bridge)
	return bridge

func equip(data: Data, store: Ammo, initial_rounds: int = 0) -> bool:
	if not is_node_ready() or is_instance_valid(weapon): return false
	var item := Scene.instantiate() as Weapon
	add_child(item)
	if not item.configure(data, store, walk_available, initial_rounds):
		remove_child(item)
		item.free()
		return false
	weapon = item
	sync_availability()
	return true

func walk_available() -> bool:
	if not is_instance_valid(_host) or not is_instance_valid(_host.officer) or get_parent() != _host.officer:
		return false
	return not (_host.driving or _host.indoors or _host.application_suspended or _host.tablet_open or _host.history_open
		or _host.foot_tools_open or _host.profession_select.visible or _host.radio_panel.visible or _host.roads.manual_node >= 0)

func sync_availability() -> bool:
	var allowed: bool = walk_available()
	if is_instance_valid(weapon): weapon.set_active(allowed)
	return allowed

func _physics_process(_delta: float) -> void:
	sync_availability()

func fire() -> bool:
	return sync_availability() and is_instance_valid(weapon) and weapon.fire()

func reload() -> bool:
	return sync_availability() and is_instance_valid(weapon) and weapon.reload()

func start_aim() -> bool:
	return sync_availability() and is_instance_valid(weapon) and weapon.start_aim()

func stop_aim() -> void:
	if is_instance_valid(weapon): weapon.stop_aim()
