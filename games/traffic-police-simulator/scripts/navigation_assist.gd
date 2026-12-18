extends RefCounted
# Arcade game navigation: shared road graph and collision guards.
const RoadNetwork = preload("res://scripts/road_network.gd")
const PatrolVehicle = preload("res://scripts/patrol_vehicle.gd")
const PedestrianPopulation = preload("res://scripts/pedestrian_population.gd")
const OWNER := -2
var owner_key:=OWNER
var extra_obstacles: Array[Node3D]=[]
var extra_people: Array[Node3D]=[]
const FOLLOW_GAP := 7.2
const PASS_OFFSET := -1.3
const PASS_CLEARANCE := 2.50
var lateral_offset := 0.0
var passes := 0
var priority_entries := 0
var pass_target := -1
var speed_factor := 1.0
# The service reserve uses a gradual first steering step under close traffic.
var hold_entry_heading:=false
var active := false
var edge := -1
var s := 0.0
var next_edge := -1
var turning := false
var aligning := false
var locked_junction := -1
var parking_final:=false
var state := "idle"
var route: Array[int]=[]
var planned_goal := -1
var planned_cycle := false

static func lane_route(roads: RoadNetwork,from_edge: int,goal_edge: int,cycle: bool=false) -> Array[int]:
	var empty: Array[int]=[]
	if from_edge<0 or goal_edge<0 or from_edge>=roads.edges.size() or goal_edge>=roads.edges.size():
		return empty
	if from_edge==goal_edge and not cycle:
		return empty
	# Same FIFO breadth-first order and cycle semantics, without cloning a path
	# for every adjacent lane. Only reconstruct the successful path.
	var parents:=PackedInt32Array()
	parents.resize(roads.edges.size())
	parents.fill(-2)
	parents[from_edge]=-1
	var queue: Array[int]=[from_edge]
	var head:=0
	while head<queue.size():
		var current:int=queue[head]
		head+=1
		for n in roads.choices(current):
			if n==goal_edge:
				var result: Array[int]=[n]
				var cursor:=current
				while cursor!=from_edge:
					result.append(cursor)
					cursor=parents[cursor]
				result.reverse()
				return result
			if parents[n]==-2:
				parents[n]=current
				queue.append(n)
	return empty

func start(roads: RoadNetwork,vehicle: PatrolVehicle) -> bool:
	if active or absf(vehicle.speed)>2.5:
		return false
	var chosen:=-1
	var best:=100000.0
	var chosen_s:=0.0
	for e in roads.edges:
		var direction: int=e["dir"]
		var forward:=roads.direction_vector(direction)
		var a: Vector3=e["start"]
		var raw: float=(vehicle.position-a).dot(forward)
		var length: float=e["length"]
		if raw<-1.0 or raw>length+1.0:
			continue
		var projection:=clampf(raw,0.0,length)
		var pose:=roads.edge_pose(int(e["id"]),projection)
		var flat: Vector3=pose["position"]
		flat.y=vehicle.position.y
		var distance:=vehicle.position.distance_to(flat)
		var angle_error:=absf(wrapf(vehicle.rotation.y-float(pose["yaw"]),-PI,PI))
		var cost:=distance+angle_error*2.5
		if distance<=(9.8 if vehicle.city_space!=null and vehicle.city_space.vehicle_ground(Vector2(vehicle.position.x,vehicle.position.z)) else 6.5) and angle_error<=1.15 and cost<best:
			best=cost
			chosen=int(e["id"])
			chosen_s=projection
	if chosen<0:
		return false
	edge=chosen
	s=chosen_s
	lateral_offset=0.0
	pass_target=-1
	next_edge=-1
	turning=false
	aligning=true
	parking_final=false
	locked_junction=-1
	route.clear()
	planned_goal=-1
	active=true
	state="align"
	vehicle.speed=0.0
	return true

func stop(roads: RoadNetwork,vehicle: PatrolVehicle,brake: bool=true) -> void:
	if locked_junction>=0:
		roads.release(locked_junction,owner_key)
	locked_junction=-1
	active=false
	aligning=false
	turning=false
	next_edge=-1
	route.clear()
	planned_goal=-1
	state="idle"
	lateral_offset=0.0
	pass_target=-1
	if brake:
		vehicle.speed=0.0

