extends Control
# Status-only work ledger, or the cash desk backed by a world terminal.
const CityEmployment=preload("res://scripts/city_employment.gd")
const ORDER := CityEmployment.ROLES
const NAMES := CityEmployment.NAMES
var g
var shop:=false
var actions: Array[Button]=[]
var header: Label
var top_line: Label
var statement: Label
var sub: Label
var back: Button
var used_next: Button
var used_stage: String=""
var stock: Dictionary={}
var garage_open:=false
var catalog:=false
var garage_selected:=""
var garage_page:=0
var garage_pending:=""
var garage_pending_id:=""
var garage_controls: Dictionary={}
var garage_rows: Array[Button]=[]
var garage_targets: Dictionary={}
var garage_buttons: Array[Button]=[]
var garage_title: Label
var garage_details: Label
var garage_footer: Label
const PAGE_SIZE:=5

func label_for(text_value: String,px: int,c: Color) -> Label:
	var l:=Label.new()
	l.text=text_value
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",c)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func setup(game) -> void:
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(self)
	top_line=label_for("ЯНТАРЬ   /   ГОРОДСКИЕ СЛУЖБЫ",18,Color("#7ed9d2"))
	header=label_for("РАБОТА",41,Color("#f5f8fe"))
	statement=label_for("",24,Color("#e0eaff"))
	sub=label_for("",18,Color("#bed0e0"))
	back=Button.new()
	back.text="Назад"
	back.focus_mode=Control.FOCUS_NONE
	g.hud_button_style(back,"default")
	back.pressed.connect(leave_view)
	add_child(back)
	actions.append(back)
	used_next=Button.new()
	used_next.name="UsedCarNext"
	used_next.focus_mode=Control.FOCUS_NONE
	used_next.add_theme_font_size_override("font_size",22)
	g.hud_button_style(used_next,"access")
	used_next.pressed.connect(used_action)
	add_child(used_next)
	used_next.hide()
	for id in CityEmployment.GOODS:
		var key: String=id
		var b:=Button.new()
		b.name="Goods_"+key
		b.focus_mode=Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size",20)
		b.pressed.connect(func():g.employment.purchase(g,key))
		g.hud_button_style(b,"access")
		add_child(b)
		stock[key]=b
		actions.append(b)
	garage_title=label_for("",25,Color("#f5f8fe"))
	garage_details=label_for("",20,Color("#b7d8e8"))
	garage_footer=label_for("",18,Color("#f0d39a"))
	for id in ["open","owned","catalog","prev","next","buy","pick","deliver","sell","brakes","tyres","power","cancel","confirm"]:
		var key: String=id
		garage_controls[key]=garage_button("Private_"+key,func(): garage_action(key))
	for i in range(PAGE_SIZE):
		var pos:=i
		garage_rows.append(garage_button("Private_Row"+str(pos),func(): garage_action("row"+str(pos))))
	hide()

func layout(bounds: Vector2) -> void:
	size=bounds
	refresh()
	queue_redraw()

func present(as_shop: bool) -> void:
	shop=as_shop
	used_stage=""
	garage_open=false
	garage_pending=""
	garage_pending_id=""
	show()
	refresh()
	queue_redraw()

func present_used() -> void:
	shop=false
	garage_open=false
	used_stage="receipt" if g.employment.private_garage.used_market_taken else "inspect"
	show()
	refresh()
	queue_redraw()

func used_action() -> void:
	var market=g.private_market
	if not visible or used_stage.is_empty() or not market.personally_available(): return
	match used_stage:
		"inspect":
			used_stage="offer"
		"offer":
			if market.quote_reason(market.OFFER).is_empty(): used_stage="confirm"
		"confirm":
			if g.employment.private_garage.apply(g,g.employment,"buy_used",market.OFFER,true):
				used_stage="receipt"
			else:
				# Retain the inspection, but any failed quote requires explicit preparation and confirmation again.
				used_stage="offer"
	refresh()
	g.update_hud()

