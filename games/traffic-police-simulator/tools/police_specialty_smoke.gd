extends SceneTree
# Real main scene, touch controls and profile restart. The test only seeds rank,
# representative vehicle poses/evidence, and shift-end time.
var g
var failures:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if ok: return
	failures+=1
	printerr("POLICE_SPECIALTY_FAIL ",message)
func tap(b: Button) -> void:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"button unavailable "+str(b))
		return
	var center: Vector2=b.get_global_rect().get_center()
	check(g.hit_button(center)==b,"real button target "+b.text)
	for down in [true,false]:
		var input:=InputEventScreenTouch.new()
		input.index=23
		input.pressed=down
		input.position=g.ui.transform*center
		root.push_input(input,true)
func spawn() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
func restart() -> void:
	g.queue_free()
	await process_frame
	await process_frame
	spawn()
	for i in range(4): await process_frame
func near_desk() -> void:
	g.officer.position=g.STATION_POINT
	g.update_hud()
func radio() -> void:
	tap(g.dispatch_request_button)
	for i in range(6): await process_frame
func seed_case_target() -> void:
	# Keep 48 drivers advancing, without suggesting unrelated candidates in this fixed fixture.
	for row in g.cars: row.recheck_after=g.clock+500.0
	var car: Dictionary=g.cars[3]
	var lane: int=-1
	for e in g.roads.edges:
		if e.length<54.0 or Vector3(e.start).distance_to(g.STATION_POINT)>130.0: continue
		var good:=true
		for step in [15.,21.,27.,33.,39.,42.]:
			var pose: Dictionary=g.roads.edge_pose(int(e.id),step)
			if not g.patrol_car.road_clear(pose.position,pose.yaw) or not g.navigation.clear_pose(g.patrol_car,pose.position,pose.yaw,g.cars,g.population):
				good=false
				break
		if good and Vector3(g.roads.edge_pose(int(e.id),41.0).position).distance_to(g.STATION_POINT)>15.0:
			lane=int(e.id)
			break
	check(lane>=0,"no mapped lane with true free approach")
	car.edge=maxi(lane,0)
	car.s=41.0
	car.turning=false
	car.speed=0.0
	car.next_edge=-1
	car.yield_offset=0.0
	car.recheck_after=0.0
	g.clear_lane_change(car)
	g.update_car(car)
