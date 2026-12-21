extends "res://tools/service_radio_smoke.gd"
## Штатные Autoload и настоящие сцены: отдельный вымышленный профиль, физического телефона нет.
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")
const BaseData = preload("res://features/weapon_step1/WeaponData.gd")
var checks:=0
var changed:=0
var wallets: Array[int]=[]
var jobs: Array[int]=[]
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		errors.append(label)
		printerr("EQUIPMENT_API_FAIL ",label)

func send_key(code: Key,down: bool) -> void:
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.keycode=code
	key.pressed=down
	root.push_input(key,true)

func run() -> void:
	if FileAccess.file_exists("user://patrol_profile.cfg"): quit(2); return
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in 4: await process_frame
	var gear=g.player_gear
	var inventory=root.get_node_or_null("Inventory")
	var state=root.get_node_or_null("GameState")
	check(inventory!=null and state!=null,"оба Autoload действительно есть в дереве")
	if inventory==null or state==null: finish(); return
	check(state.money==g.career.balance and state.current_job==0,"единый существующий кошелёк, исходная профессия NONE")
	check(g.officer.is_in_group(&"interactable"),"взаимодействовать может фактический игрок")
	for id in ["baton","knife","pistol","rifle","smg"]:
		var data=load("res://features/weapon_step1/items/"+id+".tres")
		check(data is BaseData and String(data.weapon_id)==id and not data.display_name.is_empty() and data.is_valid() and data.icon!=null and data.shot_sound!=null and data.model_scene!=null,"типизированный ресурс со штатными полями: "+id)
		# Важно: список снаряжения хранит именно эти файлы Resource, а не копии характеристик из словаря.
		check(Catalog.DATA[id]==data,"в городе используется тот же внешний Resource: "+id)
	inventory.inventory_changed.connect(func(): changed+=1)
	state.money_changed.connect(func(value: int): wallets.append(value))
	state.job_changed.connect(func(value: int): jobs.append(value))
	check(inventory.add_weapon(Catalog.DATA.pistol) and inventory.has_weapon(&"pistol") and not inventory.has_weapon(&"pistol",true),"пример выдачи начального личного предмета через публичный API")
	check(not inventory.add_weapon(Catalog.DATA.pistol),"повторная выдача отклонена")
	check(inventory.add_ammo(&"9mm",5)==5 and inventory.get_ammo(&"9mm")==5 and inventory.get_ammo(Catalog.DATA.pistol.ammo_caliber)==5,"публичный калибр 9mm совместим с данными предмета и старым сохранением")
	check(inventory.add_ammo(&"5.45",7)==7 and inventory.get_ammo(&"5.45")==7,"второй калибр хранится отдельно")
	var prior:=changed
	check(not inventory.consume_ammo(&"9mm",6) and inventory.get_ammo(&"9mm")==5 and changed==prior,"недостаточный запас не списывается частично и не посылает ложный сигнал")
	check(inventory.consume_ammo(&"9mm",3)==true and inventory.get_ammo(&"9mm")==2 and inventory.get_ammo(&"5.45")==7 and changed==prior+1,"публичный метод списывает ровно три и посылает один сигнал")
	check(inventory.add_ammo(&"invalid_qa_token",2)==0 and not inventory.consume_ammo(&"invalid_qa_token",1),"неизвестный калибр не создаёт запас")
	check(gear.test_item.scene_file_path.ends_with("/AlcoholTest.tscn") and gear.test_item.has_signal("tested"),"актёр алкотеста из реальной сцены предмета")
	g.career.balance=300  # Только стартовый баланс подопытного профиля.
	g.officer.position=gear.storefront.ACCESS_POINT
	g.update_hud()
	check(g.save_profile()==OK,"штатная запись фикстуры")
	var bindings:=InputMap.action_get_events(&"interact")
	var actual: Key=KEY_NONE
	for b in bindings:
		if b is InputEventKey: actual=b.physical_keycode if b.physical_keycode!=0 else b.keycode; break
	check(actual!=KEY_NONE,"interact задан реальным клавиатурным событием")
	if actual==KEY_NONE: finish(); return
	send_key(actual,true);send_key(actual,false)
	for i in 3: await process_frame
	check(gear.modal() and gear.mode=="shop" and gear.exchange.scene_file_path.ends_with("/Shop.tscn"),"физическая клавиша открывает реальную сцену Shop")
	var wallet_count:=wallets.size()
	tap(gear.rows.rifle.action)
	check(wallets.size()==wallet_count+1 and wallets.back()==g.career.balance and state.money==300-int(Catalog.STOCK.rifle.price),"единственный сигнал штатного списания точной цены")
	send_key(KEY_ESCAPE,true);send_key(KEY_ESCAPE,false)
	check(not gear.modal(),"Escape вернул управление в игру")
	g.officer.position=g.STATION_POINT; g.update_hud()
	send_key(actual,true);send_key(actual,false)
	for i in 2: await process_frame
	check(gear.modal() and gear.mode=="police" and gear.exchange.scene_file_path.ends_with("/Armory.tscn"),"та же клавиша у своего объекта открывает настоящую сцену Armory")
	send_key(KEY_ESCAPE,true);send_key(KEY_ESCAPE,false)
	tap(g.workplace_button)
	check(state.current_job==2 and jobs.count(2)==1,"переход профессии однократно попадает в публичный сигнал и фасад")
	finish()

func finish() -> void:
	if errors.is_empty(): print("EQUIPMENT_PUBLIC_API_OK checks=",checks," authentic_boot=true public_calibers=true native_interact=true")
	else: printerr("EQUIPMENT_PUBLIC_API_FAILED ",errors)
	quit(0 if errors.is_empty() else 1)
