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
	{"name":"Универсальная смена","cases":2,"calls":1,"mistakes":1,"bonus":75},
	{"name":"Дорожный контроль","cases":4,"calls":0,"mistakes":1,"bonus":80},
	{"name":"Оперативное реагирование","cases":0,"calls":2,"mistakes":1,"bonus":105},
	{"name":"Безопасное преследование","cases":1,"calls":0,"chases":1,"mistakes":1,"bonus":110},
	{"name":"Разгрузка перекрёстка","cases":0,"calls":0,"traffic":1,"mistakes":1,"bonus":100},
	{"name":"Контроль движения и документов","cases":2,"calls":0,"traffic":1,"mistakes":1,"bonus":120},
	{"name":"Служба реагирования","cases":1,"calls":1,"mistakes":0,"bonus":100},
	{"name":"Перехват и помощь","cases":0,"calls":1,"chases":1,"mistakes":1,"bonus":130}
]
const SPECIALTIES := [
	{"name":"Общий патруль","rank":0,"rep":0,"allowance":0},
	{"name":"Инспектор движения","rank":2,"rep":60,"allowance":20},
	{"name":"Группа реагирования","rank":3,"rep":65,"allowance":30},
	{"name":"Перехват","rank":6,"rep":75,"allowance":45}
]
const AWARDS := [
	{"id":"correct20","name":"За грамотную службу","stat":"cases","target":20,"bonus":120},
	{"id":"calls10","name":"За помощь городу","stat":"calls","target":10,"bonus":150},
	{"id":"chases5","name":"За безопасный перехват","stat":"chases","target":5,"bonus":160},
	{"id":"clean5","name":"За безупречную службу","stat":"clean","target":5,"bonus":180},
	{"id":"objectives5","name":"Отличник службы","stat":"objectives","target":5,"bonus":200},
	{"id":"shifts10","name":"За выслугу смен","stat":"shifts","target":10,"bonus":250}
]
const DUTY_ROTATIONS := [[0,1,2,6],[3,6,7],[4,8],[5,9]]
# DispatchMission catalogue indices. The quick radio remains separate from ordinary calls.
const SPECIALTY_CALLS := [[],[6,0,5],[3,4,2],[]]
const SPECIALTY_RATES := [0,14,18,22]
const SPECIALTY_LIMIT := 3
const SPECIALTY_WORK := ["Общая рация","Дорожный выезд","Оперативный выезд","Найти нарушение"]
const SPECIALTY_DETAIL := [
	"Все обычные вызовы и проверки доступны.",
	"Дорожные работы, ДТП и подтверждённая разгрузка затора.",
	"Помощь водителю, медицинский вызов и задымление.",
	"Радар находит зафиксированное нарушение; премия за завершённый перехват."
]
var review_enabled := false
var last_review_shift := 0
var traffic_jobs := 0
var specialty := 0
var shift_specialty := 0
var shift_allowance := 0
var specialty_premium_enabled := false # never changes terms of an imported active shift
var specialty_cursor := 0
var specialty_claims: Dictionary={}
var service_stats: Dictionary={"cases":0,"calls":0,"chases":0,"mistakes":0,"clean":0,"objectives":0,"shifts":0,"income":0,"expenses":0}
var earned_awards: Array[String]=[]
const WALLET_HISTORY_LIMIT := 24
var objective_kind := 0
var wallet_history: Array[Dictionary]=[]
var xp := 0
var reputation := 60
# Bounded to the current shift; survives save/reload to prevent repeat awards.
var reputation_claims: Dictionary={}
var rank_index := 0
var balance := 0
var shift_number := 1
var shifts_completed := 0
var active := true
var player_on_duty := true # runtime profession gate; chosen role persists separately
var elapsed := 0.0
var shift_salary := 80
var shift_pay_rank := 0
var correct_cases := 0
var calls_done := 0
var chases_done := 0
var mistakes := 0
var pending_rewards := 0
var statements: Array[Dictionary]=[]