func run_call(expected: int,physical_road: bool) -> void:
	seed_case_target()
	near_desk()
	await radio()
	check(g.specialty_radio_button.visible and g.radio_menu_actions[0].visible,"profile and ordinary requests both present")
	tap(g.specialty_radio_button)
	check(g.dispatch.phase=="offered" and g.dispatch.kind==expected,"profile selected scenario "+str(expected)+" got "+str(g.dispatch.kind))
	if not g.dispatch.active(): return
	var money: int=g.career.balance
	var pre: int=g.career.specialty_premium()
	var serial: int=g.dispatch.serial
	check(g.radio_panel.visible and not g.dispatch_action_button.visible and not g.dispatch_cancel_button.visible and not g.overlay.incident_visible,"profile proposal stays only in the dispatcher, no detached action or premature route marker")
	check(g.radio_info.text.contains("%03d"%serial) and g.radio_info.text.contains(g.dispatch.incident_title()),"real profile serial and incident are displayed before accepting")
	var accept: Button=g.radio_menu_actions[0]
	tap(accept)
	check(not g.radio_panel.visible and g.dispatch.serial==serial,"separate real tap accepts exactly the shown request and dismisses radio")
	check(g.dispatch.phase=="enroute" and not g.navigation_goal().is_empty() and g.career.specialty_premium()==pre,"accept builds route without paying")
	var target: Node3D=g.cars[g.dispatch.target].node
	var direction: Vector3=g.roads.direction_vector(int(g.roads.edges[int(g.cars[g.dispatch.target].edge)].dir))
	var side: Vector3=g.roads.right_vector(int(g.roads.edges[int(g.cars[g.dispatch.target].edge)].dir))
	if physical_road:
		# Seed the patrol at a valid response approach, not directly at the call.
		# Traffic still uses the live lane and the player presses the normal controls.
		var lane: int=g.cars[g.dispatch.target].edge
		var pose: Dictionary=g.roads.edge_pose(lane,15.0)
		g.patrol_car.position=pose.position
		g.patrol_car.rotation.y=pose.yaw
		g.patrol_car.speed=0.0
		g.officer.position=g.patrol_car.position+Vector3(1.8,0.06,0).rotated(Vector3.UP,g.patrol_car.rotation.y)
		g.update_hud()
		tap(g.enter_button)
		check(g.driving,"actual patrol car entered for route")
		var origin: Vector3=g.patrol_car.position
		var traveled:=0.0
		g.dash.gear="D"
		g.dash.parked=false
		g.toggle_navigation()
		check(g.navigation.active,"road navigator starts using actual profile call target")
		for i in range(5600):
			g.advance_traffic(0.05)
			g.apply_drive_controls(0.0,0.0,false,0.05)
			traveled=origin.distance_to(g.patrol_car.position)
			if not g.navigation.active or (traveled>12.0 and g.patrol_car.position.distance_to(target.position)<14.0): break
		print("POLICE_SPECIALTY_ROAD traveled=",traveled," target_distance=",g.patrol_car.position.distance_to(target.position)," phase=",g.dispatch.phase)
		check(traveled>12.0 and g.patrol_car.position.distance_to(target.position)<18.0,"real road approach, no target teleport")
		g.cancel_navigation(true)
		g.patrol_car.speed=0.0
		g.update_hud()
		tap(g.enter_button)
		check(not g.driving,"normal safe exit from parked patrol")
		# Continue on foot using the normal field controller.
		var approach: Vector3=target.position+side*2.4
		g.yaw=0.0
		for i in range(70):
			var delta: Vector3=approach-g.officer.position
			if delta.length()<1.0: break
			g.move_officer(Vector2(delta.x,delta.z).normalized(),0.05,true)
		check(g.near_incident(),"actual vehicle + pedestrian route reaches profile scene")
	else:
		# Later rotation checks isolate dispatch/UI without repeating the road trip.
		g.officer.position=target.position+side*2.4-direction*1.0
	g.update_hud()
	for i in range(3): tap(g.dispatch_action_button)
	check(g.dispatch.phase=="decision","actual on-foot actions open applicable decision")
	if g.dispatch.phase!="decision": return
	tap(g.dispatch_report_buttons[0])
	for i in range(104): g.advance_traffic(0.05)
	check(not g.dispatch.active() and g.dispatch_log.size()>0 and g.dispatch_log.back().kind_id==expected,"normal journal proves which profile call completed")
	check(g.career.specialty_premium()==pre+g.CareerState.SPECIALTY_RATES[g.career.shift_specialty] and g.career.balance==money,"earned profile premium once, balance deferred")
	if not g.dispatch_log.is_empty():
		check(g.career.award_specialty("dispatch",int(g.dispatch_log.back().id),expected)==0,"same call cannot pay twice")

