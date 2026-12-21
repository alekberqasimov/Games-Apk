extends RefCounted
## Один локальный игровой эпизод. Никаких групп целей игрока: только два собственных актёра и лёгкие эффекты.
const Space = preload("res://scripts/city_space.gd")
const Roads = preload("res://scripts/road_network.gd")
const Cue: AudioStream = preload("res://features/weapon_step1/ActionCue.wav")
const SITES := [Vector3(15.0,0.16,33.0),Vector3(17.0,0.16,33.0),Vector3(-33.0,0.16,24.0)]
const COLORS := [Color("#e3a863"),Color("#72c6ce")]
const COATS := [Color("#623f48"),Color("#31596d")]
const PULSE_AT := [0.05,0.98,1.91,2.86,3.86,4.94]
const START_RADIUS := 29.0
const EXIT_RADIUS := 78.0
const QUIET_SECONDS := 92.0
enum Phase { IDLE, CONFRONT, EXCHANGE, RETREAT, COOLDOWN }
signal shot(shooter: int,receiver: int)
signal completed

var site := Vector3.INF
var approach_point := Vector3.INF
var axis := Vector3.RIGHT
var actors: Array[Node3D] = []
var torsos: Array[Node3D] = []
var arms: Array[Node3D] = []
var emitters: Array[AudioStreamPlayer3D] = []
var flashes: Array[MeshInstance3D] = []
var pulse_materials: Array[StandardMaterial3D] = []
var tracer: MeshInstance3D
var banner: Label3D
var visible_marker := false
var phase := Phase.IDLE
var shot_counts := PackedInt32Array([0,0])
var reaction_counts := PackedInt32Array([0,0])
var recoil := PackedFloat32Array([0.0,0.0])
var flinch := PackedFloat32Array([0.0,0.0])
var completed_count := 0
var aborted_count := 0
var stage_time := 0.0
var quiet_until := 0.0
var pulse_left := 0.0
var beat := 0
var _clock_seen := -1.0
var _view_check_at := 0.0
var _space: Space

func present() -> bool:
	return site.is_finite() and actors.size()==2

func active() -> bool:
	return phase==Phase.CONFRONT or phase==Phase.EXCHANGE or phase==Phase.RETREAT

func map_position() -> Vector3:
	if not visible_marker: return Vector3.INF
	return approach_point if phase==Phase.IDLE and approach_point.is_finite() else site

func setup(root: Node3D,art,city_space: Space) -> void:
	_space=city_space
	# Проверяем реальные коллизии процедурного города, а не ставим сцену в здание или на автомобильную полосу.
	for point: Vector3 in SITES:
		for tangent: Vector3 in [Vector3.RIGHT,Vector3.FORWARD]:
			var usable:=true
			for step: float in [-4.1,-2.25,0.0,2.25,4.1]:
				var probe:=point+tangent*step
				if not Roads.roadside_clear(probe,0.72) or not city_space.foot_open(probe,0.46):
					usable=false
					break
			if usable:
				site=point
				axis=tangent
				break
		if site.is_finite(): break
	if not site.is_finite(): return
	for i in 2:
		_build_actor(root,art,i)
	# Метка до начала указывает на доступный вход, а не на закрытый стеной центр дворика.
	for walk_in: Vector3 in [site+Vector3(26.0,0.0,2.0),site+Vector3(0.0,0.0,-23.0),site+Vector3(-22.0,0.0,0.0)]:
		if city_space.foot_open(walk_in,0.36) and view_opens_from(walk_in):
			approach_point=walk_in
			break
	var pulse_shape:=BoxMesh.new()
	pulse_shape.size=Vector3(0.052,0.052,1.0)
	tracer=MeshInstance3D.new()
	tracer.name="NpcConflictArcadePulse"
	tracer.mesh=pulse_shape
	tracer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.hide()
	root.add_child(tracer)
	banner=Label3D.new()
	banner.name="NpcConflictWorldLabel"
	banner.text="ПЕРЕСТРЕЛКА"
	banner.position=site+Vector3.UP*2.75
	banner.font_size=46
	banner.pixel_size=0.009
	banner.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	banner.modulate=Color("#ffc590")
	banner.visibility_range_end=55.0
	banner.visibility_range_end_margin=5.0
	banner.hide()
	root.add_child(banner)
	visible_marker=true

