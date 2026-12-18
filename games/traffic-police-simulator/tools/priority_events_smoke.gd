extends SceneTree
var g
var failures: Array[String]=[]
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		printerr("PRIORITY_EVENTS_FAIL ",detail)
func tap(b: Button) -> void:
	check(b.visible and not b.disabled and g.hit_button(b.get_global_rect().get_center())==b,"real hit "+b.name)
	var p: Vector2=g.ui.transform*b.get_global_rect().get_center()
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=31
		event.position=p
		event.pressed=down
		root.push_input(event,true)
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	if OS.get_cmdline_user_args().has("district"):
		zones()
	else:
		sirens()
		flow()
		if failures.is_empty(): print("SERVICE_SIREN_YIELD_OK colors=3 hud=true sound_saved=true silent_no_yield=true shoulder=true saturated=true restores=true civilians_gated=true")
	if failures.is_empty(): quit()
	else: quit(1)

func zones() -> void:
	var e=g.zone_events
	var players: int=g.cars.size()
	var people: int=g.population.bodies.size()
	g.officer.position=Vector3(20,0.16,-25)
	e.next_check=0
	e.tick(0.05,true)
	check(e.running.size()==1 and e.last_event.kind=="queue","automatic nearby event uses fixed zone")
	check(not e.try_start(1) and not e.try_start(2),"district cannot overlap market and stop with congestion")
	var j: int=e.last_event.junction
	var road: Dictionary={}
	for row in g.roads.edges:
		if row.to==j: road=row; break
	var probe={"edge":road.id,"turning":false,"s":float(road.length)-20.0}
	check(e.queue_pressure(probe)>0.25 and e.queue_pressure(probe)<0.7,"real rolling approach slows without lane blocker")
	e.tick(38.0,false)
	check(e.running.is_empty() and e.queue_pressure(probe)==1.0 and not e.try_start(1),"event clears, normal speed and per-district cooldown")
	e.tick(90.0,false)
	for index in [1,2,4]:
		var d: Dictionary=e.CATALOG[index]
		g.officer.position=d.spot+Vector3(3,0,0)
		g.social.tick(0.19,13.0,g.officer.position)
		check(e.try_start(index),"valid social zone "+String(d.kind))
		if not g.social.gatherings.has(int(d.zone)): continue
		var members: Dictionary=g.social.gatherings[int(d.zone)].targets
		var moved:=0
		var old: Dictionary={}
		for key in members:
			var guest: Dictionary=g.social.by_key(key)
			old[key]=guest.node.position
			check(g.walkable(members[key]) and not g.RoadNetwork.corridor(Vector2(members[key].x,members[key].z),-0.15),"group stays off traffic corridor")
		for n in range(12): g.social.tick(0.18,13.0,g.officer.position)
		for key in members:
			var guest: Dictionary=g.social.by_key(key)
			if Vector3(old[key]).distance_to(guest.node.position)>0.12: moved+=1
			check(guest.state in ["walking","standing","talking"],"animated existing NPC, not filler copy")
		check(moved>=1,"members visibly gather "+String(d.kind))
		e.tick(40.0,false)
		check(g.social.gatherings[int(d.zone)].disperse,"group walks out after timed expiration")
		for n in range(54): g.social.tick(0.18,13.0,g.officer.position)
		check(not g.social.gatherings.has(int(d.zone)),"temporary gathering removed")
		e.tick(90.0,false)
	check(e.try_start(3),"eligible moving ambient crew reused from traffic")
	if e.last_event.has("unit"):
		var id: int=e.last_event.unit
		var origin: Vector3=g.cars[id].node.position
		for tick in range(360): g.advance_traffic(0.05)
		check(origin.distance_to(g.cars[id].node.position)>1.0 and is_instance_valid(e.last_event.lights),"patrol car physically moves with visible lamps")
		e.tick(48.0,false)
		check(not e.ambient_units.has(id),"patrol returns to route on expiry")
	check(g.cars.size()==players and g.population.bodies.size()==people and g.social.mounted_count()==30 and g.social.people.size()==36,"no parallel populations or leaked vehicles")
	if failures.is_empty(): print("DISTRICT_EVENTS_OK bounded=true cooldown=true queue=true crowd=2 alley=true ambient_patrol=true dissolves=true city=48/70/30")

