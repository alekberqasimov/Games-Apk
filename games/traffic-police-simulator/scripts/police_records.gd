extends RefCounted
# Fictional in-game records; no real-world police data.
# Stable fictional person identity shared by driver and pedestrian records.
# Driver generations are separated from ordinary person IDs to avoid collisions.
static func citizen_profile(key: int) -> Dictionary:
	var n:=posmod(key,10000)+floori(float(key)/10000.0)*29
	var first: Array[String]=["Александр","Михаил","Даниил","Илья","Андрей","Максим","Тимур","Роман","Никита","Сергей","Артём","Виктор"]
	var last: Array[String]=["Волков","Соколов","Орлов","Миронов","Кузнецов","Лебедев","Власов","Морозов","Ковалёв","Громов","Белов","Петров","Николаев"]
	return {"key":key,"number":"TP-%06d"%key,"name":first[posmod(key,first.size())]+" "+last[posmod(key*7+3,last.size())],"age":21+posmod(key*11,48),"address":"Квартал %02d, дом %d"%[1+posmod(key,12),1+posmod(key*3,45)],"valid":posmod(n,11)!=4,"wanted":posmod(n,24) in [7,19],"suspended":posmod(n,24) in [9,21],"debt":[0,0,0,40,80,120][posmod(n*7,6)],"declines":posmod(n,13)==6 and not (posmod(n,24) in [7,19])}

static func profile(id: int, generation: int=0) -> Dictionary:
	var n:=id+generation*29
	return {"citizen_id":id+generation*10000,"owner_code":"Владелец %03d"%(100+n),"driver_code":"Водитель %03d"%(200+n),"vehicle_code":"SIM-%06d"%(100000+n),"required_category":"B" if posmod(n,5)!=0 else "C","wanted":posmod(n,24) in [7,19],"stolen":posmod(n,24) in [3,14],"suspended":posmod(n,24) in [9,21],"old_debt":[0,0,0,40,80,120][posmod(n*7,6)],"refuses_stop":posmod(n,24) in [3,7,14,19],"refused_once":false,"refusal":false,"fleeing":false,"generation":generation,"impound_until":0.0}

static func detention_required(c: Dictionary) -> bool:
	return bool(c.get("wanted",false)) or bool(c.get("stolen",false)) or bool(c.get("refusal",false))

static func tow_allowed(c: Dictionary) -> bool:
	return bool(c.get("stolen",false)) or bool(c.get("suspended",false)) or not bool(c.get("registration",true)) or not bool(c.get("license",true)) or bool(c.get("alcohol",false)) or bool(c.get("brake_fault",false)) or bool(c.get("tires_worn",false))

static func result_text(c: Dictionary) -> String:
	var person:=citizen_profile(int(c.get("citizen_id",c.get("id",0))))
	return "Личность: %s · %s\nУчётная запись: %s · %s\nВладелец: %s · Водитель: %s\nРозыск: %s · Угон: %s · Лишение прав: %s\nТекущая задолженность: %d AZN (отдельно от нового штрафа)"%[
		person["name"],person["number"],String(c.get("vehicle_code","SIM-000000")),String(c.get("required_category","B")),
		String(c.get("owner_code","—")),String(c.get("driver_code","—")),
		"активен" if c.get("wanted",false) else "нет","да" if c.get("stolen",false) else "нет",
		"да" if c.get("suspended",false) else "нет",int(c.get("old_debt",0))]
