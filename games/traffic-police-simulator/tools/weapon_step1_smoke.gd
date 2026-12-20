extends SceneTree
## Сценический QA: настоящие Godot Timer, касания API, области и переход в кабину.
const Main = preload("res://main.tscn")
const Scene = preload("res://features/weapon_step1/Weapon.tscn")
const Demo = preload("res://features/weapon_step1/StageOneDemo.tscn")
const Bridge = preload("res://features/weapon_step1/PlayerWeaponBridge.gd")
const Data = preload("res://features/weapon_step1/WeaponData.gd")
const Fixture = preload("res://features/weapon_step1/MemoryAmmoStore.gd")
const Weapon = preload("res://features/weapon_step1/Weapon.gd")
const Dummy = preload("res://features/weapon_step1/FictionalDummy.tscn")
const DummyScript = preload("res://features/weapon_step1/FictionalDummy.gd")
const ITEMS: String = "res://features/weapon_step1/items/"
var failures: int = 0
var signal_count: int = 0

func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE") != "isolated" or FileAccess.file_exists("user://patrol_profile.cfg"):
		printerr("WEAPON_STEP1_QA_GUARD fresh isolated profile required")
		quit(2)
		return
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if value: return
	failures += 1
	printerr("WEAPON_STEP1_FAIL ", message)

func run() -> void:
	if "demo" in OS.get_cmdline_user_args():
		await demo_flow()
	else:
		await resource_and_action_flow()
		await spread_flow()
		await patrol_flow()
		if failures == 0:
			print("WEAPON_STEP1_OK resources=5 cadence=1 round_empty=true reload=true canceled=true gate=true melee=true spread=true opt_in=true actual_car=true old_stock_untouched=true")
	quit(0 if failures == 0 else 1)

func count_ammo(_magazine: int, _reserve: int) -> void:
	signal_count += 1

func settle_physics() -> void:
	await physics_frame
	await physics_frame
	await process_frame

func resource_and_action_flow() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var safe_target := Dummy.instantiate() as DummyScript
	world.add_child(safe_target)
	safe_target.position = Vector3(0, 0, -2.5)
	var decoy := Dummy.instantiate() as DummyScript
	world.add_child(decoy)
	decoy.remove_from_group(Weapon.TARGET_GROUP)
	decoy.position = Vector3(0, 0, -2.30)
	var decoy_other_layer := Dummy.instantiate() as DummyScript
	world.add_child(decoy_other_layer)
	decoy_other_layer.collision_layer = 1
	decoy_other_layer.position = Vector3(0, 0, -2.15)
	await settle_physics()
	var types: Array[int] = [Data.Type.MELEE, Data.Type.MELEE, Data.Type.PISTOL, Data.Type.RIFLE, Data.Type.SMG]
	var props: Array[Data] = []
	var distinct: Dictionary = {}
	for name in ["baton", "knife", "pistol", "rifle", "smg"]:
		var data := load(ITEMS+name+".tres") as Data
		check(data != null and data.is_valid(), "load and validate "+name)
		if data == null: return
		check(int(data.weapon_type) == types[props.size()] and data.icon.get_width() == 64 and data.model_scene.can_instantiate() and data.action_audio != null, "actual typed resources "+name)
		check(not distinct.has(data.model_scene.resource_path), "distinct prop "+name)
		distinct[data.model_scene.resource_path] = true
		props.append(data)
		var all_item_test := Scene.instantiate() as Weapon
		world.add_child(all_item_test)
		var fixture := Fixture.new()
		fixture.seed({data.ammo_caliber: 2})
		check(all_item_test.configure(data,fixture,func(): return true,1), "Weapon scene config "+name)
		check(all_item_test.get_node("Prop").get_child_count()==1 and not all_item_test.fire(), "actual model instantiated, opt-in required "+name)
		all_item_test.queue_free()
	await process_frame
	var action := Scene.instantiate() as Weapon
	world.add_child(action)
	var store := Fixture.new()
	var gun: Data = props[2]
	store.seed({gun.ammo_caliber: 2, &"untouched_demo_token": 7})
	action.ammo_changed.connect(count_ammo)
	check(not action.configure(gun,null,func(): return true,1), "ranged must have explicit store")
	check(action.configure(gun,store,func(): return true,1), "valid configuration")
	check(not action.configure(gun,store,func(): return true,4), "configuration does not refill on retry")
	action.set_active(true)
	check(action.start_aim() and action.aiming, "state can turn on")
	action.stop_aim()
	check(not action.aiming, "state can turn off")
	check(action.fire() and action.in_magazine == 0 and safe_target.hits == 1 and safe_target.health == 100-gun.damage, "one action, one unit and real virtual target")
	check(decoy.hits==0 and decoy_other_layer.hits==0, "only tagged targets on isolated layer")
	check(not action.fire() and signal_count==2, "no double action or duplicate signal")
	await create_timer(0.42).timeout
	check(not action.fire(), "cannot act after cooldown with empty magazine")
	check(action.start_aim() and action.reload() and not action.aiming and not action.start_aim(), "reload, aim exclusion")
	check(not action.reload() and not action.fire() and store.available(gun.ammo_caliber) == 2, "no second schedule or upfront reserve debit")
	action.cancel_reload()
	await create_timer(0.91).timeout
	check(store.available(gun.ammo_caliber) == 2 and action.in_magazine == 0 and not action.is_reloading(), "cancel changes neither value")
	check(action.reload(), "restart canceled reload")
	await create_timer(0.91).timeout
	check(action.in_magazine == 2 and action.reserve() == 0 and store.available(&"untouched_demo_token")==7 and signal_count==3, "partial reload; exact shared token debit and signal")
	check(not action.reload(), "no reserve means no schedule")
	check(action.fire(), "fire again with a loaded unit")
	check(not action.fire() and action.in_magazine==1, "cooldown blocks a second action even with units left")
	var melee := Scene.instantiate() as Weapon
	world.add_child(melee)
	safe_target.position = Vector3(0, 0, -0.65)
	await settle_physics()
	check(melee.configure(props[0],null,func(): return true), "baton without reserve")
	melee.set_active(true)
	check(melee.fire() and safe_target.hits == 2 and melee.in_magazine==0 and not melee.reload() and not melee.start_aim(), "adjacent gameplay action waits for active Area")
	await create_timer(0.32).timeout
	check(safe_target.hits==3, "window strikes only one marked game figure")
	await create_timer(0.3).timeout
	check(melee.fire(),"second melee preparation")
	melee.set_active(false)
	await create_timer(0.32).timeout
	check(safe_target.hits==3,"deactivation cancels pending Area")
	world.queue_free()
	await process_frame

