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
var stock: Dictionary={}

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
	back.pressed.connect(g.close_professions)
	add_child(back)
	actions.append(back)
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
	hide()

func layout(bounds: Vector2) -> void:
	size=bounds
	refresh()
	queue_redraw()

func present(as_shop: bool) -> void:
	shop=as_shop
	show()
	refresh()
	queue_redraw()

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
				g.place_control(b,Rect2(x+20,top+245+n*95,w-40,79))
				n+=1
		return
	header.text="РАБОТА"
	if role=="none":
		statement.text="Статус: без работы\nПолицейский участок · таксопарк «Янтарь»\nГородская больница · пожарное депо № 2\nУстраивайтесь лично у стойки нужной базы."
		sub.text="Пешком и на личном транспорте город открыт. Транспорт продаётся в мастерской «Маяк»."
	else:
		statement.text="%s  ·  %s\n%s\nБаланс: %d AZN"%[NAMES[role],CityEmployment.PLACES[role],g.employment.equipment_text(g,role),g.career.balance]
		var back_to_base: String=g.employment.reason(g)
		sub.text=back_to_base if not back_to_base.is_empty() else "Для увольнения воспользуйтесь стойкой на своей базе."
	if not g.employment.history.is_empty():
		var last: Dictionary=g.employment.history.back()
		sub.text+="\nПоследняя запись: %s · %s"%[{"hired":"Трудоустройство","resigned":"Увольнение","legacy":"Перенос профиля"}[last.action],NAMES[last.role]]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0d1826"))
	var w:=minf(1100.0,size.x-90.0)
	var x:=(size.x-w)*0.5
	var top:=(size.y-600.0)*0.5
	for step in range(0,19):
		var offset:=float(step)*80.0
		draw_line(Vector2(offset,0),Vector2(offset+330,size.y),Color("#17273b"),1)
	draw_rect(Rect2(x,top+126,w,324),Color("#192a40"))
	draw_rect(Rect2(x,top+126,5,324),Color("#70daca"))
