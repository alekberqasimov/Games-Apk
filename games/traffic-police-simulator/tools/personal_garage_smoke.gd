extends SceneTree
const PROFILE:="user://patrol_profile.cfg"
var g
var failed: Array[String]=[]

func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")

func check(value: bool,message: String) -> void:
	if value: return
	failed.append(message)
	printerr("PERSONAL_GARAGE_FAIL "+message)

func tap(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		check(false,"not available: "+String(button.name)+" "+button.text+" | "+g.notice)
		return
	var local:=button.get_global_rect().get_center()
	check(g.hit_button(local)==button,"native control under finger: "+String(button.name))
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=63
		event.position=g.ui.transform*local
		event.pressed=down
		root.push_input(event,true)

func boot() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame

func open_shop() -> void:
	g.officer.position=g.employment.SHOP
	g.update_hud()
	tap(g.shop_button)
	check(g.profession_select.shop and g.profession_select.visible,"real world cash desk")
	tap(g.profession_select.garage_controls.open)
	check(g.profession_select.garage_open,"native garage panel")

func b(id: String) -> Button: return g.profession_select.garage_controls[id]

func select_tab(is_catalog: bool) -> void:
	var key: String="catalog" if is_catalog else "owned"
	if g.profession_select.catalog!=is_catalog: tap(b(key))

func row(index: int) -> void: tap(g.profession_select.garage_rows[index])

func buy(index: int,model: String) -> void:
	select_tab(true)
	row(index)
	var garage=g.employment.private_garage
	var cash: int=g.career.balance
	var count: int=garage.ids().size()
	tap(b("buy"))
	check(g.career.balance==cash and garage.ids().size()==count,"no purchase before confirmation")
	tap(b("confirm"))
	check(g.career.balance==cash-int(garage.MODELS[model].price) and garage.ids().size()==count+1,"exact purchase and added model "+model+" | "+g.notice)
	check(garage.model(String(garage.ids().back())).name==garage.MODELS[model].name,"correct fictional model")
	g.profession_select.garage_action("confirm")
	check(g.career.balance==cash-int(garage.MODELS[model].price),"stale confirmation cannot charge twice")

func drive_pump() -> void:
	var bay: Vector3=g.fuel_stops.site_position(0)
	var start:=Vector3(3.25,0.08,bay.z+13.8)
	g.patrol_car.position=start
	g.officer.position=start
	g.patrol_car.rotation.y=0.0
	g.patrol_car.speed=0.0
	for i in range(250):
		var p: Vector3=g.patrol_car.position
		if p.z<bay.z+0.4: break
		var ahead:=maxf(bay.z-.40,p.z-1.85)
		var desired_x:=lerpf(start.x,bay.x,smoothstep(0.0,12.5,start.z-ahead))
		var d:=Vector3(desired_x,p.y,ahead)-p
		var desired_yaw:=atan2(-d.x,-d.z)
		var steer:=clampf(wrapf(float(g.patrol_car.rotation.y)-desired_yaw,-PI,PI)*2.9,-1,1)
		g.step_driver_input(Vector2(steer,-0.132),0.05)
	for i in range(24): g.apply_drive_controls(0,0,true,.05)
	g.update_hud()
	check(g.fuel_stops.pump_for_car()==0 and start.distance_to(g.patrol_car.position)>12,"real steering and braking into north pump")

func run() -> void:
	if FileAccess.file_exists(PROFILE): quit(3); return
	var args:=OS.get_cmdline_user_args()
	if args.has("legacy"):
		await legacy()
		return
	await boot()
	var garage=g.employment.private_garage
	g.career.balance=3500
	open_shop()
	check(garage.MODELS.size()>=4 and g.profession_select.garage_rows[4].visible,"five fictional offers rendered in live panel")
	for dimensions in [Vector2(1280,720),Vector2(1720,720),Vector2(1280,860),Vector2(760,428)]:
		g.fit_interface(Rect2(Vector2(5,3),dimensions))
		check(g.hit_button(g.profession_select.garage_rows[0].get_global_rect().get_center())==g.profession_select.garage_rows[0],"scaled responsive native selection "+str(dimensions))
	g.fit_interface(Rect2(Vector2.ZERO,Vector2(1280,720)))
	buy(0,"hatch")
	var hatch: String=garage.ids()[0]
	buy(1,"sedan")
	buy(2,"utility")
	buy(3,"sport")
	buy(4,"eco")
	var sport: String=garage.ids()[3]
	var eco: String=garage.ids()[4]
	check(garage.ids().size()==5 and garage.active==hatch,"five separately owned cars; purchases do not replace first active")
	check(g.employment.personal_stand.visible and g.employment.personal_stand.get_child_count()==1,"only one parked scene body")
	check(float(garage.stats(sport).speed)>float(garage.stats(hatch).speed)+5 and garage.MODELS.utility.grip>garage.MODELS.sedan.grip,"distinct class stats")
	var cash: int=g.career.balance
	var receipts: Array[Dictionary]=g.career.wallet_history.duplicate(true)
	var old_state: Dictionary=garage.saved()
	var obstruction:=ProjectSettings.globalize_path(PROFILE+".next")
	check(DirAccess.make_dir_absolute(obstruction)==OK,"isolated fixture blocks staging write")
	tap(b("brakes"))
	tap(b("confirm"))
	check(g.career.balance==cash and g.career.wallet_history==receipts and garage.saved()==old_state,"failed checkpoint rolls back wallet, car and upgrade")
	check(DirAccess.remove_absolute(obstruction)==OK,"clear write obstruction")
	tap(b("brakes"))
	tap(b("confirm"))
	check(garage.car(eco).parts.has("brakes") and not garage.car(hatch).parts.has("brakes") and g.career.balance==cash-65,"brake upgrade affects only owned Eco and charges once")
	check(is_equal_approx(float(garage.stats(eco).brake),float(garage.MODELS.eco.brake)+2.5),"real brake attribute changes")
	row(3)
	tap(b("tyres")); tap(b("confirm"))
	check(garage.car(sport).parts.has("tyres") and not garage.car(eco).parts.has("tyres"),"separate sport wet-grip upgrade")
	var before_delivery: int=g.career.balance
	tap(b("deliver")); tap(b("confirm"))
	check(garage.active==sport and g.parking.fits_private_pose(g.employment.personal_pos,g.employment.personal_yaw),"confirmed delivery places selected sport in a real marked bay: "+g.notice)
	check(g.career.balance==before_delivery-12,"exact delivery charge")
	g.fuel_stops.set_level(11.5,sport)
	g.fuel_stops.set_level(22.0,hatch)
	g.fuel_stops.set_level(34.0,eco)
	tap(g.profession_select.back)
	tap(g.profession_select.back)
	g.officer.position=g.employment.personal_pos+Vector3(1.75,.08,0)
	g.update_hud()
	tap(g.enter_button)
	check(g.driving and g.employment.personal_driving and g.fuel_stops.key()==sport,"native vehicle entry binds Sport tank")
	check(is_equal_approx(g.patrol_car.max_forward,float(garage.MODELS.sport.speed)) and g.employment.personal_grip(.70)>.77,"sport drives its own class and tyres")
	drive_pump()
	var payment: int=g.fuel_stops.bill(0).fee
	var fuel_cash: int=g.career.balance
	check(g.fuel_stops.level()<11.5,"driving consumes active personal fuel")
	tap(g.fuel_button)
	check(is_equal_approx(g.fuel_stops.level(),45.0) and g.fuel_stops.level(hatch)==22.0 and g.fuel_stops.level(eco)==34.0 and g.career.balance==fuel_cash-payment,"only Sport refuels, exact paid litres")
	check(g.career.wallet_history.back().description.contains(garage.licence(sport)),"fuel receipt identifies the actual car")
	var public_bay: Vector3=g.parking.pose("market",1)
	g.patrol_car.position=public_bay
	g.patrol_car.rotation.y=g.parking.yaw("market")
	g.patrol_car.speed=0.0
	g.officer.position=public_bay
	g.update_hud()
	tap(g.enter_button)
	check(not g.driving and garage.car(sport).park==public_bay,"actual exit parks and persists only that car")
	open_shop()
	row(0); tap(b("pick"))
	check(garage.active==hatch and garage.car(sport).park==public_bay,"switch preserves inactive Sport parking")
	g.save_profile()
	g.queue_free()
	await process_frame
	await boot()
	garage=g.employment.private_garage
	check(garage.ids().size()==5 and garage.active==hatch and garage.car(sport).park==public_bay,"actual restart keeps five vehicles and each location")
	check(g.fuel_stops.level(sport)==45 and g.fuel_stops.level(hatch)==22.0 and g.fuel_stops.level(eco)==34 and garage.car(sport).parts.has("tyres") and garage.car(eco).parts.has("brakes"),"actual restart preserves independent fuel and upgrades")
	open_shop()
	row(3)
	var before_sale: int=g.career.balance
	tap(b("sell"))
	check(g.career.balance==before_sale and garage.owns_id(sport),"sell requires explicit confirmation")
	tap(b("cancel"))
	check(g.career.balance==before_sale and garage.owns_id(sport),"cancel sale changes nothing")
	tap(b("sell")); tap(b("confirm"))
	g.profession_select.garage_action("confirm")
	check(g.career.balance==before_sale+312 and not garage.owns_id(sport) and garage.active==hatch and garage.ids().size()==4 and not g.fuel_stops.levels.has(sport),"single sale, no stale tank or replacement")
	check(g.career.wallet_history.back().kind=="income" and int(g.career.wallet_history.back().amount)==312,"explicit sale receipt")
	if failed.is_empty(): print("PERSONAL_GARAGE_OK catalog=5 live_touch=true multi_ownership=true save_rollback=true delivery=true upgrades=true fuel=true parking=true restart=true sale_once=true")
	quit(0 if failed.is_empty() else 1)

func legacy() -> void:
	var existing:=ConfigFile.new()
	var park:=Vector3(-11.13,.08,-54)
	existing.set_value("career","score",27)
	existing.set_value("employment","state",{"v":1,"employed":false,"role":"none","personal":true,"park":park,"yaw":PI,"personal_upgrades":{"brakes":true},"upgrades":{"taxi":true}})
	existing.set_value("fuel_stops","schema",1)
	existing.set_value("fuel_stops","tanks",{"personal":0.0,"police0":23.0})
	existing.set_value("fuel_stops","cans",{"personal":5.0})
	check(existing.save(PROFILE)==OK,"write representative legacy profile")
	await boot()
	var garage=g.employment.private_garage
	check(garage.ids()==["personal"] and garage.active=="personal" and garage.pattern()=="hatch" and g.employment.personal_pos==park,"migrate real old personal ownership and valid parking")
	check(garage.car().parts.has("brakes") and g.employment.upgrades.has("taxi") and g.fuel_stops.level("personal")==0.0 and g.fuel_stops.cans.get("personal",0)==5.0 and g.fuel_stops.level("police0")==23.0,"migrate legacy personal upgrades, zero fuel and canister without disturbing other service fuel")
	g.save_profile()
	g.queue_free()
	await process_frame
	await boot()
	check(g.employment.private_garage.ids()==["personal"] and g.employment.personal_pos==park and g.fuel_stops.level("personal")==0,"repeat restart does not create a duplicate")
	if failed.is_empty(): print("PERSONAL_GARAGE_LEGACY_OK exact_park=true zero_fuel=true reserve=true upgrades=true no_duplicate=true")
	quit(0 if failed.is_empty() else 1)
