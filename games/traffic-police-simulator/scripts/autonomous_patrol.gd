extends RefCounted
# Bounded autonomous police detection: real offenses and reused patrol slots.
const SPEED_TRIGGER_KMH := 82.0
const RECHECK_SECONDS := 75.0
const SCAN_SECONDS := 55.0

static func violation(c: Dictionary,now: float) -> String:
	if c.get("state","")!="drive" or c.has("service_role") or bool(c.get("turning",false)) or bool(c.get("fleeing",false)):
		return ""
	if int(c.get("change_to",-1))>=0 or now<float(c.get("recheck_after",0.0)):
		return ""
	if bool(c.get("wanted",false)) or bool(c.get("stolen",false)):
		return "Розыск"
	if bool(c.get("red_light",false)):
		return "Красный свет"
	if float(c.get("peak",0.0))>=SPEED_TRIGGER_KMH:
		return "Скорость"
	return ""

static func free_patrol(c: Dictionary,busy: bool,escort: bool,transfer: bool) -> bool:
	return not busy and not escort and not transfer and c.get("state","")=="drive" and not bool(c.get("turning",false)) and int(c.get("change_to",-1))<0

static func should_launch(enabled: bool,now: float,next_at: float,has_personal_case: bool,active_auto: bool) -> bool:
	return enabled and now>=next_at and not has_personal_case and not active_auto
