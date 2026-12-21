extends RefCounted
## Профиль игрового реквизита: личные и выданные на службе предметы никогда не сливаются.
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")
const Data = preload("res://features/weapon_step1/WeaponData.gd")
const MAX_RESERVE := 99
const SCHEMA := 2
const MAP_FIELDS := ["owned","stock","mag","loaned","service_stock","service_mag","given"]
signal inventory_changed

var owned: Dictionary = {}
var personal_stock: Dictionary = {}
var personal_mag: Dictionary = {}
var loaned: Dictionary = {}
var service_stock: Dictionary = {}
var service_mag: Dictionary = {}
var given_once: Dictionary = {}
var loan_role: int = Catalog.Job.NONE
var loan_shift: int = 0
var exchange_revision: int = 0
var _exchanging := false
var _was_blocked := false

## Карьера и инвентарь пишутся одновременно; наблюдатель не должен видеть неподтверждённую покупку.
func begin_exchange() -> bool:
	if _exchanging: return false
	_exchanging = true
	_was_blocked = is_blocking_signals()
	set_block_signals(true)
	return true

func end_exchange(committed: bool) -> void:
	set_block_signals(_was_blocked)
	if committed and not _was_blocked: inventory_changed.emit()
	_exchanging = false

func add_weapon(data: Data) -> bool:
	if data == null: return false
	for id in Catalog.DATA:
		var original: Data = Catalog.DATA[id]
		if data == original or (not data.resource_path.is_empty() and data.resource_path == original.resource_path):
			if owned.has(id): return false
			owned[id] = true
			inventory_changed.emit()
			return true
	return false

## Внутри сохранения один ключ на вид жетонов, даже если интерфейс передал подпись.
static func canonical_token(caliber: StringName) -> StringName:
	match caliber:
		&"demo_blue", &"9mm", &"9мм": return &"demo_blue"
		&"demo_orange", &"5.45": return &"demo_orange"
	return &""

func _token_allowed(token: StringName, service: bool) -> bool:
	if token not in Catalog.TOKENS: return false
	if not service: return true
	return loan_role != Catalog.Job.NONE

func get_ammo(caliber: StringName, service: bool = false) -> int:
	var token := canonical_token(caliber)
	if not _token_allowed(token, service): return 0
	return int((service_stock if service else personal_stock).get(token,0))

## Пачка целиком вмещается или остаётся на полке. Сложение после проверки, без переполнения.
func add_ammo(caliber: StringName, amount: int, service: bool = false) -> int:
	var token := canonical_token(caliber)
	if not _token_allowed(token,service) or amount <= 0: return 0
	if service and token not in _role_tokens(loan_role): return 0
	var prev := get_ammo(token,service)
	if amount > MAX_RESERVE-prev: return 0
	var stock := service_stock if service else personal_stock
	stock[token] = prev+amount
	inventory_changed.emit()
	return amount

## Успешное снятие означает ровно указанное количество, а не частичный ответ.
func consume_ammo(caliber: StringName, amount: int, service: bool = false) -> bool:
	var token := canonical_token(caliber)
	if not _token_allowed(token,service) or amount <= 0: return false
	var prev := get_ammo(token,service)
	if prev < amount: return false
	var stock := service_stock if service else personal_stock
	if prev == amount: stock.erase(token)
	else: stock[token] = prev-amount
	inventory_changed.emit()
	return true

func available(id: String) -> bool:
	return owned.has(id) or loaned.has(id)

## Если обе копии есть, служебный комплект доступен между сменами; личный с тем же ID остаётся нетронутым.
func is_loan(id: String) -> bool:
	return loaned.has(id)

func magazine(id: String, service: bool) -> int:
	return int((service_mag if service else personal_mag).get(id,0))

func set_magazine(id: String, service: bool, count: int) -> bool:
	var owners := loaned if service else owned
	if not Catalog.DATA.has(id) or not owners.has(id): return false
	if count < 0 or count > int(Catalog.DATA[id].mag_size): return false
	var map := service_mag if service else personal_mag
	if int(map.get(id,0)) == count: return false
	if count == 0: map.erase(id)
	else: map[id] = count
	inventory_changed.emit()
	return true

## Смена и специализация не прекращают работу в полиции. Отзыв только при увольнении.
func reconcile(role: int, shift: int) -> bool:
	if not _valid_context(role,shift): return false
	if loan_role == role and loan_shift == shift: return false
	loan_role = role
	loan_shift = shift
	if role != Catalog.Job.NONE: return false
	var had := not loaned.is_empty() or not service_stock.is_empty() or not service_mag.is_empty()
	loaned.clear()
	service_stock.clear()
	service_mag.clear()
	given_once.clear()
	if had: inventory_changed.emit()
	return had

func already_issued(id: String) -> bool:
	return given_once.has(id) or loaned.has(id)

func issue(id: String) -> bool:
	if loan_role == Catalog.Job.NONE or loan_shift <= 0 or id not in Catalog.issued(loan_role): return false
	if already_issued(id): return false
	if id in ["blue","orange"]:
		var row: Dictionary = Catalog.STOCK[id]
		var token: StringName = row.token
		var pack: int = row.pack
		var count := get_ammo(token,true)
		if pack <= 0 or pack > MAX_RESERVE-count: return false
		service_stock[token] = count+pack
	else:
		loaned[id] = true
	given_once[id] = true
	inventory_changed.emit()
	return true