func refresh_used(x: float,w: float,top: float) -> void:
	var market=g.private_market
	var garage=g.employment.private_garage
	var model: Dictionary=garage.MODELS[market.MODEL]
	header.text="ЧАСТНОЕ ОБЪЯВЛЕНИЕ"
	used_next.visible=used_stage!="receipt"
	var why: String=market.quote_reason(market.OFFER,used_stage=="confirm")
	sub.text=g.notice if why.is_empty() else why
	match used_stage:
		"inspect":
			statement.text="Владелец предлагает личный автомобиль.\nОсмотр ничего не списывает. Цена: %d игровых AZN."%market.PRICE
			used_next.text="Осмотреть автомобиль"
		"offer","confirm":
			statement.text="%s · %s\nНа ходу. Штатная комплектация. Топливо: %.0f л.\nЦена: %d AZN · Баланс: %d AZN"%[model.name,model.kind,market.FUEL,market.PRICE,g.career.balance]
			used_next.text="Продолжить к подтверждению" if used_stage=="offer" else "Купить за %d AZN"%market.PRICE
			if used_stage=="confirm" and why.is_empty():
				sub.text="Списание только после подтверждения. Машина останется у рынка."
		"receipt":
			var receipt: Dictionary=garage.used_receipt
			if receipt.is_empty():
				statement.text="Объявление закрыто. Повторной оплаты нет."
			else:
				statement.text="Чек частной покупки · %s\nОплачено: %d игровых AZN · Топливо при покупке: %.0f л.\n%s"%[garage.MODELS[receipt.model].name,receipt.price,receipt.fuel,
					"Автомобиль в личном гараже." if garage.owns_id(receipt.id) else "Автомобиль больше не в гараже."]
			sub.text=""
	used_next.disabled=not why.is_empty() and used_stage!="inspect"
	g.place_control(used_next,Rect2(x+20,top+363,w-40,58))

func refresh() -> void:
	if not is_instance_valid(header): return
	var w:=minf(1100.0,size.x-90.0)
	var x:=(size.x-w)*0.5
	var top:=(size.y-600.0)*0.5
	g.place_control(top_line,Rect2(x,top,w,40))
	g.place_control(header,Rect2(x,top+43,w,59))
	g.place_control(back,Rect2(x+w-130,top+42,130,52))
	g.place_control(statement,Rect2(x+20,top+151,w-40,170))
	g.place_control(sub,Rect2(x+20,top+491,w-40,92))
	for b in stock.values(): b.hide()
	for b in garage_buttons: b.hide()
	for l in [garage_title,garage_details,garage_footer]: l.hide()
	used_next.hide()
	if not used_stage.is_empty():
		refresh_used(x,w,top)
		return
	if shop and garage_open:
		refresh_garage(w,x,top)
		return
	var role: String=g.profession
	if shop:
		header.text="МАСТЕРСКАЯ / СНАРЯЖЕНИЕ"
		statement.text="Кошелёк: %d AZN\nОплачивается только игровыми деньгами."%g.career.balance
		sub.text=g.notice
		var n:=0
		for key in stock:
			var b: Button=stock[key]
			var row: Dictionary=CityEmployment.GOODS[key]
			b.visible=g.employment.offered(g,key)
			b.disabled=(g.employment.own_car if key=="personal" else g.employment.upgrades.get(key,false)) or g.career.balance<int(row.price)
			b.text="%s  ·  %d AZN\n%s"%[row.name,row.price,row.effect]
			if b.visible:
				g.place_control(b,Rect2(x+20,top+245+n*82,w-40,70))
				n+=1
		if g.employment.at(g,"shop"):
			var open: Button=garage_controls.open
			open.text="Личный гараж и каталог  ·  %d машин"%g.employment.private_garage.ids().size()
			open.visible=true
			g.place_control(open,Rect2(x+20,top+245+n*82,w-40,70))
		return
	header.text="РАБОТА"
	if role=="none":
		statement.text="Статус: без работы\nПолицейский участок · таксопарк «Янтарь»\nГородская больница · пожарное депо № 2\nУстраивайтесь лично у стойки нужной базы."
		sub.text="Город открыт пешком и на личной машине. Объявления у рынка, каталог в мастерской «Маяк»."
	else:
		statement.text="%s  ·  %s\n%s\nБаланс: %d AZN"%[NAMES[role],CityEmployment.PLACES[role],g.employment.equipment_text(g,role),g.career.balance]
		var back_to_base: String=g.employment.reason(g)
		sub.text=back_to_base if not back_to_base.is_empty() else "Для увольнения воспользуйтесь стойкой на своей базе."
	if not g.employment.history.is_empty():
		var last: Dictionary=g.employment.history.back()
		sub.text+="\nПоследняя запись: %s · %s"%[{"hired":"Трудоустройство","resigned":"Увольнение","legacy":"Перенос профиля"}[last.action],NAMES[last.role]]