func spread_test_item(world: Node3D, data: Data, seed: int) -> Weapon:
	var item := Scene.instantiate() as Weapon
	world.add_child(item)
	var no_external_stock := Fixture.new()
	check(item.configure(data,no_external_stock,func(): return true,1,seed), "configure isolated trajectory test seed")
	item.set_active(true)
	return item

func spread_flow() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var data := (load(ITEMS+"pistol.tres") as Data).duplicate(false) as Data
	data.spread_hip = 1.0
	data.spread_aim = 0.04
	check(data.is_valid(), "maximum bounded game preset is valid")
	var invalid := data.duplicate(false) as Data
	invalid.spread_aim = 1.02
	check(not invalid.is_valid(),"oversized aim value rejected")
	invalid.spread_aim = 0.0
	invalid.spread_hip = -0.1
	check(not invalid.is_valid(),"negative hip value rejected")
	invalid.spread_hip = 0.2
	invalid.spread_aim = 0.3
	check(not invalid.is_valid(),"aim cannot be wider than hip")
	var hip := spread_test_item(world,data,1297)
	var narrow := spread_test_item(world,data,1297)
	check(narrow.start_aim(),"enable narrower game region")
	var found_difference := false
	for i in 128:
		var wider := hip._action_direction()
		var tighter := narrow._action_direction()
		var widest: float = wider.angle_to(Vector3.FORWARD)
		var tightest: float = tighter.angle_to(Vector3.FORWARD)
		check(is_equal_approx(wider.length(),1.0) and is_equal_approx(tighter.length(),1.0),"valid unit direction")
		check(widest <= Weapon.MAX_ARCADE_ARC+0.000001 and tightest <= Weapon.MAX_ARCADE_ARC*data.spread_aim+0.000001,"both seeded samples stay in preset angular bounds")
		check(tightest <= widest+0.000001,"same seed never widens the aim region")
		found_difference = found_difference or widest > tightest + 0.001
	check(found_difference,"there is a genuine nonzero mode difference")
	narrow.stop_aim()
	for i in 16:
		check(narrow._action_direction().is_equal_approx(hip._action_direction()),"leaving aim restores original preset without rewinding seed")

	# Одна сцена, одна метка и одинаковый первый случайный номер.
	# С широким отклонением область задевает только неразрешённый объект.
	var seed: int = -1
	var rng := RandomNumberGenerator.new()
	for attempt in 32:
		rng.seed = attempt
		if sqrt(rng.randf()) > 0.89:
			seed = attempt
			break
	check(seed >= 0,"deterministic sample with visible angular deviation")
	if seed < 0: return
	var preview := spread_test_item(world,data,seed)
	var where: Vector3 = preview._action_direction()*2.5
	var fake := Dummy.instantiate() as DummyScript
	world.add_child(fake)
	fake.remove_from_group(Weapon.TARGET_GROUP)
	fake.position = where
	var target := Dummy.instantiate() as DummyScript
	world.add_child(target)
	target.position = Vector3(0,0,-2.5)
	await settle_physics()
	var applied_hip := spread_test_item(world,data,seed)
	var applied_aim := spread_test_item(world,data,seed)
	check(applied_hip.fire() and target.hits==0 and fake.hits==0 and applied_hip.in_magazine==0,"fire uses wider virtual path before collision and ignores untagged area")
	check(applied_aim.start_aim() and applied_aim.fire() and target.hits==1 and fake.hits==0,"fire uses narrower path and reaches explicitly marked target")
	check((applied_hip.get_node("ArcadeProbe") as ShapeCast3D).position.is_equal_approx(where),"the actual engine query used the deterministic hip path")
	if failures == 0: print("WEAPON_STEP1_SPREAD_OK seed=true samples=128 aim_narrower=true state_restored=true actual_hit_miss=true untagged_ignored=true")
	world.queue_free()
	await process_frame

