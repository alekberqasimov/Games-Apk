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
		printerr("EMPLOYMENT_FAIL ",text_value)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"button unavailable "+str(b))
		return
	var p: Vector2=g.ui.transform*b.get_global_rect().get_center()
	check(g.hit_button(g.ui.transform.affine_inverse()*p)==b,"correct touch owner "+str(b))
	for flag in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=p
		e.index=3
		e.pressed=flag
		root.push_input(e,true)
func start():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
func base(role: String) -> Vector3:
	return g.STATION_POINT if role=="police" else g.taxi.base_for(role)
func walk(point: Vector3) -> void:
	g.yaw=0.0
	var start: Vector3=g.officer.position
	var scale:=0.5
	var first:=Vector2i(roundi(start.x/scale),roundi(start.z/scale))
	var last:=Vector2i(roundi(point.x/scale),roundi(point.z/scale))
	var grid:=AStarGrid2D.new()
	var lo:=Vector2i(mini(first.x,last.x)-11,mini(first.y,last.y)-11)
	var hi:=Vector2i(maxi(first.x,last.x)+12,maxi(first.y,last.y)+12)
	grid.region=Rect2i(lo,hi-lo)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for xx in range(lo.x,hi.x):
		for zz in range(lo.y,hi.y):
			var pos:=Vector3(xx*scale,0.13,zz*scale)
			if not g.foot_body_clear(pos,pos): grid.set_point_solid(Vector2i(xx,zz))
	grid.set_point_solid(first,false)
	grid.set_point_solid(last,false)
	var route:=grid.get_id_path(first,last)
	for id in route:
		var pos:=Vector3(id.x*scale,0.13,id.y*scale)
		for tick in range(16):
			var delta: Vector3=pos-g.officer.position
			if Vector2(delta.x,delta.z).length()<0.095: break
			g.move_officer(Vector2(delta.x,delta.z).limit_length(0.15)/0.15,0.02,true)
	for tick in range(16):
		var delta: Vector3=point-g.officer.position
		if Vector2(delta.x,delta.z).length()<0.095: break
		g.move_officer(Vector2(delta.x,delta.z).limit_length(0.15)/0.15,0.02,true)
	g.update_hud()
	check(g.officer.position.distance_to(point)<0.42,"physical walk to "+str(point)+" got "+str(g.officer.position)+" route "+str(route.size()))
func arrive() -> void:
	g.patrol_car.position=g.taxi.target()
	if g.taxi.phase=="home": g.patrol_car.rotation.y=g.parking.yaw(g.taxi.role)
	g.officer.position=g.taxi.target()
	g.patrol_car.speed=0
	g.update_hud()
func hire(role: String) -> void:
	check(g.employment.near(g)==role and g.profession=="none","correct hiring desk "+role)
	var before: Vector3=g.officer.position
	tap(g.workplace_button)
	check(g.profession==role and g.officer.position==before and g.profession_art.details[role].visible,"local hire + uniform "+role)
func buy(key: String, upgrade_before: int) -> void:
	tap(g.shop_button)
	check(g.profession_select.visible and g.profession_select.shop,"local cash desk")
	tap(g.profession_select.stock[key])
	check(g.career.balance==upgrade_before-int(g.CityEmployment.GOODS[key].price),"single genuine debit "+key)
	check(g.profession_select.stock[key].disabled,"prevents duplicate debit "+key)
	tap(g.profession_select.back)
