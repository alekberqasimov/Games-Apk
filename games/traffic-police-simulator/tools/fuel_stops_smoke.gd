extends SceneTree
var g
var issues: Array[String]=[]
const PROFILE := "user://patrol_profile.cfg"

func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")

func require(ok: bool,reason: String) -> void:
	if not ok:
		issues.append(reason)
		printerr("FUEL_WORLD_FAIL ",reason)

func tap(button: Button) -> void:
	if not is_instance_valid(button) or not button.visible or button.disabled or g.hit_button(button.get_global_rect().get_center())!=button:
		require(false,"real HUD control unavailable: "+str(button))
		return
	var p: Vector2=g.ui.transform*button.get_global_rect().get_center()
	for state in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=38; e.position=p; e.pressed=state
		root.push_input(e,true)

func load_game() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)

func drive_to_pump(i: int) -> void:
	var stop: Vector3=g.fuel_stops.site_position(i)
	var site: Dictionary=g.fuel_stops.SITES[i]
	var start:=Vector3(float(site.bank)+3.25*float(site.side),0.08,stop.z+13.8)
	g.patrol_car.position=start
	g.patrol_car.rotation.y=0.0
	g.patrol_car.speed=0.0
	g.officer.position=start
	for n in range(230):
		var pos: Vector3=g.patrol_car.position
		if pos.z<stop.z+0.40: break
		var ahead:=maxf(stop.z-.40,pos.z-1.85)
		var desired_x:=lerpf(start.x,stop.x,smoothstep(0.0,12.5,start.z-ahead))
		var point:=Vector3(desired_x,pos.y,ahead)
		var d:=point-pos
		var desired_yaw:=atan2(-d.x,-d.z)
		var steering:=clampf(wrapf(float(g.patrol_car.rotation.y)-desired_yaw,-PI,PI)*2.9,-1.0,1.0)
		g.step_driver_input(Vector2(steering,-0.132),0.05)
	for n in range(20): g.apply_drive_controls(0,0,true,0.05)
	require(start.distance_to(g.patrol_car.position)>12,"drove actual approach, not a position teleport")
	require(g.fuel_stops.pump_for_car()==i,"physically reached marked pump bay "+str(g.patrol_car.position))
	require(absf(g.patrol_car.speed)<0.42,"stopped after approach")

func walk_toward(point: Vector3,max_steps:=900) -> bool:
	for i in range(max_steps):
		var d: Vector3=point-g.officer.position
		d.y=0.0
		if d.length()<0.30: return true
		var local:=d.normalized().rotated(Vector3.UP,-g.yaw)
		g.move_officer(Vector2(local.x,local.z),0.04,true)
	return g.officer.position.distance_to(point)<0.70

