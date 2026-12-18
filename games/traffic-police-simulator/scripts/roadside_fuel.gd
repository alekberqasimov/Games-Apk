extends RefCounted
# A civilian support truck. It never borrows the priority siren, moves the
# player, or completes an assignment for any profession.
const PatrolVehicle=preload("res://scripts/patrol_vehicle.gd")
const NavigationAssist=preload("res://scripts/navigation_assist.gd")
const FootPaths=preload("res://scripts/service_reserve_scene.gd")
const PRICE:=12
const LITRES:=5.0
const HOME_OPTIONS:=[Vector3(10.82,.08,-99.2),Vector3(10.82,.08,-100.4),Vector3(11.20,.08,-98.0)]
const DEPOT_APRON:=Rect2(5.95,-103.1,7.3,8.1)
const OUTBOUND_TIMEOUT:=155.0
const RETURN_TIMEOUT:=180.0
const WALK_TIMEOUT:=24.0
const WORK_SECONDS:=1.35
const AMBER:=Color("#ffc477")
var g
var car: PatrolVehicle
var marker: Node3D
var actor: Node3D
var cargo: Node3D
var truck_text: Label3D
var cue: Label3D
var nav:=NavigationAssist.new()
var foot:=FootPaths.new()
var home:=Vector3.INF
var goal: Dictionary={}
var scene_point:=Vector3.INF
var previous_driver_position:=Vector3.INF
var pickup_contact:=Vector3.INF
var serial:=0
var last_delivered:=0
var active_id:=0
var vehicle_key:=""
var driver_role:=""
var state:="idle"
var resolution:="idle"
var status:=""
var clock:=0.0
var deadline:=0.0
var work:=0.0
var moved_outbound:=0.0
var moved_return:=0.0
var failed_returns:=0
var near_wait:=0.0
var shoulder_replanned:=false
var worker_walked:=0.0
var show_until:=0.0

func prepare(game) -> void:
	game.city_space.add_forecourt(DEPOT_APRON)

func build_depot(game) -> void:
	var art=game.art
	var slab: Material=art.material(Color("#354653"),.88)
	var stripe: Material=art.material(AMBER,.51,0,.19)
	var centre:=DEPOT_APRON.get_center()
	art.cube(game,Vector3(centre.x,.121,centre.y),Vector3(DEPOT_APRON.size.x,.03,DEPOT_APRON.size.y),slab)
	var p: Vector3=HOME_OPTIONS[0]
	for side in [-1,1]:
		art.cube(game,p+Vector3(float(side)*1.46,.065,0),Vector3(.075,.02,5.78),stripe)
		art.cube(game,p+Vector3(0,.065,float(side)*2.89),Vector3(2.92,.02,.075),stripe)
	var sign_label: Label3D=game.taxi.label3(game,"P · СЛУЖБА ПОДВОЗА",Vector3(12.3,2.24,-98.9),.0044,AMBER)
	sign_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.visibility_range_end=34.0

