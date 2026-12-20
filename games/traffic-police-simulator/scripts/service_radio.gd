extends RefCounted
const NavigationAssist=preload("res://scripts/navigation_assist.gd")
const PatrolVehicle=preload("res://scripts/patrol_vehicle.gd")
const ReserveScene=preload("res://scripts/service_reserve_scene.gd")
var reserve:=ReserveScene.new()
const ROLE_NAMES := {"police":"ДПС","medical":"Скорая","fire":"Пожарные"}
const TTL := 240.0
const COMMANDS := {
	"self":{"role":"police","label":"Резерв ДПС к моей позиции"},
	"case":{"role":"police","label":"Экипаж к событию"},
	"foot":{"role":"police","label":"Пешие сотрудники к моей позиции"},
	"tow":{"role":"medical","label":"Эвакуатор на место вызова"},
	"fire_help":{"role":"fire","label":"Помощь на основном очаге"},
	"handoff_police":{"role":"police","label":"Передать мой вызов ДПС"},
	"handoff_medical":{"role":"medical","label":"Передать пациента второй бригаде"},
	"handoff_fire":{"role":"fire","label":"Передать очаг другому расчёту"}
}
const HANDOFF_KIND := {"handoff_police":"case","handoff_medical":"medical","handoff_fire":"fire_help"}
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
var handoff_role:=""
var handoff_serial:=-1
var police_ticket: Dictionary={} # owned by reserve, never the current player task
var return_until:=0.0
var route_primary:=false
var case_contact:=Vector3.INF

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
	reserve.setup(g,self)

func active() -> bool: return phase not in ["idle","failed"]
func enabled() -> bool:
	if g.indoors or g.employment.personal_driving or g.profession_select.visible: return false
	if g.profession=="police": return g.career.active and g.career.player_on_duty
	return g.profession in ["medical","fire"] and g.taxi.allowed(g)

func disabled_reason() -> String:
	if g.profession not in ROLE_NAMES: return "Рация доступна ДПС, скорой и пожарным на смене."
	if g.employment.personal_driving: return "В личной машине служебная рация недоступна."
	if g.indoors: return "Выйдите на улицу, чтобы связаться с диспетчером."
	if g.profession_select.visible: return "Закройте меню работы, чтобы открыть рацию."
	if g.profession=="police": return "Начните смену в ДПС."
	return "Начните смену, взяв служебную машину на своей базе."

func dispatch_reason() -> String:
	if not enabled(): return disabled_reason()
	if g.profession!="police" and handoff_live(): return "Этот вызов уже забирает другой экипаж."
	if g.profession=="police":
		if g.traffic_job_node>=0: return "Назначен выезд к пробке. Завершите его или отмените в рации."
		if g.dispatch.active() and g.dispatch.phase!="offered": return "Текущий вызов уже принят; завершите или передайте его."
		if g.social_dispatch.active(): return "Текущий социальный вызов уже принят."
		if not g.career.can_accept(): return "Диспетчер больше не выдаёт вызов на этой смене."
		if not g.base_case_clear(): return "Сначала закончите текущую проверку или задержание."
		return ""
	if g.taxi.phase!="awaiting":
		return "Принят текущий выезд; новый появится после его завершения." if g.taxi.phase not in ["off","home"] else "Служба сейчас не принимает новый выезд."
	return ""

func handoff_live(which: String="") -> bool:
	if handoff_role.is_empty() or (not which.is_empty() and handoff_role!=which):
		return false
	if handoff_role=="police":
		return not police_ticket.is_empty() and int(police_ticket.id)==handoff_serial
	return g.taxi.allowed(g) and g.taxi.role==handoff_role and g.taxi.emergency_serial(handoff_role)==handoff_serial and g.taxi.phase in ["pickup","working"]

func drop_handoff(refresh_primary:=true) -> void:
	var was:=handoff_role
	handoff_role=""
	handoff_serial=-1
	if refresh_primary and was in ["medical","fire"] and g.taxi.allowed(g):
		g.taxi.sync_target(g)

func owns_police_target(id: int) -> bool:
	return not police_ticket.is_empty() and id>=0 and id in [int(police_ticket.target),int(police_ticket.second)]

