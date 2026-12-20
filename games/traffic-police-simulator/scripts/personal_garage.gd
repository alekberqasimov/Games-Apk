extends RefCounted
# An inventory of game vehicles; only the selected car has a live scene body.
const CityCar=preload("res://scripts/patrol_vehicle.gd")
const LIMIT := 20
const MODELS := {
	"hatch":{"name":"Норвел S","kind":"Городской хэтчбек","plate":"NOR","price":120,"sale":72,"style":0,"paint":Color("#47728c"),"speed":19.5,"accel":3.95,"brake":12.0,"steer":5.3,"grip":1.0,"wear":0.75},
	"sedan":{"name":"Кедр T","kind":"Туринг-седан","plate":"KED","price":250,"sale":150,"style":2,"paint":Color("#658665"),"speed":24.5,"accel":4.85,"brake":13.0,"steer":4.9,"grip":1.0,"wear":0.89},
	"utility":{"name":"Арвель X","kind":"Тяжёлый кроссовер","plate":"ARV","price":360,"sale":216,"style":1,"paint":Color("#be773a"),"speed":21.0,"accel":3.6,"brake":13.6,"steer":4.2,"grip":1.13,"wear":1.19},
	"sport":{"name":"Велтар R","kind":"Спортивное купе","plate":"VEL","price":520,"sale":312,"style":0,"paint":Color("#b23e54"),"speed":30.0,"accel":6.25,"brake":15.2,"steer":6.1,"grip":1.02,"wear":1.35},
	"eco":{"name":"Север E","kind":"Экономичный универсал","plate":"SEV","price":440,"sale":264,"style":2,"paint":Color("#598c96"),"speed":22.0,"accel":4.5,"brake":13.25,"steer":5.0,"grip":1.04,"wear":0.54},
}
const PARTS := {
	"brakes":{"name":"Тормоза","price":65},
	"tyres":{"name":"Шины","price":80},
	"power":{"name":"Тяга","price":110},
}
var records: Dictionary={}
var active:=""
var next_id:=1
var busy:=false
var used_market_taken:=false
var used_receipt: Dictionary={}

func ids() -> Array:
	return records.keys()

func car(id: String="") -> Dictionary:
	return records.get(active if id.is_empty() else id,{})

func model(id: String="") -> Dictionary:
	return MODELS[String(car(id).get("model","hatch"))]

func pattern() -> String:
	return String(car().get("model","hatch"))

func licence(id: String="") -> String:
	var actual:=active if id.is_empty() else id
	return "PRIVATE" if actual=="personal" else "%s %03d"%[model(actual).plate,int(actual.trim_prefix("car"))]

func wet_grip(raw: float) -> float:
	var tires: Dictionary=car().get("parts",{})
	return minf(1.22,raw*float(model().grip)*(1.13 if tires.has("tyres") else 1.0))

func consumption() -> float:
	return float(model().wear)

func stats(id: String="") -> Dictionary:
	var base: Dictionary=model(id)
	var parts: Dictionary=car(id).get("parts",{})
	return {"speed":float(base.speed)+(2.0 if parts.has("power") else 0.0),
		"accel":float(base.accel)+(0.82 if parts.has("power") else 0.0),
		"brake":float(base.brake)+(2.5 if parts.has("brakes") else 0.0),
		"steer":float(base.steer)+(0.40 if parts.has("tyres") else 0.0)}

func owns_id(id: String) -> bool:
	return records.has(id)

func saved() -> Dictionary:
	return {"schema":1,"active":active,"next":next_id,"cars":records.duplicate(true),"used_market_taken":used_market_taken,"used_receipt":used_receipt.duplicate()}

func clean_parts(value: Variant) -> Dictionary:
	var ret: Dictionary={}
	if value is Dictionary:
		for key in PARTS:
			if value.get(key,false)==true: ret[key]=true
	return ret