func setup(game) -> void:
	g=game
	nav.owner_key=-43
	nav.hold_entry_heading=true
	foot.g=g
	marker=Node3D.new()
	marker.name="RoadsideFuelDestination"
	g.add_child(marker)
	car=PatrolVehicle.new()
	car.name="RoadsideFuelTruck"
	g.add_child(car)
	car.city_space=g.city_space
	car.setup_visuals(g.art)
	car.rebuild_shell(g.art,1,"FUEL 05",Color("#ae842b"),false,true)
	# Recognisable without police lights; static visual parts are inside the hull.
	var charcoal: Material=g.art.material(Color("#243336"),.82)
	var honey: Material=g.art.material(Color("#de9f44"),.54,0,.24)
	g.art.cube(car.chassis,Vector3(0,1.62,.70),Vector3(1.36,.18,1.05),charcoal)
	for x in [-.52,.52]:
		g.art.cube(car.chassis,Vector3(x,1.75,.75),Vector3(.20,.19,.50),honey)
	g.art.cube(car.chassis,Vector3(0,1.04,2.174),Vector3(1.26,.16,.045),honey)
	truck_text=g.taxi.label3(car,"ПОДВОЗ ТОПЛИВА",Vector3(0,2.33,0),.0047,AMBER)
	truck_text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	truck_text.visibility_range_end=45.0
	car.set_siren(false,false)
	g.parked_bodies.append(car)
	car.hide()
	for p: Vector3 in HOME_OPTIONS:
		if car.road_clear(p,0.0):
			home=p
			break
	if home.is_finite():
		car.position=home
		car.rotation.y=0.0
		car.show()
	actor=Node3D.new()
	actor.name="RoadsideFuelWorker"
	g.add_child(actor)
	g.art.oval(actor,Vector3(0,1.14,0),Vector3(.50,.74,.33),honey)
	g.art.oval(actor,Vector3(0,1.67,0),Vector3(.25,.27,.24),g.art.material(Color("#b87e67"),.76))
	g.art.cube(actor,Vector3(0,1.13,-.184),Vector3(.30,.065,.047),g.art.material(Color("#f2e9b7"),.43,0,.23))
	for side in [-1,1]:
		g.art.cube(actor,Vector3(float(side)*.124,.44,0),Vector3(.17,.79,.22),charcoal)
	cargo=Node3D.new()
	cargo.name="GameFuelSupply"
	actor.add_child(cargo)
	cargo.position=Vector3(.34,.56,-.17)
	g.art.cube(cargo,Vector3.ZERO,Vector3(.24,.32,.27),g.art.material(Color("#bd753b"),.71))
	g.art.cube(cargo,Vector3(0,.21,0),Vector3(.17,.065,.08),charcoal)
	cue=g.taxi.label3(actor,"",Vector3(0,2.22,0),.0041,AMBER)
	cue.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	cue.visibility_range_end=31.0
	actor.hide()

func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("roadside_fuel","serial",serial)
	cfg.set_value("roadside_fuel","delivered",last_delivered)
	if active_id>0 and awaiting_delivery():
		cfg.set_value("roadside_fuel","pending",active_id)

func load_state(cfg: ConfigFile) -> void:
	serial=clampi(int(cfg.get_value("roadside_fuel","serial",0)),0,1000000000)
	last_delivered=clampi(int(cfg.get_value("roadside_fuel","delivered",0)),0,serial)
	var pending:=clampi(int(cfg.get_value("roadside_fuel","pending",0)),0,serial)
	if pending>last_delivered and active_id==0:
		resolution="restart"
		status="Подвоз прерван перезапуском. Оплата не списана."
		show_until=clock+24.0

func awaiting_delivery() -> bool:
	return state in ["outbound","approach","transfer"]

func eligible_seat() -> bool:
	if g.fuel_stops.modal_blocked() or not g.driving or g.fuel_stops.foot_recovery or g.dash.settings or not is_instance_valid(g.patrol_car): return false
	if g.employment.personal_driving: return g.employment.private_garage.owns_id(g.fuel_stops.key())
	if g.taxi.allowed(g): return true
	return g.profession=="police" and g.fuel_stops.key().begins_with("police")

func visible_for_hud() -> bool:
	return not g.fuel_stops.modal_blocked() and g.driving and not g.dash.settings and (awaiting_delivery() or (g.fuel_stops.empty() and g.fuel_stops.pump_for_car()<0))

func update_hud(button: Button) -> void:
	button.visible=visible_for_hud()
	button.disabled=false
	if awaiting_delivery():
		button.text="Отмена подвоза" if state=="outbound" else "Помощь · отмена"
	elif state in ["board","await_clear","return","clear_turn","failed_return"]:
		button.text="Подвоз занят"
	elif g.career.balance<PRICE:
		button.text="Нужно 12 AZN"
	else:
		button.text="Подвоз · 12 AZN"

func available_hint() -> String:
	if awaiting_delivery(): return status
	if state!="idle" or g.career.balance<PRICE or not home.is_finite():
		return "Бак пуст. Запас в «Настройках» или пешком до АЗС."
	return "Бак пуст. «Подвоз» — 5 л за 12 AZN. Запас — в настройках."

func status_text() -> String:
	if status.is_empty(): return ""
	if awaiting_delivery() or state in ["board","await_clear","return","clear_turn","failed_return"] or clock<show_until: return status
	return ""

func say(message: String,expiry:=14.0) -> void:
	status=message
	show_until=clock+expiry
	g.notice=message
	g.update_hud()

func extra_contacts() -> Array[Node3D]:
	var ret: Array[Node3D]=[]
	if is_instance_valid(actor) and actor.visible: ret.append(actor)
	return ret

