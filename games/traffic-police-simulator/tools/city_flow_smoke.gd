extends SceneTree
# Exercise the city with its regular population. No profile access.
func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func probe() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	assert(game.test_mode and not game.is_physics_processing())
	var graph=game.roads
	var walkers=game.population
	var car=game.patrol_car
	assert(game.cars.size()==48 and walkers.people.size()==70)
	var groups=0
	var count=0
	for child in game.get_children():
		if child.has_meta("junction_parts"):
			groups+=1
			count+=child.multimesh.instance_count
			assert(child.multimesh.mesh!=null and child.material_override!=null)
	assert(groups==140 and count==860 and game.traffic_signals.size()==116)
	assert(game.art.junction_instances==count and game.art.junction_batches==groups)
	for signal_item in game.traffic_signals:
		assert(is_instance_valid(signal_item["lens"]))
	# Exact comparison at positive/negative cell boundaries, including invisible actors.
	var pos=walkers.bodies[0].position
	var probes=[]
	var brute=[]
	walkers.bodies[0].position=Vector3(-8.0,0.16,0)
	walkers.bodies[1].visible=false
	for body in walkers.bodies:
		for x in [-3.21,-2.0,-0.05,0.0,1.15,2.97,3.21]:
			for z in [-2.25,-0.01,0.0,1.98]:
				var point=body.position+Vector3(x,0,z)
				var angle=x+z
				probes.append([point,angle])
				brute.append(walkers.blocks_vehicle(point,angle))
	walkers.begin_vehicle_pass()
	for i in range(probes.size()):
		assert(walkers.blocks_vehicle(probes[i][0],probes[i][1])==brute[i])
	assert(walkers.grid_candidates<walkers.grid_lookups*2)
	walkers.end_vehicle_pass()
	walkers.bodies[0].position=pos
	walkers.bodies[1].visible=true
	# Live cell and two-lane membership as a vehicle changes lane and starts turning.
	var index=game.TrafficIndex.new()
	var n=Node3D.new()
	game.add_child(n)
	n.position=Vector3(-12.01,0,-0.01)
	var sample={"id":77,"edge":3,"change_to":-1,"turning":false,"node":n,"state":"drive"}
	var test_cars: Array[Dictionary]=[sample]
	index.begin(test_cars)
	var prior=index.cell(n.position)
	n.position=Vector3(-11.9,0,0.01)
	sample["change_to"]=8
	index.relocate(sample,prior,3,-1)
	assert(not index.cells.has(prior) and index.on_lane(8,test_cars).has(sample))
	assert(index.on_lane(3,test_cars).has(sample) and index.near(n.position,test_cars).has(sample))
	sample["edge"]=8
	sample["change_to"]=-1
	index.relocate(sample,index.cell(n.position),3,8)
	assert(index.on_lane(8,test_cars).size()==1 and index.on_lane(3,test_cars).is_empty())
	sample["turning"]=true
	index.relocate(sample,index.cell(n.position),8,-1)
	assert(index.lanes.is_empty() and index.near(n.position,test_cars).size()==1)
	index.finish()
	# Timing used by the HUD must match the staggered signals on every approach.
	for e in graph.edges:
		for second in range(30):
			var until=graph.seconds_to_green(e["to"],e["dir"],second+0.013)
			if graph.green(e["to"],e["dir"],second+0.013):
				assert(until==0.0)
			else:
				assert(until>0 and until<=20.0)
				assert(graph.green(e["to"],e["dir"],second+0.013+until+0.001))
	var nav=game.navigation
	for e in graph.edges:
		if e["to"]==0 and int(e["dir"])%2==0:
			nav.edge=e["id"]
			nav.s=e["length"]
			break
	var empty: Array[Dictionary]=[]
	assert(nav.wait_message(graph,12.0,car,empty,walkers)=="До зелёного 18 с")
	car.position=Vector3(500,0,500)
	for person in walkers.people:
		person["ready"]=0.0 if person["junction"]==0 else 999.0
	graph.reserve(0,88)
	walkers.tick(0.05,11.1,graph,empty,car)
	assert(not walkers.junction_blocked(0))
	assert(nav.wait_message(graph,11.1,car,empty,walkers)=="Перекрёсток занят")
	graph.release(0,88)
	walkers.tick(0.05,11.2,graph,empty,car)
	assert(walkers.people[0]["crossing"] and walkers.people[1]["crossing"])
	assert(nav.wait_message(graph,11.2,car,empty,walkers)=="Пропускаю пешеходов")
	var single_seen=false
	for frame in range(260):
		walkers.tick(0.05,11.25+frame*0.05,graph,empty,car)
		var left=walkers.people[0]["crossing"]
		var right=walkers.people[1]["crossing"]
		assert(walkers.junction_blocked(0)==(left or right))
		if left and right:
			assert(walkers.bodies[0].position.distance_to(walkers.bodies[1].position)>0.80)
		if left!=right:
			single_seen=true
	assert(single_seen and walkers.completed==2 and not walkers.junction_blocked(0))
	print("CITY_FLOW_SMOKE_OK static_parts=",count," groups=",groups," signals=116 footprint_checks=",probes.size()," two_walkers=true countdown=true live_index=true")
	quit()
