extends "res://tools/equipment_integrated_blackbox.gd"
## Все шесть иконок, открытый/обычный прицел и настоящие касания по двум состояниям кнопки.
func run() -> void:
	if FileAccess.file_exists(Profiles.PRIMARY) or not await open_scene(): quit(2); return
	at(g.STATION_POINT)
	if not visible_tap(g.workplace_button) or not visible_tap(g.shift_board_button): finish(); return
	if not await open_desk(g.STATION_POINT,"police"): finish(); return
	if not visible_tap(kit.rows.alcohol.action) or not visible_tap(kit.back): finish(); return
	var api=root.get_node("Inventory")
	for id in ["baton","knife","pistol","rifle","smg"]:
		check(api.add_weapon(Catalog.DATA[id]),"награда профильного теста: "+id)
	check(api.add_ammo(&"9mm",8)==8,"фикстура поддерживает доступную кнопку пополнения")
	if not to_kit("pistol"): check(false,"нет выбранного игрового предмета"); finish(); return
	var counts: Array[int]=[]
	var min_gap:=INF
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2340,1080),Vector2(2048,1536)]:
		for inset in [Vector2.ZERO,Vector2(48,12)]:
			var area:=Rect2(inset,pixels-inset*2)
			g.fit_interface(area)
			g.update_hud()
			for precise in [false,true]:
				if bool(kit.is_aiming())!=precise:
					if not visible_tap(kit.aim_button): finish(); return
				await wait_frames(2)
				var aim: Button=kit.aim_button
				var reload_b: Button=kit.reload_button
				check(kit.is_aiming()==precise and (aim.text.contains("Снять") if precise else not aim.text.contains("Снять")),"штатное касание верно изменяет режим и надпись")
				var gap: float=aim.get_global_rect().position.x-reload_b.get_global_rect().end.x
				min_gap=minf(min_gap,gap)
				check(gap>=5.0,"между «Перезарядить» и актуальным названием прицела есть запас: "+str(gap))
				var controls: Array[Button]=[kit.open_kit,kit.aim_button,kit.reload_button,kit.use_button]
				var all_icons:=0
				for item in kit.item_tiles.values():
					if item.is_visible_in_tree():
						controls.append(item)
						all_icons+=1
				check(all_icons==6,"все шесть предметов проверяются одновременно")
				for b in controls:
					var rect:=b.get_global_rect()
					check(area.encloses(g.ui.transform*rect) and g.hit_button(rect.get_center())==b,"помещается и нажимается "+b.name)
					for other in controls:
						if other!=b: check(not rect.intersects(other.get_global_rect()),"раздельные области "+b.name+" и "+other.name)
				for other in [g.sprint_button,g.enter_button,g.dispatch_request_button,g.foot_tools_button,g.equipment_tray.use_button]:
					if not other.is_visible_in_tree(): continue
					for b in controls:
						check(not b.get_global_rect().intersects(other.get_global_rect()),"не задет штатный "+other.name+" кнопкой "+b.name)
				counts.append(all_icons)
	check(counts.size()==16,"восемь раскладок × два состояния надписи")
	print("EQUIPMENT_ACTIVE_LAYOUT poses=",counts.size()," all_icons=6 min_gap=",min_gap," physical_android=false")
	for model in ["pistol_ember","pistol_slate","rifle_gale","rifle_guard"]:
		check(api.add_weapon(Catalog.DATA[model]),"фикстура расширенного комплекта "+model)
	g.update_hud()
	if not await paged_geometry(): finish(); return
	finish()

func paged_geometry() -> bool:
	var layouts:=0
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2340,1080),Vector2(2048,1536)]:
		for inset in [Vector2.ZERO,Vector2(48,12)]:
			var area:=Rect2(inset,pixels-inset*2)
			g.fit_interface(area)
			g.update_hud()
			var visited: Dictionary={}
			if kit.kit_page!=0 and not visible_tap(kit.kit_next): return false
			for page in 2:
				var chosen: String="pistol" if page==0 else "pistol_ember"
				check(kit.kit_page==page and kit.kit_next.visible,"другая страница комплекта доступна")
				if not visible_tap(kit.item_tiles[chosen]): return false
				await wait_frames(2)
				var controls: Array[Button]=[kit.open_kit,kit.kit_next,kit.aim_button,kit.reload_button,kit.use_button]
				var on_page:=0
				for id in kit.item_tiles:
					if not kit.item_tiles[id].is_visible_in_tree(): continue
					check(not visited.has(id),"у каждой модели ровно одно место "+id)
					visited[id]=true
					on_page+=1
					controls.append(kit.item_tiles[id])
				check(on_page==5 and kit.selected==chosen,"пять видимых моделей и касание выбрало нужный ID")
				for x in controls:
					var field:=x.get_global_rect()
					check(area.encloses(g.ui.transform*field) and g.hit_button(field.get_center())==x,"кнопка с листанием не обрезана "+x.name)
					for y in controls:
						if y!=x: check(not field.intersects(y.get_global_rect()),"кнопки разных моделей и листания не накладываются")
				layouts+=1
				if not visible_tap(kit.kit_next): return false
				check(kit.selected.is_empty(),"листали без автоматического выбора или применения")
			check(visited.size()==10,"десять доступных предметов на двух страницах")
	check(layouts==16,"восемь размеров × две страницы")
	print("EQUIPMENT_PAGED_LAYOUT poses=",layouts," distinct=10 physical_android=false")
	return errors.is_empty()