func run():
	var which:=String(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else "police"
	if FileAccess.file_exists("user://patrol_profile.cfg"):
		quit(3)
		return
	start()
	await process_frame
	check(g.profession=="none" and not g.career.active and not g.profession_select.visible and not g.taxi_button.visible,"clean start has no selector, work or assignments")
	check(not g.dispatch_available() and not g.enter_button.visible,"no department vehicle or authority while unemployed")
	var first_balance: int=g.career.balance
	tap(g.profession_button)
	check(g.profession_select.visible and not g.profession_select.shop and g.profession_select.actions.size()==5 and g.profession_select.statement.text.contains("без работы"),"work menu only status")
	for b in g.profession_select.stock.values(): check(not b.visible,"status screen cannot buy or hire")
	for dims in [Vector2(1280,720),Vector2(1720,720),Vector2(1280,860),Vector2(1136,640),Vector2(760,428)]:
		g.fit_interface(Rect2(Vector2(5,3),dims))
		check(g.hit_button(g.profession_select.back.get_global_rect().get_center())==g.profession_select.back,"work status responsive")
	tap(g.profession_select.back)
	g.employment_action()
	check(g.profession=="none" and g.career.balance==first_balance,"no remote workdesk bypass")
	walk(base(which))
	hire(which)
	check(g.cars.size()==48 and g.population.bodies.size()==70,"living city peers unchanged after hire")
	g.career.balance=500 # purchase fixture; tests below assert exact deltas and actual driving attributes
	if which=="police":
		tap(g.shift_board_button)
		check(g.career.active and g.career.can_accept() and g.dispatch_available(),"police shift started at base")
		tap(g.workplace_button)
		check(g.profession=="police" and g.notice.contains("смену"),"cannot resign during active shift")
		var cash: int=g.career.balance
		g.career.xp=90
		g.career.reputation=46
		g.career.register_event("case_correct",10,1)
		check(g.career.rank_index==1 and g.career.shift_salary==80,"promotion at event, salary terms locked this shift")
		check(g.career.balance==cash,"rank never creates cash")
		check(g.offer_dispatch(0),"police dispatch works")
		g.cancel_dispatch()
		var prevshift: int=g.career.shifts_completed
		g.career.tick(g.CareerState.SHIFT_SECONDS)
		check(g.settle_career_if_ready() and g.career.shifts_completed==prevshift+1 and g.career.balance>cash,"completed shift paid once")
		var settled: int=g.career.balance
		check(not g.settle_career_if_ready() and g.career.balance==settled,"no duplicate settlement")
		var brakes: float=g.patrol_car.brake_power
		g.show_garage()
		check(g.garage_view and g.history_open,"police garage still accessible")
		g.buy_upgrade(1)
		check(g.fleet.brakes and g.patrol_car.brake_power>brakes and g.career.balance==settled-120,"useful police garage purchase")
		g.close_tablet()
		tap(g.shift_board_button)
		check(g.career.shift_salary==100 and g.career.shift_pay_rank==1,"new shift uses rank salary and bonus")
		tap(g.end_shift_button)
		check(not g.career.active and g.career.balance==settled-120,"unworked shift can close immediately without salary")
	else:
		buy(which,g.career.balance)
		var cash: int=g.career.balance
		tap(g.taxi_button)
		if which!="taxi":
			tap(g.dispatch_request_button)
			for i in range(4): await process_frame
			tap(g.service_radio_controls[0])
		check(g.taxi.allowed(g) and g.driving and g.taxi.phase=="pickup","role has real vehicle and assignment")
		check(not g.workplace_button.visible and (g.dispatch_request_button.visible==(which!="taxi")),"checkout and own-role radio exclusive")
		check(not g.career.player_on_duty and not g.career.can_accept(),"no police powers")
		if which=="taxi": check(g.patrol_car.brake_power==15.0,"taxi brakes have effect")
		if which=="medical": check(g.patrol_car.acceleration==4.9,"ambulance upgrade has effect")
		arrive()
		tap(g.taxi_button)
		if which=="fire":
			check(g.taxi.work_remaining==2.5,"fire equipment has effect")
			g.taxi.tick(g,2.5)
		else:
			arrive()
		g.update_hud()
		tap(g.taxi_button)
		check(g.career.balance>cash and g.career.wallet_history.back().kind==which,"completed work pay tracks only role")
		tap(g.enter_button if which=="taxi" else g.handback_button)
		arrive()
		tap(g.taxi_button)
		check(not g.driving and not g.taxi.active() and g.employment.near(g)==which,"returns official vehicle at real base")
	var prev_xp: int=g.career.xp
	# A second employer never accepts an already employed player.
	var alternative: String="taxi" if which=="police" else "police"
	walk(base(alternative))
	tap(g.workplace_button)
	check(g.profession==which and g.notice.contains("Сначала увольтесь"),"second simultaneous job rejected")
	walk(base(which))
	tap(g.workplace_button)
	if which!="taxi":
		check(g.profession==which and g.workplace_button.text.contains("Подтвердить"),"resignation requires explicit confirmation")
		tap(g.workplace_button)
	check(g.profession=="none" and not g.career.player_on_duty and g.career.xp==prev_xp,"local resignation retains track and frees movement")
	if which=="police":
		walk(g.CityEmployment.SHOP)
		buy("personal",g.career.balance)
		check(g.employment.own_car and g.employment.personal_stand.visible,"personal transport purchased")
		tap(g.enter_button)
		check(g.driving and g.employment.personal_driving and not g.siren_button.visible,"drive personal car while unemployed")
		var departure: Vector3=g.patrol_car.position
		for i in range(19): g.apply_drive_controls(0.46,0.0,false,0.04)
		for i in range(12): g.apply_drive_controls(0.0,0.0,true,0.04)
		check(g.patrol_car.position.distance_to(departure)>0.25,"personal car moves under real powertrain")
		g.update_hud()
		tap(g.enter_button)
		check(not g.driving and g.employment.personal_stand.visible,"legal curb parking")
	if which=="fire":
		g.save_profile()
		g.queue_free()
		await process_frame
		start()
		check(g.profession=="none" and not g.career.can_accept() and g.taxi.fire_jobs==1,"unemployed restart keeps former fire progress")
	walk(base(alternative))
	hire(alternative)
	var wallet: int=g.career.balance
	var rank: int=g.career.rank_index
	var log_size: int=g.employment.history.size()
	g.save_profile()
	g.queue_free()
	await process_frame
	start()
	check(g.profession==alternative and g.career.balance==wallet and g.career.rank_index==rank and g.employment.history.size()==log_size,"real restart preserves work, wallet, rank and history")
	if which=="police": check(g.fleet.brakes and g.employment.own_car,"garage and car survive restart")
	else: check(g.employment.upgrades.get(which,false),"prior employer upgrade persisted")
	for i in range(200): g.advance_traffic(0.05)
	check(g.cars.size()==48 and g.population.bodies.size()==70,"city continues after switch and restart")
	if which=="police":
		# Legacy high XP/low rank and a contradictory 1.3-era taxi phase.
		var cfg:=ConfigFile.new()
		check(cfg.load("user://patrol_profile.cfg")==OK,"legacy fixture")
		cfg.erase_section("employment")
		cfg.set_value("profession","selected","taxi")
		var legacy: Dictionary=cfg.get_value("progression","state")
		legacy["active"]=true
		legacy["rank_index"]=0
		legacy["xp"]=1700
		legacy["reputation"]=90
		cfg.set_value("progression","state",legacy)
		cfg.set_value("civilian_taxi","state",{"v":2,"phase":"onboard","role":"taxi","jobs":5,"earned":100})
		cfg.save("user://patrol_profile.cfg")
		g.queue_free()
		await process_frame
		start()
		check(g.profession=="taxi" and g.career.rank_index==6 and g.career.balance==wallet and g.taxi.earned==100 and not g.taxi.active(),"legacy corrected rank, no pending overlap or retroactive income")
	if issues==0: print("EMPLOYMENT_LAUNCH_OK role=",which," walk_hire=true resign=true purchase_effect=true restart=true city=48/70")
	quit(0 if issues==0 else 4)