func settle_police_ticket(status: String) -> bool:
	if not handoff_live("police"): return false
	var ticket:=police_ticket
	police_ticket={}
	g.finish_crew_ticket(ticket,status)
	record("police",status,"Выезд назначенного резерва №%03d"%int(ticket.id),"primary_police:"+str(ticket.id))
	drop_handoff(false)
	if not g.test_mode and not g.preview_mode: g.save_profile()
	return true

func fail_handoff() -> void:
	if settle_police_ticket("Экипаж не прибыл"): return
	drop_handoff()

func cancel_shift() -> void:
	if handoff_live("police"): settle_police_ticket("Передача прервана")
	# Quiet common end-of-duty cleanup: no synthetic resolution, pay or custody changes.
	if is_instance_valid(car):
		nav.stop(g.roads,car,true)
		car.set_siren(false)
		car.hide()
	if is_instance_valid(towing):
		towing.hide()
		towing.queue_free()
	towing=null
	if is_instance_valid(helper): helper.hide()
	if is_instance_valid(partner): partner.hide()
	clear_scene()
	reserve.loaded=false
	reserve.finished=false
	reserve.incident=""
	reserve.transport_until=0.0
	reserve.clear_visuals()
	drop_handoff(false)
	route={}
	phase="idle"
	aid_role=""
	aid_kind=""
	aid_message="Резерв свободен."
	role_line=""
	custody_in_transit=false
	patient_transferred=false
	police_token=-1
	aid_home_until=0.0
	return_until=0.0
	route_primary=false
	case_contact=Vector3.INF

func finish_handoff(acknowledged_serial: int=-1) -> bool:
	if not handoff_live(): return false
	if handoff_role=="police":
		if phase!="assist" or acknowledged_serial!=handoff_serial: return false
		return settle_police_ticket("Передан экипажу")
	var role:=handoff_role
	var serial:=handoff_serial
	drop_handoff(false)
	if not g.taxi.finish_primary_handoff(g,role,serial): return false
	record(role,"Передан экипажу","Основной выезд завершён резервом; без выплаты игроку","primary_"+role+":"+str(serial))
	if not g.test_mode and not g.preview_mode: g.save_profile()
	return true

func record(which: String,status: String,detail: String, incident: String="") -> void:
	if not which in ROLE_NAMES: return
	if not history.is_empty():
		var last: Dictionary=history.back()
		if last.role==which and last.status==status and last.detail==detail and last.get("incident","")==incident: return
	var row: Dictionary={"role":which,"status":status,"detail":detail,"shift":g.career.shift_number}
	if not incident.is_empty(): row.incident=incident
	history.append(row)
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

func police_call_caption() -> String:
	if g.traffic_offer_node>=0: return "Принять выезд к пробке"
	if g.social_dispatch.offered(): return "Принять социальный вызов"
	if g.dispatch.phase=="offered": return "Принять вызов"
	return "Запросить вызов"

func decline_police_offer() -> void:
	if g.profession!="police" or not enabled() or not g.radio_panel.visible: return
	if g.traffic_offer_node>=0:
		g.traffic_offer_node=-1
		g.notice="Выезд к пробке пропущен."
	elif g.social_dispatch.offered():
		g.social_dispatch.clear_call("Вызов пропущен без начисления.",false)
	elif g.dispatch.phase=="offered":
		g.finish_dispatch("declined")
	else: return
	g.close_radio_for_action()

