extends RefCounted
const NavigationAssist=preload("res://scripts/navigation_assist.gd")
const PatrolVehicle=preload("res://scripts/patrol_vehicle.gd")
const ROLE_NAMES := {"police":"ДПС","medical":"Скорая","fire":"Пожарные"}
const TTL := 240.0
const COMMANDS := {
	"self":{"role":"police","label":"Резерв ДПС к моей позиции"},
	"case":{"role":"police","label":"Экипаж к событию"},
	"foot":{"role":"police","label":"Пешие сотрудники к моей позиции"},
	"tow":{"role":"medical","label":"Эвакуатор на место вызова"},
	"fire_help":{"role":"fire","label":"Помощь на основном очаге"}
}
var g
var history: Array[Dictionary]=[]
var nav:=NavigationAssist.new()
var car: PatrolVehicle
var helper: Node3D
var partner: Node3D
var aid_kind:=""
var towing: Node3D
var tow_obstacle: Node3D
var custody_in_transit:=false
var scene_item: Node3D
var target_marker: Node3D
var route: Dictionary={}
var phase:="idle"
var aid_role:=""
var aid_message:="Резерв свободен."
var target:=Vector3.ZERO
var clock:=0.0
var deadline:=0.0
var aid_effect:=false
var history_mode:=false
var role_line:=""
var travel:=0.0
var assistance_count:=0
var patient_transferred:=false
var police_token:=-1
var aid_home_until:=0.0

func setup(game) -> void:
	g=game
	nav.owner_key=-27
	target_marker=Node3D.new()
	target_marker.name="RadioCrewDestination"
	g.add_child(target_marker)
	car=PatrolVehicle.new()
	car.name="RadioCrewVehicle"
	g.add_child(car)
	car.city_space=g.city_space
	car.setup_visuals(g.art)
	car.visible=false
	g.parked_bodies.append(car)
	helper=Node3D.new()
	helper.name="RadioCrewOnFoot"
	g.add_child(helper)
	g.art.oval(helper,Vector3(0,1.16,0),Vector3(0.48,0.68,0.34),g.art.material(Color("#308485"),0.88))
	g.art.oval(helper,Vector3(0,1.7,0),Vector3(0.24,0.28,0.23),g.art.material(Color("#ab816a"),0.8))
	for side in [-1,1]:
		g.art.cube(helper,Vector3(side*0.115,0.46,0),Vector3(0.16,0.79,0.20),g.art.material(Color("#263746"),0.87))
	g.art.cube(helper,Vector3(0,1.14,-0.186),Vector3(0.24,0.053,0.042),g.art.material(Color("#d6eadc"),0.51,0,0.22))
	helper.hide()
	partner=helper.duplicate() as Node3D
	partner.name="RadioCrewSecondOfficer"
	g.add_child(partner)
	partner.hide()

func active() -> bool: return phase not in ["idle","failed"]
func enabled() -> bool:
	if g.indoors or g.employment.personal_driving or g.profession_select.visible: return false
	if g.profession=="police": return g.career.active and g.career.player_on_duty
	return g.profession in ["medical","fire"] and g.taxi.allowed(g)

func record(which: String,status: String,detail: String) -> void:
	if not which in ROLE_NAMES: return
	if not history.is_empty():
		var last: Dictionary=history.back()
		if last.role==which and last.status==status and last.detail==detail: return
	history.append({"role":which,"status":status,"detail":detail,"shift":g.career.shift_number})
	while history.size()>30: history.pop_front()

func saved() -> Array[Dictionary]:
	return history.duplicate(true)

func restore(values: Variant) -> void:
	history.clear()
	if values is Array:
		for item in values:
			if item is Dictionary and item.get("role") in ROLE_NAMES and item.has_all(["status","detail","shift"]): history.append(item.duplicate())
	while history.size()>30: history.pop_front()

func job_status() -> String:
	if not enabled(): return "Нет смены"
	if g.profession=="police":
		if g.social_dispatch.active(): return g.social_dispatch.text()
		if g.dispatch.active(): return "ДПС · "+g.dispatch.instructions()
		return "Последний вызов завершён" if g.dispatch_done>0 else "Патруль на смене"
	match g.taxi.phase:
		"awaiting": return "Диспетчер ожидает подтверждения"
		"pickup": return "На месте" if g.taxi.ready_at(g) else "В пути к месту вызова"
		"onboard": return "Пациент в машине · в больницу"
		"working": return "На месте · работа отделения"
		"home": return "Выезды завершены · в своё депо"
	return "Готов к выезду"

