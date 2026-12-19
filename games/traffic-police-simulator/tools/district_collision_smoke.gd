extends SceneTree
# Production world and real touch controls, disposable profile only.
var g
var failures:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if ok: return
	failures+=1
	printerr("DISTRICT_COLLISION_FAIL ",message)
func tap(b: Button) -> void:
	check(b.is_visible_in_tree() and not b.disabled,"available touch: "+b.text)
	var center: Vector2=b.get_global_rect().get_center()
	check(g.hit_button(center)==b,"correct touch owner: "+b.text)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=3
		e.pressed=down
		e.position=g.ui.transform*center
		root.push_input(e,true)
func carve_fixture() -> int:
	# These two vehicles are deliberately seeded on actual same-direction asphalt;
	# event itself may not move them. The other 46 keep their real schedules.
	for e in g.roads.edges:
		if e.lane!=1 or e.length<54.0 or not g.zone_events.passing_lane_open(int(e.id)): continue
		var forward: Vector3=g.roads.direction_vector(int(e.dir))
		var right: Vector3=g.roads.right_vector(int(e.dir))
		var center: Vector3=Vector3(e.start)+forward*29.0
		if center.distance_to(g.officer.position)>92.0 or center.distance_to(g.patrol_car.position)<20.0: continue
		if not g.zone_events.crash_witness(center,forward,right).is_finite(): continue
		var clear:=true
		for c in g.cars:
			if c.id not in [1,2,3] and c.edge in [e.id,g.roads.parallel(e.id)] and absf(float(c.s)-29.0)<19.0:
				clear=false
				break
		if not clear: continue
		for id in [1,2]:
			var c: Dictionary=g.cars[id]
			c.edge=e.id
			c.s=35.0 if id==1 else 23.0
			c.turning=false
			c.speed=0.0
			c.next_edge=-1
			c.recheck_after=0.0
			c.yield_offset=0.0
			g.clear_lane_change(c)
			g.update_car(c)
		return int(e.id)
	return -1
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	var mode: String=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "expiry"
	var mode_route: bool=mode=="natural"
	if mode_route:
		g.officer.position=Vector3(-4.0,0.16,-153.0) # enter the northern ring road neighborhood
		var steps:=0
		while g.zone_events.crash_district.is_empty() and steps<10800:
			g.advance_traffic(0.05)
			steps+=1
			if steps%20==0:
				# Exercise actual rare scan with real untouched city traffic.
				g.zone_events.tick(0.0,true)
		print("DISTRICT_COLLISION_NATURAL steps=",steps," district=",g.zone_events.crash_district)
		check(not g.zone_events.crash_district.is_empty(),"a real pair appears without relocating traffic")
		quit(0 if failures==0 else 1)
		return
	check(g.profession=="none","unemployed startup")
	if mode=="radio":
		g.officer.position=g.STATION_POINT
		g.update_hud()
		tap(g.workplace_button)
		tap(g.shift_board_button)
		check(g.profession=="police" and g.career.active,"hired through controls and checked in")
	g.officer.position=Vector3(-4.0,0.16,-149.0) # deterministic player position on the way to the perimeter
	var seeded:=carve_fixture()
	check(seeded>=0,"mapped road fixture with open parallel lane and safe witness")
	if seeded<0: quit(1); return
	var front_before: Transform3D=g.cars[1].node.transform
	var rear_before: Transform3D=g.cars[2].node.transform
	check(g.zone_events.try_crash(),"reserve same two traffic vehicles")
	if g.zone_events.crash_district.is_empty(): quit(1); return
	var district: String=g.zone_events.crash_district
	var row: Dictionary=g.zone_events.running[district]
	check(row.edge==seeded and row.front==1 and row.rear==2,"found correct pair without spawning substitute cars")
	check(g.cars[1].node.transform==front_before and g.cars[2].node.transform==rear_before,"stop in place; no clipping or relocation")
	check(g.cars[1].state=="incident" and g.cars[2].state=="incident" and row.damage.is_visible_in_tree() and row.witness.is_visible_in_tree(),"two blocked cars, visible damaged bumper, roadside witness")
	check(g.cars[1].plate!=g.cars[2].plate and row.damage.get_child_count()==4 and row.amber.emission_enabled and row.amber.emission.r>row.amber.emission.g and row.amber.emission.g>row.amber.emission.b,"separate existing plates, bent trim and two orange hazard lamps")
	g.zone_events.tick(0.03,false)
	var bright: float=row.amber.emission_energy_multiplier
	g.zone_events.tick(0.49,false)
	check(bright>1.0 and row.amber.emission_energy_multiplier<0.5,"orange hazard emits visibly different phases")
	check(g.cars.size()==48 and g.population.people.size()==70 and g.social.mounted_count()==30 and g.social.people.size()==36,"48 traffic, 70 crossing walkers, 30 established social slots retained")
	check(g.RoadNetwork.roadside_clear(row.witness.position,0.50) and g.city_space.foot_open(row.witness.position,0.5),"witness outside lanes with actual walk clearance")
	check(not g.foot_body_clear(row.witness.position,row.witness.position),"witness is a real soft body to the pedestrian controller")
	var passing: int=g.roads.parallel(row.edge)
	check(passing>=0 and g.zone_events.queue_pressure({"edge":passing,"s":row.rear_s-12.0,"turning":false})==1.0,"parallel route unaffected")
	check(g.zone_events.queue_pressure({"edge":row.edge,"s":row.rear_s-12.0,"turning":false})<1.0,"only local approaching traffic slows")
	check(not g.zone_events.try_crash(),"at most one collision across all districts")
	var witness: Node3D=row.witness
	var damage: Node3D=row.damage
	var marker: Node3D=row.marker
	if mode=="radio":
		tap(g.dispatch_request_button)
		for i in range(6): await process_frame
		tap(g.radio_menu_actions[0])
		check(g.radio_panel.visible and g.dispatch.phase=="offered" and g.dispatch.target==1 and g.incident_secondary==2,"radio shows an offer for the same two real cars")
		tap(g.radio_menu_actions[0])
		check(not g.radio_panel.visible and g.dispatch.phase=="enroute","accept exact incident in the same radio, then return to the world")
		var stop: Vector3=front_before.origin
		var right: Vector3=g.roads.right_vector(int(g.roads.edges[row.edge].dir))
		g.officer.position=stop+right*2.3
		g.update_hud()
		for n in range(3): tap(g.dispatch_action_button)
		check(g.dispatch.phase=="decision" and g.dispatch.participant_count()==2 and not g.dispatch_report_buttons[1].visible,"existing exact 2-car single decision")
		tap(g.dispatch_report_buttons[0])
		check(g.dispatch.phase=="service" and is_instance_valid(witness),"normal road response path owns witness")
		g.zone_events.tick(g.zone_events.CRASH_DURATION+1.0,false)
		check(not g.zone_events.crash_district.is_empty() and g.dispatch.active(),"active police case survives ordinary event expiry")
		for i in range(110): g.advance_traffic(0.05)
		check(not g.dispatch.active() and g.dispatch_log.back().participants==2 and g.dispatch_log.back().second_plate==g.cars[2].plate,"journal records exactly both plates")
		check(g.dispatch_bonus==160 and g.dispatch_done==1,"one legitimate outcome and once-only reward")
		check(g.cars[1].state=="impounded" and g.cars[2].state=="impounded","correct clearance ownership")
	else:
		check(not g.zone_events.adopt_crash() and not g.dispatch.active(),"unemployed cannot adopt police incident")
		var passer: Dictionary=g.cars[3]
		passer.edge=passing
		passer.s=20.0
		passer.turning=false
		passer.next_edge=-1
		passer.speed=8.0
		passer.yield_offset=0.0
		g.clear_lane_change(passer)
		g.update_car(passer)
		var passed:=false
		for step in range(63):
			g.advance_traffic(0.05)
			if passer.edge==passing and not passer.turning and passer.s>float(g.cars[1].s)+2.0:
				passed=true
				break
		print("PASSING observed=",passed," passer=",passer.s," edge=",passer.edge," wanted=",passing," blocked=",g.leader_limit(passer)," nearest=",g.first_on_edge(passing,3)," state=",passer.state," speed=",passer.speed)
		check(passed and g.cars[1].node.transform==front_before and g.cars[2].node.transform==rear_before,"real parallel traffic drives past, two incident bodies stay put")
		var left: float=float(row.until)-g.zone_events.clock
		g.zone_events.tick(left-0.5,false)
		check(row.label.modulate.a<0.2,"last-seconds marker fades")
		g.zone_events.tick(0.6,false)
		check(g.cars[1].state=="drive" and g.cars[2].state=="drive","unattended expiration releases both vehicles")
		check(g.zone_events.queue_pressure({"edge":row.edge,"s":row.rear_s-12.0,"turning":false})==1.0,"no persistent slowdown")
	check(g.zone_events.crash_district.is_empty() and not g.zone_events.running.has(district),"no event/reservation leak")
	check(float(g.zone_events.blocked_until.get(district,0.0))>g.zone_events.clock+80.0,"district cooldown starts after cleanup")
	check(not g.moving_contacts.has(witness),"witness collider removed before freeing")
	await process_frame
	await process_frame
	check(not is_instance_valid(witness) and not is_instance_valid(damage) and not is_instance_valid(marker),"all temporary nodes freed")
	if failures==0: print("DISTRICT_COLLISION_OK ",mode)
	quit(0 if failures==0 else 1)
