extends RefCounted
# 7 x 5 connected junctions; original 25 node IDs and 96 edge IDs retained. Sampled
# Bezier intersection connectors, measured by arc length.
const SIGNAL_CYCLE:=30.0
const NS_END:=11.0
const EW_START:=14.0
const EW_END:=28.0
const WALK_END:=15.0
const GRID := 84.0
const AXES := [-252.0,-168.0,-84.0,0.0,84.0,168.0,252.0]
const Z_AXES := [-168.0,-84.0,0.0,84.0,168.0]
const SEGMENTS := [-210.0,-126.0,-42.0,42.0,126.0,210.0]
const Z_SEGMENTS := [-126.0,-42.0,42.0,126.0]
const MAP_BOUND := 264.0
const Z_BOUND := 180.0
const OUTER_AXIS := 168.0
const OUTER_LANE := 6.55
const JUNCTION_COUNT := 35
const EDGE_COUNT := 140
const CIVILIAN_COUNT := 48
const CUT := 10.5
const LANE := 3.25
const GAP := 8.0
var nodes: Array[Vector3]=[]
var edges: Array[Dictionary]=[]
var outgoing: Dictionary={}
var connectors: Dictionary={}
# Immutable directed adjacency, built once; consumers must not mutate it.
var lane_choices: Array=[]
var owners: Dictionary={}
# Only the occupied regulator island uses alternate left turns. Ordinary trips
# retain their verified geometry and timing. Never switch a moving car's path.
var regulator_originals: Dictionary={}
var parallel_lanes: Dictionary={}
var manual_node := -1
var manual_axis := -1
var manual_ready := 0.0

func set_manual(node: int,axis: int,clock: float) -> bool:
	if node<0 or node>=nodes.size() or axis < -1 or axis>1:
		return false
	if manual_node!=node:
		if owners.has(node):
			return false
		clear_manual()
		activate_regulator_curves(node)
	if manual_node!=node or manual_axis!=axis:
		manual_node=node
		manual_axis=axis
		manual_ready=clock+2.0
	return true

func activate_regulator_curves(node: int) -> void:
	if regulator_originals.has(node):
		return
	var old: Dictionary={}
	for incoming in edges:
		if int(incoming["to"])!=node: continue
		for next in choices(int(incoming["id"])):
			var dest: Dictionary=edges[next]
			if posmod(int(dest["dir"])-int(incoming["dir"]),4)!=3: continue
			var key:=connector_key(int(incoming["id"]),next)
			old[key]=connectors[key]
			connectors[key]=make_connector(incoming,dest,true)
	regulator_originals[node]=old

func restore_regulator_curves(node: int) -> void:
	if not regulator_originals.has(node) or owners.has(node):
		return
	var old: Dictionary=regulator_originals[node]
	for key in old: connectors[key]=old[key]
	regulator_originals.erase(node)

func clear_manual() -> void:
	restore_regulator_curves(manual_node)
	manual_node=-1
	manual_axis=-1
	manual_ready=0.0

static func road_distance(v: float) -> float:
	return absf(v-clampf(roundf(v/GRID),-3.0,3.0)*GRID)

static func wide_axis(z: float) -> bool:
	return absf(z)>126.0

static func horizontal_limit(z: float) -> float:
	return 12.25 if wide_axis(z) else 9.25

static func corridor(pos: Vector2,extra: float=0.0) -> bool:
	return absf(pos.x)<=MAP_BOUND and absf(pos.y)<=Z_BOUND and (road_distance(pos.x)<=9.25+extra or road_distance(pos.y)<=horizontal_limit(pos.y)+extra)

# Entire object footprint, including the crown, must be outside both
# intersecting road corridors. Do not rely on its distance to just one street.
static func roadside_clear(pos: Vector3,radius: float) -> bool:
	return absf(pos.x)+radius<=MAP_BOUND and absf(pos.z)+radius<=Z_BOUND and not corridor(Vector2(pos.x,pos.z),radius)

static func district(pos: Vector3) -> String:
	if pos.x < -180.0:
		return "Западный округ"
	if pos.x > 180.0:
		return "Восточный округ"
	if absf(pos.x)<=84.0 and absf(pos.z)<=84.0:
		return "Центр"
	if absf(pos.x)>absf(pos.z):
		return "Западный парк" if pos.x<0.0 else "Деловой район"
	return "Северный жилой район" if pos.z<0.0 else "Южная промзона"

func approach_cut(node_id: int,dir: int) -> float:
	return 14.5 if dir%2==0 and wide_axis(nodes[node_id].z) else CUT

func direction_vector(d: int) -> Vector3:
	match d:
		0: return Vector3(0,0,-1)
		1: return Vector3(1,0,0)
		2: return Vector3(0,0,1)
		_: return Vector3(-1,0,0)

