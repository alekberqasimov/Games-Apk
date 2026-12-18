extends SceneTree
# Real mobile buy, enter, park, and profile reopen. Fixture sets a legal pose at the bay edge.
var g
var errors: Array[String]=[]
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if not ok:
		errors.append(message)
		printerr("PERSONAL_PARK_FAIL ",message)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"unavailable "+b.text)
		return
	var p: Vector2=b.get_global_rect().get_center()
	check(g.hit_button(p)==b,"touch target "+b.text)
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=7
		ev.position=g.ui.transform*p
		ev.pressed=down
		root.push_input(ev,true)
func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	g.officer.position=g.employment.SHOP
	g.career.balance=10000
	g.update_hud()
	tap(g.shop_button)
	g.employment.purchase(g,"personal")
	check(g.employment.own_car,"purchase at physical shop succeeded")
	g.profession_select.hide()
	g.officer.position=g.employment.personal_pos+Vector3(1.3,0,0)
	g.update_hud()
	tap(g.enter_button)
	check(g.employment.personal_driving,"entered owned private car via touch")
	var edge: Vector3=g.parking.pose("market")+Vector3(0,0,0.66)
	g.patrol_car.position=edge
	g.patrol_car.rotation.y=g.parking.yaw("market")
	g.patrol_car.speed=0
	g.officer.position=edge
	check(g.parking.parked("market",g.patrol_car),"validated as physically in market bay")
	check(g.patrol_car.road_clear(edge,g.patrol_car.rotation.y),"legal mapped position")
	g.update_hud()
	tap(g.enter_button)
	check(not g.driving and g.employment.personal_pos.is_equal_approx(edge),"real HUD exit parks at bay edge")
	g.queue_free()
	await process_frame
	await process_frame
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	check(g.employment.own_car,"reopened profile keeps ownership")
	print("PARK_ROUNDTRIP expected=",edge," restored=",g.employment.personal_pos," fallback=",g.employment.PERSONAL_BAY)
	check(g.employment.personal_pos.is_equal_approx(edge),"reopened profile keeps the real accepted public stall position")
	if errors.is_empty(): print("PERSONAL_PARK_ROUNDTRIP_OK")
	quit(0 if errors.is_empty() else 1)
