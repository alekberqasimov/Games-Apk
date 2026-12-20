extends "res://tools/service_handoff_smoke.gd"
# Reproduce queue=3 + a real social offer. Touch is injected through viewport,
# not via Button.emit_signal nor by invoking the callback under test.
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	await boot()
	g.officer.position=g.STATION_POINT
	g.update_hud();tap(g.workplace_button);tap(g.shift_board_button)
	g.foot_objective.vehicle_intro_until=-1.0
	for in_car: bool in [false,true]:
		if in_car:
			g.officer.position=g.patrol_car.position+Vector3(2,.08,0)
			g.update_hud();tap(g.enter_button)
			check(g.driving,"actual entry preserved")
		g.fit_interface(Rect2(Vector2(6,4),Vector2(798,448)))
		var scene: Vector3=g.social.people[17].home
		if not in_car: g.officer.position=scene
		var calls=g.social_dispatch
		calls.district_times.clear()
		calls.now=maxf(calls.next_offer,calls.now)+30
		g.social.tick(.25,23.0,scene)
		check(calls.offer_from_world() and calls.offered(),"real candidate makes a new offer, no fabricated event")
		g.radio_pending.assign([2,2,2])
		g.update_hud()
		var legacy: Button=g.get("social_accept_button")
		print("SOCIAL_QUEUE_CASE driving=",in_car," label=",g.dispatch_request_button.text," detached_accept=",is_instance_valid(legacy) and legacy.visible," detached_skip=",g.social_cancel_button.visible)
		check(g.dispatch_request_button.is_visible_in_tree() and g.dispatch_request_button.text=="Вызов" and (not is_instance_valid(legacy) or not legacy.visible) and not g.social_cancel_button.visible,"exactly one current offer entry, no detached accept/skip or queue badge")
		var b: Button=g.dispatch_request_button
		var px:=18 if in_car else b.get_theme_font_size("font_size")
		var text_width:=b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		check(text_width<=b.size.x-12.0,"caption fits existing in-car or walking geometry")
		var offer_text: String=calls.text().split(" • ")[-1]
		tap(b); await process_frame
		check(calls.offered() and not calls.active() and g.radio_panel.visible,"opening radio cannot silently accept")
		var decline: Button=g.get("radio_decline_offer_button")
		check(g.radio_info.text.contains(offer_text) and g.radio_service_info.text.contains("3"),"radio owns the named actual offer; queue shown separately inside")
		if is_instance_valid(decline):
			await reveal(decline);tap(decline)
			check(calls.call.is_empty() and not g.radio_panel.visible and g.radio_pending==[2,2,2],"skip exactly this social offer, preserve all pending radio requests")
		else:
			check(false,"dismiss button belongs inside the radio")
			tap(g.radio_close_float); calls.clear_call("",false)
		g.radio_pending.clear()
		g.update_hud()
		check(g.offer_dispatch(2),"ordinary real road offer")
		check(not g.dispatch_action_button.visible and not g.dispatch_cancel_button.visible and not g.overlay.incident_visible,"road offer has no detached buttons or pre-accept objective")
		tap(b); await process_frame
		var primary: Button=g.radio_menu_actions[0]
		var first_id: int=g.dispatch.serial
		var pay: int=g.career.balance
		if is_instance_valid(decline):
			await reveal(decline)
			var press: Vector2=decline.get_global_rect().get_center()
			world_touch(press,true)
			g.finish_dispatch("expired")
			check(g.offer_dispatch(2),"world replaces expired offer with a different real call")
			g.refresh_radio_panel(false)
			world_touch(press,false)
			check(g.dispatch.phase=="offered" and g.dispatch.serial!=first_id,"held skip cannot dismiss replacement offer")
		await reveal(primary);tap(primary)
		check(g.dispatch.phase=="enroute" and g.overlay.incident_visible and not g.radio_panel.visible and g.career.balance==pay,"actual explicit acceptance returns to the old cockpit/foot objective")
		if not g.dispatch.active():continue
		g.finish_dispatch("declined")
	print("SINGLE_RADIO_OFFER checks_failed=",errors.size())
	quit(0 if errors.is_empty() else 1)
