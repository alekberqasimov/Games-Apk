extends RefCounted
# Fictional game rules, not real Azerbaijani traffic law. All amounts are
# integer AZN game credits. Inspection results are simulated driver profiles.
const PoliceRecords = preload("res://scripts/police_records.gd")
const GROUPS := ["Документы","Поведение","Автомобиль","Радар / тест","База ДПС"]
const CATALOG := [
	{"id":"license","group":0,"label":"Нет прав","amount":100},
	{"id":"insurance","group":0,"label":"Нет страховки","amount":50},
	{"id":"registration","group":0,"label":"Нет регистрации","amount":60},
	{"id":"inspection","group":2,"label":"Нет техосмотра","amount":40},
	{"id":"belt","group":1,"label":"Ремень не пристёгнут","amount":40},
	{"id":"phone","group":1,"label":"Телефон за рулём","amount":60},
	{"id":"lights","group":2,"label":"Неисправны фары","amount":30},
	{"id":"speed","group":3,"label":"Превышение скорости","amount":20},
	{"id":"alcohol","group":3,"label":"Положительный алкотест","amount":200},
	{"id":"red_light","group":1,"label":"Проезд на красный","amount":90},
	{"id":"refusal","group":1,"label":"Отказ остановиться","amount":120},
	{"id":"license_expired","group":0,"label":"Просрочены права","amount":70},
	{"id":"wrong_category","group":0,"label":"Не та категория прав","amount":100},
	{"id":"suspended","group":4,"label":"Лишён права вождения","amount":150},
	{"id":"plate_unreadable","group":2,"label":"Нечитаемый номер","amount":40},
	{"id":"tires_worn","group":2,"label":"Изношенные шины","amount":50},
	{"id":"tint_illegal","group":2,"label":"Тонировка вне нормы","amount":50},
	{"id":"kit_missing","group":2,"label":"Нет аварийного набора","amount":20},
	{"id":"brake_fault","group":2,"label":"Неисправны тормоза","amount":100},
	{"id":"overload","group":2,"label":"Перегруз автомобиля","amount":80}
]

static func profile(id: int) -> Dictionary:
	var r:=RandomNumberGenerator.new()
	r.seed=71639+id*5911
	var result: Dictionary={"registration":r.randf()>0.12,"inspection":r.randf()>0.18,"belt":r.randf()>0.18,"phone":r.randf()<0.13,"lights":r.randf()>0.12,"alcohol":r.randf()<0.06}
	result.merge({"license_expired":r.randf()<0.10,"wrong_category":r.randf()<0.07,"plate_unreadable":r.randf()<0.10,"tires_worn":r.randf()<0.10,"tint_illegal":r.randf()<0.12,"kit_missing":r.randf()<0.13,"brake_fault":r.randf()<0.05,"overload":r.randf()<0.07},true)
	return result

static func offense(c: Dictionary,id: String) -> bool:
	match id:
		"speed": return float(c.get("peak",0.0))>52.0
		"phone","alcohol","red_light","refusal": return bool(c.get(id,false))
		"license": return not bool(c.get("license",true)) and not bool(c.get("suspended",false))
		"license_expired": return bool(c.get("license_expired",false)) and bool(c.get("license",true)) and not bool(c.get("suspended",false))
		"wrong_category": return bool(c.get("wrong_category",false)) and bool(c.get("license",true)) and not bool(c.get("suspended",false)) and not bool(c.get("license_expired",false))
		"suspended","plate_unreadable","tires_worn","tint_illegal","kit_missing","brake_fault","overload": return bool(c.get(id,false))
		_: return not bool(c.get(id,true))

static func amount(c: Dictionary,id: String) -> int:
	if id=="speed":
		var excess:=float(c.get("peak",0.0))-50.0
		if excess>30.0: return 150
		if excess>15.0: return 80
		return 20
	for rule in CATALOG:
		if rule["id"]==id:
			return int(rule["amount"])
	return 0

# Explicit game severity, independent of the real-world legal classification.
static func reputation_points(c: Dictionary,id: String) -> int:
	match id:
		"alcohol","suspended","refusal","brake_fault": return 12
		"license","wrong_category","red_light","overload","tires_worn": return 7
		"insurance","registration","phone","license_expired","inspection","tint_illegal": return 4
		"speed":
			var tariff:=amount(c,id)
			return 12 if tariff>=150 else (7 if tariff>=80 else 2)
		"belt","lights","plate_unreadable","kit_missing": return 2
		_: return 0

static func reputation_label(c: Dictionary,id: String) -> String:
	match reputation_points(c,id):
		2: return "Лёгкое"
		4: return "Среднее"
		7: return "Серьёзное"
		12: return "Тяжёлое"
	return "—"

static func actual(c: Dictionary) -> Array[String]:
	var ids: Array[String]=[]
	for rule in CATALOG:
		var id: String=rule["id"]
		if offense(c,id):
			ids.append(id)
	return ids

static func group_result(c: Dictionary,group: int) -> String:
	match group:
		0:
			var licence: String="действительны"
			if not c.get("license",true):
				licence="отсутствуют"
			elif c.get("license_expired",false):
				licence="просрочены"
			elif c.get("wrong_category",false):
				licence="не та категория"
			return "Документы: права %s · Страховка: %s · Регистрация: %s"%[licence,"есть" if c["insurance"] else "нет","есть" if c["registration"] else "нет"]
		1: return "Ремень: %s · Телефон: %s · Красный: %s · Отказ: %s"%["да" if c["belt"] else "нет","да" if c["phone"] else "нет","да" if c.get("red_light",false) else "нет","да" if c.get("refusal",false) else "нет"]
		2:
			return "Техосмотр: %s · Фары: %s · Номер: %s · Шины: %s\nТонировка: %s · Аварийный набор: %s · Тормоза: %s · Вес: %s"%["есть" if c["inspection"] else "нет","исправны" if c["lights"] else "неисправны","нечитаем" if c.get("plate_unreadable",false) else "читаем","износ" if c.get("tires_worn",false) else "норма","вне нормы" if c.get("tint_illegal",false) else "норма","нет" if c.get("kit_missing",false) else "есть","неисправны" if c.get("brake_fault",false) else "исправны","перегруз" if c.get("overload",false) else "норма"]
		3: return "Радар: %.0f / 50 км/ч · Алкотест: %s"%[float(c["peak"]),"положит." if c["alcohol"] else "отриц."]
		_: return PoliceRecords.result_text(c)

static func evaluate(c: Dictionary,selected: Array[String]) -> Dictionary:
	var expected:=actual(c)
	var accepted: Array[String]=[]
	var incorrect:=0
	var total:=0
	var unique: Dictionary={}
	for id in selected:
		if unique.has(id):
			continue
		unique[id]=true
		if expected.has(id):
			accepted.append(id)
			total+=amount(c,id)
		else:
			incorrect+=1
	var missed:=0
	for id in expected:
		if not unique.has(id):
			missed+=1
	return {"correct":incorrect==0 and missed==0,"total":total,"accepted":accepted,"incorrect":incorrect,"missed":missed}

static func warning_possible(c: Dictionary,selected: Array[String]) -> bool:
	if selected.is_empty():
		return false
	for id in selected:
		if amount(c,id)>40 or id not in ["speed","belt","lights","plate_unreadable","kit_missing"]:
			return false
	return true

static func title_for(id: String) -> String:
	for rule in CATALOG:
		if rule["id"]==id:
			return String(rule["label"])
	return id
