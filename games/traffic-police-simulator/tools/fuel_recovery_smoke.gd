extends "res://tools/fuel_stops_smoke.gd"
# Literal 0 L mobile touch, exact debit and persistent one-time reserve rules.
var midroad:=Vector3(3.25,.08,-38.5)

func boot() -> void:
	load_game()
	for i in range(4): await process_frame

func buy_private() -> void:
	g.officer.position=g.employment.SHOP
	g.update_hud()
	tap(g.shop_button)
	tap(g.profession_select.stock.personal)
	tap(g.profession_select.back)
	enter_private()

func enter_private() -> void:
	g.officer.position=g.employment.personal_pos+Vector3(1.80,.08,0)
	g.update_hud()
	tap(g.enter_button)
	require(g.driving and g.employment.personal_driving,"native private car entry")
	for i in range(2): await process_frame

func place(p: Vector3,speed: float=0.0) -> void:
	g.patrol_car.position=p
	g.officer.position=p
	g.patrol_car.rotation.y=0.0
	g.patrol_car.speed=speed
	g.update_hud()

func staged_open_street() -> Vector3:
	var obstacles: Array[Node3D]=[]
	obstacles.assign(g.drive_obstacles)
	obstacles.append_array(g.parked_bodies)
	for traffic in g.cars: obstacles.append(traffic.node)
	for z in [-38.5,-46.5,-125.5,43.5,31.5,125.5,112.5,35.5]:
		var start:=Vector3(3.25,.08,float(z))
		var clear:=true
		for metre in range(7):
			if not g.patrol_car.move_clear(start-Vector3(0,0,metre),0.0,obstacles,g.population.bodies,false):
				clear=false
				break
		if clear: return start
	return Vector3.INF

func panel() -> void:
	if not g.dash.settings: tap(g.dash.keys.setup)
	require(g.dash.settings,"native driving settings open")

func run() -> void:
	if FileAccess.file_exists(PROFILE): quit(3); return
	var args:=OS.get_cmdline_user_args()
	await boot()
	if not args.is_empty() and args[0] in ["police","taxi","medical","fire"]:
		await active_service(String(args[0]))
		return
	g.career.balance=900
	await buy_private()
	var id: String=g.fuel_stops.key()
	midroad=staged_open_street()
	require(midroad.is_finite(),"isolated fixture found a collision-free real driving line")
	if not midroad.is_finite(): quit(1); return
	if "baseline" in args:
		var dock: Vector3=g.fuel_stops.site_position(0)
		place(dock)
		g.fuel_stops.set_level(0,id)
		panel()
		tap(g.dash.keys.fill)
		print("FUEL_BASE_CENTRED litres=",g.fuel_stops.level(id)," driving=",g.driving)
		place(midroad)
		g.fuel_stops.set_level(0,id)
		panel()
		tap(g.dash.keys.fill)
		print("FUEL_BASE_ROADSIDE litres=",g.fuel_stops.level(id)," driving=",g.driving," walked=",g.fuel_stops.foot_recovery)
		quit()
		return
	if "cashless" in args:
		await free_case(id)
		return
	var dock: Vector3=g.fuel_stops.site_position(0)
	var dock_edge:=dock+Vector3(-1.29,0,2.57)
	place(midroad,4.0)
	g.fuel_stops.set_level(0,id)
	panel()
	var cash: int=g.career.balance
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)==0 and g.career.balance==cash and g.dash.settings and g.notice.contains("Остановитесь"),"no fuel or bill while moving, native settings feedback stays open")
	place(midroad)
	var local_stage:=ProjectSettings.globalize_path(PROFILE+".next")
	require(DirAccess.make_dir_absolute(local_stage)==OK,"isolation fixture blocks primary save")
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)==0 and g.career.balance==cash and not g.fuel_stops.roadside_used.has(id),"reserve and debit rolled back on save failure")
	require(DirAccess.remove_absolute(local_stage)==OK,"remove controlled save obstruction")
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)==2.0 and g.career.balance==cash-3 and not g.dash.settings and g.patrol_car.position==midroad and g.driving,"3 AZN reserve adds only 2 L and leaves settings ready to drive, no teleport")
	require(g.career.wallet_history.back().amount==-3 and g.career.wallet_history.back().description.contains(g.employment.private_garage.licence()),"receipt identifies car exactly once")
	var after_rescue: int=g.career.balance
	var begin: Vector3=g.patrol_car.position
	for i in range(54): g.step_driver_input(Vector2(0,-.45),.05)
	require(begin.distance_to(g.patrol_car.position)>1.0 and g.fuel_stops.level(id)<2.0,"true road movement after emergency refill start="+str(begin)+" finish="+str(g.patrol_car.position))
	place(midroad)
	g.fuel_stops.set_level(0,id)
	panel()
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)==0 and g.career.balance==after_rescue and g.dash.settings,"used per-car claim blocks duplicate with literal zero")
	place(dock_edge)
	require(g.patrol_car.road_clear(dock_edge,0) and g.fuel_stops.pump_for_car()==0,"physically clear painted bay edge now recognises car")
	g.career.balance=1
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)>0 and g.fuel_stops.level(id)<1 and g.career.balance==0 and g.fuel_stops.roadside_used.has(id),"ordinary small purchase at 0 works, but does not rearm")
	g.fuel_stops.set_level(0,id)
	g.career.balance=120
	var amount: int=g.fuel_stops.bill(0).fee
	panel()
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level(id)==45 and g.career.balance==120-amount and not g.fuel_stops.roadside_used.has(id),"actual bay-edge paid purchase at zero rearms emergency")
	require(g.career.wallet_history.back().amount==-amount and g.career.wallet_history.back().description.contains("Северная"),"station receipt not reclassified as emergency")
	place(dock)
	g.fuel_stops.set_level(0,id)
	g.update_hud()
	tap(g.fuel_button)
	require(g.fuel_stops.level(id)==45 and g.career.balance==120-2*amount,"main contextual HUD refuels at literal zero too")
	if issues.is_empty(): print("FUEL_RECOVERY_PAID_OK literal_zero=true bay_edge=true moving_gate=true atomic_rollback=true reserve=2L/3AZN real_drive=true rearm=8L")
	quit(0 if issues.is_empty() else 1)