func parked_clear(p: Vector3,angle: float,include_traffic: bool) -> bool:
	var vehicles: Array[Node3D]=[]
	vehicles.assign(g.parked_bodies)
	vehicles.append(g.patrol_car)
	if include_traffic:
		for row in g.cars:
			if row.state!="impounded": vehicles.append(row.node)
	var people: Array[Node3D]=[]
	people.assign(g.population.bodies)
	people.append_array(g.moving_contacts)
	people.erase(actor)
	return car.move_clear(p,angle,vehicles,people,false)

func request_action() -> void:
	if awaiting_delivery():
		if not g.driving or g.dash.settings or g.fuel_stops.modal_blocked(): return
		cancel("Подвоз отменён. Оплата не списана.")
		return
	if not eligible_seat() or not g.fuel_stops.empty() or g.fuel_stops.pump_for_car()>=0: return
	if absf(g.patrol_car.speed)>.42:
		say("Перед вызовом подвоза остановитесь.")
		return
	if absf(g.patrol_car.position.y-.08)>.8 or not g.patrol_car.road_clear(g.patrol_car.position,g.patrol_car.rotation.y):
		say("Для подвоза нужен безопасный подъезд с городской дороги.")
		return
	if g.career.balance<PRICE:
		say("Подвоз стоит 12 AZN. Денег нет: воспользуйтесь запасом в настройках или дойдите до АЗС.")
		return
	if state!="idle":
		say("Машина подвоза ещё возвращается. Пока доступна помощь в настройках.")
		return
	if not home.is_finite() or not parked_clear(home,0.0,true):
		say("Служба не выехала: место выезда занято. Оплата не списана.")
		return
	# If an earlier failed return was cleared out of sight, this is a new unit
	# leaving the depot, never an arrival teleport near the player.
	if not car.visible:
		car.position=home
		car.rotation.y=0.0
		car.speed=0.0
		car.show()
	refresh_obstacles()
	if not nav.start(g.roads,car):
		say("Служба не выехала: нет выезда из гаража. Оплата не списана.")
		return
	scene_point=g.patrol_car.position
	goal=pick_goal(scene_point,false)
	if goal.is_empty():
		nav.stop(g.roads,car,true)
		say("Служба не нашла безопасный подъезд. Оплата не списана.")
		return
	var old_serial:=serial
	serial+=1
	active_id=serial
	vehicle_key=g.fuel_stops.key()
	driver_role=g.profession
	previous_driver_position=g.patrol_car.position
	pickup_contact=Vector3.INF
	state="outbound"
	resolution="pending"
	deadline=clock+OUTBOUND_TIMEOUT
	moved_outbound=0.0
	moved_return=0.0
	worker_walked=0.0
	near_wait=0.0
	shoulder_replanned=false
	failed_returns=0
	car.indicator=0
	if not g.test_mode and not g.preview_mode and g.save_profile()!=OK:
		nav.stop(g.roads,car,true)
		serial=old_serial
		active_id=0
		state="idle"
		resolution="save_failed"
		say("Подвоз не вызван: сохранение недоступно. Оплата не списана.")
		return
	say("Подвоз в пути. 12 AZN спишутся только после заправки. Не покидайте машину.")

func same_empty_vehicle() -> bool:
	# Settings may be opened while waiting, but actually pouring another
	# reserve, handing back a service car or changing vehicles cancels this request.
	return g.driving and not g.fuel_stops.foot_recovery and not g.indoors and g.profession==driver_role and g.fuel_stops.key()==vehicle_key and g.fuel_stops.empty() and g.patrol_car.position.distance_squared_to(previous_driver_position)<1.0 and absf(g.patrol_car.speed)<.6

func refresh_obstacles() -> void:
	nav.extra_obstacles.assign(g.parked_bodies)
	nav.extra_obstacles.append(g.patrol_car)
	nav.extra_people.assign(g.moving_contacts)
	nav.extra_people.erase(actor)

func trip_distance(edge_id: int,s: float) -> float:
	var cycle: bool=nav.edge==edge_id and nav.s>s
	var trip:=NavigationAssist.lane_route(g.roads,nav.edge,edge_id,cycle)
	if trip.is_empty(): return s-nav.s if nav.edge==edge_id and not cycle else INF
	var previous:=nav.edge
	var total: float=float(g.roads.edges[nav.edge].length)-nav.s+s
	for id in trip:
		total+=float(g.roads.connectors[g.roads.connector_key(previous,id)].length)
		if id!=edge_id: total+=float(g.roads.edges[id].length)
		previous=id
	return total