func patrol_flow() -> void:
	var g = Main.instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	check(g.officer.get_node_or_null("StageOneWeaponBridge")==null, "ordinary Patrol starts with no bridge or grant")
	var before_fov: float = g.camera.fov
	var initial_mode: bool = g.first_person
	var old_candidate: Button = g.radar_button
	var bridge = Bridge.install(g)
	check(is_instance_valid(bridge) and bridge == Bridge.install(g) and bridge.get_parent() == g.officer, "one bridge on real avatar")
	if not is_instance_valid(bridge): return
	var store := Fixture.new()
	var data := load(ITEMS+"pistol.tres") as Data
	store.seed({data.ammo_caliber: 6})
	check(bridge.equip(data,store,1) and not bridge.equip(data,store,4), "explicit equip once")
	if not is_instance_valid(bridge.weapon): return
	var item: Weapon = bridge.weapon
	check(bridge.start_aim() and is_equal_approx(before_fov,g.camera.fov) and initial_mode==g.first_person, "state is not zoom or camera switch")
	g.radio_panel.show()
	check(not bridge.fire() and not item.aiming and item.in_magazine==1,"radio or modal hides stage equipment and cancels aim")
	g.radio_panel.hide()
	check(bridge.reload(), "reload while walking")
	g.officer.position = g.patrol_car.position+Vector3(1.1,0.12,0)
	check(g.use_duty_vehicle() and g.driving and g.dash.visible, "real existing vehicle entry")
	check(not item.fire() and not bridge.start_aim(), "no stale actions in same frame as entry")
	await create_timer(0.91).timeout
	check(item.in_magazine==1 and store.available(data.ammo_caliber)==6 and not item.is_reloading() and not item.visible, "entering cabin cancels timer before debit")
	check(g.use_duty_vehicle() and not g.driving, "real existing vehicle exit")
	await settle_physics()
	check(item.in_magazine==1 and item.visible and not item.aiming and g.radar_button==old_candidate, "walk resumes without an automatic command; old radar object retained")
	g.queue_free()
	await process_frame

func demo_flow() -> void:
	var demo = Demo.instantiate()
	root.add_child(demo)
	await settle_physics()
	check(is_instance_valid(demo.bridge) and is_instance_valid(demo.bridge.weapon), "starter scene equips real walk avatar")
	if not is_instance_valid(demo.bridge) or not is_instance_valid(demo.bridge.weapon):
		return
	var target := demo.patrol.get_node("FictionalDummy") as DummyScript
	check(is_instance_valid(target), "actual separate demo target")
	if not is_instance_valid(target): return
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = KEY_F6
	root.push_input(event,true)
	await process_frame
	check(target.hits==1 and demo.bridge.weapon.in_magazine==1,"demo keyboard runs real target interaction")
	await create_timer(0.42).timeout
	var repeat_event := InputEventKey.new()
	repeat_event.pressed = true
	repeat_event.echo = true
	repeat_event.physical_keycode = KEY_F6
	root.push_input(repeat_event,true)
	await process_frame
	check(target.hits==1 and demo.bridge.weapon.in_magazine==1,"a held starter key never repeats")
	if failures == 0: print("WEAPON_STEP1_DEMO_OK real_patrol=true demo_key=true tagged_target=true")
	demo.queue_free()
	await process_frame
