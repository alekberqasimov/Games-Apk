extends RefCounted
## Мост между действующим Patrol, единственным профилем и изолированным игровым оборудованием.
const Storefront = preload("res://features/weapon_step1/WeaponStorefront.gd")
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")
const InventoryModel = preload("res://features/weapon_step1/StageInventory.gd")
const Ammo = preload("res://features/weapon_step1/InventoryAmmo.gd")
const Alcohol = preload("res://features/weapon_step1/AlcoholTest.gd")
const AlcoholScene = preload("res://features/weapon_step1/AlcoholTest.tscn")
const ShopScene = preload("res://features/weapon_step1/ui/Shop.tscn")
const ArmoryScene = preload("res://features/weapon_step1/ui/Armory.tscn")
const Tx = preload("res://features/weapon_step1/EquipmentTransaction.gd")
const Reticle = preload("res://features/weapon_step1/LoadoutReticle.gd")
const Weapon = preload("res://features/weapon_step1/Weapon.gd")
const WeaponScene = preload("res://features/weapon_step1/Weapon.tscn")
const Dummy = preload("res://features/weapon_step1/FictionalDummy.tscn")
const DummyState = preload("res://features/weapon_step1/FictionalDummy.gd")
const DPS_DESK := Vector3(7.55,0.16,-27.3)
const PRACTICE := Vector3(7.35,0.16,-31.0)
const SMALL_ICONS := {
	"blue":preload("res://features/weapon_step1/icons/blue.svg"),
	"orange":preload("res://features/weapon_step1/icons/orange.svg"),
	"alcohol":preload("res://features/weapon_step1/icons/alcohol.svg")
}
const CAPS := {"pistol_ember":"Искра","pistol_slate":"Сланец","rifle_gale":"Вихрь","rifle_guard":"Страж","baton":"Дубинка","knife":"Нож","pistol":"Бриз","rifle":"Пульс","smg":"ПП","alcohol":"ТЕСТ"}
signal money_changed(balance: int)
signal job_changed(role: int)

var g
var storefront := Storefront.new()
var shop_tabs: Array[Button] = []
var shop_page := 0
var kit_page := 0
var kit_next: Button
var inventory := InventoryModel.new()
var test_item: Alcohol
var exchange_tx := Tx.new()
var desks: Dictionary = {}
var desk_rows: Dictionary = {}
var intent: Dictionary = {}
var weapon: Weapon
var anchor: Marker3D
var target: DummyState
var reticle: Control
var pane: Panel
var exchange: Panel
var heading: Label
var message: Label
var rows_box: VBoxContainer
var access: Button
var open_kit: Button
var aim_button: Button
var use_button: Button
var reload_button: Button
var tally: Label
var feedback: Label
var _field_note := ""
var rows: Dictionary = {}
var item_tiles: Dictionary = {}
var back: Button
var mode := ""
var selected := ""
var from_loan := false
var expanded := false
var mouse_aim := false
var touch_aim := false
var transact := false
var _last_money := -1
var _last_role := -1
var _pending_save := -1.0
var _save_failures := 0
var _last_case_blocked := false
var _reason := ""

func money() -> int:
	return g.career.balance

func job() -> int:
	return Catalog.job(g)

func _loan_role() -> int:
	return job() if g.profession=="police" else Catalog.Job.NONE

func _shift() -> int:
	return int(g.career.shift_number) if g.duty_shift_active() else 0

