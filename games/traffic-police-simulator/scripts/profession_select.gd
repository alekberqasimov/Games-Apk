extends Control
# One flat 2x2 menu, in the game's existing Android safe-area coordinate space.
const ORDER := ["police","taxi","medical","fire"]
const NAMES := {"police":"Полиция","taxi":"Такси","medical":"Скорая помощь","fire":"Пожарная служба"}
const ACCENTS := {"police":Color("#87baff"),"taxi":Color("#ffd177"),"medical":Color("#80f1e5"),"fire":Color("#ff9a76")}
const DESCRIPTIONS := {
	"police":"Патрулируйте город, оформляйте\nнарушения и отвечайте на вызовы.",
	"taxi":"Возите пассажиров. Новые поездки\nпоявляются без лимита.",
	"medical":"Отвечайте на вызовы и доставляйте\nпациентов в городскую больницу.",
	"fire":"Выезжайте по тревоге и устраняйте\nзадымление, затем берите новый вызов."
}
class RoleIcon extends Control:
	var id: String
	var color: Color
	func _draw() -> void:
		var p:=Vector2(27,27)
		draw_circle(p,23,color.darkened(0.54))
		match id:
			"police":
				var path:=PackedVector2Array([Vector2(15,18),Vector2(27,13),Vector2(39,18),Vector2(37,33),Vector2(27,41),Vector2(17,33),Vector2(15,18)])
				draw_polyline(path,color,2.4,true)
				draw_circle(p,3.2,color)
			"taxi":
				for x in range(3):
					for y in range(3):
						if (x+y)%2==0: draw_rect(Rect2(15+x*8,15+y*8,8,8),color)
			"medical":
				draw_rect(Rect2(23,13,8,28),color)
				draw_rect(Rect2(13,23,28,8),color)
			"fire":
				draw_polyline(PackedVector2Array([Vector2(27,13),Vector2(36,25),Vector2(39,32),Vector2(32,40),Vector2(21,40),Vector2(15,32),Vector2(23,25),Vector2(27,13)]),color,2.5,true)
				draw_circle(Vector2(28,32),4,color)

var cabinet: Dictionary={}
var captions: Dictionary={}
var actions: Array[Button]=[]
var back: Button
var header: Label
var subheader: Label
var footer: Label
var current: Label
var rects: Dictionary={}
var g
var first_entry:=false

func caption(t: String,px: int,c: Color,parent: Control) -> Label:
	var l:=Label.new()
	l.text=t
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",c)
	parent.add_child(l)
	return l

func setup(game) -> void:
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(self)
	header=caption("КЕМ БУДЕТЕ В ГОРОДЕ?",39,Color("#f5f8fe"),self)
	subheader=caption("ЯНТАРЬ   /   ЧЕТЫРЕ ПРОФЕССИИ",18,Color("#7ed9d2"),self)
	footer=caption("У каждой профессии свои задачи и транспорт. Прогресс сохраняется.",18,Color("#b3c4d5"),self)
	current=caption("",18,Color("#a7baca"),self)
	for role in ORDER:
		var b:=Button.new()
		b.focus_mode=Control.FOCUS_NONE
		name_button(b,role)
		b.pressed.connect(func():g.choose_profession(role))
		add_child(b)
		actions.append(b)
		cabinet[role]=b
		var icon:=RoleIcon.new()
		icon.id=role
		icon.color=ACCENTS[role]
		icon.position=Vector2(15,24)
		icon.size=Vector2(54,54)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		var tag:=caption("",15,ACCENTS[role],b)
		var title:=caption(NAMES[role],30,Color("#edf6ff"),b)
		var detail:=caption(DESCRIPTIONS[role],18,Color("#c2d2e7"),b)
		captions[role]=[tag,title,detail]
	back=Button.new()
	back.text="Назад"
	back.focus_mode=Control.FOCUS_NONE
	g.hud_button_style(back,"default")
	back.pressed.connect(g.close_professions)
	add_child(back)
	actions.append(back)
	hide()

func name_button(b: Button,role: String) -> void:
	b.name="Profession_"+role
	b.tooltip_text=NAMES[role]
	for k in ["normal","pressed","hover","disabled"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#17273d") if k=="normal" else Color("#284563")
		style.border_color=ACCENTS[role].darkened(0.38 if k=="normal" else 0.05)
		style.set_corner_radius_all(17)
		style.set_border_width_all(2)
		style.border_width_left=6
		b.add_theme_stylebox_override(k,style)

func layout(bounds: Vector2) -> void:
	size=bounds
	var w:=minf(1030.0,bounds.x-90.0)
	var x:=(bounds.x-w)*0.5
	var top:=(bounds.y-620.0)*0.5
	g.place_control(subheader,Rect2(x,top,w,26))
	g.place_control(header,Rect2(x,top+35,w,54))
	g.place_control(current,Rect2(x,top+97,w,28))
	g.place_control(back,Rect2(x+w-130,top+22,130,50))
	g.place_control(footer,Rect2(x,top+548,w,48))
	for j in range(ORDER.size()):
		var role: String=ORDER[j]
		var ww:=(w-22.0)*0.5
		var rect:=Rect2(x+(j%2)*(ww+22.0),top+149.0+floorf(j/2.0)*186.0,ww,164)
		rects[role]=rect
		var b: Button=cabinet[role]
		g.place_control(b,rect)
		var rows: Array=captions[role]
		g.place_control(rows[0],Rect2(85,13,ww-95,24))
		g.place_control(rows[1],Rect2(85,38,ww-95,41))
		g.place_control(rows[2],Rect2(85,86,ww-100,62))
	queue_redraw()

func present(role: String, first: bool) -> void:
	first_entry=first
	back.visible=not first
	current.text="Выберите первую профессию. Меню можно открыть снова в безопасном месте." if first else "Текущая профессия: "+NAMES[role]+"  ·  После выбора вы начнёте у её базы."
	for i in range(ORDER.size()):
		var item: String=ORDER[i]
		var tag: Label=captions[item][0]
		tag.text="0%d  /  ВЫБРАНА"%(i+1) if item==role and not first else "0%d  /  ВЫБРАТЬ"%(i+1)
	show()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0d1826"))
	for step in range(0,19):
		var offset:=float(step)*80.0
		draw_line(Vector2(offset,0),Vector2(offset+330,size.y),Color("#182940"),1.0)
