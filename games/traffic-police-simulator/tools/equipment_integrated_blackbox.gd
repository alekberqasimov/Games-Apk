extends "res://tools/service_radio_smoke.gd"
## Независимая проверка штатного Patrol через ввод Godot. Только отдельный вымышленный профиль.
## Запустить два раза с одним новым XDG_DATA_HOME: сначала без аргумента, затем с -- restart.
const Profiles = preload("res://scripts/profile_store.gd")
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")
const RECEIPT := "user://qa_equipment_receipt.cfg"
var kit
var inv
var assertions := 0
var action_pulses := 0
var device_readings: Array[float] = []

func check(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		errors.append(message)
		printerr("LOADOUT_BLACKBOX_FAIL ", message)

func at(pos: Vector3) -> void:
	g.officer.position=pos # Фикстура перемещения; управление и кнопки не подменяются.
	g.update_camera(2.0)
	g.update_hud()
	kit.tick(0.0)

func native_touch(point: Vector2, pointer: int, down: bool, canceled: bool=false) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=pointer
	event.position=point
	event.pressed=down
	event.canceled=canceled
	root.push_input(event,true)

func center(b: Button) -> Vector2:
	return g.ui.transform*b.get_global_rect().get_center()

func visible_tap(b: Button) -> bool:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"нет доступной кнопки "+str(b))
		return false
	var point: Vector2=b.get_global_rect().get_center()
	if g.hit_button(point)!=b:
		check(false,"кнопку "+b.name+" перекрывает "+str(g.hit_button(point)))
		return false
	native_touch(center(b),27,true)
	native_touch(center(b),27,false)
	return true

func click_disabled(b: Button) -> void:
	# Проверяется маршрут через область настоящей кнопки, в том числе когда она недоступна.
	native_touch(center(b),28,true)
	native_touch(center(b),28,false)

func rmb(down: bool) -> void:
	var event:=InputEventMouseButton.new()
	event.position=Vector2(650,290)
	event.button_index=MOUSE_BUTTON_RIGHT
	event.pressed=down
	root.push_input(event,true)

func wait_frames(count: int=3) -> void:
	for i in count: await process_frame

func open_scene() -> bool:
	var scene: String=ProjectSettings.get_setting("application/run/main_scene","")
	# Не загружаем демонстрационную сцену за пользователя.
	check(scene=="res://main.tscn","штатная точка входа проекта")
	g=load(scene).instantiate()
	root.add_child(g)
	await wait_frames(3)
	g.set_physics_process(false) # Таймеры мира и физические Area продолжают работать.
	if not "player_gear" in g or not g.player_gear:
		check(false,"экипировка отсутствует в штатной сцене")
		return false
	kit=g.player_gear
	inv=kit.inventory
	g.fit_interface(Rect2(18,8,795,435))
	g.update_hud()
	return true

func to_kit(id: String) -> bool:
	at(kit.PRACTICE)
	g.yaw=0.0
	g.first_person=true
	g.update_camera(2.0)
	kit.tick(0)
	if not kit.pane.visible and not visible_tap(kit.open_kit): return false
	if kit.selected!=id and not visible_tap(kit.item_tiles[id]): return false
	return kit.selected==id

func open_desk(pos: Vector3, expected: String) -> bool:
	at(pos)
	if not visible_tap(kit.access): return false
	await wait_frames(3) # Контейнеры штатного магазина раскладывают дочерние строки на кадре.
	check(kit.modal() and kit.mode==expected, "открыт "+expected+" обычной кнопкой на месте")
	return kit.modal() and kit.mode==expected

func cash_state() -> Array:
	return [g.career.balance,g.career.wallet_history.duplicate(true),g.career.service_stats.duplicate(true)]

func pulse(_hit: bool) -> void:
	action_pulses+=1

func report_section(section: String) -> void:
	print("BLACKBOX_SECTION ",section," assertions=",assertions," failed=",errors.size())

