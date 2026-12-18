extends RefCounted
# Guest actors and abstract game effects only; no health or fire-response procedures.
const EMERGENCY := ["medical","fire","fire_help"]
const PATIENT_BOARD := "SecondPatientBoard"
const AID_WINDOW := 28.0
const FIRE_SECONDS := 2.7
const LOG_STAGES := ["Подобран резервом","Погружен в резервную машину","Передаётся больнице","Передан больнице","Помощь оказана"]
var g
var owner
var incident:=""
var incident_track:=""
var consumed: Dictionary={}
var loaded:=false
var finished:=false
var transport_until:=0.0
var board: Node3D
var staff: Node3D
var tag: Label3D
var marker: Node3D
var work:=0.0
var foot_route: PackedVector3Array
var repath:=0.0
var walk_goal:=Vector3.INF

func setup(game,radio) -> void:
	g=game
	owner=radio
	staff=Node3D.new()
	staff.name="HospitalReceiver"
	g.add_child(staff)
	g.art.oval(staff,Vector3(0,1.06,0),Vector3(.54,.85,.33),g.art.material(Color("#bceaeb"),.86))
	g.art.oval(staff,Vector3(0,1.67,0),Vector3(.26,.31,.24),g.art.material(Color("#b68262"),.82))
	for side in [-1,1]:
		g.art.cube(staff,Vector3(side*.114,.43,0),Vector3(.16,.71,.22),g.art.material(Color("#325666"),.86))
	staff.hide()
	marker=Node3D.new()
	marker.name="ReserveSceneCue"
	g.add_child(marker)
	var mat: Material=g.art.material(Color("#7ed7cb"),.52,0,.48)
	var box: Node3D=g.art.cube(marker,Vector3(0,.03,0),Vector3(.78,.045,.78),mat)
	box.rotation.y=PI/4.0
	tag=g.taxi.label3(marker,"",Vector3(0,2.25,0),.0042,Color("#a1fff0"))
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.hide()

func token(role: String,kind: String,transfer:=false) -> String:
	return ("primary_"+kind if transfer else kind)+":"+str(g.taxi.emergency_serial(role))

func can_take(role: String,kind: String) -> bool:
	if not kind in EMERGENCY: return true
	return int(consumed.get(kind,-1))<int(token(role,kind).get_slice(":",1))

func fire_aided() -> bool:
	return not can_take("fire","fire") or not can_take("fire","fire_help")

func primary_visual_factor() -> float:
	if not can_take("fire","fire_help"): return .71
	if owner.aid_kind=="fire_help" and owner.phase=="fire_work" and request_live():
		return 1.0-.29*clampf(work/FIRE_SECONDS,0.0,1.0)
	return 1.0

func store(cfg: ConfigFile) -> void:
	cfg.set_value("service_radio","completed_reserve",consumed.duplicate())
	if loaded: cfg.set_value("service_radio","pending_second_patient",incident)
	if owner.handoff_live():
		cfg.set_value("service_radio","pending_primary_handoff",owner.handoff_role+":"+str(owner.handoff_serial))

func restore(cfg: ConfigFile) -> void:
	var rows: Variant=cfg.get_value("service_radio","completed_reserve",{})
	consumed.clear()
	if rows is Dictionary:
		for kind in EMERGENCY+["primary_medical","primary_fire_help"]:
			if rows.get(kind) is int and int(rows[kind])>=0:
				consumed[kind]=clampi(int(rows[kind]),0,1000000000000)
	var handoff: Variant=cfg.get_value("service_radio","pending_primary_handoff","")
	if handoff is String and handoff.get_slice_count(":")==2 and handoff.get_slice(":",0) in ["police","medical","fire"] and handoff.get_slice(":",1).is_valid_int():
		if not owner.history.any(func(row): return row.get("incident","")==("primary_"+handoff) and row.status in ["Передан экипажу","Передача прервана"]):
			owner.record(handoff.get_slice(":",0),"Передача прервана","Приложение перезапущено до подтверждения; начислений нет","primary_"+handoff)
	var pending: Variant=cfg.get_value("service_radio","pending_second_patient","")
	if loaded or pending is not String or not (pending.begins_with("medical:") or pending.begins_with("primary_medical:")) or not pending.get_slice(":",1).is_valid_int(): return
	var number:=int(pending.get_slice(":",1))
	if number<0 or number>1000000000000 or int(consumed.get(pending.get_slice(":",0),-1))>=number: return
	if not owner.history.any(func(row): return row.get("incident","")==pending and row.status=="Перевозка прервана"):
		owner.record("medical","Перевозка прервана","Сессия закрылась в пути; резерв можно вызвать снова",pending)

