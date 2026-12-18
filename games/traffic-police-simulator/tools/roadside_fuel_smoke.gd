extends "res://tools/fuel_recovery_smoke.gd"
# Real touch, live 48-car road simulation, and disposable profile receipts.
const NORTH_SCENE:=Vector3(6.75,.08,-146.0)
const NORTH_QUEUE:=Vector3(3.25,.08,-146.0)
const INNER_SCENE:=Vector3(3.25,.08,-38.0)

func run() -> void:
	if FileAccess.file_exists(PROFILE): quit(3); return
	await boot()
	var args:=OS.get_cmdline_user_args()
	var mode:=String(args[0]) if not args.is_empty() else "success"
	if not mode in ["success","service","queue","deny","restart","cancel","crosscancel","blocked","savefail","ownreserve","cashdrop"]:
		quit(2)
		return
	var medical:=mode in ["service","blocked"]
	var cross:=mode=="crosscancel"
	if medical:
		g.officer.position=g.taxi.base_for("medical")
		g.update_hud()
		tap(g.workplace_button)
		tap(g.taxi_button)
		tap(g.dispatch_request_button)
		for f in range(4): await process_frame
		tap(g.service_radio_controls[0])
		require(g.profession=="medical" and g.taxi.allowed(g) and g.taxi.phase=="pickup","actual EMS hire and accepted own radio assignment")
	else:
		g.career.balance=900
		await buy_private()
	var scene:=INNER_SCENE if cross else (NORTH_QUEUE if mode in ["queue","savefail"] else NORTH_SCENE)
	var initial_role: String=g.profession
	var initial_phase: String=g.taxi.phase
	var initial_target: Vector3=g.taxi.target()
	var initial_jobs: int=g.taxi.medical_jobs
	var initial_xp: int=g.career.xp
	place(scene)
	require(g.patrol_car.road_clear(scene,0.0),"real unobstructed roadside fixture")
	var id: String=g.fuel_stops.key()
	g.fuel_stops.set_level(0,id)
	g.career.balance=120
	g.update_hud()
	var service=g.roadside_fuel
	for viewport in [Vector2(1280,720),Vector2(760,428),Vector2(1720,720)]:
		g.fit_interface(Rect2(Vector2(4,3),viewport))
		require(g.hit_button(g.roadside_fuel_button.get_global_rect().get_center())==g.roadside_fuel_button,"scaled native roadside touch "+str(viewport))
	g.fit_interface(Rect2(Vector2.ZERO,Vector2(1280,720)))
	require(service.home.is_finite() and service.car.visible and service.car.position==service.home,"physical roadside truck in service apron")
	var receipts: int=g.career.wallet_history.size()
	match mode:
		"deny":
			g.career.balance=11
			tap(g.roadside_fuel_button)
			require(service.state=="idle" and g.notice.contains("12 AZN"),"insufficient funds cannot dispatch")
			g.career.balance=120
			place(scene,2.0)
			tap(g.roadside_fuel_button)
			require(service.state=="idle" and g.notice.contains("остановитесь"),"moving stopped-fuel fixture cannot request while rolling")
			place(scene)
			var obstacle:=Node3D.new()
			obstacle.position=service.home
			add_test_obstacle(obstacle)
			tap(g.roadside_fuel_button)
			require(service.state=="idle" and g.notice.contains("выезда занято"),"physically blocked home bay rejects without dispatch")
			g.parked_bodies.erase(obstacle)
			obstacle.queue_free()
			require(g.career.wallet_history.size()==receipts and g.career.balance==120 and g.fuel_stops.level(id)==0,"rejections charge nothing")
			if issues.is_empty(): print("ROADSIDE_FUEL_DENY_OK moving=true low_cash=true physical_gate=true no_debit=true")
			quit(0 if issues.is_empty() else 1)
			return
		_:
			tap(g.roadside_fuel_button)
			require(service.state=="outbound" and service.car.position==service.home and service.active_id>0,"request starts actual route at base")
			require(g.career.balance==120 and g.career.wallet_history.size()==receipts and g.fuel_stops.level(id)==0,"request never charges or refills immediately")
	if mode=="restart":
		g.queue_free()
		await process_frame
		await boot()
		service=g.roadside_fuel
		require(service.state=="idle" and service.resolution=="restart" and service.active_id==0 and g.fuel_stops.level(id)==0 and g.career.balance==120 and g.career.wallet_history.size()==receipts,"pending trip interrupted by a fresh process with no charge or incoming duplicate")
		if issues.is_empty(): print("ROADSIDE_FUEL_RESTART_OK pending_interrupted=true no_debit=true same_empty_tank=true")
		quit(0 if issues.is_empty() else 1)
		return
	var started_at: Vector3=service.car.position
	var max_from_home:=0.0
	var biggest:=0.0
	var worker_seen:=false
	var manipulated:=false
	var delivered:=false
	var blocked_path:=""
	var seen_crossing_hold:=false
	var obstructed: Array[Node3D]=[]
	var at_delivery:=Vector3.INF
	var observed_stop:=false
	if mode=="blocked":
		for x in [-5.9,5.9]:
			for z in [-130.0,-134.5,-139.0,-143.5,-148.0,-152.5,-157.0]:
				var obstacle:=Node3D.new()
				obstacle.position=Vector3(float(x),.08,float(z))
				add_test_obstacle(obstacle)
				obstructed.append(obstacle)
		manipulated=true
	for t in range(7400):
		var before: Vector3=service.car.position
		g.gather_city_contacts()
		g.advance_traffic(.05)
		biggest=maxf(biggest,before.distance_to(service.car.position))
		max_from_home=maxf(max_from_home,started_at.distance_to(service.car.position))
		worker_seen=worker_seen or service.actor.visible
		observed_stop=observed_stop or (service.state in ["approach","transfer"] and is_zero_approx(service.car.speed) and service.car.position.distance_squared_to(scene)<18.0*18.0)
		if not delivered and service.resolution=="delivered":
			delivered=true
			at_delivery=g.patrol_car.position

		if (mode=="cancel" and max_from_home>3.0 or (cross and service.nav.turning)) and not manipulated:
			manipulated=true
			var held: int=service.nav.locked_junction
			g.update_hud()
			tap(g.roadside_fuel_button)
			if cross: seen_crossing_hold=service.state=="clear_turn" and service.nav.locked_junction==held and held>=0 and g.roads.owners.get(held)==service.nav.owner_key
		if mode=="cashdrop" and not manipulated and max_from_home>3.0:
			manipulated=true
			g.career.balance=5
		if mode=="ownreserve" and not manipulated and max_from_home>3.0:
			manipulated=true
			panel()
			tap(g.dash.keys.fill)
		if mode=="savefail" and not manipulated and service.state=="transfer":
			manipulated=true
			blocked_path=ProjectSettings.globalize_path(PROFILE+".next")
			require(DirAccess.make_dir_absolute(blocked_path)==OK,"fixture blocks delivery checkpoint")
		if OS.get_environment("ROADSIDE_TRACE")=="true" and (t%240==0 or service.state in ["idle","failed_return"]):
			print("TRACE s=",service.state," tick=",t," truck=",service.car.position," edge=",service.nav.edge," ns=",service.nav.s," conn=",service.nav.turning," driving=",service.nav.state," goal=",service.goal," actor=",service.actor.position," status=",service.status)
		if service.state=="idle" or service.state=="failed_return": break
	if not blocked_path.is_empty(): require(DirAccess.remove_absolute(blocked_path)==OK,"unblock fixture checkpoint path")
	for obstacle in obstructed:
		g.parked_bodies.erase(obstacle)
		obstacle.queue_free()
	if cross:
		require(seen_crossing_hold and not g.roads.owners.values().has(service.nav.owner_key) and not service.nav.active,"cancellation retains real connector reservation until clearance and releases once")
	if medical:
		require(g.profession==initial_role and g.taxi.allowed(g) and g.taxi.phase==initial_phase and g.taxi.target()==initial_target and g.taxi.medical_jobs==initial_jobs and g.career.xp==initial_xp,"literal zero and physical assistance left the accepted EMS assignment unchanged")
	if mode in ["success","service","queue"]:
		require(worker_seen and service.worker_walked>.35 and observed_stop and delivered,"visible roadside worker walks from actual stopped truck before delivery")
		if mode=="queue":
			require(service.state in ["await_clear","failed_return"] and service.status.contains("полосу"),"explicit wait when original lane remains blocked")
		else:
			require(service.state=="idle" and service.car.position.distance_to(service.home)<.12 and service.moved_return>5.0,"support physically returned to depot")
		require(g.fuel_stops.level(id)==5.0 and g.career.balance==108 and g.career.wallet_history.size()==receipts+1,"one exact delivery and receipt")
		require(at_delivery==scene and g.patrol_car.position==scene and g.driving and g.fuel_stops.key()==id and g.employment.personal_driving!=medical,"player was not moved, replaced or reassigned")
		require(g.career.wallet_history.back().amount==-12 and g.career.wallet_history.back().description.contains("Подвоз"),"receipt names actual roadside delivery")
		require(service.last_delivered==service.serial and service.active_id==0,"durable settlement ID")
		if delivered: service.request_action()
		require(g.career.balance==108 and service.last_delivered==service.serial,"duplicate request does not charge")
		if not issues.is_empty():
			print("ROADSIDE_FUEL_DIAG pre-reload scene=",scene," state=",service.state," truck=",service.car.position," home=",service.home," status=",service.status," outbound=",service.moved_outbound," return=",service.moved_return," foot=",service.worker_walked)
		g.save_profile()
		g.queue_free()
		await process_frame
		await boot()
		service=g.roadside_fuel
		require(g.fuel_stops.level(id)==5.0 and g.career.balance==108 and g.roadside_fuel.last_delivered==g.roadside_fuel.serial,"delivered tank, money, id survive real restart once")
		if medical: require(g.taxi.allowed(g) and g.taxi.phase==initial_phase and g.taxi.target()==initial_target,"accepted service dispatch preserved on restart")
	else:
		require(manipulated and not delivered and service.last_delivered==0,"negative route never settles")
		var expected:=5 if mode=="cashdrop" else (117 if mode=="ownreserve" else 120)
		var expected_tank:=2.0 if mode=="ownreserve" else 0.0
		require(g.career.balance==expected and g.fuel_stops.level(id)==expected_tank and g.career.wallet_history.size()==receipts+(1 if mode=="ownreserve" else 0),"no bill besides an independently used settings reserve")
	require(max_from_home>2.9 and biggest<.95,"real route, no truck teleport per tick; max from base "+str(max_from_home)+" max step "+str(biggest))
	if issues.is_empty(): print("ROADSIDE_FUEL_OK mode="+mode+" max_from_base="+str(snappedf(max_from_home,.1))+" max_tick="+str(snappedf(biggest,.001))+" worker="+str(worker_seen)+" delivered="+str(delivered))
	else: print("ROADSIDE_FUEL_DIAG mode=",mode," scene=",scene," state=",service.state," truck=",service.car.position," home=",service.home," status=",service.status," outbound=",service.moved_outbound," return=",service.moved_return," foot=",service.worker_walked," max_step=",biggest," tank=",g.fuel_stops.level(id)," cash=",g.career.balance," profile=",g.profile_load_state)
	quit(0 if issues.is_empty() else 1)

func add_test_obstacle(node: Node3D) -> void:
	g.add_child(node)
	g.parked_bodies.append(node)