func restore(g, desk, data: Dictionary) -> void:
	records.clear()
	active=""
	next_id=1
	used_market_taken=false
	used_receipt.clear()
	var payload: Variant=data.get("private_garage",null)
	if payload is Dictionary and int(payload.get("schema",0))==1:
		used_market_taken=payload.get("used_market_taken",false)==true
		var saved_receipt: Variant=payload.get("used_receipt",{})
		if used_market_taken and saved_receipt is Dictionary and saved_receipt.get("offer")=="market-kedr-01" and MODELS.has(saved_receipt.get("model")) and saved_receipt.get("price") is int and saved_receipt.get("fuel") is float and saved_receipt.get("id") is String:
			used_receipt=saved_receipt.duplicate()
		var raw: Variant=payload.get("cars",{})
		if raw is Dictionary:
			for key in raw:
				if records.size()>=LIMIT: break
				if key is not String: continue
				var number:=String(key).trim_prefix("car")
				if key!="personal" and (not key.begins_with("car") or not number.is_valid_int() or int(number)<1 or int(number)>100000000 or key!="car"+str(int(number))): continue
				var row: Variant=raw[key]
				if row is not Dictionary or not MODELS.has(row.get("model")): continue
				var pose:=saved_pose(g,desk,row.get("park"),row.get("yaw",PI))
				records[key]={"model":row.model,"park":pose.point,"yaw":pose.yaw,"parts":clean_parts(row.get("parts",{}))}
				if key!="personal": next_id=maxi(next_id,int(number)+1)
		next_id=maxi(next_id,clampi(int(payload.get("next",1)),1,100000001))
		var picked: Variant=payload.get("active","")
		if picked is String and records.has(picked): active=picked
	elif data.get("personal",false)==true:
		# Non-destructive one-time migration. The classic fuel key stays the same.
		var pose:=saved_pose(g,desk,data.get("park"),data.get("yaw",PI))
		var old_upgrades: Variant=data.get("personal_upgrades",{})
		if old_upgrades is Dictionary and old_upgrades.is_empty():
			var shared: Variant=data.get("upgrades",{})
			if shared is Dictionary: old_upgrades=shared.get("personal",{})
		records["personal"]={"model":"hatch","park":pose.point,"yaw":pose.yaw,"parts":clean_parts(old_upgrades)}
		active="personal"

func saved_pose(g,desk,point: Variant,yaw: Variant) -> Dictionary:
	if point is Vector3 and (yaw is float or yaw is int) and is_finite(float(yaw)):
		var angle:=float(yaw)
		if desk.curb_valid(g,point,angle) or desk.public_park_save(g,point,angle) or g.parking.fits_private_pose(point,angle):
			return {"point":point,"yaw":angle}
	return {"point":desk.PERSONAL_BAY,"yaw":PI}

func update_park(p: Vector3,angle: float) -> void:
	if records.has(active):
		records[active].park=p
		records[active].yaw=angle

func describe(id: String) -> String:
	var row:=model(id)
	return "%s · %s"%[row.name,licence(id)]

func part_description(id: String) -> String:
	var owned: Dictionary=car(id).get("parts",{})
	var labels: Array[String]=[]
	for part in PARTS:
		if owned.has(part): labels.append(String(PARTS[part].name))
	return ", ".join(labels) if not labels.is_empty() else "Заводская комплектация"

func dressing(g,body: Node3D,id: String="") -> void:
	var art=g.art
	var dark: Material=art.material(Color("#263643"),.80)
	var silver: Material=art.material(Color("#b6cad1"),.50)
	match pattern() if id.is_empty() else String(car(id).get("model","hatch")):
		"utility":
			for x in [-.37,.37]:
				art.cube(body,Vector3(x,1.80,.51),Vector3(.075,.09,1.53),dark)
			art.cube(body,Vector3(0,1.06,2.21),Vector3(.70,.40,.13),dark)
			art.cube(body,Vector3(0,.43,-2.229),Vector3(1.14,.13,.13),silver)
		"sport":
			for x in [-.48,.48]:
				art.cube(body,Vector3(x,1.03,1.97),Vector3(.075,.28,.10),dark)
			art.cube(body,Vector3(0,1.16,1.98),Vector3(1.62,.10,.25),dark)
			art.cube(body,Vector3(0,.89,-1.58),Vector3(.18,.022,.65),silver)
		"eco":
			for x in [-.36,.36]:
				art.cube(body,Vector3(x,1.585,.36),Vector3(.067,.082,1.20),silver)
			art.cube(body,Vector3(0,.72,2.21),Vector3(.70,.075,.06),silver)
		"sedan":
			art.cube(body,Vector3(0,.50,2.238),Vector3(1.28,.046,.042),silver)

