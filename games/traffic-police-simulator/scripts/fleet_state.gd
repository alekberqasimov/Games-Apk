extends RefCounted
# Fictional departmental vehicles; no real money or paid purchases.
const CareerState = preload("res://scripts/career_state.gd")
const VEHICLES := [
	{"name":"Патрульный SUV","style":1,"rank":0,"speed":23.0,"accel":4.2,"plate":"PATROL 01"},
	{"name":"Патрульный седан","style":0,"rank":3,"speed":25.0,"accel":4.5,"plate":"PATROL 02"},
	{"name":"Перехватчик","style":2,"rank":6,"speed":27.0,"accel":4.8,"plate":"PATROL 03"}
]
const UPGRADES := [
	{"name":"Двигатель +","price":180},
	{"name":"Тормоза +","price":120}
]
var selected := 0
var engine := false
var brakes := false

func unlocked(index: int,rank: int) -> bool:
	return index>=0 and index<VEHICLES.size() and rank>=int(VEHICLES[index]["rank"])

func choose(index: int,rank: int) -> bool:
	if not unlocked(index,rank):
		return false
	selected=index
	return true

func owns(index: int) -> bool:
	return (index==0 and engine) or (index==1 and brakes)

func purchase(index: int,career: CareerState) -> bool:
	if index<0 or index>=UPGRADES.size() or owns(index):
		return false
	var price: int=UPGRADES[index]["price"]
	if not career.spend(price,String(UPGRADES[index]["name"])):
		return false
	if index==0:
		engine=true
	else:
		brakes=true
	return true

func speed() -> float:
	return float(VEHICLES[selected]["speed"])

func acceleration() -> float:
	return float(VEHICLES[selected]["accel"])+(0.8 if engine else 0.0)

func braking() -> float:
	return 14.0 if brakes else 12.0

func serialize() -> Dictionary:
	return {"selected":selected,"engine":engine,"brakes":brakes}

func restore(data: Dictionary,rank: int) -> void:
	selected=0
	choose(int(data.get("selected",0)),rank)
	engine=bool(data.get("engine",false))
	brakes=bool(data.get("brakes",false))
