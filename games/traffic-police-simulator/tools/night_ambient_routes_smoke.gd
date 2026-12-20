extends SceneTree
# Audits real gameplay traffic, not invented car placements or modified physics.
const Roads=preload("res://scripts/road_network.gd")
var game
func _initialize() -> void:
	call_deferred("measure")
func measure() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [1,2] or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":quit(2);return
	var scenario:=int(args[0])
	var enforce:=args.size()==2 and args[1]=="verify"
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for f in range(4): await process_frame
	game.rng.seed=scenario
	game.climate.elapsed=game.climate.DAY_SECONDS*23.0/24.0
	game.apply_climate()
	var routes: Dictionary={}
	var initial: Dictionary={}
	var invalid:=0
	for id in game.ambient_patrol_ids:
		var v: Dictionary=game.cars[id]
		initial[id]=v.node.position
		if not Roads.corridor(Vector2(v.node.position.x,v.node.position.z)):invalid+=1
		if v.unit_kind=="car":
			var code:=str(v.patrol_goals)
			routes[code]=int(routes.get(code,0))+1
		for k in range(v.patrol_goals.size()):
			var a: int=v.patrol_goals[k]
			var b: int=v.patrol_goals[(k+1)%v.patrol_goals.size()]
			if not game.roads.choices(a).has(b):invalid+=1
	var peaks:=[0,0]
	var clustered_raw:=0
	var stopped_raw:=0
	var leader_blocked_raw:=0
	var overlaps:=0
	var offroad:=0
	var reserve_raw:=0
	var assigned_raw:=0
	var min_gap:=INF
	var model_meters: Dictionary={}
	var ticker:=Time.get_ticks_usec()
	for i in range(7200):
		game.advance_traffic(.05)
		if i%5!=0:continue
		if game.service_radio.active():reserve_raw+=1
		assigned_raw+=game.crew_radio_jobs.size()+game.zone_events.ambient_units.size()
		var cars: Array=[]
		for id: int in game.ambient_patrol_ids:
			var v: Dictionary=game.cars[id]
			var body: Node3D=v.node
			if not Roads.corridor(Vector2(body.position.x,body.position.z),.04):offroad+=1
			if v.unit_kind!="car" or game.zone_events.ambient_units.has(id) or game.crew_radio_jobs.has(id) or id==game.escort_unit_id or game.transfers.jobs.has(id):continue
			cars.append(v)
			model_meters[id]=maxf(float(model_meters.get(id,0.0)),body.position.distance_to(initial[id]))
		var cluster:=[0,0]
		for i2 in range(cars.size()):
			var car: Dictionary=cars[i2]
			var p: Vector3=car.node.position
			var stopped: bool=car.speed<2.8
			if stopped: stopped_raw+=1
			var counts:=[0,0]
			var follower_blocked:=false
			for j in range(cars.size()):
				var other: Dictionary=cars[j]
				var d: float=p.distance_to(other.node.position)
				if j>i2:
					min_gap=minf(min_gap,d)
					if game.patrol_car.overlap_depth(p,car.node.rotation.y,other.node)>0.01:overlaps+=1
				if stopped and other.speed<2.8:
					if d<=35: counts[0]+=1
					if d<=65: counts[1]+=1
				if j!=i2 and stopped and not car.turning and not other.turning and car.edge==other.edge and other.s>car.s and d<=15.0:follower_blocked=true
			if follower_blocked:leader_blocked_raw+=1
			for z in range(2):cluster[z]=maxi(cluster[z],counts[z])
		for z in range(2):peaks[z]=maxi(peaks[z],cluster[z])
		if cluster[0]>=3:clustered_raw+=1
	var meters:=INF
	for m in model_meters.values(): meters=minf(meters,m)
	var result: Dictionary={"seed":scenario,"ordinary_cars":model_meters.size(),"all_patrols":game.ambient_patrol_ids.size(),"route_sets":routes.size(),"invalid_direct_hops":invalid,"max35":peaks[0],"max65":peaks[1],"cluster3_seconds":clustered_raw/4.0,"ordinary_stopped_car_seconds":stopped_raw/4.0,"ordinary_leader_blocked_car_seconds":leader_blocked_raw/4.0,"overlap_pairs":overlaps,"offroad_samples":offroad,"response_seconds":reserve_raw/4.0,"assigned_car_seconds":assigned_raw/4.0,"min_center":snappedf(min_gap,.01),"min_excursion":snappedf(meters,.01),"max_tick_usec":game.perf_worst_usec,"elapsed_msec":(Time.get_ticks_usec()-ticker)/1000,"ticks":game.perf_samples}
	print("NIGHT_ROUTES ",JSON.stringify(result))
	var safe: bool=overlaps==0 and offroad==0 and game.ambient_patrol_ids.size()==8 and model_meters.size()==6 and meters>=9.0 and reserve_raw==0 and assigned_raw==0
	var covered: bool=not enforce or (routes.size()==6 and invalid==0 and peaks[0]<=2 and peaks[1]<=2 and leader_blocked_raw<=48)
	if safe and covered: print("NIGHT_ROUTES_OK seed=",scenario," verified_circuits=",enforce)
	quit(0 if safe and covered else 1)
