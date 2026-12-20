extends "res://tools/equipment_integrated_blackbox.gd"
## Проверяет обычную отложенную запись игрока и Android-паузы, а не явный save от теста.
func stored_rounds() -> int:
	var saved:=ConfigFile.new()
	if saved.load(Profiles.PRIMARY)!=OK: return -1
	var data: Dictionary=saved.get_value("fictional_equipment","state",{})
	return int(data.get("mag",{}).get("pistol",0))

func live_seconds(seconds: float) -> void:
	g.set_physics_process(true)
	await create_timer(seconds,true,true).timeout
	g.set_physics_process(false)

func run() -> void:
	if FileAccess.file_exists(Profiles.PRIMARY) or not await open_scene(): quit(2); return
	var api=root.get_node_or_null("Inventory")
	if api==null: check(false,"штатный Inventory"); finish(); return
	check(api.add_weapon(Catalog.DATA.pistol) and api.add_ammo(&"9mm",8)==8,"вымышленная личная награда штатным API")
	if not to_kit("pistol") or not visible_tap(kit.reload_button): finish(); return
	await live_seconds(2.0)
	var full: int=Catalog.DATA.pistol.mag_size
	check(kit.weapon.in_magazine==full and stored_rounds()==full,"отложенная запись действительно сохраняет новые заряды без вызова save от теста")
	if not visible_tap(kit.use_button): finish(); return
	await live_seconds(1.3)
	check(kit.weapon.in_magazine==full-1 and stored_rounds()==full-1,"обычный игровой цикл записал одно действие")
	rmb(true)
	if not visible_tap(kit.use_button): finish(); return
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(g.application_suspended and not kit.is_aiming() and stored_rounds()==full-2,"сворачивание сохраняет немедленно, даже до очередного таймера")
	g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if not to_kit("pistol"): finish(); return
	await live_seconds(1.0)
	var stage:=ProjectSettings.globalize_path(Profiles.STAGED)
	if DirAccess.make_dir_absolute(stage)!=OK: check(false,"только тестовая фикстура временного отказа"); finish(); return
	if not visible_tap(kit.use_button): finish(); return
	await live_seconds(1.3)
	var in_memory: int=kit.weapon.in_magazine
	var was_saved: int=stored_rounds()
	check(in_memory==full-3 and was_saved==full-2,"диск во время отказа не принял отложенную запись и сохранил исходный checkpoint")
	if DirAccess.remove_absolute(stage)!=OK: check(false,"снять тестовую фикстуру"); finish(); return
	await live_seconds(4.0)
	check(stored_rounds()==in_memory,"после временной ошибки диска действительный новый магазин сохраняется без ещё одной покупки, выстрела или ручного save")
	report_section("LIVE_AUTOSAVE_AND_PAUSE")
	finish()
