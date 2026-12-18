extends SceneTree
const RoadNetwork=preload("res://scripts/road_network.gd")
const NavigationAssist=preload("res://scripts/navigation_assist.gd")
const FrameBudget=preload("res://scripts/frame_budget.gd")

func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

# Original v0.21.0 path search, deliberately independent of cached adjacency.
func legacy_choices(roads: RoadNetwork,eid: int) -> Array[int]:
	var edge:=roads.edges[eid]
	var result: Array[int]=[]
	for id in roads.outgoing[edge["to"]]:
		if roads.edges[int(id)]["to"]!=edge["from"]:
			result.append(int(id))
	return result

func legacy_route(roads: RoadNetwork,from_edge: int,goal_edge: int,cycle: bool=false) -> Array[int]:
	var empty: Array[int]=[]
	if from_edge==goal_edge and not cycle:
		return empty
	var queue: Array=[[from_edge]]
	var seen: Dictionary={from_edge:true}
	while not queue.is_empty():
		var path: Array=queue.pop_front()
		for n in legacy_choices(roads,int(path.back())):
			var candidate: Array=path.duplicate()
			candidate.append(n)
			if n==goal_edge:
				var result: Array[int]=[]
				for i in range(1,candidate.size()):
					result.append(int(candidate[i]))
				return result
			if not seen.has(n):
				seen[n]=true
				queue.append(candidate)
	return empty

func probe() -> void:
	var roads:=RoadNetwork.new()
	roads.prepare()
	var navigation:=NavigationAssist.new()
	var routes:=0
	for a in range(roads.edges.size()):
		assert(roads.choices(a)==legacy_choices(roads,a))
		for b in range(roads.edges.size()):
			assert(navigation.lane_route(roads,a,b)==legacy_route(roads,a,b))
			routes+=1
		assert(navigation.lane_route(roads,a,a,true)==legacy_route(roads,a,a,true))
		routes+=1
	# A second prepare must not retain any previous graph membership.
	roads.prepare()
	assert(roads.lane_choices.size()==roads.edges.size())
	var budget:=FrameBudget.new()
	budget.configure(false,0)
	assert(budget.limit==2)
	budget.reset()
	assert(budget.limit==2)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	assert(g.test_mode and g.cars.size()==48 and g.population.people.size()==70)
	g.quality=2
	g.initialize_graphics()
	assert(g.quality==2 and g.effective_quality()==2 and Engine.max_fps==60)
	assert(g.sun_light.shadow_enabled and not g.effective_ultra())
	# The original mirror benchmark intentionally uses the 4 Hz Low profile,
	# now selected explicitly rather than appearing via an Android startup cap.
	g.quality=0
	g.initialize_graphics()
	g.officer.position=g.patrol_car.position+Vector3(2,0,0)
	g.enter_exit_vehicle()
	assert(g.driving)
	g.first_person=true
	g.dash.mirror_enabled=false
	g.dash.update_mirror(0.0)
	var refreshes: int=g.dash.mirror_refreshes
	for i in range(180):
		g.dash.tick(1.0/60.0,0.0,false)
	assert(not g.dash.mirror_live and g.dash.mirror_refreshes==refreshes)
	assert(g.dash.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	g.dash.activate("mirror")
	assert(g.dash.mirror_enabled and g.dash.mirror_live)
	for i in range(180):
		g.dash.tick(1.0/60.0,0.0,false)
	assert(g.dash.mirror_refreshes-refreshes>=10 and g.dash.mirror_refreshes-refreshes<=13)
	assert(g.dash.mirror.size==Vector2i(160,44) and g.dash.rear.far==30.0)
	g.dash.activate("mirror")
	assert(not g.dash.mirror_live)
	var cfg:=ConfigFile.new()
	g.dash.write_settings(cfg)
	assert(cfg.get_value("graphics","rear_view",true)==false)
	g.dash.mirror_enabled=true
	g.dash.read_settings(cfg)
	assert(not g.dash.mirror_enabled)
	g.quality=2
	g.initialize_graphics()
	assert(g.quality==2 and Engine.max_fps==60)
	# Native 60 Hz manual-drive soak, with real traffic, steering, camera,
	# console, lights and mirrors (headless does not measure GPU or FPS).
	g.quality=0
	g.initialize_graphics()
	assert(g.effective_quality()==0 and not g.effective_ultra())
	var dt:=1.0/60.0
	var moved:=0.0
	var car=g.patrol_car
	for t in range(7200):
		if t%600==0:
			var found:=false
			for attempt in range(g.roads.edges.size()):
				var eid: int=(t/600*7+attempt)%g.roads.edges.size()
				var pose: Dictionary=g.roads.edge_pose(eid,25.0)
				var pos: Vector3=pose["position"]+Vector3(0,0.08,0)
				if g.navigation.clear_pose(car,pos,pose["yaw"],g.cars,g.population):
					car.position=pos
					car.rotation.y=pose["yaw"]
					car.speed=0.0
					car.steering=0.0
					g.yaw=car.rotation.y
					g.officer.position=pos
					found=true
					break
			assert(found)
			g.first_person=(t/600)%2==0
			car.set_siren((t/600)%3==0,false)
			g.drive_mode=(t/600)%3
		var old: Vector3=car.position
		var throttle:=1.0 if t%600<430 else 0.0
		g.held["brake"]=t%600>=430
		g.step_driver_input(Vector2(0,-throttle),dt)
		g.advance_traffic(dt)
		g.update_realism(dt)
		car.update_lights(dt)
		g.update_vehicle_camera(dt)
		if t%9==0:
			g.update_hud()
		moved+=car.position.distance_to(old)
		assert(car.position.is_finite() and is_finite(car.speed))
		assert(g.cars.size()==48 and g.population.people.size()==70)
	g.clear_touches()
	assert(moved>50.0)
	print("DRIVING_STABILITY_SMOKE_OK routes=",routes," ticks=7200 distance=",moved," mirror_opt_in=true manual_start=true traffic=48/70")
	quit()
