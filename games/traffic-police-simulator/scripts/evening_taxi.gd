extends RefCounted
# A single off-duty slot: at most one taxi, ambulance, or fire assignment.
const DEPOT := Vector3(-8.4,0.16,-23)
const CURB := Vector3(-7.6,0.08,-23)
const STOPS := [
	{"name":"Кинотеатр «Луна»","point":Vector3(-7.6,0.08,-57),"wait":Vector3(-9.0,0.17,-57)},
	{"name":"Часовая площадь","point":Vector3(-47,0.08,-77),"wait":Vector3(-47,0.17,-75.0)},
	{"name":"Паб «Причал»","point":Vector3(7.25,0.08,42),"wait":Vector3(9.0,0.17,42)},
	{"name":"Восточный вокзал","point":Vector3(210,0.08,-7.3),"wait":Vector3(210,0.17,-9.1)},
	{"name":"Стойка таксопарка","point":CURB,"wait":Vector3(-9.5,0.17,-21)}]
const START_ROUTES := [[4,1,18],[1,2,26],[2,3,38],[3,0,44],[0,4,22]]
const PublicServices=preload("res://scripts/public_services.gd")
const MEDICAL_STOPS := [0,2,1]
const FIRE_STOPS := [2,0,3,1]
const FIRE_WORK_SECONDS := 4.0
var public_services:=PublicServices.new()
var role := "taxi"
var phase := "off" # off, pickup, onboard, working (fire), home
var jobs := 0
var earned := 0
var legacy_order := -1
var medical_jobs := 0
var fire_jobs := 0
var medical_handoffs := 0
var fire_handoffs := 0
var work_remaining := FIRE_WORK_SECONDS
var vehicle_checked_out := false
var return_prompt_at := -999.0
var police_pose := Transform3D.IDENTITY
var target_node := Node3D.new()
var passenger := Node3D.new()
var beacon: MeshInstance3D
var placard: Label3D
var cached_goal: Dictionary={}
var marker_materials: Dictionary={}
var standby: Node3D
var world: Node3D

func active() -> bool: return phase!="off"
func allowed(g) -> bool: return active() and g.profession==role and vehicle_checked_out
func order() -> Array:
	if legacy_order>=0: return START_ROUTES[legacy_order]
	if jobs<START_ROUTES.size(): return START_ROUTES[jobs]
	# Deterministic rotated station pairs; no identical adjacent trip or zero-length ride.
	# Payout increments the cursor exactly once and persists it with the wallet.
	var n:=jobs-START_ROUTES.size()
	var count:=STOPS.size()
	var from:=posmod(n,count)
	@warning_ignore("integer_division")
	var delta:=1+posmod(n/count,count-1)
	var to:=posmod(from+delta,count)
	return [from,to,START_ROUTES[0 if from==4 or to==4 else (2 if from==3 or to==3 else 1)][2]]
func emergency_serial(which: String) -> int:
	return medical_jobs+medical_handoffs if which=="medical" else fire_jobs+fire_handoffs

func finish_primary_handoff(g,which: String,serial: int) -> bool:
	if not allowed(g) or role!=which or role not in ["medical","fire"] or emergency_serial(role)!=serial or phase not in ["pickup","working"]:
		return false
	if role=="medical": medical_handoffs+=1
	else: fire_handoffs+=1
	phase="awaiting"
	work_remaining=FIRE_WORK_SECONDS
	g.notice="Резерв завершил переданный вызов. Следующий выезд ждёт в рации."
	sync_target(g)
	return true

func stop_index() -> int:
	if role=="medical": return MEDICAL_STOPS[posmod(emergency_serial(role),MEDICAL_STOPS.size())]
	if role=="fire": return FIRE_STOPS[posmod(emergency_serial(role),FIRE_STOPS.size())]
	return int(order()[0 if phase=="pickup" else 1])
func base_for(which: String) -> Vector3:
	return DEPOT if which=="taxi" else public_services.base(which)
func curb_for(which: String) -> Vector3:
	return CURB if which=="taxi" else public_services.curb(which)
func base_name() -> String:
	return "Таксопарк «Янтарь»" if role=="taxi" else public_services.name_for(role)
func destination_is_base() -> bool:
	return phase in ["off","home","awaiting"] or (role=="medical" and phase=="onboard")