func garage_button(node_name: String,action: Callable) -> Button:
	var b:=Button.new()
	b.name=node_name
	b.focus_mode=Control.FOCUS_NONE
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	g.hud_button_style(b,"access")
	b.add_theme_font_size_override("font_size",19)
	b.pressed.connect(action)
	add_child(b)
	b.hide()
	garage_buttons.append(b)
	return b

func input_actions() -> Array[Button]:
	if used_stage=="receipt": return [back]
	if not used_stage.is_empty(): return [back,used_next]
	return actions+garage_buttons if shop else actions

func leave_view() -> void:
	if shop and garage_open:
		garage_open=false
		garage_pending=""
		garage_pending_id=""
		refresh()
		queue_redraw()
	else: g.close_professions()

func garage_list() -> Array:
	return g.employment.private_garage.MODELS.keys() if catalog else g.employment.private_garage.ids()

func garage_action(key: String) -> void:
	if not visible or not shop or not g.employment.can_shop(g) or not g.employment.at(g,"shop") or g.fuel_stops.foot_recovery: return
	var garage=g.employment.private_garage
	if key=="open":
		garage_open=true
		catalog=garage.ids().is_empty()
		garage_page=0
		garage_selected=""
	elif not garage_open:
		return
	elif key in ["owned","catalog"]:
		catalog=key=="catalog"
		garage_page=0
		garage_selected=""
	elif key in ["prev","next"]:
		garage_page+=1 if key=="next" else -1
		garage_selected=""
	elif key.begins_with("row"):
		var row:=int(key.trim_prefix("row"))
		if not garage_targets.has(row): return
		garage_selected=garage_targets[row]
	elif key=="cancel":
		pass
	elif key=="confirm":
		if garage_pending.is_empty() or garage_pending_id!=garage_selected: return
		var action:=garage_pending
		var item:=garage_pending_id
		garage_pending=""
		garage_pending_id=""
		if garage.apply(g,g.employment,action,item,true) and action=="buy":
			catalog=false
			garage_selected=String(garage.ids().back())
			garage_page=floori(float(garage.ids().size()-1)/PAGE_SIZE)
		refresh()
		g.update_hud()
		return
	elif key=="pick":
		garage.apply(g,g.employment,"select",garage_selected)
		refresh()
		g.update_hud()
		return
	elif key in ["buy","deliver","sell","brakes","tyres","power"]:
		if (catalog and key!="buy") or (not catalog and key=="buy"): return
		if not garage.reason(g,g.employment,key,garage_selected).is_empty(): return
		garage_pending=key
		garage_pending_id=garage_selected
		refresh()
		return
	else: return
	garage_pending=""
	garage_pending_id=""
	refresh()
	queue_redraw()

func place_garage(key: String,caption: String,rect: Rect2,disabled:=false) -> void:
	var b: Button=garage_controls[key]
	b.text=caption
	b.disabled=disabled
	b.show()
	g.place_control(b,rect)

func refresh_garage(w: float,x: float,top: float) -> void:
	var garage=g.employment.private_garage
	header.text="ЛИЧНЫЙ ГАРАЖ «МАЯК»"
	statement.text=""
	sub.text=""
	var entries:=garage_list()
	var pages:=maxi(1,ceili(float(entries.size())/PAGE_SIZE))
	garage_page=clampi(garage_page,0,pages-1)
	var page_start:=garage_page*PAGE_SIZE
	if not entries.has(garage_selected):
		garage_selected=String(entries[page_start]) if entries.size()>page_start else ""
	var left:=floorf((w-65.0)*.42)
	var gx:=x+20.0+left+24.0
	var right:=x+w-18.0-gx
	place_garage("owned","Мои машины (%d)"%garage.ids().size(),Rect2(x+20,top+119,left*.50-5,48),not catalog)
	place_garage("catalog","Каталог",Rect2(x+20+left*.50,top+119,left*.50,48),catalog)
	garage_targets.clear()
	for i in range(PAGE_SIZE):
		if page_start+i>=entries.size(): break
		var id:=String(entries[page_start+i])
		garage_targets[i]=id
		var b:=garage_rows[i]
		var item: Dictionary=garage.MODELS[id] if catalog else garage.model(id)
		b.text=("%s%s   ·   %s"%["› " if garage_selected==id else "",item.name,("%d AZN"%int(item.price) if catalog else garage.licence(id))])+("   ✓" if not catalog and garage.active==id else "")
		b.show()
		b.disabled=false
		g.place_control(b,Rect2(x+20,top+179+i*59,left,51))
	if pages>1:
		place_garage("prev","‹  %d / %d"%[garage_page+1,pages],Rect2(x+20,top+484,left*.5-5,48),garage_page==0)
		place_garage("next","Далее  ›",Rect2(x+20+left*.5,top+484,left*.5,48),garage_page+1>=pages)
	for l in [garage_title,garage_details,garage_footer]: l.show()
	g.place_control(garage_title,Rect2(gx,top+129,right,48))
	g.place_control(garage_details,Rect2(gx,top+177,right,151))
	g.place_control(garage_footer,Rect2(x+19,top+544,w-38,52))
	garage_footer.text=g.notice
	if garage_selected.is_empty():
		garage_title.text="В гараже пока нет машин"
		garage_details.text="Баланс: %d AZN