func begin(role: String,kind: String) -> void:
	incident=token(role,kind,owner.handoff_role==role) if kind in EMERGENCY else ""
	incident_track=incident.get_slice(":",0)
	loaded=false
	finished=false
	transport_until=0.0
	work=0.0
	clear_visuals()

func fire_target() -> Vector3:
	return g.taxi.public_services.primary_smoke_point(owner.target)

func request_live() -> bool:
	if incident.is_empty() or owner.aid_role!=g.profession or not g.taxi.allowed(g): return false
	if incident!=token(owner.aid_role,owner.aid_kind,owner.handoff_role==owner.aid_role): return false
	if owner.aid_kind=="medical": return g.taxi.phase in ["pickup","onboard"]
	return g.taxi.phase in ["pickup","working"]

func append(status: String,detail: String) -> void:
	if incident.is_empty(): return
	for row in owner.history:
		if row.get("incident","")==incident and row.status==status and status in LOG_STAGES: return
	owner.record(owner.aid_role,status,detail,incident)

func cue(at: Vector3,text_value: String) -> void:
	marker.position=at
	tag.text=text_value
	marker.show()

func clear_visuals() -> void:
	if is_instance_valid(board):
		board.hide()
		board.queue_free()
	board=null
	marker.hide()
	staff.hide()
	reset_foot()

func reset_foot() -> void:
	walk_goal=Vector3.INF
	foot_route.clear()
	repath=0.0

func make_board(parent: Node3D) -> void:
	board=Node3D.new()
	board.name=PATIENT_BOARD
	parent.add_child(board)
	var dark: Material=g.art.material(Color("#236462"),.78)
	var rail: Material=g.art.material(Color("#d1faff"),.61)
	var sheet: Material=g.art.material(Color("#7fbcc0"),.87)
	g.art.cube(board,Vector3(0,.36,0),Vector3(.73,.11,1.53),dark)
	for side in [-1,1]:
		g.art.cube(board,Vector3(side*.33,.31,0),Vector3(.048,.07,1.70),rail)
	g.art.oval(board,Vector3(0,.52,-.02),Vector3(.44,.31,.94),sheet)
	g.art.oval(board,Vector3(0,.52,.57),Vector3(.26,.24,.29),g.art.material(Color("#ab816a"),.82))
	board.position=Vector3.ZERO

func nearest_clear(seed: Vector3,ignore: Node3D) -> Vector3:
	for d in [Vector3.ZERO,Vector3(0,0,.7),Vector3(.68,0,0),Vector3(-.68,0,0),Vector3(0,0,-.7),Vector3(0,0,1.32),Vector3(0,0,-1.32)]:
		var p: Vector3=seed+d
		if g.foot_body_clear(p,p,ignore): return p
	return Vector3.INF

func door(car: Node3D) -> Vector3:
	# Rear corner, outside the vehicle collision footprint and clear of the façade.
	var opts: Array[Vector3]=[]
	for side in [-1,1]:
		var p:=car.position+Vector3(float(side)*1.40,0.08,2.97).rotated(Vector3.UP,car.rotation.y)
		var clear:=nearest_clear(p,owner.helper)
		if clear.is_finite(): opts.append(clear)
	if opts.is_empty(): return Vector3.INF
	if opts.size()==1: return opts[0]
	return opts[0] if owner.helper.position.distance_squared_to(opts[0])<=owner.helper.position.distance_squared_to(opts[1]) else opts[1]

