extends SceneTree
# Exercises the live touch handler, native city/routing and isolated RC2/RC1 profile fixtures.
var g
var issues: Array[String]=[]
var all_roads:=false

func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	all_roads="--all-taxi-roads" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(v: bool,m: String) -> void:
	if not v:
		printerr("PUBLIC_SERVICE_FAIL ",m)
		issues.append(m)

func tap(b: Button) -> void:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"Unavailable button: "+str(b))
		return
	var pos: Vector2=g.ui.transform*b.get_global_rect().get_center()
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=15
		ev.position=pos
		ev.pressed=down
		root.push_input(ev,true)
func spawn_game():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)

func go_to_base(role: String) -> void:
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
func choose(role: String) -> void:
	if g.profession!="none":
		go_to_base(g.profession)
		tap(g.workplace_button)
		if g.profession in ["police","medical","fire"]: tap(g.workplace_button)
		check(g.profession=="none","returns to unemployment before another job")
	go_to_base(role)
	tap(g.workplace_button)
	check(g.profession==role,"world hire "+role)
func stop_at_goal() -> void:
	g.cancel_navigation(true)
	g.patrol_car.position=g.taxi.target()
	if g.taxi.phase=="home": g.patrol_car.rotation.y=g.parking.yaw(g.taxi.role)
	g.patrol_car.speed=0
	g.officer.position=g.patrol_car.position
	g.update_hud()
func drive_to_stop() -> bool:
	g.toggle_navigation()
	if not g.navigation.active: return false
	for n in range(30000):
		g.advance_traffic(0.05)
		g.apply_drive_controls(0.0,0.0,false,0.05)
		if not g.navigation.active:
			g.update_hud()
			return g.taxi.ready_at(g)
	var b: Node3D=g.patrol_car
	var d: Dictionary=g.roads.edge_pose(g.navigation.edge,g.navigation.s)
	var pos: Vector3=b.position.move_toward(d["position"],0.12)
	print("ROUTE_DEBUG ",g.navigation.edge," align=",g.navigation.aligning," nav_state=",g.navigation.state," pos=",b.position," next=",pos," road=",b.road_clear(pos,b.rotation.y)," blockers=",g.population.blocks_vehicle(pos,b.rotation.y))
	for c in g.cars:
		if b.overlaps(pos,b.rotation.y,c.node): print("CAR_BLOCKER ",c.id," ",c.state," ",c.node.position)
	return false
func arrive(label: String, actual:=false) -> bool:
	if actual:
		var ok:=drive_to_stop()
		check(ok,label+" actual road: "+str(g.patrol_car.position)+" → "+str(g.taxi.target())+" "+g.notice)
		return ok
	stop_at_goal()
	return g.taxi.ready_at(g)