func free_case(id: String) -> void:
	place(midroad)
	g.career.balance=0
	g.fuel_stops.set_level(0,id)
	panel()
	var ledger_size: int=g.career.wallet_history.size()
	tap(g.dash.keys.fill)
	require(g.driving and not g.fuel_stops.foot_recovery and not g.dash.settings and g.fuel_stops.level(id)==2.0,"literal zero tank/wallet receives immediate free reserve via settings")
	require(g.career.balance==0 and g.career.wallet_history.size()==ledger_size,"free rescue unspendable and does not issue income/alternate rewards")
	g.fuel_stops.set_level(0,id)
	g.save_profile()
	g.queue_free()
	await process_frame
	await boot()
	require(g.fuel_stops.level(id)==0 and g.fuel_stops.roadside_used.has(id) and g.fuel_stops.free_roadside_used,"zero and both limits persist in actual profile")
	await enter_private()
	place(midroad)
	panel()
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level()==0 and g.career.balance==0 and g.dash.settings,"reload cannot claim a second free reserve")
	tap(g.dash.keys.close)
	# Native empty-tank walk remains deliberately available after the quota.
	tap(g.fuel_button)
	require(g.fuel_stops.foot_recovery and not g.driving and not g.fuel_stops.dashboard_action(),"walking mode cannot trigger in-car rescue")
	tap(g.fuel_button)
	require(g.driving and not g.fuel_stops.foot_recovery and g.fuel_stops.level()==0,"same car can be re-entered, no implicit fuel")
	# Phase fixtures stage a different owned tank without altering the profile-wide claim.
	g.career.balance=420
	var garage=g.employment.private_garage
	garage.records["car2"]={"model":"sedan","park":g.employment.PERSONAL_BAY,"yaw":PI,"parts":{"tyres":true}}
	garage.next_id=3
	garage.active="car2"
	g.employment.read_active_car()
	g.fuel_stops.set_level(0,"car2")
	g.career.balance=0
	panel()
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level("car2")==0 and g.career.balance==0,"switching owned vehicle cannot create another global free reserve")
	g.career.balance=4
	g.fuel_stops.cans["car2"]=5.0
	tap(g.dash.keys.fill)
	require(g.fuel_stops.level("car2")==5 and g.career.balance==4 and not g.fuel_stops.cans.has("car2"),"owned canister poured before paid/credit reserve")
	require(not g.fuel_stops.roadside_used.has("car2") and garage.car("car2").parts.has("tyres"),"other car keeps separate claim and parts")
	if issues.is_empty(): print("FUEL_RECOVERY_FREE_OK zero_cash=true persistent=true no_switch_abuse=true canister_priority=true no_walk_abuse=true")
	quit(0 if issues.is_empty() else 1)


func active_service(role: String) -> void:
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	if role=="police":
		tap(g.shift_board_button)
		g.officer.position=g.patrol_car.position+Vector3(-1.75,.08,.4)
		g.update_hud()
		tap(g.enter_button)
		require(g.career.active and g.driving,"actual active police shift")
	else:
		tap(g.taxi_button)
		if role!="taxi":
			tap(g.dispatch_request_button)
			for f in range(4): await process_frame
			tap(g.service_radio_controls[0])
		require(g.taxi.allowed(g) and g.taxi.phase=="pickup","actual checked-out service and live job")
	midroad=staged_open_street()
	require(midroad.is_finite(),"clear main-road fixture for active service")
	if not midroad.is_finite(): quit(1); return
	place(midroad)
	var id: String=g.fuel_stops.key()
	g.career.balance=11
	var initial_phase: String=g.taxi.phase
	var initial_target: Vector3=g.taxi.target()
	var initial_xp: int=g.career.xp
	var initial_shift: int=g.career.shift_number
	g.fuel_stops.set_level(0,id)
	panel()
	tap(g.dash.keys.fill)
	require(g.driving and g.profession==role and g.fuel_stops.key()==id and g.fuel_stops.level(id)==2.0 and g.career.balance==8 and g.patrol_car.position==midroad,"reserve preserves role, active vehicle and physical position")
	require(g.taxi.phase==initial_phase and g.taxi.target()==initial_target and g.career.xp==initial_xp and g.career.shift_number==initial_shift,"no dispatch/XP/shift manipulation")
	require(g.fuel_stops.level("personal")==45,"service rescue does not top up a private tank")
	if issues.is_empty(): print("FUEL_RECOVERY_SERVICE_OK role="+role+" active_job_unchanged=true exact_debit=true same_vehicle=true")
	quit(0 if issues.is_empty() else 1)