func summary() -> String:
	var role: String=g.profession
	var text: String="РАЦИЯ · "+String(ROLE_NAMES.get(role,""))
	text+="
"+job_status()+"
"+aid_message
	if history_mode:
		var lines: Array[String]=[]
		for i in range(history.size()-1,-1,-1):
			var row: Dictionary=history[i]
			if row.role==role:
				lines.append("%s · %s"%[row.status,row.detail])
				if lines.size()==5: break
		text+="
"+("
".join(lines) if not lines.is_empty() else "Записей вашей службы пока нет.")
	return text

func accept_dispatch() -> void:
	if not enabled(): return
	if g.profession=="police":
		g.close_radio_for_action()
		if g.social_dispatch.offered():
			if g.social_dispatch.accept(): record("police","Принят","Социальный вызов")
		else:
			g.radio_request()
			if g.dispatch.active(): record("police","Принят",g.dispatch.instructions())
		return
	if g.taxi.phase!="awaiting": return
	g.taxi.phase="pickup"
	aid_effect=false
	g.taxi.sync_target(g)
	role_line=""
	record(g.profession,"Принят",g.taxi.place_name())
	g.notice="Диспетчер подтвердил выезд: "+g.taxi.place_name()
	g.close_radio_for_action()
	g.taxi.persist(g)
	g.update_hud()

func completed(which: String,place: String) -> void:
	record(which,"Выполнен",place)
	role_line=""
	aid_effect=false

func home_bay(which: String) -> Vector3:
	return g.parking.pose(which,1)

func police_scene() -> Vector3:
	if g.social_dispatch.active(): return g.social_dispatch.scene()
	if g.dispatch.active() and g.dispatch.target>=0 and g.dispatch.target<g.cars.size():
		return g.cars[g.dispatch.target].node.position
	var civic: Dictionary=g.zone_events.closest(g.officer.position)
	return civic.marker.position if not civic.is_empty() and is_instance_valid(civic.marker) else Vector3.INF

func can_request(which: String="") -> bool:
	if not enabled() or phase!="idle": return false
	if COMMANDS.has(which) and String(COMMANDS[which].role)!=g.profession: return false
	if g.profession=="police":
		match which:
			"self": return not g.indoors
			"case": return police_scene().is_finite()
			"foot": return not g.driving and not g.indoors
			_: return g.custody.active() and g.custody.stage() in ["resisting","escort"] and not g.driving
	return g.taxi.phase in ["pickup","working"] and (which!="tow" or g.taxi.phase=="pickup")

func configure_car(which: String,p: Vector3) -> void:
	var art=g.art
	if aid_kind=="tow":
		car.rebuild_shell(art,1,"TOW 03",Color("#daa449"))
		art.cube(car.chassis,Vector3(0,1.04,0.63),Vector3(1.82,0.12,2.60),art.material(Color("#677580"),0.9))
	elif which=="police":
		car.rebuild_shell(art,1,"DPS 03",Color("#edf0f2"))
	else:
		car.rebuild_shell(art,1,"MED 03" if which=="medical" else "FIRE 03",g.taxi.public_services.truck_paint(which))
		g.taxi.public_services.dress_truck(g,car.chassis,which)
	car.set_beacon_role(which)
	car.set_siren_volume(g.dash.siren_mix)
	car.position=p
	car.rotation.y=g.parking.yaw(which)
	car.speed=0.0
	car.visible=true