func clear_pose(vehicle: PatrolVehicle,pos: Vector3,angle: float,cars: Array[Dictionary],population: PedestrianPopulation) -> bool:
	if not vehicle.road_clear(pos,angle) or population.blocks_vehicle(pos,angle):
		return false
	if is_instance_valid(population.player_body) and vehicle.footprint_hits_point(pos,angle,population.player_body.position) and pos.distance_squared_to(population.player_body.position)<10.5:
		return false
	for body in extra_people:
		if is_instance_valid(body) and body.visible and pos.distance_squared_to(body.position)<10.5 and vehicle.footprint_hits_point(pos,angle,body.position): return false
	for obstacle in extra_obstacles:
		if is_instance_valid(obstacle) and obstacle.visible and obstacle!=vehicle and vehicle.overlaps(pos,angle,obstacle): return false
	for c in cars:
		if c["state"]=="impounded":
			continue
		var body:=c["node"] as Node3D
		if pos.distance_squared_to(body.position)<40.0 and vehicle.overlaps(pos,angle,body):
			return false
	return true

func place(vehicle: PatrolVehicle,pose: Dictionary,cars: Array[Dictionary],population: PedestrianPopulation,dt: float) -> bool:
	var pos: Vector3=pose["position"]
	pos.y=vehicle.position.y
	var angle: float=pose["yaw"]
	if not clear_pose(vehicle,pos,angle,cars,population):
		vehicle.speed=0.0
		state="wait"
		return false
	vehicle.speed=vehicle.position.distance_to(pos)/dt
	vehicle.rotation.y=angle
	vehicle.position=pos
	return true

func first_on_edge(roads: RoadNetwork,id: int,cars: Array[Dictionary]) -> float:
	var first:=float(roads.edges[id]["length"])+8.0
	for c in cars:
		if RoadNetwork.occupies(c,id):
			first=minf(first,float(c["s"]))
	return first

func shifted_pose(roads: RoadNetwork,progress: float,offset: float) -> Dictionary:
	var pose:=roads.edge_pose(edge,progress)
	pose["position"]=(pose["position"] as Vector3)+roads.right_vector(int(roads.edges[edge]["dir"]))*offset
	return pose

func yielded(c: Dictionary) -> bool:
	return c["state"]=="drive" and not c.get("fleeing",false) and not c.has("service_role") and int(c.get("change_to",-1))<0 and float(c.get("yield_offset",0.0))>=1.45

func move_pass_offset(dt: float,roads: RoadNetwork,vehicle: PatrolVehicle,cars: Array[Dictionary],population: PedestrianPopulation,target: Dictionary) -> void:
	var lane_end: float=roads.edges[edge]["length"]
	var desired:=0.0
	var nearest:=1000.0
	var chosen:=-1
	for c in cars:
		if c["state"]=="impounded" or c["turning"] or int(c["edge"])!=edge or c["node"]==target["node"]:
			continue
		var ahead: float=float(c["s"])-s
		if vehicle.siren_on and yielded(c) and ahead>=-6.0 and ahead<24.0 and ahead<nearest and s<lane_end-10.0:
			nearest=ahead
			if ahead>=0.0:
				chosen=int(c.get("id",-1))
			desired=PASS_OFFSET
	# Do not merge through the car just passed; check the entire vehicle footprint.
	var proposed:=move_toward(lateral_offset,desired,1.6*dt)
	if absf(proposed-lateral_offset)>0.000001:
		var pose:=shifted_pose(roads,s,proposed)
		var previous_speed:=vehicle.speed
		if place(vehicle,pose,cars,population,dt):
			lateral_offset=proposed
			vehicle.speed=previous_speed
		else:
			vehicle.speed=0.0
	if chosen>=0:
		pass_target=chosen
	if pass_target>=0:
		for c in cars:
			if int(c.get("id",-1))==pass_target and int(c["edge"])==edge and not c["turning"] and s>float(c["s"])+5.0:
				passes+=1
				pass_target=-1
				break

