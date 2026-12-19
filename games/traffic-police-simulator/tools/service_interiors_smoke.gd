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

func finger(index: int, p: Vector2, down: bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=g.ui.transform*p
	e.pressed=down
	root.push_input(e,true)

func tap(b: Button) -> void:
	var p:=b.get_global_rect().get_center()
	checked(b.visible and not b.disabled and g.hit_button(p)==b,"visible HUD control: "+b.text)
	for down in [true,false]:
		finger(10,p,down)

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

func check_board() -> void:
	var rows: Array[String]=g.station.board_rows
	checked(rows.size()==5 and rows[0].begins_with("СМЕНА") and g.station.board_labels[2].text==rows[1],"on-duty physical board labels")
	checked(g.station.root.get_node("LiveDispatchBoard").is_visible_in_tree(),"wall board is a visible and physical scene node")
	checked(g.zone_events.try_start(0),"real city-state source starts a report")
	g.update_hud()
	checked(g.station.board_rows[1].contains("Центральном"),"live district event refreshes while inside")
	g.zone_events.clock+=100.0
	g.update_hud()
	checked(not g.station.board_rows[1].contains("Центральном"),"expired district report is not shown")
	g.social_dispatch.call={"kind":"wanted","phase":"offered","key":12345678,"zone":0,"actual_wanted":true,"private_note":"HIDDEN_FLAG"}
	g.update_hud()
	checked(g.station.board_rows[1].begins_with("Сообщение:") and not str(g.station.board_rows).contains("12345678") and not str(g.station.board_rows).contains("HIDDEN_FLAG"),"only public reporter category, no identity/flag")
	g.social_dispatch.call["phase"]="accepted"
	g.update_hud()
	checked(g.station.board_rows[1].begins_with("Принят:"),"active social phase")
	g.social_dispatch.call.clear()
	g.dispatch.begin(0,1)
	g.update_hud()
	checked(g.station.board_rows[1]=="Ожидает ответа · Поломка","official call offer, no fake queue")
	g.dispatch.act(false)
	g.update_hud()
	checked(g.station.board_rows[1]=="В пути · Поломка","official call phase")
	g.dispatch.reset()
	g.dispatch_log.assign([
		{"id":19,"type":"ДТП","plate":"PRIVATE-PLATE","result":"Отклонён","bonus":0},
		{"id":20,"type":"Поломка","plate":"PRIVATE-PLATE","result":"Не выполнен","bonus":0,"decision":"PRIVATE-DETAIL"},
		{"id":21,"type":"ДТП","plate":"PRIVATE-PLATE","result":"Выполнен","bonus":100}])
	g.save_profile()
	g.dispatch_log.clear()
	g.load_profile()
	g.update_hud()
	var recent: Array[String]=g.station.board_rows
	checked(recent[3].begins_with("№021") and recent[4].begins_with("№020") and not str(recent).contains("PRIVATE"),"real reload, two recent cases, no identifier or raw detail")
	g.career.active=false
	g.update_hud()
	checked(g.station.board_rows[0].begins_with("ВНЕ СМЕНЫ") and g.station.board_rows[1].contains("только на смене"),"off-duty read-only board")
	g.career.active=true

func check_door(downward: bool) -> void:
	checked(g.service_door.hot() and g.service_door.shade.visible and g.service_door.shade.color.a>0.8,"operator sees transition before reveal")
	checked(not g.service_door.title.text.is_empty() and (g.service_door.title.text!="Выход на улицу")==downward,"transition explains destination")
	checked(g.joy_id==g.NO_TOUCH and g.joy_vector==Vector2.ZERO,"moving multi-touch is cleared across doors")
	if g.station_button.visible:
		tap(g.station_button)
		checked(g.indoors==downward,"repeat tap during blackout cannot bounce across threshold")
	g.service_door.advance(0.2)
	checked(not g.service_door.hot() and g.service_door.shade.visible,"short guard cannot lock input")
	g.service_door.advance(0.9)
	checked(not g.service_door.hot() and not g.service_door.shade.visible,"transition naturally dismisses")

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
	# Capture a second finger on the joystick during one entrance and one return.
	if kind=="medical":
		finger(3,g.joy_center+Vector2(32,0),true)
		checked(g.joy_id==3 and not g.joy_vector.is_zero_approx(),"movement is held at outside threshold")
	tap(g.station_button)
	check_door(true)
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
		g.update_camera(1.0)
		checked(not g.first_person and not g.officer.visible and g.camera.position.distance_to(g.officer.position+Vector3(0,1.76,0))<0.08,"tight station doorway must not be filled by the avatar's back")
		check_board()
		walk_to(local+Vector3(0,0.16,3.02))
		checked(not g.first_person and g.officer.visible,"return to the user's third-person view in the open aisle")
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
	if kind=="fire":
		finger(3,g.joy_center+Vector2(32,0),true)
		checked(g.joy_id==3 and not g.joy_vector.is_zero_approx(),"movement is held while returning")
	tap(g.station_button)
	check_door(false)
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
	if failures.is_empty(): print("SERVICE_INTERIORS_OK roles=3 workers=12 beds=4 walk=true doorstep=true report=true engine=true live_npcs=true collision=true real_touch=true live_board=true persisted=true moving_door=true")
	quit(0 if failures.is_empty() else 1)
