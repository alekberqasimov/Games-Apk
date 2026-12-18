extends RefCounted
# Events are attached to real intersections, patrol lanes and existing social plazas.
# Only the rare collision may temporarily occupy one lane of a divided avenue.
# There is never a second event timer in the same district.
const DISTRICT_COOLDOWN:=86.0
const CRASH_DISTRICT_COOLDOWN:=120.0
const CRASH_DURATION:=24.0
const CRASH_MAX_GAP:=25.5
const CRASH_CITY_INTERVAL:=175.0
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
var next_crash_check:=75.0
var crash_district:=""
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
	if c.turning or c.has("service_role") or c.get("fleeing",false): return 1.0
	if not crash_district.is_empty():
		var crash: Dictionary=running[crash_district]
		var gap:=float(crash.rear_s)-float(c.s)
		if c.edge==crash.edge and gap>0.0 and gap<30.0: return 0.66
	if jam_nodes.is_empty(): return 1.0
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

func crash_edge(edge: int) -> bool:
	return not crash_district.is_empty() and int(running[crash_district].edge)==edge

func crash_witness(position: Vector3,forward: Vector3,right: Vector3) -> Vector3:
	# The witness starts and stays off every lane, forecourt and crossing.
	for advance in [0.0,2.5,-2.5,5.0,-5.0,7.5,-7.5]:
		# Near the map edge the driving side has no shoulder: the
		# witness can be staged on the opposite real sidewalk instead.
		for offset in [4.1,5.0,6.2,7.5,8.7,10.1,11.3,12.5,-12.5,-14.5,-16.0,-17.5,-19.0,-20.5,-22.0]:
			var point:=position+forward*float(advance)+right*float(offset)
			point.y=0.16
			if not g.RoadNetwork.roadside_clear(point,0.55) or not g.city_space.foot_open(point,0.55): continue
			if g.parking.infrastructure(point,1.1) or point.distance_squared_to(g.officer.position)<1.6*1.6: continue
			if not g.foot_body_clear(point,point): continue
			var clear:=true
			for row in g.social.ZONES:
				if (row.inside as Rect2).grow(1.4).has_point(Vector2(point.x,point.z)):
					clear=false
					break
			if not clear: continue
			for pedestrian in g.population.people:
				if point.distance_squared_to(pedestrian.a)<4.0*4.0 or point.distance_squared_to(pedestrian.b)<4.0*4.0:
					clear=false
					break
			if clear: return point
	return Vector3.INF

func passing_lane_open(edge: int) -> bool:
	var parallel: int=g.roads.parallel(edge)
	if parallel<0: return false
	for car in g.cars:
		if int(car.edge)==parallel and not car.turning and car.state not in ["drive","impounded"]:
			return false
	return true

func select_crash() -> Dictionary:
	if g.indoors or running.size()>=2 or not crash_district.is_empty(): return {}
	var best:=145.0*145.0
	var result: Dictionary={}
	for front_id in range(g.cars.size()):
		if not g.incident_candidate(front_id): continue
		var front: Dictionary=g.cars[front_id]
		var edge: Dictionary=g.roads.edges[int(front.edge)]
		if not passing_lane_open(int(front.edge)): continue
		if g.roads.manual_node in [edge.from,edge.to] or jam_nodes.has(edge.from) or jam_nodes.has(edge.to): continue
		var position: Vector3=front.node.position
		var distance: float=position.distance_squared_to(g.officer.position)
		if distance>=best or distance<16.0*16.0 or position.distance_squared_to(g.patrol_car.position)<11.0*11.0: continue
		var district: String=g.RoadNetwork.district(position)
		if running.has(district) or clock<float(blocked_until.get(district,0.0)): continue
		if g.dispatch.active() and g.RoadNetwork.district(g.cars[g.dispatch.target].node.position)==district: continue
		for rear_id in range(g.cars.size()):
			if rear_id==front_id or not g.incident_candidate(rear_id): continue
			var rear: Dictionary=g.cars[rear_id]
			if rear.edge!=front.edge: continue
			var gap:=float(front.s)-float(rear.s)
			if gap<g.GAP+1.0 or gap>CRASH_MAX_GAP: continue
			var midpoint:=position.lerp(rear.node.position,0.5)
			if g.RoadNetwork.district(midpoint)!=district: continue
			var forward: Vector3=g.roads.direction_vector(int(edge.dir))
			var right: Vector3=g.roads.right_vector(int(edge.dir))
			var witness:=crash_witness(midpoint,forward,right)
			if not witness.is_finite(): continue
			best=distance
			result={"kind":"crash","district":district,"spot":midpoint,"until":clock+CRASH_DURATION,
				"front":front_id,"rear":rear_id,"edge":int(front.edge),"rear_s":float(rear.s),"witness_pos":witness}
			break
	return result

