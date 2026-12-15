extends RefCounted
# Fictional career economy. Fines never enter the personal wallet.
const SHIFT_SECONDS := 480.0
const RANKS := [
	{"name":"Стажёр","xp":0,"rep":0,"salary":80},
	{"name":"Младший сержант","xp":100,"rep":45,"salary":100},
	{"name":"Сержант","xp":250,"rep":50,"salary":130},
	{"name":"Старший сержант","xp":450,"rep":55,"salary":160},
	{"name":"Прапорщик","xp":750,"rep":60,"salary":200},
	{"name":"Старший прапорщик","xp":1100,"rep":65,"salary":250},
	{"name":"Младший лейтенант","xp":1600,"rep":65,"salary":300},
	{"name":"Лейтенант","xp":2200,"rep":70,"salary":350},
	{"name":"Старший лейтенант","xp":3000,"rep":70,"salary":420},
	{"name":"Капитан","xp":4000,"rep":75,"salary":500},
	{"name":"Майор","xp":5500,"rep":75,"salary":650},
	{"name":"Подполковник","xp":7500,"rep":80,"salary":800},
	{"name":"Полковник","xp":10000,"rep":85,"salary":1000},
	{"name":"Генерал-майор","xp":15000,"rep":90,"salary":1500},
	{"name":"Начальник дорожной полиции","xp":25000,"rep":95,"salary":2000}
]
# Optional quality-based assignments; no quota for fines or their value.
const OBJECTIVES := [
	{"name":"Грамотный патруль","cases":4,"calls":0,"mistakes":0,"bonus":60},
	{"name":"Помощь городу","cases":0,"calls":2,"mistakes":1,"bonus":90},
	{"name":"Универсальная смена","cases":2,"calls":1,"mistakes":1,"bonus":75}
]
const WALLET_HISTORY_LIMIT := 24
var objective_kind := 0
var wallet_history: Array[Dictionary]=[]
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

func objective_bonus() -> int:
	if objective_kind<0 or objective_kind>=OBJECTIVES.size():
		return 0
	var task: Dictionary=OBJECTIVES[objective_kind]
	if correct_cases>=int(task["cases"]) and calls_done>=int(task["calls"]) and mistakes<=int(task["mistakes"]):
		return int(task["bonus"])
	return 0

func objective_text() -> String:
	if objective_kind<0:
		return "Задание появится со следующей смены"
	var task: Dictionary=OBJECTIVES[objective_kind]
	var parts: Array[String]=[String(task["name"])]
	if int(task["cases"])>0:
		parts.append("Верные решения %d/%d"%[mini(correct_cases,int(task["cases"])),task["cases"]])
	if int(task["calls"])>0:
		parts.append("Вызовы %d/%d"%[mini(calls_done,int(task["calls"])),task["calls"]])
	parts.append("Ошибки %d/%d"%[mistakes,task["mistakes"]])
	parts.append("Премия +%d AZN%s"%[task["bonus"]," ✓" if objective_bonus()>0 else ""])
	return " · ".join(parts)

func record_wallet(kind: String,amount: int,description: String) -> void:
	wallet_history.append({"shift":shift_number,"kind":kind,"amount":amount,"description":description,"balance":balance})
	while wallet_history.size()>WALLET_HISTORY_LIMIT:
		wallet_history.pop_front()

func spend(amount: int,description: String) -> bool:
	if amount<=0 or balance<amount or description.is_empty():
		return false
	balance-=amount
	record_wallet("expense",-amount,description)
	return true

func projected_pay() -> int:
	return shift_salary+quality_bonus()+pending_rewards+objective_bonus()

func tick(dt: float) -> void:
	if active:
		elapsed=minf(SHIFT_SECONDS,elapsed+maxf(0.0,dt))

func settle(no_open_cases: bool) -> Dictionary:
	if not due() or not no_open_cases:
		return {}
	var quality:=quality_bonus()
	var objective:=objective_bonus()
	var amount:=shift_salary+quality+pending_rewards+objective
	var row: Dictionary={"shift":shift_number,"salary":shift_salary,"quality":quality,"rewards":pending_rewards,"objective":objective,"objective_kind":objective_kind,"total":amount,"cases":correct_cases,"calls":calls_done,"chases":chases_done,"mistakes":mistakes}
	balance+=amount
	record_wallet("income",amount,"Расчёт смены")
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
	objective_kind=posmod(shift_number-1,OBJECTIVES.size())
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
	return {"rank_schema":2,"economy_schema":1,"objective_kind":objective_kind,"wallet_history":wallet_history.duplicate(true),"xp":xp,"reputation":reputation,"rank_index":rank_index,"balance":balance,"shift_number":shift_number,"shifts_completed":shifts_completed,"active":active,"elapsed":elapsed,"shift_salary":shift_salary,"correct_cases":correct_cases,"calls_done":calls_done,"chases_done":chases_done,"mistakes":mistakes,"pending_rewards":pending_rewards,"statements":statements.duplicate(true)}

func restore(data: Dictionary) -> void:
	xp=maxi(0,int(data.get("xp",0)))
	reputation=clampi(int(data.get("reputation",60)),0,100)
	if int(data.get("rank_schema",1))<2:
		# Grandfather already awarded career tiers without granting extra XP or cash.
		var old_map: Array[int]=[0,1,2,3,7,9]
		rank_index=old_map[clampi(int(data.get("rank_index",0)),0,5)]
	else:
		rank_index=clampi(int(data.get("rank_index",0)),0,RANKS.size()-1)
	balance=maxi(0,int(data.get("balance",0)))
	# Old saves keep their exact balance and shift terms; no invented transactions.
	objective_kind=clampi(int(data.get("objective_kind",-1)),-1,OBJECTIVES.size()-1)
	wallet_history.clear()
	var ledger: Variant=data.get("wallet_history",[])
	if ledger is Array:
		for item in ledger:
			if not (item is Dictionary):
				continue
			if not (item.has("shift") and item.has("kind") and item.has("amount") and item.has("description") and item.has("balance")):
				continue
			var kind:=String(item["kind"])
			var amount:=int(item["amount"])
			if (kind=="income" and amount>0) or (kind=="expense" and amount<0):
				wallet_history.append(item.duplicate(true))
		while wallet_history.size()>WALLET_HISTORY_LIMIT:
			wallet_history.pop_front()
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