func target() -> Vector3:
	if phase=="home" and is_instance_valid(world): return world.parking.pose(role)
	return curb_for(role) if destination_is_base() else STOPS[stop_index()]["point"]
func place_name() -> String:
	return base_name() if destination_is_base() else String(STOPS[stop_index()]["name"])
func saved() -> Dictionary:
	return {"v":2,"jobs":jobs,"earned":earned,"phase":phase,"role":role,"medical":medical_jobs,"fire":fire_jobs,"medical_handoffs":medical_handoffs,"fire_handoffs":fire_handoffs,"legacy_order":legacy_order}

func restore(d: Dictionary, on_police_duty: bool) -> void:
	jobs=clampi(int(d.get("jobs",0)),0,1000000000000)
	earned=clampi(int(d.get("earned",0)),0,100000000000000)
	medical_jobs=clampi(int(d.get("medical",0)),0,1000000000000)
	fire_jobs=clampi(int(d.get("fire",0)),0,1000000000000)
	medical_handoffs=clampi(int(d.get("medical_handoffs",0)),0,1000000000000-medical_jobs)
	fire_handoffs=clampi(int(d.get("fire_handoffs",0)),0,1000000000000-fire_jobs)
	var saved_role:=String(d.get("role","taxi"))
	role=saved_role if saved_role in ["taxi","medical","fire"] else "taxi"
	var p:=String(d.get("phase","off"))
	if p=="working" and role=="fire": p="pickup" # restart the timed exercise, never the reward
	if not p in ["awaiting","pickup","onboard","home"] or (p=="onboard" and role=="fire"): p="off"
	phase="off" if on_police_duty else p
	legacy_order=-1
	if role=="taxi" and phase in ["pickup","onboard"]:
		if int(d.get("v",1))==1: legacy_order=posmod(jobs,START_ROUTES.size())
		else: legacy_order=clampi(int(d.get("legacy_order",-1)),-1,START_ROUTES.size()-1)
	vehicle_checked_out=false
	work_remaining=FIRE_WORK_SECONDS

func label3(root: Node3D, text_value: String, pos: Vector3, sz: float, color: Color, angle:=0.0) -> Label3D:
	var n:=Label3D.new()
	n.text=text_value
	n.font_size=64
	n.pixel_size=sz
	n.outline_size=4
	n.double_sided=false
	n.position=pos
	n.rotation.y=angle
	n.modulate=color
	n.visibility_range_end=80.0
	n.visibility_range_end_margin=8
	root.add_child(n)
	return n

func building(g, z: float, kind: int) -> void:
	# Three coherent low-detail facades on the city block facing east across x=0.
	# Static boxes are created directly under the world so CityArt batches them.
	var art=g.art
	var x:=-21.0
	var height: float=[5.8,9.0,6.8][kind]
	var wall: Material=art.material([Color("#244953"),Color("#57465b"),Color("#365667")][kind],0.81)
	var warm: Material=art.material(Color("#ffd58d"),0.60,0.0,0.65)
	var cool: Material=art.material(Color("#62cabd"),0.54,0.0,0.5)
	var dark: Material=art.material(Color("#203143"),0.70)
	art.cube(g,Vector3(x,height*0.5,z),Vector3(16,height,16),wall)
	art.cube(g,Vector3(x,height+0.12,z),Vector3(16.35,0.24,16.35),dark)
	art.cube(g,Vector3(-12.65,2.94,z),Vector3(1.9,0.32,16.5),dark)
	art.cube(g,Vector3(-11.66,3.0,z),Vector3(0.13,0.16,16.4),warm if kind!=1 else cool)
	for col in range(5):
		var zz:=z-5.9+col*2.94
		art.cube(g,Vector3(-12.95,1.55,zz),Vector3(0.12,2.15,2.4),dark)
		art.cube(g,Vector3(-12.85,1.55,zz),Vector3(0.11,1.75,2.0),cool if col%3==0 else warm)
		if kind==1:
			art.cube(g,Vector3(-12.92,6.9,zz),Vector3(0.18,1.7,1.45),warm if col%2==0 else dark)
	var title: String=["ТАКСОПАРК  •  ЯНТАРЬ","КИНО  •  ЛУНА","НОЧНОЙ РЫНОК"][kind]
	label3(g,title,Vector3(-12.82,4.2,z),0.012,Color("#fff1c9"),PI/2)
	# Illuminated fin and marquee portholes; no new real-time light sources.
	art.cube(g,Vector3(-12.3,height*0.5,z-7.2),Vector3(0.45,height+0.8,0.40),cool)
	for k in range(6):
		art.cube(g,Vector3(-11.80,2.74,z-6.0+2.4*k),Vector3(0.16,0.12,0.3),warm)
	if kind==1:
		# Raised moon emblem on the cinema front; two inexpensive emissive discs.
		art.oval(g,Vector3(-12.78,7.1,z+5.0),Vector3(0.22,2.1,2.1),warm)
		art.oval(g,Vector3(-12.59,7.45,z+5.43),Vector3(0.16,1.85,1.85),wall)
	elif kind==2:
		for k in range(7):
			var awning: Node3D=art.cube(g,Vector3(-12.1,2.48,z-6.0+k*2.0),Vector3(1.8,0.14,1.9),cool if k%2==0 else wall)
			awning.rotation.z=-0.15
	if kind==0:
		for col in range(5):
			for row in range(2):
				art.cube(g,Vector3(-12.84,3.37+row*0.19,z-5.9+col*0.38+row*0.19),Vector3(0.13,0.19,0.19),warm)