func run() -> void:
	if FileAccess.file_exists(PROFILE):
		require(false,"test profile must be separate/fresh")
		quit(3)
		return
	load_game()
	for i in range(5): await process_frame
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and String(args[0]) in ["taxi","medical","fire"]:
		await service(String(args[0]))
		return
	require(g.profession=="none" and not g.fuel_button.visible,"fresh player cannot refuel remotely")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.workplace_button)
	tap(g.shift_board_button)
	g.officer.position=g.patrol_car.position+Vector3(-1.75,0.08,0.4)
	g.update_hud()
	tap(g.enter_button)
	require(g.career.active and g.driving,"real world employee shift and car")
	for i in range(3):
		var p: Vector3=g.fuel_stops.site_position(i)
		require(g.patrol_car.road_clear(p,0.0) and g.walkable(g.fuel_stops.kiosk(i)+Vector3(0,0,1.15)), "pump access %d"%i)
	require(g.overlay.fuel_points.size()==3,"three visible minimap pins")
	var stop: Vector3=g.fuel_stops.site_position(0)
	g.patrol_car.position=Vector3(3.25,0.08,7.0)
	g.patrol_car.rotation.y=0.0
	g.career.balance=100
	g.fuel_stops.set_level(12)
	for idx in [1,2]:
		drive_to_pump(idx)
		g.update_hud()
		require(g.fuel_button.visible and g.fuel_button.text.contains("AZN"),"live quote at matching pump %d"%idx)
	g.patrol_car.position=Vector3(3.25,0.08,7.0)
	g.patrol_car.rotation.y=0.0
	g.fuel_stops.set_level(12)
	var initial_cash: int=g.career.balance
	g.dash.activate("fill")
	require(g.fuel_stops.level()==12 and g.career.balance==initial_cash,"old remote-free-refill path fenced")
	drive_to_pump(0)
	require(g.fuel_stops.level()<11.98 and g.fuel_stops.level()>11.5,"consumption follows actual distance")
	g.update_hud()
	require(g.fuel_button.visible and g.fuel_button.text.contains("AZN"),"quote shown on driving HUD beside pump")
	var due: int=g.fuel_stops.bill(0).fee
	tap(g.fuel_button)
	require(is_equal_approx(g.fuel_stops.level(),45.0) and g.career.balance==initial_cash-due,"actual refuel and exact paid wallet")
	var entry: Dictionary=g.career.wallet_history.back()
	require(entry.kind=="expense" and int(entry.amount)==-due and entry.description.contains("Северная"),"native paid receipt in same ledger")
	tap(g.fuel_button)
	require(g.career.balance==initial_cash-due,"no repeat payment for full tank")
	var paid_balance: int=g.career.balance
	g.career.balance=3
	g.fuel_stops.set_level(10)
	g.update_hud()
	tap(g.fuel_button)
	require(g.fuel_stops.level()>10 and g.fuel_stops.level()<45 and g.career.balance==0,"partial pump sale uses only available budget")
	var no_cash_level: float=g.fuel_stops.level()
	tap(g.fuel_button)
	require(g.fuel_stops.level()==no_cash_level and g.career.balance==0,"zero budget does not fabricate a refill")
	g.career.balance=paid_balance
	g.fuel_stops.set_level(45)
	g.fuel_stops.set_level(1.2,"taxi")
	g.fuel_stops.set_level(9.0,"personal")
	g.fuel_stops.set_level(7.0,"medical")
	require(g.fuel_stops.level()==45.0 and g.fuel_stops.level("taxi")==1.2,"different role tanks don't bleed")
	g.fuel_stops.set_level(0)
	var place:=stop+Vector3(-6.9,0,7.0)
	g.patrol_car.position=place
	g.officer.position=place
	g.patrol_car.rotation.y=0.0
	g.patrol_car.speed=0.0
	g.update_hud()
	g.toggle_navigation()
	require(not g.navigation.active,"empty tank cannot enable autopilot")
	require(g.navigation.start(g.roads,g.patrol_car),"fixture can arm controller independently")
	g.apply_drive_controls(0.0,0.0,false,0.05)
	require(not g.navigation.active and g.patrol_car.position==place,"empty tank also cancels already-running autopilot")
	for i in range(11):
		g.step_driver_input(Vector2(0,-1),0.05)
		g.step_driver_input(Vector2(0,1),0.05)
	g.recover_patrol_car()
	require(g.patrol_car.position==place and g.patrol_car.speed==0.0,"no pedal, reverse or lane reset movement empty")
	tap(g.fuel_button)
	require(g.fuel_stops.foot_recovery and not g.driving,"safe native exit to walk for canister")
	var kiosk: Vector3=g.fuel_stops.kiosk(0)
	var walk_ent:=Vector3(stop.x,0.14,kiosk.z+2.4)
	require(walk_toward(walk_ent),"walk across actual physical forecourt")
	var stable_pos:=kiosk+Vector3(-.55,0,1.06)
	require(walk_toward(stable_pos),"walk to pump")
	g.update_hud()
	require(g.fuel_stops.pump_for_walker()==0 and g.fuel_button.text.contains("Канистра"),"canister purchase only on foot at pump")
	var can_price:=ceili(float(g.fuel_stops.SITES[0].price)*5.0)
	tap(g.fuel_button)
	require(g.fuel_stops.cans.get("police0",0.0)==5.0 and g.career.balance==paid_balance-can_price,"real canister debit")
	tap(g.fuel_button)
	require(g.career.balance==paid_balance-can_price,"duplicate canister tap blocked")
	# The body itself blocks direct intersections; approach the side door.
	var door:=place+Vector3(2.1,0,0)
	require(walk_toward(door,1200),"walk back to stranded vehicle")
	g.update_hud()
	tap(g.fuel_button)
	require(g.driving and g.patrol_car.position==place and g.fuel_stops.level()==5.0 and not g.fuel_stops.cans.has("police0"),"canister poured; original vehicle resumed without teleport")
	g.fuel_stops.set_level(0.0)
	g.patrol_car.position=g.parking.pose("police")
	g.patrol_car.rotation.y=g.parking.yaw("police")
	g.patrol_car.speed=0.0
	g.enter_exit_vehicle()
	require(g.employment.vehicle_returned(g),"empty tank never vetoes legal handback / resignation")
	g.save_profile()
	g.queue_free()
	await process_frame
	load_game()
	for i in range(4): await process_frame
	require(g.fuel_stops.level("police0")==0.0 and g.fuel_stops.level("taxi")==1.2 and g.fuel_stops.level("personal")==9.0,"explicit zero and other fleet tanks survive reload")
	require(g.career.balance==paid_balance-can_price,"wallet and receipt persist")
	var cfg:=ConfigFile.new()
	require(cfg.load(PROFILE)==OK,"actual cfg readable")
	cfg.erase_section("fuel_stops")
	cfg.set_value("vehicle","fuel",0.0)
	cfg.save(PROFILE)
	g.load_profile()
	require(g.fuel_stops.level("police0")>=5.0 and g.fuel_stops.level("police0")<6.0,"old cosmetic empty gauge migrates into a once-only starter reserve")
	if issues.is_empty(): print("FUEL_WORLD_OK pumps=3 real_drive=true real_touch=true paid=true empty_fence=true roadside_walk=true returned_empty=true distinct_tanks=true migration=true")
	quit(0 if issues.is_empty() else 1)


