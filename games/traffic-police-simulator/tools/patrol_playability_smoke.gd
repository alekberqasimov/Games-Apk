extends "res://tools/service_radio_smoke.gd"
# Real scene and transformed touch; headless projection verifies geometry, not pixels.
func pointer(p: Vector2,down: bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=8
	event.position=g.ui.transform*p
	event.pressed=down
	root.push_input(event,true)

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for f in range(4): await process_frame
	var center: Vector3=g.roads.nodes[4]
	g.officer.position=center+Vector3(0,0.08,8)
	g.update_hud()
	check(not g.regulator_marker.visible, "off duty: no guide")
	var tray=g.equipment_tray
	check(tray.title.text=="ОСНАЩЕНИЕ" and tray.use_button.text=="Использовать" and tray.tiles.traffic.text.ends_with("Жезл") and tray.tiles.radar.text.ends_with("Радар"),"Russian item and action labels; existing traffic wand identified unambiguously")
	g.officer.position=g.STATION_POINT
	g.update_hud(); tap(g.workplace_button); tap(g.shift_board_button)
	g.clock=40.0
	g.foot_objective.vehicle_intro_until=-1
	g.fit_interface(Rect2(Vector2(6,3),Vector2(794,446)))
	g.officer.position=center+Vector3(0,0.08,9)
	g.update_hud()
	check(g.traffic_button.visible and g.regulator_marker.visible,"eligible junction already shows the same circle before asking to start")
	tap(g.traffic_button)
	check(g.roads.manual_node<0,"outside circle never acquires junction")
	g.traffic_job_node=4; g.update_regulator_marker(); g.update_hud()
	check(g.regulator_marker.visible and g.overlay.foot_goal_visible and g.foot_objective.step.text.contains("круг"),"assigned jam owns a real on-foot destination and visible text")
	# Measure the actual native font against the styled, rendered button interior.
	for tile in tray.tiles.values():
		var b: Button=tile
		var font:=b.get_theme_font("font")
		var font_size:=b.get_theme_font_size("font_size")
		var inner:=b.size.x-b.get_theme_stylebox("normal").get_minimum_size().x
		for line in b.text.split("\n"):
			check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=inner,"Russian equipment label fits button: "+line)
	var wrong: Vector3=g.roads.nodes[5]
	g.officer.position=wrong+Vector3(0,0.08,0)
	g.roads.owners.erase(5)
	g.toggle_traffic_control()
	check(g.roads.manual_node<0 and g.traffic_job_node==4,"another junction cannot silently consume assigned jam")
	if g.roads.manual_node>=0: g.finish_traffic_control(false)
	g.traffic_job_node=4; g.officer.position=center+Vector3(0,0.08,7); g.update_hud()
	check(not g.dispatch_available() and not g.offer_dispatch(g.DispatchMission.LOST_CARGO),"automatic calls cannot interrupt a scheduled jam")
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	check(g.radio_menu_actions[0].disabled and g.radio_info.text.contains("Пробка"),"same jam appears in radio and the main request is unavailable")
	var cancel_btn: Button=g.radio_menu_actions[2]
	check(cancel_btn.text.contains("Отменить"),"jam callback names the cancel action")
	tap(cancel_btn)
	check(g.traffic_job_node<0 and not g.radio_panel.visible and g.dispatch_available(),"actual cancel releases job with ordinary calls restored")
	g.traffic_job_node=-1
	g.officer.position=g.patrol_car.position+Vector3(2,0.08,0)
	g.update_hud(); tap(g.enter_button)
	check(g.driving,"use actual patrol car")
	g.first_person=true; g.yaw=0; g.pitch=0.04; g.patrol_car.rotation.y=0.0
	g.patrol_car.position=center+Vector3(3.25,0.08,25); g.officer.position=g.patrol_car.position
	g.update_camera(1.0); g.update_hud()
	var middle: Vector2=g.camera.unproject_position(center+Vector3.UP*0.12)
	var far_edge: Vector2=g.camera.unproject_position(center+Vector3(1.28,0.12,0))
	print("JUNCTION_APPROACH distance=25 width_viewport_px=", snappedf(middle.distance_to(far_edge)*2.0,0.1)," visible=",g.regulator_marker.visible)
	check(g.regulator_marker.visible and g.regulator_marker.position.distance_to(center)<0.25 and not g.camera.is_position_behind(center),"cockpit approach sees active nearby junction marker, not a HUD replacement")
	var pointer_mesh:=g.get_node_or_null("RegulatorApproachPointer") as MeshInstance3D
	check(is_instance_valid(pointer_mesh) and pointer_mesh.visible,"single raised 3D cue visible only on approach")
	if is_instance_valid(pointer_mesh):
		var lowest:=INF
		for heading in [0.0,PI*0.5,PI,PI*1.5]:
			for driver_eye in [false,true]:
				g.first_person=driver_eye; g.patrol_car.rotation.y=heading; g.yaw=heading
				g.patrol_car.position=center+Vector3(3.25,0.08,25).rotated(Vector3.UP,heading)
				g.officer.position=g.patrol_car.position; g.update_camera(1.0); g.update_hud()
				var tip:=g.camera.unproject_position(pointer_mesh.position-Vector3.UP*0.26) as Vector2
				var top:=g.camera.unproject_position(pointer_mesh.position+Vector3.UP*0.26) as Vector2
				lowest=minf(lowest,tip.distance_to(top))
				check(pointer_mesh.visible and not g.camera.is_position_behind(pointer_mesh.position),"guide ahead from all four approaches and both cameras")
		print("JUNCTION_CUE native_projection poses=8 min_viewport_px=",snappedf(lowest,0.1))
		check(lowest>=3.5,"upright cue has nonzero readable geometric extent even at grazing angles")
	g.traffic_job_node=4; g.update_regulator_marker(); g.update_hud()
	g.career.player_on_duty=false; g.update_hud()
	check(not g.regulator_marker.visible and not g.overlay.incident_visible,"ended shift cannot leave previous job marker on map or road")
	g.traffic_job_node=-1; g.career.player_on_duty=true; g.update_hud()
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	check(g.radio_panel.visible,"role radio opens inside cockpit")
	check(not g.radio_info.text.contains("\\n") and g.radio_info.text.count("\n")>=1,"radio status renders actual separate lines")
	var primary: Button=g.radio_menu_actions[0]
	var point:=primary.get_global_rect().get_center()
	check(g.hit_button(point)==primary,"request target reachable on compact screen")
	pointer(point,true)
	check(g.offer_dispatch(g.DispatchMission.LOST_CARGO),"fixture offers real job while request button is held")
	g.refresh_radio_panel(false)
	var serial: int=g.dispatch.serial
	check(g.radio_info.text.contains(g.dispatch.incident_title()),"proposal names actual incident before commitment")
	pointer(point,false)
	check(g.dispatch.phase=="offered" and g.radio_panel.visible,"held request must not accept a different action on release")
	if g.dispatch.phase=="offered":
		tap(primary)
		check(g.dispatch.phase=="enroute" and g.dispatch.serial==serial and not g.radio_panel.visible,"fresh explicit tap accepts same job once")
	print("PLAYABILITY_AUDIT checks_failed=",errors.size())
	quit(0 if errors.is_empty() else 1)