func connector_clear(roads: RoadNetwork,vehicle: PatrolVehicle,cars: Array[Dictionary],population: PedestrianPopulation) -> bool:
	if next_edge<0:
		return false
	var length: float=roads.connectors[roads.connector_key(edge,next_edge)]["length"]
	for k in range(13):
		var pose:=roads.connector_pose(edge,next_edge,length*float(k)/12.0)
		var pos: Vector3=pose["position"]
		pos.y=vehicle.position.y
		if not clear_pose(vehicle,pos,float(pose["yaw"]),cars,population):
			return false
	return true

func tick(delta: float,clock: float,roads: RoadNetwork,vehicle: PatrolVehicle,cars: Array[Dictionary],population: PedestrianPopulation,target: Dictionary,chasing: bool) -> String:
	if not active:
		return ""
	var dt:=clampf(delta,0.001,0.05)
	var body:=target["node"] as Node3D
	var waypoint:=target.has("stop_position")
	var reached:=not turning and edge==int(target["edge"]) and vehicle.position.distance_to(target["stop_position"])<=1.6 if waypoint else vehicle.position.distance_to(body.position)<=7.6
	if not chasing and (reached or parking_final):
		if target.has("parking_position"):
			parking_final=true
			var final: Vector3=target["parking_position"]
			final.y=vehicle.position.y
			if vehicle.position.distance_to(final)>0.09:
				var next:=vehicle.position.move_toward(final,2.5*dt)
				var heading:=lerp_angle(vehicle.rotation.y,float(target["parking_yaw"]),clampf(dt*4,0,1))
				if place(vehicle,{"position":next,"yaw":heading},cars,population,dt): state="parking"
				else: state="wait"
				return ""
		stop(roads,vehicle,true)
		return "arrived"
	if aligning:
		var pose:=roads.edge_pose(edge,s)
		var target_pos: Vector3=pose["position"]
		target_pos.y=vehicle.position.y
		var pos:=vehicle.position.move_toward(target_pos,3.0*dt)
		var diff:=wrapf(float(pose["yaw"])-vehicle.rotation.y,-PI,PI)
		var angle:=wrapf(vehicle.rotation.y+clampf(diff,-dt*1.4,dt*1.4),-PI,PI)
		if place(vehicle,{"position":pos,"yaw":angle},cars,population,dt):
			state="align"
			if pos.distance_to(target_pos)<0.001 and absf(wrapf(angle-float(pose["yaw"]),-PI,PI))<0.001:
				aligning=false
				vehicle.speed=0.0
		return ""
	var e: Dictionary=roads.edges[edge]
	var junction: int=e["to"]
	var end: float=e["length"]
	var stop_s:=end
	var limit:=18.0 if chasing else 13.0
	if turning:
		end=float(roads.connectors[roads.connector_key(edge,next_edge)]["length"])
		stop_s=end
		limit=6.5
	else:
		move_pass_offset(dt,roads,vehicle,cars,population,target)
		if absf(lateral_offset)>0.1:
			limit=minf(limit,9.0)
		var target_edge: int=int(target["next_edge"]) if bool(target["turning"]) else int(target["edge"])
		var same_ahead:=not bool(target["turning"]) and target_edge==edge and float(target["s"])>=s
		var cycle:=target_edge==edge and not same_ahead
		if target_edge!=planned_goal or cycle!=planned_cycle:
			route=lane_route(roads,edge,target_edge,cycle)
			planned_goal=target_edge
			planned_cycle=cycle
		next_edge=-1 if route.is_empty() else route[0]
		if same_ahead:
			stop_s=minf(stop_s,maxf(s,float(target["s"])-(0.0 if waypoint else FOLLOW_GAP)))
		for c in cars:
			if not RoadNetwork.occupies(c,edge):
				continue
			if float(c["s"])>s:
				var separated: bool=vehicle.siren_on and c["node"]!=target["node"] and yielded(c) and float(c.get("yield_offset",0.0))-lateral_offset>=PASS_CLEARANCE
				if not separated:
					stop_s=minf(stop_s,maxf(s,float(c["s"])-FOLLOW_GAP))
		if end-s<12.0:
			limit=minf(limit,7.0)
	var remaining:=maxf(0.0,stop_s-s)
	var desired:=minf(limit*speed_factor,sqrt(2.0*5.0*vehicle.traction*remaining))
	var speed:=move_toward(maxf(0.0,vehicle.speed),desired,(7.0 if desired<vehicle.speed else 3.5)*vehicle.traction*dt)
	var candidate:=minf(s+speed*dt,stop_s)
	state="drive" if not turning else "turn"
	if candidate>s+0.000001:
		var pose:=roads.connector_pose(edge,next_edge,candidate) if turning else shifted_pose(roads,candidate,lateral_offset)
		if hold_entry_heading and turning and candidate<0.94:
			var incoming:=float(roads.edge_pose(edge,float(e["length"])).yaw)
			# A small sampled yaw jump at s=0 can catch a stationary follower's
			# corner before we have moved forwards. Use the incoming tangent
			# first, and still test every real pose with the same collision guard.
			pose["yaw"]=lerp_angle(incoming,float(pose["yaw"]),smoothstep(.12,.94,candidate))
		if place(vehicle,pose,cars,population,dt):
			s=candidate
	else:
		vehicle.speed=0.0
		state="wait"
	if s>=end-0.001:
		if turning:
			if first_on_edge(roads,next_edge,cars)>=FOLLOW_GAP:
				roads.release(junction,owner_key)
				locked_junction=-1
				edge=next_edge
				next_edge=-1
				s=0.0
				turning=false
				route.clear()
				planned_goal=-1
		elif next_edge>=0 and absf(lateral_offset)<0.001 and roads.junction_available(junction) and not population.junction_blocked(junction) and (roads.green(junction,int(e["dir"]),clock) or (vehicle.siren_on and connector_clear(roads,vehicle,cars,population))) and first_on_edge(roads,next_edge,cars)>=FOLLOW_GAP+1.0:
			if not roads.green(junction,int(e["dir"]),clock):
				priority_entries+=1
			roads.reserve(junction,owner_key)
			locked_junction=junction
			turning=true
			s=0.0
		else:
			state="wait"
			vehicle.speed=0.0
	return ""

