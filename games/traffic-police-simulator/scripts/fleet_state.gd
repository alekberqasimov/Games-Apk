extends RefCounted
# Fictional departmental vehicles; no real money or paid purchases.
const CareerState = preload("res://scripts/career_state.gd")
const VEHICLES := [
	{"name":"Патрульный SUV","style":1,"rank":0,"speed":23.0,"accel":4.2,"plate":"PATROL 01"},
	{"name":"Патрульный седан","style":0,"rank":3,"speed":25.0,"accel":4.5,"plate":"PATROL 02"},
	{"name":"Перехватчик","style":2,"rank":6,"speed":27.0,"accel":4.8,"plate":"PATROL 03"},
	{"name":"Дежурный кроссовер","style":1,"rank":4,"speed":24.0,"accel":4.7,"plate":"PATROL 04","paint":"#bccfdf"},
	{"name":"Спецседан","style":0,"rank":8,"speed":28.0,"accel":5.1,"plate":"PATROL 05","paint":"#aabac8"},
	{"name":"Командирский SUV","style":1,"rank":11,"speed":29.0,"accel":5.3,"plate":"PATROL 06","paint":"#d7d2c6"},
	{"name":"Мотопатруль ДПС","style":3,"rank":4,"speed":24.0,"accel":5.4,"plate":"MOTO 07","paint":"#e8f0f5"}
]
const UPGRADES := [
	{"name":"Двигатель +","price":180},
	{"name":"Тормоза +","price":120},
	{"name":"Шины +","price":160},
	{"name":"Рулевое управление +","price":140}
]
var selected := 0
var engine := false
var brakes := false
var tires := false
var steering_upgrade := false

func unlocked(index: int,rank: int) -> bool:
	return index>=0 and index<VEHICLES.size() and rank>=int(VEHICLES[index]["rank"])

func choose(index: int,rank: int) -> bool:
	if not unlocked(index,rank):
		return false
	selected=index
	return true

func owns(index: int) -> bool:
	return (index==0 and engine) or (index==1 and brakes) or (index==2 and tires) or (index==3 and steering_upgrade)

func purchase(index: int,career: CareerState) -> bool:
	if index<0 or index>=UPGRADES.size() or owns(index):
		return false
	var price: int=UPGRADES[index]["price"]
	if not career.spend(price,String(UPGRADES[index]["name"])):
		return false
	match index:
		0: engine=true
		1: brakes=true
		2: tires=true
		3: steering_upgrade=true
	return true

func speed() -> float:
	return float(VEHICLES[selected]["speed"])

func acceleration() -> float:
	return float(VEHICLES[selected]["accel"])+(0.8 if engine else 0.0)

func braking() -> float:
	return 14.0 if brakes else 12.0

func grip(base: float) -> float:
	return minf(1.0,base+(0.08 if tires else 0.0))

func steering_response() -> float:
	return 6.5 if steering_upgrade else 5.0

func serialize() -> Dictionary:
	return {"selected":selected,"engine":engine,"brakes":brakes,"tires":tires,"steering_upgrade":steering_upgrade}

func restore(data: Dictionary,rank: int) -> void:
	selected=0
	choose(int(data.get("selected",0)),rank)
	engine=bool(data.get("engine",false))
	brakes=bool(data.get("brakes",false))
	tires=bool(data.get("tires",false))
	steering_upgrade=bool(data.get("steering_upgrade",false))
