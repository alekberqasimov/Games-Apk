extends "res://tools/service_radio_smoke.gd"
# Real click/touch ownership; positions are advanced directly to shorten the walking route.
func pointer(point: Vector2,down: bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=18
	e.pressed=down
	e.position=g.ui.transform*point
	root.push_input(e,true)

func check_foot(safe: Rect2,expected: Button) -> void:
	var hud=g.foot_objective
	check(hud.primary==expected,"primary expected "+str(expected)+" actual "+str(hud.primary))
	check(not hud.card.visible or safe.encloses(g.ui.transform*hud.card.get_rect()),"card enclosed by safe viewport")
	if not is_instance_valid(expected): return
	var p:=expected.get_rect().get_center()
	check(g.hit_button(p)==expected and not expected.disabled,"primary is real usable action")
	var thumb: Rect2=g.ui.transform*expected.get_rect()
	check(safe.encloses(thumb) and p.x>g.overlay.size.x*.70 and p.y>g.overlay.size.y*.68,"primary remains in lower right "+expected.text+" "+str(p)+" "+str(g.overlay.size))
	for other in g.action_buttons:
		if other==expected or not other.visible: continue
		check(not expected.get_rect().grow(-0.5).intersects(other.get_rect()),"primary clears "+expected.text+" vs "+other.text)

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(3): await process_frame
	var safe:=Rect2(Vector2(18,8),Vector2(760,428))
	g.fit_interface(safe)
	g.officer.position=Vector3(100,0,90)
	g.update_hud()
	var hud=g.foot_objective
	check(g.profession=="none" and hud.card.visible and g.overlay.foot_goal_visible,"fresh profile shows contextual work pin")
	var nearest: Vector3=g.STATION_POINT
	for role in ["taxi","medical","fire"]:
		var base: Vector3=g.taxi.base_for(role)
		if g.officer.position.distance_squared_to(base)<g.officer.position.distance_squared_to(nearest): nearest=base
	check(g.overlay.foot_goal_pos==Vector2(nearest.x,nearest.z),"marker points at nearest real desk")
	check_foot(safe,null)
	pointer(g.joy_center+Vector2(0,-32),true)
	check(g.joy_id==18 and g.joy_vector.length()>0.1,"existing left joystick receives native touch")
	var from: Vector3=g.officer.position
	for f in range(16): g.move_officer(g.joy_vector,0.05,false)
	check(g.officer.position.distance_to(from)>0.2,"joystick actually moves officer")
	pointer(g.joy_center+Vector2(0,-32),false)
	check(g.joy_id!=18 and g.joy_vector==Vector2.ZERO,"joystick releases normally")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	check(hud.step.text.contains("Устроиться на работу") and not g.overlay.foot_goal_visible,"other selected desk takes precedence")
	for px in [Vector2(800,480),Vector2(1280,720),Vector2(2340,1080),Vector2(2048,1536),Vector2(1600,1600)]:
		for cut in [Vector2.ZERO,Vector2(65,24)]:
			var bounded:=Rect2(cut,px-cut*2)
			g.fit_interface(bounded)
			g.update_hud()
			check_foot(bounded,g.workplace_button)
	g.fit_interface(safe)
	g.update_hud()
	tap(g.workplace_button)
	check(g.profession=="police" and hud.step.text.contains("Начните смену"),"actual hire changes objective instead of accepting a job")
	check_foot(safe,g.shift_board_button)
	tap(g.shift_board_button)
	g.officer.position=Vector3(30,0,30)
	g.update_hud()
	check(hud.card.visible and g.overlay.foot_goal_visible and hud.step.text.contains("Подойдите к машине"),"initial shift points at actual patrol car")
	g.officer.position=g.patrol_car.position+Vector3(2,0.08,0)
	g.update_hud()
	check(hud.card.visible and not g.overlay.foot_goal_visible and not g.overlay.foot_world_visible,"marker disappears when target reached")
	check_foot(safe,g.enter_button)
	var entry: Rect2=g.enter_button.get_rect()
	tap(g.enter_button)
	check(g.driving and not hud.card.visible and not g.overlay.foot_goal_visible and hud.primary==null,"get into RC10 cockpit with no foot overlays")
	check(g.dash.TOOLS.size()==10 and g.reset_button.visible and g.dash.keys.lamps.visible and g.enter_button.get_rect()!=entry,"RC10 cockpit shortcuts and positions restored")
	tap(g.enter_button)
	check(not g.driving and not hud.card.visible,"do not repeat introductory prompt after getting out")
	g.fit_interface(safe)
	g.update_hud()
	check_foot(safe,g.station_button if g.station_button.visible else g.enter_button)
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	check(g.radio_panel.visible and not hud.card.visible and hud.primary==null and not g.radio_units.visible,"radio suppresses the world card and shows dispatcher first")
	tap(g.radio_menu_actions[0])
	check(g.dispatch.phase=="offered" and g.radio_menu_actions[0].text=="Принять вызов","first tap requests only one offer")
	var serial: int=g.dispatch.serial
	tap(g.radio_menu_actions[0])
	check(not g.driving and g.dispatch.phase=="enroute" and not g.radio_panel.visible and g.dispatch.serial==serial,"second tap accepts only that offer")
	g.officer.position=Vector3(100,0,90)
	g.update_hud()
	check(hud.card.visible and hud.title.text.begins_with("ВЫЗОВ") and g.overlay.foot_goal_visible and not g.dispatch_action_button.get_rect().is_equal_approx(entry),"real dispatch goal after leaving radio while out of reach")
	g.finish_dispatch("timeout")
	g.officer.position=g.interiors.exterior("police",g.STATION_POINT)
	g.update_hud()
	check_foot(safe,g.station_button)
	tap(g.station_button)
	check(g.indoors and not g.overlay.foot_goal_visible,"real door entered; exterior marker stays hidden")
	check(g.service_door.hot(),"the real door input guard starts on entry")
	tap(g.station_button)
	check(g.indoors,"native touch cannot activate the exit during the guard")
	# Don't assume a number of CI frames advances elapsed time. Advance the actual transition clock.
	g.service_door.advance(g.service_door.DURATION)
	check(not g.service_door.hot() and g.station_button.visible,"door transition opens real exit")
	tap(g.station_button)
	g.service_door.advance(g.service_door.DURATION)
	check(not g.service_door.hot(),"exit transition permits the next touch")
	g.fit_interface(safe)
	var contact: Node3D
	for person in g.population.people:
		var candidate: Node3D=person["body"]
		if not bool(person["crossing"]) and candidate.visible and candidate.position.distance_to(g.patrol_car.position)>12.0 and candidate.position.distance_to(g.STATION_POINT)>12.0:
			contact=candidate
			break
	check(is_instance_valid(contact) and not g.indoors,"outdoor citizen fixture after real door")
	if is_instance_valid(contact):
		g.officer.position=contact.position
		g.update_hud()
		check_foot(safe,g.citizen_button)
		tap(g.citizen_button)
		check(g.history_open and g.citizen_target>=0 and not hud.card.visible and hud.primary==null,"citizen opens original tablet, foot HUD yields")
		g.close_tablet()
	g.officer.position=Vector3(102,0,90)
	g.update_hud()
	check(not hud.card.visible and not g.overlay.foot_goal_visible,"idle street has no guidance panel")
	if errors.is_empty(): print("FIRST_SHIFT_COCKPIT_OK concepts=foot_v2 safe=10 joystick=true real_touch=true rc10_cockpit=true door_guard=true")
	quit(0 if errors.is_empty() else 1)