func pick_goal(point: Vector3,at_home: bool) -> Dictionary:
	var best:=INF
	var result: Dictionary={}
	for row in g.roads.edges:
		var id:=int(row.id)
		var forward: Vector3=g.roads.direction_vector(int(row.dir))
		var tangent: Vector3=g.roads.right_vector(int(row.dir))
		var closest:=clampf((point-Vector3(row.start)).dot(forward),7.0,float(row.length)-6.0)
		if (Vector3(row.start)+forward*closest).distance_squared_to(point)>20.0*20.0: continue
		var shifts: Array=[0.0] if at_home else [-7.4,7.4,-10.3,10.3,-13.1,13.1]
		for shift: float in shifts:
			var s:=clampf(closest+shift,6.0,float(row.length)-6.0)
			var pose: Dictionary=g.roads.edge_pose(id,s)
			var stop: Vector3=pose.position
			if at_home and absf(wrapf(float(pose.yaw),-PI,PI))>.42: continue
			if not at_home and (stop.distance_squared_to(point)<5.2*5.2 or stop.distance_squared_to(point)>16.5*16.5): continue
			var parking_options: Array=[0.0] if at_home else [2.55,1.95,3.10]
			for offset: float in parking_options:
				var p: Vector3=point if at_home else stop+tangent*offset
				p.y=.08
				if at_home:
					if stop.distance_squared_to(point)>11.0*11.0 or not car.road_clear(p,float(pose.yaw)): continue
				elif p.distance_squared_to(point)>17.5*17.5 or not parked_clear(p,float(pose.yaw),true):
					continue
				var meters:=trip_distance(id,s)
				if not is_finite(meters): continue
				var cost:=p.distance_to(point)*7.0+meters*.41+absf(offset-2.55)
				if at_home: cost+=stop.distance_to(point)
				if cost<best:
					best=cost
					result={"node":marker,"edge":id,"s":s,"stop_position":stop,"turning":false,"parking_position":p,"parking_yaw":pose.yaw}
	if not result.is_empty(): marker.position=point
	return result

func shoulder_goal() -> Dictionary:
	if nav.edge<0: return {}
	var lane: Dictionary=g.roads.edges[nav.edge]
	if nav.s<=5.8 or nav.s>=float(lane.length)-5.8: return {}
	var lane_pose: Dictionary=g.roads.edge_pose(nav.edge,nav.s)
	var heading:=float(lane_pose.yaw)
	var right: Vector3=g.roads.right_vector(int(lane.dir))
	for offset in [2.65,2.30,3.12,1.96]:
		var parking: Vector3=car.position+right*float(offset)
		if parking.distance_squared_to(scene_point)>17.0*17.0: continue
		var safe:=true
		for i in range(1,9):
			if not parked_clear(car.position.lerp(parking,float(i)/8.0),heading,true):
				safe=false
				break
		if safe:
			# Enter parking_final on the current legal lane; the navigator's
			# normal per-step collision sweep still applies to every motion.
			var stop: Vector3=lane_pose.position
			marker.position=scene_point
			return {"node":marker,"edge":nav.edge,"s":nav.s,"stop_position":stop,"turning":false,"parking_position":parking,"parking_yaw":heading}
	return {}