func due() -> bool:
	return active and player_on_duty and elapsed>=SHIFT_SECONDS

func can_accept() -> bool:
	return active and player_on_duty and not due()

func rank_name() -> String:
	return String(RANKS[rank_index]["name"])

func next_rank_text() -> String:
	if rank_index>=RANKS.size()-1: return "Максимальное звание"
	var row: Dictionary=RANKS[rank_index+1]
	return "%s · %d/%d XP · репутация %d/%d · автоматически"%[row.name,xp,row.xp,reputation,row.rep]

func next_rank_short() -> String:
	if rank_index>=RANKS.size()-1: return "максимальное звание"
	var r: Dictionary=RANKS[rank_index+1]
	return "%d/%d XP · реп. %d/%d → %s"%[xp,r.xp,reputation,r.rep, r.name]

func promote() -> void:
	# Unconditionally recompute from authoritative thresholds; never demote earned ranks.
	while rank_index<RANKS.size()-1:
		var row: Dictionary=RANKS[rank_index+1]
		if xp<int(row["xp"]) or reputation<int(row["rep"]): break
		rank_index+=1

func end_early() -> void:
	# No settlement, salary, award claim or increment of completed shifts.
	active=false
	pending_rewards=0

func claim_reputation(person_key: int,reason: String,points: int) -> int:
	if not active or not player_on_duty or person_key<0 or reason.is_empty() or points<=0:
		return 0
	var claim: String="%d:%s"%[person_key,reason]
	if reputation_claims.has(claim):
		return 0
	reputation_claims[claim]=true
	return points

func register_event(kind: String,value: int=0,rep_points: int=1) -> void:
	if not active or not player_on_duty:
		return
	match kind:
		"case_correct":
			correct_cases+=1
			service_stats["cases"]=int(service_stats["cases"])+1
			xp+=maxi(0,value)
			reputation=mini(100,reputation+maxi(0,rep_points))
		"dispatch_complete":
			calls_done+=1
			service_stats["calls"]=int(service_stats["calls"])+1
			pending_rewards+=maxi(0,value)
			xp+=25
			reputation=mini(100,reputation+2)
		"pursuit_complete":
			chases_done+=1
			service_stats["chases"]=int(service_stats["chases"])+1
			xp+=12
			reputation=mini(100,reputation+1)
		"traffic_clear":
			traffic_jobs+=1
			xp+=20
			reputation=mini(100,reputation+2)
		"debt_collected","station_delivery":
			reputation=mini(100,reputation+maxi(0,rep_points))
		"case_wrong":
			mistakes+=1
			service_stats["mistakes"]=int(service_stats["mistakes"])+1
			reputation=maxi(0,reputation-5)
		"dispatch_wrong","pursuit_lost","dispatch_failed":
			mistakes+=1
			service_stats["mistakes"]=int(service_stats["mistakes"])+1
			reputation=maxi(0,reputation-3)
		"collision":
			mistakes+=1
			service_stats["mistakes"]=int(service_stats["mistakes"])+1
			reputation=maxi(0,reputation-2)
	promote()

func quality_bonus() -> int:
	var base:=maxi(0,mini(60,correct_cases*4+calls_done*8+chases_done*4)-mistakes*6)
	return base+floori(float(base)*float(shift_pay_rank)*0.06)

func objective_bonus() -> int:
	if objective_kind<0 or objective_kind>=OBJECTIVES.size():
		return 0
	var task: Dictionary=OBJECTIVES[objective_kind]
	if correct_cases>=int(task["cases"]) and calls_done>=int(task["calls"]) and chases_done>=int(task.get("chases",0)) and traffic_jobs>=int(task.get("traffic",0)) and mistakes<=int(task["mistakes"]):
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
	if int(task.get("chases",0))>0:
		parts.append("Погони %d/%d"%[mini(chases_done,int(task["chases"])),int(task["chases"])])
	if int(task.get("traffic",0))>0:
		parts.append("Регулировки %d/%d"%[traffic_jobs,int(task["traffic"])])
	parts.append("Ошибки %d/%d"%[mistakes,task["mistakes"]])
	parts.append("Премия +%d AZN%s"%[task["bonus"]," ✓" if objective_bonus()>0 else ""])
	return " · ".join(parts)

