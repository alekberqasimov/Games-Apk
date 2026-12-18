extends RefCounted
const PersonalGarage=preload("res://scripts/personal_garage.gd")
var private_garage:=PersonalGarage.new()
var parked_skin:=""
var parked_visual: Node3D
var world
const Vehicle=preload("res://scripts/patrol_vehicle.gd")
const ROLES := ["police","taxi","medical","fire"]
const SHOP := Vector3(-8.4,0.16,23.5)
const PERSONAL_BAY := Vector3(-7.76,0.08,26.5)
const VIEW_RADIUS := 5.8
const GOODS := {
	"personal":{"price":120,"name":"Личный хэтчбек","effect":"Личная машина для города. Заберите у мастерской."},
	"taxi":{"price":65,"name":"Тормоза такси","effect":"Усилие тормозов служебного такси: 12 → 15."},
	"medical":{"price":65,"name":"Комплект тяги скорой","effect":"Разгон машины скорой: 3,8 → 4,9."},
	"fire":{"price":65,"name":"Набор пожарного","effect":"Действие на месте: 4 → 2,5 секунды."}
}
const NAMES := {"none":"Без работы","police":"Полиция","taxi":"Такси","medical":"Скорая помощь","fire":"Пожарная служба"}
const PLACES := {"police":"Полицейский участок","taxi":"Таксопарк «Янтарь»","medical":"Городская больница","fire":"Пожарное депо № 2"}
const ACCENTS := {"police":Color("#8abbff"),"taxi":Color("#ffd476"),"medical":Color("#80f1e5"),"fire":Color("#ff9574"),"shop":Color("#d6adff")}
var history: Array[Dictionary]=[]
var upgrades: Dictionary={}
var own_car:=false
var personal_pos:=PERSONAL_BAY
var personal_yaw:=PI
var personal_driving:=false
var personal_stand: Node3D
var work_vehicle_pose:=Transform3D.IDENTITY
var confirm_until:=-99.0

func at(g,role: String) -> bool:
	if g.driving or g.indoors: return false
	var p: Vector3=g.STATION_POINT if role=="police" else (SHOP if role=="shop" else g.taxi.base_for(role))
	return g.officer.position.distance_squared_to(p)<VIEW_RADIUS*VIEW_RADIUS

func near(g) -> String:
	for role in ROLES:
		if at(g,role): return role
	return ""

func visible_controls(g) -> bool:
	return not g.driving and not g.indoors and not g.tablet_open and not g.history_open and not g.radio_panel.visible and not g.profession_select.visible

func role_history(action: String,role: String) -> void:
	history.append({"action":action,"role":role})
	while history.size()>20: history.pop_front()

func saved(g) -> Dictionary:
	var progress: Dictionary={"police":{"xp":g.career.xp,"rep":g.career.reputation,"rank":g.career.rank_index}}
	for role in ["taxi","medical","fire"]: progress[role]=civilian_progress(g,role)
	return {"v":1,"employed":g.profession!="none","role":g.profession,"history":history.duplicate(true),"personal":own_car,
		"park":personal_pos,"yaw":personal_yaw,"upgrades":upgrades.duplicate(),"progress":progress,"private_garage":private_garage.saved()}

func restore(g,d: Dictionary) -> void:
	history.clear()
	var rows: Variant=d.get("history",[])
	if rows is Array:
		for row in rows:
			if row is Dictionary and row.get("role") in ROLES and row.get("action") in ["hired","resigned","legacy"]:
				role_history(String(row["action"]),String(row["role"]))
	upgrades={}
	var previous: Variant=d.get("upgrades",{})
	if previous is Dictionary:
		for key in ["taxi","medical","fire"]:
			if previous.get(key,false)==true: upgrades[key]=true
	private_garage.restore(g,self,d)
	read_active_car()
	personal_driving=false

func read_active_car() -> void:
	var current: Dictionary=private_garage.car()
	own_car=not current.is_empty()
	personal_pos=current.get("park",PERSONAL_BAY)
	personal_yaw=float(current.get("yaw",PI))

func personal_grip(raw: float) -> float:
	return private_garage.wet_grip(raw)

func blocked_cases(g) -> bool:
	return g.service_radio.active() or not g.no_open_cases() or not g.crew_radio_jobs.is_empty() or not g.transfers.jobs.is_empty() or g.field_support.active() or g.escort_unit_id>=0 or (g.response_id>=0 and g.response_role!="return")

func vehicle_returned(g) -> bool:
	return not g.driving and not personal_driving and not g.taxi.active() and g.parking.parked("police",g.patrol_car)

func reason(g) -> String:
	if g.driving: return "Сначала припаркуйте и сдайте служебную машину."
	if g.profession=="none": return "Вы не трудоустроены."
	if not at(g,g.profession): return "Подойдите к стойке своей базы: "+PLACES[g.profession]+"."
	if blocked_cases(g): return "Завершите открытое дело, передачу задержанного или выезд экипажа."
	if g.taxi.active(): return "Закройте выезд и сдайте машину у своей базы."
	if g.profession=="police":
		if not vehicle_returned(g): return "Припаркуйте машину целиком в размеченном месте «P · ДПС», остановитесь и выйдите."
		if g.career.active: return "Закройте полицейскую смену у стойки участка."
	return ""