func step(dt: float) -> void:
	clock+=dt
	if state=="idle": return
	if car.visible:
		car.update_lights(dt)
		car.doors.tick(dt,absf(car.speed)>.55)
	if awaiting_delivery() and not same_empty_vehicle():
		cancel("Подвоз отменён: машина уехала, покинута или уже заправлена. Без оплаты.")
		return
	if awaiting_delivery() and g.career.balance<PRICE:
		cancel("Подвоз отменён: на счёте меньше 12 AZN. Оплата не списана.")
		return
	match state:
		"outbound","return":
			refresh_obstacles()
			var before:=car.position
			var result:=nav.tick(dt,g.clock,g.roads,car,g.cars,g.population,goal,false)
			var travelled:=before.distance_to(car.position)
			if state=="outbound":
				moved_outbound+=travelled
				if travelled<.006 and nav.state=="wait" and not nav.turning and not nav.aligning and not nav.parking_final and car.position.distance_squared_to(scene_point)<16.5*16.5:
					near_wait+=dt
				else: near_wait=0.0
				# A normal traffic queue forming behind the stranded car must
				# not trap the support truck waiting for its original bay.
				if near_wait>=3.0 and not shoulder_replanned:
					var alternative:=shoulder_goal()
					if not alternative.is_empty():
						goal=alternative
						shoulder_replanned=true
					near_wait=0.0
			else: moved_return+=travelled
			if result=="arrived":
				if state=="outbound": arrive()
				else: home_arrival()
			elif clock>=deadline:
				if state=="outbound":
					cancel("Подвоз не смог подъехать: проезд занят. Без оплаты.","blocked")
				else: return_failure()
		"clear_turn":
			refresh_obstacles()
			var before:=car.position
			nav.tick(dt,g.clock,g.roads,car,g.cars,g.population,goal,false)
			moved_return+=before.distance_to(car.position)
			if not nav.turning:
				# A cancelled request relinquishes the reservation only after
				# actually leaving the junction, not while obstructing the turn.
				if nav.active: nav.stop(g.roads,car,true)
				begin_return()
			elif clock>=deadline:
				# If physically boxed in, release once at an explicit bounded
				# failure; the real truck remains a collision body on the scene.
				record_return_blocked()
		"approach":
			if not pickup_contact.is_finite() and clock>=deadline-.5:
				cancel("Работник не смог подойти к машине. Без оплаты.","blocked")
				return
			if not pickup_contact.is_finite(): pickup_contact=choose_contact(g.patrol_car,actor.position)
			var before:=actor.position
			if foot.follow(actor,pickup_contact,dt,2.0,1.03):
				state="transfer"
				work=0.0
				cue.text="ПОДВОЗ · ПЕРЕДАЧА"
			elif clock>=deadline:
				cancel("Пешеходный подход к машине занят. Без оплаты.","blocked")
				return
			worker_walked+=before.distance_to(actor.position)
		"transfer":
			if actor.position.distance_squared_to(pickup_contact)>1.4*1.4:
				cancel("Работник не у машины. Оплата не списана.","blocked")
				return
			work+=dt
			if work>=WORK_SECONDS: complete()
		"board":
			var door:=choose_contact(car,actor.position)
			if not actor.visible or foot.follow(actor,door,dt,2.15,1.1):
				begin_return()
			elif clock>=deadline:
				# Keep the truck physically stopped with the worker visible rather
				# than starting movement through a blocked boarding approach.
				state="failed_return"
				deadline=clock+13.0
				failed_returns+=1
				say("Подвоз не может вернуться: путь работника к машине занят.")
		"await_clear":
			if not customer_still_blocks_departure(): begin_return()
			elif clock>=deadline:
				# Remain off the live lane. A helper should not manufacture a
				# fresh queue behind a car it has just made driveable.
				state="failed_return"
				failed_returns+=1
				deadline=clock+12.0
				say("Машина подвоза ждёт на обочине: освободите полосу для её возвращения.")
		"failed_return":
			if clock<deadline: return
			if failed_returns>=3 and g.officer.position.distance_squared_to(car.position)>85.0*85.0:
				actor.hide()
				car.hide()
				state="idle"
				return
			if actor.visible:
				state="board"
				deadline=clock+10.0
			else: begin_return()

func choose_contact(vehicle: Node3D,from: Vector3) -> Vector3:
	var answer:=Vector3.INF
	var distance:=INF
	for offset in [Vector3(1.91,.08,0),Vector3(-1.91,.08,0),Vector3(1.82,.08,1.37),Vector3(-1.82,.08,1.37),Vector3(0,.08,2.94),Vector3(0,.08,-2.94)]:
		var p: Vector3=vehicle.position+(offset as Vector3).rotated(Vector3.UP,vehicle.rotation.y)
		var gap:=p.distance_squared_to(from)
		if gap<distance and g.foot_body_clear(p,p,actor):
			distance=gap
			answer=p
	return answer