func accept_dispatch() -> void:
	var unavailable:=dispatch_reason()
	if not unavailable.is_empty():
		g.notice=unavailable
		if g.radio_panel.visible: g.refresh_radio_panel(false)
		return
	if g.profession=="police":
		if g.traffic_offer_node>=0:
			var node: int=g.traffic_offer_node
			g.traffic_offer_node=-1
			if g.jam_is_live(node) and g.dispatch_available():
				g.traffic_job_node=node
				g.notice="Выезд принят. На перекрёстке встаньте в бирюзовый круг."
				record("police","Принят","Очередь на перекрёстке","junction:"+str(node))
				g.close_radio_for_action()
			else:
				g.notice="Обстановка изменилась. Запросите другой вызов."
				g.refresh_radio_panel(false)
			return
		if g.social_dispatch.offered():
			if g.social_dispatch.accept():
				record("police","Принят","Социальный вызов")
				g.close_radio_for_action()
			elif g.radio_panel.visible: g.refresh_radio_panel(false)
		else:
			var prior_phase: String=g.dispatch.phase
			g.radio_request()
			if g.dispatch.phase=="enroute" and prior_phase!="enroute":
				record("police","Принят",g.dispatch.instructions())
				g.close_radio_for_action()
			else:
				if g.dispatch.phase=="offered" and prior_phase!="offered":
					record("police","Предложен","Ожидает подтверждения")
				# A request is not acceptance: keep the same radio screen
				# focused for the player's explicit next tap.
				if g.radio_panel.visible: g.refresh_radio_panel(false)
		return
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

func request_reason(which: String="") -> String:
	if not enabled(): return disabled_reason()
	if which in ["self","foot"] and g.profession=="police" and g.personal_backup_pending(): return "Подкрепление к вашей позиции уже вызвано."
	if phase!="idle":
		if phase=="return": return "Экипаж на обратном маршруте."
		if phase=="failed": return "Экипаж вернуться не может: занят проезд."
		return "Экипаж уже выполняет другой запрос."
	if not which.is_empty() and not COMMANDS.has(which): return "Неизвестная команда."
	if COMMANDS.has(which) and String(COMMANDS[which].role)!=g.profession: return "Это другой канал службы."
	if HANDOFF_KIND.has(which):
		if g.profession=="police":
			if not g.dispatch.active() or g.dispatch.phase=="offered":
				return "Сначала примите дорожный вызов."
			if g.dispatch.phase=="service" or (g.response_id>=0 and g.response_role!="return"):
				return "По этому вызову уже выехала служба."
			return ""
		if g.profession=="medical" and g.taxi.phase=="onboard":
			return "Пациент уже в вашей машине. Доставьте его в больницу."
		if g.taxi.phase not in ["pickup","working"]: return "Сначала примите выезд диспетчера."
		return ""
	if g.profession=="police":
		match which:
			"self": return ""
			"case": return "" if police_scene().is_finite() else "Нет события, к которому можно направить экипаж."
			"foot": return "" if not g.driving else "Остановитесь и выйдите, чтобы принять пеших сотрудников."
			_: return "" if g.custody.active() and g.custody.stage() in ["resisting","escort"] and not g.driving else "Нужен задержанный рядом с вами вне машины."
	if g.taxi.phase not in ["pickup","working"]: return "Сначала примите выезд диспетчера."
	if which=="tow" and g.taxi.phase!="pickup": return "Эвакуатор доступен на первом этапе выезда."
	var kind:=which if not which.is_empty() else String(g.profession)
	return "" if reserve.can_take(g.profession,kind) else "По этому выезду такая помощь уже оказана."

