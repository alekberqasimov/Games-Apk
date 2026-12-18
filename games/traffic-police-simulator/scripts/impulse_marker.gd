extends RefCounted
# Fictional arcade light tag. It has no real-world equipment, projectile,
# damage, or weapon operation. Only confirmed active reactions can be paused.
const COUNTER:=Vector3(8.65,0.16,-30.1)
const UNIT_PRICE:=120
const PACK_PRICE:=24
const PACK_SIZE:=8
const CAPACITY:=32
const REACH:=9.5
const TOUCH_RADIUS:=48.0
const EFFECT_SECONDS:=5.25
var g
var owned:=false
var charges:=0
var aiming:=false
var last_pulse:=-30.0
var journal: Array[Dictionary]=[]
var buy_button: Button
var arm_button: Button
var fire_button: Button
var reticle: Label
var fx: MeshInstance3D
var fx_end:=0.0
var fx_material: StandardMaterial3D

func setup(game) -> void:
	g=game
	var sign: Label3D=g.taxi.label3(g,"СЛУЖЕБНЫЕ МАРКЕРЫ",COUNTER+Vector3(0.25,2.05,0),0.005,Color("#a9e7d6"))
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.visibility_range_end=35.0
	buy_button=g.button_at("",Rect2(0,0,204,48),purchase)
	arm_button=g.button_at("",Rect2(0,0,156,50),toggle)
	fire_button=g.button_at("",Rect2(0,0,156,57),pulse)
	reticle=Label.new()
	reticle.text="⊕"
	reticle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reticle.add_theme_font_size_override("font_size",31)
	reticle.add_theme_color_override("font_color",Color("#a9f2ef"))
	reticle.add_theme_color_override("font_outline_color",Color("#0c262d"))
	reticle.add_theme_constant_override("outline_size",3)
	g.overlay.add_child(reticle)
	var ring:=TorusMesh.new()
	ring.inner_radius=0.24
	ring.outer_radius=0.31
	ring.rings=12; ring.ring_segments=6
	fx=MeshInstance3D.new()
	fx.mesh=ring
	fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.rotation.x=PI*0.5
	fx_material=StandardMaterial3D.new()
	fx_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fx.material_override=fx_material
	g.add_child(fx)
	fx.hide()

func layout(size: Vector2) -> void:
	g.place_control(buy_button,Rect2(480,451,227,48))
	g.place_control(arm_button,Rect2(size.x-574,size.y-232,161,49))
	g.place_control(fire_button,Rect2(size.x-574,size.y-165,161,57))
	g.place_control(reticle,Rect2(size*0.5-Vector2(26,26),Vector2(52,52)))

func can_use() -> bool:
	return g.profession=="police" and g.career.can_accept() and not (g.driving or g.indoors or g.tablet_open or g.history_open or g.radio_panel.visible or g.profession_select.visible or g.custody.active() or g.dispatch.active() or g.pursuit.active() or g.roads.manual_node>=0)

func next_cost() -> int: return PACK_PRICE if owned else UNIT_PRICE
func at_counter() -> bool:
	return g.profession=="police" and not (g.driving or g.indoors or g.tablet_open or g.history_open or g.radio_panel.visible or g.profession_select.visible) and g.officer.position.distance_squared_to(COUNTER)<3.2*3.2

func refresh() -> void:
	var usable: bool=owned and can_use() and not at_counter()
	if not usable: aiming=false
	buy_button.visible=at_counter()
	buy_button.text="Заряды ×%d · %d AZN"%[PACK_SIZE,PACK_PRICE] if owned else "Маркер · %d AZN"%UNIT_PRICE
	buy_button.disabled=g.career.balance<next_cost() or (owned and charges+PACK_SIZE>CAPACITY)
	arm_button.visible=usable
	arm_button.text="Убрать маркер" if aiming else "Маркер · %d"%charges
	fire_button.visible=usable and aiming
	fire_button.disabled=charges<=0
	fire_button.text="Импульс · %d"%charges if charges>0 else "Нет зарядов"
	reticle.visible=fire_button.visible

func purchase() -> void:
	if not at_counter() or (owned and charges+PACK_SIZE>CAPACITY): return
	if not g.career.spend(next_cost(),"Заряды светового маркера" if owned else "Служебный световой маркер"): return
	charges+=PACK_SIZE if owned else 4
	owned=true
	g.notice="Маркер и заряды записаны в снаряжение. На смене цельтесь только в подтверждённого нарушителя."
	g.save_profile()
	g.update_hud()

func toggle() -> void:
	if not owned or not can_use() or at_counter(): return
	aiming=not aiming
	if aiming: g.notice="Совместите значок в центре экрана с персонажем. Ошибочная отметка снижает репутацию."
	g.update_hud()