func arrive() -> void:
	if moved_outbound<3.0 or car.position.distance_squared_to(scene_point)>17.8*17.8:
		cancel("Служба не нашла безопасную стоянку рядом. Без оплаты.","blocked")
		return
	var p:=choose_contact(car,g.patrol_car.position)
	if not p.is_finite():
		cancel("Сотрудник не может выйти: обе стороны заняты. Без оплаты.","blocked")
		return
	car.indicator=2
	car.doors.play(0)
	actor.position=p
	actor.show()
	cargo.show()
	cue.text="ПОДВОЗ · 5 Л"
	foot.reset_foot()
	pickup_contact=choose_contact(g.patrol_car,p)
	state="approach"
	deadline=clock+WALK_TIMEOUT
	say("Машина подвоза на месте. Работник идёт с запасом топлива.")

func complete() -> void:
	if not same_empty_vehicle() or active_id<=last_delivered or g.career.balance<PRICE:
		cancel("Передача подвоза не состоялась. Оплата не списана.","blocked")
		return
	var old: Dictionary=g.fuel_stops.snapshot()
	var old_delivered:=last_delivered
	var name: String=g.employment.private_garage.licence() if g.employment.personal_driving else vehicle_key
	if not g.career.spend(PRICE,"Подвоз топлива · 5 л · "+name):
		cancel("Подвоз отменён: оплата невозможна.")
		return
	g.fuel_stops.set_level(LITRES,vehicle_key)
	last_delivered=active_id
	state="board"
	# The fuel, payment, and absence of a pending order share one checkpoint.
	if not g.fuel_stops.checkout(old):
		last_delivered=old_delivered
		cancel("Сохранение не удалось. Подвоз и оплата отменены.","save_failed")
		return
	active_id=0
	resolution="delivered"
	cargo.hide()
	cue.text="ПОДВОЗ ЗАВЕРШЁН"
	foot.reset_foot()
	deadline=clock+17.0
	say("Подвоз доставил 5 л · списано 12 AZN. Ваш выезд не изменился.",22.0)

func cancel(message: String,outcome: String="cancelled") -> void:
	active_id=0
	resolution=outcome
	if nav.active and nav.turning:
		state="clear_turn"
		deadline=clock+24.0
	else:
		if nav.active: nav.stop(g.roads,car,true)
		if moved_outbound<.03 and home.is_finite() and car.position.distance_squared_to(home)<.04:
			state="idle"
		elif actor.visible:
			state="board"
			foot.reset_foot()
			cue.text="ПОДВОЗ ОТМЕНЁН"
			deadline=clock+18.0
		else:
			begin_return()
	if not g.test_mode and not g.preview_mode: g.save_profile()
	say(message,22.0)

func customer_still_blocks_departure() -> bool:
	if resolution!="delivered" or not g.driving: return false
	if g.patrol_car.position.distance_squared_to(scene_point)>7.0*7.0: return false
	var shift: Vector3=g.patrol_car.position-car.position
	var heading:=Vector3.FORWARD.rotated(Vector3.UP,car.rotation.y)
	var side:=Vector3.RIGHT.rotated(Vector3.UP,car.rotation.y)
	var centre: Vector3=goal.get("stop_position",car.position)
	var lateral:=absf((g.patrol_car.position-centre).dot(side))
	return shift.dot(heading)>2.0 and shift.dot(heading)<17.0 and lateral<2.55

func begin_return() -> void:
	actor.hide()
	if customer_still_blocks_departure():
		state="await_clear"
		deadline=clock+22.0
		say("Подвоз завершён. Освободите полосу: машина помощи ждёт на обочине.")
		return
	car.indicator=0
	refresh_obstacles()
	if not home.is_finite() or not nav.start(g.roads,car):
		return_failure()
		return
	goal=pick_goal(home,true)
	if goal.is_empty():
		return_failure()
		return
	state="return"
	deadline=clock+RETURN_TIMEOUT
	if resolution=="delivered": status="Заправка выполнена. Машина подвоза возвращается."

func return_failure() -> void:
	if nav.active and nav.turning:
		state="clear_turn"
		deadline=clock+24.0
		return
	record_return_blocked()

func record_return_blocked() -> void:
	if nav.active: nav.stop(g.roads,car,true)
	state="failed_return"
	failed_returns+=1
	deadline=clock+14.0
	say("Машина подвоза не может вернуться: проезд занят. Она ждёт освобождения дороги.")

func home_arrival() -> void:
	state="idle"
	car.indicator=0
	status="Машина подвоза вернулась на базу."
	show_until=clock+9.0
