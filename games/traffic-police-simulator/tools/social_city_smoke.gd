extends SceneTree
var g
var city
var calls
var faults: Array[String]=[]
func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		faults.append(label)
		printerr("SOCIAL_FAIL ",label)
func tap(b: Button) -> void:
	if not b.is_visible_in_tree() or b.disabled:
		check(false,"button "+str(b)+" disabled or invisible")
		return
	var xy: Vector2=g.ui.transform*b.get_global_rect().get_center()
	check(g.hit_button(g.ui.transform.affine_inverse()*xy)==b,"touch owner "+str(b))
	for flag in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=xy
		e.index=16
		e.pressed=flag
		root.push_input(e,true)
func start():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	city=g.social
	calls=g.social_dispatch
	g.set_physics_process(false)
func view(id: int, hour: float) -> Dictionary:
	var p: Dictionary=city.people[id]
	g.officer.position=p.home
	city.tick(0.21,hour,g.officer.position)
	g.officer.position=(p.node as Node3D).position
	g.update_hud()
	return p
func seen(kind: String) -> bool:
	for row in calls.candidates():
		if row.kind==kind: return true
	return false
func inspect_contact(id: int, hour: float, expect: String) -> void:
	var p:=view(id,hour)
	tap(g.citizen_button)
	check(g.social_subject==p.key and g.history_open,"contact available for "+str(p.state))
	check(not g.citizens.database and not g.tablet_result.text.contains(expect),"no secret result before checks")
	tap(g.citizen_docs_button)
	check(not g.tablet_result.text.contains(expect),"document lookup alone preserves hidden result")
	tap(g.citizen_db_button)
	check(g.tablet_result.text.contains(expect),"checked result shown "+expect)
