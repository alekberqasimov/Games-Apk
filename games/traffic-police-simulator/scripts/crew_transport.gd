extends RefCounted
# A handoff closes the player's case. The two existing patrols share a FIFO.
# Only the journal record goes into the profile. Nodes belong to this world.
const RoadNetwork=preload("res://scripts/road_network.gd")
const NavigationAssist=preload("res://scripts/navigation_assist.gd")
const PatrolDoors=preload("res://scripts/patrol_doors.gd")
const BOARD_SECONDS:=2.6
const INTAKE_SECONDS:=5.0
const ACTIVE:=["queued","inbound","boarding","enroute","intake"]
const NAMES:={"queued":"Ожидает машину","inbound":"К месту","boarding":"Посадка","enroute":"В участок","intake":"Оформление","delivered":"Доставлен","abandoned":"Перевозка прекращена"}
var waiting: Array[Dictionary]=[]
var jobs: Dictionary={}

func describe(row: Dictionary) -> String:
	var phase:=String(row.get("transfer",""))
	if not NAMES.has(phase):
		return "Передан экипажу"
	var unit:=String(row.get("unit",""))
	return (unit+" · " if not unit.is_empty() else "")+String(NAMES[phase])

func enqueue(game,row: Dictionary,origin: Vector3) -> void:
	if row.is_empty() or game.ambient_patrol_ids.is_empty() or row.get("mode","")!="backup" or row.has("transfer"):
		return
	row["transfer"]="queued"
	row["pickup"]=origin
	waiting.append(row)
	assign(game)

func restore(game) -> void:
	if not jobs.is_empty() or not waiting.is_empty():
		return
	for row in game.custody.history:
		if row.get("mode","")!="backup" or row.get("transfer","") not in ACTIVE:
			continue
		if row.get("pickup") is Vector3 and (row["pickup"] as Vector3).is_finite():
			waiting.append(row)
	assign(game)

func pickup_stop(game,point: Vector3) -> Dictionary:
	var best:=INF
	var goal: Dictionary={}
	for edge in game.roads.edges:
		var id:=int(edge["id"])
		# Board at the curb, never in the inside lane of a four-lane avenue.
		if int(edge["lane"])==0 and game.roads.parallel(id)>=0:
			continue
		var start: Vector3=edge["start"]
		var dir:=int(edge["dir"])
		var forward: Vector3=game.roads.direction_vector(dir)
		var right: Vector3=game.roads.right_vector(dir)
		var s:=clampf((point-start).dot(forward),6.0,float(edge["length"])-6.0)
		var stop:=start+forward*s
		var sidewalk:=stop+right*(4.0 if int(edge["lane"])==1 else 4.45)
		sidewalk.y=0.16
		var distance:=sidewalk.distance_to(point)
		if not RoadNetwork.corridor(Vector2(sidewalk.x,sidewalk.z),0.75):
			distance+=6.0
		if stop.distance_to(game.patrol_car.position)<5.5:
			distance+=4.0
		if distance<best:
			best=distance
			goal={"edge":id,"s":s,"stop_position":stop,"sidewalk":sidewalk}
	return goal

func assign(game) -> void:
	while not waiting.is_empty():
		var row: Dictionary=waiting[0]
		var loaded: bool=row["transfer"] in ["enroute","intake"]
		var stop: Dictionary=game.station_destination if loaded else pickup_stop(game,row["pickup"])
		var slot:=-1
		var best:=INF
		for id in game.ambient_patrol_ids:
			var c: Dictionary=game.cars[id]
			if jobs.has(id) or game.zone_events.ambient_units.has(id) or c["state"]!="drive" or c.get("unit_kind","car")=="motorcycle" or game.crew_radio_jobs.has(id) or id==game.escort_unit_id:
				continue
			var edge:=int(c["next_edge"] if c["turning"] else c["edge"])
			var s:=0.0 if c["turning"] else float(c["s"])
			var destination_edge:=int(stop["edge"])
			var destination_s:=float(stop["s"])
			var cycle:=edge==destination_edge and s>destination_s
			var path:=NavigationAssist.lane_route(game.roads,edge,destination_edge,cycle)
			# Measure the remaining distance on every lane, including the final
			# destination segment. Comparing only stop_s - current_s can select
			# a distant unit or prefer an unreachable route.
			var distance:=destination_s-s if edge==destination_edge and not cycle else float(game.roads.edges[edge]["length"])-s
			if edge!=destination_edge or cycle:
				if path.is_empty():
					continue
				for i in range(path.size()):
					var link:=int(path[i])
					# Intersection connectors have a physical length too.
					var previous_edge:=edge if i==0 else int(path[i-1])
					var connector_key: int = game.roads.connector_key(previous_edge,link)
					distance+=float(game.roads.connectors[connector_key]["length"])
					if i<path.size()-1:
						distance+=float(game.roads.edges[link]["length"])
				distance+=destination_s
			if distance<best:
				best=distance
				slot=int(id)
		if slot<0:
			return
		waiting.pop_front()
		var car: Dictionary=game.cars[slot]
		var body:=car["node"] as Node3D
		var passenger:=game.custody_actor.duplicate(0) as Node3D
		var deputy:=game.field_officer.duplicate(0) as Node3D
		game.add_child(passenger)
		game.add_child(deputy)
		passenger.get_node("Cuffs").visible=true
		for child in deputy.get_children():
			if child is Label3D:
				child.visible=false
		var label:=Label3D.new()
		label.font_size=30
		label.pixel_size=0.007
		label.modulate=Color("#ffdf91")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.position=Vector3(0,2.35,0)
		body.add_child(label)
		var job:={"row":row,"stop":stop,"t":0.0,"wait":0.0,"passenger":passenger,"deputy":deputy,"label":label,"doors":body.get_meta("doors")}
		jobs[slot]=job
		if not car["turning"]:
			car["next_edge"]=-1
		row["unit"]=car["plate"]
		set_phase(job,"enroute" if loaded else "inbound")
		passenger.visible=not loaded
		deputy.visible=not loaded
		if not loaded:
			var forward: Vector3=game.roads.direction_vector(int(game.roads.edges[int(stop["edge"])]["dir"]))
			passenger.position=stop["sidewalk"]
			deputy.position=passenger.position+forward*1.2
			face(passenger,stop["stop_position"])
			face(deputy,stop["stop_position"])