func install(game) -> void:
	g=game
	anchor=Marker3D.new()
	anchor.name="IntegratedArcadeEquipment"
	anchor.position=Vector3(0,1.30,0)
	g.officer.add_child(anchor)
	g.officer.add_to_group(&"interactable")
	test_item=AlcoholScene.instantiate() as Alcohol
	anchor.add_child(test_item)
	access=g.button_at("Снаряжение",Rect2(),open_access)
	access.name="StageGearNearby"
	open_kit=g.button_at("Снаряжение",Rect2(),toggle_kit)
	open_kit.name="StageGearToggle"
	kit_next=g.button_at("Далее",Rect2(),_next_kit_page)
	kit_next.name="StageGearNextPage"
	kit_next.hide()
	pane=_panel(Color("#142335ee"),Color("#587587"))
	tally=_label("",17)
	feedback=_label("",16)
	feedback.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	g.ui.add_child(tally)
	g.ui.add_child(feedback)
	for id in Catalog.IDS:
		var button: Button=g.button_at(String(CAPS[id]),Rect2(),select.bind(id))
		button.name="StageGearTile_"+id
		button.add_theme_font_size_override("font_size",15)
		button.clip_text=true
		button.icon=Catalog.DATA[id].icon if Catalog.DATA.has(id) else SMALL_ICONS.get(id)
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",25)
		item_tiles[id]=button
	use_button=g.button_at("Применить",Rect2(),act)
	use_button.name="StageGearUse"
	g.hud_button_style(use_button,"access")
	aim_button=g.button_at("Прицел",Rect2(),toggle_aim)
	aim_button.name="StageGearAim"
	reload_button=g.button_at("Перезарядить",Rect2(),request_reload)
	reload_button.name="StageGearReload"
	_build_desk("shop",ShopScene)
	_build_desk("armory",ArmoryScene)
	_bind_desk("shop")
	reticle=Reticle.new()
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.ui.add_child(reticle)
	inventory.inventory_changed.connect(_inventory_changed)
	test_item.tested.connect(_demo_result)
	# Оба Autoload только перенаправляют вызовы в эту открытую сцену. Второй кассы или профиля нет.
	for singleton_name in ["Inventory","GameState"]:
		var facade: Node=g.get_node_or_null("/root/"+singleton_name)
		if facade!=null: facade.bind_game(g)
	var orb := Dummy.instantiate() as DummyState
	g.add_child(orb)
	target=orb
	orb.name="IntegratedArcadeTarget"
	orb.position=PRACTICE+Vector3(0,1.30,-2.55)
	storefront.install(g)
	g.overlay.weapon_store_pos=Vector2(Storefront.ACCESS_POINT.x,Storefront.ACCESS_POINT.z)
	_sign(DPS_DESK,"ВЫДАЧА · ДПС",Color("#a5d1ff"))
	_sign(g.STATION_POINT,"ВЫДАЧА · ПОЛИЦИЯ",Color("#a5d1ff"))
	_sign(PRACTICE,"ИГРОВАЯ ЗОНА · ФИГУРА",Color("#abd8e8"))
	refresh()

func _sign(pos: Vector3, caption: String, color: Color) -> void:
	var label: Label3D=g.taxi.label3(g,caption,pos+Vector3(0,2.38,0),0.006,color)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=16.0

func _panel(color: Color, border: Color) -> Panel:
	var p:=Panel.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	p.add_theme_stylebox_override("panel",style)
	g.ui.add_child(p)
	return p

func _label(text: String, size: int) -> Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",size)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func _build_desk(key: String,scene: PackedScene) -> void:
	var panel := scene.instantiate() as Panel
	g.ui.add_child(panel)
	panel.hide()
	desks[key]=panel
	rows={}
	rows_box=panel.get_node("Rows")
	for id in Catalog.IDS+["blue","orange"]: _make_row(id)
	desk_rows[key]=rows
	var close: Button=panel.get_node("Back")
	g.hud_button_style(close,"default")
	close.pressed.connect(close_access)
	if key=="shop":
		for page in range(Catalog.SHOP_PAGES.size()):
			var tab:=Button.new()
			tab.name="WeaponStorePage%d"%page
			tab.text=["Каталог 1","Каталог 2"][page]
			tab.focus_mode=Control.FOCUS_NONE
			tab.pressed.connect(_set_shop_page.bind(page))
			panel.add_child(tab)
			shop_tabs.append(tab)