func service(role: String) -> void:
	g.officer.position=g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	tap(g.taxi_button)
	if role!="taxi":
		tap(g.dispatch_request_button)
		for i in range(4): await process_frame
		tap(g.service_radio_controls[0])
	require(g.profession==role and g.taxi.allowed(g) and g.driving and g.taxi.phase=="pickup","actual city hire and live role dispatch")
	var phase: String=g.taxi.phase
	var assignment: Vector3=g.taxi.target()
	var stop: Vector3=g.fuel_stops.site_position(0)
	g.patrol_car.position=stop
	g.officer.position=stop
	g.patrol_car.rotation.y=0.0
	g.patrol_car.speed=0.0
	g.career.balance=0
	g.fuel_stops.set_level(0)
	g.update_hud()
	require(g.fuel_button.text.contains("Пешком"),"no cash at empty pump still has rescue action")
	tap(g.fuel_button)
	require(not g.driving and g.fuel_stops.foot_recovery and g.taxi.allowed(g),"empty fleet checkout stays intact while walking")
	var kiosk: Vector3=g.fuel_stops.kiosk(0)
	if g.fuel_stops.pump_for_walker()<0:
		var p: Vector3=g.officer.position
		require(walk_toward(Vector3(p.x,p.y,p.z+4.0)),"walk around body end")
		require(walk_toward(Vector3(kiosk.x,kiosk.y,kiosk.z+3.0)),"walk to reserve collection")
	g.update_hud()
	require(g.fuel_button.text.contains("Резерв"),"reserve prioritized near pump even if near own car")
	tap(g.fuel_button)
	require(g.fuel_stops.cans.get(role,0.0)==2.0 and g.career.balance==0,"non-spendable reserve only while cashless and empty")
	if g.officer.position.distance_to(stop)>5.1:
		require(walk_toward(stop+Vector3(1.9,0.08,2.7)),"approach cab door")
	g.update_hud()
	tap(g.fuel_button)
	require(g.driving and g.patrol_car.position==stop and g.fuel_stops.level()==2.0 and not g.fuel_stops.cans.has(role),"resumes original role cab and pours reserve once")
	require(g.taxi.allowed(g) and g.taxi.phase==phase and g.taxi.target()==assignment,"job and assignment unaffected by recovery")
	require(g.fuel_stops.level("personal")==45.0 and g.fuel_stops.level("police0")==45.0,"stranded service level isolated from nonservice vehicles")
	if issues.is_empty(): print("FUEL_SERVICE_OK role="+role+" live_job=true cashless_pump_recovery=true same_car=true")
	quit(0 if issues.is_empty() else 1)
