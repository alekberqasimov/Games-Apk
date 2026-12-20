extends "res://tools/service_radio_smoke.gd"
# Select one deterministic type in the game queue; all dispatch decisions use the real native touch targets.
func spawn() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	g.fit_interface(Rect2(Vector2(18,8),Vector2(820,462)))
	g.update_hud()

func reopen() -> void:
	g.queue_free()
	await process_frame
	await spawn()

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	await spawn()
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.workplace_button)
	check(g.profession=="police" and not g.career.active,"real fresh hire")
	# Synthetic veteran threshold fixture; the actual completion provides the remaining 25 XP.
	g.career.xp=75
	check(g.save_profile()==OK,"fixture saved before work")
	await reopen()
	check(g.career.xp==75 and g.career.rank_index==0 and not g.career.active,"loaded fixture")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.shift_board_button)
	var serial: int=g.dispatch.serial
	var scenario: int=g.DispatchMission.LOST_CARGO
	g.radio_pending.assign([scenario])
	g.update_hud()
	tap(g.dispatch_request_button)
	for f in range(3): await process_frame
	tap(g.radio_menu_actions[0])
	check(g.dispatch.kind==scenario and g.dispatch.phase=="offered" and g.dispatch.serial==serial+1,"one real radio offer")
	tap(g.radio_menu_actions[0])
	check(g.dispatch.phase=="enroute" and not g.radio_panel.visible,"a second touch accepts that offer")
	if g.dispatch.phase!="enroute": quit(1); return
	var old_balance: int=g.career.balance
	var target: int=g.dispatch.target
	var n: Node3D=g.cars[target].node
	var first: Vector3=g.cargo_items[0].global_position
	var second: Vector3=g.cargo_items[1].global_position
	check(first.distance_to(second)>g.CARGO_REACH*2 and g.walkable(first) and g.walkable(second),"two distinct reachable objects")
	check(g.cargo_scene.visible and g.cargo_items[0].visible and g.cargo_items[1].visible,"cargo exists in actual scene")
	g.finish_dispatch("complete")
	check(g.dispatch.active() and g.career.calls_done==0 and g.career.xp==75,"cannot complete the offered cargo early")
	g.officer.position=Vector3(108,0,83)
	g.update_hud()
	check(g.dispatch_action_button.disabled,"can't report from another location")
	# Shorten the drive only. Walk from/to the actual pickup points using movement code.
	g.officer.position=first
	g.update_hud()
	tap(g.dispatch_action_button)
	check(g.dispatch.phase=="secure" and g.dispatch_action_button.text=="Убрать предмет 1/2","arrival does not collect cargo")
	tap(g.dispatch_action_button)
	check(g.dispatch.phase=="survey" and g.dispatch.cargo_collected==1 and not g.cargo_items[0].visible and g.cargo_items[1].visible,"only first item is collected by touch")
	var map_target: Vector2=g.overlay.incident_pos
	check(map_target.is_equal_approx(Vector2(second.x,second.z)),"next map marker belongs to second actual item")
	check(g.dispatch_action_button.disabled,"same position cannot collect item two")
	g.report_dispatch(0)
	check(g.dispatch.phase=="survey" and g.career.calls_done==0,"cannot finish with an item remaining")
	if "--cancel-cargo" in OS.get_cmdline_user_args():
		tap(g.dispatch_cancel_button)
		check(not g.dispatch.active() and not g.cargo_scene.visible and g.cars[target].state=="drive","partial cancellation returns car to traffic and clears props")
		check(g.career.calls_done==0 and g.career.xp==75 and g.career.pending_rewards==0 and g.career.balance==old_balance,"partial cancellation earns no credit")
		check(g.dispatch_log.size()==1 and g.dispatch_log.back().cargo_collected==1 and not g.dispatch_log.back().has("progress"),"incomplete work is recorded without a reward receipt")
		await reopen()
		check(g.career.calls_done==0 and g.career.xp==75 and g.career.pending_rewards==0 and not g.dispatch.active(),"partial cancellation stays unpaid on reload")
		if errors.is_empty(): print("SHIFT_DISPATCH_CANCEL_OK partial=true persisted=true no_credit=true")
		quit(0 if errors.is_empty() else 1)
		return
	var local_direction: Vector3=(second-first).normalized().rotated(Vector3.UP,-g.yaw)
	for i in range(40):
		if g.officer.position.distance_to(second)<g.CARGO_REACH*0.85: break
		g.move_officer(Vector2(local_direction.x,local_direction.z),0.08,false)
	g.update_hud()
	check(g.officer.position.distance_to(second)<g.CARGO_REACH,"actual officer can walk from item one to item two")
	tap(g.dispatch_action_button)
	check(g.dispatch.phase=="decision" and g.dispatch.cargo_collected==2 and not g.cargo_items[1].visible,"second touch clears the second item")
	tap(g.dispatch_report_buttons[0])
	check(g.dispatch.phase=="service" and g.career.xp==75 and g.career.balance==old_balance,"filing is not instant payment")
	g.update_dispatch(g.DispatchMission.SERVICE_TIME)
	var reward:=int(g.DispatchMission.CATALOG[scenario].bonus)
	check(not g.dispatch.active() and g.cars[target].state=="drive" and n.visible and not g.cargo_scene.visible,"resolved roadway physically clears without impounding the driver's car")
	check(g.career.xp==100 and g.career.rank_index==1 and g.career.calls_done==1 and g.career.pending_rewards==reward and g.career.balance==old_balance,"one actual promotion and credit pending settlement")
	var receipt: Dictionary=g.dispatch_log.back()
	check(receipt.cargo_collected==2 and receipt.progress.xp==25 and receipt.progress.rep==2 and receipt.progress.rank_after==1 and receipt.progress.bonus==reward,"receipt uses actual applied deltas")
	g.finish_dispatch("complete")
	check(g.career.calls_done==1 and g.dispatch_log.size()==1,"duplicate finish does nothing")
	await reopen()
	check(g.career.active and g.career.calls_done==1 and g.career.xp==100 and g.career.pending_rewards==reward and not g.dispatch.active(),"completion and promotion survive actual relaunch; no old scene")
	check(g.dispatch_log.size()==1 and g.dispatch_log.back().progress==receipt.progress and g.dispatch.serial==serial+1,"exact receipt restored")
	g.update_dispatch(g.DispatchMission.SERVICE_TIME)
	check(g.career.calls_done==1 and g.career.pending_rewards==reward,"restored game cannot credit old dispatch twice")
	g.update_hud()
	tap(g.history_button)
	tap(g.history_dispatch_tab)
	check(g.tablet_result.text.contains("25 XP") and g.tablet_result.text.contains("Младший сержант") and g.tablet_sum.text.contains("Выполнено: 1"),"new receipt preserves existing journal totals")
	tap(g.tablet_close)
	tap(g.career_button)
	check(g.tablet_result.text.contains("25 XP") and g.tablet_result.text.contains("Следующее повышение"),"career actually renders receipt and rank target")
	tap(g.tablet_close)
	var expected: int=g.career.projected_pay()
	g.update_career(g.CareerState.SHIFT_SECONDS)
	check(not g.career.active and g.career.balance==old_balance+expected and g.career.statements.size()==1 and g.career.statements.back().rewards==reward,"one real settled shift")
	await reopen()
	g.update_career(g.CareerState.SHIFT_SECONDS)
	check(g.career.balance==old_balance+expected and g.career.statements.size()==1 and g.career.shifts_completed==1,"no second settlement after reopening")
	g.update_hud()
	tap(g.career_button)
	check(g.tablet_result.text.contains("Итог смены") and g.tablet_result.text.contains(str(expected)+" AZN"),"pay summary shown on real career screen")
	if errors.is_empty(): print("SHIFT_DISPATCH_PROGRESS_OK live_touch=true cargo=2 promotion=true persisted=true no_duplicate=true")
	quit(0 if errors.is_empty() else 1)