func run() -> void:
	var continuing: bool="restart" in OS.get_cmdline_user_args()
	var legacy: bool="legacy-market" in OS.get_cmdline_user_args()
	if legacy:
		if not FileAccess.file_exists(Profiles.PRIMARY) or FileAccess.file_exists(RECEIPT): quit(2); return
		var old:=ConfigFile.new()
		if old.load(Profiles.PRIMARY)!=OK or old.has_section("fictional_equipment"): quit(2); return
		if not await open_scene(): finish(); return
		var cash: Dictionary=old.get_value("progression","state",{})
		var garage=g.employment.private_garage
		check(garage.used_market_taken and garage.ids().size()==1 and garage.owns_id("car1") and garage.used_receipt.id=="car1","обычное сохранение RC4 восстановило уже купленную и зарегистрированную машину")
		check(g.career.balance==int(cash.balance) and g.career.wallet_history==cash.wallet_history and not g.career.wallet_history.is_empty(),"настоящий баланс и существующий рынок RC4 сохранены без новых чеков")
		check(inv.owned.is_empty() and inv.loaned.is_empty() and inv.get_ammo(Catalog.STOCK.blue.token)==0,"в файле RC4 нет экипировки: по умолчанию пусто, а не подставлен тестовый предмет")
		check(g.save_profile()==OK,"старое сохранение успешно перезаписано с новым разделом игрового оснащения")
		var upgraded:=ConfigFile.new()
		check(upgraded.load(Profiles.PRIMARY)==OK and upgraded.has_section("fictional_equipment"),"новый раздел реально появился на диске")
		report_section("ACTUAL_RC4_PROFILE_UPGRADE")
		finish()
		return
	if continuing:
		if not FileAccess.file_exists(RECEIPT) or not FileAccess.file_exists(Profiles.PRIMARY): quit(2); return
	else:
		if FileAccess.file_exists(RECEIPT) or FileAccess.file_exists(Profiles.PRIMARY): quit(2); return
	if not await open_scene(): finish(); return
	if continuing:
		var proof:=ConfigFile.new()
		check(proof.load(RECEIPT)==OK,"квитанция QA доступна после выхода из процесса")
		check(g.profession=="police" and not g.duty_shift_active(),"после перезапуска сотрудник остаётся в полиции вне смены")
		check(inv.snapshot()==proof.get_value("qa","gear") and cash_state()==proof.get_value("qa","cash"),"на диске сохранились ровно личные покупки, остатки, деньги, чеки и статистика")
		check(inv.owned.has("pistol") and inv.owned.has("rifle") and inv.loaned.has("knife") and inv.available("baton"),"новый процесс сохранил личное и все выдачи после смены")
		check(kit.selected.is_empty() and not kit.is_aiming(),"после перезапуска нет активного предмета или застрявшего ввода")
		if not to_kit("knife"): finish(); return
		var own: Dictionary=inv.owned.duplicate(true)
		var ammo: Dictionary=inv.personal_stock.duplicate(true)
		var personal_mag: Dictionary=inv.personal_mag.duplicate(true)
		at(g.STATION_POINT)
		if not visible_tap(g.workplace_button): finish(); return
		check(g.profession=="police" and inv.loaned.has("knife"),"первое касание подтверждает увольнение, но вещи не снимает")
		if not visible_tap(g.workplace_button): finish(); return
		check(g.profession=="none" and inv.loaned.is_empty() and inv.service_mag.is_empty() and inv.service_stock.is_empty(),"подтверждённое увольнение сняло только служебное")
		check(inv.owned==own and inv.personal_stock==ammo and inv.personal_mag==personal_mag and inv.owned.has("pistol"),"личная копия, запас и заряды прежние")
		report_section("SECOND_OS_PROCESS_THEN_QUIT")
		finish()
		return
	check(not g.test_mode and not g.preview_mode and not g.route_qa and g.profession=="none","штатный Patrol на новом профиле")
	check(inv.owned.is_empty() and inv.loaned.is_empty() and not kit.open_kit.visible,"без инвентаря кнопки не мешают игре")
	if not await economy(): finish(); return
	if not await loans(): finish(); return
	if not await practice(): finish(); return
	if not await retire(): finish(); return
	finish()

func finish() -> void:
	if errors.is_empty(): print("EQUIPMENT_INTEGRATED_BLACKBOX_OK checks=",assertions," native_godot=true physical_android=false")
	else: printerr("EQUIPMENT_INTEGRATED_BLACKBOX_FAILED checks=",assertions," failures=",errors.size()," list=",errors)
	quit(0 if errors.is_empty() else 1)