func choice(which: String="") -> bool:
	if not can_request(which): return false
	var role: String=g.profession
	var bay:=home_bay(role)
	var obstacles: Array[Node3D]=[]
	obstacles.assign(g.drive_obstacles)
	obstacles.append(g.patrol_car)
	obstacles.append_array(g.parked_bodies)
	obstacles.erase(car)
	var people: Array[Node3D]=[]
	people.assign(g.population.bodies)
	people.append_array(g.moving_contacts)
	if g.patrol_car.overlaps(bay,g.parking.yaw(role),g.patrol_car) or not g.patrol_car.road_clear(bay,g.parking.yaw(role)) or not g.patrol_car.move_clear(bay,g.parking.yaw(role),obstacles,people,false):
		aid_message="Не может прибыть: выезд резервной машины занят."
		record(role,"Не может прибыть","Занято резервное место")
		return false
	aid_kind=which if not which.is_empty() else {"police":"custody","medical":"medical","fire":"fire"}[role]
	var place: Vector3=g.taxi.target() if role!="police" else (g.custody_actor.position if aid_kind=="custody" else (police_scene() if aid_kind=="case" else g.officer.position))
	target=place
	custody_in_transit=false
	route=make_goal(place,false)
	if route.is_empty():
		aid_message="Не может прибыть: нет связанного маршрута."
		record(role,"Не может прибыть","Не найден безопасный подъезд")
		return false
	aid_role=role
	configure_car(role,bay)
	nav.extra_obstacles.assign(g.parked_bodies)
	nav.extra_obstacles.append(g.patrol_car)
	nav.extra_people.assign(g.moving_contacts)
	if not nav.start(g.roads,car):
		car.hide()
		aid_message="Не может прибыть: не найден выезд из гаража."
		record(role,"Не может прибыть","Маршрут не начинается у базы")
		return false
	police_token=int(g.custody.pending.get("id",-1)) if aid_kind=="custody" else -1
	travel=0
	patient_transferred=false
	phase="outbound"
	car.set_siren(aid_kind!="tow",not g.test_mode and not g.preview_mode)
	deadline=clock+TTL
	var command_name: String=COMMANDS[aid_kind].label if COMMANDS.has(aid_kind) else {"custody":"экипаж к задержанному","medical":"вторая медицинская бригада","fire":"второе пожарное отделение"}.get(aid_kind,role)
	aid_message="В пути: "+command_name
	record(role,"Принят запрос помощи",aid_message)
	record(role,"В пути","Выехал из собственного гаража")
	if role!="police" and aid_kind!="fire_help": make_scene_item(place,role)
	g.notice=aid_message
	return true

func clear_scene() -> void:
	if is_instance_valid(tow_obstacle): g.parked_bodies.erase(tow_obstacle)
	tow_obstacle=null
	if is_instance_valid(scene_item): scene_item.queue_free()
	scene_item=null

func make_scene_item(point: Vector3,which: String) -> void:
	clear_scene()
	scene_item=Node3D.new()
	var p:=point+Vector3(-1.9 if point.x<0 else 1.9,0.03,1.54)
	if not g.walkable(p): p=point+Vector3(0,0,2.7)
	scene_item.position=p
	g.add_child(scene_item)
	if aid_kind=="tow":
		var obstacle:=Node3D.new()
		obstacle.name="BrokenIncidentVehicle"
		scene_item.add_child(obstacle)
		obstacle.position=Vector3(0,0,-1.6)
		tow_obstacle=obstacle
		g.parked_bodies.append(tow_obstacle)
		var paint: Material=g.art.material(Color("#66668a"),0.79)
		g.art.cube(obstacle,Vector3(0,0.55,0),Vector3(1.84,0.51,3.70),paint)
		g.art.cube(obstacle,Vector3(0,0.93,0.32),Vector3(1.27,0.38,0.98),g.art.material(Color("#263d47"),0.65))
		g.art.cube(obstacle,Vector3(0,0.57,-1.86),Vector3(1.43,0.11,0.10),g.art.material(Color("#ffad5a"),0.68,0,0.45))
		g.taxi.label3(obstacle,"НЕИСПРАВНАЯ МАШИНА",Vector3(0,1.35,0),0.005,Color("#ffc87b")).billboard=BaseMaterial3D.BILLBOARD_ENABLED
	elif which=="medical":
		g.art.oval(scene_item,Vector3(0,0.29,0),Vector3(0.42,0.32,0.97),g.art.material(Color("#5b7280"),0.83))
		g.art.oval(scene_item,Vector3(0,0.29,0.55),Vector3(0.25,0.29,0.26),g.art.material(Color("#ab816a"),0.8))
		g.taxi.label3(scene_item,"ВТОРОЙ ПАЦИЕНТ",Vector3(0,1.38,0),0.005,Color("#89ebdf")).billboard=BaseMaterial3D.BILLBOARD_ENABLED
	else:
		var mat: Material=g.art.material(Color("#727f8c"),0.93)
		for i in range(4):
			g.art.oval(scene_item,Vector3(sin(float(i))*0.16,0.46+float(i)*0.50,0),Vector3(0.62+float(i)*0.17,0.65,0.65),mat)
		g.taxi.label3(scene_item,"ВТОРОЙ ОЧАГ",Vector3(0,2.8,0),0.005,Color("#ffc096")).billboard=BaseMaterial3D.BILLBOARD_ENABLED

