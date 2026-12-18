extends SceneTree
const FrameBudget = preload("res://scripts/frame_budget.gd")

func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func probe() -> void:
	var budget:=FrameBudget.new()
	budget.configure(true,0)
	for i in range(360):
		assert(not budget.observe(1.0/60.0))
	assert(budget.limit==2)
	budget.observe(0.240)
	for i in range(360):
		assert(not budget.observe(1.0/60.0))
	assert(budget.limit==2)
	for i in range(140):
		budget.observe(1.0/30.0)
	assert(budget.limit==1 and budget.changes==1)
	for i in range(100):
		budget.observe(1.0/20.0)
	assert(budget.limit==0 and budget.changes==2)
	for i in range(180):
		assert(not budget.observe(1.0/30.0))
	assert(budget.limit==0)
	budget.reset()
	assert(budget.limit==2)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	assert(g.test_mode and g.cars.size()==48 and g.population.people.size()==70)
	g.quality=2
	g.graphics_auto=true
	g.initialize_graphics()
	g.frame_budget.limit=0
	g.apply_quality()
	g.apply_climate()
	assert(g.effective_quality()==0 and g.quality==2 and Engine.max_fps==30 and not g.sun_light.shadow_enabled)
	g.frame_budget.reset()
	g.apply_quality()
	assert(g.effective_quality()==2 and Engine.max_fps==60)
	# Every query must match the exact full scan, including map/cell boundaries.
	g.traffic_index.begin(g.cars)
	var samples:=0
	var car=g.patrol_car
	for c in g.cars:
		var base: Vector3=c["node"].position
		for x in [-12.01,-6.0,-3.16,0.0,3.16,6.0,12.01]:
			for z in [-6.01,-3.16,0.0,3.16,6.01]:
				var p:=base+Vector3(x,0,z)
				assert(g.population.point_clear(p,g.cars,car)==g.population.point_clear(p,g.cars,car,g.traffic_index))
				samples+=1
	g.traffic_index.finish()
	# Pause releases all held inputs and suspends the rear viewport.
	g.officer.position=car.position+Vector3(2,0,0)
	g.enter_exit_vehicle()
	g.first_person=true
	g.touch_begin(7,g.gas_button.get_rect().get_center())
	assert(g.held.get("gas",false))
	g._notification(NOTIFICATION_APPLICATION_PAUSED)
	assert(g.application_suspended and not g.held.get("gas",false) and not g.dash.mirror_live)
	g._notification(NOTIFICATION_APPLICATION_RESUMED)
	assert(not g.application_suspended and g.frame_stamp_usec==0 and not g.held.get("gas",false))
	g.dash.update_mirror(0.0)
	assert(g.dash.mirror_live)
	# Modal reopen and safe touch layout remain valid after performance fallback.
	g.first_person=false
	g.enter_exit_vehicle()
	assert(not g.driving)
	g.history_open=true
	g.refresh_tablet()
	assert(g.tablet_panel.visible)
	g.history_open=false
	g.refresh_tablet()
	g.refresh_tablet()
	assert(not g.tablet_panel.visible)
	g.history_open=true
	g.refresh_tablet()
	assert(g.tablet_panel.visible)
	g.history_open=false
	g.refresh_tablet()
	print("STABILITY_SMOKE_OK exact_queries=",samples," opt_in_auto=2->1->0"," focus_resume=true modal_reopen=true traffic=48/70")
	quit()
