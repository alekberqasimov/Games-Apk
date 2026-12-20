extends SceneTree
# Real job choice and touch; reserve vehicle actually takes the city route.
var g
var errors: Array[String]=[]
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,problem: String) -> void:
	if ok: return
	errors.append(problem)
	printerr("SERVICE_HANDOFF_FAIL ",problem)
func tap(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		check(false,"unavailable "+button.text)
		return
	var p:=button.get_global_rect().get_center()
	check(g.hit_button(p)==button,"visible touch receiver "+button.text)
	for down in [true,false]:
		var touch:=InputEventScreenTouch.new()
		touch.index=9
		touch.position=g.ui.transform*p
		touch.pressed=down
		root.push_input(touch,true)
func world_touch(point: Vector2, down: bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=81
	e.position=g.ui.transform*point
	e.pressed=down
	root.push_input(e,true)

func control_restored(label: String) -> void:
	check(not g.radio_panel.visible and not g.radio_close_float.visible,label+": modal closed on ACK")
	var point: Vector2=g.joy_center+Vector2(0,-32)
	world_touch(point,true)
	check(g.joy_id==81 and g.joy_vector.length()>0.1,label+": joystick receives real input")
	world_touch(point,false)

func reveal(btn: Button) -> void:
	for i in range(10):
		var area: Rect2=g.radio_scroll.get_global_rect()
		if area.grow(-7).has_point(btn.get_global_rect().get_center()): return
		var start: Vector2=area.get_center()+Vector2(0,area.size.y*0.27)
		var end: Vector2=area.get_center()-Vector2(0,area.size.y*0.27)
		var touch:=InputEventScreenTouch.new()
		touch.index=8
		touch.position=g.ui.transform*start
		touch.pressed=true
		root.push_input(touch,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=8
		drag.position=g.ui.transform*end
		root.push_input(drag,true)
		touch.position=drag.position
		touch.pressed=false
		root.push_input(touch,true)
		await process_frame
func boot() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	var args:=OS.get_cmdline_user_args()
	var role:=String(args[0]) if not args.is_empty() else "police"
	var mode:=String(args[1]) if args.size()>1 else "complete"
	await boot()
	check("смене" in g.service_radio.disabled_reason(),"unemployed radio reason is specific")
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	check(g.profession==role and not g.service_radio.enabled(),"hire starts off duty")
	if role=="police":
		tap(g.shift_board_button)
		g.officer.position=Vector3(8.9,.13,-21.0)
	else:
		if role=="medical": g.taxi.medical_jobs=1 # actual pub stop near the hospital
		tap(g.taxi_button)
	g.update_hud()
	var radio=g.service_radio
	var command: String="handoff_"+role
	check(radio.enabled() and not radio.can_request(command) and ("примите" in radio.request_reason(command).to_lower()),"explicit reason before a personal case is accepted")
	tap(g.dispatch_request_button)
	await process_frame
	var row: Button=g.service_command_buttons[command]
	var accept: Button=g.radio_menu_actions[0] if role=="police" else g.service_radio_controls[0]
	if role=="police":
		# Assign a valid actual roadwork target nearby. The crew is never repositioned.
		var chosen: int=-1
		var gap:=INF
		for j in range(g.cars.size()):
			if not g.incident_candidate(j): continue
			var p: Vector3=g.cars[j].node.position
			if p.x<0 or p.z>4 or p.z< -57: continue
			var distance: float=p.distance_squared_to(Vector3(8.9,0,-23))
			if distance<gap:
				gap=distance
				chosen=j
		check(chosen>=0 and g.begin_city_incident(chosen,6),"normal valid roadwork selected")
		g.refresh_radio_panel()
	await reveal(accept)
	tap(accept)
	check(g.dispatch.phase=="enroute" if role=="police" else g.taxi.phase=="pickup","own accepted case")
	g.update_hud()
	if not g.radio_panel.visible: tap(g.dispatch_request_button)
	await process_frame
	if role=="police" and mode=="backup":
		var self_row: Button=g.service_command_buttons["self"]
		var previous: int=g.dispatch.serial
		await reveal(self_row)
		tap(self_row)
		check(radio.phase=="outbound" and not radio.handoff_live(), "backup is independent of personal assignment")
		control_restored("help accepted")
		if g.radio_panel.visible: g.close_radio_for_action()
		g.update_hud(); tap(g.dispatch_request_button); await process_frame
		await reveal(self_row)
		check(self_row.disabled,"repeated physical reserve help disabled")
		var rpoint:=self_row.get_global_rect().get_center()
		world_touch(rpoint,true);world_touch(rpoint,false)
		g.close_radio_for_action();g.update_hud()
		if g.has_method("personal_backup_pending"): check(not g.radio_backup_here(),"other backup path does not create a second team")
		check(radio.history.filter(func(r):return r.status=="Принят запрос помощи").size()==1 and g.crew_radio_jobs.is_empty(),"one physical reserve and no additional ambient unit")
		var target=g.cars[g.dispatch.target].node
		g.officer.position=target.position+Vector3(1.45,0.08,0)
		g.update_hud()
		check(g.dispatch_action_button.visible and not g.dispatch_action_button.disabled,"original case action actually enabled before reserve returns")
		tap(g.dispatch_action_button)
		check(g.dispatch.serial==previous and g.dispatch.phase=="secure" and radio.phase=="outbound","player progresses own accepted mission while support travels")
		if errors.is_empty(): print("SERVICE_BACKUP_RESUME_OK real_touch=true continued_case=",previous," duplicate=false")
		quit(0 if errors.is_empty() else 1);return
	if role=="police":
		await own_case_gate(mode,row,accept);return
	await reveal(row)
	tap(row)
	check(radio.handoff_live(role) and radio.phase=="outbound","one actual crew owns assignment: "+radio.aid_message)
	check(not radio.can_request(command) and "уже" in radio.request_reason(command),"duplicate transfer denied while traveling")
	var balance: int=g.career.balance
	var xp: int=g.career.xp
	var completed: int=g.dispatch_done
	var failed: int=g.dispatch_failed
	var serial: int=g.dispatch.serial
	var own: int=g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs
	var turn: int=g.taxi.emergency_serial(role) if role!="police" else -1
	var first: Vector3=radio.car.position
	var motion:=0.0
	var saw_worker:=false
	if role=="police":
		var timer: float=g.dispatch.remaining
		g.dispatch_action()
		g.report_dispatch(0)
		g.cancel_dispatch()
		g.update_dispatch(.5)
		check(g.dispatch.phase=="enroute" and g.dispatch.remaining==timer and g.dispatch_failed==failed,"player actions cannot double-complete, cancel or time out")
	else:
		g.taxi.service(g)
		g.taxi.request_home(g)
		check(g.taxi.phase=="pickup" and not g.taxi.action_available(g),"no competing player service or return action")
	if mode=="interrupt":
		g.save_profile()
		g.queue_free()
		await process_frame
		await boot()
		check(not g.service_radio.active() and not g.service_radio.handoff_live() and g.career.balance==balance and g.career.xp==xp,"restart releases transient crew without earning")
		check(g.service_radio.history.any(func(r):return r.role==role and r.status=="Передача прервана"),"honest restart history")
		if role!="police": check(g.taxi.phase=="pickup" and g.taxi.emergency_serial(role)==turn,"original mission remains available")
		if errors.is_empty(): print("SERVICE_HANDOFF_INTERRUPT_OK role=",role," no_pay=true original_case_retained=true")
		quit(0 if errors.is_empty() else 1); return
	for i in range(9700):
		g.advance_traffic(.05)
		motion=maxf(motion,first.distance_to(radio.car.position))
		saw_worker=saw_worker or radio.helper.visible
		if radio.phase in ["idle","failed"]: break
	if radio.phase!="idle" or not saw_worker: print("HANDOFF_ROUTE_TRACE ",radio.history," car=",radio.car.position," target=",radio.target," goals=",radio.route," nav=",radio.nav.state)
	check(motion>8.0 and saw_worker and radio.phase=="idle" and g.parking.fits(radio.car,g.parking.pose(role,1)),"real outbound, worker and return to own bay; "+radio.aid_message+" "+str(motion)+" "+radio.phase)
	check(not radio.handoff_live() and not radio.finish_handoff() and g.career.balance==balance and g.career.xp==xp,"duplicate completion no cash or XP")
	if role=="police":
		var matching: Array=g.dispatch_log.filter(func(r):return r.id==serial and r.result=="Передан экипажу" and r.bonus==0)
		if matching.size()!=1: print("POLICE_HANDOFF_RESULT_TRACE ",radio.history," log=",g.dispatch_log," contact=",radio.case_contact)
		check(matching.size()==1 and g.dispatch_done==completed and g.dispatch_failed==failed,"neutral one dispatch log")
	else:
		check(g.taxi.phase=="awaiting" and g.taxi.emergency_serial(role)==turn+1 and (g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs)==own,"next case, no false player job credit")
	check(radio.history.filter(func(r):return r.role==role and r.status=="Передан экипажу").size()==1,"single handoff journal entry")
	g.save_profile()
	g.queue_free()
	await process_frame
	await boot()
	check(g.career.balance==balance and g.career.xp==xp and not g.service_radio.handoff_live(),"actual reload no second payout")
	if errors.is_empty(): print("SERVICE_HANDOFF_OK role=",role," moved=",int(motion)," physical_return=true duplicate=false")
	quit(0 if errors.is_empty() else 1)

func own_case_gate(mode: String,row: Button,accept: Button) -> void:
	var radio=g.service_radio
	var original_id: int=g.dispatch.serial
	var original_target: int=g.dispatch.target
	var balance: int=g.career.balance
	var xp: int=g.career.xp
	var failed: int=g.dispatch_failed
	var start: Vector3=g.parking.pose("police",1)
	var blocker: Node3D
	if mode=="refused":
		blocker=Node3D.new();g.add_child(blocker);blocker.position=start;blocker.rotation.y=g.parking.yaw("police");g.parked_bodies.append(blocker)
	await reveal(row);tap(row)
	if mode=="refused":
		check(not radio.handoff_live() and radio.phase=="idle" and not radio.car.visible and g.dispatch.phase=="enroute" and g.dispatch.serial==original_id,"blocked garage rejects request; original player case intact; no vehicle")
		check(g.dispatch_log.filter(func(r):return r.id==original_id).is_empty() and balance==g.career.balance and xp==g.career.xp,"no fake ACK, reward or duplicate")
		g.parked_bodies.erase(blocker);blocker.queue_free()
		if g.radio_panel.visible: tap(g.radio_close_float)
		control_restored("refused handoff")
		if errors.is_empty():print("SERVICE_HANDOFF_RECOVERY_OK mode=refused previous=",original_id," owner=player")
		quit(0 if errors.is_empty() else 1);return
	control_restored("handoff accepted")
	g.update_hud()
	check(radio.handoff_live("police") and radio.phase=="outbound" and radio.car.position.distance_to(start)<.05,"real reserve ACK; still at departure bay, no simulated travel")
	check(not g.dispatch.active() and not g.incident_scene.visible and not g.overlay.incident_visible,"player call and old markers released on acceptance, not on arrival")
	check(not g.evidence.text.contains("\\n"),"street HUD has no literal slash-n")
	if g.dispatch.active():
		print("CREW_ACK_BLOCKER player_phase=",g.dispatch.phase," reserve=",radio.phase," old_id=",original_id)
		quit(1);return
	check(g.stationary_traffic_owned(original_target) and g.cars[original_target].state=="incident","crew owns original real incident car")
	check(radio.history.filter(func(r):return r.status=="Принят экипажем" and r.incident=="primary_police:"+str(original_id)).size()==1,"one ACK recorded")
	check(not radio.can_request("handoff_police"),"no repeated handoff")
	check(not radio.finish_handoff(original_id-1) and not radio.finish_handoff(original_id),"wrong or premature ACK cannot complete the crew assignment")
	if mode=="interrupt":
		g.save_profile();g.queue_free();await process_frame;await boot()
		check(not g.service_radio.handoff_live() and g.dispatch.serial>=original_id and g.career.balance==balance and g.career.xp==xp and g.dispatch_log.any(func(r):return r.id==original_id and r.result=="Передача прервана"),"restart never leaves busy unit or reuses an old ticket id")
		if errors.is_empty():print("SERVICE_HANDOFF_INTERRUPT_OK role=police no_pay=true original_case_retained=false")
		quit(0 if errors.is_empty() else 1);return
	tap(g.dispatch_request_button);await process_frame
	await reveal(accept);tap(accept)
	var next_node: int=g.traffic_offer_node
	var next_road: bool=g.dispatch.phase=="offered" and g.dispatch.serial!=original_id and g.dispatch.target!=original_target
	check(g.radio_panel.visible and (next_road or (next_node>=0 and g.jam_is_live(next_node))),"real distinct incident/queue confidently offered")
	await reveal(accept);tap(accept)
	var next_id: int=g.dispatch.serial
	var next_target: int=g.dispatch.target
	var next_is_ours: bool=(g.dispatch.phase=="enroute" and g.dispatch.serial!=original_id) if next_road else (next_node>=0 and g.traffic_job_node==next_node)
	check(not g.radio_panel.visible and next_is_ours and radio.phase=="outbound" and radio.car.position.distance_to(start)<.05,"second task accepted while first crew still at its bay")
	print("PARALLEL_OWNERS previous=",original_id," crew_phase=",radio.phase," traveled=",radio.car.position.distance_to(start)," next_id=",next_id," next_jam=",next_node," player=",g.dispatch.phase)
	if mode=="timeout":
		radio.deadline=radio.clock;radio.update(.05)
		check(not radio.handoff_live() and g.dispatch_log.any(func(r):return r.id==original_id and r.result=="Экипаж не прибыл"),"deadline settles only failed background ticket")
	else:
		var motion:=0.0
		var saw_worker:=false
		var saw_done:=false
		for i in range(9700):
			g.advance_traffic(.05)
			motion=maxf(motion,start.distance_to(radio.car.position));saw_worker=saw_worker or radio.helper.visible
			if not radio.handoff_live() and radio.phase=="board":
				saw_done=true; break
		check(saw_done and saw_worker and motion>8.0 and radio.assistance_count==1 and g.dispatch_log.filter(func(r):return r.id==original_id and r.result=="Передан экипажу").size()==1,"same reserved crew physically arrived, walked and finished its OWN old case exactly once")
		print("BACKGROUND_CREW old=",original_id," moved=",int(motion)," worker=",saw_worker," done=",saw_done)
	check(not radio.finish_handoff(),"late duplicate cannot settle a different ticket")
	if next_road: check(g.dispatch.active() and g.dispatch.serial==next_id and g.dispatch.target==next_target and g.dispatch.phase=="enroute","late crew success/failure never clears new player's case")
	else: check(g.traffic_job_node==next_node,"late crew success/failure never clears new player's jam")
	check(g.career.balance==balance and g.career.xp==xp and g.dispatch_failed==failed,"no fine, reward or phantom completion")
	if errors.is_empty() and mode=="timeout": print("SERVICE_HANDOFF_RECOVERY_OK mode=timeout next_preserved=true")
	elif errors.is_empty():
		print("NEXT_AFTER_HANDOFF_OK previous=",original_id," next=",next_id," crew_outbound_at_accept=true late_callback_isolated=true")
		if mode=="complete":
			for i in range(9700):
				g.advance_traffic(.05)
				if radio.phase in ["idle","failed"]: break
			check(radio.phase=="idle" and g.parking.fits(radio.car,g.parking.pose("police",1)),"reserve returns to its actual bay")
			if errors.is_empty(): print("SERVICE_HANDOFF_OK role=police physical_return=true duplicate=false")
	quit(0 if errors.is_empty() else 1)