func run():
	spawn_game()
	for n in range(3): await process_frame
	g.score=127
	g.career.balance=210
	g.career.elapsed=60
	g.save_profile()
	var cfg:=ConfigFile.new()
	check(cfg.load("user://patrol_profile.cfg")==OK,"fixture")
	cfg.erase_section("civilian_taxi")
	if cfg.has_section("profession"): cfg.erase_section("profession")
	cfg.erase_section("employment")
	cfg.save("user://patrol_profile.cfg")
	g.load_profile()
	check(g.career.balance==210 and g.taxi.jobs==0 and not g.taxi.active(),"RC2 without taxi")
	for role in ["taxi","medical","fire"]:
		go_to_base(role)
		check(g.walkable(g.officer.position),"base walkable "+role)
		check(not g.taxi_button.visible and not g.taxi.can_begin(g,role),"no job UI on shift "+role)
		g.taxi_action()
		g.taxi.start(g,role)
		check(not g.taxi.active() and not g.taxi.target_node.visible and not g.driving,"no handler opens jobs on shift "+role)
	# RC1 stored a police shift as active even during its civilian break.
	cfg.set_value("civilian_taxi","state",{"v":1,"jobs":7,"earned":345,"phase":"onboard","session":2})
	cfg.save("user://patrol_profile.cfg")
	g.load_profile()
	g.taxi.resume(g)
	g.taxi.service(g)
	check(g.taxi.jobs==7 and g.taxi.earned==345 and not g.taxi.active() and g.career.balance==210,"old overlapping slot closes with no new fare, keeps completed fares")
	g.taxi.restore({"v":1,"jobs":9,"earned":330,"phase":"onboard"},false)
	check(g.taxi.order()==g.taxi.START_ROUTES[4] and g.taxi.place_name()=="Стойка таксопарка","old legitimate ride keeps saved destination")
	g.taxi.restore({"v":2},true)
	g.stopped_car=0
	go_to_base("police")
	tap(g.workplace_button)
	check(g.profession=="police" and g.notice.contains("дело"),"unfinished police check blocks resignation")
	g.stopped_car=-1
	g.career.end_early()
	g.update_hud()
	choose("taxi")
	check(not g.career.active and not g.career.player_on_duty and g.career.elapsed==60,"police track preserved, taxi independent")
	var base_wallet: int=g.career.balance
	var old_xp: int=g.career.xp
	g.career.tick(48.0)
	g.career.register_event("case_correct",200)
	check(g.career.elapsed==60 and g.career.xp==old_xp and not g.dispatch_available(),"no police stats while taxi or rescue")
	tap(g.taxi_button)
	check(g.taxi.allowed(g) and g.driving and g.taxi.phase=="pickup","depot touch enters cab")
	check(not g.taxi.standby.visible and g.taxi.passenger.visible and not g.siren_button.visible and not g.dash.keys["flash"].visible,"taxi livery and waiting passenger")
	g.toggle_siren()
	g.dash.activate("flash")
	g.start_career_shift()
	g.taxi.start(g,"medical")
	check(g.taxi.role=="taxi" and not g.career.player_on_duty and not g.workplace_button.visible and not g.patrol_car.siren_on and not g.patrol_car.silent_beacons and not g.dispatch_available(),"mutual exclusion")
	var paid: int=0
	var total:=3 if all_roads else 13
	for trip in range(total):
		var fare:=int(g.taxi.order()[2])
		check(g.taxi.phase=="pickup","endless queue trip "+str(trip))
		if not arrive("taxi pickup %d"%trip,all_roads and trip!=0):
			quit(3)
			return
		if trip==0 and not all_roads:
			g.patrol_car.speed=2
			g.taxi.service(g)
			check(g.taxi.phase=="pickup" and g.career.balance==base_wallet,"moving cannot pick up")
			stop_at_goal()
			g.patrol_car.position.x=-g.patrol_car.position.x
			g.taxi.service(g)
			check(g.taxi.phase=="pickup","opposite curb cannot pick up")
			stop_at_goal()
		tap(g.taxi_button)
		check(g.taxi.phase=="onboard" and not g.taxi.passenger.visible and g.career.balance==base_wallet+paid,"pickup cannot pay")
		if not arrive("taxi destination %d"%trip,all_roads or trip==0):
			quit(4)
			return
		tap(g.taxi_button)
		paid+=fare
		check(g.taxi.jobs==trip+1 and g.taxi.earned==paid and g.career.balance==base_wallet+paid,"unique fare "+str(trip))
		if trip==1:
			var previous_jobs: int=g.taxi.jobs
			g.taxi.service(g)
			check(g.taxi.jobs==previous_jobs and g.career.balance==base_wallet+paid,"duplicate click cannot add money")
			if g.taxi.phase=="pickup": tap(g.taxi_button)
			var order: Array=g.taxi.order().duplicate()
			g.save_profile()
			g.queue_free()
			await process_frame
			spawn_game()
			g.load_profile()
			g.taxi.resume(g)
			check(g.taxi.phase=="onboard" and g.taxi.order()==order and g.driving,"mid-ride restart preserves route and checkout")
			check(g.career.wallet_history.back().get("kind")=="taxi" and g.career.balance==base_wallet+paid,"fare ledger and balance survived reload")
			# Complete the third ride from the restored state with the same real handlers.
			if not arrive("resumed third ride",all_roads): quit(5); return
			var third:=int(order[2])
			tap(g.taxi_button)
			paid+=third
			check(g.taxi.jobs==3 and g.career.balance==base_wallet+paid and g.taxi.phase=="pickup","3rd payout and fourth offer")
			break
	# After the third, use the next offer rather than falling into the old mandatory return.
	if not all_roads:
		var pairs: Dictionary={}
		for cursor in range(5,105):
			var p=g.taxi.START_ROUTES.size()
			var driver=g.taxi
			driver.jobs=cursor
			var next: Array=driver.order()
			check(next[0]!=next[1] and int(next[2])>0 and driver.jobs>=p,"no zero-length or invalid generated route")
			pairs[Vector2i(next[0],next[1])]=true
		check(pairs.size()==20,"all twenty ordered depot pairs rotate")
		g.taxi.jobs=3
		for trip in range(3,13):
			stop_at_goal()
			tap(g.taxi_button)
			var fare:=int(g.taxi.order()[2])
			stop_at_goal()
			tap(g.taxi_button)
			paid+=fare
			check(g.taxi.jobs==trip+1 and g.taxi.phase=="pickup" and g.career.balance==base_wallet+paid,"endless rotation "+str(trip+1))
	tap(g.enter_button)
	check(g.taxi.phase=="home","manual taxi handback")
	if not arrive("taxi base",all_roads): quit(6); return
	tap(g.taxi_button)
	check(not g.driving and not g.taxi.active() and g.score==127 and g.profession=="taxi","returns to cab base and score preserved")
	if all_roads and issues.is_empty(): print("TAXI_ALL_ROADS_OK live_traffic=48 return_to_depot=true rides=3")

	choose("medical")
	tap(g.taxi_button)
	tap(g.dispatch_request_button)
	for i in range(4): await process_frame
	tap(g.service_radio_controls[0])
	check(g.taxi.role=="medical" and g.taxi.phase=="pickup" and not g.taxi.public_services.stands["medical"].visible,"hospital checkout")
	check(not g.taxi.can_begin(g,"taxi") and not g.taxi.can_begin(g,"fire"),"medical locked to one job")
	if not arrive("medical pickup",all_roads): quit(7); return
	tap(g.taxi_button)
	check(g.taxi.phase=="onboard" and g.taxi.medical_jobs==0,"takes patient, no premature result")
	tap(g.enter_button)
	check(g.taxi.phase=="onboard" and not g.driving,"stopped exit preserves the patient")
	tap(g.enter_button)
	if not arrive("medical delivery",all_roads): quit(8); return
	tap(g.taxi_button)
	check(g.taxi.medical_jobs==1 and g.taxi.phase=="awaiting","medical completed and repeatable")
	tap(g.handback_button)
	if not arrive("return ambulance"): quit(9); return
	tap(g.taxi_button)
	check(not g.driving and g.taxi.public_services.stands["medical"].visible,"returns ambulance")

	choose("fire")
	tap(g.taxi_button)
	tap(g.dispatch_request_button)
	for i in range(4): await process_frame
	tap(g.service_radio_controls[0])
	check(g.taxi.role=="fire" and g.taxi.public_services.smoke.visible,"real fire depot and incident marker")
	if not arrive("fire response",all_roads): quit(10); return
	tap(g.taxi_button)
	check(g.taxi.phase=="working" and g.taxi.fire_jobs==0,"fire started but not complete")
	g.patrol_car.speed=2.0
	g.taxi.tick(g,8.0)
	check(g.taxi.work_remaining>3.9,"work does not progress while driving")
	stop_at_goal()
	g.taxi.tick(g,4.0)
	g.update_hud()
	tap(g.taxi_button)
	check(g.taxi.fire_jobs==1 and g.taxi.phase=="awaiting","fire dispatch completed and repeatable")
	tap(g.handback_button)
	if not arrive("fire station return",all_roads): quit(11); return
	tap(g.taxi_button)
	check(not g.driving and not g.taxi.active() and not g.taxi.public_services.smoke.visible,"returns fire vehicle")
	check(g.career.balance==base_wallet+paid+58,"emergency jobs earn separately")
	choose("police")
	check(not g.career.active and g.career.player_on_duty and not g.taxi_button.visible,"police rehire after handback")
	tap(g.shift_board_button)
	g.career.tick(1.0)
	check(g.career.elapsed==1.0,"new police shift can start at its base")
	g.save_profile()
	g.queue_free()
	await process_frame
	spawn_game()
	g.load_profile()
	g.taxi.resume(g)
	check(g.taxi.medical_jobs==1 and g.taxi.fire_jobs==1 and g.career.active and not g.taxi.active(),"all histories persist, none resume on new police shift")
	# Descendant guard: reject a stale 'dropoff' callback even if an old mod restores a conflicting phase.
	g.taxi.role="taxi"
	g.taxi.phase="onboard"
	g.taxi.vehicle_checked_out=true
	g.taxi.service(g)
	check(g.career.balance==base_wallet+paid+58 and g.navigation_goal().is_empty(),"cannot earn or route on police duty")
	if issues.is_empty():
		print("EVENING_TAXI_OK real_touch=true no_duty_jobs=true fares=",g.taxi.jobs," active_resume=true wallet=",paid)
		print("PUBLIC_SERVICES_OK medical=1 fire=1 actual_roads=",all_roads," mutual_exclusion=true legacy_preserved=true")
	quit(0 if issues.is_empty() else 12)