Выберите модель в каталоге.
Покупки оплачиваются только игровыми деньгами."%g.career.balance
		return
	var row: Dictionary=garage.MODELS[garage_selected] if catalog else garage.model(garage_selected)
	var stats: Dictionary=garage.stats(garage_selected) if not catalog else row
	garage_title.text="%s  /  %s"%[row.name,row.kind]
	var base: float=float(row.wear)
	garage_details.text="Баланс %d AZN  ·  Скорость до %d км/ч
Разгон %.1f  ·  Тормоза %.1f  ·  Руль %.1f
Расход %.1f л/км · игровой масштаб"%[g.career.balance,roundi(float(stats.speed)*3.6),float(stats.accel),float(stats.brake),float(stats.steer),base*3.0]
	if catalog:
		garage_details.text+="
Цена: %d AZN · хранение без обязательной продажи"%int(row.price)
		if garage_pending.is_empty():
			place_garage("buy","Купить %s"%row.name,Rect2(gx,top+334,right,52),not garage.reason(g,g.employment,"buy",garage_selected).is_empty())
	else:
		garage_details.text+="
Топливо %.1f л  ·  %s"%[g.fuel_stops.level(garage_selected),"в городе" if garage.active==garage_selected else "в гараже"]
		garage_details.text+="
"+garage.part_description(garage_selected)
		if garage_pending.is_empty():
			var half: float=right*.5
			place_garage("pick","Вывести в город",Rect2(gx,top+332,half-4,48),not garage.reason(g,g.employment,"select",garage_selected).is_empty())
			place_garage("deliver","На выдачу у Маяка",Rect2(gx+half+4,top+332,half-4,48),not garage.reason(g,g.employment,"deliver",garage_selected).is_empty())
			var i:=0
			for part in garage.PARTS:
				var label: String=garage.PARTS[part].name
				var width:=right/3.0
				place_garage(part,"%s · %d"%[label,int(garage.PARTS[part].price)],Rect2(gx+width*i,top+386,width-5,45),not garage.reason(g,g.employment,part,garage_selected).is_empty())
				i+=1
			place_garage("sell","Продать · +%d AZN"%int(row.sale),Rect2(gx,top+442,right,48))
	if not garage_pending.is_empty():
		var half: float=right*.5
		place_garage("cancel","Не менять",Rect2(gx,top+422,half-4,51))
		place_garage("confirm",garage.purchase_text(g,garage_pending,garage_pending_id),Rect2(gx,top+355,right,54),not garage.reason(g,g.employment,garage_pending,garage_pending_id).is_empty())
		garage_footer.text="Проверьте автомобиль и цену. Операция сохранится только целиком."


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0d1826"))
	var w:=minf(1100.0,size.x-90.0)
	var x:=(size.x-w)*0.5
	var top:=(size.y-600.0)*0.5
	for step in range(0,19):
		var offset:=float(step)*80.0
		draw_line(Vector2(offset,0),Vector2(offset+330,size.y),Color("#17273b"),1)
	var panel_height:=418.0 if garage_open else 324.0
	draw_rect(Rect2(x,top+126,w,panel_height),Color("#192a40"))
	draw_rect(Rect2(x,top+126,5,panel_height),Color("#70daca"))
