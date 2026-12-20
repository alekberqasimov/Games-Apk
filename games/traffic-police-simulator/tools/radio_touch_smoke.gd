extends SceneTree
# Exercise the actual landscape HUD, transformed screen events and clipped controls.
var g
var errors: Array[String]=[]
func _initialize():
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)
		printerr("RADIO_TEST_FAIL ",message)

func send_touch(p: Vector2, pressed: bool, cancelled: bool=false) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=7
	e.pressed=pressed
	e.canceled=cancelled
	e.position=g.ui.transform*p
	root.push_input(e,true)

func drag(p: Vector2) -> void:
	var e:=InputEventScreenDrag.new()
	e.index=7
	e.position=g.ui.transform*p
	root.push_input(e,true)

func tap(p: Vector2) -> void:
	send_touch(p,true)
	send_touch(p,false)

func probe() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(4): await process_frame
	g.career.active=true
	g.career.rank_index=7
	g.update_hud()
	tap(g.dispatch_request_button.get_global_rect().get_center())
	for i in range(4): await process_frame
	check(g.radio_panel.visible,"HUD button must open radio")
	check(not g.radio_units.visible and g.radio_crew_toggle.visible,"crew tools start collapsed")
	tap(g.radio_crew_toggle.get_global_rect().get_center())
	for i in range(3): await process_frame
	check(g.radio_units.visible and g.radio_menu_actions[3].visible,"real crew toggle restores commands")
	# Restrict visible height as on a short landscape display so the target really requires scrolling.
	g.radio_panel.size.y=310
	for i in range(3): await process_frame
	var scroll: Rect2=g.radio_scroll.get_global_rect()
	var request: Button=g.radio_menu_actions[3]
	var clipped: Vector2=request.get_global_rect().get_center()
	check(not scroll.has_point(clipped),"dispatch action starts below viewport")
	tap(clipped)
	check(g.crew_radio_jobs.is_empty(),"invisible action must not dispatch")
	var selected: Button=g.radio_units
	tap(selected.get_global_rect().get_center())
	var id: int=g.radio_selected_unit
	check(id==g.ambient_patrol_ids[1],"second crew must actually be selected")
	# Font metrics and viewport layout differ between the CI engine and desktop.
	# Make genuine bounded swipes until the row enters the viewport; don't assume
	# one 190-pixel movement is enough, and never set scroll_vertical in the test.
	for attempt in range(8):
		scroll=g.radio_scroll.get_global_rect()
		var off: float=request.get_global_rect().get_center().y-scroll.get_center().y
		var span:=minf(absf(off),scroll.size.y*0.55)
		if attempt>0 and scroll.grow(-8).has_point(request.get_global_rect().get_center()):
			break
		var step:=Vector2(0,signf(off)*span*0.5)
		var p:=scroll.get_center()+step
		send_touch(p,true)
		drag(scroll.get_center()-step)
		send_touch(scroll.get_center()-step,false)
		for i in range(3): await process_frame
	check(g.radio_scroll.scroll_vertical>0,"touch drag must scroll")
	check(g.crew_radio_jobs.is_empty() and g.radio_panel.visible,"drag must not trigger a command")
	var target: Vector2=request.get_global_rect().get_center()
	check(scroll.has_point(target),"real dispatch action must now be visible: scroll=%s target=%s pos=%d" % [scroll,target,g.radio_scroll.scroll_vertical])
	send_touch(target,true)
	send_touch(target,false,true)
	check(g.crew_radio_jobs.is_empty(),"cancelled tap must not dispatch")
	var before: Vector3=g.cars[id]["node"].position
	tap(target)
	check(g.crew_radio_jobs.has(id) and g.crew_radio_jobs.size()==1,"tap creates exactly one job for selected crew")
	check(not g.radio_panel.visible and not g.radio_close_float.visible,"accepting backup restores game controls immediately")
	if g.radio_panel.visible: tap(g.radio_close_float.get_global_rect().get_center())
	tap(g.dispatch_request_button.get_global_rect().get_center())
	for i in range(3): await process_frame
	tap(g.radio_crew_toggle.get_global_rect().get_center())
	for i in range(3): await process_frame
	var other:=g.radio_menu_actions[3] as Button
	for swipe in range(9):
		var area: Rect2=g.radio_scroll.get_global_rect()
		if area.grow(-7).has_point(other.get_global_rect().get_center()): break
		var sign_dir:=signf(other.get_global_rect().get_center().y-area.get_center().y)
		var begin:=area.get_center()+Vector2(0,area.size.y*.22*sign_dir);var end:=area.get_center()-Vector2(0,area.size.y*.22*sign_dir)
		send_touch(begin,true);drag(end);send_touch(end,false)
		for f in range(3): await process_frame
	check(g.radio_scroll.get_global_rect().has_point(other.get_global_rect().get_center()),"repeated backup control reached via swipe")
	check(other.disabled,"same request disabled while one unit is assigned")
	tap(other.get_global_rect().get_center())
	check(g.crew_radio_jobs.size()==1 and g.crew_radio_jobs.has(id),"repeated physical tap never recruits another free crew")
	check(not g.service_radio.can_request("self"),"other reserve button cannot duplicate the same backup")
	for tick in range(150):
		g.advance_traffic(0.05)
	check(before.distance_to(g.cars[id]["node"].position)>1.0,"selected crew must physically move")
	tap(g.radio_close_float.get_global_rect().get_center())
	check(not g.radio_panel.visible and not g.radio_close_float.visible,"close via floating touch control")
	if errors.is_empty():
		print("RADIO_TOUCH_RC_OK clipped=true scroll=true cancel=true selected_crew_moved=true")
	quit(0 if errors.is_empty() else 1)
