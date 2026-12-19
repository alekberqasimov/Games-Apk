extends "res://tools/service_radio_smoke.gd"
# Exact ordinary modal lifecycle through transformed touch: no direct accept calls.

func reveal(control: Button) -> void:
	for trial in range(14):
		var rect: Rect2=g.radio_scroll.get_global_rect()
		var centre:=control.get_global_rect().get_center()
		if rect.grow(-6.0).has_point(centre): return
		var direction:=signf(centre.y-rect.get_center().y)
		var p:=rect.get_center()+Vector2(0,direction*rect.size.y*.28)
		var q:=rect.get_center()-Vector2(0,direction*rect.size.y*.28)
		var e:=InputEventScreenTouch.new()
		e.index=9; e.position=g.ui.transform*p; e.pressed=true
		root.push_input(e,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=e.index; drag.position=g.ui.transform*q
		root.push_input(drag,true)
		e.position=g.ui.transform*q; e.pressed=false
		root.push_input(e,true)
		await process_frame
	check(false,"row couldn't be reached by mobile scrolling "+control.text)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var role:=String(args[0]) if not args.is_empty() else "police"
	var baseline: bool=args.has("baseline")
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for f in range(4): await process_frame
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	check(not g.dispatch_request_button.visible,"off shift has no radio")
	if role=="police": tap(g.shift_board_button)
	else: tap(g.taxi_button)
	g.fit_interface(Rect2(Vector2(4,3),Vector2(760,428)))
	g.update_hud()
	check(g.dispatch_request_button.visible and g.service_radio.enabled(),"actual hired on duty radio")
	tap(g.dispatch_request_button)
	for f in range(4): await process_frame
	check(g.radio_panel.visible and g.radio_close_float.visible,"actual radio modal opens")
	g.update_hud()
	if role=="police":
		check(not g.workplace_button.visible,"normal world desk hidden behind modal")
		tap(g.radio_close_float)
		print("RADIO_FLOW_CLOSE role=police desk_immediate=",g.workplace_button.visible," active=",g.career.active)
		if not baseline: check(g.workplace_button.visible and not g.radio_panel.visible,"world desk restored in same input callback")
		g.update_hud()
		tap(g.dispatch_request_button)
		for f in range(4): await process_frame
		var request: Button=g.radio_menu_actions[0]
		await reveal(request)
		tap(request)
		print("RADIO_FLOW_OFFER role=police phase=",g.dispatch.phase," panel=",g.radio_panel.visible," action=",request.text)
		if baseline:
			g.career.active=false
			g.career.player_on_duty=false
			g.dispatch_action()
			print("RADIO_FLOW_STALE role=police phase=",g.dispatch.phase," active=",g.career.active)
			quit(0)
			return
		check(g.dispatch.phase=="offered" and g.radio_panel.visible and request.text=="Принять вызов","first touch only offers and the same radio screen presents acceptance")
		var serial: int=g.dispatch.serial
		var wallet: int=g.career.balance
		await reveal(request)
		tap(request)
		check(not g.radio_panel.visible and g.dispatch.phase=="enroute" and g.dispatch.serial==serial and g.career.balance==wallet,"next touch accepts exact call once without award, focus returns to world")
		g.dispatch.phase="offered" # simulate a stale queued callback at shift boundary, not a natural completion.
		g.career.active=false
		g.career.player_on_duty=false
		g.dispatch_action()
		check(g.dispatch.phase=="offered" and g.dispatch.serial==serial,"stale offered callback cannot accept out of duty")
	else:
		var initial: int=g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs
		tap(g.radio_close_float)
		check(not g.radio_panel.visible,"service float close has no modal leftover")
		tap(g.dispatch_request_button)
		for f in range(4): await process_frame
		var request: Button=g.service_radio_controls[0]
		await reveal(request)
		tap(request)
		check(not g.radio_panel.visible and g.taxi.phase=="pickup" and not g.navigation_goal().is_empty(),"real dispatcher accepts the service call from its own radio")
		g.update_hud()
		tap(g.dispatch_request_button)
		for f in range(4): await process_frame
		check(g.radio_panel.visible and request.disabled and g.radio_info.text.contains("Принят текущий выезд"),"status explains active call; button cannot queue a duplicate")
		tap(g.radio_close_float)
		check(not g.radio_panel.visible and g.taxi.phase=="pickup" and (g.taxi.medical_jobs if role=="medical" else g.taxi.fire_jobs)==initial,"focus restores without case or payout changes")
	if errors.is_empty(): print("RADIO_FLOW_OK role="+role+" live_touch=true focused=true no_duplicate_job=true")
	quit(0 if errors.is_empty() else 1)
