extends "res://tools/equipment_integrated_blackbox.gd"
## Пустая игровая улица: нет цели, городская экономика и уже предложенный выезд не меняются.
func run() -> void:
	if FileAccess.file_exists(Profiles.PRIMARY) or not await open_scene(): quit(2); return
	at(g.STATION_POINT)
	if not visible_tap(g.workplace_button) or not visible_tap(g.shift_board_button): finish(); return
	var api=root.get_node_or_null("Inventory")
	if api==null: check(false,"публичный инвентарь"); finish(); return
	check(api.add_weapon(Catalog.DATA.pistol) and api.add_ammo(&"9mm",8)==8,"только игровые средства QA")
	g.clock=45.0
	at(g.roads.nodes[0]+Vector3(9.0,.12,0))
	var allowed=get_nodes_in_group(&"stage1_fictional_targets")
	check(allowed.size()==1 and allowed[0]==kit.target and not g.private_market.seller.is_in_group(&"stage1_fictional_targets"),"только отдельная учебная фигура обозначена игровой целью; обычный продавец не помечен")
	check(g.officer.global_position.distance_to(kit.target.global_position)>14.0,"действие в пустой области обыкновенной улицы, далеко от учебной фигуры")
	check(g.offer_dispatch(g.DispatchMission.LOST_CARGO),"обычный диспетчер создал доступный выезд")
	var offer: int=g.dispatch.serial
	var phase: String=g.dispatch.phase
	var cash: int=g.career.balance
	var ledger: Array=g.career.wallet_history.duplicate(true)
	var market: Array=g.employment.private_garage.ids()
	var market_taken: bool=g.employment.private_garage.used_market_taken
	var radio: Array=g.service_radio.saved().duplicate(true)
	var original: int=kit.target.health
	g.update_hud()
	if not visible_tap(kit.open_kit) or not visible_tap(kit.item_tiles.pistol): finish(); return
	var responses: Array[bool]=[]
	kit.weapon.action_done.connect(func(hit: bool): responses.append(hit))
	if not visible_tap(kit.reload_button): finish(); return
	await create_timer(1.4,true,true).timeout
	g.update_hud()
	var rounds: int=kit.weapon.in_magazine
	if not visible_tap(kit.use_button): finish(); return
	check(responses==[false] and kit.weapon.in_magazine==rounds-1 and kit.target.health==original,"реальная кнопка выполнила одно игровое действие в пустой области и ничего не задела")
	check(g.dispatch.phase==phase and g.dispatch.serial==offer and g.service_radio.saved()==radio,"предложение диспетчера и журнал рации не затронуты")
	check(g.career.balance==cash and g.career.wallet_history==ledger and g.employment.private_garage.ids()==market and g.employment.private_garage.used_market_taken==market_taken,"кошелёк, чеки, владелец и рынок не затронуты")
	report_section("ORDINARY_EMPTY_STREET")
	finish()