func reason(g,desk,action: String,id: String) -> String:
	if not g.profession_select.visible or not g.profession_select.shop or not desk.at(g,"shop") or not desk.can_shop(g) or g.fuel_stops.foot_recovery:
		return "Подойдите к стойке мастерской пешком, завершив текущие выезды."
	if action in ["buy","quick_buy"]:
		if not MODELS.has(id) or records.size()>=LIMIT or next_id>100000000: return "Нет места в личном гараже."
		if action=="quick_buy" and not records.is_empty(): return "Первый автомобиль уже куплен."
		if g.career.balance<int(MODELS[id].price): return "Недостаточно игровых денег."
		return ""
	if not records.has(id): return "Автомобиль больше не принадлежит вам."
	if PARTS.has(action):
		if car(id).parts.has(action): return "Уже установлено на эту машину."
		if g.career.balance<int(PARTS[action].price): return "Недостаточно игровых денег."
	elif action=="select" and active==id: return "Уже выведен в город."
	elif action=="deliver" and active==id and g.parking.fits_private_pose(car(id).park,car(id).yaw):
		return "Эта машина уже ждёт на площадке выдачи."
	elif action not in ["sell","select","deliver"]: return "Неизвестное действие."
	return ""

func pose_free(g,desk,p: Vector3,yaw: float,ignore_display: bool,avoid_player: bool,ignore_offer: Node3D=null) -> bool:
	if avoid_player and g.officer.position.distance_squared_to(p)<2.8*2.8: return false
	var bodies: Array[Node3D]=[]
	bodies.assign(g.drive_obstacles)
	bodies.append_array(g.parked_bodies)
	bodies.append(g.patrol_car)
	if ignore_display: bodies.erase(desk.personal_stand)
	if is_instance_valid(ignore_offer): bodies.erase(ignore_offer)
	var people: Array[Node3D]=[]
	people.assign(g.population.bodies)
	people.append_array(g.moving_contacts)
	# Probe the civilian footprint even if the selected police asset is a bike.
	var proxy:=CityCar.new()
	proxy.city_space=g.city_space
	var free:=proxy.move_clear(p,yaw,bodies,people,false)
	proxy.free()
	return free

func free_delivery(g,desk) -> Vector3:
	for point in g.parking.PRIVATE_BAYS:
		if pose_free(g,desk,point,PI,true,true): return point
	return Vector3.INF

func purchase_text(g,action: String,id: String) -> String:
	match action:
		"buy": return "Подтвердить покупку · %d AZN"%int(MODELS[id].price)
		"sell": return "Подтвердить продажу · +%d AZN"%int(model(id).sale)
		"deliver": return "Подтвердить доставку · %d AZN"%(0 if g.parking.fits_private_pose(car(id).park,car(id).yaw) else 12)
		_: return "Установить за %d AZN"%int(PARTS[action].price)

