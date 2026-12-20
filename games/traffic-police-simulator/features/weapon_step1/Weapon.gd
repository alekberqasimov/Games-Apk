extends Node3D
## Условное действие игрового реквизита. Только явно разрешённые игровые области.
const Data = preload("res://features/weapon_step1/WeaponData.gd")
const Ammo = preload("res://features/weapon_step1/AmmoStore.gd")
const TARGET_GROUP: StringName = &"stage1_fictional_targets"
const TARGET_LAYER: int = 1 << 28
## Верхняя граница отклонения условной геометрии демонстрации, в радианах сцены.
const MAX_ARCADE_ARC: float = 0.35

signal ammo_changed(in_magazine: int, reserve: int)
signal action_done(hit: bool)

@onready var _cooldown: Timer = $ActionCooldown
@onready var _reload: Timer = $ReloadTimer
@onready var _windup: Timer = $MeleeWindup
@onready var _melee_area: Area3D = $MeleeArea
@onready var _probe: ShapeCast3D = $ArcadeProbe
@onready var _prop: Marker3D = $Prop
@onready var _audio: AudioStreamPlayer3D = $Cue
var _data: Data
var _ammo: Ammo
var _allow: Callable
var _enabled: bool = false
var _sample_rng := RandomNumberGenerator.new()
## Свойство экземпляра, не общего .tres; личная и служебная копии независимы.
var from_armory := false
var in_magazine: int = 0
var aiming: bool = false
var _melee_ticket: int = 0
var _melee_window: bool = false

func _ready() -> void:
	_reload.timeout.connect(_finish_reload)
	_windup.timeout.connect(_open_melee_window)
	_probe.collision_mask = TARGET_LAYER

## Одна неизменяемая конфигурация на экземпляр. Без разрешающего callback не активируется.
func configure(data: Data, ammo: Ammo, allow: Callable, initial_rounds: int = 0, sample_seed: int = -1) -> bool:
	if not is_node_ready() or _data != null or data == null or not data.is_valid() or not allow.is_valid():
		return false
	if not data.is_melee() and ammo == null: return false
	# Копируем параметры, чтобы внешний редактор ресурса не менял уже выданный предмет.
	_data = data.duplicate(false) as Data
	_ammo = ammo
	_allow = allow
	# Не зависит от генератора города. Seed передаётся только для воспроизводимой проверки.
	if sample_seed >= 0: _sample_rng.seed = sample_seed
	else: _sample_rng.randomize()
	in_magazine = clampi(initial_rounds, 0, data.mag_size)
	_prop.add_child(data.model_scene.instantiate())
	_audio.stream = data.action_audio
	_notify_ammo()
	return true

func set_active(value: bool) -> void:
	_enabled = value
	visible = value
	if not value:
		stop_aim()
		cancel_reload()
		cancel_melee()

func can_act() -> bool:
	return _enabled and is_node_ready() and _data != null and _allow.is_valid() and _allow.call() == true

func reserve() -> int:
	if _data == null or _ammo == null or _data.is_melee(): return 0
	return clampi(_ammo.available(_data.ammo_caliber), 0, _data.max_ammo)

func is_reloading() -> bool:
	return is_instance_valid(_reload) and not _reload.is_stopped()

func start_aim() -> bool:
	if not can_act() or _data.is_melee() or is_reloading(): return false
	aiming = true
	return true

func stop_aim() -> void:
	aiming = false

func fire() -> bool:
	if not can_act() or is_reloading() or not _cooldown.is_stopped(): return false
	var uses_ammo: bool = not _data.is_melee()
	if uses_ammo and in_magazine <= 0: return false
	_cooldown.start(1.0 / _data.fire_rate)
	if not uses_ammo:
		_melee_ticket+=1
		_windup.start(0.18)
		return true
	in_magazine -= 1
	var hit: bool = _apply_to_explicit_target()
	if _audio.stream != null: _audio.play()
	_notify_ammo()
	action_done.emit(hit)
	return true

func cancel_melee() -> void:
	if not is_instance_valid(_windup): return
	if _melee_window or not _windup.is_stopped():
		_melee_ticket+=1
		_windup.stop()
		_melee_window=false
		_melee_area.set_deferred(&"monitoring",false)

func _open_melee_window() -> void:
	if not can_act(): return
	var ticket: int=_melee_ticket
	_melee_window=true
	_melee_area.set_deferred(&"monitoring",true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if ticket!=_melee_ticket or not is_inside_tree(): return
	_melee_window=false
	_melee_area.set_deferred(&"monitoring",false)
	if not can_act(): return
	var hit: bool=_damage_marked(_melee_area.get_overlapping_areas())
	if _audio.stream != null: _audio.play()
	action_done.emit(hit)

func reload() -> bool:
	if not can_act() or _data.is_melee() or is_reloading() or in_magazine >= _data.mag_size or reserve() <= 0:
		return false
	stop_aim()
	_reload.start(_data.reload_seconds)
	return true

## Отмена не меняет магазин и запас: списание только в момент завершения.
func cancel_reload() -> void:
	if is_instance_valid(_reload): _reload.stop()

func _finish_reload() -> void:
	if not can_act(): return
	var need: int = mini(_data.mag_size - in_magazine, reserve())
	if need <= 0: return
	var added: int = clampi(_ammo.withdraw(_data.ammo_caliber, need), 0, need)
	if added == 0: return
	in_magazine += added
	_notify_ammo()

func _notify_ammo() -> void:
	ammo_changed.emit(in_magazine, reserve())

func _action_direction() -> Vector3:
	if _data.is_melee(): return Vector3.FORWARD
	var hip: float = clampf(_data.spread_hip, 0.0, 1.0)
	var fraction: float = clampf(_data.spread_aim, 0.0, hip) if aiming else hip
	var theta: float = MAX_ARCADE_ARC * fraction * sqrt(_sample_rng.randf())
	var phi: float = TAU * _sample_rng.randf()
	return Vector3(sin(theta)*cos(phi), sin(theta)*sin(phi), -cos(theta))

func _apply_to_explicit_target() -> bool:
	# Локальная игровая область с выбранным отклонением. Здесь нет полёта или физики выстрела.
	_probe.position = _action_direction() * 2.5
	_probe.force_update_transform()
	_probe.force_shapecast_update()
	var contacts: Array = []
	for index in _probe.get_collision_count():
		contacts.append(_probe.get_collider(index))
	return _damage_marked(contacts)

func _damage_marked(contacts: Array) -> bool:
	var chosen: Area3D
	var closest: float = INF
	for object in contacts:
		var candidate := object as Area3D
		if not is_instance_valid(candidate) or not candidate.is_in_group(TARGET_GROUP) or not candidate.has_method(&"take_damage"):
			continue
		var distance: float = global_position.distance_squared_to(candidate.global_position)
		if distance < closest:
			closest = distance
			chosen = candidate
	if not is_instance_valid(chosen): return false
	chosen.call(&"take_damage", _data.damage)
	return true
