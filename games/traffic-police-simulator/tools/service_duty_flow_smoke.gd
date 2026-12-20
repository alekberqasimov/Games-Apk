extends SceneTree
var g
var failures:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if ok: return
	failures+=1
	printerr("DUTY_FLOW_FAIL ",message)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"unavailable "+b.text)
		return
	var center: Vector2=b.get_global_rect().get_center()
	check(g.hit_button(center)==b,"touch ownership "+b.text)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=16; e.position=g.ui.transform*center; e.pressed=down
		root.push_input(e,true)
func spawn() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
func desk(role: String) -> Vector3:
	return g.STATION_POINT if role=="police" else g.taxi.base_for(role)
func place_on_road(p: Vector3,angle: float) -> void:
	g.patrol_car.position=p
	g.patrol_car.rotation.y=angle
	g.patrol_car.speed=0.0
	g.officer.position=p
	g.update_hud()
func assert_duty_touch_layout(role: String) -> void:
	for safe in [Rect2(Vector2(65,24),Vector2(670,432)),Rect2(Vector2(65,24),Vector2(2210,1032))]:
		g.fit_interface(safe)
		g.dash.scale_index=2
		g.dash.inset_index=2
		for mode in range(3):
			g.drive_mode=mode
			g.update_hud()
			check(g.end_shift_button.visible,"compact end shift visible")
			check(g.handback_button.visible if role!="police" else not g.handback_button.visible,"handback at the correct location")
			for b in [g.end_shift_button,g.handback_button]:
				if not b.visible: continue
				var r: Rect2=g.ui.transform*b.get_rect()
				check(safe.encloses(r) and g.hit_button(b.get_rect().get_center())==b,"true touch ownership "+b.text)
				for other in g.action_buttons:
					if other==b or not other.visible: continue
					var rect: Rect2=g.ui.transform*other.get_rect()
					check(not r.grow(-1).intersects(rect),b.text+" compact overlap "+other.text)
		tap(g.dash.keys["setup"])
		check(g.dash.settings and not g.end_shift_button.visible and not g.handback_button.visible,"settings hides both independent duty actions")
		tap(g.dash.keys["close"])
		check(not g.dash.settings and g.end_shift_button.visible,"settings returns to the current safe HUD")
	# Perform the actual end-shift tap on the original problematic short/notched HUD.
	g.fit_interface(Rect2(Vector2(65,24),Vector2(670,432)))
	g.update_hud()
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	var role: String=OS.get_cmdline_user_args()[0]
	spawn()
	for i in range(4): await process_frame
	g.officer.position=desk(role)
	g.update_hud()
	tap(g.workplace_button)
	if role=="police":
		tap(g.shift_board_button)
		g.officer.position=g.patrol_car.position+Vector3(1.85,0.08,0)
		g.update_hud()
		tap(g.enter_button)
		check(g.offer_dispatch(0),"native dispatch fixture")
		var serial: int=g.dispatch.serial
		tap(g.dispatch_request_button)
		for i in range(5): await process_frame
		check(g.radio_panel.visible and not g.dispatch_action_button.visible,"offer is owned by radio inside the patrol car")
		tap(g.radio_menu_actions[0])
		check(g.dispatch.phase=="enroute" and g.dispatch.serial==serial and not g.radio_panel.visible,"real touch accepts the same unfinished case")
		g.career.register_event("dispatch_complete",100) # fixture for an earlier paid-eligible completion
	else:
		tap(g.taxi_button)
		tap(g.dispatch_request_button)
		for i in range(5): await process_frame
		tap(g.service_radio_controls[0])
		var point: Vector3=g.taxi.target()
		place_on_road(point,0.0)
		tap(g.taxi_button)
		if role=="medical":
			place_on_road(g.taxi.target(),0.0)
		else:
			g.taxi.tick(g,5.0)
			g.update_hud()
		tap(g.taxi_button)
		check(g.career.balance==(26 if role=="medical" else 32),"earlier live completed job paid exactly once")
		tap(g.dispatch_request_button)
		for i in range(5): await process_frame
		tap(g.service_radio_controls[0])
		check(g.taxi.phase=="pickup","renewed unfinished assignment")
	# Known physically mapped, clear stretch away from any depot or assigned target.
	place_on_road(Vector3(3.25,0.08,-120.0),0.0)
	var pose: Transform3D=g.patrol_car.transform
	var phase: String=g.dispatch.phase if role=="police" else g.taxi.phase
	var cash: int=g.career.balance
	g.patrol_car.speed=3.0
	g.update_hud()
	tap(g.enter_button)
	check(g.driving and g.notice.contains("остановите"),"moving exits always reject with feedback")
	g.patrol_car.speed=0.0
	g.update_hud()
	tap(g.enter_button)
	check(not g.driving and g.patrol_car.transform==pose and g.officer.position.distance_to(pose.origin)<3.0,"instantly exits on actual nearby safe ground, no depot or pose snap")
	check((g.dispatch.phase if role=="police" else g.taxi.phase)==phase,"exit preserves open work")
	tap(g.enter_button)
	check(g.driving and g.patrol_car.transform==pose and (g.dispatch.phase if role=="police" else g.taxi.phase)==phase,"re-enters same vehicle, same assignment")
	check(not g.end_shift_button.visible,"no shift-end control away from base in cab")
	g.end_service_shift()
	check(g.duty_shift_active() and g.career.balance==cash and g.notice.contains("у своей базы"),"stale remote action cannot close or pay")
	tap(g.enter_button)
	check(not g.end_shift_button.visible and not g.driving,"no shift-end control away from base on foot; independent exit works")
	tap(g.enter_button)
	var wrong: Vector3=desk("medical" if role=="police" else "police")
	place_on_road(wrong,0.0)
	check(not g.end_shift_button.visible and not g.near_own_shift_base(),"wrong base is not your base")
	g.end_service_shift()
	check(g.duty_shift_active(),"wrong base stale callback rejected")
	var at: Vector3=desk(role)
	var curb:=Vector3(3.25,0.08,at.z)
	place_on_road(curb,0.0)
	check(g.end_shift_button.visible and g.near_own_shift_base() and not g.parking.parked(role,g.patrol_car),"own base curb permits closure without bay")
	assert_duty_touch_layout(role)
	g.patrol_car.speed=2.5
	tap(g.end_shift_button)
	check(g.duty_shift_active() and g.notice.contains("Остановитесь") and g.career.balance==cash,"moving near base cannot close or pay")
	g.patrol_car.speed=0.0
	g.update_hud()
	# RC8 repro: opening driving settings emptied the paint list. The foot
	# widget after an exit was tappable but entirely transparent.
	tap(g.dash.keys["setup"])
	tap(g.enter_button)
	check(not g.driving and g.end_shift_button.visible and g.end_shift_button.modulate.a>.99 and not g.end_shift_button.clip_text,"true visible foot button after exiting through driving settings")
	tap(g.enter_button)
	pose=g.patrol_car.transform
	# Active physical responder is intentionally in progress at shift closure.
	g.service_radio.phase="outbound"
	g.service_radio.car.show()
	g.service_radio.helper.show()
	check(g.end_shift_button.is_visible_in_tree(),"can end at own base, even in checked-out car")
	tap(g.end_shift_button)
	check(not g.duty_shift_active() and g.profession==role,"ends the role shift at own base in one tap without quitting employment")
	check(not g.service_radio.active() and not g.service_radio.car.visible and not g.service_radio.helper.visible,"support cancelled without waiting")
	check(g.officer.position.distance_to(pose.origin)<3.0,"closing does not move the player to base")
	if role=="police":
		check(not g.dispatch.active() and g.career.statements.back().rewards==100 and g.career.statements.back().salary==0,"unfinished police job cancelled, earlier earned job settled without free salary")
		check(g.career.balance==cash+int(g.career.statements.back().total),"wallet matches authentic early statement")
	else:
		check(not g.taxi.active() and not g.taxi.vehicle_checked_out and g.career.balance==cash,"civilian service retains actual prior pay, unfinished job cannot pay")
	var result: int=g.career.balance
	g.end_service_shift()
	check(g.career.balance==result,"a repeated handler cannot pay again")
	g.queue_free()
	await process_frame
	await process_frame
	spawn()
	for i in range(4): await process_frame
	check(g.profession==role and not g.duty_shift_active() and g.career.balance==result,"real restart keeps shift closed and exact wallet")
	g.end_service_shift()
	check(g.career.balance==result,"restart does not allow repeat settlement")
	g.officer.position=desk(role)
	g.update_hud()
	tap(g.workplace_button)
	check(g.profession==role and g.workplace_button.text.contains("Подтвердить"),"resign stays a separate explicit action")
	tap(g.workplace_button)
	check(g.profession=="none" and g.career.balance==result,"resignation preserves accrued balance without old handback gate")
	if failures==0: print("DUTY_FLOW_OK role=",role," wallet=",result," compact_touch=true cab_settings=true own_base=true remote_denied=true")
	quit(0 if failures==0 else 1)