func _bind_desk(key: String) -> void:
	for old in desks.values(): old.hide()
	exchange=desks[key]
	rows=desk_rows[key]
	heading=exchange.get_node("Heading")
	message=exchange.get_node("Message")
	rows_box=exchange.get_node("Rows")
	back=exchange.get_node("Back")

func _make_row(id: String) -> void:
	var row:=HBoxContainer.new()
	row.custom_minimum_size=Vector2(0,44)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	rows_box.add_child(row)
	var icon:=TextureRect.new()
	icon.custom_minimum_size=Vector2(35,35)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.texture=Catalog.DATA[id].icon if Catalog.DATA.has(id) else SMALL_ICONS.get(id)
	row.add_child(icon)
	var name:=_label("",17)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name)
	var action:=Button.new()
	action.name="StageGearExchange_"+id
	action.set_meta(&"gear_item",id)
	action.custom_minimum_size=Vector2(135,43)
	action.focus_mode=Control.FOCUS_NONE
	action.add_theme_font_size_override("font_size",16)
	g.hud_button_style(action,"access")
	action.pressed.connect(exchange_action.bind(id))
	row.add_child(action)
	rows[id]={"root":row,"name":name,"action":action}

func _on_foot() -> bool:
	return not (g.driving or g.indoors or g.application_suspended or g.radio_panel.visible or g.tablet_open or g.history_open
		or g.foot_tools_open or g.profession_select.visible or g.roads.manual_node>=0 or g.service_door.hot())

func _near(point: Vector3, radius: float) -> bool:
	return g.officer.position.distance_squared_to(point)<radius*radius

func _where() -> String:
	if not _on_foot(): return ""
	if _near(DPS_DESK,2.5): return "dps"
	if _near(g.STATION_POINT,2.5): return "police"
	if _near(Storefront.ACCESS_POINT,Storefront.ACCESS_RADIUS): return "shop"
	return ""

func kit_ready() -> bool:
	# Комплект доступен в обычном городе. Действия всё равно распознают только явно помеченные игровые объекты.
	return _on_foot() and not modal()

func practice_ready() -> bool:
	return _on_foot() and not modal() and _near(PRACTICE,4.1) and not g.employment.blocked_cases(g)

func modal() -> bool:
	return not mode.is_empty() and is_instance_valid(exchange) and exchange.visible

func modal_actions() -> Array[Button]:
	var buttons: Array[Button]=[back]
	if mode=="shop": buttons.append_array(shop_tabs)
	for row in rows.values():
		if row.root.visible: buttons.append(row.action)
	return buttons

func open_access() -> void:
	var next: String=_where()
	if next.is_empty() or not g.officer.is_in_group(&"interactable"): return
	_bind_desk("shop" if next=="shop" else "armory")
	g.clear_touches()
	cancel_active()
	mode=next
	shop_page=0
	_reason=""
	refresh()

func _set_shop_page(page: int) -> void:
	if not modal() or mode!="shop" or shop_page==page: return
	g.clear_touches()
	intent.clear()
	shop_page=page
	_reason=""
	refresh()

func _next_kit_page() -> void:
	if not expanded or not kit_ready(): return
	var ids:=available_set()
	if ids.size()<=6: return
	g.clear_touches()
	clear_selection()
	kit_page=posmod(kit_page+1,ceili(float(ids.size())/5.0))
	refresh()

func close_access() -> void:
	mode=""
	_reason=""
	g.clear_touches()
	refresh()

func _reason_for(id: String) -> String:
	if g.employment.blocked_cases(g): return "Сначала завершите текущее дело."
	return String(Tx.check(mode,id,g.career,inventory,_loan_role(),_shift()).message)

## Запоминаем контекст именно на нажатии, а не тогда, когда второй палец уже купил товар.
func capture_press(id: int,b: Button) -> void:
	if modal() and is_instance_valid(b) and not b.disabled and b.has_meta(&"gear_item"):
		intent[id]={"mode":mode,"item":String(b.get_meta(&"gear_item")),"rev":inventory.exchange_revision,"role":_loan_role(),"shift":_shift(),"button":b}

