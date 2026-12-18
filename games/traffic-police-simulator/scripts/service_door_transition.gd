extends RefCounted
# Presentation only: the caller has already committed the exact location and camera.
# No suspended timer, asynchronous callback or save-state transition can strand a player.
const DURATION:=1.0
const INPUT_GUARD:=0.14
var age:=DURATION
var shade: ColorRect
var card: PanelContainer
var title: Label
var detail: Label

func install(parent: Node) -> void:
	var canvas:=CanvasLayer.new()
	canvas.name="ServiceDoorTransition"
	canvas.layer=40
	parent.add_child(canvas)
	shade=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=PanelContainer.new()
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(card)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#142c39")
	style.border_color=Color("#64bba9")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left=24
	style.content_margin_right=24
	style.content_margin_top=13
	style.content_margin_bottom=13
	card.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	title=Label.new()
	detail=Label.new()
	for label in [title,detail]:
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
	title.add_theme_font_size_override("font_size",25)
	title.add_theme_color_override("font_color",Color("#e4faf0"))
	detail.add_theme_font_size_override("font_size",17)
	dismiss()

func show_door(destination: String, entering: bool) -> void:
	if not is_instance_valid(shade): return
	title.text=destination if entering else "Выход на улицу"
	detail.text="Вход открыт · выход у этой же двери" if entering else "Вы вернулись к тому же входу"
	age=0.0
	shade.show()
	advance(0.0)

func hot() -> bool:
	return age<INPUT_GUARD

func advance(dt: float) -> void:
	if not is_instance_valid(shade) or age>=DURATION: return
	age=minf(DURATION,age+maxf(dt,0.0))
	if age>=DURATION:
		dismiss()
		return
	var a:=0.96*(1.0-smoothstep(0.065,0.48,age))
	shade.color=Color(0.022,0.045,0.063,a)
	card.modulate.a=1.0-smoothstep(0.65,DURATION,age)

func dismiss() -> void:
	age=DURATION
	if is_instance_valid(shade): shade.hide()