func _build_actor(root: Node3D,art,index: int) -> void:
	var actor:=Node3D.new()
	actor.name="Городской актёр Янтарный" if index==0 else "Городской актёр Бирюзовый"
	root.add_child(actor)
	var stance:=Node3D.new()
	actor.add_child(stance)
	var torso: Material=art.material(COATS[index],0.86)
	var accent: Material=art.material(COLORS[index].darkened(0.16),0.84)
	var skin: Material=art.material(Color("#bb8e78") if index==0 else Color("#997560"),0.88)
	var pants: Material=art.material(Color("#2d3544"),0.91)
	var props: Array[MeshInstance3D]=[
		art.oval(stance,Vector3(0,1.12,0),Vector3(0.46,0.70,0.34),torso),
		art.oval(stance,Vector3(0,1.69,0),Vector3(0.26,0.27,0.26),skin),
		art.oval(stance,Vector3(0,1.82,0.01),Vector3(0.27,0.11,0.28),pants),
		art.oval(stance,Vector3(-0.15,0.50,0.03),Vector3(0.17,0.60,0.18),pants),
		art.oval(stance,Vector3(0.15,0.50,-0.05),Vector3(0.17,0.60,0.18),pants),
		art.oval(stance,Vector3(-0.27,1.13,-0.16),Vector3(0.16,0.23,0.33),accent)
	]
	var arm:=Node3D.new()
	arm.position=Vector3(0.25,1.33,-0.07)
	stance.add_child(arm)
	props.append(art.oval(arm,Vector3(0,0,-0.17),Vector3(0.15,0.15,0.39),accent))
	props.append(art.cube(arm,Vector3(0,0.03,-0.39),Vector3(0.13,0.12,0.24),pants))
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=COLORS[index]
	pulse_materials.append(material)
	var flash: MeshInstance3D=art.oval(arm,Vector3(0,0.03,-0.54),Vector3(0.23,0.20,0.24),material)
	props.append(flash)
	for prop in props:
		prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.visibility_range_end=65.0
		prop.visibility_range_end_margin=5.0
	flash.hide()
	var audio:=AudioStreamPlayer3D.new()
	audio.stream=Cue
	audio.max_distance=48.0
	audio.unit_size=4.0
	audio.volume_db=-13.0
	actor.add_child(audio)
	actors.append(actor)
	torsos.append(stance)
	arms.append(arm)
	flashes.append(flash)
	emitters.append(audio)
	actor.hide()

func view_opens_from(player: Vector3) -> bool:
	# Это проверка видимости эпизода из прохода, а не расчёт попаданий.
	if not present() or _space==null: return false
	var eye:=player+Vector3.UP*1.68
	for side: float in [-1.0,1.0]:
		var end:=site+axis*2.25*side+Vector3.UP*1.55
		var pieces:=clampi(ceili(eye.distance_to(end)/0.72),2,48)
		for i in range(1,pieces):
			if not _space.camera_open(eye.lerp(end,float(i)/float(pieces))): return false
	return true