func specialty_calls() -> Array[int]:
	var playlist: Array=SPECIALTY_CALLS[shift_specialty]
	var ordered: Array[int]=[]
	if playlist.is_empty(): return ordered
	for offset in range(playlist.size()):
		ordered.append(int(playlist[posmod(specialty_cursor+offset,playlist.size())]))
	return ordered

func specialty_offered(kind: int) -> void:
	var playlist: Array=SPECIALTY_CALLS[shift_specialty]
	var index: int=playlist.find(kind)
	if index>=0: specialty_cursor=posmod(index+1,playlist.size())

func award_specialty(task: String,id: int,dispatch_kind: int=-1) -> int:
	if not player_on_duty or not active or not specialty_premium_enabled or id<0 or specialty_claims.size()>=SPECIALTY_LIMIT:
		return 0
	var qualifies: bool=(task=="dispatch" and SPECIALTY_CALLS[shift_specialty].has(dispatch_kind)) or (task=="junction" and shift_specialty==1) or (task=="pursuit" and shift_specialty==3)
	if not qualifies: return 0
	var claim: String="%s:%d"%[task,id]
	if specialty_claims.has(claim): return 0
	specialty_claims[claim]=true
	return int(SPECIALTY_RATES[shift_specialty])

func specialty_premium() -> int:
	return specialty_claims.size()*int(SPECIALTY_RATES[shift_specialty]) if specialty_premium_enabled else 0

func specialty_progress_text() -> String:
	if shift_specialty==0: return ""
	if not specialty_premium_enabled: return "Новая профильная премия действует со следующей смены."
	return "Профильная премия при расчёте: %d/%d · +%d AZN"%[specialty_claims.size(),SPECIALTY_LIMIT,specialty_premium()]

func record_wallet(kind: String,amount: int,description: String) -> void:
	wallet_history.append({"shift":shift_number,"kind":kind,"amount":amount,"description":description,"balance":balance})
	while wallet_history.size()>WALLET_HISTORY_LIMIT:
		wallet_history.pop_front()

func spend(amount: int,description: String) -> bool:
	if amount<=0 or balance<amount or description.is_empty():
		return false
	balance-=amount
	service_stats["expenses"]=int(service_stats["expenses"])+amount
	record_wallet("expense",-amount,description)
	return true

func specialty_available(index: int) -> bool:
	if index<0 or index>=SPECIALTIES.size():
		return false
	var spec: Dictionary=SPECIALTIES[index]
	return rank_index>=int(spec["rank"]) and reputation>=int(spec["rep"])

func choose_specialty(index: int) -> bool:
	if active:
		return false
	return plan_specialty(index)

# Planning changes only the next shift, never the current assignment or pay.
func plan_specialty(index: int) -> bool:
	if not specialty_available(index):
		return false
	specialty=index
	return true

func settlement_stats(early:=false) -> Dictionary:
	var next: Dictionary=service_stats.duplicate()
	if active:
		if not early: next["shifts"]=int(next["shifts"])+1
		if mistakes==0 and correct_cases+calls_done+chases_done+traffic_jobs>=2:
			next["clean"]=int(next["clean"])+1
		if objective_bonus()>0:
			next["objectives"]=int(next["objectives"])+1
	return next

func pending_awards(early:=false) -> Array[String]:
	var ids: Array[String]=[]
	if not active:
		return ids
	var progress:=settlement_stats(early)
	for award in AWARDS:
		var id:=String(award["id"])
		if not earned_awards.has(id) and int(progress.get(award["stat"],0))>=int(award["target"]):
			ids.append(id)
	return ids