func snapshot() -> Dictionary:
	return {"schema":SCHEMA,"owned":owned.duplicate(),"stock":personal_stock.duplicate(),"mag":personal_mag.duplicate(),
		"loaned":loaned.duplicate(),"service_stock":service_stock.duplicate(),"service_mag":service_mag.duplicate(),
		"given":given_once.duplicate(),"role":loan_role,"shift":loan_shift,"revision":exchange_revision}

## Старая игра без этой секции получает пустой инвентарь. Повреждённое состояние не изобретает имущество.
func restore(row: Variant, role: int, shift: int) -> bool:
	if not _valid_context(role,shift):
		_empty(Catalog.Job.NONE,0)
		return false
	if row is Dictionary and row.is_empty():
		_empty(role,shift)
		return true
	if not _valid_profile(row):
		_empty(role,shift)
		return false
	owned = row.owned.duplicate()
	personal_stock = row.stock.duplicate()
	personal_mag = row.mag.duplicate()
	var employed := role != Catalog.Job.NONE
	given_once = {}
	var current_schema: bool = int(row.get("schema",0)) == SCHEMA
	# RC6 по окончании смены физически стирал комплект. Не восстанавливаем несуществующее
	# имущество и не блокируем новую выдачу из-за его архивных отметок.
	if employed and (current_schema or (row.role != Catalog.Job.NONE and row.shift > 0)):
		# Старые отметки были отдельными для каждой специальности; теперь право едино.
		for key in row.given:
			var id := String(key) if current_schema else String(key).get_slice("_",1)
			given_once[id] = true
	loaned = row.loaned.duplicate() if employed else {}
	service_stock = row.service_stock.duplicate() if employed else {}
	service_mag = row.service_mag.duplicate() if employed else {}
	loan_role = role
	loan_shift = shift
	exchange_revision = int(row.get("revision",0))
	inventory_changed.emit()
	return true

func _empty(role: int, shift: int) -> void:
	owned = {}
	personal_stock = {}
	personal_mag = {}
	loaned = {}
	service_stock = {}
	service_mag = {}
	given_once = {}
	loan_role = role
	loan_shift = shift
	exchange_revision = 0
	inventory_changed.emit()

static func _valid_context(role: int, shift: int) -> bool:
	return role in [Catalog.Job.NONE,Catalog.Job.DPS,Catalog.Job.POLICE] and shift >= 0

static func _role_tokens(role: int) -> Array:
	if role == Catalog.Job.DPS: return [&"demo_blue"]
	if role == Catalog.Job.POLICE: return Catalog.TOKENS
	return []

static func _flags(raw: Dictionary, allow: Array) -> bool:
	for k in raw:
		if (typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME) or not allow.has(k): return false
		if typeof(raw[k]) != TYPE_BOOL or not raw[k]: return false
	return true

static func _counts(raw: Dictionary, allow: Array, is_mag: bool) -> bool:
	for k in raw:
		if (typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME) or not allow.has(k): return false
		var limit: int = Catalog.DATA[k].mag_size if is_mag and Catalog.DATA.has(k) else MAX_RESERVE
		if (is_mag and not Catalog.DATA.has(k)) or typeof(raw[k]) != TYPE_INT or raw[k] < 0 or raw[k] > limit: return false
	return true

static func _valid_profile(raw: Variant) -> bool:
	if not raw is Dictionary: return false
	var row: Dictionary = raw
	var version: Variant = row.get("schema",0)
	if typeof(version) != TYPE_INT or version not in [0,1,SCHEMA]: return false
	for key in MAP_FIELDS:
		if not row.get(key) is Dictionary: return false
	if typeof(row.get("role")) != TYPE_INT or typeof(row.get("shift")) != TYPE_INT: return false
	if not _valid_context(row.role,row.shift): return false
	var legacy: bool = version != SCHEMA
	var rev: Variant = row.get("revision",0)
	if version > 0 and not row.has("revision"): return false
	if typeof(rev) != TYPE_INT or rev < 0: return false
	var qs: Variant = row.get("quota_shift",row.shift)
	if legacy:
		if version == 1 and not row.has("quota_shift"): return false
		if typeof(qs) != TYPE_INT or qs < 0 or (row.shift > 0 and qs != row.shift): return false
	if not _flags(row.owned,Catalog.DATA.keys()) or not _counts(row.stock,Catalog.TOKENS,false) or not _counts(row.mag,row.owned.keys(),true): return false
	var ids: Array = Catalog.issued(row.role) if legacy else Catalog.issued(Catalog.Job.POLICE).duplicate()
	if not legacy:
		for id in Catalog.issued(Catalog.Job.DPS):
			if id not in ids: ids.append(id)
	var allowed_items: Array = []
	for id in ids:
		if id not in ["blue","orange"]: allowed_items.append(id)
	var tokens: Array = _role_tokens(row.role) if legacy else Catalog.TOKENS
	if not _flags(row.loaned,allowed_items) or not _counts(row.service_stock,tokens,false) or not _counts(row.service_mag,row.loaned.keys(),true): return false
	if row.role == Catalog.Job.NONE or (legacy and row.shift == 0):
		if not row.loaned.is_empty() or not row.service_stock.is_empty() or not row.service_mag.is_empty(): return false
	var all_quotas: Array = ids if not legacy else []
	if legacy:
		for r in [Catalog.Job.DPS,Catalog.Job.POLICE]:
			for id in Catalog.issued(r): all_quotas.append("%d_%s" % [r,id])
	if not _flags(row.given,all_quotas): return false
	if not row.given.is_empty() and ((legacy and qs == 0) or (not legacy and row.role == Catalog.Job.NONE)): return false
	for id in row.loaned:
		var required := "%d_%s" % [row.role,id] if legacy else String(id)
		if not row.given.has(required): return false
	return true
