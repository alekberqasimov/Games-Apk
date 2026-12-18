extends RefCounted
# Shared junction admission: pedestrians cross only when no car owns the junction.
# Separate tracks on each crossing keep walkers apart while the junction is held.
const Vehicle = preload("res://scripts/patrol_vehicle.gd")
const RoadNetwork = preload("res://scripts/road_network.gd")
const WALK_SPEED := 1.85
const WALK_PROFILES := [1.48,1.85,2.12]
const WAIT_PROFILES := [1.25,1.0,0.82]
var varied_behavior := false
var priority_deferrals := 0
var contact_id := -1
var player_body: Node3D
var people: Array[Dictionary]=[]
var bodies: Array[Node3D]=[]
# Two walkers on opposite sides of the same zebra can share a walk phase.
# The junction stays reserved until the last occupied track is clear.
var active_nodes: Dictionary={}
const WALK_CELL:=8.0
const WALK_RADIUS:=3.2 # exceeds sqrt(10), the exact coarse test below
var walker_grid: Dictionary={}
# The broad-phase membership survives between passes. A stationary pedestrian
# is already indexed, and only changed cells are written during a live move.
var indexed_bodies: Array[Node3D]=[]
var indexed_regions: Array[Rect2i]=[]
var indexed_poses:=PackedVector3Array()
var indexed_visible:=PackedByteArray()
var grid_active:=false
var grid_lookups:=0
var grid_candidates:=0
var completed := 0
var started := 0
var palette: Array[Color]=[Color("#577c85"),Color("#9b6550"),Color("#59715a"),Color("#9d9277"),Color("#53617d"),Color("#a87b81")]

func build(root: Node3D,roads,art) -> void:
	for junction in range(roads.nodes.size()):
		var center: Vector3=roads.nodes[junction]
		# Cross the vertical road on the interior side of the junction.
		var side:=1.0 if center.z<RoadNetwork.OUTER_AXIS-1.0 else -1.0
		var z:=center.z+side*(11.2 if RoadNetwork.wide_axis(center.z) else 7.3)
		# Continuous marked zebra crossing across both travel directions.
		art.crosswalk(root,center.x,z)
		for person in range(2):
			var body:=Node3D.new()
			body.name="Pedestrian_%02d"%people.size()
			root.add_child(body)
			var a:=Vector3(center.x-8.3,0.16,z-0.42+person*0.84)
			var b:=Vector3(center.x+8.3,0.16,z-0.42+person*0.84)
			if person==1:
				var temp:=a
				a=b
				b=temp
			body.position=a
			var shirt: StandardMaterial3D=art.material(palette[(junction+person*3)%palette.size()],0.92)
			var pants: StandardMaterial3D=art.material(Color("#343c42"),0.92)
			var skin: StandardMaterial3D=art.material([Color("#c3a088"),Color("#b38d70"),Color("#96745c")][(junction+person)%3],0.9)
			var shoes: StandardMaterial3D=art.material(Color("#252b30"),0.88)
			art.oval(body,Vector3(0,1.16,0),Vector3(0.43,0.63,0.28),shirt)
			art.oval(body,Vector3(0,1.61,0),Vector3(0.245,0.285,0.24),skin)
			art.oval(body,Vector3(0,1.73,0.025),Vector3(0.25,0.12,0.245),pants)
			var legs: Array[Node3D]=[]
			var arms: Array[Node3D]=[]
			for limb in [-1,1]:
				var leg:=Node3D.new()
				leg.position=Vector3(float(limb)*0.115,0.77,0)
				body.add_child(leg)
				legs.append(leg)
				art.taper(leg,Vector3(0,-0.29,0),0.092,0.063,0.60,pants)
				art.oval(leg,Vector3(0,-0.66,-0.055),Vector3(0.16,0.15,0.28),shoes)
				var arm:=Node3D.new()
				arm.position=Vector3(float(limb)*0.245,1.35,0)
				body.add_child(arm)
				arms.append(arm)
				art.taper(arm,Vector3(0,-0.15,0),0.063,0.052,0.30,shirt)
				art.oval(arm,Vector3(0,-0.34,0),Vector3(0.09,0.16,0.09),skin)
			var dir:=b-a
			body.rotation.y=atan2(-dir.x,-dir.z)
			bodies.append(body)
			people.append({"id":people.size(),"citizen_id":1000+people.size(),"junction":junction,"track":person,"body":body,"a":a,"b":b,"progress":0.0,"crossing":false,"ready":3.0+float((junction*7+person*17)%28),"arms":arms,"legs":legs})

func junction_blocked(node_id: int) -> bool:
	return active_nodes.has(node_id)