func save_data() -> Dictionary:
	return {"v":1,"owned":owned,"charges":charges,"journal":journal.duplicate(true)}

func restore(data: Variant) -> void:
	if not data is Dictionary: return
	owned=bool(data.get("owned",false))
	charges=clampi(int(data.get("charges",0)),0,CAPACITY) if owned else 0
	aiming=false
	journal.clear()
	var rows: Variant=data.get("journal",[])
	if rows is Array:
		for row in rows:
			if row is Dictionary and row.has_all(["shift","result"]): journal.append(row.duplicate())
	while journal.size()>16: journal.pop_front()

func log_line(message: String) -> void:
	journal.append({"shift":g.career.shift_number,"result":message})
	while journal.size()>16: journal.pop_front()

func readable() -> Array[String]:
	var tail: Array[String]=[]
	for i in range(journal.size()-1,maxi(-1,journal.size()-5),-1): tail.append("Световой маркер · "+String(journal[i].result))
	return tail

func target_metric(actor: Node3D) -> float:
	if not is_instance_valid(actor) or not actor.visible or g.officer.position.distance_squared_to(actor.position)>REACH*REACH: return INF
	var eye: Vector3=g.officer.position+Vector3(0,1.52,0)
	var point: Vector3=actor.position+Vector3(0,1.05,0)
	if g.camera.is_position_behind(point): return INF
	var screen: Vector2=g.camera.unproject_position(point)
	var delta: Vector2=screen-g.camera.get_viewport().get_visible_rect().get_center()
	if delta.length_squared()>TOUCH_RADIUS*TOUCH_RADIUS: return INF
	for tick in range(1,12):
		var ray: Vector3=eye.lerp(point,float(tick)/12.0)
		if not g.city_space.camera_open(ray): return INF
		for v in g.parked_bodies+[g.patrol_car]:
			if is_instance_valid(v) and v.visible and g.CitySpace.vehicle_person(v.position,v.rotation.y,ray-Vector3(0,0.36,0),1.02,2.12): return INF
		for c in g.traffic_index.near(ray,g.cars):
			var v: Node3D=c.node
			if c.state!="impounded" and v.visible and g.CitySpace.vehicle_person(v.position,v.rotation.y,ray-Vector3(0,0.36,0),1.02,2.12): return INF
	return delta.length_squared()+g.officer.position.distance_squared_to(actor.position)*0.3

func target() -> Dictionary:
	var found: Dictionary={}
	var cost:=INF
	var reaction: Dictionary=g.social_dispatch.reaction
	if not reaction.is_empty():
		cost=target_metric(reaction.node)
		if cost<INF: found={"key":reaction.key,"actor":reaction.node,"live_case":true}
	for p in g.social.people:
		if not reaction.is_empty() and p.key==reaction.key: continue
		var actor: Node3D=p.node
		var candidate:=target_metric(actor)
		if candidate<cost:
			cost=candidate
			found={"key":p.key,"actor":actor,"live_case":false}
	for p in g.population.people:
		if not reaction.is_empty() and p.citizen_id==reaction.key: continue
		if p.crossing: continue
		var actor: Node3D=p.body
		var candidate:=target_metric(actor)
		if candidate<cost:
			cost=candidate
			found={"key":p.citizen_id,"actor":actor,"live_case":false}
	return found

func tick() -> void:
	if fx.visible and g.clock>=fx_end: fx.hide()

func pulse() -> void:
	if not aiming or not owned or charges<=0 or not can_use() or at_counter() or g.clock-last_pulse<0.67: return
	last_pulse=g.clock
	charges-=1
	var hit:=target()
	if hit.is_empty():
		g.notice="Промах. Один заряд израсходован."
		log_line(g.notice)
	else:
		var actor: Node3D=hit.actor
		fx.position=actor.position+Vector3(0,1.15,0)
		fx_end=g.clock+0.48
		fx.show()
		if hit.live_case and g.social_dispatch.pause_verified_reaction(int(hit.key),EFFECT_SECONDS):
			fx_material.albedo_color=Color("#61dfdc")
			g.notice="Подтверждённый участник остановился. Подойдите: дальнейшее решение за вами."
			log_line("Подтверждённая реакция приостановлена; вознаграждения за импульс нет.")
		else:
			g.social.startle(int(hit.key),g.officer.position)
			g.population.startle(int(hit.key),g.clock)
			fx_material.albedo_color=Color("#ffd380")
			var before: int=g.career.reputation
			g.career.register_event("case_wrong")
			g.notice="Нет подтверждённого основания. Ошибка записана; репутация %d."%(g.career.reputation-before)
			log_line(g.notice)
	g.save_profile()
	g.update_hud()