func make_goal(point: Vector3,is_home: bool) -> Dictionary:
	var best:=INF
	var ret: Dictionary={}
	for edge in g.roads.edges:
		var forward: Vector3=g.roads.direction_vector(int(edge.dir))
		var right: Vector3=g.roads.right_vector(int(edge.dir))
		var s:=clampf((point-Vector3(edge.start)).dot(forward),7.0,float(edge.length)-6.0)
		var side: Vector3=Vector3(edge.start)+forward*s
		var goal_pose: Dictionary=g.roads.edge_pose(int(edge.id),s)
		var parking: Vector3=point if is_home else side+right*2.35
		parking.y=0.08
		if is_home and absf(wrapf(float(goal_pose.yaw)-g.parking.yaw(aid_role),-PI,PI))>0.45: continue
		if not g.patrol_car.road_clear(parking,float(goal_pose.yaw)): continue
		if side.distance_squared_to(point)<best:
			best=side.distance_squared_to(point)
			target_marker.position=point
			ret={"node":target_marker,"edge":int(edge.id),"s":s,"stop_position":side,"turning":false,"parking_position":parking,"parking_yaw":goal_pose.yaw}
	return ret

func priority_vehicle() -> Node3D:
	return car if phase=="outbound" and is_instance_valid(car) and car.visible and car.siren_on else null

func update(dt: float) -> void:
	clock+=dt
	if car.visible:
		car.beacon_enabled=false # emissive lenses are visible without adding another dynamic light
		car.update_lights(dt)
	if enabled() and g.profession=="police":
		var current: String=job_status()
		if current!=role_line:
			role_line=current
			if g.social_dispatch.active() or g.dispatch.active() or g.dispatch_done>0:
				record("police","Статус",current)
	if phase=="idle":
		if aid_home_until>0.0 and clock>aid_home_until:
			# Parked responder remains visible at its bay until it is far from the player.
			if car.visible and car.position.distance_squared_to(g.officer.position)>68.0*68.0:
				car.hide()
				aid_home_until=0.0
		if enabled() and g.profession in ["medical","fire"] and g.taxi.phase!="awaiting":
			var current:=job_status()
			if current!=role_line:
				role_line=current
				if g.taxi.phase in ["pickup","onboard","working"]: record(g.profession,"Статус",current)
		return
	nav.extra_obstacles.assign(g.parked_bodies)
	nav.extra_obstacles.append(g.patrol_car)
	nav.extra_people.assign(g.moving_contacts)
	if phase in ["outbound","return"]:
		var old: Vector3=car.position
		var result:=nav.tick(dt,g.clock,g.roads,car,g.cars,g.population,route,false)
		travel+=old.distance_to(car.position)
		if result=="arrived":
			car.set_siren(false)
			if phase=="return":
				finish_return()
				aid_message="Экипаж вернулся на свою базу."
				record(aid_role,"Вернулся","Припаркован на своей базе")
				phase="idle"
				aid_home_until=clock+12.0
				return
			phase="assist"
			var p:=car.position+Vector3(1.72 if car.position.x>0.0 else -1.72,0.08,0.9)
			if not g.walkable(p): p=car.position+Vector3(0,0.08,2.7)
			helper.position=p
			helper.show()
			if aid_kind=="foot":
				partner.position=p+Vector3(0,0,0.80)
				partner.show()
			car.doors.play(0)
			deadline=clock+12.0
			aid_message="На месте: сотрудник подходит к месту помощи."
			record(aid_role,"На месте","Экипаж остановился, сотрудник вышел")
		elif clock>=deadline:
			nav.stop(g.roads,car,true)
			if phase=="return":
				phase="failed"
				record(aid_role,"Не может вернуться","Проезд заблокирован; машина ждёт вне маршрута")
				aid_message="Не может вернуться: проезд заблокирован."
				deadline=clock+18.0
			else:
				record(aid_role,"Не может прибыть","Истёк срок проезда")
				aid_message="Не может прибыть: маршрут заблокирован."
				begin_return()
	elif phase=="assist":
		var goal: Vector3=scene_item.position if is_instance_valid(scene_item) else (g.custody_actor.position if aid_kind=="custody" and g.custody.active() else target)
		var proposed:=helper.position.move_toward(goal,minf(dt,0.08)*2.0)
		if g.guest_step(helper,proposed): helper.position=proposed
		step_partner(goal,dt)
		var diff:=goal-helper.position
		if diff.length_squared()>0.01: helper.rotation.y=atan2(-diff.x,-diff.z)
		if diff.length_squared()<2.9:
			do_assist()
			phase="board"
			deadline=clock+10.0
		elif clock>=deadline:
			record(aid_role,"Не может помочь","Пешеходный подход занят")
			aid_message="Не может помочь: пешеходный подход занят."
			begin_return()
	elif phase=="board":
		var door:=car.position+Vector3(1.68 if car.position.x>0.0 else -1.68,0.08,1.1)
		var step:=helper.position.move_toward(door,minf(dt,0.08)*2.1)
		if g.guest_step(helper,step): helper.position=step
		step_partner(door,dt)
		if helper.position.distance_squared_to(door)<0.95 or clock>=deadline: begin_return()
	elif phase=="failed":
		if clock>=deadline:
			deadline=clock+18.0
			if not enabled() and g.officer.position.distance_squared_to(car.position)>85.0*85.0:
				car.hide()
				phase="idle"
			else: begin_return(false)