func tick(dt: float,now: float,player: Vector3,outdoors: bool) -> void:
	if not present() or now==_clock_seen: return
	_clock_seen=now
	var near_sq:=Vector2(player.x-site.x,player.z-site.z).length_squared()
	if phase==Phase.COOLDOWN:
		# Не запускаем эпизод снова у стоящего рядом игрока.
		if now>=quiet_until and near_sq>65.0*65.0: phase=Phase.IDLE
		visible_marker=outdoors and phase==Phase.IDLE
		return
	if phase==Phase.IDLE:
		visible_marker=outdoors
		if outdoors and now>=2.0 and now>=_view_check_at and near_sq<=START_RADIUS*START_RADIUS:
			_view_check_at=now+0.27
			if view_opens_from(player): _start()
		return
	visible_marker=outdoors
	if not outdoors or near_sq>EXIT_RADIUS*EXIT_RADIUS:
		aborted_count+=1
		_hide(now)
		return
	var step:=clampf(dt,0.0,0.25)
	stage_time+=step
	pulse_left=maxf(0.0,pulse_left-step)
	if pulse_left<=0.0:
		tracer.hide()
		for flash in flashes: flash.hide()
	match phase:
		Phase.CONFRONT:
			if stage_time>=3.8 or (stage_time>=1.1 and near_sq<=18.0*18.0):
				phase=Phase.EXCHANGE
				stage_time=0.0
				banner.text="ПЕРЕСТРЕЛКА"
		Phase.EXCHANGE:
			while beat<PULSE_AT.size() and stage_time>=PULSE_AT[beat]:
				_pulse(beat%2)
				beat+=1
			if beat==PULSE_AT.size() and stage_time>=5.8:
				phase=Phase.RETREAT
				stage_time=0.0
				banner.text="СТЫЧКА ЗАКОНЧИЛАСЬ"
		Phase.RETREAT:
			for i in 2:
				var side:=1.0 if i==0 else -1.0
				actors[i].position=site+axis*side*(2.25+1.60*clampf(stage_time/1.9,0.0,1.0))
			if stage_time>=2.2:
				completed_count+=1
				_hide(now)
				completed.emit()
				return
	for i in 2:
		recoil[i]=move_toward(recoil[i],0.0,4.4*step)
		flinch[i]=move_toward(flinch[i],0.0,3.0*step)
		arms[i].rotation.x=(0.68 if phase==Phase.CONFRONT else 0.0 if phase==Phase.EXCHANGE else 1.12)-recoil[i]*0.24
		torsos[i].rotation.x=flinch[i]*0.27
		torsos[i].position.y=-flinch[i]*0.13
		torsos[i].rotation.z=sin(stage_time*4.0+float(i))*0.025

func _start() -> void:
	visible_marker=true
	phase=Phase.CONFRONT
	stage_time=0.0
	beat=0
	pulse_left=0.0
	shot_counts.fill(0)
	reaction_counts.fill(0)
	recoil.fill(0.0)
	flinch.fill(0.0)
	for i in 2:
		var side:=1.0 if i==0 else -1.0
		var heading:=-axis*side
		actors[i].position=site+axis*side*2.25
		actors[i].rotation.y=atan2(-heading.x,-heading.z)
		actors[i].show()
		arms[i].rotation.x=0.68
		torsos[i].position=Vector3.ZERO
		torsos[i].rotation=Vector3.ZERO
	banner.text="СТЫЧКА"
	banner.show()

func _pulse(shooter: int) -> void:
	var receiver:=1-shooter
	# Цветная короткая полоска и реакция на заранее заданного актёра; нет баллистики или иных целей.
	var from: Vector3=actors[shooter].global_position+Vector3.UP*1.39
	from=from.lerp(actors[receiver].global_position+Vector3.UP*1.12,0.13)
	var to: Vector3=actors[receiver].global_position+Vector3.UP*1.18
	tracer.position=(from+to)*0.5
	tracer.look_at(to,Vector3.UP)
	tracer.scale=Vector3(1.0,1.0,maxf(0.1,from.distance_to(to)))
	tracer.material_override=pulse_materials[shooter]
	tracer.show()
	for i in 2: flashes[i].visible=i==shooter
	emitters[shooter].play()
	pulse_left=0.15
	recoil[shooter]=1.0
	flinch[receiver]=1.0
	shot_counts[shooter]+=1
	reaction_counts[receiver]+=1
	shot.emit(shooter,receiver)

func _hide(now: float) -> void:
	phase=Phase.COOLDOWN
	stage_time=0.0
	pulse_left=0.0
	visible_marker=false
	quiet_until=now+QUIET_SECONDS
	for i in 2:
		actors[i].hide()
		flashes[i].hide()
		emitters[i].stop()
	banner.hide()
	tracer.hide()

func add_contacts(contacts: Array[Node3D]) -> void:
	if not active(): return
	for actor in actors:
		if actor.visible: contacts.append(actor)
