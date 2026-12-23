extends SceneTree
var g
var issues:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	call_deferred("run")

func check(ok: bool, text_value: String) -> void:
	if not ok:
		issues+=1
		printerr("PROFESSION_LAUNCH_FAIL ",text_value)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"button unavailable "+str(b))
		return
	var p: Vector2=g.ui.transform*b.get_global_rect().get_center()
	for flag in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=p
		e.index=3
		e.pressed=flag
		root.push_input(e,true)
func run():
	var which:=String(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else "police"
	if FileAccess.file_exists("user://patrol_profile.cfg"):
		quit(3)
		return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	check(g.profession_select.visible and g.profession_select.first_entry,"first selection appears on real fresh app launch")
	for bounds in [Vector2(1280,720),Vector2(1720,720),Vector2(1280,860),Vector2(1136,640),Vector2(760,428)]:
		g.fit_interface(Rect2(Vector2(5,3),bounds))
		for b in g.profession_select.cabinet.values():
			var pos: Vector2=b.get_global_rect().get_center()
			check(g.hit_button(pos)==b,"touch/safe area at "+str(bounds))
			check(b.size.x>=440 and b.size.y>=150,"large selection targets")
	check(not g.profession_select.back.visible and FileAccess.file_exists("user://patrol_profile.cfg")==false,"selection remains first entry until choice")
	tap(g.profession_select.cabinet[which])
	check(g.profession==which and not g.profession_select.visible and g.profession_art.details[which].visible,"selected role and its outfit")
	for role in g.ProfessionSelect.ORDER:
		if role!=which: check(not g.profession_art.details[role].visible,"no wrong uniform")
	if which=="police":
		check(g.career.can_accept() and g.dispatch_available() and g.enter_button.visible,"patrol-ready at station")
		tap(g.enter_button)
		check(g.driving,"can use police car")
		g.offer_dispatch(0)
		check(g.dispatch.active(),"police can get calls")
	else:
		check(g.career.active and not g.career.can_accept() and g.taxi_button.visible,"genuine independent role without completed police shift")
		check(g.officer.position==g.taxi.base_for(which),"role's own base")
		tap(g.taxi_button)
		check(g.taxi.allowed(g) and g.driving and g.taxi.phase=="pickup","takes own working vehicle")
		var pos: Vector3=g.taxi.target()
		g.patrol_car.position=pos
		g.officer.position=pos
		g.patrol_car.speed=0
		g.update_hud()
		tap(g.taxi_button)
		check(g.taxi.phase==("working" if which=="fire" else "onboard"),"usable first role-specific dispatch")
		check(not g.siren_button.visible and not g.career_button.visible and not g.dispatch_request_button.visible and not g.profession_button.visible,"role cannot run police jobs or switch in transit")
	var initial_balance: int=g.career.balance
	var saved_phase: String=g.taxi.phase
	g.save_profile()
	g.queue_free()
	await process_frame
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	check(g.profession==which and not g.profession_select.visible and g.profession_art.details[which].visible,"normal restart returns selected role")
	check(g.career.balance==initial_balance and g.taxi.phase==(saved_phase if saved_phase!="working" else "pickup"),"restart keeps wallet and unfinished job")
	if which!="police": check(g.taxi.allowed(g) and g.driving and not g.career.player_on_duty,"resume role vehicle and assignments after restart")
	if which=="medical":
		# 1.2 stored an off-duty call but did not store a chosen profession.
		var legacy:=ConfigFile.new()
		check(legacy.load("user://patrol_profile.cfg")==OK,"read legacy migration fixture")
		legacy.erase_section("profession")
		var police: Dictionary=legacy.get_value("progression","state")
		police["active"]=false
		legacy.set_value("progression","state",police)
		legacy.save("user://patrol_profile.cfg")
		g.queue_free()
		await process_frame
		g=load("res://main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		check(g.profession=="medical" and not g.career.active and g.taxi.phase=="onboard" and g.driving,"migrates existing legitimate 1.2 ambulance call")
	if issues==0: print("PROFESSION_LAUNCH_OK role=",which," first_run=true touch=true actual_task=true restarted=true")
	quit(0 if issues==0 else 4)
