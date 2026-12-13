extends RefCounted
# Fictional career economy. Fines never enter the personal wallet.
const SHIFT_SECONDS := 480.0
const RANKS := [
	{"name":"Стажёр","xp":0,"rep":0,"salary":80},
	{"name":"Инспектор","xp":80,"rep":45,"salary":100},
	{"name":"Старший инспектор","xp":240,"rep":55,"salary":130},
	{"name":"Сержант","xp":500,"rep":65,"salary":160},
	{"name":"Лейтенант","xp":900,"rep":75,"salary":200},
	{"name":"Капитан","xp":1500,"rep":85,"salary":250}
]
var xp := 0
var reputation := 60
var rank_index := 0
var balance := 0
var shift_number := 1
var shifts_completed := 0
var active := true
var elapsed := 0.0
var shift_salary := 80
var correct_cases := 0
var calls_done := 0
var chases_done := 0
var mistakes := 0
var pending_rewards := 0
var statements: Array[Dictionary]=[]

func due() -> bool:
	return active and elapsed>=SHIFT_SECONDS

func can_accept() -> bool:
	return active and not due()

func rank_name() -> String:
	return String(RANKS[rank_index]["name"])

func next_rank_text() -> String:
	if rank_index>=RANKS.size()-1:
		return "Максимальное звание"
	var row: Dictionary=RANKS[rank_index+1]
	return "%s: %d XP, репутация %d/100"%[row["name"],row["xp"],row["rep"]]

func promote() -> void:
	while rank_index<RANKS.size()-1:
		var row: Dictionary=RANKS[rank_index+1]
		if xp<int(row["xp"]) or reputation<int(row["rep"]):
			break
		rank_index+=1

func register_event(kind: String,value: int=0) -> void:
	if not active:
		return
	match kind:
		"case_correct":
			correct_cases+=1
			xp+=maxi(0,value)
			reputation=mini(100,reputation+1)
		"dispatch_complete":
			calls_done+=1
			pending_rewards+=maxi(0,value)
			xp+=25
			reputation=mini(100,reputation+2)
		"pursuit_complete":
			chases_done+=1
			xp+=12
			reputation=mini(100,reputation+1)
		"case_wrong":
			mistakes+=1
			reputation=maxi(0,reputation-5)
		"dispatch_wrong","pursuit_lost","dispatch_failed":
			mistakes+=1
			reputation=maxi(0,reputation-3)
		"collision":
			mistakes+=1
			reputation=maxi(0,reputation-2)
	promote()

func quality_bonus() -> int:
	return maxi(0,mini(60,correct_cases*4+calls_done*8+chases_done*4)-mistakes*6)

func projected_pay() -> int:
	return shift_salary+quality_bonus()+pending_rewards

func tick(dt: float) -> void:
	if active:
		elapsed=minf(SHIFT_SECONDS,elapsed+maxf(0.0,dt))

func settle(no_open_cases: bool) -> Dictionary:
	if not due() or not no_open_cases:
		return {}
	var quality:=quality_bonus()
	var amount:=shift_salary+quality+pending_rewards
	var row: Dictionary={"shift":shift_number,"salary":shift_salary,"quality":quality,"rewards":pending_rewards,"total":amount,"cases":correct_cases,"calls":calls_done,"chases":chases_done,"mistakes":mistakes}
	balance+=amount
	shifts_completed+=1
	active=false
	statements.append(row)
	if statements.size()>12:
		statements.pop_front()
	return row

func start_shift() -> bool:
	if active:
		return false
	shift_number+=1
	active=true
	elapsed=0.0
	shift_salary=int(RANKS[rank_index]["salary"])
	correct_cases=0
	calls_done=0
	chases_done=0
	mistakes=0
	pending_rewards=0
	return true

func serialize() -> Dictionary:
	return {"xp":xp,"reputation":reputation,"rank_index":rank_index,"balance":balance,"shift_number":shift_number,"shifts_completed":shifts_completed,"active":active,"elapsed":elapsed,"shift_salary":shift_salary,"correct_cases":correct_cases,"calls_done":calls_done,"chases_done":chases_done,"mistakes":mistakes,"pending_rewards":pending_rewards,"statements":statements.duplicate(true)}

func restore(data: Dictionary) -> void:
	xp=maxi(0,int(data.get("xp",0)))
	reputation=clampi(int(data.get("reputation",60)),0,100)
	rank_index=clampi(int(data.get("rank_index",0)),0,RANKS.size()-1)
	balance=maxi(0,int(data.get("balance",0)))
	shift_number=maxi(1,int(data.get("shift_number",1)))
	shifts_completed=clampi(int(data.get("shifts_completed",0)),0,shift_number)
	active=bool(data.get("active",true))
	elapsed=clampf(float(data.get("elapsed",0.0)),0.0,SHIFT_SECONDS)
	shift_salary=maxi(0,int(data.get("shift_salary",80)))
	correct_cases=maxi(0,int(data.get("correct_cases",0)))
	calls_done=maxi(0,int(data.get("calls_done",0)))
	chases_done=maxi(0,int(data.get("chases_done",0)))
	mistakes=maxi(0,int(data.get("mistakes",0)))
	pending_rewards=maxi(0,int(data.get("pending_rewards",0)))
	statements.clear()
	var saved: Variant=data.get("statements",[])
	if saved is Array:
		for item in saved:
			if item is Dictionary and item.has("shift") and item.has("salary") and item.has("quality") and item.has("rewards") and item.has("total"):
				statements.append(item.duplicate(true))
		while statements.size()>12:
			statements.pop_front()
	promote()
