extends SceneTree
const Roads=preload("res://scripts/road_network.gd")
const Body=preload("res://scripts/patrol_vehicle.gd")
const Game=preload("res://scripts/patrol.gd")
func _initialize():
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

# Exact minimum disk clearance for a rectangular vehicle translated along one
# baked linear segment. connector_pose uses this same tangent until the next
# segment; checking both adjacent segments also covers both headings at a join.
func swept_clearance(a: Vector3,b: Vector3,centre: Vector3) -> float:
	var line:=Vector2(b.x-a.x,b.z-a.z)
	var delta:=Vector2(centre.x-a.x,centre.z-a.z)
	var tangent:=line.normalized()
	var along:=delta.dot(tangent)
	var gap_x:=maxf(0,absf(delta.cross(tangent))-Body.HALF_WIDTH)
	var gap_y:=maxf(0,maxf(-along,along-line.length())-Body.HALF_LENGTH)
	return Vector2(gap_x,gap_y).length()

func probe():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var worst:=INF
	var routes:=0
	var segments:=0
	var violating:=0
	# For each node test the same protected route table used when the player enters.
	for e in g.roads.edges:
		if not g.roads.set_manual(e.to,-1,0):
			printerr("REGULATOR_FAIL activate fixture")
			quit(1)
			return
		for n in g.roads.choices(e.id):
			var path: Dictionary=g.roads.connectors[g.roads.connector_key(e.id,n)]
			var pts: PackedVector3Array=path.points
			var single:=INF
			for i in range(1,pts.size()):
				single=minf(single,swept_clearance(pts[i-1],pts[i],g.roads.nodes[e.to]))
				segments+=1
			worst=minf(worst,single)
			if single<Game.REGULATOR_RING_RADIUS:
				violating+=1
			routes+=1
	g.roads.clear_manual()
	# Do not replace a curve underneath a car; after release restore original
	# timings for unattended intersections (including 60 Hz station journeys).
	var key=-1
	g.roads.set_manual(4,-1,0)
	for saved in g.roads.regulator_originals[4]:
		key=saved
		break
	if key<0:
		quit(1)
		return
	var normal=g.roads.regulator_originals[4][key]
	var protected=g.roads.connectors[key]
	g.roads.reserve(4,910)
	g.roads.clear_manual()
	var held: bool=g.roads.connectors[key]==protected and not g.roads.set_manual(4,-1,0)
	g.roads.release(4,910)
	if not held or g.roads.connectors[key]!=normal:
		printerr("REGULATOR_FAIL changed occupied or unattended turn")
		quit(1)
		return
	if violating>0 or routes==0:
		printerr("REGULATOR_FAIL intersecting_routes=",violating," of ",routes," minimum_clearance=",worst)
		quit(1)
		return
	# Let normal traffic form queues, then use the live dispatch/regulator controls.
	for i in range(240): g.advance_traffic(0.05)
	g.career.active=true
	g.request_traffic_job()
	var node: int=g.traffic_job_node
	if node<0:
		printerr("REGULATOR_FAIL queue not formed")
		quit(1)
		return
	g.officer.position=g.roads.nodes[node]+Vector3(0,0.08,0)
	for wait in range(240):
		if g.roads.junction_available(node): break
		g.advance_traffic(0.05)
	g.toggle_traffic_control()
	if g.roads.manual_node!=node:
		printerr("REGULATOR_FAIL could not enter centre ring")
		quit(1)
		return
	var centre: Vector3=g.officer.position
	for i in range(1500):
		if i%200==0: g.traffic_axis((i/200)%2)
		g.advance_traffic(0.05)
	var passed: int=g.traffic_passed
	var stayed: bool=g.officer.position.distance_to(centre)<0.001
	g.finish_traffic_control(false)
	if passed<1 or not stayed or g.roads.manual_node>=0:
		printerr("REGULATOR_FAIL flow=",passed," stayed=",stayed)
		quit(1)
		return
	print("REGULATOR_CLEARANCE_RC_OK routes=",routes," segments=",segments," minimum=",worst," cars_passed=",passed," auto_restored=true")
	quit()
