extends SceneTree
var faults:=0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	if not ok: faults+=1; printerr("SPACE_FAIL ",label)
func run():
	if not "--traffic-qa" in OS.get_cmdline_user_args(): quit(2); return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	check(g.city_space.solids.size()>100 and g.cars.size()==48 and g.population.bodies.size()==70,"real city geometry and original population")
	check(g.walkable(Vector3(-33,0.16,13.5)) and not g.walkable(Vector3(-35,0.16,13.5)),"open arch / solid column")
	check(g.walkable(Vector3(33,0.16,33)) and not g.walkable(Vector3(21,0.16,44)),"open yard / solid house")
	g.officer.position=Vector3(-33,0.16,10)
	g.yaw=0
	for i in range(90): g.move_officer(Vector2(0,1),0.018,true)
	check(g.officer.position.z>15,"walk through visible arch")
	var traffic: Dictionary=g.cars[2]
	var body: Node3D=traffic.node
	var car: Node3D=g.patrol_car
	g.officer.position=body.position
	check(not g.car_pose_clear(traffic,{"position":body.position+Vector3(0,0,0.2),"yaw":body.rotation.y}),"civilian vehicle stops for player")
	check(not g.foot_body_clear(body.position+Vector3(0,0,4),body.position),"player cannot enter civilian vehicle")
	g.officer.position=Vector3(-33,0.16,15)
	var guest: Node3D=g.social.people[0].node
	guest.position=Vector3(-33.6,0.16,15)
	check(not g.guest_step(guest,g.officer.position),"NPC cannot walk through player")
	for role in g.parking.CENTERS:
		check(g.parking.CENTERS[role].size()==2,"two clearly marked bays "+role)
		for p in g.parking.CENTERS[role]:
			var heading: float=g.parking.yaw(role)
			check(car.road_clear(p,heading),"actual driveable bay "+role+" "+str(p))
			var axis:=0.0
			var lane:=axis+signf(Vector3(p).x-axis)*3.25
			for segment in range(1,25):
				var candidate:=Vector3(p)
				candidate.x=lerpf(candidate.x,lane,float(segment)/24.0)
				check(car.road_clear(candidate,heading),"bay has full solid-free entrance and exit "+role+" "+str(p)+" -> "+str(candidate))

			check(g.walkable(p+Vector3(0,0,3.18)),"bay is approachable on foot "+role)
	var police: Vector3=g.parking.pose("police")
	g.officer.position=g.STATION_POINT
	car.position=Vector3(7.6,0.08,police.z)
	car.rotation.y=0
	check(not g.employment.vehicle_returned(g),"curb is not a returned vehicle")
	car.position=police
	car.speed=2
	check(not g.employment.vehicle_returned(g),"moving in bay is not parked")
	car.speed=0
	car.rotation.y=PI/2
	check(not g.employment.vehicle_returned(g),"not parked sideways across bay")
	car.rotation.y=0
	check(g.employment.vehicle_returned(g),"open handback for aligned stationary car")
	check(g.foot_body_clear(Vector3(8.4,0.16,-21),Vector3(8.4,0.16,-20)),"ordinary sidewalk stays open alongside bay")
	if faults==0: print("CITY_SPACE_OK geometry=true yard=true arch=true reciprocal=true bays=12 handback=tight")
	quit(0 if faults==0 else 4)
