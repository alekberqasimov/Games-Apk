extends SceneTree
# Exercise the real touch path; all persistence goes to an isolated test profile.
var g
var issues: Array[String]=[]
func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	call_deferred("run")
func check(v: bool,m: String) -> void:
	if not v:
		printerr("TAXI_FAIL ",m)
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
func stop_at_goal() -> void:
	g.cancel_navigation(true)
	g.patrol_car.position=g.taxi.target()
	g.patrol_car.speed=0
	g.officer.position=g.patrol_car.position
	g.update_hud()
func drive_to_stop() -> bool:
	# No synthetic position changes during this journey.
	g.toggle_navigation()
	if not g.navigation.active: return false
	for n in range(30000):
		g.advance_traffic(0.05)
		g.apply_drive_controls(0.0,0.0,false,0.05)
		if not g.navigation.active:
			g.update_hud()
			return g.taxi.ready_at(g)
	return false
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for n in range(3): await process_frame
	# Simulate an unmodified RC2 profile with no taxi section.
	g.score=127
	g.career.balance=210
	g.career.elapsed=60
	g.save_profile()
	var cfg:=ConfigFile.new()
	check(cfg.load("user://patrol_profile.cfg")==OK,"fixture")
	cfg.erase_section("civilian_taxi")
	cfg.save("user://patrol_profile.cfg")
	g.load_profile()
	check(g.career.balance==210 and g.taxi.jobs==0 and not g.taxi.active(),"RC2 defaults")
	g.officer.position=g.EveningTaxi.DEPOT
	g.update_hud()
	g.stopped_car=0
	g.update_hud()
	check(g.taxi_button.disabled,"cannot abandon personal stop")
	g.stopped_car=-1
	g.update_hud()
	tap(g.taxi_button)
	check(g.taxi.active() and g.driving and g.taxi.phase=="pickup","depot touch enters cab")
	check(not g.taxi.standby.visible and g.taxi.passenger.visible and not g.siren_button.visible and not g.dash.keys["flash"].visible,"civilian cab and waiting passenger")
	g.toggle_siren()
	g.dash.activate("flash")
	check(not g.patrol_car.siren_on and not g.patrol_car.silent_beacons and not g.dispatch_available(),"no police privileges")
	g.update_career(5.0)
	check(g.career.elapsed==60 and g.career.balance==210 and g.career.civilian_break,"unpaid break")
	stop_at_goal()
	tap(g.taxi_button)
	check(g.taxi.phase=="onboard" and not g.taxi.passenger.visible and g.career.balance==210,"pickup not payout")
	tap(g.enter_button)
	check(g.taxi.phase=="onboard","cannot cancel passenger for money")
	# Navigate the entire first paid journey with the real traffic and vehicle controller.
	g.toggle_navigation()
	check(g.navigation.active,"route starts from depot curb")
	var k:=0
	while g.navigation.active and k<18000:
		g.advance_traffic(0.05)
		g.apply_drive_controls(0.0,0.0,false,0.05)
		k+=1
	g.update_hud()
	check(g.taxi.ready_at(g),"arrives at correct side of clock square: "+str(g.patrol_car.position)+" k="+str(k))
	if not g.taxi.ready_at(g):
		quit(3)
		return
	tap(g.taxi_button)
	check(g.taxi.jobs==1 and g.taxi.earned==18 and g.career.balance==228,"single payout")
	tap(g.taxi_button)
	check(g.taxi.phase=="onboard" and g.career.balance==228,"next passenger, no duplicate payout")
	g.save_profile()
	g.queue_free()
	await process_frame
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.load_profile()
	g.taxi.resume(g)
	check(g.taxi.phase=="onboard" and g.taxi.jobs==1 and g.career.balance==228 and g.driving,"resume active fare")
	if "--all-taxi-roads" in OS.get_cmdline_user_args():
		check(drive_to_stop(),"resume-to-pub route: "+str(g.patrol_car.position))
		if not g.taxi.ready_at(g): quit(6); return
		tap(g.taxi_button)
		tap(g.taxi_button)
		check(drive_to_stop(),"pub-to-station route: "+str(g.patrol_car.position))
		if not g.taxi.ready_at(g): quit(6); return
		tap(g.taxi_button)
		check(drive_to_stop(),"station-to-depot route: "+str(g.patrol_car.position))
		if not g.taxi.ready_at(g): quit(6); return
		tap(g.taxi_button)
		check(g.taxi.earned==82 and not g.taxi.active(),"all three real routes")
		if issues.is_empty(): print("TAXI_ALL_ROADS_OK live_traffic=48 return_to_depot=true")
		quit(0 if issues.is_empty() else 6)
		return
	# Other curb interactions: wrong side/distant and moving cannot pay; then three-trip return.
	g.patrol_car.position=Vector3(-7.2,0.08,42)
	g.update_hud()
	check(g.taxi_button.disabled,"wrong curb")
	stop_at_goal()
	g.patrol_car.speed=2
	g.update_hud()
	check(g.taxi_button.disabled,"moving")
	stop_at_goal()
	tap(g.taxi_button)
	stop_at_goal()
	tap(g.taxi_button)
	stop_at_goal()
	tap(g.taxi_button)
	check(g.taxi.phase=="home" and g.taxi.earned==82 and g.career.balance==292,"3 distinct fares")
	stop_at_goal()
	tap(g.taxi_button)
	check(not g.taxi.active() and not g.driving and g.taxi.standby.visible and g.career.active and g.score==127,"returns to unchanged patrol")
	g.career.tick(1.0)
	check(g.career.elapsed==61 and not g.career.civilian_break,"police clock resumes")
	g.update_hud()
	tap(g.taxi_button)
	check(g.taxi.active() and g.taxi.phase=="pickup","replay")
	tap(g.enter_button)
	stop_at_goal()
	tap(g.taxi_button)
	g.career.active=false
	g.update_hud()
	tap(g.taxi_button)
	check(g.taxi.active() and not g.career.active,"eligible after completed police shift too")
	if issues.is_empty():
		print("EVENING_TAXI_OK legacy=true real_touch=true fares=3 wallet=82 return=true replay=true first_trip_ticks=",k)
	quit(0 if issues.is_empty() else 4)
