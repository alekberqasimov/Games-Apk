extends RefCounted
# Events are attached to real intersections, patrol lanes and existing social plazas.
# Never add a road blocker, new crossing walker or a second timer to the same district.
const DISTRICT_COOLDOWN:=86.0
const CATALOG := [
	{"kind":"queue","spot":Vector3(0,0,0),"name":"Пробка на Центральном перекрёстке","duration":36.0},
	{"kind":"market","spot":Vector3(-10.7,0.16,-66),"name":"Покупатели собрались у рынка","duration":32.0,"zone":2},
	{"kind":"stop","spot":Vector3(10.8,0.16,39),"name":"Люди собрались на остановке","duration":32.0,"zone":1},
	{"kind":"patrol","spot":Vector3(-168,0,84),"name":"Экипаж выехал в Западный парк","duration":44.0},
	{"kind":"alley","spot":Vector3(10.8,0.16,-53),"name":"Люди собрались в аллее","duration":34.0,"zone":3},
	{"kind":"queue","spot":Vector3(168,0,0),"name":"Пробка у восточной развязки","duration":36.0}
]
var g
var clock:=0.0
var next_check:=15.0
var cursor:=0
var running: Dictionary={}
var blocked_until: Dictionary={}
var jam_nodes: Dictionary={}
var ambient_units: Dictionary={}
var marker_count:=0
var last_event: Dictionary={}
var pulse:=0.0

func setup(game) -> void: g=game

func choose_junction(p: Vector3) -> int:
	var nearest:=-1
	var score:=INF
	for id in range(g.roads.nodes.size()):
		var q: float=g.roads.nodes[id].distance_squared_to(p)
		if q<score: score=q; nearest=id
	return nearest

func queue_pressure(c: Dictionary) -> float:
	if jam_nodes.is_empty() or c.turning or c.has("service_role") or c.get("fleeing",false): return 1.0
	var e: Dictionary=g.roads.edges[int(c.edge)]
	if not jam_nodes.has(int(e.to)) or float(e.length)-float(c.s)>32.0: return 1.0
	return 0.48 if g.roads.manual_node!=int(e.to) else 0.84

func try_start(index: int) -> bool:
	if index<0 or index>=CATALOG.size() or running.size()>=2: return false
	var preset: Dictionary=CATALOG[index]
	var location: Vector3=preset.spot
	var district: String=g.RoadNetwork.district(location)
	if running.has(district) or clock<float(blocked_until.get(district,0.0)): return false
	var info:=preset.duplicate()
	info["district"]=district
	info["until"]=clock+float(preset.duration)
	info["junction"]=-1
	match String(info.kind):
		"queue":
			var junction:=choose_junction(location)
			if junction<0 or g.roads.manual_node==junction: return false
			jam_nodes[junction]=district
			info.junction=junction
			# Put the label and lamps on the pavement, never in the intersection.
			location=g.roads.nodes[junction]+Vector3(10.3,0,10.3)
		"patrol":
			if not send_patrol(info): return false
		_:
			if g.social.begin_gathering(int(info.zone),String(info.kind))<2: return false
	var node:=Node3D.new()
	node.name="District_"+String(info.kind)
	node.position=location
	g.add_child(node)
	var label: Label3D=g.taxi.label3(node,String(info.name),Vector3(0,2.15,0),0.005,Color("#ffe0a2"))
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=76.0
	if info.kind=="queue":
		var dot: Material=g.art.material(Color("#da953a"),0.47,0.0,0.8)
		g.art.oval(node,Vector3(0,0.89,0),Vector3(0.26,0.29,0.26),dot)
		g.art.cube(node,Vector3(0,0.37,0),Vector3(0.12,0.74,0.12),g.art.material(Color("#303a45"),0.69))
	info["marker"]=node
	running[district]=info
	last_event=info.duplicate()
	marker_count+=1
	return true