func try_crash() -> bool:
	var row:=select_crash()
	if row.is_empty(): return false
	var marker:=Node3D.new()
	marker.name="DistrictTwoCarCollision"
	g.add_child(marker)
	marker.position=row.witness_pos
	var label: Label3D=g.taxi.label3(marker,"ДТП · 2 АВТО",Vector3(0,2.07,0),0.0065,Color("#ffdc9d"))
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=64.0
	row["marker"]=marker
	row["label"]=label
	var actor: Dictionary=g.social.make_guest(35,false)
	var witness: Node3D=actor.node
	witness.name="CollisionWitness"
	witness.position=row.witness_pos
	var look_delta: Vector3=Vector3(row.spot)-witness.position
	witness.rotation.y=atan2(-look_delta.x,-look_delta.z)
	(actor.arms[0] as Node3D).rotation.x=-0.55
	row["witness"]=witness
	g.moving_contacts.append(witness)
	var front: Dictionary=g.cars[int(row.front)]
	var rear: Dictionary=g.cars[int(row.rear)]
	for c: Dictionary in [front,rear]:
		c.state="incident"
		c.speed=0.0
	# Bent dark trim attached inside the existing collision footprint. No loose road props.
	var damage:=Node3D.new()
	damage.name="FictionalBumperDamage"
	rear.node.add_child(damage)
	var shadow: Material=g.art.material(Color("#23262b"),0.88)
	var frame: Material=g.art.material(Color("#9f6752"),0.72)
	var bent: Node3D=g.art.cube(damage,Vector3(-0.45,0.54,-2.12),Vector3(0.82,0.19,0.11),shadow)
	bent.rotation.z=0.24
	var trim: Node3D=g.art.cube(damage,Vector3(0.33,0.60,-2.17),Vector3(0.51,0.11,0.14),frame)
	trim.rotation.z=-0.16
	row["damage"]=damage
	var amber: StandardMaterial3D=g.art.material(Color("#ff9438"),0.48,0.0,1.8).duplicate()
	g.art.cube(damage,Vector3(-0.78,0.62,-2.12),Vector3(0.17,0.065,0.08),amber)
	g.art.cube(damage,Vector3(0.78,0.62,-2.12),Vector3(0.17,0.065,0.08),amber)
	row["amber"]=amber
	crash_district=String(row.district)
	running[crash_district]=row
	last_event=row.duplicate()
	marker_count+=1
	return true

func add_contacts(contacts: Array[Node3D]) -> void:
	if crash_district.is_empty(): return
	var witness: Node3D=running[crash_district].witness
	if is_instance_valid(witness) and witness.visible: contacts.append(witness)

func adopt_crash() -> bool:
	if crash_district.is_empty() or not g.dispatch_available(): return false
	var row: Dictionary=running[crash_district]
	if row.has("dispatch_serial") or g.officer.position.distance_squared_to(row.spot)>115.0*115.0: return false
	var front: Dictionary=g.cars[int(row.front)]
	var rear: Dictionary=g.cars[int(row.rear)]
	if front.state!="incident" or rear.state!="incident": return false
	# No physics step occurs between these states; the original live incident
	# routine validates, then takes ownership of the already stopped cars.
	front.state="drive"
	rear.state="drive"
	if not g.begin_city_incident(int(row.front),g.DispatchMission.MULTI_CRASH,int(row.rear),CRASH_MAX_GAP):
		front.state="incident"
		rear.state="incident"
		return false
	row["dispatch_serial"]=g.dispatch.serial
	row.label.text="СВИДЕТЕЛЬ ДТП"
	row.label.modulate=Color("#ffdc9d")
	return true

func finish_crash(serial: int) -> void:
	if not crash_district.is_empty() and running[crash_district].get("dispatch_serial",-1)==serial:
		settle(crash_district)

func clear_crash(row: Dictionary) -> void:
	if not row.has("dispatch_serial"):
		for id in [row.front,row.rear]:
			var car: Dictionary=g.cars[int(id)]
			if car.state=="incident":
				car.state="drive"
				car.speed=0.0
				car.recheck_after=g.clock+15.0
	if is_instance_valid(row.witness):
		g.moving_contacts.erase(row.witness)
		row.witness.hide()
		row.witness.queue_free()
	if is_instance_valid(row.damage): row.damage.queue_free()
	crash_district=""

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
		"crash": clear_crash(info)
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
	blocked_until[district]=clock+(CRASH_DISTRICT_COOLDOWN if info.kind=="crash" else DISTRICT_COOLDOWN)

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
		if row.kind=="crash":
			row.amber.emission_energy_multiplier=2.4 if pulse<0.4 else 0.2
			if not row.has("dispatch_serial"):
				if clock>=float(row.until):
					settle(String(key))
				else:
					var tint: Color=row.label.modulate
					tint.a=clampf((float(row.until)-clock)/3.0,0.0,1.0)
					row.label.modulate=tint
		elif clock>=float(row.until): settle(String(key))
		elif row.kind=="patrol":
			row.red.emission_energy_multiplier=3.3 if pulse<0.40 else 0.0
			row.blue.emission_energy_multiplier=3.3 if pulse>=0.40 else 0.0
			if is_instance_valid(row.marker): row.marker.position=g.cars[row.unit].node.position
	if not automatic: return
	if clock>=next_crash_check:
		next_crash_check=clock+1.0
		if try_crash():
			next_crash_check=clock+CRASH_CITY_INTERVAL
			return
	if clock<next_check: return
	next_check=clock+12.0
	if g.indoors or running.size()>=2: return
	for n in range(CATALOG.size()):
		var index:=posmod(n+cursor,CATALOG.size())
		if g.officer.position.distance_squared_to(CATALOG[index].spot)>160.0*160.0: continue
		if try_start(index):
			cursor=posmod(index+1,CATALOG.size())
			next_check=clock+23.0
			return