func build(g) -> void:
	world=g
	target_node.name="TaxiCurb"
	g.add_child(target_node)
	var art=g.art
	var mesh:=TorusMesh.new()
	mesh.inner_radius=1.04
	mesh.outer_radius=1.22
	mesh.rings=20
	mesh.ring_segments=6
	marker_materials={
		"taxi":art.material(Color("#ffd474"),0.60,0.0,0.7),
		"medical":art.material(public_services.CYAN,0.60,0.0,0.7),
		"fire":art.material(public_services.CORAL,0.60,0.0,0.7)
	}
	beacon=art.mesh_node(target_node,mesh,Vector3(0,0.14,0),marker_materials["taxi"])
	placard=label3(target_node,"",Vector3(0,2.7,0),0.006,Color("#fff1ce"))
	placard.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	placard.double_sided=true
	target_node.visible=false
	g.add_child(passenger)
	var coat: Material=art.material(Color("#a64554"),0.86)
	var jeans: Material=art.material(Color("#36465b"),0.80)
	for side in [-1,1]:
		art.cube(passenger,Vector3(0.10*side,0.46,0),Vector3(0.14,0.85,0.18),jeans)
		art.cube(passenger,Vector3(0.245*side,1.05,0),Vector3(0.11,0.58,0.15),coat)
	art.oval(passenger,Vector3(0,1.16,0),Vector3(0.47,0.67,0.32),coat)
	art.oval(passenger,Vector3(0,1.65,0),Vector3(0.25,0.30,0.24),art.material(Color("#b77e64")))
	passenger.visible=false

func refresh_live(g) -> void:
	if not active(): return
	if g.profession!=role:
		# Defensive fence: a stale callback or mixed-version profile cannot earn on police duty.
		if vehicle_checked_out:
			detach(g)
			g.update_hud()
		else:
			phase="off"
			sync_target(g)
		return
	if not vehicle_checked_out and near_role(g)==role:
		var spawn:=free_curb(g)
		if spawn.is_finite():
			sync_car(g,spawn)
			g.notice="Заказ сохранён. Машина снова у базы."

func tick(g, dt: float) -> void:
	refresh_live(g)
	if not allowed(g) or role!="fire": return
	if phase=="working" and not g.service_radio.handoff_live(role) and not g.tablet_open and not g.history_open and not g.dash.settings and ready_at(g):
		work_remaining=maxf(0.0,work_remaining-dt)
	update_fire_smoke(g)

func update_fire_smoke(g) -> void:
	if role=="fire" and public_services.smoke.visible:
		var base:=0.28+0.72*work_remaining/FIRE_WORK_SECONDS if phase=="working" else 1.0
		public_services.smoke.scale=Vector3.ONE*base*g.service_radio.reserve.primary_visual_factor()