func right_vector(d: int) -> Vector3:
	var forward:=direction_vector(d)
	return Vector3(-forward.z,0,forward.x)

func heading(d: int) -> float:
	return -float(d)*PI/2.0

func add_lane(from_id: int,to_id: int,d: int,lane: int) -> void:
	var forward:=direction_vector(d)
	var right:=right_vector(d)*(OUTER_LANE if lane==1 else LANE)
	var start:=nodes[from_id]+forward*approach_cut(from_id,d)+right
	var finish:=nodes[to_id]-forward*approach_cut(to_id,d)+right
	var id:=edges.size()
	edges.append({"id":id,"from":from_id,"to":to_id,"dir":d,"lane":lane,"start":start,"end":finish,"length":start.distance_to(finish)})
	outgoing[from_id].append(id)

func prepare() -> void:
	clear_manual()
	nodes.clear()
	edges.clear()
	outgoing.clear()
	connectors.clear()
	lane_choices.clear()
	owners.clear()
	regulator_originals.clear()
	parallel_lanes.clear()
	# Preserve core node/edge indexes for saved assumptions and regression fixtures.
	for z in range(-1,2):
		for x in range(-1,2):
			nodes.append(Vector3(x*GRID,0,z*GRID))
	for z in range(-2,3):
		for x in range(-2,3):
			if absi(x)<=1 and absi(z)<=1:
				continue
			nodes.append(Vector3(x*GRID,0,z*GRID))
	for z in range(-2,3):
		for x in [-3,3]:
			nodes.append(Vector3(x*GRID,0,z*GRID))
	for from_id in range(nodes.size()):
		outgoing[from_id]=[]
	# Build old primary lanes and old twins first, then append expansion lanes.
	for stage in range(2):
		var first_edge:=edges.size()
		for phase: int in (range(2) if stage==0 else range(2,3)):
			for from_id in range(nodes.size()):
				for d in range(4):
					var target:=nodes[from_id]+direction_vector(d)*GRID
					var to_id:=nodes.find(target)
					if to_id<0:
						continue
					var core:=from_id<9 and to_id<9
					var expansion:=from_id>=25 or to_id>=25
					if (phase==0 and not core) or (phase==1 and (core or expansion)) or (phase==2 and not expansion):
						continue
					add_lane(from_id,to_id,d,0)
		var primary_end:=edges.size()
		for i in range(first_edge,primary_end):
			var e: Dictionary=edges[i]
			if int(e["dir"])%2==1 and wide_axis(nodes[int(e["from"])].z):
				add_lane(int(e["from"]),int(e["to"]),int(e["dir"]),1)
				var twin:=edges.size()-1
				parallel_lanes[i]=twin
				parallel_lanes[twin]=i
	for e in edges:
		var options: Array[int]=[]
		for next_id in outgoing[e["to"]]:
			var next: Dictionary=edges[int(next_id)]
			if next["to"]==e["from"]:
				continue
			var key:=connector_key(int(e["id"]),int(next_id))
			connectors[key]=make_connector(e,next)
			options.append(int(next_id))
		lane_choices.append(options)

func parallel(edge_id: int) -> int:
	return int(parallel_lanes.get(edge_id,-1))

static func occupies(c: Dictionary,edge_id: int) -> bool:
	return c["state"]!="impounded" and not bool(c["turning"]) and (int(c["edge"])==edge_id or int(c.get("change_to",-1))==edge_id)

func connector_key(incoming: int, outgoing_id: int) -> int:
	return incoming*1000+outgoing_id

func make_connector(in_edge: Dictionary,out_edge: Dictionary,protect_island: bool=false) -> Dictionary:
	var a: Vector3=in_edge["end"]
	var b: Vector3=out_edge["start"]
	var v1:=direction_vector(int(in_edge["dir"]))
	var v2:=direction_vector(int(out_edge["dir"]))
	var handle:=7.0 if in_edge["dir"]==out_edge["dir"] else 9.0
	# A long left-turn handle previously cut through the regulator's marked island.
	# Keep endpoint positions/headings and cached topology; bend left turns earlier.
	if protect_island:
		handle=2.25
	var c1:=a+v1*handle
	var c2:=b-v2*handle
	var pts:=PackedVector3Array()
	var arc:=PackedFloat32Array()
	var length:=0.0
	for i in range(33):
		var t:=float(i)/32.0
		var u:=1.0-t
		var pt:=a*u*u*u+c1*3.0*u*u*t+c2*3.0*u*t*t+b*t*t*t
		if i>0:
			length+=pts[i-1].distance_to(pt)
		pts.append(pt)
		arc.append(length)
	return {"points":pts,"arc":arc,"length":length}

