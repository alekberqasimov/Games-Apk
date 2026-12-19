extends SceneTree
func _initialize():
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func probe():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.officer.position=g.patrol_car.position+Vector3(2,0.08,0)
	g.update_hud()
	g.enter_exit_vehicle()
	assert(g.driving and g.dash.visible)
	assert(g.view_button.visible and g.reset_button.visible and not g.foot_tools_button.visible)
	var count=0
	for pixels in [Vector2(800,480),Vector2(1280,720),Vector2(2160,1080),Vector2(2340,1080),Vector2(2400,1080),Vector2(2520,1080),Vector2(2048,1536),Vector2(1600,1600)]:
		for edge in [Vector2.ZERO,Vector2(65,24)]:
			var safe=Rect2(edge,pixels-edge*2)
			g.fit_interface(safe)
			for mode in range(3):
				g.drive_mode=mode
				for k in range(3):
					g.dash.scale_index=k
					g.dash.inset_index=k
					g.dash.settings=(k==2)
					g.update_hud()
					var zones=[]
					for b in g.action_buttons:
						if not b.visible:
							continue
						var r=g.ui.transform*b.get_rect()
						assert(safe.grow(1).encloses(r),str(b.text,r))
						for other in zones:
							assert(not r.grow(-1).intersects(other[0]),str(b.text," ",other[1],r,other[0]))
						zones.append([r,b.text])
					var e=InputEventScreenTouch.new()
					e.index=1
					e.pressed=true
					e.position=g.ui.transform*g.gas_button.get_rect().get_center()
					g._input(e)
					assert(g.held.get("gas",false))
					g.touch_begin(2,g.steer_left_button.get_rect().get_center() if mode==1 else g.joy_center)
					assert(g.held.get("steer_left",false) if mode==1 else g.joy_id==2)
					g.dash.tick(0.05,1.0,false)
					assert(g.dash.gas_depth>0)
					g.clear_touches()
					assert(not g.held.get("gas",false))
					g.touch_begin(3,g.brake_button.get_rect().get_center())
					g.dash.tick(0.05,0.0,true)
					assert(g.dash.brake_depth>0)
					g.clear_touches()
					count+=1
	g.enter_exit_vehicle()
	assert(not g.dash.visible and not g.gas_button.visible)
	assert(g.foot_tools_button.visible and not g.foot_tools_open and not g.view_button.visible)
	print("DRIVING_HUD_SMOKE_OK layouts=",count)
	quit()
