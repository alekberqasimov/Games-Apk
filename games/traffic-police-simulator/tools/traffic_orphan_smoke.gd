extends SceneTree
var g
var faults:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func require(ok: bool, what: String) -> void:
	if ok: return
	faults+=1
	printerr("TRAFFIC_ORPHAN_FAIL ",what)
func tap(b: Button) -> void:
	var pos: Vector2=b.get_global_rect().get_center()
	require(b.is_visible_in_tree() and not b.disabled and g.hit_button(pos)==b,"actual touch "+b.text)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=31; e.position=g.ui.transform*pos; e.pressed=down
		root.push_input(e,true)
func place(id: int,edge: int,progress: float) -> Dictionary:
	var c: Dictionary=g.cars[id]
	c.edge=edge
	c.s=progress
	c.next_edge=-1
	c.turning=false
	c.speed=0.0
	c.recheck_after=0.0
	c.yield_offset=0.0
	c.refuses_stop=false
	g.clear_lane_change(c)
	g.update_car(c)
	return c
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.workplace_button)
	tap(g.shift_board_button)
	g.next_dispatch_at=INF # isolate the physical stop from independent automatic dispatch
	require(g.profession=="police" and g.career.active,"real world hire and shift")
	var mode: String=OS.get_cmdline_user_args()[0]
	var subject: Dictionary={}
	var junction: int=-1
	var inbound: int=-1
	var outgoing: int=-1
	for e in g.roads.edges:
		if e.id<38 or e.length<57.0: continue
		for dest in g.roads.choices(int(e.id)):
			if g.first_on_edge(dest)<23.0: continue
			var k: int=g.roads.connector_key(int(e.id),dest)
			var p: Dictionary=g.roads.connector_pose(int(e.id),dest,1.7)
			if not g.navigation.clear_pose(g.patrol_car,p.position,p.yaw,g.cars,g.population): continue
			junction=int(e.to)
			inbound=int(e.id)
			outgoing=dest
			break
		if junction>=0: break
	require(junction>=0,"live road exists with connector and free downstream lane")
	if junction<0: quit(1); return
	if mode=="connector":
		subject=place(1,inbound,1.7)
		subject.next_edge=outgoing
		subject.turning=true
		g.roads.reserve(junction,1)
		g.update_car(subject)
		g.officer.position=g.roads.nodes[junction]+Vector3(9.0,0.16,8.2)
		g.selected=1
		g.update_hud()
		tap(g.stop_button)
		print("TRAFFIC_ORPHAN_INITIAL mode=",mode," state=",subject.state," junction=",junction," owner=",g.roads.owners.get(junction))
		require(subject.state=="drive" and g.stopped_car<0 and not g.dispatch.active(),"do not park a car holding the connector")
		g.officer.position=g.STATION_POINT
	else:
		var clear_lane: int=-1
		for e in g.roads.edges:
			if int(e.id)<26 or float(e.length)<56.0: continue
			var vacant:=true
			for progress in [13.,22.,27.,32.,39.,46.,51.]:
				var pose: Dictionary=g.roads.edge_pose(int(e.id),progress)
				if not g.navigation.clear_pose(g.patrol_car,pose.position,pose.yaw,g.cars,g.population):
					vacant=false
					break
			if vacant:
				clear_lane=int(e.id)
				break
		require(clear_lane>=0,"roadside fixture has clear real pavement")
		if clear_lane<0: quit(1); return
		subject=place(1,clear_lane,27.0)
		var follower:=place(2,clear_lane,14.0)
		g.officer.position=subject.node.position+Vector3(4.5,0.16,0)
		if mode=="protected":
			require(g.begin_city_incident(1,1),"existing live dispatcher owns a real road incident")
			for i in range(120): g.advance_traffic(0.05)
			require(subject.state=="incident" and g.dispatch.active() and g.dispatch.target==1 and subject.speed==0.0,"valid active dispatch holds beyond orphan TTL")
			require(follower.state=="drive" and float(follower.s)<26.0 and follower.edge==clear_lane,"ordinary legal queue stays on safe side while case holds")
			g.cancel_dispatch()
			g.next_dispatch_at=INF
			for i in range(300): g.advance_traffic(0.05)
			require(subject.state=="drive" and not g.dispatch.active(),"ordinary decline releases native dispatch normally")
			if faults==0: print("TRAFFIC_ORPHAN_OK protected")
			quit(0 if faults==0 else 1)
			return
		g.selected=1
		g.update_hud()
		tap(g.stop_button)
		require(subject.state=="parked" and g.stopped_car==1,"valid local stop remains available")
		# Legitimate open stop is held (irrespective of normal drive-zero signal queues).
		for i in range(72): g.advance_traffic(0.05)
		require(subject.state=="parked" and g.stopped_car==1 and int(follower.edge)==clear_lane and float(follower.s)<26.0,"within case radius hold stays intact and live follower waits")
		if mode=="ownerless": g.stopped_car=-1
		g.officer.position=Vector3(-204.0,0.16,128.0)
	var start: Transform3D=subject.node.transform
	var identity: int=g.driver_key(subject)
	var score: int=g.score
	var balance: int=g.career.balance
	var life:=0.0
	var old_hops: int=g.route_transitions
	for i in range(580):
		g.advance_traffic(0.05)
		life=maxf(life,subject.node.position.distance_to(start.origin))
	print("TRAFFIC_ORPHAN_RESULT mode=",mode," final=",subject.state," moving_m=",life," junction_owner=",g.roads.owners.get(junction,-1)," city_hops=",g.route_transitions-old_hops)
	require(g.cars.size()==48 and g.population.people.size()==70 and g.driver_key(subject)==identity,"no despawn, respawn, or ID change")
	require(subject.state=="drive" and g.stopped_car<0 and life>8.0,"same restored car genuinely proceeds through live traffic")
	require(g.route_transitions>old_hops and g.career.balance==balance and g.score==score and not g.dispatch.active(),"ordinary flow resumes, no call fabricated or ledger changes")
	if mode=="connector": require(g.roads.owners.get(junction,-1)!=1,"the real owned connector completed, not blindly cleared")
	else: require(int(g.cars[2].edge)!=int(subject.edge) or float(g.cars[2].s)>30.0,"the queued follower also moves after the blocked lane is restored")
	if faults==0: print("TRAFFIC_ORPHAN_OK ",mode)
	quit(0 if faults==0 else 1)
