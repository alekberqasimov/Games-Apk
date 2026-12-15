extends RefCounted
# Local, fictional citizen records. No connection to real identity services.
const Records = preload("res://scripts/police_records.gd")
var key := -1
var documents := false
var database := false
var history: Array[Dictionary]=[]
var last_shift: Dictionary={}

func already_checked(person_key: int,shift: int) -> bool:
	return int(last_shift.get(str(person_key),-1))==shift

func begin(person_key: int,shift: int) -> bool:
	if key>=0 or person_key<0 or already_checked(person_key,shift):
		return false
	key=person_key
	documents=false
	database=false
	return true

func info() -> Dictionary:
	return Records.citizen_profile(key)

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
	var correct:=action==expected
	var result: String="Гражданин отказался от добровольного контакта" if declined else ("Проверка завершена" if action=="release" else ("Предупреждение" if action=="warning" else "Передача дежурной части"))
	if not correct:
		result="Ошибочное решение"
	var row: Dictionary={"key":key,"shift":shift,"number":person["number"],"name":person["name"],"action":action,"result":result,"correct":correct,"declined":declined}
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
	documents=false
	database=false

func serialize() -> Dictionary:
	return {"history":history.duplicate(true),"last_shift":last_shift.duplicate()}

func restore(data: Dictionary) -> void:
	cancel()
	history.clear()
	last_shift.clear()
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
