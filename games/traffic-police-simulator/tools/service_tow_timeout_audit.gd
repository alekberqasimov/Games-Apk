extends SceneTree
# Real mobile input, profile and road runtime; fixtures choose short valid incidents but never move the crew.
var g
var errors: Array[String]=[]
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if not ok:
		errors.append(message)
		printerr("SERVICE_RADIO_FAIL ",message)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"unavailable "+b.text)
		return
	var p: Vector2=b.get_global_rect().get_center()
	check(g.hit_button(p)==b,"touch target "+b.text)
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=7
		ev.position=g.ui.transform*p
		ev.pressed=down
		root.push_input(ev,true)
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	var role:=String(OS.get_cmdline_user_args()[0])
	var cmd:=String(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size()>1 else ""
	check(g.profession=="none" and not g.dispatch_request_button.visible,"unemployed cannot see radio")
	g.toggle_radio_panel()
	check(not g.radio_panel.visible and not g.service_radio.choice(),"unemployed cannot use handler")
	if role=="taxi":
		g.officer.position=g.taxi.base_for(role)
		g.update_hud()
		tap(g.workplace_button)
		tap(g.taxi_button)
		check(g.profession=="taxi" and g.taxi.phase=="pickup" and not g.dispatch_request_button.visible,"taxi has no emergency channels")
		g.toggle_radio_panel()
		check(not g.radio_panel.visible and not g.service_radio.choice(),"taxi cannot use handler")
		if errors.is_empty(): print("SERVICE_RADIO_OK role=taxi gated=true")
		quit(0 if errors.is_empty() else 1)
		return
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	check(g.profession==role and not g.dispatch_request_button.visible,"employed radio hidden before shift")
	if role=="police":
		tap(g.shift_board_button)
		g.officer.position=Vector3(8.9,0.13,-48.0)
		g.custody_actor.position=g.officer.position+Vector3(0.65,0,1.2)
		if cmd.is_empty():
			check(g.custody.begin("citizen",g.PoliceRecords.citizen_profile(31),1,true,true),"real custody fixture")
			g.custody_actor.show()
		elif cmd=="case":
			g.officer.position=Vector3(8.9,0.13,-21.0)
			check(g.zone_events.try_start(0),"visible district event selected as real target")
	else:
		if role=="medical": g.taxi.medical_jobs=1 # existing pub stop
		tap(g.taxi_button)
		check(g.taxi.phase=="awaiting" and g.navigation_goal().is_empty(),"own dispatch unaccepted cannot route: "+g.taxi.phase+" | "+g.notice+" "+str(g.navigation_goal()))
	g.update_hud()
	tap(g.dispatch_request_button)
	for i in range(4): await process_frame
	check(g.radio_panel.visible and (g.radio_service_info.text if role=="police" else g.radio_info.text).contains(String(g.service_radio.ROLE_NAMES[role])),"own header and player status")
	if role!="police":
		tap(g.service_radio_controls[0])
		check(g.taxi.phase=="pickup" and not g.radio_panel.visible,"own dispatch accepted by touch")
		tap(g.dispatch_request_button)
		for i in range(4): await process_frame
	if role=="police" or not cmd.is_empty():
		var scroll: Rect2=g.radio_scroll.get_global_rect()
		var row: Button=g.service_radio_controls[1] if cmd.is_empty() else g.service_command_buttons[cmd]
		for j in range(12):
			if scroll.grow(-8).has_point(row.get_global_rect().get_center()): break
			var start: Vector2=scroll.get_center()+Vector2(0,scroll.size.y*0.26)
			var end: Vector2=scroll.get_center()-Vector2(0,scroll.size.y*0.26)
			var e:=InputEventScreenTouch.new()
			e.index=98; e.position=g.ui.transform*start; e.pressed=true
			root.push_input(e,true)
			var drag:=InputEventScreenDrag.new()
			drag.index=e.index; drag.position=g.ui.transform*end
			root.push_input(drag,true)
			e.position=drag.position; e.pressed=false
			root.push_input(e,true)
			await process_frame
		check(scroll.has_point(row.get_global_rect().get_center()),"police aid reachable by swipe")
	var parked_blocker:=Node3D.new()
	g.add_child(parked_blocker)
	parked_blocker.position=g.parking.pose(role,1)
	parked_blocker.rotation.y=g.parking.yaw(role)
	g.parked_bodies.append(parked_blocker)
	check(not g.service_radio.choice(cmd) and g.service_radio.aid_message.contains("занят") and not g.service_radio.car.visible,"blocked garage returns explicit failure, no teleport")
	g.parked_bodies.erase(parked_blocker)
	parked_blocker.queue_free()

	tap(g.service_radio_controls[1] if cmd.is_empty() else g.service_command_buttons[cmd])
	check(g.service_radio.phase=="outbound" and g.service_radio.car.position.distance_to(g.parking.pose(role,1))<0.01,"one physical crew starts in correct bay: "+g.service_radio.aid_message)
	if OS.get_cmdline_user_args().has("--tow-timeout"):
		check(role=="medical" and cmd=="tow" and is_instance_valid(g.service_radio.tow_obstacle),"tow registers the physical disabled car")
		var obstacle: Node3D=g.service_radio.tow_obstacle
		check(g.parked_bodies.has(obstacle),"scene obstacle appears in traffic collision list")
		g.service_radio.deadline=g.service_radio.clock # reach the same expiry branch without waiting four simulation minutes
		g.advance_traffic(0.05)
		check(g.service_radio.phase in ["return","failed"],"expired outbound tow leaves outbound path")
		await process_frame
		await process_frame
		var stale:=0
		for parked in g.parked_bodies:
			if not is_instance_valid(parked): stale+=1
		print("TOW_TIMEOUT_OBSERVED stale=",stale," obstacle_valid=",is_instance_valid(obstacle)," phase=",g.service_radio.phase)
		check(stale==0,"failed tow must unregister disabled car before freeing it")
		g.advance_traffic(0.05)
		if errors.is_empty(): print("SERVICE_TOW_TIMEOUT_OK")
		quit(0 if errors.is_empty() else 1)
		return
	var max_dist:=0.0
	var real_extra:=false
	var first: Vector3=g.service_radio.car.position
	for i in range(9700):
		g.advance_traffic(0.05)
		max_dist=maxf(max_dist,first.distance_to(g.service_radio.car.position))
		if g.service_radio.partner.visible or is_instance_valid(g.service_radio.towing): real_extra=true
		if g.service_radio.phase in ["idle","failed"]: break
	check(max_dist>8.0 and g.service_radio.assistance_count==1,"moves and gives help: "+str(max_dist)+" "+g.service_radio.aid_message+" "+str(g.service_radio.car.position)+" "+str(g.service_radio.target))
	check(g.service_radio.phase=="idle" and g.parking.fits(g.service_radio.car,g.parking.pose(role,1)),"returns and parks: "+str(g.service_radio.car.position)+" "+g.service_radio.aid_message)
	check(g.service_radio.history.any(func(row): return row.role==role and row.status=="Помощь оказана") and g.service_radio.history.any(func(row): return row.role==role and row.status=="Вернулся"),"physical steps occur in own journal")
	if role=="police" and cmd.is_empty():
		check(not g.custody.active() and g.custody.history.size()==1 and g.custody.history.back().mode=="backup" and g.custody.history.back().delivery_rep>0,"custody physically delivered with one legitimate reward")
	if cmd in ["foot","tow"]: check(real_extra,"actual second foot officer or visible loaded vehicle")
	g.save_profile()
	var previous: Array=g.service_radio.saved()
	g.service_radio.history.clear()
	g.load_profile()
	check(previous==g.service_radio.saved(),"journal persists on reload")
	if errors.is_empty(): print("SERVICE_RADIO_OK role=",role," own_dispatch=true blocked=true moved=",int(max_dist)," assistance=1 return=true profile=true command=",cmd if not cmd.is_empty() else "standard")
	quit(0 if errors.is_empty() else 1)
