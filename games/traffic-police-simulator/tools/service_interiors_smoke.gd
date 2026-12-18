extends SceneTree
var g
var failures: Array[String]=[]
var start_city: int
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")

func checked(ok: bool,message: String) -> void:
	if not ok:
		failures.append(message)
		printerr("SERVICE_INTERIORS_FAIL ",message)

func tap(b: Button) -> void:
	var p:=b.get_global_rect().get_center()
	checked(b.visible and not b.disabled and g.hit_button(p)==b,"visible HUD control: "+b.text)
	var t: Vector2=g.ui.transform*p
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=10;e.position=t;e.pressed=down
		root.push_input(e,true)

func walk_to(point: Vector3) -> void:
	g.yaw=0
	for i in range(190):
		var here: Vector3=g.officer.position
		var delta:=Vector2(point.x-here.x,point.z-here.z)
		if delta.length()<0.09: break
		g.move_officer(delta.limit_length(1.0),0.035,false)
	checked(Vector2(g.officer.position.x-point.x,g.officer.position.z-point.z).length()<0.22,"walk to "+str(point)+" from "+str(g.officer.position))
	g.update_camera(1.0)
	g.update_hud()

func room(kind: String) -> void:
	var door: Vector3=g.interiors.exterior(kind,g.STATION_POINT)
	g.officer.position=door+Vector3(-2.3,0,0) if kind!="police" else door
	g.update_hud()
	if kind!="police":
		checked(not g.station_button.visible,"no entry from outside doorstep: "+kind)
		g.toggle_station()
		checked(not g.indoors,"direct stale input cannot enter from afar")
		walk_to(door)
	var exact: Vector3=g.officer.position
	if kind=="police":
		checked(g.profession=="none" and not g.station_button.visible,"police interior employee only")
		tap(g.workplace_button)
		checked(g.profession=="police","hired at physical station")
		tap(g.shift_board_button)
		checked(g.career.active,"start shift from work marker")
	tap(g.station_button)
	checked(g.indoors and g.interiors.active==kind,"opens intended room "+kind)
	checked(g.overlay.indoors and g.overlay.interior_kind==kind and not g.dispatch_request_button.visible,"indoor minimap; no street UI")
	var local: Vector3=g.interiors.origin(g.station)
	checked(g.walkable(g.officer.position) and not g.walkable(local+Vector3(12.30,0.16,0)),"floor/outer wall "+kind)
	for other in ["medical","fire"]:
		checked(g.interiors.room_node(other).visible==(kind==other),"only intended visual room is rendered")
	checked(g.station.root.visible==(kind=="police"),"no visible inter-room leak")
	var crew: Array=g.interiors.people[kind]
	checked(crew.size()==4 and g.cars.size()==start_city,"4 staff without adding road vehicles")
	for item in crew: checked(not g.walkable(item.node.global_position),"worker collider")
	var first: Vector3=crew[1].node.position if kind!="police" else crew[3].node.position
	for i in range(160): g.interiors.tick(0.04,g.officer.position,g.station)
	var now: Vector3=crew[1].node.position if kind!="police" else crew[3].node.position
	checked(first.distance_to(now)>=0.20,"NPC actually moves: "+kind)
	if kind=="police":
		walk_to(local+Vector3(0,0.16,3.02))
		walk_to(local+Vector3(-7.48,0.16,3.02))
		walk_to(local+Vector3(-7.48,0.16,-2.98))
		checked(not g.station_button.visible,"exit not available from report desk")
		g.toggle_station()
		checked(g.indoors,"direct stale exit from report desk denied")
		var balance: int=g.career.balance
		var expected_xp: int=g.career.xp
		tap(g.station_action_button)
		checked(g.history_open and g.career_view and g.career.last_review_shift==g.career.shift_number,"actual report opens live rank panel and records shift")
		checked(g.career.balance==balance and g.career.xp==expected_xp,"report has no repeated award or gate")
		tap(g.tablet_close)
		walk_to(local+Vector3(-7.48,0.16,3.05))
		walk_to(local+Vector3(0,0.16,3.05))
	else:
		var logical: int=0 if kind=="medical" else 1
		var source: Dictionary=g.interiors.AREAS[kind][logical]
		var point: Vector3=local+source.point+Vector3(0,0.16,0)
		var path:=Vector3(point.x,0.16,local.z+3.42)
		walk_to(local+Vector3(0,0.16,4.35))
		walk_to(path)
		walk_to(point)
		tap(g.station_action_button)
		checked(g.interiors.last_action==logical and not g.interiors.briefing.is_empty(),"actual desk/engine interaction "+kind)
		if kind=="medical":
			checked(g.interiors.patient_rows.size()==4 and not g.walkable(local+Vector3(4.22,0.16,-5.12)),"4 occupied bedside collision props")
			checked(g.interiors.briefing.contains("4 пациента"),"reception reflects displayed roster")
		else:
			checked(is_instance_valid(g.interiors.room_node("fire").get_node("TrainingBayFireEngine")) and not g.walkable(local+Vector3(-5.8,0.16,-2.37)),"garage engine has actual footprint")
		walk_to(path)
		walk_to(local+Vector3(0,0.16,4.36))
	walk_to(local+Vector3(0,0.16,6.62))
	tap(g.station_button)
	checked(not g.indoors and g.interiors.active=="" and g.officer.position==exact,"same exact published exterior threshold "+kind)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(4): await process_frame
	start_city=g.cars.size()
	checked(g.profession=="none" and not g.indoors and start_city==48,"fresh civilian with unchanged city population")
	room("medical")
	room("fire")
	room("police")
	if failures.is_empty(): print("SERVICE_INTERIORS_OK roles=3 workers=12 beds=4 walk=true doorstep=true report=true engine=true live_npcs=true collision=true real_touch=true")
	quit(0 if failures.is_empty() else 1)