func sync_target(g) -> void:
	target_node.position=target()
	target_node.visible=allowed(g) and phase!="awaiting"
	placard.text=place_name()
	beacon.material_override=marker_materials[role]
	passenger.visible=allowed(g) and phase=="pickup" and role!="fire" and not (g.service_radio.handoff_live(role) and is_instance_valid(g.service_radio.reserve.board))
	if passenger.visible: passenger.position=STOPS[stop_index()]["wait"]
	cached_goal={}
	public_services.sync(g,self)
	update_fire_smoke(g)
	if allowed(g) and phase!="awaiting" and not g.service_radio.handoff_live(role):
		var best:=INF
		for e in g.roads.edges:
			var dir: Vector3=g.roads.direction_vector(int(e["dir"]))
			var s:=clampf((target()-Vector3(e["start"])).dot(dir),5.0,float(e["length"])-5.0)
			var pp: Vector3=e["start"]+dir*s
			if phase=="home" and Vector3(e["start"]).x*target().x<0.0: continue
			if pp.distance_squared_to(target())<best:
				best=pp.distance_squared_to(target())
				cached_goal={"node":target_node,"turning":false,"edge":int(e["id"]),"s":s,"stop_position":pp}
		if phase=="home" and not cached_goal.is_empty():
			cached_goal["parking_position"]=target()
			cached_goal["parking_yaw"]=g.parking.yaw(role)

func build_stand(g) -> void:
	standby=Node3D.new()
	standby.position=g.parking.pose("taxi")
	standby.rotation.y=PI
	g.add_child(standby)
	g.art.make_vehicle(standby,Color("#e9a741"),0,false,"TX 017")
	g.art.cube(standby,Vector3(0,1.68,0.11),Vector3(0.78,0.25,0.36),g.art.material(Color("#ffd777"),0.45,0,0.55))
	g.art.optimize_civilian(standby)
	g.parked_bodies.append(standby)

func free_curb(g) -> Vector3:
	var stand: Node3D=standby if role=="taxi" else public_services.stands[role]
	return g.parking.find_free(role,stand)

func sync_car(g, spawn: Vector3) -> void:
	if g.profession!=role or not active() or vehicle_checked_out: return
	police_pose=g.patrol_car.transform
	var c=g.patrol_car
	c.speed=0.0
	c.steering=0.0
	c.set_siren(false,false)
	c.silent_beacons=false
	if role=="taxi":
		c.rebuild_shell(g.art,0,"TX 017",Color("#e9a741"),true)
	else:
		c.rebuild_shell(g.art,1,public_services.plates(role),public_services.truck_paint(role))
		public_services.dress_truck(g,c.chassis,role)
	c.set_beacon_role(role)
	g.ProfessionArt.coachwork(g,c,role)
	c.set_meta("fleet_index",-1)
	c.position=spawn
	c.rotation.y=PI if spawn.x<0.0 else 0.0
	c.max_forward=21.0 if role=="taxi" else 19.0
	c.acceleration=4.2 if role=="taxi" else (4.9 if role=="medical" and g.employment.upgrades.get("medical",false) else 3.8)
	c.brake_power=15.0 if role=="taxi" and g.employment.upgrades.get("taxi",false) else 12.0
	c.steering_response=5.0
	c.set_inside(false)
	g.driving=true
	g.first_person=false
	g.officer.position=spawn
	g.yaw=c.rotation.y
	g.pitch=0.33
	g.camera_distance=8.0
	g.dash.gear="D"
	g.dash.parked=false
	g.selected=-1
	vehicle_checked_out=true
	standby.visible=role!="taxi"
	sync_target(g)
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()

func near_role(g) -> String:
	for which in ["taxi","medical","fire"]:
		if g.officer.position.distance_squared_to(base_for(which))<6.25*6.25: return which
	return ""

func can_begin(g, which: String) -> bool:
	return not active() and g.profession==which and which!="police" and not g.profession_select.visible and not g.driving and not g.indoors and not g.tablet_open and not g.history_open and not g.radio_panel.visible and near_role(g)==which and not which.is_empty() and g.no_open_cases() and g.crew_radio_jobs.is_empty() and g.transfers.jobs.is_empty() and not g.field_support.active() and g.escort_unit_id<0

func start(g, which: String) -> void:
	if not can_begin(g,which): return
	role=which
	legacy_order=-1
	var spawn:=free_curb(g)
	if not spawn.is_finite():
		g.notice="Выезд с парковки занят. Подождите немного."
		g.update_hud()
		return
	# Decline stale offers without creating or modifying a police incident.
	if g.dispatch.phase=="offered": g.cancel_dispatch()
	phase="pickup" if role=="taxi" else "awaiting"
	return_prompt_at=-999.0
	work_remaining=FIRE_WORK_SECONDS
	if role=="taxi" and g.climate.hour()>=6.0 and g.climate.hour()<20.0:
		g.climate.elapsed=g.WorldClimate.DAY_SECONDS*20.0/24.0
		g.apply_climate()
	g.notice=begin_text()
	sync_car(g,spawn)
	persist(g)

