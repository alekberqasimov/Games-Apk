extends Resource
## Набор условных параметров 3D-мини-игры. Не описывает реальные изделия.
enum Type { MELEE, PISTOL, SMG, RIFLE }

@export var weapon_id: StringName
@export var display_name: String
@export var weapon_type: Type = Type.MELEE
@export_range(0, 100, 1) var damage: int = 0
## Действий в секунду в игре. Удержание не повторяет действие.
@export_range(0.1, 8.0, 0.1) var fire_rate: float = 1.0
@export_range(0, 24, 1) var mag_size: int = 0
## Верхняя граница доступа к запасу из переданного хранилища.
@export_range(0, 99, 1) var max_ammo: int = 0
## Условные коэффициенты ширины игровой области; у прицеливания ширина не больше.
@export_range(0.0, 1.0, 0.01) var spread_hip: float = 0.0
@export_range(0.0, 1.0, 0.01) var spread_aim: float = 0.0
@export var ammo_caliber: StringName
@export var icon: Texture2D
@export var model_scene: PackedScene
@export var shot_sound: AudioStream
## Псевдонимы внутреннего API, чтобы ранее подготовленные игровые сцены работали.
var item_name: String:
	get: return display_name
var action_audio: AudioStream:
	get: return shot_sound
## Время условной анимации пополнения, не физический параметр.
@export_range(0.1, 4.0, 0.05) var reload_seconds: float = 1.0

func is_melee() -> bool:
	return weapon_type == Type.MELEE

func is_valid() -> bool:
	if weapon_id==&"" or display_name.is_empty() or damage <= 0 or not is_finite(fire_rate) or fire_rate < 0.1 or fire_rate > 8.0:
		return false
	if not is_finite(reload_seconds) or reload_seconds < 0.1 or reload_seconds > 4.0:
		return false
	if not is_finite(spread_hip) or not is_finite(spread_aim) or spread_hip < 0.0 or spread_hip > 1.0:
		return false
	if spread_aim < 0.0 or spread_aim > spread_hip: return false
	if icon == null or model_scene == null: return false
	if is_melee(): return mag_size == 0 and max_ammo == 0 and ammo_caliber == &""
	return weapon_type in [Type.PISTOL, Type.SMG, Type.RIFLE] and mag_size > 0 and mag_size <= 24 and max_ammo > 0 and max_ammo <= 99 and ammo_caliber != &""