func follow(body: Node3D,goal: Vector3,dt: float,speed: float,radius: float) -> bool:
	if not goal.is_finite(): return false
	var delta:=goal-body.position
	if delta.length_squared()<=radius*radius: return true
	if delta.length_squared()>0.01: body.rotation.y=atan2(-delta.x,-delta.z)
	var step:=body.position.move_toward(goal,minf(dt,0.08)*speed)
	# Keep a detour until it has passed the obstruction instead of continually targeting it again.
	if foot_route.is_empty() and g.guest_step(body,step):
		body.position=step
		return false
	repath=maxf(0,repath-dt)
	if (not walk_goal.is_finite() or walk_goal.distance_squared_to(goal)>.20 or foot_route.is_empty()) and repath<=0.0:
		walk_goal=goal
		repath=.8
		foot_route=plan(body,goal)
	if not foot_route.is_empty():
		var waypoint:=foot_route[0]
		var moved:=body.position.move_toward(waypoint,minf(dt,0.08)*speed)
		if g.guest_step(body,moved):
			var heading:=waypoint-body.position
			if heading.length_squared()>0.005: body.rotation.y=atan2(-heading.x,-heading.z)
			body.position=moved
			if moved.distance_squared_to(waypoint)<.030: foot_route.remove_at(0)
		else:
			foot_route.clear()
	return body.position.distance_squared_to(goal)<=radius*radius

func plan(body: Node3D,to: Vector3) -> PackedVector3Array:
	const CELL := .55
	var start:=Vector2i(roundi(body.position.x/CELL),roundi(body.position.z/CELL))
	var end:=Vector2i(roundi(to.x/CELL),roundi(to.z/CELL))
	var lo:=Vector2i(mini(start.x,end.x)-6,mini(start.y,end.y)-6)
	var hi:=Vector2i(maxi(start.x,end.x)+7,maxi(start.y,end.y)+7)
	var result:=PackedVector3Array()
	if hi.x-lo.x>70 or hi.y-lo.y>70: return result
	var astar:=AStarGrid2D.new()
	astar.region=Rect2i(lo,hi-lo)
	astar.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	var stops: Array[Vector2i]=[]
	for x in range(lo.x,hi.x):
		for z in range(lo.y,hi.y):
			var p:=Vector3(x*CELL,.16,z*CELL)
			var id:=Vector2i(x,z)
			if g.foot_body_clear(p,p,body):
				if p.distance_squared_to(to)<1.38*1.38: stops.append(id)
			else: astar.set_point_solid(id)
	astar.set_point_solid(start,false)
	var best: Array[Vector2i]=[]
	var dist:=INF
	for id in stops:
		var path:=astar.get_id_path(start,id)
		var gap:=Vector2(id-end).length_squared()
		if path.size()>1 and (best.is_empty() or path.size()+gap*.75<dist):
			best=path
			dist=path.size()+gap*.75
	for i in range(1,best.size()):
		result.append(Vector3(best[i].x*CELL,.16,best[i].y*CELL))
	return result

func carry() -> void:
	if not is_instance_valid(board): return
	if board.get_parent()!=g: board.reparent(g,true)
	var side: Vector3=owner.helper.position+Vector3(.63,.14,0).rotated(Vector3.UP,owner.helper.rotation.y)
	board.position=side if g.foot_body_clear(side,side,owner.helper) else owner.helper.position+Vector3(0,.14,0)
	board.rotation.y=owner.helper.rotation.y

func complete() -> bool:
	if finished or incident.is_empty(): return false
	finished=true
	consumed[incident_track]=int(incident.get_slice(":",1))
	owner.assistance_count+=1
	owner.patient_transferred=true
	return true