func step_partner(goal: Vector3,dt: float) -> void:
	if not partner.visible: return
	var point:=goal+Vector3(0,0,0.73)
	var next:=partner.position.move_toward(point,minf(dt,0.08)*1.85)
	if g.guest_step(partner,next): partner.position=next

func do_assist() -> void:
	match aid_kind:
		"custody":
			if g.custody.active() and int(g.custody.pending.get("id",-1))==police_token and g.custody.stage() in ["resisting","escort"]:
				g.custody.pending.stage="backup_inbound"
				g.update_custody(0.0)
				custody_in_transit=true
				patient_transferred=true
				record(aid_role,"Помощь оказана","Задержанный передан прибывшему экипажу")
		"self","case","foot":
			patient_transferred=true
			record(aid_role,"Помощь оказана","Пешие сотрудники проверили площадку" if aid_kind=="foot" else ("Экипаж проверил район события" if aid_kind=="case" else "Экипаж обеспечил присутствие у игрока"))
			if aid_kind=="case":
				var jam: int=g.zone_events.active_jam(target)
				if jam>=0 and g.roads.nodes[jam].distance_squared_to(target)<28.0*28.0: g.zone_events.relieve(jam)
		"tow":
			if is_instance_valid(scene_item):
				var disabled:=scene_item.get_node_or_null("BrokenIncidentVehicle") as Node3D
				if is_instance_valid(disabled):
					disabled.reparent(car.chassis,false)
					disabled.position=Vector3(0,0.65,0.63)
					towing=disabled
					patient_transferred=true
					record(aid_role,"Помощь оказана","Эвакуатор погрузил неисправную машину")
		"medical":
			patient_transferred=is_instance_valid(scene_item)
			record(aid_role,"Помощь оказана","Вторая бригада приняла второго пациента")
		"fire","fire_help":
			patient_transferred=true
			aid_effect=true
			if g.taxi.phase=="working": g.taxi.work_remaining=maxf(0.0,g.taxi.work_remaining-1.7)
			record(aid_role,"Помощь оказана","Подвезены средства тушения для основного очага" if aid_kind=="fire_help" else "Второй очаг устранён прибывшим отделением")
	clear_scene()
	if patient_transferred:
		assistance_count+=1
		aid_message="Помощь оказана; экипаж готовится вернуться."
		if not g.test_mode and not g.preview_mode: g.save_profile()
	else:
		aid_message="Не может помочь: цель больше недоступна."
		record(aid_role,"Не может помочь","Цель вызова уже недоступна")

func finish_return() -> void:
	if is_instance_valid(towing):
		towing.queue_free()
		towing=null
		record(aid_role,"Машина доставлена","Эвакуированная машина возвращена на базу")
	if not custody_in_transit: return
	custody_in_transit=false
	if g.custody.active() and int(g.custody.pending.get("id",-1))==police_token and g.custody.stage()=="backup_inbound":
		var row: Dictionary=g.custody.complete("backup")
		if not row.is_empty():
			var before: int=g.career.reputation
			if bool(row.correct):
				g.career.register_event("station_delivery",0,g.career.claim_reputation(int(row.key),"station_delivery",5))
			row.delivery_rep=g.career.reputation-before
			g.update_custody(0.0)
			record(aid_role,"Доставлен","Задержанный оформлен в участке; репутация +%d"%int(row.delivery_rep))
			g.save_profile()

func begin_return(update_message:=true) -> void:
	car.set_siren(false)
	helper.hide()
	partner.hide()
	if is_instance_valid(scene_item):
		scene_item.queue_free()
		scene_item=null
	route=make_goal(home_bay(aid_role),true)
	if not route.is_empty() and nav.start(g.roads,car):
		phase="return"
		deadline=clock+TTL
		if update_message and not aid_message.begins_with("Не может"):
			aid_message="Экипаж возвращается на базу."
		record(aid_role,"Возвращается","Маршрут по городской сети")
	else:
		phase="failed"
		deadline=clock+18.0
		if update_message: aid_message="Не может вернуться: выезд заблокирован."