func release_press(id: int,b: Button,valid: bool) -> bool:
	if not intent.has(id): return false
	var saved: Dictionary=intent[id]
	intent.erase(id)
	if valid and modal() and saved.mode==mode and saved.button==b and _loan_role()==int(saved.role) and _shift()==int(saved.shift):
		exchange_action(String(saved.item),int(saved.rev))
	return true

func exchange_action(id: String,seen_revision: int=-1) -> void:
	if transact or not modal() or _where()!=mode: return
	sync_role()
	if g.employment.blocked_cases(g):
		_reason="Сначала завершите текущее дело."
		refresh()
		return
	transact=true
	var result: Dictionary=exchange_tx.apply(mode,id,g.career,inventory,_loan_role(),_shift(),g.save_profile,seen_revision)
	transact=false
	_reason=String(result.message)
	sync_role()
	refresh()

func mutate_personal(op: Callable) -> bool:
	# API наград/сюжета: личный предмет или жетоны записываются целиком, без второго сохранения.
	if transact or not is_instance_valid(anchor) or not op.is_valid() or not inventory.begin_exchange(): return false
	transact=true
	var before: Dictionary=inventory.snapshot()
	var changed: bool=bool(op.call())
	var ok:=false
	if changed:
		inventory.exchange_revision+=1
		ok=(g.save_profile()==OK)
	if not ok: inventory.restore(before,_loan_role(),_shift())
	inventory.end_exchange(ok)
	transact=false
	sync_role()
	refresh()
	return ok

func _inventory_changed() -> void:
	if not transact and is_instance_valid(access): refresh()

func store(cfg: ConfigFile) -> void:
	sync_role()
	cfg.set_value("fictional_equipment","state",inventory.snapshot())

func restore(cfg: ConfigFile) -> void:
	transact=true
	inventory.restore(cfg.get_value("fictional_equipment","state",{}),_loan_role(),_shift())
	transact=false

func sync_role() -> void:
	if g==null: return
	var role: int=job()
	if _last_role!=role:
		_last_role=role
		job_changed.emit(role)
	if inventory.reconcile(_loan_role(),_shift()):
		if (from_loan and not inventory.loaned.has(selected)) or not inventory.available(selected): clear_selection()
	if not transact and _last_money!=money():
		_last_money=money()
		money_changed.emit(_last_money)

func available_set() -> Array[String]:
	var ids: Array[String]=[]
	for id in Catalog.IDS:
		if inventory.available(id): ids.append(id)
	return ids

func toggle_kit() -> void:
	if not kit_ready() or available_set().is_empty(): return
	expanded=not expanded
	if not expanded: cancel_active()
	refresh()

func clear_selection() -> void:
	cancel_active()
	if is_instance_valid(weapon):
		weapon.set_active(false)
		weapon.queue_free()
		weapon=null
	selected=""
	_field_note=""
	from_loan=false

func select(id: String) -> void:
	sync_role()
	if not expanded or not kit_ready() or not inventory.available(id): return
	var borrowed: bool=inventory.loaned.has(id) and not inventory.owned.has(id)
	if id==selected:
		if not (inventory.owned.has(id) and inventory.loaned.has(id)): return
		borrowed=not from_loan
	# Второй палец не может переадресовать уже зажатую кнопку действия.
	for pointer in g.action_touches.keys():
		if g.action_touches[pointer] in [use_button,reload_button,aim_button]: g.action_touches.erase(pointer)
	clear_selection()
	selected=id
	from_loan=borrowed
	if Catalog.DATA.has(id):
		var model := WeaponScene.instantiate() as Weapon
		anchor.add_child(model)
		var source := Ammo.new()
		source.inventory=inventory
		source.service=from_loan
		if not model.configure(Catalog.DATA[id],source,_allow_action,inventory.magazine(id,from_loan)):
			model.queue_free()
			clear_selection()
			return
		weapon=model
		weapon.from_armory=from_loan
		weapon.ammo_changed.connect(_rounds.bind(id,from_loan,weapon))
		weapon.action_done.connect(_notify_action)
		weapon.set_active(true)
	refresh()