func can_request(which: String="") -> bool:
	return request_reason(which).is_empty()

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
	var unavailable:=request_reason(which)
	if not unavailable.is_empty():
		aid_message=unavailable
		g.notice=unavailable
		return false
	var transfer:=HANDOFF_KIND.has(which)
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
	aid_kind=String(HANDOFF_KIND[which]) if transfer else (which if not which.is_empty() else String({"police":"custody","medical":"medical","fire":"fire"}[role]))
	route_primary=transfer
	case_contact=Vector3.INF
	nav.hold_entry_heading=route_primary or aid_kind in ReserveScene.EMERGENCY
	var place: Vector3=g.taxi.target() if role!="police" else (g.custody_actor.position if aid_kind=="custody" else (police_scene() if aid_kind=="case" else g.officer.position))
	target=place
	custody_in_transit=false
	route=make_goal(place,false)
	if route.is_empty():
		aid_message="Не может прибыть: нет связанного маршрута."
		record(role,"Не может прибыть","Не найден безопасный подъезд")
		return false
	aid_role=role
	return_until=0.0
	configure_car(role,bay)
	nav.extra_obstacles.assign(g.parked_bodies)
	nav.extra_obstacles.append(g.patrol_car)
	nav.extra_people.assign(g.moving_contacts)
	if not nav.start(g.roads,car):
		car.hide()
		aid_message="Не может прибыть: не найден выезд из гаража."
		record(role,"Не может прибыть","Маршрут не начинается у базы")
		return false
	if route_primary or aid_kind in ReserveScene.EMERGENCY:
		var preferred:=make_goal(place,false,true)
		if not preferred.is_empty(): route=preferred
	police_token=int(g.custody.pending.get("id",-1)) if aid_kind=="custody" else -1
	travel=0
	patient_transferred=false
	if transfer:
		handoff_role=role
		handoff_serial=g.dispatch.serial if role=="police" else g.taxi.emergency_serial(role)
		if role=="police":
			police_ticket=g.release_personal_case_to_crew()
			assert(not police_ticket.is_empty())
			record("police","Принят экипажем","Назначение по рации подтверждено; личный патруль свободен","primary_police:"+str(handoff_serial))
		else: g.cancel_navigation(false)
	reserve.begin(role,aid_kind)
	phase="outbound"
	car.set_siren(aid_kind!="tow",not g.test_mode and not g.preview_mode)
	deadline=clock+TTL
	var command_name: String=COMMANDS[which].label if transfer else (COMMANDS[aid_kind].label if COMMANDS.has(aid_kind) else {"custody":"экипаж к задержанному","medical":"вторая медицинская бригада","fire":"второе пожарное отделение"}.get(aid_kind,role))
	aid_message="В пути: "+command_name
	record(role,"Принят запрос помощи",aid_message)
	record(role,"В пути","Выехал из собственного гаража")
	if role!="police" and aid_kind!="fire_help": make_scene_item(place,role)
	if transfer and role!="police": g.taxi.sync_target(g)
	if transfer:
		aid_message=("Экипаж принял вызов №%03d. Можно взять следующий."%handoff_serial) if role=="police" else "Вызов передаётся экипажу. Вы получите статус по рации."
		if not g.test_mode and not g.preview_mode: g.save_profile()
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
		if handoff_live("medical"):
			# Reuse the actual patient's roadside point; do not spawn a second patient.
			scene_item.position=g.taxi.passenger.position
		else:
			reserve.make_board(scene_item)
			g.taxi.label3(scene_item,"ВТОРОЙ ПАЦИЕНТ",Vector3(0,1.38,0),0.005,Color("#89ebdf")).billboard=BaseMaterial3D.BILLBOARD_ENABLED
	else:
		# Separate the second site from both the player marker and primary smoke.
		var main:=reserve.fire_target()
		for dz in [-5.9,6.3,-9.2,8.8]:
			var q:=p+Vector3(0,0,float(dz))
			if g.foot_body_clear(q,q) and q.distance_squared_to(main)>25:
				scene_item.position=q
				break
		var mat: Material=g.art.material(Color("#727f8c"),0.93)
		for i in range(4):
			g.art.oval(scene_item,Vector3(sin(float(i))*0.16,0.46+float(i)*0.50,0),Vector3(0.62+float(i)*0.17,0.65,0.65),mat)
		var smoke_label: Label3D=g.taxi.label3(scene_item,"ВТОРОЙ ОЧАГ",Vector3(0,2.8,0),0.005,Color("#ffc096"))
		smoke_label.name="SecondaryFireLabel"
		smoke_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED

