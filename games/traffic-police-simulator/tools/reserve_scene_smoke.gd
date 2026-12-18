extends "res://tools/service_tow_timeout_audit.gd"
# Tests real in-world hire/touch and unteleported reserve path/actor transitions.

func swipe_to(b: Button) -> void:
	for n in range(12):
		var rect: Rect2=g.radio_scroll.get_global_rect()
		if rect.grow(-5).has_point(b.get_global_rect().get_center()): return
		var start:=rect.get_center()+Vector2(0,rect.size.y*.26)
		var end:=rect.get_center()-Vector2(0,rect.size.y*.26)
		var down:=InputEventScreenTouch.new()
		down.index=67; down.pressed=true; down.position=g.ui.transform*start
		root.push_input(down,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=down.index; drag.position=g.ui.transform*end
		root.push_input(drag,true)
		down.pressed=false; down.position=drag.position
		root.push_input(down,true)
		await process_frame

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	var args:=OS.get_cmdline_user_args()
	var role:=String(args[0])
	var command:=String(args[1]) if args.size()>1 else ""
	var slot:=int(args[2]) if args.size()>2 else (1 if role=="medical" else 0)
	var failure: String=String(args[3]) if args.size()>3 else ""
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for f in range(4): await process_frame
	check(not g.service_radio.choice(command),"unemployed cannot call a reserve")
	g.officer.position=g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	if role=="medical": g.taxi.medical_jobs=slot
	else: g.taxi.fire_jobs=slot
	tap(g.taxi_button)
	check(g.profession==role and g.taxi.phase=="awaiting","actual in-world professional hire and checkout")
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	tap(g.service_radio_controls[0])
	check(g.taxi.phase=="pickup","own radio accepted")
	if is_instance_valid(g.service_radio.get("reserve")):
		check(not g.service_radio.choice("bogus") and not g.service_radio.choice("self"),"wrong or invented command rejected")
	if role=="medical":
		check(not g.service_radio.choice("fire_help"),"fire-only command not accepted by EMS")
	else:
		check(not g.service_radio.choice("tow"),"EMS-only command not accepted by fire")
	var aid=g.service_radio
	var r=aid.get("reserve")
	var cash: int=g.career.balance
	var xp: int=g.career.xp
	var receipts: int=g.career.wallet_history.size()
	var jobs: int=g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	var button: Button=g.service_radio_controls[1] if command.is_empty() else g.service_command_buttons[command]
	await swipe_to(button)
	tap(button)
	check(aid.phase=="outbound","reserve departs true base")
	var fire_dist: float=INF
	var saw_carry:=false
	var saw_loaded:=false
	var saw_handoff:=false
	var saw_fire_work:=false
	var saw_fx:=false
	var saw_stopped_handoff:=false
	var physically_loaded_distance:=0.0
	var position_when_loaded:=Vector3.INF
	var board_id:int = -1
	var before:=Vector3.INF
	var injected:=false
	var resumed_request:=false
	for tick in range(12500):
		g.advance_traffic(.05)
		var phase: String=aid.phase
		if not is_instance_valid(r): # RC4 uses no physical reserve scene stages.
			if phase in ["idle","failed"]: break
			continue
		if phase=="load_patient" and is_instance_valid(r.board):
			saw_carry=aid.helper.visible and r.board.visible and r.board.get_parent()==g
			board_id=r.board.get_instance_id()
		if phase=="return" and r.loaded:
			saw_loaded=r.board.get_parent()==aid.car.chassis and not r.board.visible and r.marker.visible and r.board.get_instance_id()==board_id
			if not position_when_loaded.is_finite(): position_when_loaded=aid.car.position
			physically_loaded_distance=maxf(physically_loaded_distance,aid.car.position.distance_to(position_when_loaded))
			check(aid.history.all(func(row): return row.status!="Передан больнице"),"no acceptance while traveling")
			if failure=="transport" and not injected:
				injected=true
				r.transport_until=aid.clock
			if failure=="restart" and not injected:
				injected=true
				g.save_profile()
				g.queue_free()
				await process_frame
				g=load("res://main.tscn").instantiate()
				root.add_child(g)
				g.set_physics_process(false)
				for frame in range(4): await process_frame
				aid=g.service_radio
				r=aid.reserve
				check(not r.loaded and not is_instance_valid(r.board),"restart discards transient cargo and avoids phantom patient")
				check(aid.history.any(func(row): return row.status=="Перевозка прервана"),"explicit restart interruption in saved journal")
				check(g.taxi.phase=="pickup" and g.taxi.medical_jobs==jobs,"same original player call restored")
				g.update_hud()
				tap(g.dispatch_request_button)
				for frame in range(4): await process_frame
				button=g.service_radio_controls[1]
				await swipe_to(button)
				tap(button)
				resumed_request=aid.phase=="outbound"
				position_when_loaded=Vector3.INF
				board_id=-1
				continue

		if phase in ["hospital_walk","hospital_wait"]:
			saw_handoff=aid.helper.visible and r.staff.visible and r.board.visible and r.board.get_instance_id()==board_id
			saw_stopped_handoff=g.parking.fits(aid.car,g.parking.pose("medical",1)) and is_zero_approx(aid.car.speed)
			if failure=="hospital" and not injected:
				injected=true
				aid.deadline=aid.clock
				r.staff.position=Vector3(450,.16,450)
		if phase=="fire_work":
			saw_fire_work=aid.helper.visible and r.marker.visible
			if command=="fire_help":
				fire_dist=r.marker.position.distance_to(g.taxi.public_services.smoke.position)
				saw_fx=saw_fx or (r.tag.text.contains("%") and g.taxi.public_services.smoke.scale.x<.92)
			elif is_instance_valid(aid.scene_item):
				fire_dist=aid.scene_item.position.distance_to(g.taxi.public_services.smoke.position)
				if aid.scene_item.scale.x<.92: saw_fx=true
		if failure=="outbound" and not injected and tick>20 and phase=="outbound":
			injected=true
			aid.deadline=aid.clock
		before=aid.car.position
		if phase=="idle" or (phase=="failed" and not failure.is_empty()): break
	await process_frame
	check(g.career.balance==cash and g.career.xp==xp and g.career.wallet_history.size()==receipts,"no new payout, receipt or XP from reserve")
	check((g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs)==jobs,"player's job has not been consumed by reserve")
	var submitted:=0
	var pickup:=0
	var loaded:=0
	var working:=0
	for row in aid.history:
		if row.status=="Подобран резервом": pickup+=1
		if row.status=="Погружен в резервную машину": loaded+=1
		if row.status=="Передан больнице": submitted+=1
		if row.status=="Помощь оказана": working+=1
	if failure.is_empty() or failure=="restart":
		if failure=="restart": check(injected and resumed_request,"same interrupted call retry remains available")
		check(aid.phase=="idle" and g.parking.fits(aid.car,g.parking.pose(role,1)),"actual return into reserve bay "+aid.phase+" "+aid.aid_message)
		if role=="medical":
			check(saw_carry and saw_loaded and saw_handoff and saw_stopped_handoff and physically_loaded_distance>7.0,"same visible stretcher moves from actor to ambulance to hospital staff")
			check(pickup==1 and loaded==1 and submitted==1,"ordered log transitions exactly once")
		else:
			check(saw_fire_work and saw_fx and (fire_dist<.1 if command=="fire_help" else fire_dist>4.5),"visible distinct primary/secondary role help")
			check(working==1 and aid.aid_effect,"one effective fire-assistance result")
		check(aid.assistance_count==1 and not aid.choice(command),"same main incident cannot be paid or assisted twice")
	else:
		check(injected and submitted==0 and aid.assistance_count==0 and working==0,"blocked route/handoff doesn't create a successful job or journal reward")
	if is_instance_valid(r):
		check(not r.loaded and not r.staff.visible and not r.marker.visible and not is_instance_valid(r.board),"temporary patient, staff and markers cleaned up")
	else: check(false,"RC4 contains no reserve scene state")
	g.save_profile()
	var snapshot: Array[Dictionary]=aid.saved()
	g.load_profile()
	check(aid.saved()==snapshot,"actual save/load preserves one ordered log")
	if failure.is_empty() or failure=="restart": check(not aid.can_request(command),"duplicate guard survives save/load")
	if errors.is_empty(): print("RESERVE_SCENE_OK role=",role," slot=",slot," command=",command," failure=",failure," carry=",saw_carry," loaded_distance=",int(physically_loaded_distance)," handoff=",saw_handoff," fire_visible=",saw_fx," no_extra_earnings=true profile=true")
	else: print("RESERVE_SCENE_REPORT role=",role," phase=",aid.phase," message=",aid.aid_message," status=",aid.history," board=",board_id," loaded_distance=",physically_loaded_distance," helper=",aid.helper.position," car=",aid.car.position," target=",aid.target," before=",before," fire_gap=",fire_dist)
	quit(0 if errors.is_empty() else 1)