func _allow_action() -> bool:
	return expanded and kit_ready() and inventory.available(selected) and (not from_loan or (g.profession=="police" and inventory.loaned.has(selected)))

func _rounds(count: int,_remaining: int,id: String,service: bool,owner: Weapon) -> void:
	if owner!=weapon or id!=selected: return
	if inventory.set_magazine(id,service,count):
		_pending_save=0.7
	refresh()

func _note(value: String) -> void:
	_field_note=value
	g.notice=value
	if is_instance_valid(feedback): feedback.text=value

func _notify_action(hit: bool) -> void:
	_note("Фигура отреагировала." if hit else "Нет игровой фигуры в области.")
	if is_instance_valid(target) and target.health<=0:
		var completed: DummyState=target
		g.get_tree().create_timer(1.4).timeout.connect(func():
			if is_instance_valid(completed): completed.reset_arcade()
		)

func act() -> void:
	sync_role()
	if not _allow_action(): return
	if selected=="alcohol":
		if is_instance_valid(target) and target.global_position.distance_to(anchor.global_position)<1.8: test_item.use_on(target)
		else: _note("Рядом нет игровой фигуры для демо-теста.")
	elif is_instance_valid(weapon):
		_sync_pose()
		if not weapon.fire() and weapon.in_magazine==0 and Catalog.DATA.has(selected) and not Catalog.DATA[selected].is_melee():
			_note("Магазин пуст. Нужна перезарядка.")
	refresh()

func request_reload() -> void:
	if _allow_action() and is_instance_valid(weapon) and weapon.reload():
		cancel_aim()
		_note("Перезарядка…")
	refresh()

func _demo_result(result: float) -> void:
	_note("ДЕМО %.2f · случайно, не измерение."%result)

func toggle_aim() -> void:
	if not _allow_action() or not is_instance_valid(weapon): return
	touch_aim=not touch_aim
	_apply_aim()
	refresh()

func desktop_aim(pressed: bool) -> bool:
	if not pressed:
		if not mouse_aim: return false
		mouse_aim=false
		_apply_aim()
		refresh()
		return true
	if not _allow_action() or not is_instance_valid(weapon) or not Catalog.DATA.has(selected) or Catalog.DATA[selected].is_melee(): return false
	mouse_aim=true
	_apply_aim()
	refresh()
	return true

func _apply_aim() -> void:
	if not is_instance_valid(weapon): return
	if (mouse_aim or touch_aim) and _allow_action():
		if not weapon.start_aim(): cancel_aim()
	else: weapon.stop_aim()

func cancel_aim() -> void:
	mouse_aim=false
	touch_aim=false
	if is_instance_valid(weapon): weapon.stop_aim()

func cancel_active() -> void:
	cancel_aim()
	if is_instance_valid(weapon): weapon.set_active(false)

func is_aiming() -> bool:
	return is_instance_valid(weapon) and weapon.aiming and _allow_action()

func walk_scale() -> float:
	return 0.6 if is_aiming() else 1.0

func fov(base_value: float) -> float:
	return 49.0 if is_aiming() else base_value

func _sync_pose() -> void:
	if is_instance_valid(anchor): anchor.global_rotation=Vector3(0,g.yaw,0)

