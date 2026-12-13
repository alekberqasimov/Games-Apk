extends RefCounted
# Fictional in-game records; no real-world police data.
static func profile(id: int, generation: int=0) -> Dictionary:
	var n:=id+generation*29
	return {"owner_code":"Владелец %03d"%(100+n),"driver_code":"Водитель %03d"%(200+n),"vehicle_code":"SIM-%06d"%(100000+n),"required_category":"B" if posmod(n,5)!=0 else "C","wanted":posmod(n,24) in [7,19],"stolen":posmod(n,24) in [3,14],"suspended":posmod(n,24) in [9,21],"old_debt":[0,0,0,40,80,120][posmod(n*7,6)],"refuses_stop":posmod(n,24) in [3,7,14,19],"refused_once":false,"refusal":false,"fleeing":false,"generation":generation,"impound_until":0.0}

static func detention_required(c: Dictionary) -> bool:
	return bool(c.get("wanted",false)) or bool(c.get("stolen",false)) or bool(c.get("refusal",false))

static func tow_allowed(c: Dictionary) -> bool:
	return bool(c.get("stolen",false)) or bool(c.get("suspended",false)) or not bool(c.get("registration",true)) or not bool(c.get("license",true)) or bool(c.get("alcohol",false)) or bool(c.get("brake_fault",false)) or bool(c.get("tires_worn",false))

static func result_text(c: Dictionary) -> String:
	return "Учётная запись: %s · %s\nВладелец: %s · Водитель: %s\nРозыск: %s · Угон: %s · Лишение прав: %s\nРанее начисленная задолженность: %d AZN (справочно)"%[
		String(c.get("vehicle_code","SIM-000000")),String(c.get("required_category","B")),
		String(c.get("owner_code","—")),String(c.get("driver_code","—")),
		"активен" if c.get("wanted",false) else "нет","да" if c.get("stolen",false) else "нет",
		"да" if c.get("suspended",false) else "нет",int(c.get("old_debt",0))]