func choices(edge_id: int) -> Array[int]:
	return lane_choices[edge_id]

func route_next(edge_id: int, seed: int) -> int:
	var options:=choices(edge_id)
	if options.is_empty():
		return -1
	return options[posmod(seed,options.size())]

func edge_pose(id: int, s: float) -> Dictionary:
	var e:=edges[id]
	return {"position":(e["start"] as Vector3).lerp(e["end"],clampf(s/float(e["length"]),0.0,1.0)),"yaw":heading(int(e["dir"]))}

func connector_pose(incoming: int,outgoing_id: int,s: float) -> Dictionary:
	var c: Dictionary=connectors[connector_key(incoming,outgoing_id)]
	var pts: PackedVector3Array=c["points"]
	var arc: PackedFloat32Array=c["arc"]
	var d:=clampf(s,0.0,float(c["length"]))
	var i:=1
	while i<arc.size()-1 and arc[i]<d:
		i+=1
	var t:=clampf((d-arc[i-1])/maxf(0.001,arc[i]-arc[i-1]),0.0,1.0)
	var tangent: Vector3=(pts[i]-pts[i-1]).normalized()
	return {"position":pts[i-1].lerp(pts[i],t),"yaw":atan2(-tangent.x,-tangent.z)}

func signal_phase(node: int,clock: float) -> float:
	# Stagger phases across the network. One junction owner at a time.
	var shift:=float(node%3)*3.0+float(node/3)*1.1 if node<9 else float(node%5)*3.0+float(node/5)*1.1
	return fmod(clock+shift,SIGNAL_CYCLE)

func green(node: int,d: int,clock: float) -> bool:
	if node==manual_node:
		return manual_axis>=0 and clock>=manual_ready and d%2==manual_axis
	var phase:=signal_phase(node,clock)
	return (d%2==0 and phase<NS_END) or (d%2==1 and phase>=EW_START and phase<EW_END)

# Pair of light axes for renderer. Keep green() for movement decisions
# and use the same phase inequalities, including manual/all-red holds.
func green_mask(node: int,clock: float) -> int:
	if node==manual_node:
		return (1 << manual_axis) if manual_axis>=0 and clock>=manual_ready else 0
	var phase:=signal_phase(node,clock)
	if phase<NS_END: return 1
	if phase>=EW_START and phase<EW_END: return 2
	return 0

func seconds_to_green(node: int,d: int,clock: float) -> float:
	if node==manual_node:
		return maxf(0.0,manual_ready-clock) if d%2==manual_axis else SIGNAL_CYCLE
	if green(node,d,clock):
		return 0.0
	var start:=0.0 if d%2==0 else EW_START
	return fposmod(start-signal_phase(node,clock),SIGNAL_CYCLE)

func walk_start(node: int,clock: float) -> bool:
	if node==manual_node:
		return false
	var phase:=signal_phase(node,clock)
	return phase>=NS_END and phase<WALK_END

func junction_available(node: int) -> bool:
	return not owners.has(node)

func reserve(node: int, car_id: int) -> void:
	owners[node]=car_id

func release(node: int,car_id: int) -> void:
	if int(owners.get(node,-1))==car_id:
		owners.erase(node)
		if node!=manual_node:
			restore_regulator_curves(node)

func validate() -> int:
	assert(nodes.size()==JUNCTION_COUNT)
	assert(edges.size()==EDGE_COUNT)
	var extra_lanes:=0
	for e in edges:
		if int(e["lane"])==1:
			extra_lanes+=1
	assert(extra_lanes==24 and parallel_lanes.size()==48)
	for id in parallel_lanes:
		assert(parallel(parallel(int(id)))==int(id))
	var checks:=2
	for e in edges:
		var options:=choices(int(e["id"]))
		assert(not options.is_empty())
		checks+=1
		for option in options:
			var next:=edges[option]
			var con: Dictionary=connectors[connector_key(int(e["id"]),option)]
			assert(e["to"]==next["from"])
			assert(e["from"]!=next["to"])
			var start:=connector_pose(int(e["id"]),option,0.0)
			var finish:=connector_pose(int(e["id"]),option,float(con["length"]))
			assert((start["position"] as Vector3).distance_to(e["end"])<0.01)
			assert((finish["position"] as Vector3).distance_to(next["start"])<0.01)
			checks+=4
	# Every directed lane reaches every other lane without a U-turn.
	for e in edges:
		var visited: Dictionary={int(e["id"]):true}
		var queue: Array[int]=[int(e["id"])]
		while not queue.is_empty():
			var id:=int(queue.pop_front())
			for n in choices(id):
				if not visited.has(n):
					visited[n]=true
					queue.append(n)
		assert(visited.size()==edges.size())
		checks+=1
	return checks
