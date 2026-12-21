extends "res://tools/equipment_integrated_blackbox.gd"
## Город, касания, транзакции. Только временный профиль QA.
const ITEMS := ["pistol","rifle","smg","pistol_ember","pistol_slate","rifle_gale","rifle_guard"]
const STARTING_CASH := 900

func run() -> void:
	var restart := "restart" in OS.get_cmdline_user_args()
	if FileAccess.file_exists(Profiles.PRIMARY)!=restart: quit(2); return
	if not await open_scene(): finish(); return
	check(not g.test_mode and not g.route_qa and not g.preview_mode,"штатная сцена без специального режима")
	var location: Vector3=kit.storefront.ACCESS_POINT
	check(kit.storefront.sign.text=="МАГАЗИН ОРУЖИЯ" and kit.storefront.facade.get_child_count()>=12,"настоящая витрина и русская вывеска")
	check(g.overlay.weapon_store_pos.is_equal_approx(Vector2(location.x,location.z)) and g.overlay.map_rect.has_point(g.overlay.map_point(g.overlay.weapon_store_pos)),"постоянный видимый маркер отдельного магазина")
	check(location.distance_to(g.employment.SHOP)>55.0 and location.distance_to(g.STATION_POINT)>18.0 and g.walkable(location),"отдельный проходимый подход")
	var spent:=0
	for id in ITEMS+["blue","orange"]: spent+=int(Catalog.STOCK[id].price)
	if restart:
		check(g.career.balance==STARTING_CASH-spent and g.career.wallet_history.size()==9,"после перезапуска весь чек совпадает")
		check(inv.get_ammo(&"9mm")==8 and inv.get_ammo(&"5.45")==8,"оба запаса восстановлены раздельно")
		at(location)
		if not visible_tap(kit.open_kit): finish(); return
		var seen: Dictionary={}
		for page in 2:
			var displayed:=0
			for id in ITEMS:
				var b: Button=kit.item_tiles[id]
				if not b.visible: continue
				displayed+=1
				check(not seen.has(id),"нет двойного показа "+id)
				seen[id]=true
				if not visible_tap(b): finish(); return
				check(kit.selected==id and kit.weapon._data.weapon_id==StringName(id),"реальная модель выбрана по уникальному ID "+id)
			check(displayed<=5 and kit.pane.get_global_rect().encloses(kit.kit_next.get_global_rect()),"кнопки помещаются в пределах комплекта")
			if page==0 and not visible_tap(kit.kit_next): finish(); return
		check(seen.size()==7,"можно выбрать все 7 моделей после нового процесса")
		finish()
		return
	check(g.profession=="none" and g.career.balance==0 and inv.owned.is_empty(),"на старте пусто, никакой раздачи")
	at(g.employment.SHOP)
	check(kit._where().is_empty(),"старый автомобильный рынок не является магазином оружия")
	at(location+Vector3(-3.6,0,0))
	check(not kit.access.visible,"вход не открывается издалека")
	var start: Vector3=g.officer.position
	g.yaw=0.0
	for i in 10: g.move_officer(Vector2.RIGHT,0.035,false)
	g.update_hud()
	check(g.officer.position.distance_to(start)>0.9 and kit.access.visible and kit.access.text=="Магазин оружия","к витрине можно дойти")
	if not visible_tap(kit.access): finish(); return
	await wait_frames()
	check(kit.heading.text.begins_with("МАГАЗИН ОРУЖИЯ") and kit.message.text.contains("Баланс 0") and kit.rows.pistol.action.disabled,"нулевой баланс не скрывает каталог")
	click_disabled(kit.rows.pistol.action)
	check(g.career.balance==0 and inv.owned.is_empty(),"без денег нельзя получить предмет")
	if not visible_tap(kit.back): finish(); return
	check(not kit.modal() and g.career.wallet_history.is_empty(),"уход без операции")
	g.career.balance=STARTING_CASH
	if not visible_tap(kit.access): finish(); return
	await wait_frames()
	var icons: Dictionary={}
	var models: Dictionary={}
	for page in 2:
		if page==1:
			if not visible_tap(kit.shop_tabs[1]): finish(); return
			await wait_frames()
		for id in Catalog.SHOP_PAGES[page]:
			var row: Dictionary=kit.rows[id]
			check(row.root.is_visible_in_tree() and row.action.text.contains(str(Catalog.STOCK[id].price)),"цена и строка доступны "+id)
			if Catalog.DATA.has(id):
				icons[Catalog.DATA[id].icon.resource_path]=true
				models[Catalog.DATA[id].model_scene.resource_path]=true
			var balance: int=g.career.balance
			if id=="blue":
				var p: Vector2=center(row.action)
				native_touch(p,61,true)
				native_touch(p,62,true)
				native_touch(p,61,false)
				native_touch(p,62,false)
			elif not visible_tap(row.action): finish(); return
			check(g.career.balance==balance-int(Catalog.STOCK[id].price),"ровно одно списание "+id)
	check(icons.size()==7 and models.size()==7,"все модели имеют разные иконки и сцены")
	check(g.career.balance==STARTING_CASH-spent and inv.get_ammo(&"9mm")==8 and inv.get_ammo(&"5.45")==8,"покупки и запасы точны")
	if not visible_tap(kit.back): finish(); return
	finish()