func set_phase(job: Dictionary,phase: String) -> void:
	job["row"]["transfer"]=phase
	job["t"]=0.0
	job["wait"]=0.0
	(job["label"] as Label3D).text=describe(job["row"]).to_upper()

func next_edge(roads,c: Dictionary) -> int:
	var stop: Dictionary=jobs[int(c["id"])]["stop"]
	var edge:=int(c["edge"])
	var path:=NavigationAssist.lane_route(roads,edge,int(stop["edge"]),edge==int(stop["edge"]) and float(c["s"])>float(stop["s"]))
	return path[0] if not path.is_empty() else roads.route_next(edge,int(c["id"])+int(c["hops"]))

func stop_limit(c: Dictionary) -> float:
	var stop: Dictionary=jobs[int(c["id"])]["stop"]
	if int(c["edge"])==int(stop["edge"]) and float(c["s"])<=float(stop["s"])+0.001:
		return float(stop["s"])
	return INF

func face(actor: Node3D,point: Vector3) -> void:
	var delta:=point-actor.position
	if delta.length_squared()>0.001:
		actor.rotation.y=atan2(-delta.x,-delta.z)

func animate(job: Dictionary,car: Node3D,loading: bool) -> void:
	var t:=float(job["t"])
	var walk:=smoothstep(0.32,2.05 if loading else 4.35,t)
	var right:=car.transform.basis.x
	var rear:=car.transform.basis.z
	var curb: Vector3=job["curb"]
	for i in range(2):
		var actor: Node3D=job["passenger"] if i==0 else job["deputy"]
		var door:=car.position+right*1.06+rear*(0.83 if i==0 else -0.12)
		door.y=0.12
		var end:=curb-rear*(1.2*i)
		actor.visible=walk<1.0 if loading else (t>=0.32 and walk<1.0)
		actor.position=end.lerp(door,walk) if loading else door.lerp(end,walk)
		face(actor,door if loading else end)
		actor.position.y+=absf(sin(walk*PI*4.0))*0.045
		if i==0:
			for side in range(2):
				var leg:=actor.get_node("Leg%d"%side) as Node3D
				leg.rotation.x=sin(walk*PI*6.0)*0.38*(1 if side==0 else -1)

func tick(game,dt: float) -> void:
	if jobs.is_empty() and waiting.is_empty():
		return
	var changed:=false
	for id in jobs.keys():
		var c: Dictionary=game.cars[id]
		var job: Dictionary=jobs[id]
		var phase:=String(job["row"]["transfer"])
		var body:=c["node"] as Node3D
		var doors:=job["doors"] as PatrolDoors
		doors.tick(dt,absf(float(c["speed"]))>0.55)
		if phase in ["inbound","enroute"]:
			var remaining:=stop_limit(c)-float(c["s"])
			if c["turning"] or remaining>7.5 or float(c["speed"])>0.05:
				job["wait"]=0.0
				continue
			job["wait"]=float(job["wait"])+dt
			# A second crew may stop just behind the first at a busy curb.
			if remaining>0.02 and float(job["wait"])<2.0:
				continue
			if phase=="enroute" and body.position.distance_to(game.STATION_POINT)>17.0:
				continue
			c["state"]="parked"
			c["speed"]=0.0
			var loading:=phase=="inbound"
			job["curb"]=job["stop"]["sidewalk"] if loading else game.STATION_POINT
			set_phase(job,"boarding" if loading else "intake")
			doors.play(3,BOARD_SECONDS)
			doors.play(1,BOARD_SECONDS)
			animate(job,body,loading)
			changed=true
		else:
			job["t"]=float(job["t"])+dt
			var loading:=phase=="boarding"
			animate(job,body,loading)
			if float(job["t"])<(BOARD_SECONDS if loading else INTAKE_SECONDS) or doors.active_mask!=0:
				continue
			c["state"]="drive"
			c["next_edge"]=-1
			if loading:
				job["stop"]=game.station_destination
				set_phase(job,"enroute")
			else:
				set_phase(job,"delivered")
				for key in ["passenger","deputy","label"]:
					job[key].queue_free()
				jobs.erase(id)
			changed=true
	if not waiting.is_empty() and jobs.size()<game.ambient_patrol_ids.size():
		assign(game)
	if changed and not game.test_mode and not game.preview_mode:
		game.save_profile()
