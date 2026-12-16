extends SceneTree
# Four deterministic full-population journeys. The --traffic-qa argument
# leaves real profile storage untouched and uses the normal traffic setup.
func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func probe() -> void:
	var hz:=60 if "--physics-60" in OS.get_cmdline_user_args() else 20
	var dt:=1.0/float(hz)
	var packed=load("res://main.tscn")
	for starting_edge in [0,38,57,92]:
		var game=packed.instantiate()
		root.add_child(game)
		assert(game.test_mode and not game.is_physics_processing())
		assert(game.cars.size()==48 and game.population.people.size()==34)
		var car=game.patrol_car
		var poses=[23.0,33.0,43.0,13.0,50.0]
		var found=false
		for offset in poses:
			var pose=game.roads.edge_pose(starting_edge,offset)
			var pos=pose["position"]+Vector3(0,0.08,0)
			if game.navigation.clear_pose(car,pos,pose["yaw"],game.cars,game.population) and pos.distance_to(game.STATION_POINT)>17.0:
				car.position=pos
				car.rotation.y=pose["yaw"]
				found=true
				break
		if not found:
			push_error("No free start on lane %d"%starting_edge)
			quit(3)
			return
		game.officer.position=car.position+Vector3(1.9,0,0)
		assert(game.custody.begin("citizen",game.PoliceRecords.citizen_profile(7),1,true,false))
		game.custody_actor.position=game.officer.position
		game.custody_action()
		game.enter_exit_vehicle()
		assert(game.driving and game.auto_button.visible)
		game.toggle_navigation()
		assert(game.navigation.active)
		game.apply_drive_controls(0.0,0.2,false,dt)
		assert(not game.navigation.active)
		car.speed=0.0
		if starting_edge in [38,92]:
			game.toggle_siren()
		game.toggle_navigation()
		assert(game.navigation.active)
		var t=0
		while game.navigation.active and t<200*hz:
			game.apply_drive_controls(0.0,0.0,false,dt)
			game.advance_traffic(dt)
			assert(not game.population.blocks_vehicle(car.position,car.rotation.y))
			for other in game.cars:
				var node=other["node"]
				if node.position.distance_squared_to(car.position)<36.0:
					assert(not car.overlaps(car.position,car.rotation.y,node))
			if t%maxi(1,roundi(hz*0.15))==0:
				game.update_hud()
			t+=1
		print("TRAFFIC edge=",starting_edge," siren=",car.siren_on," cars=",game.cars.size()," people=",game.population.people.size()," seconds=",t*dt," speed=",car.speed," distance=",car.position.distance_to(game.STATION_POINT)," state=",game.navigation.state," collisions=",game.collision_count)
		if game.navigation.active:
			push_error("Station route timeout from lane %d"%starting_edge)
			quit(4)
			return
		assert(car.position.distance_to(game.STATION_POINT)<=8.0 and game.collision_count==0)
		assert(not game.roads.owners.values().has(game.NavigationAssist.OWNER))
		assert(game.custody.stage()=="onboard" and not game.dispatch.active() and car.speed==0.0)
		game.enter_exit_vehicle()
		assert(not game.driving)
		game.officer.position=game.STATION_POINT
		game.custody_action()
		game.update_custody(5.0)
		assert(not game.custody.active() and game.custody.history.size()==1)
		print("DELIVERED manual_override=true intake=true")
		game.free()
	print("CUSTODY_TRAFFIC_SMOKE_OK arrived=4/4 vehicles=48 pedestrians=34 siren=on/off manual_override=true hz=",hz)
	quit()