func make_goal(point: Vector3,is_home: bool, with_route_score:=false) -> Dictionary:
	var best:=INF
	var ret: Dictionary={}
	for edge in g.roads.edges:
		var forward: Vector3=g.roads.direction_vector(int(edge.dir))
		var right: Vector3=g.roads.right_vector(int(edge.dir))
		var primary_road: bool=route_primary and not is_home and g.profession=="police"
		var offsets: Array=[-7.5,-10.2,0.0,7.5] if primary_road else [0.0]
		for offset: float in offsets:
			var s:=clampf((point-Vector3(edge.start)).dot(forward)+offset,7.0,float(edge.length)-6.0)
			var side: Vector3=Vector3(edge.start)+forward*s
			if primary_road and (not incident_approach_clear(side) or side.distance_squared_to(point)>12.5*12.5):
				continue
			var goal_pose: Dictionary=g.roads.edge_pose(int(edge.id),s)
			var parking: Vector3=point if is_home else side+right*2.35
			parking.y=0.08
			if is_home and absf(wrapf(float(goal_pose.yaw)-g.parking.yaw(aid_role),-PI,PI))>0.45: continue
			if not g.patrol_car.road_clear(parking,float(goal_pose.yaw)): continue
			var cost:=side.distance_squared_to(point)+maxf(offset,0.0)*0.35
			if with_route_score:
				# Near-scene lanes first, then shorter legal connector path. Useful at
				# two-sided locations such as the cinema or station frontage.
				var gap:=parking.distance_to(point)
				if gap>12.5 or (is_home and side.distance_to(point)>12.7): continue
				var edge_id:=int(edge.id)
				var cycle:=nav.edge==edge_id and nav.s>s
				var trip:=NavigationAssist.lane_route(g.roads,nav.edge,edge_id,cycle)
				if trip.is_empty() and (nav.edge!=edge_id or cycle): continue
				var meters:=s-nav.s
				if not trip.is_empty():
					meters=float(g.roads.edges[nav.edge].length)-nav.s+s
					var prev:=nav.edge
					for id in trip:
						meters+=float(g.roads.connectors[g.roads.connector_key(prev,id)].length)
						if id!=edge_id: meters+=float(g.roads.edges[id].length)
						prev=id
				cost=gap*8.0+meters*.19+side.distance_to(point)*.8+maxf(offset,0.0)*1.1
			if cost<best:
				best=cost
				target_marker.position=point
				ret={"node":target_marker,"edge":int(edge.id),"s":s,"stop_position":side,"turning":false,"parking_position":parking,"parking_yaw":goal_pose.yaw}
	return ret

func incident_approach_clear(road_point: Vector3) -> bool:
	# Do not aim the navigation stop at the still occupied incident lane. The
	# crew stops on the road before the obstruction and walks to the actual case.
	var ids: Array=[int(police_ticket.target),int(police_ticket.second)] if not police_ticket.is_empty() else [g.dispatch.target,g.incident_secondary]
	for id in ids:
		if id>=0 and id<g.cars.size():
			var vehicle: Node3D=g.cars[id].node
			if road_point.distance_squared_to(vehicle.position)<6.3*6.3: return false
	return true

func police_handoff_contact() -> Vector3:
	if not handoff_live("police") or int(police_ticket.target)<0 or int(police_ticket.target)>=g.cars.size():
		return Vector3.INF
	var victim: Node3D=g.cars[int(police_ticket.target)].node
	var best:=INF
	var chosen:=Vector3.INF
	# Meet beside the existing car instead of walking into its collision hull.
	for local in [Vector3(1.88,.16,-.35),Vector3(-1.88,.16,-.35),Vector3(1.94,.16,1.48),Vector3(-1.94,.16,1.48),Vector3(0,.16,2.91)]:
		var side:=victim.position+(local as Vector3).rotated(Vector3.UP,victim.rotation.y)
		var point:=reserve.nearest_clear(side,helper)
		if not point.is_finite(): continue
		var cost:=point.distance_squared_to(helper.position)+point.distance_squared_to(victim.position)*0.35
		if cost<best:
			best=cost
			chosen=point
	return chosen

func priority_vehicle() -> Node3D:
	return car if phase=="outbound" and is_instance_valid(car) and car.visible and car.siren_on else null

