extends RefCounted
# 3 x 3 connected junctions. Directed right-hand lanes and sampled
# Bezier intersection connectors, measured by arc length.
const GRID := 84.0
const CUT := 10.5
const LANE := 3.25
const GAP := 8.0
var nodes: Array[Vector3]=[]
var edges: Array[Dictionary]=[]
var outgoing: Dictionary={}
var connectors: Dictionary={}
var owners: Dictionary={}

static func road_distance(v: float) -> float:
	return minf(absf(v),absf(absf(v)-GRID))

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

func prepare() -> void:
	for z in range(3):
		for x in range(3):
			nodes.append(Vector3((x-1)*GRID,0,(z-1)*GRID))
	for from_id in range(nodes.size()):
		outgoing[from_id]=[]
		for d in range(4):
			var target:=nodes[from_id]+direction_vector(d)*GRID
			var to_id:=nodes.find(target)
			if to_id<0:
				continue
			var forward:=direction_vector(d)
			var right:=right_vector(d)*LANE
			var start:=nodes[from_id]+forward*CUT+right
			var finish:=nodes[to_id]-forward*CUT+right
			var id:=edges.size()
			edges.append({"id":id,"from":from_id,"to":to_id,"dir":d,"start":start,"end":finish,"length":start.distance_to(finish)})
			outgoing[from_id].append(id)
	for edge in edges:
		for next_id in outgoing[edge["to"]]:
			var next: Dictionary=edges[int(next_id)]
			if next["to"]==edge["from"]:
				continue
			var key:=connector_key(int(edge["id"]),int(next_id))
			connectors[key]=make_connector(edge,next)

func connector_key(incoming: int, outgoing_id: int) -> int:
	return incoming*100+outgoing_id

func make_connector(in_edge: Dictionary,out_edge: Dictionary) -> Dictionary:
	var a: Vector3=in_edge["end"]
	var b: Vector3=out_edge["start"]
	var v1:=direction_vector(int(in_edge["dir"]))
	var v2:=direction_vector(int(out_edge["dir"]))
	var handle:=7.0 if in_edge["dir"]==out_edge["dir"] else 9.0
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
	var edge:=edges[edge_id]
	var result: Array[int]=[]
	for id in outgoing[edge["to"]]:
		if edges[int(id)]["to"]!=edge["from"]:
			result.append(int(id))
	return result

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

func green(node: int,d: int,clock: float) -> bool:
	# Stagger phases across the network. One junction owner at a time.
	var phase:=fmod(clock+float(node%3)*3.0+float(node/3)*1.1,30.0)
	return (d%2==0 and phase<12.0) or (d%2==1 and phase>=15.0 and phase<27.0)

func junction_available(node: int) -> bool:
	return not owners.has(node)

func reserve(node: int, car_id: int) -> void:
	owners[node]=car_id

func release(node: int,car_id: int) -> void:
	if int(owners.get(node,-1))==car_id:
		owners.erase(node)

func validate() -> int:
	assert(nodes.size()==9)
	assert(edges.size()==24)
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