func send_patrol(info: Dictionary) -> bool:
	var goal: int=-1
	var score:=INF
	var point: Vector3=info.spot
	for e in g.roads.edges:
		var q: float=Vector3(e.end).distance_squared_to(point)
		if q<score: score=q; goal=int(e.id)
	if goal<0: return false
	for id in g.ambient_patrol_ids:
		var c: Dictionary=g.cars[id]
		if ambient_units.has(id) or g.crew_radio_jobs.has(id) or g.transfers.jobs.has(id) or g.escort_unit_id==id or c.turning or c.state!="drive" or int(c.get("change_to",-1))>=0: continue
		var body: Node3D=c.node
		if body.position.distance_squared_to(point)>220.0*220.0: continue
		info["unit"]=id
		info["old_goals"]=(c.patrol_goals as Array).duplicate()
		info["origin"]=body.position
		ambient_units[id]=String(info.district)
		c.patrol_goals=[goal]
		c.patrol_goal_index=0
		c.next_edge=-1
		var rig:=Node3D.new()
		rig.name="MovingEventBeacon"
		body.add_child(rig)
		var red: StandardMaterial3D=g.art.material(Color("#ec4551"),0.52,0.0,0)
		var blue: StandardMaterial3D=g.art.material(Color("#498efa"),0.52,0.0,0)
		red=red.duplicate()
		blue=blue.duplicate()
		g.art.cube(rig,Vector3(-0.27,2.16,0),Vector3(0.39,0.12,0.28),red)
		g.art.cube(rig,Vector3(0.27,2.16,0),Vector3(0.39,0.12,0.28),blue)
		info["lights"]=rig
		info["red"]=red
		info["blue"]=blue
		return true
	return false

func settle(district: String) -> void:
	if not running.has(district): return
	var info: Dictionary=running[district]
	match String(info.kind):
		"queue": jam_nodes.erase(int(info.junction))
		"patrol":
			var key: int=info.unit
			ambient_units.erase(key)
			if key<g.cars.size() and key!=g.escort_unit_id and not g.crew_radio_jobs.has(key) and not g.transfers.jobs.has(key):
				g.restore_radio_unit(key,{"goals":info.old_goals})
			if is_instance_valid(info.lights): info.lights.queue_free()
		_: g.social.end_gathering(int(info.zone))
	if is_instance_valid(info.marker): info.marker.queue_free()
	running.erase(district)
	blocked_until[district]=clock+DISTRICT_COOLDOWN

func closest(point: Vector3) -> Dictionary:
	var result: Dictionary={}
	var distance:=135.0*135.0
	for event in running.values():
		var d: float=Vector3(event.spot).distance_squared_to(point)
		if d<distance: result=event; distance=d
	return result

func active_jam(point: Vector3) -> int:
	var result:=-1
	var distance:=125.0*125.0
	for id in jam_nodes:
		var d: float=g.roads.nodes[id].distance_squared_to(point)
		if d<distance: distance=d; result=int(id)
	return result

func relieve(node: int) -> void:
	if jam_nodes.has(node): settle(String(jam_nodes[node]))

func tick(dt: float,automatic: bool=true) -> void:
	clock+=dt
	pulse=fposmod(pulse+dt,0.8)
	for key in running.keys():
		var row: Dictionary=running[key]
		if clock>=float(row.until): settle(String(key))
		elif row.kind=="patrol":
			row.red.emission_energy_multiplier=3.3 if pulse<0.40 else 0.0
			row.blue.emission_energy_multiplier=3.3 if pulse>=0.40 else 0.0
			if is_instance_valid(row.marker): row.marker.position=g.cars[row.unit].node.position
	if not automatic or clock<next_check: return
	next_check=clock+12.0
	if g.indoors or running.size()>=2: return
	for n in range(CATALOG.size()):
		var index:=posmod(n+cursor,CATALOG.size())
		if g.officer.position.distance_squared_to(CATALOG[index].spot)>160.0*160.0: continue
		if try_start(index):
			cursor=posmod(index+1,CATALOG.size())
			next_check=clock+23.0
			return