func update(dt: float) -> void:
	clock+=dt
	if reserve.loaded and phase in ["return","failed"]:
		reserve.marker.position=car.position
		if reserve.transport_until>0.0 and clock>=reserve.transport_until:
			reserve.append("Перевозка прервана","Подъезд к больнице не освободился; передача не подтверждена")
			reserve.loaded=false
			reserve.clear_visuals()
			drop_handoff()
			aid_message="Перевозка прервана: подъезд к больнице не освободился."
			if not g.test_mode and not g.preview_mode: g.save_profile()
	if car.visible:
		car.beacon_enabled=false # emissive lenses are visible without adding another dynamic light
		car.update_lights(dt)
		car.doors.tick(dt,absf(car.speed)>0.5)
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
				if aid_kind=="medical" and reserve.loaded:
					start_hospital_handoff()
				else: park_returned()
				return
			phase="assist"
			var p:=car.position+Vector3(1.72 if car.position.x>0.0 else -1.72,0.08,0.9)
			if route_primary or aid_kind in ReserveScene.EMERGENCY:
				p=reserve.nearest_clear(p,helper)
				if not p.is_finite(): p=reserve.door(car)
				if not p.is_finite():
					emergency_fail("Вокруг машины нет безопасного выхода")
					return
				reserve.reset_foot()
			elif not g.walkable(p): p=car.position+Vector3(0,0.08,2.7)
			helper.position=p
			helper.show()
			if handoff_live("police"):
				case_contact=police_handoff_contact()
				if not case_contact.is_finite():
					record(aid_role,"Не может помочь","Нет безопасной точки встречи у автомобиля")
					fail_handoff()
					aid_message="Нет безопасной точки встречи. Ваш текущий выезд не изменён."
					begin_return(false)
					return
			if aid_kind=="foot":
				partner.position=p+Vector3(0,0,0.80)
				partner.show()
			car.doors.play(0)
			deadline=clock+(ReserveScene.AID_WINDOW if route_primary or aid_kind in ReserveScene.EMERGENCY else 12.0)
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
				var primary:=handoff_live()
				record(aid_role,"Не может прибыть","Истёк срок проезда")
				aid_message="Не может прибыть: маршрут заблокирован."
				if primary:
					fail_handoff()
					aid_message+=" Ваш текущий выезд не изменён."
				begin_return()
	elif phase=="assist" and aid_kind in ReserveScene.EMERGENCY:
		emergency_approach(dt)
	elif phase in ["load_patient","unload_patient","hospital_walk","hospital_wait","fire_work"]:
		emergency_step(dt)
	elif phase=="assist":
		var goal: Vector3=scene_item.position if is_instance_valid(scene_item) else (g.custody_actor.position if aid_kind=="custody" and g.custody.active() else target)
		var proposed:=helper.position.move_toward(goal,minf(dt,0.08)*2.0)
		var reached:=false
		if handoff_live("police"):
			reached=reserve.follow(helper,case_contact,dt,2.05,.85)
		else:
			if g.guest_step(helper,proposed): helper.position=proposed
			step_partner(goal,dt)
			var diff:=goal-helper.position
			if diff.length_squared()>0.01: helper.rotation.y=atan2(-diff.x,-diff.z)
			reached=diff.length_squared()<2.9
		if reached:
			do_assist()
			phase="board"
			deadline=clock+10.0
		elif clock>=deadline:
			record(aid_role,"Не может помочь","Пешеходный подход занят")
			aid_message="Не может помочь: пешеходный подход занят."
			if handoff_live():
				fail_handoff()
				aid_message+=" Ваш текущий выезд не изменён."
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
			if return_until>0.0 and clock>=return_until:
				# Stop retrying after the bounded return window. Release scene ownership
				# now; withdraw the stationary car only once it is out of sight.
				if reserve.loaded:
					reserve.append("Перевозка прервана","Подъезд к больнице не освобождён; передача не подтверждена")
					reserve.loaded=false
				drop_handoff()
				reserve.clear_visuals()
				if g.officer.position.distance_squared_to(car.position)>65.0*65.0:
					cancel_shift()
			elif not enabled() and g.officer.position.distance_squared_to(car.position)>85.0*85.0:
				if reserve.loaded:
					reserve.append("Перевозка прервана","Подъезд к больнице не освобождён; передача не подтверждена")
				cancel_shift()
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
			patient_transferred=finish_handoff(handoff_serial) if handoff_role=="police" else true
			if patient_transferred:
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

func park_returned() -> void:
	finish_return()
	aid_message="Экипаж вернулся на свою базу."
	record(aid_role,"Вернулся","Припаркован на своей базе")
	phase="idle"
	return_until=0.0
	aid_home_until=clock+12.0