func begin_text() -> String:
	return {
		"taxi":"Такси: заберите пассажира у жёлтой метки. Заказы идут, пока вы не вернёте машину.",
		"medical":"Скорая: найдите пациента у метки, затем доставьте в больницу.",
		"fire":"Пожарные: у метки задымление. Остановитесь и нажмите «Начать работу»."
	}[role]

func action_text() -> String:
	if phase=="home": return "Сдать такси" if role=="taxi" else "Сдать машину"
	if role=="taxi": return "Посадить пассажира" if phase=="pickup" else "Высадить пассажира"
	if role=="medical": return "Забрать пациента" if phase=="pickup" else "Передать пациента"
	if phase=="pickup": return "Начать работу"
	return "Завершить выезд" if work_remaining<=0 else "Работа · %d с"%ceili(work_remaining)

func progress_text() -> String:
	if phase=="home": return "Возврат на базу"
	if role=="taxi": return "Тариф %d AZN · Поездок %d"%[int(order()[2]),jobs]
	if role=="medical": return "Доставлено пациентов: %d"%medical_jobs if phase=="onboard" else "Пациент ждёт · выезд %d"%(medical_jobs+1)
	return "Задымление · выезд %d"%(fire_jobs+1) if phase=="pickup" else "Оставайтесь у метки до конца работы"

func resume(g) -> void:
	if g.profession!=role:
		phase="off"
		return
	if active() and not vehicle_checked_out:
		g.officer.position=base_for(role)
		refresh_live(g)
		if not vehicle_checked_out:
			g.notice="Выезд занят. Заказ сохранён, машина появится, когда проезд освободится."

func cancel_waiting(g) -> void:
	if g.profession!=role or not active() or vehicle_checked_out or near_role(g)!=role: return
	phase="off"
	sync_target(g)
	g.notice="Выезд отменён. Завершённые заказы сохранены."
	persist(g)
	g.update_hud()

func persist(g) -> void:
	if not g.test_mode and not g.preview_mode: g.save_profile()

func ready_at(g) -> bool:
	# Same roadside, stopped, not merely the opposite side of the carriageway.
	var p: Vector3=g.patrol_car.position
	var dest:=target()
	if phase=="home": return allowed(g) and g.driving and not g.navigation.active and g.parking.parked(role,g.patrol_car)
	return allowed(g) and g.driving and not g.navigation.active and absf(g.patrol_car.speed)<0.48 and absf(p.y-dest.y)<1.0 and p.distance_to(dest)<5.9

func action_available(g) -> bool:
	return not g.service_radio.handoff_live(role) and phase!="awaiting" and ready_at(g) and not g.tablet_open and not g.history_open and not g.dash.settings and (phase!="working" or work_remaining<=0.0)

func service(g) -> void:
	if not action_available(g): return
	if phase=="home":
		finish(g)
		return
	if phase=="pickup":
		if role=="fire":
			phase="working"
			work_remaining=2.5 if g.employment.upgrades.get("fire",false) else FIRE_WORK_SECONDS
			if g.service_radio.aid_effect or g.service_radio.reserve.fire_aided(): work_remaining=maxf(0.8,work_remaining-1.7)
			g.notice="Работа на месте. Оставайтесь у метки."
		else:
			phase="onboard"
			g.patrol_car.doors.play(3)
			g.notice="Пассажир сел. Пункт назначения отмечен на карте." if role=="taxi" else "Пациент в машине. Следуйте в больницу."
	elif phase=="onboard" and role=="taxi":
		var fare:=int(order()[2])
		jobs+=1
		legacy_order=-1
		earned+=fare
		g.career.balance+=fare
		g.career.record_wallet("taxi",fare,"Поездка в такси")
		g.patrol_car.doors.play(3)
		phase="pickup"
		g.notice="Поездка завершена: +%d AZN. Следующий заказ уже на карте."%fare
	elif phase=="onboard" and role=="medical":
		g.service_radio.completed("medical",place_name())
		medical_jobs+=1
		g.career.balance+=26
		g.career.record_wallet("medical",26,"Доставка пациента")
		g.patrol_car.doors.play(3)
		phase="awaiting"
		g.notice="Пациент передан: +26 AZN. Следующий вызов ждёт в рации."
	elif phase=="working" and role=="fire":
		g.service_radio.completed("fire",place_name())
		fire_jobs+=1
		g.career.balance+=32
		g.career.record_wallet("fire",32,"Пожарный выезд")
		phase="awaiting"
		g.notice="Задымление устранено: +32 AZN. Следующий вызов ждёт в рации."
	sync_target(g)
	persist(g)
	g.update_hud()

