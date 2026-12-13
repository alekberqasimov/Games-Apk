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
	{"id":"refusal","group":1,"label":"Отказ остановиться","amount":120}
]

static func profile(id: int) -> Dictionary:
	var r:=RandomNumberGenerator.new()
	r.seed=71639+id*5911
	return {"registration":r.randf()>0.12,"inspection":r.randf()>0.18,"belt":r.randf()>0.18,"phone":r.randf()<0.13,"lights":r.randf()>0.12,"alcohol":r.randf()<0.06}

static func offense(c: Dictionary,id: String) -> bool:
	match id:
		"speed": return float(c.get("peak",0.0))>52.0
		"phone","alcohol","red_light","refusal": return bool(c.get(id,false))
		"license": return not bool(c.get("license",true)) or bool(c.get("suspended",false))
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

static func actual(c: Dictionary) -> Array[String]:
	var ids: Array[String]=[]
	for rule in CATALOG:
		var id: String=rule["id"]
		if offense(c,id):
			ids.append(id)
	return ids

static func group_result(c: Dictionary,group: int) -> String:
	match group:
		0: return "Права: %s · Страховка: %s · Регистрация: %s"%["лишён" if c.get("suspended",false) else ("да" if c["license"] else "нет"),"да" if c["insurance"] else "нет","да" if c["registration"] else "нет"]
		1: return "Ремень: %s · Телефон: %s · Красный: %s · Отказ: %s"%["да" if c["belt"] else "нет","да" if c["phone"] else "нет","да" if c.get("red_light",false) else "нет","да" if c.get("refusal",false) else "нет"]
		2: return "Техосмотр: %s · Фары: %s"%["есть" if c["inspection"] else "нет","исправны" if c["lights"] else "неисправны"]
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
		if amount(c,id)>40 or id not in ["speed","belt","lights"]:
			return false
	return true