func sirens() -> void:
	g.driving=true
	g.profession="none"
	g.update_hud()
	check(not g.siren_button.visible,"civilian HUD has no siren")
	g.toggle_siren()
	check(not g.patrol_car.siren_on,"civilian cannot bypass HUD")
	g.career.active=true
	g.career.player_on_duty=true
	for role in ["taxi","police","medical","fire"]:
		g.profession=role
		g.taxi.role=role
		g.taxi.phase="pickup" if role!="police" else "off"
		g.taxi.vehicle_checked_out=role!="police"
		g.update_hud()
		if role=="taxi":
			g.toggle_siren()
			check(not g.patrol_car.siren_on and not g.siren_button.visible,"taxi cannot toggle service function")
			continue
		tap(g.siren_button)
		check(g.patrol_car.siren_on and g.patrol_car.beacon_role==role,"HUD switches "+role)
		var c: Node3D=g.patrol_car
		check(c.blue_material.emission.b>c.blue_material.emission.r if role!="medical" else c.blue_material.emission.r>c.blue_material.emission.b,"specified beacon scheme "+role)
		check(c.red_material.emission.r>c.red_material.emission.b and c.siren_audio.stream.loop_end>0,"loop and red lens")
		tap(g.siren_button)
		check(not c.siren_on and not c.siren_audio.playing,"HUD switches off "+role)
	tap(g.dash.keys["setup"])
	var before: int=g.dash.siren_mix
	tap(g.dash.keys["siren_mix"])
	check(g.dash.siren_mix!=before and g.patrol_car.siren_volume==g.dash.siren_mix and g.service_radio.car.siren_volume==g.dash.siren_mix,"settings change both sounds")
	var cfg:=ConfigFile.new()
	g.dash.write_settings(cfg)
	var target: int=g.dash.siren_mix
	g.dash.siren_mix=0
	g.dash.read_settings(cfg)
	check(g.dash.siren_mix==target,"settings round-trip")
	g.employment.personal_driving=true
	g.toggle_siren()
	check(not g.patrol_car.siren_on,"personal vehicle has no siren")
	g.employment.personal_driving=false

func flow() -> void:
	g.profession="police"
	g.taxi.phase="off"
	g.taxi.vehicle_checked_out=false
	g.driving=true
	var edge:=0
	var offset:=25.0
	var pose: Dictionary=g.roads.edge_pose(edge,offset)
	var node:=Node3D.new()
	g.add_child(node)
	node.position=pose.position
	node.rotation.y=pose.yaw
	var row: Dictionary={"id":900,"edge":edge,"s":offset,"turning":false,"state":"drive","yield_offset":0.0,"node":node}
	var behind: Dictionary=g.roads.edge_pose(edge,offset-15)
	g.patrol_car.position=behind.position
	g.patrol_car.rotation.y=behind.yaw
	g.patrol_car.set_siren(false,false)
	check(not g.wants_yield(row),"without sound there is no priority")
	g.patrol_car.set_siren(true,false)
	check(g.wants_yield(row),"co-directional ahead detects active siren")
	for i in range(40): g.update_yield(row,0.05)
	check(float(row.yield_offset)>1.5,"soft lateral step reaches clear shoulder")
	g.patrol_car.set_siren(false,false)
	for i in range(42): g.update_yield(row,0.05)
	check(float(row.yield_offset)<0.01,"ordinary traffic line resumes after siren")
	var obstruction:=Node3D.new()
	g.add_child(obstruction)
	obstruction.rotation.y=node.rotation.y
	var direction: int=g.roads.edges[edge].dir
	obstruction.position=node.position+g.roads.right_vector(direction)*2.30
	g.parked_bodies.append(obstruction)
	g.patrol_car.set_siren(true,false)
	var forced:=false
	for i in range(40):
		if g.update_yield(row,0.05): forced=true
	check(not forced and float(row.yield_offset)<0.15,"saturated shoulder does not force hard stop or overlap")
	g.parked_bodies.erase(obstruction)
	obstruction.queue_free()
	var reserve: Node3D=g.service_radio.car
	g.service_radio.phase="outbound"
	g.patrol_car.set_siren(false,false)
	reserve.position=behind.position
	reserve.rotation.y=behind.yaw
	reserve.show()
	reserve.set_siren(true,false)
	check(g.wants_yield(row),"called crew applies the same yielding gates")
	reserve.set_siren(false,false)
	check(not g.wants_yield(row),"reserve with siren off has no priority")