func emergency_fail(detail: String, hospital:=false) -> void:
	if handoff_live("police"): fail_handoff()
	reserve.append("Не может помочь",detail)
	aid_message="Не может помочь: "+detail
	drop_handoff()
	if hospital:
		reserve.loaded=false
		reserve.clear_visuals()
		helper.hide()
		partner.hide()
		phase="idle"
		aid_home_until=clock+12.0
		if not g.test_mode and not g.preview_mode: g.save_profile()
	else: begin_return(false)

func emergency_approach(dt: float) -> void:
	if not reserve.request_live():
		emergency_fail("Исходный вызов больше не активен")
		return
	var destination: Vector3=reserve.fire_target() if aid_kind=="fire_help" else (scene_item.position if is_instance_valid(scene_item) else Vector3.INF)
	if not destination.is_finite():
		emergency_fail("Точка помощи недоступна")
		return
	if reserve.follow(helper,destination,dt,2.15,1.28 if aid_kind=="medical" else 1.85):
		reserve.reset_foot()
		if aid_kind=="medical":
			if handoff_live("medical"):
				reserve.make_board(scene_item)
				g.taxi.passenger.hide()
			reserve.carry()
			reserve.append("Подобран резервом","Бригада забрала пациента вашего выезда" if handoff_live("medical") else "Бригада подошла и забрала второго пациента")
			aid_message="Пациент на носилках, бригада идёт к машине."
			clear_scene()
			phase="load_patient"
		else:
			reserve.work=0.0
			reserve.cue(destination,"РЕЗЕРВ · НА МЕСТЕ")
			if is_instance_valid(scene_item):
				var sign_node:=scene_item.get_node_or_null("SecondaryFireLabel") as Label3D
				if is_instance_valid(sign_node): sign_node.hide()
			phase="fire_work"
		deadline=clock+ReserveScene.AID_WINDOW
	elif clock>=deadline: emergency_fail("Пешеходный подход занят")

func start_hospital_handoff() -> void:
	reserve.reset_foot()
	phase="unload_patient"
	deadline=clock+ReserveScene.AID_WINDOW
	# Marked reception on the pedestrian side of the hospital apron.
	var hospital_point:=car.position+Vector3(-3.52,.08,4.45)
	var staff_pos:=reserve.nearest_clear(hospital_point,reserve.staff)
	if staff_pos.is_finite():
		reserve.staff.position=staff_pos
		reserve.staff.show()
		reserve.cue(staff_pos,"ПРИЁМ ПАЦИЕНТА")
	aid_message="Резерв прибыл в больницу: готовится передача пациента."