func point_clear(pos: Vector3,cars: Array[Dictionary],patrol: Node3D,vehicle_index=null) -> bool:
	if pos.distance_squared_to(patrol.position)<10.0 and Vehicle.footprint_hits_point(patrol.position,patrol.rotation.y,pos):
		return false
	var candidates: Array=cars if vehicle_index==null else vehicle_index.near(pos,cars,3.164)
	for c in candidates:
		if c["state"]=="impounded":
			continue
		var n:=c["node"] as Node3D
		if pos.distance_squared_to(n.position)<10.0 and Vehicle.footprint_hits_point(n.position,n.rotation.y,pos):
			return false
	return true

func path_clear(a: Vector3,b: Vector3,cars: Array[Dictionary],patrol: Node3D,vehicle_index=null) -> bool:
	# The enclosing sphere covers all 12 sampled points and their hit radius.
	# The active traffic grid only removes cars outside its bounding square;
	# retain the exact sphere, point and footprint checks and full-scan fallback.
	var center: Vector3=(a+b)*0.5
	var radius:=a.distance_to(b)*0.5+sqrt(10.0)+0.01
	var radius_sq:=radius*radius
	var candidates: Array=cars if vehicle_index==null else vehicle_index.near(center,cars,radius+0.001)
	var nearby: Array[Dictionary]=[]
	for c in candidates:
		if c["state"]!="impounded" and center.distance_squared_to((c["node"] as Node3D).position)<=radius_sq:
			nearby.append(c)
	for i in range(12):
		if not point_clear(a.lerp(b,float(i)/11.0),nearby,patrol):
			return false
	return true

# Freeze the lookup only between the pedestrian and vehicle passes. Outside
# that interval the callers see the live positions, including scene restores.
func reset_walker_index() -> void:
	walker_grid.clear()
	indexed_bodies.assign(bodies)
	indexed_regions.resize(bodies.size())
	indexed_regions.fill(Rect2i())
	indexed_poses.resize(bodies.size())
	indexed_visible.resize(bodies.size())
	indexed_visible.fill(0)

func walker_region(p: Vector3) -> Rect2i:
	var from:=Vector2i(floori((p.x-WALK_RADIUS)/WALK_CELL),floori((p.z-WALK_RADIUS)/WALK_CELL))
	var to:=Vector2i(floori((p.x+WALK_RADIUS)/WALK_CELL),floori((p.z+WALK_RADIUS)/WALK_CELL))
	return Rect2i(from,to-from+Vector2i.ONE)

func remove_walker(body: Node3D,region: Rect2i) -> void:
	for x in range(region.position.x,region.end.x):
		for z in range(region.position.y,region.end.y):
			var key:=Vector2i(x,z)
			var bucket: Array=walker_grid[key]
			bucket.erase(body)
			if bucket.is_empty(): walker_grid.erase(key)

func add_walker(body: Node3D,region: Rect2i) -> void:
	for x in range(region.position.x,region.end.x):
		for z in range(region.position.y,region.end.y):
			var key:=Vector2i(x,z)
			if not walker_grid.has(key): walker_grid[key]=[]
			walker_grid[key].append(body)

func begin_vehicle_pass() -> void:
	if indexed_bodies.size()!=bodies.size(): reset_walker_index()
	for i in range(bodies.size()):
		var body:=bodies[i]
		if indexed_bodies[i]!=body:
			# Uncommon replacement/reordering; rebuild before publishing this pass.
			reset_walker_index()
			begin_vehicle_pass()
			return
		var was_visible:=indexed_visible[i]!=0
		var visible:=is_instance_valid(body) and body.visible
		if not visible:
			if was_visible: remove_walker(body,indexed_regions[i])
			indexed_visible[i]=0
			continue
		var p:=body.position
		if was_visible and p==indexed_poses[i]: continue
		var previous:=indexed_regions[i]
		var next:=walker_region(p)
		if not was_visible or previous!=next:
			if was_visible: remove_walker(body,previous)
			add_walker(body,next)
		indexed_regions[i]=next
		indexed_poses[i]=p
		indexed_visible[i]=1
	grid_active=true

func end_vehicle_pass() -> void:
	# Unindexed calls deliberately use live actors, e.g. after profile restore.
	grid_active=false

func blocks_vehicle(pos: Vector3,angle: float) -> bool:
	var candidates: Array=bodies
	if grid_active:
		grid_lookups+=1
		var key:=Vector2i(floori(pos.x/WALK_CELL),floori(pos.z/WALK_CELL))
		if not walker_grid.has(key):
			return false
		candidates=walker_grid[key]
		grid_candidates+=candidates.size()
	for body: Node3D in candidates:
		if not body.visible:
			continue
		if pos.distance_squared_to(body.position)<10.0 and Vehicle.footprint_hits_point(pos,angle,body.position):
			return true
	return false

func walking_speed(person: Dictionary,weather_factor: float=1.0) -> float:
	if not varied_behavior:
		return WALK_SPEED
	return float(WALK_PROFILES[posmod(int(person.get("id",0)),3)])*clampf(weather_factor,0.80,1.0)

func crossing_wait(person: Dictionary) -> float:
	var base:=29.0+float((int(person["id"])*11+completed)%25)
	return base*float(WAIT_PROFILES[posmod(int(person["id"]),3)]) if varied_behavior else base

