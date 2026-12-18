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