func economy() -> bool:
	g.yaw=0.0
	var door_walk:=false
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var near: Vector3=kit.storefront.ACCESS_POINT+Vector3(direction.x,0,direction.y)*3.7
		at(near)
		if not g.walkable(near) or kit.access.visible: continue
		for i in 18:
			g.move_officer(-direction,0.04,false)
			g.update_hud()
			if kit.access.visible:
				door_walk=g.officer.position.distance_to(near)>0.75
				break
		if door_walk: break
	check(door_walk,"пешее движение через штатные коллизии действительно открывает доступ к месту магазина")
	g.career.balance=0 # Точный бюджет только в вымышленном профиле.
	if not await open_desk(kit.storefront.ACCESS_POINT,"shop"): return false
	var buy: Button=kit.rows["pistol"].action
	check(buy.disabled and buy.is_visible_in_tree(),"покупка недоступна без средств")
	var before:=cash_state()
	click_disabled(buy)
	check(cash_state()==before and not inv.available("pistol"),"недоступная покупка не тратит деньги и не выдаёт предмет")
	if not visible_tap(kit.back): return false
	g.career.balance=540
	check(g.save_profile()==OK,"отдельный тестовый баланс записан штатным методом")
	if not await open_desk(kit.storefront.ACCESS_POINT,"shop"): return false
	var wallet_before:=cash_state()
	var inventory_before: Dictionary=inv.snapshot()
	var stage:=ProjectSettings.globalize_path(Profiles.STAGED)
	# Имитируется недоступный временный файл только в одноразовой папке QA; исходные профили никогда не используются.
	if DirAccess.make_dir_absolute(stage)!=OK:
		check(false,"не удалось установить локальную фикстуру отказа записи")
		return false
	if not visible_tap(buy): return false
	check(cash_state()==wallet_before and inv.snapshot()==inventory_before,"отказ записи не меняет ни кошелёк, ни предмет, ни статистику")
	if DirAccess.remove_absolute(stage)!=OK:
		check(false,"не удалось снять локальную фикстуру записи")
		return false
	var paid: int=0
	var entries: int=g.career.wallet_history.size()
	for id in ["pistol","rifle","smg","blue","orange"]:
		if not kit.rows.has(id): check(false,"отсутствует строка "+id); return false
		var button: Button=kit.rows[id].action
		var price: int=Catalog.STOCK[id].price
		var old_cash: int=g.career.balance
		if id=="blue":
			var p:=center(button)
			check(button.is_visible_in_tree() and not button.disabled and g.hit_button(button.get_global_rect().get_center())==button,"реальная строка пополнения доступна")
			native_touch(p,62,true); native_touch(p,63,true)
			native_touch(p,62,false); native_touch(p,63,false)
		else:
			if not visible_tap(button): return false
		check(g.career.balance==old_cash-price and int(g.career.wallet_history.back().amount)==-price,"точная цена и чек "+id)
		paid+=price
		# Повторный отпуск того же указателя не является второй покупкой.
		native_touch(center(button),27,false)
		check(g.career.balance==old_cash-price,"отпуск без второго нажатия не списывает повторно: "+id)
	check(g.career.balance==540-paid and g.career.wallet_history.size()==entries+5,"ровно пять покупок, два пальца на одном предложении не покупают два пакета")
	check(inv.owned.has("pistol") and inv.owned.has("rifle") and inv.owned.has("smg") and inv.get_ammo(Catalog.STOCK.blue.token)==Catalog.STOCK.blue.pack and inv.get_ammo(Catalog.STOCK.orange.token)==Catalog.STOCK.orange.pack,"оба вида жетонов отдельно, предметы принадлежат игроку")
	var next_order: int=g.career.balance
	if not visible_tap(kit.rows.orange.action): return false
	check(g.career.balance==next_order-int(Catalog.STOCK.orange.price) and inv.get_ammo(Catalog.STOCK.orange.token)==2*int(Catalog.STOCK.orange.pack),"отдельное новое нажатие должно покупать ещё один пакет; защита не блокирует следующие заказы")
	check(buy.disabled,"повторная покупка того же личного предмета заблокирована")
	var closed_balance:=cash_state()
	click_disabled(buy)
	check(cash_state()==closed_balance,"повторное нажатие на купленный предмет без списания")
	if not visible_tap(kit.back): return false
	at(g.roads.nodes[0]+Vector3(11,0.12,0))
	check(kit.open_kit.is_visible_in_tree() and not kit.pane.visible and kit.open_kit.position.x>g.overlay.size.x*0.64 and g.overlay.map_rect.position.x<100,"на улице карта слева, одна свёрнутая кнопка оснащения справа вверху")
	if not visible_tap(kit.open_kit) or not visible_tap(kit.item_tiles.smg): return false
	check(kit.selected=="smg" and kit.weapon.in_magazine==0 and kit.target.health==100,"пятый ресурс доступен непосредственно в городской игре и выбор не применяет его")
	if not visible_tap(kit.open_kit): return false
	report_section("SHOP_TOUCH_AND_DISK_ROLLBACK")
	return true

