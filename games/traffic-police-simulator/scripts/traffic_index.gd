extends RefCounted
# Exact broad phase. Only valid during the sequential traffic update.
# Keep straddling vehicles in both lane buckets; spatial buckets use live poses.
const CELL := 12.0
var lanes: Dictionary={}
var cells: Dictionary={}
var active := false
var spatial_candidates := 0
var full_scan_equivalent := 0
var lane_candidates := 0
var lane_full_equivalent := 0
var rebuilds := 0

func cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))

func put(bucket: Dictionary,key: Variant,c: Dictionary) -> void:
	if not bucket.has(key):
		bucket[key]=[]
	var items: Array=bucket[key]
	items.append(c)

func drop(bucket: Dictionary,key: Variant,c: Dictionary) -> void:
	if not bucket.has(key):
		return
	var items: Array=bucket[key]
	items.erase(c)
	if items.is_empty():
		bucket.erase(key)

func insert(c: Dictionary) -> void:
	if c["state"]=="impounded":
		return
	var node:=c["node"] as Node3D
	put(cells,cell(node.position),c)
	if not bool(c["turning"]):
		var edge_id:=int(c["edge"])
		put(lanes,edge_id,c)
		var to_id:=int(c.get("change_to",-1))
		if to_id>=0 and to_id!=edge_id:
			put(lanes,to_id,c)

func erase(c: Dictionary) -> void:
	if c["state"]=="impounded":
		return
	var node:=c["node"] as Node3D
	drop(cells,cell(node.position),c)
	if not bool(c["turning"]):
		drop(lanes,int(c["edge"]),c)
		var to_id:=int(c.get("change_to",-1))
		if to_id>=0 and to_id!=int(c["edge"]):
			drop(lanes,to_id,c)

func begin(cars: Array[Dictionary]) -> void:
	lanes.clear()
	cells.clear()
	active=true
	rebuilds+=1
	for c in cars:
		insert(c)

func finish() -> void:
	active=false
	lanes.clear()
	cells.clear()

func on_lane(edge_id: int,cars: Array[Dictionary]) -> Array:
	if not active:
		return cars
	var items: Array=lanes.get(edge_id,[])
	lane_candidates+=items.size()
	lane_full_equivalent+=cars.size()
	return items

func near(pos: Vector3,cars: Array[Dictionary]) -> Array:
	if not active:
		return cars
	# Radius of every caller is <=6m. Nine 12m cells cover the full circle.
	var origin:=cell(pos)
	var result: Array=[]
	for x in range(-1,2):
		for z in range(-1,2):
			var key:=origin+Vector2i(x,z)
			if cells.has(key):
				result.append_array(cells[key])
	spatial_candidates+=result.size()
	full_scan_equivalent+=cars.size()
	return result