func priority_near_crossing(center: Vector3,units: Array[Node3D]) -> bool:
	for unit in units:
		if not is_instance_valid(unit):
			continue
		var delta:=center-unit.position
		var heading:=Vector3(-sin(unit.rotation.y),0,-cos(unit.rotation.y))
		if delta.length_squared()<784.0 and (delta.length_squared()<100.0 or delta.dot(heading)>0.0):
			return true
	return false

func startle(key: int,clock: float) -> void:
	for p in people:
		if p.citizen_id!=key or p.crossing: continue
		p["marker_startle_until"]=clock+3.0
		p.ready=maxf(float(p.ready),clock+3.2)
		break

func tick(dt: float,clock: float,roads,cars: Array[Dictionary],patrol: Node3D,priority_units: Array[Node3D]=[],weather_factor: float=1.0,vehicle_index=null) -> void:
	for person in people:
		var junction: int=person["junction"]
		var body:=person["body"] as Node3D
		if not body.visible and not bool(person["crossing"]):
			continue
		var a: Vector3=person["a"]
		var b: Vector3=person["b"]
		if not person["crossing"]:
			if person.has("marker_startle_until"):
				var remaining: float=float(person.marker_startle_until)-clock
				for arm in person.arms: (arm as Node3D).rotation.x=-0.88*clampf(remaining,0.0,1.0)
				if remaining<=0.0: person.erase("marker_startle_until")
			# Voluntary contact only on the sidewalk; never hold a crossing.
			if int(person["id"])==contact_id:
				continue
			if clock<float(person["ready"]):
				continue
			if not roads.junction_available(junction):
				continue
			# After a missed walk window, allow a delayed pedestrian to use
			# a free crossing on the next red. Never extend an occupied wave.
			if not roads.walk_start(junction,clock):
				if clock-float(person["ready"])<1.5*RoadNetwork.SIGNAL_CYCLE or junction_blocked(junction) or roads.green(junction,0,clock):
					continue
			if varied_behavior and priority_near_crossing((a+b)*0.5,priority_units):
				priority_deferrals+=1
				person["ready"]=clock+0.65
				continue
			if not path_clear(a,b,cars,patrol,vehicle_index):
				continue
			person["crossing"]=true
			person["progress"]=0.0
			active_nodes[junction]=int(active_nodes.get(junction,0)) | (1<<int(person.get("track",int(person["id"])%2)))
			started+=1
		var segment_length:=a.distance_to(b)
		var progress:=minf(segment_length,float(person["progress"])+dt*walking_speed(person,weather_factor))
		var candidate:=a.lerp(b,progress/segment_length)
		if (is_instance_valid(player_body) and candidate.distance_squared_to(player_body.position)<0.56*0.56 and candidate.distance_squared_to(player_body.position)<=body.position.distance_squared_to(player_body.position)) or not point_clear(candidate,cars,patrol,vehicle_index):
			for limb in person["legs"]:
				(limb as Node3D).rotation.x=0.0
			for limb in person["arms"]:
				(limb as Node3D).rotation.x=0.0
			continue
		person["progress"]=progress
		body.position=candidate
		var direction:=b-a
		body.rotation.y=atan2(-direction.x,-direction.z)
		var swing:=sin(progress*7.5)*0.48
		var legs: Array=person["legs"]
		var arms: Array=person["arms"]
		for i in range(2):
			(legs[i] as Node3D).rotation.x=swing if i==0 else -swing
			(arms[i] as Node3D).rotation.x=-swing if i==0 else swing
		if progress>=segment_length-0.0001:
			person["crossing"]=false
			person["a"]=b
			person["b"]=a
			person["progress"]=0.0
			# Space out repeat crossings; alternating walkers can use the same zebra.
			person["ready"]=clock+crossing_wait(person)
			active_nodes[junction]=int(active_nodes[junction]) & ~(1<<int(person.get("track",int(person["id"])%2)))
			if int(active_nodes[junction])==0:
				active_nodes.erase(junction)
			completed+=1
			for i in range(2):
				(legs[i] as Node3D).rotation.x=0.0
				(arms[i] as Node3D).rotation.x=0.0

func validate(roads) -> int:
	var expected: int=roads.nodes.size()*2
	assert(people.size()==expected and bodies.size()==expected)
	var checks:=1
	for person in people:
		var a: Vector3=person["a"]
		var b: Vector3=person["b"]
		var body:=person["body"] as Node3D
		assert(absf(a.distance_to(b)-16.6)<0.01)
		assert(body.position.distance_to(a.lerp(b,float(person["progress"])/16.6))<0.02)
		checks+=2
		if person["crossing"]:
			var node_id: int=person["junction"]
			assert((int(active_nodes.get(node_id,0)) & (1<<int(person.get("track",int(person["id"])%2))))!=0)
			assert(roads.junction_available(node_id))
			checks+=2
	return checks