func loans() -> bool:
	if not await open_desk(g.STATION_POINT,"police"): return false
	var baton: Button=kit.rows["baton"].action
	check(baton.disabled and not kit.message.text.is_empty(),"без профессии выдача заблокирована и есть причина")
	click_disabled(baton)
	check(not inv.available("baton"),"касание закрытого служебного предмета ничего не даёт")
	if not visible_tap(kit.back) or not visible_tap(g.workplace_button): return false
	check(g.profession=="police" and not g.duty_shift_active(),"штатный наём, смена ещё не открыта")
	if not visible_tap(g.shift_board_button): return false
	check(kit.job()==Catalog.Job.POLICE and g.duty_shift_active(),"штатная смена полиции")
	if not await open_desk(kit.DPS_DESK,"dps"): return false
	check(kit.rows.baton.action.disabled and not kit.rows.rifle.action.is_visible_in_tree() and not kit.rows.alcohol.action.is_visible_in_tree() and not kit.message.text.is_empty(),"чужая выдача блокирована; у ДПС нет винтовки и тестера")
	click_disabled(kit.rows.baton.action)
	check(not inv.loaned.has("baton"),"чужой шкафчик не выдал предмет")
	if not visible_tap(kit.back) or not await open_desk(g.STATION_POINT,"police"): return false
	var original:=cash_state()
	for id in ["baton","pistol","blue","orange","alcohol"]:
		if not visible_tap(kit.rows[id].action): return false
		check(kit.rows[id].action.disabled,"ограничение повторной выдачи "+id)
	check(inv.loaned.has("pistol") and inv.owned.has("pistol") and inv.loaned.has("alcohol") and cash_state()==original,"совпадающие личный и служебный предметы хранятся отдельно, списания нет")
	check(inv.get_ammo(Catalog.STOCK.blue.token,true)==Catalog.STOCK.blue.pack and inv.get_ammo(Catalog.STOCK.blue.token)==Catalog.STOCK.blue.pack,"служебный и личный запас независимы")
	if not visible_tap(kit.back): return false
	var old=g.equipment_tray
	at(g.roads.nodes[0]+Vector3(8,.1,0))
	var radar_count: Array=[0]
	var wand_count: Array=[0]
	old.source.radar.pressed.connect(func():radar_count[0]+=1)
	old.source.traffic.pressed.connect(func():wand_count[0]+=1)
	if not visible_tap(old.tiles.traffic) or not visible_tap(old.tiles.radar): return false
	check(radar_count[0]==0 and wand_count[0]==0 and old.selected=="radar" and g.roads.manual_node<0,"старые жезл и радар отдельно выбираются и не применяются")
	if not visible_tap(old.use_button): return false
	check(radar_count[0]==1 and wand_count[0]==0 and old.selected=="radar","штатная отдельная кнопка направлена только в радар")
	report_section("ROLES_AND_EXISTING_FIELD_TOOLS")
	return true

