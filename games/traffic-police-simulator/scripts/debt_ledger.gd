extends RefCounted
# Fictional person-level arrears shared by pedestrian and driver records.
const Records = preload("res://scripts/police_records.gd")
var balances: Dictionary={}
var receipts: Array[Dictionary]=[]
var collected := 0
var serial := 0

func balance(key: int) -> int:
	if key<0:
		return 0
	return maxi(0,int(balances.get(str(key),Records.citizen_profile(key)["debt"])))

func assess(key: int,amount: int) -> bool:
	if key<0 or amount<=0:
		return false
	balances[str(key)]=balance(key)+amount
	return true

func collect(key: int,shift: int,source: String) -> Dictionary:
	var due:=balance(key)
	if due<=0 or shift<=0 or source not in ["driver","citizen"]:
		return {}
	balances[str(key)]=0
	collected+=due
	serial+=1
	var person:=Records.citizen_profile(key)
	var row: Dictionary={"id":serial,"key":key,"number":person["number"],"name":person["name"],"shift":shift,"source":source,"amount":due,"remaining":0}
	receipts.append(row)
	while receipts.size()>40:
		receipts.pop_front()
	return row

func serialize() -> Dictionary:
	return {"balances":balances.duplicate(),"receipts":receipts.duplicate(true),"collected":collected,"serial":serial}

func restore(data: Dictionary) -> void:
	balances.clear()
	receipts.clear()
	collected=maxi(0,int(data.get("collected",0)))
	serial=maxi(0,int(data.get("serial",0)))
	var raw: Variant=data.get("balances",{})
	if raw is Dictionary:
		for key in raw:
			if String(key).is_valid_int() and int(key)>=0:
				balances[String(key)]=maxi(0,int(raw[key]))
	var history: Variant=data.get("receipts",[])
	if history is Array:
		for row in history:
			if row is Dictionary and row.has("id") and row.has("key") and row.has("amount") and row.has("number") and row.has("name") and row.has("shift") and row.has("source") and int(row["amount"])>0:
				receipts.append(row.duplicate(true))
				serial=maxi(serial,int(row["id"]))
	while receipts.size()>40:
		receipts.pop_front()
