extends RefCounted
# One reusable suspect actor and one active street case at a time. No per-NPC
# physics bodies, navigation meshes, timers, or allocations in the hot path.
const CityVenues = preload("res://scripts/city_venues.gd")
const KINDS := ["Карманная кража","Драка","Кража из магазина","Вандализм","Розыск","Кража со склада"]
var venues: CityVenues
var suspect: Node3D
var marker: Label3D
var state := "idle"
var site_id := -1
var serial := 0
var caught := 0
var escaped := 0
var elapsed := 0.0
var cooldown := 8.0
var movement_acc := 0.0
var backup_near := false
var containment_time := 0.0
var last_site := -1

func setup(root: Node3D,art,city: CityVenues) -> void:
	venues=city
	suspect=Node3D.new()
	suspect.name="StreetCrimeSuspect"
	root.add_child(suspect)
	var coat: Material=art.material(Color("#76523c"),0.88)
	var skin: Material=art.material(Color("#c0997d"),0.9)
	var dark: Material=art.material(Color("#303b43"),0.95)
	var parts: Array[MeshInstance3D]=[
		art.oval(suspect,Vector3(0,1.12,0),Vector3(0.49,0.66,0.35),coat),
		art.oval(suspect,Vector3(0,1.66,0),Vector3(0.26,0.28,0.26),skin),
		art.oval(suspect,Vector3(-0.18,0.48,0),Vector3(0.20,0.54,0.22),dark),
		art.oval(suspect,Vector3(0.18,0.48,0),Vector3(0.20,0.54,0.22),dark)
	]
	for part in parts:
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end=75.0
		part.visibility_range_end_margin=7.0
	marker=Label3D.new()
	marker.text="ПОДОЗРЕВАЕМЫЙ"
	marker.font_size=42
	marker.pixel_size=0.008
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate=Color("#ffbc80")
	marker.position=Vector3(0,2.5,0)
	marker.visibility_range_end=55.0
	suspect.add_child(marker)
	suspect.visible=false

func active() -> bool:
	return state!="idle"

func position() -> Vector3:
	return suspect.position if is_instance_valid(suspect) else Vector3.ZERO

func description() -> String:
	if not active():
		return "Нет пеших происшествий"
	return "%s · %s"%[KINDS[site_id],String(CityVenues.SITES[site_id]["name"])]

func start_case(officer_pos: Vector3,hour: float=12.0) -> bool:
	if active() or not is_instance_valid(suspect):
		return false
	var best:=INF
	var choice:=-1
	for i in range(CityVenues.SITES.size()):
		var dist:=officer_pos.distance_squared_to(venues.site_position(i))
		if hour>=22.0 or hour<6.0:
			if i in [1,4,5]:
				dist*=0.55
		elif i in [0,2,3]:
			dist*=0.75
		if i==last_site:
			dist+=2500.0
		if dist<best:
			best=dist
			choice=i
	if choice<0:
		return false
	site_id=choice
	last_site=choice
	serial+=1
	elapsed=0.0
	movement_acc=0.0
	suspect.position=venues.site_position(choice)
	suspect.visible=true
	state="reported"
	return true

func tick(dt: float,officer_pos: Vector3,can_walk: Callable,may_start: bool,hour: float=12.0) -> String:
	if not active():
		if not may_start:
			return ""
		cooldown=maxf(0.0,cooldown-dt)
		if cooldown==0.0 and start_case(officer_pos,hour):
			return "Рация: "+description()+". Найдите подозреваемого."
		return ""
	elapsed+=dt
	if state=="contained":
		if elapsed>150.0:
			escaped+=1
			reset_case()
			return "Наряд завершил удержание. Случай закрыт."
		return ""
	if elapsed>150.0:
		escaped+=1
		reset_case()
		return "Подозреваемый скрылся. Розыск продолжается."
	var distance:=suspect.position.distance_to(officer_pos)
	if state=="reported":
		if distance<24.0:
			state="fleeing"
			return "Подозреваемый убегает! Преследуйте пешком."
		return ""
	if state=="fleeing" and backup_near:
		containment_time+=dt
		if containment_time>=3.0:
			state="contained"
			marker.text="УДЕРЖИВАЕТСЯ НАРЯДОМ"
			return "Рация: подозреваемый удерживается. Подойдите для задержания."
	else:
		containment_time=0.0
	if state!="fleeing" or distance>80.0:
		return ""
	# Deterministic 10 Hz AI budget, without physics bodies or scene creation.
	movement_acc+=dt
	if movement_acc<0.1:
		return ""
	var step_time:=minf(movement_acc,0.2)
	movement_acc=0.0
	var away:=suspect.position-officer_pos
	away.y=0.0
	if away.length_squared()<0.01:
		away=Vector3(1,0,0)
	away=away.normalized()
	var sideways:=Vector3(-away.z,0,away.x)
	var directions: Array[Vector3]=[away,(away+sideways*0.8).normalized(),(away-sideways*0.8).normalized(),sideways,-sideways]
	for direction in directions:
		var next:=suspect.position+direction*(1.7 if backup_near else 3.4)*step_time
		if bool(can_walk.call(next)):
			suspect.position=next
			suspect.rotation.y=atan2(-direction.x,-direction.z)
			break
	return ""

func can_detain(officer_pos: Vector3,driving: bool) -> bool:
	return active() and not driving and suspect.position.distance_to(officer_pos)<=3.5

func detain(officer_pos: Vector3,driving: bool) -> int:
	if not can_detain(officer_pos,driving):
		return -1
	var key:=50000+serial
	caught+=1
	reset_case()
	return key

func serialize() -> Dictionary:
	return {"serial":serial,"caught":caught,"escaped":escaped,"last_site":last_site}

func restore(data: Dictionary) -> void:
	serial=maxi(0,int(data.get("serial",0)))
	caught=maxi(0,int(data.get("caught",0)))
	escaped=maxi(0,int(data.get("escaped",0)))
	last_site=clampi(int(data.get("last_site",-1)),-1,CityVenues.SITES.size()-1)
	reset_case()

func reset_case() -> void:
	state="idle"
	containment_time=0.0
	backup_near=false
	if is_instance_valid(marker):
		marker.text="ПОДОЗРЕВАЕМЫЙ"
	site_id=-1
	cooldown=15.0
	movement_acc=0.0
	if is_instance_valid(suspect):
		suspect.visible=false