func practice() -> bool:
	if not to_kit("pistol"):
		check(false,"личный предмет не выбрался обычным касанием")
		return false
	var safe_combinations:=0
	for size in [Vector2(800,480),Vector2(1280,720),Vector2(2340,1080),Vector2(2048,1536)]:
		for inset in [Vector2.ZERO,Vector2(48,12)]:
			var bounds:=Rect2(inset,size-inset*2)
			g.fit_interface(bounds)
			g.update_hud()
			var widgets: Array=[kit.open_kit,kit.use_button,kit.aim_button,kit.reload_button]
			for b in kit.item_tiles.values():
				if b.is_visible_in_tree(): widgets.append(b)
			var ok:=true
			for b in widgets:
				var box: Rect2=g.ui.transform*b.get_global_rect()
				ok=ok and bounds.encloses(box) and g.hit_button(b.get_global_rect().get_center())==b
				for other in widgets:
					if other!=b and b.get_global_rect().intersects(other.get_global_rect()): ok=false
			check(ok,"кнопки комплекта помещаются и не перекрывают друг друга, "+str(bounds))
			safe_combinations+=1
	g.fit_interface(Rect2(18,8,795,435)); g.update_hud()
	check(safe_combinations==8,"восемь физических размеров и отступов экрана")
	# У совпадающих предметов пометка определяет происхождение, а не порядок автоподстановки.
	if kit.from_loan and not visible_tap(kit.item_tiles.pistol): return false
	var prop=kit.weapon
	var neutral: int=kit.target.health
	var stock_id: StringName=Catalog.STOCK.blue.token
	var other_id: StringName=Catalog.STOCK.orange.token
	var zero: int=prop.in_magazine
	var stock: int=inv.get_ammo(stock_id)
	var other: int=inv.get_ammo(other_id)
	var loan: int=inv.get_ammo(stock_id,true)
	if not visible_tap(kit.item_tiles["pistol"]): return false
	check(kit.from_loan and kit.weapon.in_magazine==0 and inv.magazine("pistol",false)==zero and kit.target.health==neutral,"касание совпадающего предмета выбирает выданный экземпляр, без использования")
	if not visible_tap(kit.reload_button): return false
	await create_timer(1.3,true,true).timeout
	check(inv.magazine("pistol",true)==Catalog.DATA.pistol.mag_size and inv.get_ammo(stock_id,true)==loan-Catalog.DATA.pistol.mag_size and inv.get_ammo(stock_id)==stock and inv.magazine("pistol",false)==zero,"пополнение служебного экземпляра не берёт личные заряды")
	loan=inv.get_ammo(stock_id,true)
	if not visible_tap(kit.item_tiles["pistol"]): return false
	prop=kit.weapon
	prop.action_done.connect(pulse)
	check(zero==0 and prop.in_magazine==zero and kit.target.health==neutral and action_pulses==0 and not kit.from_loan,"возврат к личному экземпляру не запускает действие")
	if not visible_tap(kit.reload_button): return false
	check(prop.is_reloading(),"пополнение стартует, но не становится мгновенным")
	await create_timer(1.3,true,true).timeout
	g.update_hud()
	var full: int=Catalog.DATA["pistol"].mag_size
	check(prop.in_magazine==full and inv.magazine("pistol",false)==full and inv.get_ammo(stock_id)==stock-full and inv.get_ammo(stock_id,true)==loan and inv.get_ammo(other_id)==other,"пополнился только подходящий личный магазин из личного запаса")
	check(kit.tally.text.contains(str(full)+" / "+str(prop.reserve())),"HUD совпадает с реальным игровым магазином и запасом")
	var s: Vector3=g.officer.position
	var clear_direction:=Vector2.ZERO
	var normal:=0.0
	for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		g.move_officer(direction,0.04,false)
		normal=s.distance_to(g.officer.position)
		g.officer.position=s
		if normal>0.10:
			clear_direction=direction
			break
	var base_fov: float=g.camera.fov
	if not visible_tap(kit.aim_button): return false
	g.update_camera(3)
	kit.tick(0)
	g.move_officer(clear_direction,0.04,false)
	var slow: float=s.distance_to(g.officer.position)
	g.officer.position=s
	check(kit.is_aiming() and prop.aiming and kit.reticle.visible and kit.reticle.compact and g.camera.fov<base_fov-1 and normal>0.10 and absf(slow/normal-0.6)<0.015,"касание меняет действительные FOV/прицел и скорость перемещения ×0.6")
	if not visible_tap(kit.aim_button): return false
	g.update_camera(3)
	kit.tick(0)
	check(not kit.is_aiming() and not kit.reticle.compact and absf(g.camera.fov-base_fov)<0.02,"повторное касание полностью возвращает вид")
	rmb(true)
	g.update_camera(3)
	kit.tick(0)
	check(prop.aiming and kit.reticle.compact and g.camera.fov<base_fov-1,"настоящее нажатие ПКМ обрабатывает InputMap")
	rmb(false)
	g.update_camera(3)
	kit.tick(0)
	check(not prop.aiming and not kit.reticle.compact and absf(g.camera.fov-base_fov)<0.02,"отпуск ПКМ возвращает прежнее состояние")
	rmb(true)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	kit.tick(0)
	check(not kit.is_aiming() and (not kit.reticle.visible or not kit.reticle.compact) and not kit.pane.visible,"после потери и возврата фокуса без отпускания мыши прицел не зажат, меню свёрнуто")
	rmb(false)
	if not to_kit("pistol"): return false
	prop=kit.weapon
	if not prop.action_done.is_connected(pulse): prop.action_done.connect(pulse)
	await wait_frames()
	# Одинаковая последовательность только для воспроизводимости. Проверяется реальное смещение узла после ввода.
	prop._sample_rng.seed=93517
	if not visible_tap(kit.use_button) or not visible_tap(kit.use_button): return false
	var first_arc: float=prop.get_node("ArcadeProbe").position.angle_to(Vector3.FORWARD)
	check(prop.in_magazine==full-1 and action_pulses==1 and kit.target.health<neutral,"два быстрых касания: одно игровое действие и одна реакция только учебной фигуры")
	await create_timer(0.5,true,true).timeout
	prop._sample_rng.seed=93517
	rmb(true)
	if not visible_tap(kit.use_button): return false
	var narrow_arc: float=prop.get_node("ArcadeProbe").position.angle_to(Vector3.FORWARD)
	check(0.0001<narrow_arc and narrow_arc<first_arc and prop.in_magazine==full-2 and action_pulses==2,"ПКМ с тем же числом уменьшает фактическое отклонение второй игровой области")
	rmb(false)
	await create_timer(0.5,true,true).timeout
	var prior: Vector2=center(kit.use_button)
	native_touch(prior,41,true)
	if not visible_tap(kit.item_tiles.rifle): return false
	native_touch(prior,41,false)
	check(inv.magazine("pistol",false)==full-2 and inv.magazine("rifle",false)==0 and action_pulses==2,"отпуск старой кнопки не применяется к следующему предмету")
	if not to_kit("pistol"): return false
	prop=kit.weapon
	if not visible_tap(kit.reload_button): return false
	var a: int=inv.get_ammo(stock_id)
	var m: int=inv.magazine("pistol",false)
	prior=center(kit.use_button)
	native_touch(prior,42,true)
	if not visible_tap(g.dispatch_request_button): return false
	native_touch(prior,42,false)
	await create_timer(1.4,true,true).timeout
	check(g.radio_panel.visible and not prop.aiming and not prop.is_reloading() and inv.get_ammo(stock_id)==a and inv.magazine("pistol",false)==m,"радио закрывает прицел и отменяет таймер пополнения без списания")
	if not visible_tap(g.radio_close_float) or not to_kit("pistol"): return false
	prop=kit.weapon
	prior=center(kit.use_button)
	native_touch(prior,43,true)
	at(g.patrol_car.position+Vector3(2,.1,0))
	if not visible_tap(g.enter_button): return false
	native_touch(prior,43,false)
	check(g.driving and g.dash.visible and not kit.use_button.visible and not kit.reticle.visible and inv.magazine("pistol",false)==m,"в кабине нет экипировки и чужой отпуск не расходует магазин")
	if not visible_tap(g.enter_button): return false
	if not to_kit("baton"): return false
	check(kit.from_loan and not kit.aim_button.visible,"полицейская дубинка отдельно от жезла, без режима прицела")
	at(kit.PRACTICE+Vector3(0,0,-1.9))
	var hits: int=kit.target.hits
	if not visible_tap(kit.use_button): return false
	check(kit.target.hits==hits,"условное касание не обходит анимацию замаха")
	await create_timer(.45,true,true).timeout
	check(kit.target.hits==hits+1,"зона срабатывает один раз после анимации на отдельной игровой фигуре")
	if not visible_tap(kit.item_tiles.alcohol): return false
	kit.test_item.tested.connect(func(n: float): device_readings.append(n))
	if not visible_tap(kit.use_button): return false
	check(device_readings.size()==1 and device_readings[0]>=0.0 and device_readings[0]<=1.0,"заглушка в комплекте полиции даёт одно условное значение")
	report_section("TRUE_INPUT_AIM_HUD_CADENCE_MELEE_TRANSITIONS")
	return true

