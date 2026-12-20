extends "res://tools/service_radio_smoke.gd"
# Native touch only. Counters observe the original actions; the tile must never emit those signals.
var changes: Array[String]=[]
var invoked: Dictionary={"radar":0,"traffic":0,"marker":0}
func point_event(b: Button,index: int,down: bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=g.ui.transform*b.get_global_rect().get_center()
	e.pressed=down
	root.push_input(e,true)

func geometry(safe: Rect2) -> void:
	var tray=g.equipment_tray
	var frame: Rect2=tray.panel.get_rect()
	var map: Rect2=g.overlay.map_rect
	check(map.position.x==16 and map.position.y==14 and safe.encloses(g.ui.transform*map),"minimap fits upper left")
	check(safe.encloses(g.ui.transform*frame) and frame.position.x>g.overlay.size.x*.55 and not map.intersects(frame),"one upper-right tray")
	var reserved: Array[Control]=[g.foot_objective.card,g.radar_button,g.dispatch_request_button,g.foot_tools_button]
	for other in reserved:
		if other.visible: check(not frame.intersects(other.get_rect()),"tray clears "+other.name)
	if g.foot_objective.card.visible:
		check(not map.intersects(g.foot_objective.card.get_rect()),"map clears current objective")
	var options: Array[Button]=[tray.use_button]
	for id in tray.ORDER:
		if tray.tiles[id].visible: options.append(tray.tiles[id])
	for a in options:
		check(not a.disabled or a==tray.use_button,"shown selectable tool")
		check(frame.encloses(a.get_rect()) and g.hit_button(a.get_rect().get_center())==a,"tile and use are clickable in their rendered slots")
		for b in options:
			if a!=b: check(not a.get_rect().intersects(b.get_rect()),"separate hitboxes")

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for f in range(3): await process_frame
	var tray=g.equipment_tray
	tray.selection_changed.connect(func(id: String): changes.append(id))
	for id in tray.ORDER:
		var key: String=id
		tray.source[key].pressed.connect(func(): invoked[key]+=1)
	g.impulse_marker.owned=true # isolated ownership fixture; not a purchase or change to game rules
	g.impulse_marker.charges=4
	g.officer.position=g.roads.nodes[0]+Vector3(8,0.1,0)
	g.foot_objective.vehicle_intro_until=g.clock+10.0
	g.update_hud()
	check(tray.panel.visible and tray.use_button.disabled and tray.tiles.marker.visible and tray.tiles.traffic.visible and tray.tiles.radar.visible,"eligible tools only, no automatic selection")
	check(g.foot_objective.card.visible,"layout covers active objective with the left map")
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2160,1080),Vector2(2340,1080),Vector2(2400,1080),Vector2(2520,1080),Vector2(2048,1536),Vector2(1600,1600)]:
		for inset in [Vector2.ZERO,Vector2(65,24)]:
			var safe:=Rect2(inset,pixels-inset*2)
			g.fit_interface(safe)
			g.update_hud()
			geometry(safe)
	var phone:=Rect2(22,8,760,430)
	g.fit_interface(phone)
	g.update_hud()
	tap(tray.tiles.marker)
	check(changes==["marker"] and tray.selected=="marker" and not tray.use_button.disabled,"one immediate marker selection on native touch")
	tap(tray.tiles.marker)
	check(changes==["marker"] and invoked=={"radar":0,"traffic":0,"marker":0} and not g.impulse_marker.aiming and g.impulse_marker.charges==4,"repeat tile is idempotent and never uses it")
	tap(tray.tiles.traffic)
	check(changes==["marker","traffic"] and invoked.traffic==0 and g.roads.manual_node<0,"traffic tile does not start traffic control")
	point_event(tray.use_button,8,true)
	tap(tray.tiles.radar)
	point_event(tray.use_button,8,false)
	check(changes==["marker","traffic","radar"] and invoked=={"radar":0,"traffic":0,"marker":0},"second touch reselect cancels held apply")
	tap(tray.use_button)
	check(invoked=={"radar":1,"traffic":0,"marker":0},"one explicit apply routes to the original radar only")
	tap(g.foot_tools_button)
	check(g.foot_tools_open and not tray.panel.visible and not tray.use_button.visible and tray.selected.is_empty(),"settings hides and clears selection")
	tap(g.foot_tools_button)
	check(tray.panel.visible and tray.use_button.disabled,"closing settings does not restore or use selection")
	tap(g.dispatch_request_button)
	check(g.radio_panel.visible and not tray.panel.visible,"radio takes over rather than stacking")
	tap(g.radio_close_float)
	check(tray.panel.visible and tray.use_button.disabled,"radio close has no stale selection")
	# Eligibility loss leaves the original per-tool restrictions authoritative.
	g.impulse_marker.owned=false
	g.update_hud()
	check(not tray.tiles.marker.visible and not tray.available("marker"),"unowned marker not offered")
	tap(tray.tiles.radar)
	g.officer.position=g.patrol_car.position+Vector3(2,0.08,0)
	g.update_hud()
	tap(g.enter_button)
	check(g.driving and g.dash.visible and not tray.panel.visible and not tray.use_button.visible and tray.selected.is_empty(),"dashboard owns the screen on driving")
	check(g.overlay.map_rect.position.x==g.overlay.size.x-166.0,"driving minimap geometry unchanged")
	tap(g.enter_button)
	check(not g.driving and g.overlay.map_rect.position==Vector2(16,14) and tray.use_button.disabled,"leaving vehicle does not reuse old equipment")
	check(invoked=={"radar":1,"traffic":0,"marker":0},"all menu and car transitions do not apply a tool")
	if errors.is_empty(): print("FIELD_EQUIPMENT_TRAY_OK layouts=16 touch=true select_once=true use_independent=true cancels_stale=true")
	quit(0 if errors.is_empty() else 1)
