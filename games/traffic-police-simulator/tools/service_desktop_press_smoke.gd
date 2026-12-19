extends SceneTree
var g
var fails:=0

func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("play")

func check(ok: bool,message: String) -> void:
	if not ok:
		fails+=1
		printerr("SERVICE_DESKTOP_PRESS_FAIL ",message)

func coordinate(b: Button) -> Vector2:
	return g.ui.transform*b.get_global_rect().get_center()

func mouse_hold(point: Vector2) -> void:
	var motion:=InputEventMouseMotion.new()
	motion.position=point; motion.global_position=point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point; event.global_position=point
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed=pressed
		root.push_input(event,true)
		if pressed:
			# Remain held over four real HUD refreshes at the production interval.
			for i in range(4):
				g.clock+=0.15
				g.update_hud()
				await process_frame
	await process_frame

func escape_menu() -> void:
	var e:=InputEventKey.new()
	e.keycode=KEY_ESCAPE; e.pressed=true
	root.push_input(e,true)
	await process_frame

func play() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["taxi","medical","fire"] or FileAccess.file_exists("user://patrol_profile.cfg"):
		quit(2); return
	var role:String=args[0]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.officer.position=g.taxi.base_for(role)
	g.update_hud()
	await mouse_hold(coordinate(g.workplace_button))
	check(g.profession==role,"actual mouse has hired "+role)
	if role!="taxi":
		var door: Vector3=g.interiors.exterior(role,g.STATION_POINT)
		g.officer.position=door
		g.update_hud()
		await mouse_hold(coordinate(g.station_button))
		check(g.indoors,"real held mouse enters own interior "+role)
		g.service_door.advance(1.1)
		await mouse_hold(coordinate(g.station_button))
		check(not g.indoors,"real held mouse exits at same door")
		g.service_door.advance(1.1)
		g.officer.position=g.taxi.base_for(role)
		g.update_hud()
	var check_out:=coordinate(g.taxi_button)
	await mouse_hold(coordinate(g.profession_button))
	check(g.profession_select.visible and not g.taxi_button.visible,"modal does not leave checkout exposed")
	await mouse_hold(check_out)
	check(not g.driving and not g.taxi.active(),"masked checkout cannot run")
	await escape_menu()
	g.update_hud()
	var taps: Array[int]=[0]
	g.taxi_button.pressed.connect(func(): taps[0]+=1)
	await mouse_hold(coordinate(g.taxi_button))
	check(taps[0]==1 and g.driving and g.taxi.allowed(g),"checkout pressed once across four refreshes")
	if role!="taxi":
		await mouse_hold(coordinate(g.dispatch_request_button))
		check(g.radio_panel.visible and not g.dispatch_request_button.visible,"held mouse opens radio once and masks world radio")
		await mouse_hold(coordinate(g.service_radio_controls[0]))
		check(g.taxi.phase=="pickup","dispatcher accepted one real case")
		var target:Vector3=g.taxi.target(); var wallet:int=g.career.balance
		if not g.radio_panel.visible: await mouse_hold(coordinate(g.dispatch_request_button))
		check(g.radio_panel.visible and g.service_radio_controls[0].disabled,"already accepted case masks second acceptance")
		await mouse_hold(coordinate(g.service_radio_controls[0]))
		check(g.taxi.target()==target and g.career.balance==wallet,"disabled action cannot duplicate case or money")
	else:
		check(not g.dispatch_request_button.visible and not g.end_shift_button.visible,"taxi has no emergency radio or new shift behavior")
	if fails==0: print("SERVICE_DESKTOP_PRESS_OK role=",role," held_refreshes=4 modal_guard=true no_duplicates=true")
	quit(0 if fails==0 else 1)