func apply(g,desk,action: String,id: String,confirmed:=false) -> bool:
	if busy or (action!="quick_buy" and action!="select" and not confirmed): return false
	var why: String=g.private_market.quote_reason(id,true,true) if action=="buy_used" else reason(g,desk,action,id)
	if not why.is_empty():
		g.notice=why
		return false
	if action=="select" and not pose_free(g,desk,car(id).park,car(id).yaw,true,true):
		g.notice="Сохранённая парковка занята. Выберите выдачу у мастерской."
		return false
	var destination:=Vector3.INF
	var delivery_fee:=0
	if action=="deliver":
		destination=free_delivery(g,desk)
		if not destination.is_finite():
			g.notice="Выдача занята. Баланс и парковка не изменились."
			return false
		delivery_fee=0 if g.parking.fits_private_pose(car(id).park,car(id).yaw) else 12
		if g.career.balance<delivery_fee:
			g.notice="Недостаточно средств на доставку."
			return false
	busy=true
	var old:=saved()
	var cash: int=g.career.balance
	var ledger: Array[Dictionary]=g.career.wallet_history.duplicate(true)
	var totals: Dictionary=g.career.service_stats.duplicate()
	var tanks: Dictionary=g.fuel_stops.levels.duplicate()
	var supplies: Dictionary=g.fuel_stops.cans.duplicate()
	var notice: String=""
	match action:
		"buy_used":
			var buy=g.private_market
			var fresh:="car"+str(next_id)
			if not g.career.spend(buy.PRICE,"Частная покупка · "+String(MODELS[buy.MODEL].name)):
				busy=false
				return false
			next_id+=1
			records[fresh]={"model":buy.MODEL,"park":buy.slot(),"yaw":g.parking.yaw("market"),"parts":{}}
			active=fresh
			g.fuel_stops.set_level(buy.FUEL,fresh)
			used_market_taken=true
			used_receipt={"offer":buy.OFFER,"id":fresh,"model":buy.MODEL,"price":buy.PRICE,"fuel":buy.FUEL}
			notice="Оплачено %d игровых AZN. %s добавлен в гараж; ключи у вас."%[buy.PRICE,describe(fresh)]
		"buy","quick_buy":
			var fresh:="car"+str(next_id)
			next_id+=1
			var cost:=int(MODELS[id].price)
			records[fresh]={"model":id,"park":desk.PERSONAL_BAY,"yaw":PI,"parts":{}}
			g.career.spend(cost,"Покупка · "+describe(fresh))
			if active.is_empty() and pose_free(g,desk,desk.PERSONAL_BAY,PI,true,true): active=fresh
			notice="Куплен "+describe(fresh)+". Автомобиль добавлен в гараж."
		"select":
			active=id
			notice="Выбран "+describe(id)+". Смотрите его парковку на карте."
		"deliver":
			active=id
			update_park(destination,PI)
			if delivery_fee>0: g.career.spend(delivery_fee,"Доставка к Маяку · "+describe(id))
			notice="Машина ждёт на размеченной выдаче у мастерской."
		"sell":
			var received:=int(model(id).sale)
			var text:=describe(id)
			g.career.balance+=received
			g.career.service_stats["income"]=int(g.career.service_stats["income"])+received
			g.career.record_wallet("income",received,"Продажа · "+text)
			records.erase(id)
			if active==id: active=""
			g.fuel_stops.levels.erase(id)
			g.fuel_stops.cans.erase(id)
			notice="Продано: %s · +%d AZN. Другие машины остались в гараже."%[text,received]
		_:
			var part: Dictionary=PARTS[action]
			car(id).parts[action]=true
			g.career.spend(int(part.price),"Детали · "+describe(id)+" · "+String(part.name))
			notice="Деталь установлена только на "+describe(id)+"."
	desk.read_active_car()
	var saved_result: Error=g.save_profile()
	if saved_result!=OK:
		restore(g,desk,{"private_garage":old})
		g.career.balance=cash
		g.career.wallet_history=ledger
		g.career.service_stats=totals
		g.fuel_stops.levels=tanks
		g.fuel_stops.cans=supplies
		desk.read_active_car()
		g.notice="Не удалось сохранить операцию. Деньги, машины и детали не изменились."
		busy=false
		return false
	if action=="buy_used": g.private_market.sync_offer()
	desk.sync_park()
	g.notice=notice
	busy=false
	return true