func emergency_step(dt: float) -> void:
	if phase=="fire_work":
		if not reserve.request_live():
			emergency_fail("Исходный вызов уже закрыт")
			return
		reserve.work=minf(ReserveScene.FIRE_SECONDS,reserve.work+dt)
		var ratio:=reserve.work/ReserveScene.FIRE_SECONDS
		if is_instance_valid(scene_item): scene_item.scale=Vector3.ONE*(1.0-.78*ratio)
		if aid_kind=="fire_help": g.taxi.update_fire_smoke(g)
		reserve.tag.text=("РЕЗЕРВ НА ОЧАГЕ · %d%%" if aid_kind=="fire_help" else "ВТОРОЙ ОЧАГ · %d%%")%int(ratio*100)
		if ratio>=1.0 and reserve.complete():
			var finished_primary:=finish_handoff()
			aid_effect=not finished_primary
			if not finished_primary and g.taxi.phase=="working": g.taxi.work_remaining=maxf(0.0,g.taxi.work_remaining-1.7)
			reserve.append("Помощь оказана","Основной очаг обработал резерв" if finished_primary else ("Поддержка прибыла на основной очаг" if aid_kind=="fire_help" else "Второй очаг обработан отдельным расчётом"))
			if not g.test_mode and not g.preview_mode: g.save_profile()
			clear_scene()
			reserve.clear_visuals()
			aid_message="Экипаж завершил переданный вызов." if finished_primary else "Резерв закончил помощь; основной выезд остаётся за вами."
			phase="board"
			deadline=clock+10.0
		return
	if phase=="load_patient":
		if not reserve.request_live() and g.taxi.phase=="home":
			emergency_fail("Исходный выезд отменён до погрузки")
			return
		var door:=reserve.door(car)
		var ready:=reserve.follow(helper,door,dt,1.72,.62)
		reserve.carry()
		if ready:
			if reserve.work==0.0: car.doors.play(3)
			reserve.work+=dt
			reserve.cue(car.position,"ПОГРУЗКА В МАШИНУ")
			if reserve.work<0.6: return
			reserve.loaded=true
			reserve.transport_until=clock+2.0*TTL+30.0
			reserve.board.reparent(car.chassis,false)
			reserve.board.position=Vector3(0,.45,.86)
			reserve.board.hide()
			car.doors.play(0)
			reserve.append("Погружен в резервную машину","Пациент вашего выезда в машине" if handoff_live("medical") else "Второй пациент в машине; направляется в больницу")
			reserve.cue(car.position,"ПАЦИЕНТ В МАШИНЕ" if handoff_live("medical") else "ВТОРОЙ ПАЦИЕНТ В МАШИНЕ")
			aid_message="Пациент в машине; резерв едет в больницу."
			begin_return(false)
			if not g.test_mode and not g.preview_mode: g.save_profile()
		elif clock>=deadline: emergency_fail("Безопасный путь к машине перекрыт")
		return
	if phase=="unload_patient":
		var p:=reserve.door(car)
		if p.is_finite() and reserve.staff.visible:
			car.doors.play(0)
			helper.position=p
			helper.show()
			reserve.carry()
			reserve.board.show()
			reserve.append("Передаётся больнице","Резерв выгрузил пациента и идёт к сотруднику")
			phase="hospital_walk"
		elif clock>=deadline: emergency_fail("Безопасная площадка приёма занята",true)
		else:
			var staff_pos:=reserve.nearest_clear(car.position+Vector3(-3.52,.08,4.45),reserve.staff)
			if staff_pos.is_finite():
				reserve.staff.position=staff_pos
				reserve.staff.show()
				reserve.cue(staff_pos,"ПРИЁМ ПАЦИЕНТА")
		return
	if phase=="hospital_walk":
		var there:=reserve.follow(helper,reserve.staff.position,dt,1.68,1.05)
		reserve.carry()
		if there:
			phase="hospital_wait"
			deadline=clock+1.4
			reserve.tag.text="ПЕРЕДАЧА ПАЦИЕНТА"
		elif clock>=deadline: emergency_fail("Путь к сотруднику больницы перекрыт",true)
		return
	if phase=="hospital_wait" and clock>=deadline:
		reserve.loaded=false
		if reserve.complete():
			var finished_primary:=finish_handoff()
			reserve.append("Передан больнице","Пациент вашего выезда принят; без выплаты игроку" if finished_primary else "Второй пациент принят в больнице; без повторной выплаты")
			reserve.append("Помощь оказана","Резервная перевозка завершена")
		helper.hide()
		reserve.clear_visuals()
		park_returned()
		if not g.test_mode and not g.preview_mode: g.save_profile()

func begin_return(update_message:=true) -> void:
	car.set_siren(false)
	helper.hide()
	partner.hide()
	clear_scene()
	if not reserve.loaded:
		drop_handoff()
		reserve.clear_visuals()
	if return_until<=0.0: return_until=clock+TTL+30.0
	route=make_goal(home_bay(aid_role),true)
	if not route.is_empty() and nav.start(g.roads,car):
		if route_primary or aid_kind in ReserveScene.EMERGENCY:
			var preferred:=make_goal(home_bay(aid_role),true,true)
			if not preferred.is_empty(): route=preferred
		phase="return"
		deadline=clock+TTL
		if update_message and not aid_message.begins_with("Не может"):
			aid_message="Экипаж возвращается на базу."
		record(aid_role,"Возвращается","Маршрут по городской сети")
	else:
		phase="failed"
		deadline=clock+18.0
		if update_message: aid_message="Не может вернуться: выезд заблокирован."