func tick(delta: float) -> void:
	if not is_instance_valid(anchor): return
	_sync_pose()
	if not _allow_action(): cancel_active()
	if _pending_save>=0.0 and not transact and not g.application_suspended:
		_pending_save-=delta
		if _pending_save<=0.0:
			if g.test_mode or g.preview_mode:
				_pending_save=-1.0
			elif g.save_profile(_save_failures==0)!=OK:
				# Пока хранилище недоступно, держим последнее фактическое значение в памяти.
				# Повтор через 1, 2, 4… секунд (не чаще 1 раза в 30 секунд после серии отказов).
				_save_failures=mini(_save_failures+1,6)
				_pending_save=minf(30.0,pow(2.0,float(_save_failures-1)))
	if not kit_ready() and expanded:
		if expanded: expanded=false; refresh()
	_draw_reticle()

func saved_ok() -> void:
	# Все разделы уже атомарно записаны одним ProfileStore, включая остаток в магазине.
	_pending_save=-1.0
	_save_failures=0

func _draw_reticle() -> void:
	if not is_instance_valid(reticle) or not is_instance_valid(g.camera): return
	var show: bool=_allow_action() and is_instance_valid(weapon) and not Catalog.DATA[selected].is_melee()
	var center: Vector3=anchor.to_global(Vector3(0,0,-2.5))
	reticle.visible=show and not g.camera.is_position_behind(center)
	if reticle.visible:
		reticle.position=g.ui.transform.affine_inverse()*g.camera.unproject_position(center)
		reticle.compact=is_aiming()
		reticle.queue_redraw()

func refresh() -> void:
	if not is_instance_valid(access): return
	var near: String=_where()
	if not mode.is_empty() and near!=mode:
		mode=""
		_reason=""
	exchange.visible=not mode.is_empty()
	var ready: bool=kit_ready()
	var ids: Array[String]=available_set()
	access.visible=not modal() and not near.is_empty()
	access.text="Магазин оружия" if near=="shop" else ("Выдача · ДПС" if near=="dps" else "Выдача · полиция")
	open_kit.visible=ready and not ids.is_empty()
	open_kit.text="Свернуть" if expanded else "Снаряжение"
	pane.visible=open_kit.visible and expanded
	var paged:=ids.size()>6
	if not paged: kit_page=0
	var pages:=maxi(1,ceili(float(ids.size())/5.0))
	kit_page=mini(kit_page,pages-1)
	var visible_ids:=ids.slice(kit_page*5,kit_page*5+5) if paged else ids
	kit_next.visible=pane.visible and paged
	kit_next.text="Ещё %d/%d"%[kit_page+1,pages]
	for id in item_tiles:
		var button: Button=item_tiles[id]
		button.visible=pane.visible and visible_ids.has(id)
		var active: bool=(selected==id)
		# Не создаём 24 StyleBox на каждом обычном обновлении HUD: меняется только выбор.
		if not button.has_meta(&"kit_active") or bool(button.get_meta(&"kit_active"))!=active:
			g.hud_button_style(button,"access" if active else "default")
			button.set_meta(&"kit_active",active)
	tally.visible=pane.visible
	feedback.visible=pane.visible
	feedback.text=_field_note
	var ranged: bool=is_instance_valid(weapon) and Catalog.DATA.has(selected) and not Catalog.DATA[selected].is_melee()
	tally.text=("%s · %d / %d · %s"%[CAPS[selected],weapon.in_magazine,inventory.get_ammo(Catalog.DATA[selected].ammo_caliber,from_loan),"выдано" if from_loan else "личное"]) if ranged else ("%s · %s"%[CAPS[selected],"выдано" if from_loan else "личное"] if CAPS.has(selected) else "Выберите предмет")
	use_button.visible=pane.visible and not selected.is_empty()
	use_button.text="Демо-тест" if selected=="alcohol" else ("Удар" if not ranged else "Выстрел")
	aim_button.visible=use_button.visible and ranged
	aim_button.disabled=not ranged or weapon.is_reloading()
	aim_button.text="Снять прицел" if is_aiming() else "Прицел"
	reload_button.visible=use_button.visible and ranged
	reload_button.disabled=not ranged or weapon.is_reloading() or weapon.reserve()==0 or weapon.in_magazine>=Catalog.DATA[selected].mag_size
	if is_instance_valid(weapon): weapon.set_active(_allow_action())
	if modal(): _refresh_exchange()
	layout()
	_draw_reticle()