func award_value(ids: Array[String]) -> int:
	var total:=0
	for award in AWARDS:
		if ids.has(String(award["id"])):
			total+=int(award["bonus"])
	return total

func projected_pay() -> int:
	return shift_salary+quality_bonus()+pending_rewards+objective_bonus()+shift_allowance+specialty_premium()+award_value(pending_awards())

func tick(dt: float) -> void:
	if active and player_on_duty:
		elapsed=minf(SHIFT_SECONDS,elapsed+maxf(0.0,dt))

func settle(no_open_cases: bool,early:=false) -> Dictionary:
	if not active or not player_on_duty or (not due() and not early) or not no_open_cases:
		return {}
	var quality:=quality_bonus()
	var objective:=objective_bonus()
	var medals:=pending_awards(early)
	var medal_bonus:=award_value(medals)
	var profile_pay:=specialty_premium()
	var salary:=0 if early else shift_salary
	var allowance:=0 if early else shift_allowance
	var amount:=salary+quality+pending_rewards+objective+allowance+profile_pay+medal_bonus
	var row: Dictionary={"shift":shift_number,"salary":salary,"quality":quality,"rewards":pending_rewards,"objective":objective,"objective_kind":objective_kind,"allowance":allowance,"early":early,"specialty":shift_specialty,"specialty_premium":profile_pay,"specialty_jobs":specialty_claims.size(),"medal_bonus":medal_bonus,"medals":medals.duplicate(),"total":amount,"cases":correct_cases,"calls":calls_done,"chases":chases_done,"mistakes":mistakes,"traffic":traffic_jobs}
	service_stats=settlement_stats(early)
	service_stats["income"]=int(service_stats["income"])+amount
	earned_awards.append_array(medals)
	balance+=amount
	if amount>0: record_wallet("income",amount,"Расчёт смены")
	if not early: shifts_completed+=1
	active=false
	statements.append(row)
	if statements.size()>12:
		statements.pop_front()
	return row

func start_shift() -> bool:
	if active or not player_on_duty:
		return false
	shift_number+=1
	reputation_claims.clear()
	if not specialty_available(specialty):
		specialty=0
	shift_specialty=specialty
	shift_allowance=int(SPECIALTIES[shift_specialty]["allowance"])
	specialty_premium_enabled=true
	specialty_cursor=0
	specialty_claims.clear()
	objective_kind=posmod(shift_number-1,3) if shift_specialty==0 else 2+shift_specialty
	if review_enabled:
		var rotation: Array=DUTY_ROTATIONS[shift_specialty]
		objective_kind=int(rotation[posmod(shift_number-1,rotation.size())])
	traffic_jobs=0
	active=true
	elapsed=0.0
	shift_pay_rank=rank_index
	shift_salary=int(RANKS[rank_index]["salary"])
	correct_cases=0
	calls_done=0
	chases_done=0
	mistakes=0
	pending_rewards=0
	return true

func serialize() -> Dictionary:
	return {"review_enabled":review_enabled,"last_review_shift":last_review_shift,"traffic_jobs":traffic_jobs,"rank_schema":3,"economy_schema":3,"shift_pay_rank":shift_pay_rank,"specialty":specialty,"shift_specialty":shift_specialty,"shift_allowance":shift_allowance,"specialty_premium_v":1 if specialty_premium_enabled else 0,"specialty_cursor":specialty_cursor,"specialty_claims":specialty_claims.keys(),"service_stats":service_stats.duplicate(),"earned_awards":earned_awards.duplicate(),"objective_kind":objective_kind,"wallet_history":wallet_history.duplicate(true),"xp":xp,"reputation":reputation,"reputation_claims":reputation_claims.duplicate(),"rank_index":rank_index,"balance":balance,"shift_number":shift_number,"shifts_completed":shifts_completed,"active":active,"elapsed":elapsed,"shift_salary":shift_salary,"correct_cases":correct_cases,"calls_done":calls_done,"chases_done":chases_done,"mistakes":mistakes,"pending_rewards":pending_rewards,"statements":statements.duplicate(true)}

