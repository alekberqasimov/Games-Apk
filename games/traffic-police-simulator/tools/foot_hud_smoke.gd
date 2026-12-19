extends SceneTree
var g
var failures:=0
func _initialize():
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated" or not "--traffic-qa" in OS.get_cmdline_user_args(): quit(2); return
	call_deferred("run")
func check(ok: bool,msg: String):
	if ok: return
	failures+=1
	printerr("FOOT_HUD_FAIL ",msg)
func tap(b: Button):
	check(b.visible and not b.disabled and g.hit_button(b.get_rect().get_center())==b,"tap "+b.text)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=17; e.position=g.ui.transform*b.get_rect().get_center(); e.pressed=down
		root.push_input(e,true)
func check_control(b: Button,safe: Rect2):
	if not b.visible: return
	var rect: Rect2=g.ui.transform*b.get_rect()
	check(safe.grow(1).encloses(rect),"outside "+b.text)
	check(g.hit_button(b.get_rect().get_center())==b,"ownership "+b.text)
	for other in g.action_buttons:
		if other==b or not other.visible: continue
		var other_rect: Rect2=g.ui.transform*other.get_rect()
		check(not rect.grow(-0.5).intersects(other_rect),b.text+" overlaps "+other.text)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.career.active=true
	g.career.rank_index=7
	var num:=0
	var visible_closed:=-1
	var visible_open:=-1
	var tools=[g.view_button,g.sensitivity_button,g.quality_button,g.quality_mode_button,g.reset_button,g.weather_button]
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2160,1080),Vector2(2340,1080),Vector2(2400,1080),Vector2(2520,1080),Vector2(2048,1536),Vector2(1600,1600)]:
		for edge in [Vector2.ZERO,Vector2(65,24)]:
			var safe:=Rect2(edge,pixels-edge*2)
			g.fit_interface(safe)
			for at in ["car","door","street"]:
				if at=="car": g.officer.position=g.patrol_car.position+Vector3(2,0.08,0)
				elif at=="door": g.officer.position=g.interiors.exterior("police",g.STATION_POINT)
				else: g.officer.position=Vector3(30,0,30)
				g.update_hud()
				check(not g.foot_tools_open and g.foot_tools_button.visible,"default collapsed")
				if at=="car": check(g.enter_button.visible,"vehicle access context")
				if at=="door": check(g.station_button.visible,"service door context")
				if at=="street": check(not g.station_button.visible and not g.enter_button.visible,"no spurious entry")
				for expanded in [false,true]:
					if expanded: tap(g.foot_tools_button)
					for b in tools: check(b.visible==expanded,"tool visibility "+b.text)
					for b in tools+[g.foot_tools_button,g.station_button,g.enter_button,g.dispatch_request_button]:
						check_control(b,safe)
					if at=="street":
						var count:=0
						for b in g.action_buttons:
							if b.visible: count+=1
						if expanded: visible_open=count
						else: visible_closed=count
					num+=1
				tap(g.foot_tools_button)
	tap(g.foot_tools_button); tap(g.dispatch_request_button)
	check(g.radio_panel.visible and not g.foot_tools_button.visible and not g.foot_tools_open,"radio covers world and collapses settings")
	tap(g.radio_close_float)
	check(not g.radio_panel.visible and g.foot_tools_button.visible and not g.foot_tools_open,"radio close returns clean world")
	if failures==0: print("FOOT_HUD_OK layouts=",num," closed=",visible_closed," open=",visible_open," real_touch=true modal=true context=car,door,street")
	quit(0 if failures==0 else 1)
