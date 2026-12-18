extends RefCounted
# Local, fictional citizen records. No connection to real identity services.
const Records = preload("res://scripts/police_records.gd")
var key := -1
var documents := false
var database := false
var history: Array[Dictionary]=[]
var last_shift: Dictionary={}
var observations: Array[Dictionary]=[]
var social_data: Dictionary={}
const CONDITIONS_TEXT := {
	"clean":"Установленных нарушений нет",
	"wanted":"Подтверждён розыск",
	"has_contraband":"Подтверждён запрещённый предмет",
	"drunk":"Установлено опьянение",
	"aggressive":"Установлена агрессивная реакция"
}

func already_checked(person_key: int,shift: int) -> bool:
	return int(last_shift.get(str(person_key),-1))==shift

func begin(person_key: int,shift: int) -> bool:
	if key>=0 or person_key<0 or already_checked(person_key,shift):
		return false
	key=person_key
	documents=false
	database=false
	return true

func use_social(condition: String,evidence: String="",incident: String="") -> void:
	if key>=0:
		social_data={"condition":condition,"evidence":evidence,"incident":incident}

func info() -> Dictionary:
	var row:=Records.citizen_profile(key)
	if not social_data.is_empty():
		row["declines"]=false
		row["valid"]=true
		row["wanted"]=social_data.condition=="wanted"
	return row

func details() -> String:
	if not database: return "Результат недоступен до проверки."
	if social_data.is_empty():
		var p:=info()
		return "Подтверждён розыск" if p.wanted else ("Документы требуют обновления" if not p.valid else "Установленных нарушений нет")
	var base: String=CONDITIONS_TEXT.get(social_data.condition,"Установленных нарушений нет")
	return base if social_data.evidence.is_empty() else base+". "+social_data.evidence

func register_inspection(who: int,shift: int,kind: String,result: String) -> bool:
	for previous in observations:
		if previous.key==who and previous.shift==shift and previous.source==kind: return false
	var row:=Records.citizen_profile(who)
	observations.append({"source":kind,"key":who,"shift":shift,"name":row.name,"result":result})
	while observations.size()>34: observations.pop_front()
	return true

func legitimate_detention() -> bool:
	if not database: return false
	if social_data.is_empty(): return bool(info().wanted)
	return social_data.condition in ["wanted","has_contraband","aggressive"] or social_data.incident=="theft"

func fine_grounds() -> bool:
	return database and not social_data.is_empty() and social_data.condition=="drunk" and social_data.incident=="crossing"

func can_call_crew() -> bool:
	return can_finish("detain") and legitimate_detention()

func query(kind: String) -> bool:
	if key<0 or bool(info()["declines"]):
		return false
	if kind=="documents":
		documents=true
	elif kind=="database" and documents:
		database=true
	else:
		return false
	return true

func can_finish(action: String) -> bool:
	if key<0:
		return false
	var person:=info()
	if bool(person["declines"]):
		return action=="release"
	if not documents or not database:
		return false
	if not social_data.is_empty():
		return action in ["release","detain","fine","warning"]
	match action:
		"release": return true
		"warning": return not bool(person["valid"]) and not bool(person["wanted"])
		"detain": return bool(person["wanted"])
	return false

func last_record(person_key: int) -> String:
	for i in range(history.size()-1,-1,-1):
		var row: Dictionary=history[i]
		if int(row["key"])==person_key:
			return "Смена %d · %s"%[row["shift"],row["result"]]
	return "Записей о контактах пока нет"

func finish(action: String,shift: int) -> Dictionary:
	if not can_finish(action) or already_checked(key,shift):
		return {}
	var person:=info()
	var declined:=bool(person["declines"])
	var expected: String="release" if declined or (bool(person["valid"]) and not bool(person["wanted"])) else ("detain" if bool(person["wanted"]) else "warning")
	if not social_data.is_empty():
		expected="detain" if legitimate_detention() else ("fine" if fine_grounds() else "release")
	var correct: bool=action==expected or (not social_data.is_empty() and action=="warning" and not legitimate_detention() and social_data.condition=="drunk") or (not social_data.is_empty() and fine_grounds() and action=="release")
	var result: String="Гражданин отказался от добровольного контакта" if declined else ("Проверка завершена" if action=="release" else ("Предупреждение" if action=="warning" else ("Штраф за подтверждённый эпизод" if action=="fine" else "Передача дежурной части")))
	if not correct:
		result="Необоснованное задержание отменено" if action=="detain" and not legitimate_detention() else "Ошибочное решение"
	var row: Dictionary={"key":key,"shift":shift,"number":person["number"],"name":person["name"],"action":action,"result":result,"correct":correct,"declined":declined}
	row["evidence"]=details()
	history.append(row)
	while history.size()>24:
		history.pop_front()
	last_shift[str(key)]=shift
	# Retain only the current/previous shift keys; no unbounded save growth.
	for old_key in last_shift.keys():
		if int(last_shift[old_key])<shift-1:
			last_shift.erase(old_key)
	cancel()
	return row

func cancel() -> void:
	key=-1
	social_data.clear()
	documents=false
	database=false

func serialize() -> Dictionary:
	return {"history":history.duplicate(true),"last_shift":last_shift.duplicate(),"observations":observations.duplicate(true)}

func restore(data: Dictionary) -> void:
	cancel()
	history.clear()
	observations.clear()
	last_shift.clear()
	var booked: Variant=data.get("observations",[])
	if booked is Array:
		for item in booked:
			if item is Dictionary and item.has_all(["key","shift","name","source","result"]): observations.append(item.duplicate())
		while observations.size()>34: observations.pop_front()
	var rows: Variant=data.get("history",[])
	if rows is Array:
		for item in rows:
			if item is Dictionary and item.has("key") and item.has("shift") and item.has("result") and item.has("number") and item.has("name"):
				history.append(item.duplicate(true))
		while history.size()>24:
			history.pop_front()
	var keys: Variant=data.get("last_shift",{})
	if keys is Dictionary:
		for k in keys:
			if String(k).is_valid_int() and int(k)>=0 and int(keys[k])>0:
				last_shift[String(k)]=int(keys[k])
