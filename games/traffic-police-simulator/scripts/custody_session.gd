extends RefCounted
# Fictional arcade custody state. One person per patrol car.
const INTAKE_SECONDS := 5.0
var pending: Dictionary={}
var history: Array[Dictionary]=[]
var serial := 0
var remaining := 0.0
var completed_shift := 0
var completed_keys: Dictionary={}

func active() -> bool:
	return not pending.is_empty()

func stage() -> String:
	return String(pending.get("stage",""))

func matches(source: String,key: int) -> bool:
	return active() and pending["source"]==source and int(pending["key"])==key

func already_completed(key: int,shift: int) -> bool:
	if shift==completed_shift:
		return completed_keys.has(key)
	for row in history:
		if int(row["key"])==key and int(row["shift"])==shift and row.get("transfer","")!="abandoned":
			return true
	return false

func unavailable(key: int,shift: int) -> bool:
	return (active() and int(pending["key"])==key) or already_completed(key,shift)

func remember(row: Dictionary) -> void:
	# The journal rolls over at 40 entries, but all current-shift IDs stay blocked.
	var shift:=int(row["shift"])
	if shift>completed_shift:
		completed_shift=shift
		completed_keys.clear()
	if shift==completed_shift:
		completed_keys[int(row["key"])]=true

func begin(source: String,person: Dictionary,shift: int,correct: bool,resists: bool) -> bool:
	var key:=int(person.get("key",-1))
	if active() or key<0 or shift<1 or source not in ["driver","citizen"] or already_completed(key,shift):
		return false
	serial+=1
	pending={"id":serial,"key":key,"number":String(person["number"]),"name":String(person["name"]),"source":source,"shift":shift,"correct":correct,"stage":"resisting" if resists else "escort","resisted":resists}
	remaining=0.0
	return true

func restrain(near: bool) -> bool:
	if stage()!="resisting" or not near:
		return false
	pending["stage"]="escort"
	return true

func board(near: bool,parked: bool) -> bool:
	if stage()!="escort" or not near or not parked:
		return false
	pending["stage"]="onboard"
	return true

func intake(near_station: bool,on_foot: bool,parked: bool) -> bool:
	if stage()!="onboard" or not near_station or not on_foot or not parked:
		return false
	pending["stage"]="intake"
	remaining=INTAKE_SECONDS
	return true

func tick(dt: float) -> Dictionary:
	if stage()!="intake":
		return {}
	remaining=maxf(0.0,remaining-maxf(dt,0.0))
	if remaining>0.00001:
		return {}
	return complete("personal")

func complete(mode: String) -> Dictionary:
	if not active() or (mode=="personal" and (stage()!="intake" or remaining>0.00001)) or mode not in ["personal","backup"]:
		return {}
	var row:=pending.duplicate(true)
	row.erase("stage")
	row["mode"]=mode
	history.append(row)
	remember(row)
	while history.size()>40:
		history.pop_front()
	pending={}
	remaining=0.0
	return row

func handoff(source: String,person: Dictionary,shift: int,correct: bool) -> Dictionary:
	if not begin(source,person,shift,correct,false):
		return {}
	return complete("backup")

func serialize() -> Dictionary:
	return {"serial":serial,"pending":pending.duplicate(true),"history":history.duplicate(true),"completed_shift":completed_shift,"completed_keys":completed_keys.keys()}

func valid_row(row: Variant) -> bool:
	return row is Dictionary and row.has("id") and int(row["id"])>0 and row.has("key") and int(row["key"])>=0 and row.has("shift") and int(row["shift"])>0 and row.has("name") and row.has("number") and row.has("correct") and String(row.get("source","")) in ["driver","citizen"]

func restore(data: Dictionary) -> void:
	pending={}
	history.clear()
	completed_keys.clear()
	completed_shift=maxi(0,int(data.get("completed_shift",0)))
	var keys_saved: Variant=data.get("completed_keys",[])
	if keys_saved is Array and completed_shift>0:
		for key in keys_saved:
			if key is int and key>=0:
				completed_keys[key]=true
	remaining=0.0
	serial=maxi(0,int(data.get("serial",0)))
	var rows: Variant=data.get("history",[])
	if rows is Array:
		for row in rows:
			if valid_row(row) and String(row.get("mode","")) in ["personal","backup"]:
				history.append(row.duplicate(true))
				remember(row)
				serial=maxi(serial,int(row["id"]))
	while history.size()>40:
		history.pop_front()
	var row: Variant=data.get("pending",{})
	if valid_row(row) and not already_completed(int(row["key"]),int(row["shift"])):
		pending=row.duplicate(true)
		# World positions are not persisted; resume safely beside the officer.
		pending["stage"]="resisting" if String(row.get("stage",""))=="resisting" else "escort"
		serial=maxi(serial,int(row["id"]))