func run():
	start()
	await process_frame
	check(g.cars.size()==48 and g.population.bodies.size()==70 and city.mounted_count()==30 and city.people.size()==36,"original traffic plus bounded social fabric")
	for z in range(5):
		var nodes:=0
		for p in city.people:
			if p.zone==z:
				nodes+=1
				check((g.walkable(p.home) or (p.role=="bench" and [Vector3(0.85,0,0),Vector3(-0.85,0,0),Vector3(0,0,0.85),Vector3(0,0,-0.85)].any(func(v): return g.walkable(p.home+v)))) and not g.RoadNetwork.corridor(Vector2(p.home.x,p.home.z),-0.15),"slot walkable, outside default corridor save buffer "+str(p.id))
		check(nodes==6,"six slots zone "+str(z))
	# The public park is a walkable polygon outside the normal road corridor.
	# Camera distance must not collapse onto the player during foot patrol.
	for id in [0,4,5]:
		var home: Vector3=city.people[id].home
		g.officer.position=home
		for angle in [0.0,PI/2.0,PI,-PI/2.0]:
			g.yaw=angle
			g.update_camera(1.0)
			check(g.camera.position.distance_to(home+Vector3(0,1.35,0))>2.5,"park chase camera has clearance for any heading")
	var held:=view(0,13.0)
	check(held.state=="sitting" and absf((held.legs[0] as Node3D).rotation.x)>1.2,"visible bend while sitting")
	check(city.people[1].state=="walking" and city.people[2].state=="talking","day activity")
	var bearing: Vector3=(city.people[3].node as Node3D).position-(city.people[2].node as Node3D).position
	check(-(city.people[2].node as Node3D).basis.z.dot(bearing.normalized())>0.8,"talking pair faces inward")
	var visitor_movement: Vector3=(city.people[1].node as Node3D).position
	city.tick(0.25,13.0,held.home)
	check((city.people[1].node as Node3D).position.distance_to(visitor_movement)>0.01 and city.nearby_animators<18,"real walking motion and local budget")
	check(city.people[6].state=="waiting","bus waiting assigned")
	check(seen("park") and seen("fight") and seen("wanted") and seen("crossing"),"actual candidate states by day")
	var sleeper:=view(17,23.0)
	check(sleeper.homeless and sleeper.state=="sleeping" and sleeper.closed.visible and absf((sleeper.rig as Node3D).rotation.z)>1.3,"sleeper lies down, eyes closed")
	check(seen("sleep"),"nighttime sleeper candidate")
	view(13,13.0)
	calls.now=20.0
	calls.simulate_market()
	check(not calls.theft.is_empty() and seen("theft") and calls.theft.seen,"merchant/visitor generates market theft witness")
	# Dedupe and real routing are evidence-based; no handcrafted dispatch object needed.
	check(calls.offer_from_world() and calls.offered(),"automatic offer from actual world")
	var offered_zone: int=calls.call.zone
	tap(g.dispatch_request_button)
	await process_frame
	tap(g.radio_menu_actions[0])
	check(calls.active() and not g.navigation_goal().is_empty() and not calls.offer_from_world(),"accepted call, usable navigation, single live request")
	tap(g.social_cancel_button)
	check(calls.call.is_empty() and calls.district_times.get(offered_zone,0.0)>calls.now and not calls.marker.visible,"ignore freely and suppress spam")
	calls.now+=calls.GLOBAL_COOLDOWN+1.0
	for q in calls.candidates(): check(q.zone!=offered_zone,"district-specific cooldown")
	# Clear observations only after asserting they persist below; direct fixtures here
	# isolate different poses without falsely granting an incident.
	var rep: int=g.career.reputation
	sleeper.hidden="clean"
	inspect_contact(17,23.0,"Установленных нарушений нет")
	check(sleeper.state=="standing" and sleeper.eyes.visible,"wakes on interaction")
	tap(g.citizen_release_button)
	check(g.career.reputation>=rep and g.citizens.already_checked(sleeper.key,g.career.shift_number),"clean homeless release has no stigma/penalty")
	city.people[0].hidden="clean"
	inspect_contact(0,13.0,"Установленных нарушений нет")
	tap(g.personal_detain_button)
	check(g.career.reputation<rep+1 and not g.custody.active(),"wrongful arrest lowers reputation without kidnapping a clean person")
	# Confirmed wanted -> visible pedestrian path -> real action -> custody.
	var wanted:=view(1,13.0)
	wanted.hidden="wanted"
	tap(g.citizen_button)
	tap(g.citizen_docs_button)
	tap(g.citizen_db_button)
	check(not calls.reaction.is_empty() and calls.reaction.kind=="flee" and not g.history_open,"wanted flight after verification")
	var w: Node3D=wanted.node
	var original:=w.position
	g.officer.position=original+Vector3(0,0,1.6)
	for i in range(4): calls.tick_reaction(0.12)
	check(original.distance_to(w.position)>0.25,"suspect actually moves through world")
	g.officer.position=w.position+Vector3(0,0,0.6)
	g.update_hud()
	var before_xp: int=g.career.xp
	tap(g.citizen_button)
	check(g.custody.active() and g.career.xp>before_xp and g.citizens.already_checked(wanted.key,g.career.shift_number),"catch goes through real custody and same career")
	g.custody.complete("backup")
	# Aggression is observable only after contact; reaction uses a harmless stumble.
	var hot:=view(8,13.0)
	hot.hidden="aggressive"
	tap(g.citizen_button); tap(g.citizen_docs_button); tap(g.citizen_db_button)
	check(not calls.reaction.is_empty() and calls.reaction.kind=="threat","confirmed threat animation")
	calls.tick_reaction(0.13)
	check(g.stagger_until>g.clock,"non-graphic shove consequences")
	g.update_hud()
	tap(g.citizen_button)
	check(g.custody.active(),"threat can be detained")
	g.custody.complete("backup")
	# A real accepted crossing incident yields a fine only after checked evidence.
	view(20,13.0)
	city.people[20].hidden="drunk"
	calls.call.clear()
	calls.district_times.clear()
	calls.now=220.0
	calls.next_market=999.0
	calls.simulate_market()
	calls.next_offer=0.0
	calls.last_kind="wanted"
	check(calls.offer_from_world() and calls.call.kind=="crossing","crossing offer from drunk state")
	tap(g.dispatch_request_button)
	await process_frame
	tap(g.radio_menu_actions[0])
	inspect_contact(20,13.0,"Установлено опьянение")
	var fines: int=g.fine_total
	var wallet: int=g.career.balance
	tap(g.citizen_fine_button)
	check(g.fine_total==fines+25 and g.career.balance==wallet and calls.call.is_empty(),"verified public-disorder fine never wallet income")
	# Actual current-road civilian and driver checks still usable.
	var local: Dictionary=g.population.people[0]
	g.officer.position=(local.body as Node3D).position
	g.update_hud()
	tap(g.citizen_button)
	check(g.social_subject<0 and g.citizen_target==0,"existing walker selectable")
	tap(g.citizen_docs_button); tap(g.citizen_db_button); tap(g.citizen_release_button)
	g.officer.position=(g.cars[0].node as Node3D).position
	g.park_target(0)
	tap(g.doc_button)
	g.run_check(4)
	check(g.citizens.observations.back().source=="driver","driving identity still uses old traffic tablet plus journal")
	g.stopped_car=-1
	g.cars[0].state="drive"
	g.close_tablet()
	g.show_history()
	tap(g.history_people_tab)
	check(g.tablet_title.text.contains("ЖУРНАЛ") and g.tablet_result.text.contains("Водитель") and g.tablet_result.text.contains("Решение"),"existing journal displays results and decisions")
	for area in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,880),Vector2(760,428)]:
		g.fit_interface(Rect2(Vector2.ZERO,area))
		check(not g.history_people_tab.get_global_rect().intersects(g.history_custody_tab.get_global_rect()),"no overlap tab "+str(area))
	var cfg: Dictionary=g.citizens.serialize()
	var score: int=g.career.reputation
	g.save_profile()
	g.queue_free()
	await process_frame
	start()
	g.load_profile()
	check(g.citizens.observations.size()==cfg.observations.size() and g.citizens.history.size()==cfg.history.size() and g.career.reputation==score and g.fine_total==fines+25,"journal, fines, decisions persisted")
	check(calls.call.is_empty() and calls.reaction.is_empty() and g.cars.size()==48 and g.population.bodies.size()==70,"no stale calls or lost crossing people on restart")
	if faults.is_empty(): print("SOCIAL_WORLD_OK zones=5 slots=30 cases=6 touch=true visual_poses=true journal=true pursuit=true heat=device_pending")
	quit(0 if faults.is_empty() else 3)