func civilian_progress(g,role: String) -> Dictionary:
	var count: int=g.taxi.jobs if role=="taxi" else (g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs)
	var xp_step:=12 if role=="taxi" else (16 if role=="medical" else 19)
	return {"completed":count,"xp":count*xp_step,"rep":mini(100,55+count*2),"rank":2 if count>=20 else (1 if count>=5 else 0)}

func equipment_text(g,role: String) -> String:
	if role=="police":
		return "%s · %d XP · репутация %d/100\nСледующее: %s"%[g.career.rank_name(),g.career.xp,g.career.reputation,g.career.next_rank_text()]
	var row:=civilian_progress(g,role)
	var tier: String=["Новичок","Специалист","Ветеран"][row.rank]
	return "%s · завершено: %d · %d XP · репутация %d/100"%[tier,row.completed,row.xp,row.rep]

func can_shop(g) -> bool:
	return not blocked_cases(g) and not g.taxi.active() and (at(g,"shop") or (g.profession!="none" and at(g,g.profession)))

func offered(g,key: String) -> bool:
	if not can_shop(g): return false
	if key=="personal": return at(g,"shop") and private_garage.ids().is_empty()
	return key==g.profession

func purchase(g,key: String) -> void:
	if not g.profession_select.visible or not g.profession_select.shop or not GOODS.has(key) or not offered(g,key): return
	if key=="personal":
		private_garage.apply(g,self,"quick_buy","hatch")
		g.profession_select.refresh()
		g.update_hud()
		return
	if upgrades.get(key,false):
		g.notice="Уже куплено."
		return
	var row: Dictionary=GOODS[key]
	if not g.career.spend(row.price,row.name):
		g.notice="Недостаточно игровых денег."
		g.profession_select.refresh()
		return
	upgrades[key]=true
	g.notice="Куплено: "+String(row.name)+". "+String(row.effect)
	g.save_profile()
	g.profession_select.refresh()
	g.update_hud()

func curb_valid(g, p: Vector3, angle: float) -> bool:
	if not p.is_finite() or absf(p.y)>1.0 or not is_finite(angle): return false
	if absf(p.x)>g.RoadNetwork.MAP_BOUND-4.0 or absf(p.z)>g.RoadNetwork.Z_BOUND-4.0: return false
	for axis in g.RoadNetwork.AXES:
		var short:=absf(p.x-float(axis))
		if short>=6.65 and short<=8.2 and absf(cos(angle))>0.83:
			var clear:=true
			for cross in g.RoadNetwork.AXES:
				if absf(p.z-float(cross))<14.0: clear=false
			if clear: return true
		if absf(float(axis))<=g.RoadNetwork.Z_BOUND:
			var curb_width:=9.7 if g.RoadNetwork.wide_axis(axis) else 7.0
			var dz:=absf(p.z-float(axis))
			if dz>=curb_width-0.3 and dz<=curb_width+1.05 and absf(sin(angle))>0.83:
				var clear:=true
				for cross in g.RoadNetwork.AXES:
					if absf(p.x-float(cross))<14.0: clear=false
				if clear: return true
	return false

func public_park_save(g,p: Vector3,angle: float) -> bool:
	for zone in ["market","cinema"]:
		for slot in g.parking.CENTERS[zone]:
			if g.parking.fits_pose(p,angle,Vehicle.HALF_WIDTH,Vehicle.HALF_LENGTH,slot): return true
	return false

func near_personal(g) -> bool:
	return own_car and not personal_driving and not g.indoors and g.officer.position.distance_squared_to(personal_pos)<5.5*5.5

func drive_personal(g) -> void:
	if g.driving or g.taxi.active() or not near_personal(g) or blocked_cases(g) or not visible_controls(g): return
	if not private_garage.pose_free(g,self,personal_pos,personal_yaw,true,false):
		g.notice="Место у машины занято. Подождите, пока проезд освободится."
		g.update_hud()
		return
	work_vehicle_pose=g.patrol_car.transform
	var model: Dictionary=private_garage.model()
	g.patrol_car.rebuild_shell(g.art,int(model.style),private_garage.licence(),model.paint,false,true)
	private_garage.dressing(g,g.patrol_car.chassis)
	g.patrol_car.set_meta("fleet_index",-1)
	g.patrol_car.set_siren(false,false)
	g.patrol_car.silent_beacons=false
	g.patrol_car.speed=0.0
	g.patrol_car.position=personal_pos
	g.patrol_car.rotation.y=personal_yaw
	var stats:=private_garage.stats()
	g.patrol_car.max_forward=float(stats.speed)
	g.patrol_car.acceleration=float(stats.accel)
	g.patrol_car.brake_power=float(stats.brake)
	g.patrol_car.steering_response=float(stats.steer)
	g.patrol_car.traction=personal_grip(g.climate.grip())
	personal_driving=true
	g.career.player_on_duty=false
	g.driving=true
	g.first_person=false
	g.officer.position=personal_pos
	g.yaw=personal_yaw
	g.pitch=0.33
	g.camera_distance=8.0
	g.dash.gear="D"
	g.dash.parked=false
	sync_park()
	g.notice="Вы в личной машине. Чтобы выйти, остановитесь у обочины вне перекрёстка."
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()

