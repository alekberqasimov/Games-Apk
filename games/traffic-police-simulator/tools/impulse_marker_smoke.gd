extends SceneTree
var g
var problems: Array[String]=[]
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		problems.append(label)
		printerr("ARCADE_MARKER_FAIL ",label)
func tap(b: Button) -> void:
	if not b.visible or b.disabled or g.hit_button(b.get_global_rect().get_center())!=b:
		check(false,"actual touch unavailable: "+b.text+" @ "+str(g.officer.position))
		return
	var p: Vector2=g.ui.transform*b.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=61; e.position=p; e.pressed=down
		root.push_input(e,true)
func look_at_actor(actor: Node3D) -> void:
	g.camera.position=g.officer.position+Vector3(0,1.67,0)
	g.camera.look_at(actor.position+Vector3(0,1.05,0))
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for i in range(5): await process_frame
	var m=g.impulse_marker
	g.career.balance=200
	g.officer.position=m.COUNTER
	g.update_hud()
	check(not m.buy_button.visible,"civilian no equipment/charge shop")
	m.purchase()
	check(g.career.balance==200 and not m.owned,"civilian cannot call purchase handler")
	g.officer.position=g.STATION_POINT
	g.update_hud()
	tap(g.workplace_button)
	tap(g.shift_board_button)
	g.yaw=0
	for i in range(55): g.move_officer(Vector2(0,-1),0.025,true)
	g.update_hud()
	tap(m.buy_button)
	check(m.owned and m.charges==4 and g.career.balance==80,"real device purchase and initial consumables")
	tap(m.buy_button)
	check(m.charges==12 and g.career.balance==56 and g.career.wallet_history.back().amount==-24,"refill spends exact amount once")
	var innocent: Dictionary=g.social.people[1]
	innocent.hidden="clean"
	g.officer.position=innocent.home+Vector3(-3.0,0,0)
	g.social.tick(0.2,13.0,g.officer.position)
	g.update_hud()
	tap(m.arm_button)
	look_at_actor(innocent.node)
	var before: int=g.career.reputation
	tap(m.fire_button)
	check(m.charges==11 and g.career.reputation==before-5 and innocent.get("leaving_until",0.0)>g.social.clock_acc and m.fx.visible,"clean hit visibly startles, charge and reputation change")
	g.clock+=0.75
	g.camera.look_at(g.camera.position+Vector3(0,5,-1))
	tap(m.fire_button)
	check(m.charges==10 and g.career.reputation==before-5 and m.journal.back().result.contains("Промах"),"miss spends charge without unjust sanction")
	tap(m.arm_button)
	var suspect: Dictionary=g.social.people[2]
	suspect.hidden="wanted"
	g.officer.position=suspect.home+Vector3(-2.15,0,0.15)
	g.social.tick(0.2,13.0,g.officer.position)
	g.update_hud()
	tap(g.citizen_button)
	tap(g.citizen_docs_button)
	check(not g.citizens.database,"documents do not reveal database result")
	tap(g.citizen_db_button)
	check(not g.social_dispatch.reaction.is_empty() and g.social_dispatch.reaction.key==suspect.key,"actual verified database starts credible fleeing reaction")
	if not g.social_dispatch.reaction.is_empty():
		g.clock+=0.75
		tap(m.arm_button)
		look_at_actor(suspect.node)
		var prior_xp: int=g.career.xp
		tap(m.fire_button)
		check(m.charges==9 and float(g.social_dispatch.reaction.get("marker_pause",0))>3.0 and g.career.xp==prior_xp and not g.custody.active(),"verified reaction pauses, no reward or automatic custody")
		var pos: Vector3=suspect.node.position
		g.social_dispatch.tick_reaction(0.25)
		check(suspect.node.position.distance_to(pos)<0.001,"stopped person does not move at pulse pause")
	g.save_profile()
	m.owned=false
	m.charges=0
	m.journal.clear()
	g.load_profile()
	check(m.owned and m.charges==(9 if problems.is_empty() else m.charges) and m.journal.size()>=2 and g.career.balance==56,"equipment, journal, charges, wallet restore")
	g.change_work("taxi")
	g.update_hud()
	check(not m.fire_button.visible and not m.arm_button.visible,"other profession cannot pulse")
	if problems.is_empty(): print("ARCADE_MARKER_SMOKE_OK shop=true charges=true genuine_reaction=true unjust_penalty=true save=true civilian_fence=true")
	quit(0 if problems.is_empty() else 1)