func restore(data: Dictionary) -> void:
	review_enabled=review_enabled or bool(data.get("review_enabled",false))
	last_review_shift=maxi(0,int(data.get("last_review_shift",0)))
	traffic_jobs=maxi(0,int(data.get("traffic_jobs",0)))
	xp=maxi(0,int(data.get("xp",0)))
	reputation=clampi(int(data.get("reputation",60)),0,100)
	reputation_claims.clear()
	var claims: Variant=data.get("reputation_claims",{})
	if claims is Dictionary:
		for claim in claims:
			if claim is String and not String(claim).is_empty() and bool(claims[claim]):
				reputation_claims[String(claim)]=true
	if int(data.get("rank_schema",1))<2:
		# Grandfather already awarded career tiers without granting extra XP or cash.
		var old_map: Array[int]=[0,1,2,3,7,9]
		rank_index=old_map[clampi(int(data.get("rank_index",0)),0,5)]
	else:
		rank_index=clampi(int(data.get("rank_index",0)),0,RANKS.size()-1)
	balance=maxi(0,int(data.get("balance",0)))
	# Old saves keep their exact balance and shift terms; no invented transactions.
	objective_kind=clampi(int(data.get("objective_kind",-1)),-1,OBJECTIVES.size()-1)
	specialty=clampi(int(data.get("specialty",0)),0,SPECIALTIES.size()-1)
	shift_specialty=clampi(int(data.get("shift_specialty",0)),0,SPECIALTIES.size()-1)
	shift_allowance=clampi(int(data.get("shift_allowance",0)),0,int(SPECIALTIES[shift_specialty]["allowance"]))
	specialty_premium_enabled=int(data.get("specialty_premium_v",0))==1
	var playlist: Array=SPECIALTY_CALLS[shift_specialty]
	specialty_cursor=posmod(int(data.get("specialty_cursor",0)),playlist.size()) if not playlist.is_empty() else 0
	specialty_claims.clear()
	var tasks: Variant=data.get("specialty_claims",[])
	if specialty_premium_enabled and tasks is Array:
		for token in tasks:
			if specialty_claims.size()>=SPECIALTY_LIMIT: break
			if not token is String: continue
			var pieces: PackedStringArray=token.split(":")
			if pieces.size()!=2 or not pieces[1].is_valid_int() or int(pieces[1])<0: continue
			if (pieces[0]=="dispatch" and shift_specialty in [1,2]) or (pieces[0]=="junction" and shift_specialty==1) or (pieces[0]=="pursuit" and shift_specialty==3):
				specialty_claims[token]=true
	var stats: Variant=data.get("service_stats",{})
	for key in service_stats.keys():
		service_stats[key]=maxi(0,int(stats.get(key,0))) if stats is Dictionary else 0
	earned_awards.clear()
	var saved_awards: Variant=data.get("earned_awards",[])
	if saved_awards is Array:
		for award in AWARDS:
			if saved_awards.has(String(award["id"])):
				earned_awards.append(String(award["id"]))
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
			if (kind in ["income","taxi","medical","fire"] and amount>0) or (kind=="expense" and amount<0):
				wallet_history.append(item.duplicate(true))
		while wallet_history.size()>WALLET_HISTORY_LIMIT:
			wallet_history.pop_front()
	shift_number=maxi(0,int(data.get("shift_number",1)))
	shifts_completed=clampi(int(data.get("shifts_completed",0)),0,shift_number)
	active=bool(data.get("active",true))
	elapsed=clampf(float(data.get("elapsed",0.0)),0.0,SHIFT_SECONDS)
	shift_salary=maxi(0,int(data.get("shift_salary",80)))
	shift_pay_rank=clampi(int(data.get("shift_pay_rank",0)),0,RANKS.size()-1)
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