func intercept() -> void:
	for c in g.cars:
		c.red_light=false
		c.peak=0.0
	for delay in [false,true]:
		var car: Dictionary=g.cars[1 if not delay else 2]
		car.edge=0
		car.s=36.0 if not delay else 41.0
		car.turning=false
		car.next_edge=-1
		car.speed=0.0
		car.yield_offset=0.0
		car.peak=0.0
		car.recheck_after=0.0
		car.refuses_stop=true
		car.refused_once=false
		g.clear_lane_change(car)
		g.update_car(car)
		g.officer.position=car.node.position+Vector3(3.0,0.16,0)
		g.update_hud()
		await radio()
		tap(g.specialty_radio_button)
		check(g.selected<0 and not g.pursuit.active(),"hidden refusal alone is not a dispatch clue")
		car.peak=73.0
		await radio()
		tap(g.specialty_radio_button)
		check(g.selected==car.id and not g.pursuit.active() and g.notice.contains("скорости"),"observable speeding selects exact driver without imposing a chase")
		var before: int=g.career.specialty_premium()
		tap(g.stop_button)
		check(g.pursuit.active(),"real stop handler enters existing refusal/pursuit logic")
		if delay:
			g.update_pursuit(0.05)
			check(not g.pursuit.active() and g.stopped_car==int(car.id) and g.career.specialty_premium()==before+22,"real proximity surrender earns one profile premium")
			check(g.career.award_specialty("pursuit",g.driver_key(car))==0,"same driver cannot pay twice")
			# The unchanged custody handler resolves a refused stop before settlement.
			g.inspect_documents()
			for group in range(g.Rulebook.GROUPS.size()): g.run_check(group)
			g.charges.assign(g.Rulebook.actual(car))
			g.request_or_handoff("driver")
			g.update_field_support(5.0)
			g.request_or_handoff("driver")
			check(g.stopped_car<0,"ordinary checks and handoff close the stop")
		else:
			g.abort_pursuit()
			check(g.career.specialty_premium()==before,"failed chase does not earn")
			car.peak=0.0

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	var mode:=int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 1
	if mode==4:
		await legacy()
		return
	spawn()
	for i in range(4): await process_frame
	check(g.profession=="none" and not g.dispatch_request_button.visible,"unemployed no radio")
	g.request_specialty_work()
	check(not g.dispatch.active(),"no direct remote profile bypass")
	near_desk()
	tap(g.workplace_button)
	tap(g.shift_board_button)
	tap(g.career_button)
	tap(g.career_specialty_button)
	for i in [1,2,3]: check(g.specialty_buttons[i].disabled,"rank locks profile "+str(i))
	g.select_specialty(mode)
	check(g.career.specialty==0,"direct handler respects locked rank")
	g.career.reputation=80
	g.career.xp=1600
	g.career.promote()
	g.refresh_tablet()
	tap(g.specialty_buttons[mode])
	check(g.career.specialty==mode and g.career.shift_specialty==0 and g.career.shift_allowance==0,"plan applies only next shift")
	tap(g.tablet_close)
	await radio()
	check(not g.specialty_radio_button.visible and g.radio_menu_actions[0].visible,"general patrol has full regular radio, no premium shortcut")
	tap(g.radio_close_float)
	g.career.tick(g.CareerState.SHIFT_SECONDS)
	check(g.settle_career_if_ready(),"finish current general shift once")
	await restart()
	near_desk()
	check(g.career.specialty==mode and not g.career.active,"future assignment preserved by actual relaunch")
	tap(g.shift_board_button)
	check(g.career.shift_specialty==mode and g.career.shift_allowance==int(g.CareerState.SPECIALTIES[mode].allowance) and g.career.specialty_premium_enabled,"chosen profile starts at physical desk, rank and old allowance intact")
	var shift_wallet: int=g.career.balance
	if mode==3: await intercept()
	else:
		await run_call(6 if mode==1 else 3,mode==1)
		await run_call(0 if mode==1 else 4,false)
	var accrued: int=g.career.specialty_premium()
	var cursor: int=g.career.specialty_cursor
	var exact: int=int(g.CareerState.SPECIALTY_RATES[mode])*(1 if mode==3 else 2)
	check(accrued==exact and g.career.balance==shift_wallet,"real earned profile count and no pre-settlement pay")
	g.save_profile()
	await restart()
	check(g.career.specialty_premium()==accrued and g.career.specialty_cursor==cursor and g.career.balance==shift_wallet,"actual reload preserves cursor and exact earned rewards")
	var award_kind: String="pursuit" if mode==3 else "dispatch"
	var row_id: int=2 if mode==3 else int(g.dispatch_log.back().id)
	if mode==3 and not g.career.specialty_claims.is_empty(): row_id=String(g.career.specialty_claims.keys()[0]).split(":")[1].to_int()
	check(g.career.award_specialty(award_kind,row_id,6 if mode==1 else 3)==0,"first completion identity survives restart")
	var pending: int=g.career.projected_pay()
	g.career.tick(g.CareerState.SHIFT_SECONDS)
	check(g.settle_career_if_ready() and g.career.balance==shift_wallet+pending and g.career.statements.back().specialty_premium==accrued,"single native statement includes profile earnings")
	check(not g.settle_career_if_ready() and g.career.balance==shift_wallet+pending,"no duplicate statement")
	if failures==0: print("POLICE_SPECIALTY_OK mode=",mode," profile=",accrued," wallet=",g.career.balance)
	quit(0 if failures==0 else 1)


