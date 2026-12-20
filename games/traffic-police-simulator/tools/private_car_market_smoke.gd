extends "res://tools/service_radio_smoke.gd"
# Native input and actual atomic profile writer. QA funds and an obstructed staging path are fixture-only.
const Profiles=preload("res://scripts/profile_store.gd")

func open_scene() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	g.fit_interface(Rect2(32,14,780,438))
	g.update_hud()

func reopen() -> void:
	g.queue_free()
	await process_frame
	await open_scene()

func approach() -> void:
	g.officer.position=g.private_market.seller.position+Vector3(.35,0,0)
	g.update_hud()

func inspect_to_confirm() -> void:
	tap(g.private_market.inspect_button)
	tap(g.profession_select.used_next)
	tap(g.profession_select.used_next)
	check(g.profession_select.used_stage=="confirm","confirmation is a separate stage")

func run() -> void:
	if FileAccess.file_exists(Profiles.PRIMARY) or DirAccess.dir_exists_absolute(Profiles.STAGED): quit(2); return
	await open_scene()
	var seller=g.private_market
	var garage=g.employment.private_garage
	var view=g.profession_select
	check(g.profession=="none" and not g.duty_shift_active(),"starts off duty")
	check(not seller.inspect_button.visible,"not a remote store")
	check(g.walkable(seller.seller.position) and seller.car_display.visible and g.parking.fits_pose(seller.slot(),g.parking.yaw("market"),g.CityEmployment.Vehicle.HALF_WIDTH,g.CityEmployment.Vehicle.HALF_LENGTH,g.parking.pose("market",seller.SALE_BAY)),"seller and physical car are at a reachable, marked market bay")
	check(seller.slot()!=g.parking.pose("market"),"existing first public market stall remains free")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.workplace_button)
	tap(g.shift_board_button)
	approach()
	check(g.duty_shift_active() and not seller.inspect_button.visible,"cannot transact while on duty")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.end_shift_button)
	check(not g.duty_shift_active(),"real shift end enables private business")
	approach()
	tap(seller.inspect_button)
	check(view.used_stage=="inspect" and view.statement.text.contains("Осмотр ничего не списывает"),"a consenting seller and harmless inspect")
	tap(view.used_next)
	check(view.used_stage=="offer" and view.statement.text.contains("17 л") and view.statement.text.contains("Кедр T") and view.statement.text.contains("195 AZN"),"actual model, condition, fuel and exact price")
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2340,1080),Vector2(2048,1536)]:
		for inset in [Vector2.ZERO,Vector2(65,24)]:
			var safe:=Rect2(inset,pixels-inset*2)
			g.fit_interface(safe)
			var back: Rect2=g.ui.transform*view.back.get_global_rect()
			var next: Rect2=g.ui.transform*view.used_next.get_global_rect()
			check(safe.encloses(back) and safe.encloses(next) and not back.intersects(next),"used-car modal safely fits phone/tablet")
	g.fit_interface(Rect2(32,14,780,438))
	check(view.used_next.disabled and g.career.balance<seller.PRICE and garage.ids().is_empty(),"insufficient funds clearly gated")
	tap(view.back)
	check(not view.visible and garage.ids().is_empty() and g.career.wallet_history.is_empty(),"cancel/close creates no charge")
	g.career.balance=260
	check(g.save_profile()==OK,"seed QA wallet")
	var initial: int=g.career.balance
	var ship: int=g.career.wallet_history.size()
	approach()
	tap(seller.inspect_button)
	tap(view.used_next)
	check(not garage.apply(g,g.employment,"buy_used",seller.OFFER,true),"cannot skip explicit UI confirmation")
	check(g.career.balance==initial and garage.ids().is_empty(),"unconfirmed payment is untouched")
	tap(view.back)
	inspect_to_confirm()
	var original: Transform3D=g.patrol_car.transform
	g.patrol_car.position=seller.slot()
	tap(view.used_next)
	check(view.used_stage=="offer" and g.notice.contains("занято") and g.career.balance==initial and garage.ids().is_empty(),"blocked real bay refuses transfer")
	g.patrol_car.transform=original
	tap(view.used_next)
	check(view.used_stage=="confirm","a failed quote needs confirmation again")
	var folder:=ProjectSettings.globalize_path(Profiles.STAGED)
	check(DirAccess.make_dir_absolute(folder)==OK,"simulate a write failure on isolated save staging path")
	tap(view.used_next)
	check(g.career.balance==initial and g.career.wallet_history.size()==ship and garage.ids().is_empty() and not garage.used_market_taken and garage.used_receipt.is_empty() and not g.fuel_stops.levels.has("car1"),"failed save rolls back cash, ledger, id, receipt and tank")
	check(DirAccess.remove_absolute(folder)==OK,"remove test-only empty barrier")
	tap(view.used_next)
	tap(view.used_next)
	check(view.used_stage=="receipt" and view.statement.text.contains("195") and view.statement.text.contains("Чек"),"actual receipt displayed")
	var id: String=garage.active
	var row: Dictionary=garage.car()
	check(id=="car1" and row.model==seller.MODEL and row.park.is_equal_approx(seller.slot()) and garage.ids().size()==1,"owned real market car in original garage")
	check(g.career.balance==initial-seller.PRICE and g.career.wallet_history.size()==ship+1 and g.career.wallet_history.back().amount==-seller.PRICE,"one exact in-game debit")
	check(is_equal_approx(g.fuel_stops.level(id),seller.FUEL) and not seller.car_display.visible and g.employment.personal_stand.visible,"one physical parked car and same disclosed tank")
	check(not garage.apply(g,g.employment,"buy_used",seller.OFFER,true) and g.career.wallet_history.size()==ship+1,"stale duplicate cannot debit")
	await reopen()
	garage=g.employment.private_garage
	seller=g.private_market
	view=g.profession_select
	check(garage.used_receipt.id==id and garage.used_market_taken and garage.owns_id(id) and garage.car().park.is_equal_approx(seller.slot()) and g.career.balance==initial-seller.PRICE and g.career.wallet_history.size()==ship+1,"exact receipt, car and balance on fresh load")
	check(is_equal_approx(g.fuel_stops.level(id),seller.FUEL) and not seller.car_display.visible,"tank restored, offer not replayed")
	approach()
	tap(seller.inspect_button)
	check(view.used_stage=="receipt" and not view.used_next.visible,"same seller only shows saved receipt")
	tap(view.back)
	g.officer.position=seller.slot()+Vector3(2.0,0.08,0)
	g.update_hud()
	tap(g.enter_button)
	check(g.driving and g.employment.personal_driving and g.fuel_stops.key()==id and g.dash.visible,"use the purchased car, not a preview")
	var from: Vector3=g.patrol_car.position
	for tick in range(12): g.step_driver_input(Vector2(0,-1),0.04)
	check(g.patrol_car.position.distance_to(from)>0.08 and g.fuel_stops.level(id)<seller.FUEL,"car really moves and consumes its own fuel")
	# Return the fixture to the marked bay before checking the existing safe parking action.
	g.patrol_car.position=seller.slot()
	g.patrol_car.speed=0
	g.patrol_car.rotation.y=g.parking.yaw("market")
	g.update_hud()
	tap(g.enter_button)
	check(not g.driving and garage.car().park.is_equal_approx(seller.slot()),"real parking returns car to saved location")
	if errors.is_empty(): print("PRIVATE_CAR_MARKET_OK native_touch=true willing_seller=true exact_debit=true saved_receipt=true rollback=true parking=true drivable=true duplicate=false")
	quit(0 if errors.is_empty() else 1)
