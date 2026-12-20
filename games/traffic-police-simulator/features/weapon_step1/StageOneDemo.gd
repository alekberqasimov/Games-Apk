extends Node
## Отдельная сцена для ручной демонстрации; обычная игра сюда не входит.
const Main = preload("res://main.tscn")
const Profiles = preload("res://scripts/profile_store.gd")
const Bridge = preload("res://features/weapon_step1/PlayerWeaponBridge.gd")
const DemoAmmo = preload("res://features/weapon_step1/MemoryAmmoStore.gd")
const DemoProp = preload("res://features/weapon_step1/items/pistol.tres")
const Dummy = preload("res://features/weapon_step1/FictionalDummy.tscn")
@onready var status: Label = $DemoLayer/Status
var bridge
var patrol

func _ready() -> void:
	if not _isolated_profile():
		status.text = "Для демонстрации задайте TRAFFIC_QA_PROFILE=isolated и отдельную папку XDG_DATA_HOME."
		return
	patrol = Main.instantiate()
	add_child(patrol)
	bridge = Bridge.install(patrol)
	var ammo := DemoAmmo.new()
	ammo.seed({DemoProp.ammo_caliber: 7})
	if bridge == null or not bridge.equip(DemoProp, ammo, 2):
		status.text = "Не удалось подключить демонстрационный реквизит."
		return
	var target := Dummy.instantiate() as Area3D
	patrol.add_child(target)
	target.global_position = bridge.to_global(Vector3(0, 0, -2.5))
	bridge.weapon.ammo_changed.connect(_status_from_ammo)
	bridge.weapon.action_done.connect(_status_from_probe)
	_redraw("Фигурка впереди. Действия только в демонстрации.")

func _isolated_profile() -> bool:
	if OS.get_environment("TRAFFIC_QA_PROFILE") != "isolated": return false
	for path in [Profiles.PRIMARY, Profiles.BACKUP, Profiles.STAGED, Profiles.BACKUP_STAGE]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path): return false
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_instance_valid(bridge) or key == null or not key.is_pressed() or key.is_echo(): return
	match key.physical_keycode:
		KEY_F6:
			if not bridge.fire(): _redraw("Действие сейчас недоступно.")
		KEY_F7:
			_redraw("Пополнение началось." if bridge.reload() else "Пополнение недоступно.")
		KEY_F8:
			if bridge.weapon.aiming: bridge.stop_aim()
			else: bridge.start_aim()
			_redraw()
		_: return
	get_viewport().set_input_as_handled()

func _status_from_ammo(_in_magazine: int, _reserve: int) -> void:
	_redraw()

func _status_from_probe(hit: bool) -> void:
	_redraw("Игровая фигурка отреагировала." if hit else "Нет демонстрационной фигурки в области.")

func _redraw(note: String = "") -> void:
	var item = bridge.weapon
	status.text = "ЭТАП 1 · ФАНТАЗИЙНЫЙ РЕКВИЗИТ\nF6 действие · F7 пополнить · F8 состояние\nЗаряд: %d  Запас: %d  Состояние: %s\n%s" % [
		item.in_magazine, item.reserve(), "включено" if item.aiming else "выключено", note]