func retire() -> bool:
	var pre: Dictionary=inv.snapshot()
	var shift_id: int=g.career.shift_number
	check(g.save_profile()==OK,"штатная запись активной смены")
	g.queue_free()
	await wait_frames(3)
	if not await open_scene(): return false
	check(g.duty_shift_active() and g.career.shift_number==shift_id and inv.snapshot()==pre,"новая инстанция основной сцены восстановила активную смену, выдачи и квоты")
	if not await open_desk(g.STATION_POINT,"police"): return false
	check(kit.rows.baton.action.disabled,"повторная выдача после перезапуска активной смены невозможна")
	if not visible_tap(kit.back) or not to_kit("baton"): return false
	var personal: Dictionary=inv.owned.duplicate()
	var pocket: Dictionary=inv.personal_stock.duplicate()
	var mags: Dictionary=inv.personal_mag.duplicate()
	var kept: Dictionary=inv.loaned.duplicate(true)
	var issued_stock: Dictionary=inv.service_stock.duplicate(true)
	var issued_mag: Dictionary=inv.service_mag.duplicate(true)
	at(g.STATION_POINT)
	if not visible_tap(g.end_shift_button): return false
	check(not g.duty_shift_active() and inv.available("baton") and inv.available("alcohol") and inv.loaned==kept and inv.service_stock==issued_stock and inv.service_mag==issued_mag,"окончание смены сохраняет служебные предметы и реальные остатки")
	check(inv.owned==personal and inv.personal_stock==pocket and inv.personal_mag==mags,"личные предметы и магазины также не тронуты")
	if not to_kit("baton"): return false
	at(g.STATION_POINT)
	if not await open_desk(g.STATION_POINT,"police"): return false
	check(kit.rows.knife.action.disabled,"вне смены новую выдачу не открываем")
	if not visible_tap(kit.back) or not visible_tap(g.shift_board_button): return false
	if not await open_desk(g.STATION_POINT,"police"): return false
	check(kit.rows.baton.action.disabled and kit.rows.blue.action.disabled and inv.loaned==kept and inv.service_stock==issued_stock,"новая смена не даёт повторную порцию или копию")
	if not visible_tap(kit.back) or not visible_tap(g.end_shift_button): return false

	# Для проверки другого отдела выбирается уже существующая специальность, а не вручную выданные предметы.
	g.career.reputation=80
	g.career.xp=1600
	g.career.promote() # Только ранг фикстуры; специальность игрок выбирает через штатный планшет.
	g.update_hud()
	if not visible_tap(g.career_button) or not visible_tap(g.career_specialty_button): return false
	if not visible_tap(g.specialty_buttons[1]) or not visible_tap(g.tablet_close): return false
	check(g.career.specialty==1,"профиль ДПС выбран из штатного планшета доступным по рангу игроком")
	if not visible_tap(g.shift_board_button): return false
	if not await open_desk(kit.DPS_DESK,"dps"): return false
	check(kit.job()==Catalog.Job.DPS and not kit.rows.orange.action.is_visible_in_tree() and not kit.rows.alcohol.action.is_visible_in_tree(),"на штатной смене ДПС только подходящий комплект")
	if not visible_tap(kit.rows.knife.action): return false
	check(inv.loaned.has("knife"),"ДПС выдаёт разрешённый предмет")
	if not visible_tap(kit.back): return false
	at(g.STATION_POINT)
	if not visible_tap(g.end_shift_button): return false
	check(g.profession=="police" and not g.duty_shift_active() and inv.available("knife") and inv.owned.has("pistol") and inv.owned.has("rifle"),"перед рестартом полиция работает, вне смены личные и служебные вещи доступны")
	check(g.save_profile()==OK,"полный профиль штатно записан для запуска новым процессом")
	var expected:=ConfigFile.new()
	expected.set_value("qa","gear",inv.snapshot())
	expected.set_value("qa","cash",cash_state())
	check(expected.save(RECEIPT)==OK,"ожидаемые контрольные значения записаны отдельно только в QA")
	report_section("REVOCATION_AND_REAL_PROFILE")
	return true
