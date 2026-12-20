extends RefCounted
# Presentation only. A tile selects one existing control; only the separate button may invoke it.
signal selection_changed(id: String)
const ORDER:=["radar","traffic","marker"]
const CAPTIONS:={"radar":"◎\nРадар","traffic":"▥\nЖезл","marker":"◇ Световой\nмаркер"}
var g
var panel: Panel
var title: Label
var tiles: Dictionary[String,Button]={}
var source: Dictionary[String,Button]={}
var use_button: Button
var selected: String=""

func install(game) -> void:
	g=game
	panel=Panel.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#10232cf2")
	skin.border_color=Color("#648b9a")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel",skin)
	g.ui.add_child(panel)
	title=Label.new()
	title.text="ОСНАЩЕНИЕ"
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_color",Color("#b7d8dd"))
	title.add_theme_font_size_override("font_size",15)
	panel.add_child(title)
	source.assign({"radar":g.radar_button,"traffic":g.traffic_button,"marker":g.impulse_marker.arm_button})
	for id in ORDER:
		var tile: Button=g.button_at(String(CAPTIONS[id]),Rect2(0,0,90,50),select.bind(id))
		tile.name="EquipmentTile_"+id
		tile.add_theme_font_size_override("font_size",14 if id=="marker" else 16)
		tile.clip_text=true
		tiles[id]=tile
		tile.hide()
	use_button=g.button_at("Использовать",Rect2(0,0,120,46),use_selected)
	use_button.name="EquipmentUse"
	use_button.add_theme_font_size_override("font_size",17)
	g.hud_button_style(use_button,"access")
	use_button.disabled=true
	use_button.hide()
	panel.hide()

func eligible_surface() -> bool:
	return g.profession=="police" and not (g.driving or g.indoors or g.foot_tools_open or g.radio_panel.visible or g.tablet_open or g.history_open or g.profession_select.visible)

func available(id: String) -> bool:
	if not eligible_surface() or not source.has(id): return false
	var control: Button=source[id]
	return is_instance_valid(control) and control.is_visible_in_tree() and not control.disabled

func choose(id: String) -> void:
	if selected==id: return
	# A second finger cannot repurpose an in-flight press of the apply button.
	for pointer in g.action_touches.keys():
		if g.action_touches[pointer]==use_button: g.action_touches.erase(pointer)
	selected=id
	for key in ORDER:
		var b: Button=tiles[key]
		g.hud_button_style(b,"access" if key==selected else "default")
	selection_changed.emit(id)

func select(id: String) -> void:
	if not panel.visible or not available(id): return
	choose(id)
	use_button.disabled=false

func use_selected() -> void:
	if not panel.visible or not available(selected): return
	# Delegate to the same original signal. The press never calls an aim, effect, or world helper.
	var b: Button=source[selected]
	b.pressed.emit()
	refresh()

func refresh() -> void:
	if not is_instance_valid(panel): return
	var count:=0
	for id in ORDER:
		var b: Button=tiles[id]
		b.visible=available(id)
		if b.visible: count+=1
	if not available(selected): choose("")
	panel.visible=count>0
	use_button.visible=panel.visible
	use_button.disabled=selected.is_empty()
	layout()

func layout() -> void:
	if not is_instance_valid(panel) or not panel.visible: return
	var count:=0
	for id in ORDER:
		if tiles[id].visible: count+=1
	if count<=0: return
	var width:=maxf(164.0,count*96.0+12.0)
	var x: float=g.overlay.size.x-170.0-width
	g.place_control(panel,Rect2(x,13,width,133))
	g.place_control(title,Rect2(11,5,width-22,21))
	var index:=0
	for id in ORDER:
		var tile: Button=tiles[id]
		if not tile.visible: continue
		var tile_width: float=(width-12.0)/count
		g.place_control(tile,Rect2(x+7+index*tile_width,41,tile_width-5,50))
		index+=1
	g.place_control(use_button,Rect2(x+7,97,width-14,43))