func request_home(g) -> void:
	if not allowed(g) or phase=="home": return
	if g.service_radio.handoff_live(role):
		g.notice="Этот выезд уже у резерва. Статус в рации; смену можно завершить отдельно."
		g.update_hud()
		return
	if phase=="onboard":
		var since: float=g.clock-return_prompt_at
		if since<0.25 or since>5.0:
			return_prompt_at=g.clock
			g.notice="Повторите «В парк», чтобы отменить перевозку без оплаты."
			g.update_hud()
			return
	g.cancel_navigation(true)
	phase="home"
	return_prompt_at=-999.0
	sync_target(g)
	g.notice="Вернитесь к метке базы, поставьте машину целиком в размеченное место и сдайте её."
	persist(g)
	g.update_hud()

func finish(g) -> void:
	if phase!="home" or not action_available(g): return
	if g.service_radio.active():
		g.notice="Дождитесь, пока вспомогательный экипаж закончит выезд или сообщит о сбое."
		g.update_hud()
		return
	detach(g)
	g.notice="Машина сдана. Возьмите её для нового выезда или обратитесь к стойке."
	g.update_hud()
	persist(g)

func detach(g, relocate_player:=true) -> void:
	g.cancel_navigation(true)
	g.clear_touches()
	g.driving=false
	g.first_person=false
	g.patrol_car.speed=0.0
	g.patrol_car.set_siren(false,false)
	g.patrol_car.transform=police_pose
	g.patrol_car.set_inside(false)
	vehicle_checked_out=false
	phase="off"
	g.apply_fleet()
	g.patrol_car.set_beacon_role("police")
	if relocate_player:
		g.officer.position=base_for(role)
		g.yaw=PI/2 if role=="taxi" else -PI/2
	g.next_dispatch_at=g.clock+8.0
	standby.visible=true
	sync_target(g)
	g.layout_hud()
	g.update_camera(1.0)

var hour_hand: Node3D
var minute_hand: Node3D
var last_minute:=-1

func clock_square(g) -> void:
	var base:=Node3D.new()
	base.name="ClockSquareDial"
	base.position=Vector3(-47,5.2,-74.74)
	base.rotation.y=PI
	g.add_child(base)
	var dark: Material=g.art.material(Color("#17343f"),0.69)
	var lit: Material=g.art.material(Color("#ffdc9b"),0.56,0,0.85)
	var accent: Material=g.art.material(Color("#70d5cc"),0.55,0,0.55)
	g.art.oval(base,Vector3.ZERO,Vector3(3.2,3.2,0.19),dark)
	for tick in range(12):
		var a:=tick*TAU/12.0
		var mark: Node3D=g.art.cube(base,Vector3(sin(a)*1.30,cos(a)*1.30,0.11),Vector3(0.08,0.23,0.055),lit)
		mark.rotation.z=-a
	hour_hand=Node3D.new()
	minute_hand=Node3D.new()
	base.add_child(hour_hand)
	base.add_child(minute_hand)
	g.art.cube(hour_hand,Vector3(0,0.36,0.17),Vector3(0.13,0.78,0.045),lit)
	g.art.cube(minute_hand,Vector3(0,0.56,0.20),Vector3(0.084,1.20,0.045),accent)
	label3(g,"ЧАСОВАЯ ПЛОЩАДЬ",Vector3(-47,3.10,-74.68),0.0075,Color("#ffda99"),PI)
func sync_clock(hour: float) -> void:
	var m:=floori(hour*60.0)
	if m==last_minute or not is_instance_valid(hour_hand): return
	last_minute=m
	hour_hand.rotation.z=-fmod(hour,12)*TAU/12
	minute_hand.rotation.z=-float(m%60)*TAU/60