func park_personal(g) -> void:
	if not personal_driving or not g.driving: return
	var c=g.patrol_car
	if absf(c.speed)>0.45 or (not curb_valid(g,c.position,c.rotation.y) and not g.parking.parked("market",c) and not g.parking.parked("cinema",c) and not g.parking.private_parked(c)):
		g.notice="Остановитесь вдоль обочины, не на перекрёстке."
		g.update_hud()
		return
	var shift:=Vector3(1.7,0.08,0).rotated(Vector3.UP,c.rotation.y)
	var access: Vector3=c.position+shift
	if not g.foot_body_clear(access,access): access=c.position-shift
	if not g.foot_body_clear(access,access):
		g.notice="Нет безопасного места для выхода."
		g.update_hud()
		return
	personal_pos=c.position
	personal_yaw=c.rotation.y
	private_garage.update_park(personal_pos,personal_yaw)
	g.cancel_navigation(true)
	g.clear_touches()
	g.driving=false
	g.first_person=false
	personal_driving=false
	c.speed=0.0
	c.transform=work_vehicle_pose
	g.career.player_on_duty=g.profession=="police"
	g.apply_fleet()
	g.officer.position=access
	sync_park()
	g.notice="Личная машина припаркована."
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()
	g.save_profile()

func sync_park() -> void:
	if not is_instance_valid(personal_stand): return
	if parked_skin!=private_garage.active:
		if is_instance_valid(parked_visual):
			personal_stand.remove_child(parked_visual)
			parked_visual.queue_free()
		parked_skin=private_garage.active
		if own_car:
			parked_visual=Node3D.new()
			personal_stand.add_child(parked_visual)
			var row:=private_garage.model()
			world.art.make_vehicle(parked_visual,row.paint,int(row.style),false,private_garage.licence())
			private_garage.dressing(world,parked_visual)
			world.art.optimize_civilian(parked_visual)
	personal_stand.position=personal_pos
	personal_stand.rotation.y=personal_yaw
	personal_stand.visible=own_car and not personal_driving

func build_shop(g) -> void:
	var art=g.art
	var wall: Material=art.material(Color("#413b5c"),0.8)
	var dark: Material=art.material(Color("#202735"),0.8)
	var lilac: Material=art.material(ACCENTS["shop"],0.52,0,0.76)
	art.cube(g,Vector3(-21,3,24),Vector3(16,6,16),wall)
	art.cube(g,Vector3(-13,1.7,24),Vector3(0.26,3.0,13.7),dark)
	art.cube(g,Vector3(-12.1,3.45,24),Vector3(1.9,.20,15.2),lilac)
	for i in range(3):
		var z:=20.0+i*4.0
		art.cube(g,Vector3(-12.80,1.8,z),Vector3(0.10,2.2,3.4),art.material(Color("#8972ae"),0.47,0,0.27))
		for strip in range(3): art.cube(g,Vector3(-12.74,1.23+strip*0.57,z),Vector3(0.046,0.082,3.3),dark)
	g.taxi.label3(g,"МАСТЕРСКАЯ  •  МАЯК",Vector3(-12.72,4.44,24.0),0.0105,ACCENTS["shop"],PI/2)

func build(g) -> void:
	world=g
	for role in ["police","taxi","medical","fire","shop"]:
		var p: Vector3=g.STATION_POINT if role=="police" else (SHOP if role=="shop" else g.taxi.base_for(role))
		var k:=Node3D.new()
		k.name="Office_"+role
		k.position=p+Vector3(1.07 if p.x>0.0 else -1.07,0,-1.8)
		g.add_child(k)
		var dark: Material=g.art.material(Color("#172735"),0.73)
		var lit: Material=g.art.material(ACCENTS[role],0.45,0,0.72)
		g.art.cube(k,Vector3(0,0.57,0),Vector3(0.32,1.05,0.44),dark)
		g.art.cube(k,Vector3(0,1.15,0),Vector3(0.23,0.33,0.58),lit)
		g.art.cube(k,Vector3(0,0.08,0),Vector3(0.66,0.10,0.72),dark)
		var label: Label3D=g.taxi.label3(k,"МАГАЗИН" if role=="shop" else "СТОЙКА РАБОТЫ",Vector3(0,1.77,0),0.005,ACCENTS[role])
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=22.0
	personal_stand=Node3D.new()
	g.add_child(personal_stand)
	g.parked_bodies.append(personal_stand)
	sync_park()