func _refresh_exchange() -> void:
	var shop: bool=mode=="shop"
	var wants: int=Catalog.Job.DPS if mode=="dps" else Catalog.Job.POLICE
	var visible_ids: Array=Catalog.SHOP_PAGES[shop_page] if shop else Catalog.issued(wants)
	heading.text=("МАГАЗИН ОРУЖИЯ · %d игровых AZN"%money()) if shop else "ВЫДАЧА · "+Catalog.job_name(wants)
	message.text=_reason if not _reason.is_empty() else (("Оружие и патроны продаются за игровые AZN." if money() > 0 else "Баланс 0 AZN. Доход начисляется за задания и смены.") if shop else "Выдача на службе. Комплект остаётся между сменами. "+_reason_for(String(visible_ids[0])))
	for id in rows:
		var r: Dictionary=rows[id]
		r.root.visible=id in visible_ids
		if not r.root.visible: continue
		r.name.text=Catalog.STOCK[id].name if Catalog.STOCK.has(id) else Catalog.name_for(id)
		var why: String=_reason_for(id)
		var paid: bool=shop and inventory.owned.has(id)
		r.action.text=("Куплено" if paid else "Купить · %d"%int(Catalog.STOCK[id].price)) if shop else "Взять"
		r.action.disabled=not why.is_empty()
		r.action.tooltip_text=why

func layout() -> void:
	if not is_instance_valid(access): return
	var s: Vector2=g.overlay.size
	g.place_control(access,Rect2(16,322,215,46))
	var x: float=300.0
	g.place_control(open_kit,Rect2(s.x-164,74,148,48))
	var tray_x: float=s.x-569.0
	g.place_control(pane,Rect2(tray_x-5,148,562,88))
	g.place_control(tally,Rect2(tray_x+5,151,250,26))
	g.place_control(feedback,Rect2(tray_x+258,151,285,26))
	var i:=0
	for id in Catalog.IDS:
		if item_tiles[id].visible:
			g.place_control(item_tiles[id],Rect2(tray_x+i*91.0,180,88,49))
			i+=1
	if kit_next.visible: g.place_control(kit_next,Rect2(tray_x+5.0*91.0,180,88,49))
	# После перевода «Перезарядить» длиннее старой подписи. Godot не ужимает Button
	# ниже размера шрифта: следующие кнопки раскладываем по действительной ширине.
	var left: float=x+18.0+maxf(s.x-1280.0,0.0)*0.5
	for control in [use_button,reload_button,aim_button]:
		var width: float=maxf(147.0,control.get_combined_minimum_size().x)
		g.place_control(control,Rect2(left,s.y-66,width,48))
		left+=width+12.0
	var w: float=minf(640.0,s.x-90.0)
	var local_x: float=(s.x-w)*0.5
	var local_y: float=maxf(95.0,(s.y-505.0)*0.5)
	g.place_control(exchange,Rect2(local_x,local_y,w,505))
	g.place_control(heading,Rect2(24,14,w-48,34))
	g.place_control(message,Rect2(24,51,w-48,43))
	if mode=="shop":
		for page in range(shop_tabs.size()):
			var tab:=shop_tabs[page]
			g.place_control(tab,Rect2(24+page*151,95,143,39))
			tab.disabled=page==shop_page
			if not tab.has_meta(&"store_active") or tab.get_meta(&"store_active")!=tab.disabled:
				tab.set_meta(&"store_active",tab.disabled)
				g.hud_button_style(tab,"access" if tab.disabled else "default")
	g.place_control(rows_box,Rect2(24,145 if mode=="shop" else 98,w-48,280 if mode=="shop" else 345))
	g.place_control(back,Rect2(w-162,448,134,43))