func wait_message(roads: RoadNetwork,clock: float,vehicle: PatrolVehicle,cars: Array[Dictionary],population: PedestrianPopulation) -> String:
	if edge<0 or turning or aligning:
		return "Жду свободный проезд"
	var lane: Dictionary=roads.edges[edge]
	var junction:=int(lane["to"])
	if s<float(lane["length"])-0.05:
		for car in cars:
			if RoadNetwork.occupies(car,edge) and float(car["s"])>s and float(car["s"])-s<FOLLOW_GAP+0.5:
				return "Впереди машина"
		return "Жду свободный проезд"
	if population.junction_blocked(junction):
		return "Пропускаю пешеходов"
	if not roads.junction_available(junction):
		return "Перекрёсток занят"
	var dir:=int(lane["dir"])
	if not vehicle.siren_on and not roads.green(junction,dir,clock):
		return "До зелёного %d с"%ceili(roads.seconds_to_green(junction,dir,clock))
	if next_edge>=0 and first_on_edge(roads,next_edge,cars)<FOLLOW_GAP+1.0:
		return "Затор за перекрёстком"
	return "Жду свободный проезд"

func route_points(roads: RoadNetwork,vehicle: PatrolVehicle) -> Array[Vector2]:
	var result: Array[Vector2]=[]
	if not active or edge<0:
		return result
	result.append(Vector2(vehicle.position.x,vehicle.position.z))
	if not turning:
		var end: Vector3=roads.edges[edge]["end"]
		result.append(Vector2(end.x,end.z))
	for id in route:
		var a: Vector3=roads.edges[id]["start"]
		var b: Vector3=roads.edges[id]["end"]
		result.append(Vector2(a.x,a.z))
		result.append(Vector2(b.x,b.z))
	return result