func legacy() -> void:
	spawn()
	for i in range(4): await process_frame
	near_desk()
	tap(g.workplace_button)
	var cfg:=ConfigFile.new()
	check(cfg.load("user://patrol_profile.cfg")==OK,"real profile exists before old-state fixture")
	var career: Dictionary=cfg.get_value("progression","state")
	for field in ["specialty_premium_v","specialty_cursor","specialty_claims"]: career.erase(field)
	career.merge({"xp":1800,"rank_index":6,"reputation":84,"balance":482,"shift_number":9,"shift_salary":275,"shift_pay_rank":5,
		"specialty":2,"shift_specialty":1,"shift_allowance":20,"elapsed":86.25,"active":true,"correct_cases":2,"calls_done":1,
		"pending_rewards":77,"earned_awards":["correct20"],"objective_kind":3},true)
	var old_statement: Dictionary={"shift":8,"salary":250,"quality":14,"rewards":20,"total":284}
	career["statements"]=[old_statement]
	cfg.set_value("progression","state",career)
	cfg.set_value("garage","state",{"selected":2,"engine":true,"brakes":true,"tires":true,"steering_upgrade":true})
	check(cfg.save("user://patrol_profile.cfg")==OK,"save legacy-era state for actual relaunch")
	await restart()
	check(g.career.rank_index==6 and g.career.xp==1800 and g.career.reputation==84 and g.career.balance==482,"legacy rank, XP, rep and wallet preserved")
	check(g.career.shift_number==9 and g.career.shift_salary==275 and g.career.shift_pay_rank==5 and g.career.shift_allowance==20 and g.career.pending_rewards==77,"legacy current shift terms exact")
	check(g.career.earned_awards.has("correct20") and g.career.statements.back().total==284 and g.fleet.selected==2 and g.fleet.brakes and g.fleet.engine and g.fleet.tires and g.fleet.steering_upgrade,"old medal, statement and all fleet inventory preserved")
	check(not g.career.specialty_premium_enabled and g.career.specialty==2 and g.career.shift_specialty==1 and g.career.award_specialty("dispatch",1,6)==0,"no retro-credit or change to in-progress legacy conditions")
	var cash: int=g.career.balance
	g.career.tick(g.CareerState.SHIFT_SECONDS)
	check(g.settle_career_if_ready() and g.career.statements.back().specialty_premium==0 and g.career.balance>cash,"old statement settles without invented premium")
	near_desk()
	tap(g.shift_board_button)
	check(g.career.shift_specialty==2 and g.career.specialty_premium_enabled and g.career.shift_allowance==30,"NEW next shift enables actual premium")
	check(g.career.award_specialty("dispatch",200,6)==0 and g.career.award_specialty("pursuit",200)==0,"other profiles' work does not receive profile premium")
	for i in range(3): check(g.career.award_specialty("dispatch",220+i,3)==18,"each unique true token earns expected rate")
	check(g.career.award_specialty("dispatch",250,4)==0 and g.career.specialty_premium()==54,"per-shift cap fixed")
	var expected: int=g.career.balance
	g.save_profile()
	await restart()
	check(g.career.specialty_premium()==54 and g.career.balance==expected and g.career.award_specialty("dispatch",270,2)==0,"cap and unearned wallet maintained by load")
	if failures==0: print("POLICE_SPECIALTY_LEGACY_OK rank=true terms=true fleet=true cap=true")
	quit(0 if failures==0 else 1)
