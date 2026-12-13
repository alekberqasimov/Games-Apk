extends Node3D
# Original Godot 4 prototype: no external models or web wrapper.
const SPEED_LIMIT := 50.0
const EXTENT := 94.0
const LANE := 3.25
const GAP := 8.0
const STOP_LINE := 8.5
const BAY := 31.0
const COLORS := [Color("#e1e4e5"), Color("#364e63"), Color("#b3654d"), Color("#a8b7b6"), Color("#cfac6b"), Color("#52595c")]
var rng := RandomNumberGenerator.new()
var cars: Array[Dictionary] = []
var signals: Array[MeshInstance3D] = []
var materials: Dictionary = {}
var officer: Node3D
var camera: Camera3D
const MobileOverlay = preload("res://scripts/mobile_overlay.gd")
const CityArt = preload("res://scripts/city_art.gd")
const PatrolVehicle = preload("res://scripts/patrol_vehicle.gd")
var patrol_car: PatrolVehicle
var driving := false
var enter_button: Button
var gas_button: Button
var brake_button: Button
var reverse_button: Button
var siren_button: Button
var drive_obstacles: Array[Node3D]=[]
var collision_count := 0
var collision_cooldown := 0.0
var art: CityArt = CityArt.new()
var preview_mode := false
const NO_TOUCH := -999
const MOUSE_TOUCH := -100
const JOY_RADIUS := 78.0
var yaw := 0.0
var pitch := 0.33
var first_person := false
var held: Dictionary = {}
var joy_id := NO_TOUCH
var joy_vector := Vector2.ZERO
var joy_center := Vector2(138,570)
var look_touches: Dictionary = {}
var action_touches: Dictionary = {}
var sensitivity := 1.0
var camera_distance := 6.5
var sprint_enabled := false
var quality := 1
var sun_light: DirectionalLight3D
var overlay: MobileOverlay
var hud_panel: ColorRect
var view_button: Button
var sensitivity_button: Button
var quality_button: Button
var sprint_button: Button
var reset_button: Button
var action_buttons: Array[Button] = []
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var gait_phase := 0.0
var selected: int = -1
var score := 0
var cases := 0
var clock := 0.0
var clock_acc := 0.0
var stopped_car := -1
var examined := false
var notice := "Служебная машина рядом. Подойдите и нажмите «Сесть»."
var ui: CanvasLayer
var status: Label
var evidence: Label
var hint: Label
var doc_button: Button
var stop_button: Button
var fine_button: Button
var release_button: Button
var target_button: Button
var stopped_marker: MeshInstance3D
var test_mode := false

func _ready() -> void:
	rng.seed = 813004
	test_mode = "--smoke" in OS.get_cmdline_user_args()
	preview_mode = "--visual-preview" in OS.get_cmdline_user_args()
	art.prepare()
	build_world()
	build_officer()
	build_traffic()
	build_hud()
	if not test_mode and not preview_mode:
		load_profile()
	apply_quality()
	layout_hud()
	get_viewport().size_changed.connect(layout_hud)
	update_camera(1.0)
	update_hud()
	if test_mode:
		call_deferred("smoke_test")
	elif preview_mode:
		call_deferred("capture_visuals")

func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if materials.has(key):
		return materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.84
	materials[key] = m
	return m

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = pos
	parent.add_child(node)
	return node

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = pos
	parent.add_child(node)
	return node

func build_world() -> void:
	var env := WorldEnvironment.new()
	var world := Environment.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#508cb6")
	sky_mat.sky_horizon_color=Color("#d0e0e6")
	sky_mat.ground_bottom_color=Color("#79796b")
	sky_mat.ground_horizon_color=Color("#d0d6d1")
	sky_mat.sun_angle_max=8.0
	var sky:=Sky.new()
	sky.sky_material=sky_mat
	world.background_mode=Environment.BG_SKY
	world.sky=sky
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("#c9dbe8")
	world.ambient_light_energy=0.83
	env.environment = world
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_energy = 1.22
	sun.light_color=Color("#fff0d9")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	sun_light=sun
	art.cube(self,Vector3(0,-0.21,0),Vector3(208,0.4,208),art.grass_mat)
	art.cube(self,Vector3(0,0.01,0),Vector3(14,0.06,200),art.road_mat)
	art.cube(self,Vector3(0,0.02,0),Vector3(200,0.06,14),art.road_mat)
	for side in [-1,1]:
		# Sidewalks must stop at crossings, not cut across the carriageway.
		for half in [-1,1]:
			art.cube(self,Vector3(side*8.5,0.07,half*54.0),Vector3(3,0.16,92),art.stone_mat)
			art.cube(self,Vector3(half*54.0,0.08,side*8.5),Vector3(92,0.16,3),art.stone_mat)
		for i in range(12,96,8):
			box(self,Vector3(0,0.065,side*i),Vector3(0.14,0.018,3.6),Color("#e5d7ad"))
			box(self,Vector3(side*i,0.075,0),Vector3(3.6,0.018,0.14),Color("#e5d7ad"))
		for i in range(-6,7,2):
			box(self,Vector3(i,0.09,side*7.1),Vector3(1.05,0.02,2.2),Color("#ebe8dc"))
			box(self,Vector3(side*7.1,0.10,i),Vector3(2.2,0.02,1.05),Color("#ebe8dc"))
		box(self,Vector3(3.3,0.09,side*9),Vector3(6.3,0.02,0.24),Color.WHITE)
		box(self,Vector3(side*9,0.095,3.3),Vector3(0.24,0.02,6.3),Color.WHITE)
	# Four marked shoulder bays, beyond the intersection.
	for direction in range(4):
		var bay := road_position(direction,BAY,5.65)
		var outline := box(self,bay+Vector3(0,0.11,0),Vector3(2.5,0.02,12),Color("#587078"))
		outline.rotation.y = heading(direction)
		var lamp := Node3D.new()
		lamp.position = road_position(direction,-10.5,8.4)
		add_child(lamp)
		cylinder(lamp,Vector3(0,1.8,0),0.09,3.6,Color("#586168"))
		lamp.rotation.y=heading(direction)
		box(lamp,Vector3(0,3.72,0),Vector3(0.53,1.10,0.36),Color("#253038"))
		for level in [3.38,3.73,4.08]:
			art.oval(lamp,Vector3(0,level,0.20),Vector3(0.28,0.28,0.10),art.material(Color("#232b2d"),0.35))
		var lens:=art.oval(lamp,Vector3(0,3.73,0.25),Vector3(0.26,0.26,0.085),art.material(Color.RED,0.25,0.0,0.65))
		signals.append(lens)
	# Varied masonry blocks, inset facades, shop fronts and rooftop details.
	for sx in [-1,1]:
		for sz in [-1,1]:
			for ix in range(3):
				for iz in range(3):
					var x: float = sx*(21.0+ix*23.0)
					var z: float = sz*(21.0+iz*23.0)
					var height := rng.randf_range(7.5,17.0)
					var variant:=rng.randi_range(0,4)
					art.decorate_building(self,x,z,height,sx,sz,variant,ix==0 or iz==0)
			for t in range(5):
				var z: float = sz*(15+16*t)
				var x: float = sx*11.6
				cylinder(self,Vector3(x,1.0,z),0.18,2.0,Color("#705e49"))
				var crown := MeshInstance3D.new()
				var mesh := SphereMesh.new()
				mesh.radius=1.65
				mesh.height=3.3
				mesh.radial_segments=10
				mesh.rings=5
				crown.mesh=mesh
				crown.material_override=art.material(Color("#648252"),0.95)
				crown.position=Vector3(x,3.0,z)
				add_child(crown)
				art.oval(self,Vector3(x-0.74,2.95,z+0.30),Vector3(2.1,2.45,2.1),art.material(Color("#567445"),0.95))
				art.oval(self,Vector3(x+0.55,3.32,z-0.55),Vector3(2.0,2.15,2.0),art.material(Color("#799255"),0.95))
	# Street lamps, station shelter and a small parked patrol car.
	for z in [-79,-46,-16,16,46,79]:
		for x in [-9.4,9.4]:
			cylinder(self,Vector3(x,2.8,z),0.09,5.6,Color("#59656a"))
			box(self,Vector3(x,5.65,z),Vector3(1.5,0.22,0.36),Color("#d3d6cd"))
	art.street_details(self)
	art.batch_static(self)
	patrol_car=PatrolVehicle.new()
	add_child(patrol_car)
	patrol_car.position=Vector3(7.8,0.08,-17.0)
	patrol_car.rotation.y=0.0
	patrol_car.setup_visuals(art)

func build_officer() -> void:
	officer=Node3D.new()
	add_child(officer)
	officer.position=Vector3(8.6,0.15,-13.0)
	var uniform:=art.material(Color("#293f55"),0.92)
	var dark:=art.material(Color("#202f40"),0.92)
	var skin:=art.material(Color("#b89278"),0.84)
	var belt:=art.material(Color("#242c32"),0.72)
	var badge:=art.material(Color("#b5a474"),0.44,0.3)
	art.oval(officer,Vector3(0,1.16,0),Vector3(0.54,0.65,0.33),uniform)
	art.oval(officer,Vector3(0,0.79,0),Vector3(0.43,0.26,0.32),dark)
	art.cube(officer,Vector3(0,0.78,0),Vector3(0.46,0.085,0.34),belt)
	art.cube(officer,Vector3(0,0.78,-0.181),Vector3(0.105,0.075,0.025),badge)
	art.cube(officer,Vector3(-0.13,1.23,-0.16),Vector3(0.075,0.095,0.02),badge)
	art.cube(officer,Vector3(0.11,1.26,-0.16),Vector3(0.15,0.045,0.02),belt)
	art.cube(officer,Vector3(0,1.22,0.17),Vector3(0.34,0.075,0.02),art.material(Color("#afbec7"),0.75))
	art.taper(officer,Vector3(0,1.51,0),0.085,0.096,0.14,skin)

	for side in [-1,1]:
		var leg := Node3D.new()
		leg.position=Vector3(side*0.14,0.73,0)
		officer.add_child(leg)
		legs.append(leg)
		art.taper(leg,Vector3(0,-0.20,0),0.108,0.091,0.42,dark)
		art.taper(leg,Vector3(0,-0.49,0),0.091,0.066,0.31,dark)
		art.oval(leg,Vector3(0,-0.66,-0.065),Vector3(0.20,0.15,0.32),belt)
		var arm := Node3D.new()
		arm.position=Vector3(side*0.32,1.29,0)
		officer.add_child(arm)
		arms.append(arm)
		art.oval(arm,Vector3(0,-0.045,0),Vector3(0.20,0.23,0.21),uniform)
		art.taper(arm,Vector3(0,-0.22,0),0.083,0.063,0.32,uniform)
		art.taper(arm,Vector3(0,-0.40,0),0.063,0.052,0.15,uniform)
		art.oval(arm,Vector3(0,-0.52,0),Vector3(0.115,0.15,0.10),skin)
		art.cube(arm,Vector3(side*0.066,-0.08,0),Vector3(0.035,0.075,0.08),badge)
	art.oval(officer,Vector3(0,1.67,0),Vector3(0.26,0.30,0.25),skin)
	for side in [-1,1]:
		art.oval(officer,Vector3(side*0.13,1.66,0),Vector3(0.05,0.09,0.065),skin)
		art.oval(officer,Vector3(side*0.047,1.69,-0.122),Vector3(0.030,0.025,0.016),belt)
	art.oval(officer,Vector3(0,1.64,-0.135),Vector3(0.053,0.063,0.046),skin)
	art.taper(officer,Vector3(0,1.82,0),0.175,0.15,0.09,dark)
	art.oval(officer,Vector3(0,1.86,0),Vector3(0.36,0.105,0.34),uniform)
	art.oval(officer,Vector3(0,1.78,-0.14),Vector3(0.29,0.035,0.19),belt)
	art.cube(officer,Vector3(0,1.815,-0.169),Vector3(0.065,0.045,0.025),badge)

	camera=Camera3D.new()
	camera.fov=65
	camera.far=220.0
	add_child(camera)
	camera.make_current()

func car_model(color: Color, police: bool=false, style: int=0, plate: String="AZ 10-AA-001") -> Node3D:
	var n:=Node3D.new()
	add_child(n)
	art.make_vehicle(n,color,style,police,plate)
	return n

# Longitudinal coordinate increases for every stream. Direction 0 north,
# 1 east, 2 south, 3 west. Lateral is positive to its own right.
func road_position(direction: int, progress: float, lateral: float=LANE) -> Vector3:
	match direction:
		0: return Vector3(lateral,0,-progress)
		1: return Vector3(progress,0,lateral)
		2: return Vector3(-lateral,0,progress)
		_: return Vector3(-progress,0,-lateral)

func heading(direction: int) -> float:
	return -direction*PI/2.0

func build_traffic() -> void:
	for d in range(4):
		for i in range(5):
			var color: Color=COLORS[(d*5+i)%COLORS.size()]
			var plate: String="AZ %02d-%s-%03d"%[10+d,["AB","CD","EF","GH"][d],100+i*61]
			var node := car_model(color,false,(d*5+i)%3,plate)
			drive_obstacles.append(node)
			var progress := -89.0+i*15.0
			cars.append({"node":node,"id":d*5+i,"direction":d,"s":progress,"lateral":LANE,"speed":0.0,"desired":rng.randf_range(10.0,19.4),"peak":0.0,"red":false,"entered":false,"state":"drive","license":rng.randf()>0.18,"insurance":rng.randf()>0.22,"plate":plate})
			update_car(cars.back())
	stopped_marker=cylinder(self,Vector3(0,0.1,0),1.6,0.025,Color("#f0c86d"))
	stopped_marker.visible=false

func update_car(c: Dictionary) -> void:
	var node := c["node"] as Node3D
	node.position=road_position(c["direction"],c["s"],c["lateral"])
	node.rotation.y=heading(c["direction"])

# Green for one axis, then all-red clearance before the other.
func axis_green(d: int) -> bool:
	var phase := fmod(clock,32.0)
	return (d%2==0 and phase<11.0) or (d%2==1 and phase>=16.0 and phase<27.0)

func crossing_clear(d: int) -> bool:
	for other in cars:
		if other["direction"]%2!=d%2 and other["s"]>-STOP_LINE+0.01 and other["s"]<STOP_LINE+2.5 and other["state"]!="parked":
			return false
	return true

func patrol_traffic_limit(d: int, c: Dictionary) -> float:
	# Project the parked/player car onto the current lane; brake before its footprint.
	if not is_instance_valid(patrol_car):
		return EXTENT+GAP
	var forward:=road_position(d,1.0,0.0)
	var lateral_axis:=road_position(d,0.0,1.0)
	var along:=patrol_car.position.dot(forward)
	var across:=patrol_car.position.dot(lateral_axis)
	var axis:=Vector3(-sin(patrol_car.rotation.y),0,-cos(patrol_car.rotation.y))
	var right:=Vector3(cos(patrol_car.rotation.y),0,-sin(patrol_car.rotation.y))
	var width:=absf(axis.dot(lateral_axis))*2.26+absf(right.dot(lateral_axis))*1.1
	var length:=absf(axis.dot(forward))*2.26+absf(right.dot(forward))*1.1
	if absf(across-float(c["lateral"]))<width+1.20 and along>float(c["s"])-0.1:
		return along-length-2.35
	return EXTENT+GAP

func advance_traffic(dt: float) -> void:
	clock+=dt
	for d in range(4):
		var stream: Array[Dictionary]=[]
		for c in cars:
			if c["direction"]==d:
				stream.append(c)
		stream.sort_custom(func(a: Dictionary,b: Dictionary)->bool: return a["s"]>b["s"])
		var leader := EXTENT+GAP
		for c in stream:
			if c["state"]=="parked":
				continue
			if c["state"]=="merge":
				var safe := true
				for o in stream:
					if o["id"]!=c["id"] and o["state"]!="parked" and absf(o["s"]-c["s"])<GAP+3.0:
						safe=false
				if not safe:
					continue
				c["lateral"]=move_toward(c["lateral"],LANE,1.2*dt)
				update_car(c)
				if absf(c["lateral"]-LANE)>0.01:
					continue
				c["state"]="drive"
			var s: float=c["s"]
			var limit: float=c["desired"]
			var stop_at := leader-GAP
			stop_at=minf(stop_at,patrol_traffic_limit(d,c))
			if s<=-STOP_LINE and (not axis_green(d) or not crossing_clear(d)):
				stop_at=minf(stop_at,-STOP_LINE)
			if c["state"]=="pulling":
				stop_at=minf(stop_at,BAY)
				limit=minf(limit,8.0)
				if s>18.0:
					c["lateral"]=move_toward(c["lateral"],5.65,1.6*dt)
			var braking:=sqrt(maxf(0.0,2.0*5.0*(stop_at-s)))
			var target:=minf(limit,braking)
			c["speed"]=move_toward(c["speed"],target,(4.8 if target<c["speed"] else 2.5)*dt)
			c["s"]=minf(s+c["speed"]*dt,maxf(s,stop_at))
			if c["s"]>=stop_at-0.001:
				c["speed"]=0.0
			c["peak"]=maxf(c["peak"],c["speed"]*3.6)
			if s<=-STOP_LINE and c["s"]>-STOP_LINE:
				c["entered"]=true
			if c["state"]=="pulling" and c["s"]>=BAY-0.12 and c["speed"]<0.6:
				c["s"]=BAY
				c["speed"]=0.0
				c["state"]="parked"
				c["lateral"]=5.65
				notice="Машина остановилась. Подойдите к ней и запросите документы."
			if c["s"]>=EXTENT-0.01:
				var clear_start:=true
				for o in stream:
					if o["id"]!=c["id"] and o["s"]<(-EXTENT+GAP):
						clear_start=false
				if clear_start:
					c["s"]=-EXTENT
					c["speed"]=0.0
					c["peak"]=0.0
					c["entered"]=false
					c["state"]="drive"
					c["lateral"]=LANE
				else:
					c["speed"]=0.0
			if c["state"]!="parked":
				leader=c["s"] if c["s"]>=s else s
			update_car(c)
	for d in range(4):
		signals[d].material_override=art.material(Color("#6cdb96") if axis_green(d) else Color("#e45445"),0.25,0.0,0.75)

func apply_quality() -> void:
	quality=clampi(quality,0,2)
	sun_light.shadow_enabled=quality>0
	sun_light.directional_shadow_max_distance=[0.0,48.0,85.0][quality]
	camera.far=[115.0,165.0,220.0][quality]
	Engine.max_fps=[30,45,60][quality]

func cycle_quality() -> void:
	quality=(quality+1)%3
	apply_quality()
	if not test_mode:
		save_profile()
	update_hud()

func cycle_sensitivity() -> void:
	sensitivity=1.0 if sensitivity<0.85 else (1.4 if sensitivity<1.2 else 0.7)
	if not test_mode:
		save_profile()
	update_hud()

func toggle_view() -> void:
	first_person=not first_person
	pitch=0.10 if first_person else 0.33
	update_camera(1.0)
	update_hud()

func reset_view() -> void:
	yaw=patrol_car.rotation.y if driving else officer.rotation.y
	pitch=0.10 if first_person else 0.33
	camera_distance=8.0 if driving else 6.5
	update_camera(1.0)

func clear_touches() -> void:
	joy_id=NO_TOUCH
	joy_vector=Vector2.ZERO
	look_touches.clear()
	action_touches.clear()
	held.clear()
	if is_instance_valid(overlay):
		overlay.joy_vector=Vector2.ZERO
		overlay.queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_touches()

func hit_button(pos: Vector2) -> Button:
	for b in action_buttons:
		if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return b
	return null

func has_touch(id: int) -> bool:
	return id==joy_id or look_touches.has(id) or action_touches.has(id)

func update_joystick(pos: Vector2) -> void:
	var raw: Vector2=((pos-joy_center)/JOY_RADIUS).limit_length(1.0)
	var amount:=raw.length()
	joy_vector=Vector2.ZERO if amount<0.10 else raw.normalized()*((amount-0.10)/0.90)
	overlay.joy_vector=joy_vector
	overlay.queue_redraw()

func touch_begin(id: int, pos: Vector2) -> void:
	if has_touch(id):
		return
	var b:=hit_button(pos)
	if b!=null:
		action_touches[id]=b
		if not b.disabled and b.has_meta("hold_key"):
			held[String(b.get_meta("hold_key"))]=true
		return
	if pos.distance_to(joy_center)<=JOY_RADIUS+35.0 and joy_id==NO_TOUCH:
		joy_id=id
		update_joystick(pos)
	elif look_touches.size()<2:
		look_touches[id]=pos

func pinch_span() -> float:
	if look_touches.size()!=2:
		return 0.0
	var values:=look_touches.values()
	var a: Vector2=values[0]
	var b: Vector2=values[1]
	return a.distance_to(b)

func touch_move(id: int, pos: Vector2) -> void:
	if id==joy_id:
		update_joystick(pos)
	elif look_touches.has(id):
		var old: Vector2=look_touches[id]
		var old_span:=pinch_span()
		look_touches[id]=pos
		if look_touches.size()==2:
			var new_span:=pinch_span()
			if not first_person and old_span>12.0 and new_span>12.0:
				camera_distance=clampf(camera_distance*old_span/new_span,3.0,12.0)
		else:
			var delta:=pos-old
			yaw=wrapf(yaw-delta.x*0.0042*sensitivity,-PI,PI)
			pitch=clampf(pitch+delta.y*0.0036*sensitivity,-0.65,1.05)

func touch_end(id: int, pos: Vector2, cancelled: bool=false) -> void:
	if id==joy_id:
		joy_id=NO_TOUCH
		joy_vector=Vector2.ZERO
		overlay.joy_vector=Vector2.ZERO
		overlay.queue_redraw()
	elif action_touches.has(id):
		var b: Button=action_touches[id]
		action_touches.erase(id)
		if is_instance_valid(b) and b.has_meta("hold_key"):
			held[String(b.get_meta("hold_key"))]=false
			return
		if not cancelled and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(pos):
			b.pressed.emit()
	else:
		look_touches.erase(id)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(overlay):
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touch_begin(event.index,event.position)
		else:
			touch_end(event.index,event.position,event.canceled)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		touch_move(event.index,event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed and hit_button(event.position)==null:
				touch_begin(MOUSE_TOUCH,event.position)
				get_viewport().set_input_as_handled()
			elif not event.pressed and has_touch(MOUSE_TOUCH):
				touch_end(MOUSE_TOUCH,event.position)
				get_viewport().set_input_as_handled()
		elif event.pressed and not first_person:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				camera_distance=clampf(camera_distance-0.7,3.0,12.0)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				camera_distance=clampf(camera_distance+0.7,3.0,12.0)
	elif event is InputEventMouseMotion and has_touch(MOUSE_TOUCH):
		touch_move(MOUSE_TOUCH,event.position)
		get_viewport().set_input_as_handled()

func walkable(pos: Vector3) -> bool:
	return (absf(pos.x)<10.0 or absf(pos.z)<10.0) and absf(pos.x)<=90.0 and absf(pos.z)<=90.0

func move_officer(input: Vector2, dt: float, running: bool) -> void:
	var motion:=Vector3(input.x,0,input.y).limit_length(1.0).rotated(Vector3.UP,yaw)
	var speed:=7.5 if running else 3.6
	var step:=motion*speed*dt
	var start:=officer.position
	var next:=start+Vector3(step.x,0,0)
	if walkable(next):
		officer.position=next
	next=officer.position+Vector3(0,0,step.z)
	if walkable(next):
		officer.position=next
	var traveled:=officer.position.distance_to(start)
	if first_person:
		officer.rotation.y=yaw
	elif traveled>0.0001:
		var face:=atan2(-motion.x,-motion.z)
		officer.rotation.y=lerp_angle(officer.rotation.y,face,clampf(dt*14.0,0.0,1.0))
	var swing:=0.0
	if traveled>0.0001:
		gait_phase+=traveled*4.8
		swing=sin(gait_phase)*(0.68 if running else 0.43)
	for i in range(legs.size()):
		var signed_swing:=swing if i==0 else -swing
		legs[i].rotation.x=lerpf(legs[i].rotation.x,signed_swing,clampf(dt*14.0,0.0,1.0))
		arms[i].rotation.x=lerpf(arms[i].rotation.x,-signed_swing*0.8,clampf(dt*14.0,0.0,1.0))

func _physics_process(dt: float) -> void:
	if test_mode or preview_mode:
		return
	var input:=Vector2(float(int(Input.is_physical_key_pressed(KEY_D)))-float(int(Input.is_physical_key_pressed(KEY_A))),float(int(Input.is_physical_key_pressed(KEY_S)))-float(int(Input.is_physical_key_pressed(KEY_W))))
	input=(input+joy_vector).limit_length(1.0)
	var turn:=float(int(Input.is_physical_key_pressed(KEY_E)))-float(int(Input.is_physical_key_pressed(KEY_Q)))
	yaw=wrapf(yaw-turn*dt*1.65,-PI,PI)
	if driving:
		var throttle: float=-input.y
		if held.get("gas",false):
			throttle=1.0
		if held.get("reverse",false):
			throttle=-1.0
		var braking: bool=bool(held.get("brake",false)) or Input.is_physical_key_pressed(KEY_SPACE)
		drive_step(throttle,input.x,braking,dt)
	else:
		move_officer(input,dt,sprint_enabled or Input.is_physical_key_pressed(KEY_SHIFT))
	advance_traffic(dt)
	patrol_car.update_lights(dt)
	update_camera(dt)
	clock_acc+=dt
	if clock_acc>=0.10:
		clock_acc=0.0
		update_hud()

func nearby_patrol_car() -> bool:
	return is_instance_valid(patrol_car) and officer.position.distance_to(patrol_car.position)<5.5

func enter_exit_vehicle() -> void:
	if driving:
		if absf(patrol_car.speed)>0.45:
			notice="Сначала остановите машину."
			return
		var exit_pos:=patrol_car.position+Vector3(-1.85,0.08,0.0).rotated(Vector3.UP,patrol_car.rotation.y)
		if not walkable(exit_pos):
			exit_pos=patrol_car.position+Vector3(1.85,0.08,0.0).rotated(Vector3.UP,patrol_car.rotation.y)
		if not walkable(exit_pos):
			notice="Нет места для выхода. Припаркуйтесь."
			return
		driving=false
		patrol_car.speed=0.0
		patrol_car.set_siren(false)
		patrol_car.set_inside(false)
		officer.position=Vector3(exit_pos.x,0.16,exit_pos.z)
		officer.rotation.y=patrol_car.rotation.y
		yaw=officer.rotation.y
		camera_distance=6.5
		notice="Пеший патруль. Выберите автомобиль."
	else:
		if not nearby_patrol_car():
			notice="Подойдите ближе к служебной машине."
			return
		driving=true
		patrol_car.speed=0.0
		officer.position=patrol_car.position
		yaw=patrol_car.rotation.y
		camera_distance=8.0
		notice="Газ и задний ход справа. Руль слева. Тормоз перед выходом."
	first_person=false
	pitch=0.33
	clear_touches()
	update_camera(1.0)
	update_hud()

func toggle_siren() -> void:
	if not driving:
		return
	patrol_car.set_siren(not patrol_car.siren_on,not test_mode and not preview_mode)
	update_hud()

func drive_step(throttle: float, steer: float, brake: bool, dt: float) -> void:
	var old_heading:=patrol_car.rotation.y
	var was_speed:=absf(patrol_car.speed)
	var hit:=patrol_car.step(throttle,steer,brake,dt,drive_obstacles)
	yaw=wrapf(yaw+wrapf(patrol_car.rotation.y-old_heading,-PI,PI),-PI,PI)
	officer.position=patrol_car.position
	officer.rotation.y=patrol_car.rotation.y
	collision_cooldown=maxf(0.0,collision_cooldown-dt)
	if hit and was_speed>1.0 and collision_cooldown<=0.0:
		collision_count+=1
		collision_cooldown=1.0
		notice="Контакт с препятствием. Сбавьте скорость."
		if not test_mode and not preview_mode:
			score-=5
			save_profile()

func update_vehicle_camera(dt: float) -> void:
	var center:=patrol_car.position
	patrol_car.set_inside(first_person)
	officer.visible=false
	if first_person:
		camera.position=center+Vector3(-0.40,1.55,0.07).rotated(Vector3.UP,patrol_car.rotation.y)
		var relative:=clampf(wrapf(yaw-patrol_car.rotation.y,-PI,PI),-1.30,1.30)
		var view_yaw:=patrol_car.rotation.y+relative
		var look:=Vector3(0,-sin(pitch),-cos(pitch)).rotated(Vector3.UP,view_yaw)
		camera.look_at(camera.position+look*10.0)
		return
	var aim:=center+Vector3(0,1.30,0)
	var elevation:=maxf(0.18,pitch)
	var radius:=maxf(4.6,camera_distance)
	var desired:=aim+Vector3(0,sin(elevation)*radius,cos(elevation)*radius).rotated(Vector3.UP,yaw)
	for i in range(1,21):
		if not camera_clear(aim.lerp(desired,float(i)/20.0)):
			desired=aim.lerp(desired,float(i-1)/20.0)
			break
	var smoothed:=camera.position.lerp(desired,1.0-exp(-dt*12.0))
	camera.position=smoothed if camera_clear(smoothed) and smoothed.distance_to(aim)>0.2 else desired
	if camera.position.distance_to(aim)>0.05:
		camera.look_at(aim)

func camera_clear(pos: Vector3) -> bool:
	# Procedural building footprints start 13.5 m from the road center.
	# Conservative camera corridor avoids clipping through those facades.
	return pos.y>0.45 and (absf(pos.x)<12.5 or absf(pos.z)<12.5)

func update_camera(dt: float) -> void:
	if driving:
		update_vehicle_camera(dt)
		return
	patrol_car.set_inside(false)
	var aim:=officer.position+Vector3(0,1.35,0)
	var elevation:=maxf(0.09,pitch)
	var offset:=Vector3(0,sin(elevation)*camera_distance,cos(elevation)*camera_distance).rotated(Vector3.UP,yaw)
	var desired:=aim+offset
	if first_person:
		desired=officer.position+Vector3(0,1.76,0)
		aim=desired+Vector3(0,-sin(pitch),-cos(pitch)).rotated(Vector3.UP,yaw)*10.0
		camera.position=desired
	else:
		for i in range(1,21):
			var point:=aim.lerp(desired,float(i)/20.0)
			if not camera_clear(point):
				desired=aim.lerp(desired,float(i-1)/20.0)
				break
		var smoothed:=camera.position.lerp(desired,1.0-exp(-dt*15.0))
		camera.position=smoothed if camera_clear(smoothed) and smoothed.distance_to(aim)>0.1 else desired
	if camera.position.distance_to(aim)>0.01:
		camera.look_at(aim)
	officer.visible=not first_person

func closest() -> int:
	var best := -1
	var distance := 27.0
	for i in range(cars.size()):
		var c:=cars[i]
		if c["state"]!="drive" or c["s"]>20.0:
			continue
		var n:=c["node"] as Node3D
		var d:=officer.position.distance_to(n.position)
		if d<distance:
			best=i
			distance=d
	return best

func pick_target() -> void:
	if stopped_car>=0:
		notice="Сначала завершите текущую проверку."
		return
	selected=closest()
	notice="Автомобиль выбран." if selected>=0 else "Подойдите ближе к движущемуся автомобилю."
	update_hud()

func request_stop() -> void:
	if stopped_car>=0: return
	if selected<0: selected=closest()
	if selected<0: return
	var c:=cars[selected]
	if officer.position.distance_to((c["node"] as Node3D).position)>27.0 or c["s"]>20.0:
		selected=-1
		notice="Машина слишком далеко. Выберите другую."
		return
	c["state"]="pulling"
	stopped_car=selected
	examined=false
	notice="Подан сигнал. Водитель едет к обозначенному карману."
	update_hud()

func can_examine() -> bool:
	if driving or stopped_car<0: return false
	var c:=cars[stopped_car]
	return c["state"]=="parked" and officer.position.distance_to((c["node"] as Node3D).position)<6.5

func has_violation(c: Dictionary) -> bool:
	return c["peak"]>SPEED_LIMIT+2.0 or not c["license"] or not c["insurance"]

func inspect_documents() -> void:
	if not can_examine():
		notice="Подойдите к остановленной машине (до 6 м)."
		return
	examined=true
	notice="Документы и радар проверены. Выберите решение."
	update_hud()

func conclude(issue: bool) -> void:
	if not examined or not can_examine(): return
	var c:=cars[stopped_car]
	var correct:=issue==has_violation(c)
	score+=10 if correct else -15
	cases+=1
	notice="Решение верное: +10." if correct else "Ошибка: -15. Проверяйте доказательства."
	# Keep car in the shoulder until the nearest main-lane gap is safe.
	c["state"]="merge"
	c["speed"]=0.0
	stopped_car=-1
	selected=-1
	examined=false
	if not test_mode:
		save_profile()
	update_hud()

func save_profile() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("career","score",score)
	cfg.set_value("career","cases",cases)
	cfg.set_value("controls","sensitivity",sensitivity)
	cfg.set_value("graphics","quality",quality)
	cfg.save("user://patrol_profile.cfg")

func load_profile() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load("user://patrol_profile.cfg")==OK:
		score=int(cfg.get_value("career","score",0))
		cases=maxi(0,int(cfg.get_value("career","cases",0)))
		sensitivity=clampf(float(cfg.get_value("controls","sensitivity",1.0)),0.7,1.4)
		quality=clampi(int(cfg.get_value("graphics","quality",1)),0,2)

func label_at(text_value: String, rect: Rect2, font_size: int) -> Label:
	var l:=Label.new()
	l.position=rect.position
	l.size=rect.size
	l.text=text_value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color("#f1f5f4"))
	l.add_theme_color_override("font_shadow_color",Color("#15222c"))
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func button_at(text_value: String, rect: Rect2, action: Callable, key: String="") -> Button:
	var b:=Button.new()
	b.position=rect.position
	b.size=rect.size
	b.text=text_value
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",20)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#294353e8")
	style.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal",style)
	var active:=style.duplicate() as StyleBoxFlat
	active.bg_color=Color("#54798e")
	b.add_theme_stylebox_override("pressed",active)
	if key!="":
		b.set_meta("hold_key",key)
		b.button_down.connect(func(): held[key]=true)
		b.button_up.connect(func(): held[key]=false)
	else:
		b.pressed.connect(action)
	ui.add_child(b)
	action_buttons.append(b)
	return b

func build_hud() -> void:
	ui=CanvasLayer.new()
	add_child(ui)
	overlay=MobileOverlay.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	hud_panel=ColorRect.new()
	hud_panel.color=Color("#172a38c9")
	hud_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_panel)
	status=label_at("FIRST PATROL",Rect2(25,18,635,30),23)
	evidence=label_at("",Rect2(25,52,635,72),18)
	hint=label_at("",Rect2(305,552,640,75),20)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	view_button=button_at("Вид",Rect2(0,0,140,48),toggle_view)
	sensitivity_button=button_at("Камера",Rect2(0,0,145,48),cycle_sensitivity)
	quality_button=button_at("Графика",Rect2(0,0,145,48),cycle_quality)
	reset_button=button_at("Центр",Rect2(0,0,125,46),reset_view)
	sprint_button=button_at("Бег",Rect2(0,0,136,66),func(): sprint_enabled=not sprint_enabled; update_hud())
	target_button=button_at("Выбрать авто",Rect2(0,0,244,60),pick_target)
	stop_button=button_at("Остановить",Rect2(0,0,244,60),request_stop)
	doc_button=button_at("Документы",Rect2(0,0,244,60),inspect_documents)
	fine_button=button_at("Штраф",Rect2(0,0,120,64),func(): conclude(true))
	release_button=button_at("Отпустить",Rect2(0,0,124,64),func(): conclude(false))
	enter_button=button_at("Сесть",Rect2(0,0,128,58),enter_exit_vehicle)
	gas_button=button_at("ГАЗ",Rect2(0,0,118,75),Callable(),"gas")
	brake_button=button_at("ТОРМОЗ",Rect2(0,0,118,75),Callable(),"brake")
	reverse_button=button_at("НАЗАД",Rect2(0,0,118,65),Callable(),"reverse")
	siren_button=button_at("Сирена",Rect2(0,0,132,58),toggle_siren)

func place_control(c: Control, r: Rect2) -> void:
	c.position=r.position
	c.size=r.size

func layout_hud() -> void:
	if not is_instance_valid(overlay):
		return
	apply_layout(get_viewport().get_visible_rect().size)
	clear_touches()

func apply_layout(size: Vector2) -> void:
	var w:=size.x
	var h:=size.y
	overlay.size=size
	joy_center=Vector2(128,h-126)
	overlay.joy_center=joy_center
	overlay.joy_radius=JOY_RADIUS
	overlay.map_rect=Rect2(w-164,82,144,144)
	var info_width:=minf(668.0,w-470.0)
	place_control(hud_panel,Rect2(16,14,info_width,124))
	place_control(status,Rect2(29,21,info_width-25,30))
	place_control(evidence,Rect2(29,55,info_width-25,77))
	place_control(view_button,Rect2(w-452,16,126,50))
	place_control(sensitivity_button,Rect2(w-317,16,145,50))
	place_control(quality_button,Rect2(w-164,16,148,50))
	place_control(reset_button,Rect2(w-147,236,130,48))
	place_control(sprint_button,Rect2(w-401,h-87,133,65))
	place_control(target_button,Rect2(w-256,h-226,240,62))
	place_control(stop_button,Rect2(w-256,h-155,240,62))
	place_control(doc_button,Rect2(w-256,h-155,240,62))
	place_control(fine_button,Rect2(w-256,h-87,116,65))
	place_control(release_button,Rect2(w-135,h-87,119,65))
	place_control(hint,Rect2(258,h-110,maxf(180.0,w-700),94))
	place_control(enter_button,Rect2(w-401,h-165,133,58))
	place_control(siren_button,Rect2(w-401,h-231,133,58))
	place_control(gas_button,Rect2(w-135,h-169,119,75))
	place_control(brake_button,Rect2(w-256,h-169,116,75))
	place_control(reverse_button,Rect2(w-135,h-87,119,65))
	overlay.queue_redraw()

func update_hud() -> void:
	status.text="ДПС  •  Смена 1   |   Очки %d   |   Проверки %d"%[score,cases]
	var idx:=stopped_car if stopped_car>=0 else selected
	evidence.text="Лимит 50 км/ч · Выберите автомобиль"
	if idx>=0 and idx<cars.size():
		var c:=cars[idx]
		var n:=c["node"] as Node3D
		evidence.text="%s  |  Радар %d км/ч  |  Макс. %d км/ч\nДистанция %.0f м"%[c["plate"],roundi(c["speed"]*3.6),roundi(c["peak"]),officer.position.distance_to(n.position)]
		if examined:
			evidence.text+="  |  Права: %s  •  Страховка: %s"%["есть" if c["license"] else "нет","есть" if c["insurance"] else "нет"]
		stopped_marker.position=n.position+Vector3(0,0.13,0)
		stopped_marker.visible=true
	else:
		stopped_marker.visible=false
	hint.text=notice
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var close:=can_examine()
	target_button.visible=stopped_car<0
	target_button.disabled=stopped_car>=0
	stop_button.visible=stopped_car<0
	stop_button.disabled=stopped_car>=0 or (selected<0 and closest()<0)
	doc_button.visible=stopped_car>=0 and not examined
	doc_button.disabled=not close
	fine_button.visible=examined and stopped_car>=0
	fine_button.disabled=not examined or not close
	release_button.visible=fine_button.visible
	release_button.disabled=fine_button.disabled
	enter_button.visible=driving or nearby_patrol_car()
	enter_button.text="Выйти" if driving else "Сесть"
	enter_button.disabled=driving and absf(patrol_car.speed)>0.45
	gas_button.visible=driving
	brake_button.visible=driving
	reverse_button.visible=driving
	siren_button.visible=driving
	siren_button.text="Сирена: ВКЛ" if patrol_car.siren_on else "Сирена"
	sprint_button.visible=not driving
	if driving:
		status.text="ПАТРУЛЬ • %03d км/ч  |  %s  |  Очки %d"%[roundi(absf(patrol_car.speed)*3.6),"R" if patrol_car.speed<-0.05 else "D",score]
		if idx<0:
			evidence.text="Лимит 50 км/ч  |  Контакты: %d  |  %s"%[collision_count,"Маячки включены" if patrol_car.siren_on else "Сирена выключена"]
		target_button.visible=false
		stop_button.visible=false
		doc_button.visible=false
		fine_button.visible=false
		release_button.visible=false
	overlay.driving=driving
	overlay.patrol_pos=Vector2(patrol_car.position.x,patrol_car.position.z)
	view_button.text="Салон" if driving and first_person else ("1-е лицо" if first_person else "3-е лицо")
	sensitivity_button.text="Камера x%.1f"%sensitivity
	quality_button.text=["Low · 30","Med · 45","High · 60"][quality]
	sprint_button.text="Бег: ВКЛ" if sprint_enabled else "Бег"
	overlay.player_pos=Vector2(officer.position.x,officer.position.z)
	overlay.player_yaw=yaw
	overlay.car_positions.clear()
	for car in cars:
		var n:=car["node"] as Node3D
		overlay.car_positions.append(Vector2(n.position.x,n.position.z))
	overlay.target_visible=idx>=0 and idx<cars.size()
	if overlay.target_visible:
		var n:=cars[idx]["node"] as Node3D
		overlay.target_pos=Vector2(n.position.x,n.position.z)
	overlay.queue_redraw()

func smoke_test() -> void:
	var initial_positions: Array[float] = []
	for c in cars:
		initial_positions.append(float(c["s"]))
	var moved: Dictionary = {}
	var checks:=0
	for k in range(2400):
		advance_traffic(0.05)
		for c in cars:
			assert(is_finite(c["s"]))
			assert(c["speed"]>=0.0 and c["speed"]<22.0)
			checks+=2
			if absf(float(c["s"])-initial_positions[int(c["id"])])>1.0:
				moved[int(c["direction"])]=true
		var on_ns := false
		var on_ew := false
		for c in cars:
			if c["s"]>-STOP_LINE+0.01 and c["s"]<STOP_LINE+2.5:
				if int(c["direction"])%2==0:
					on_ns=true
				else:
					on_ew=true
		assert(not (on_ns and on_ew),"Crossing conflict")
		checks+=1
	assert(cars.size()==20)
	assert(moved.size()==4,"All directions must advance")
	# Isolate a test driver upstream of the inspection bay.
	var c: Dictionary = cars[0]
	c["s"]=18.0
	c["speed"]=5.0
	c["state"]="drive"
	c["lateral"]=LANE
	c["license"]=false
	update_car(c)
	officer.position=(c["node"] as Node3D).position+Vector3(4,0,0)
	selected=0
	request_stop()
	assert(stopped_car==0 and c["state"]=="pulling")
	# Test the inspection decision independently of traffic queue timing.
	c["s"]=BAY
	c["lateral"]=5.65
	c["speed"]=0.0
	c["state"]="parked"
	update_car(c)
	officer.position=(c["node"] as Node3D).position+Vector3(2,0,0)
	assert(can_examine())
	inspect_documents()
	assert(examined)
	var before := score
	conclude(true)
	assert(score==before+10 and cases==1 and stopped_car==-1)
	assert(c["state"]=="merge")
	checks+=5
	checks+=controls_smoke()
	checks+=visual_smoke()
	checks+=vehicle_smoke()
	print("PATROL_SMOKE_OK checks=",checks)
	get_tree().quit()

func controls_smoke() -> int:
	var checks:=0
	apply_layout(Vector2(1280,720))
	clear_touches()
	touch_begin(10,joy_center)
	touch_move(10,joy_center+Vector2(0,-JOY_RADIUS))
	assert(joy_vector.y<-0.95 and joy_id==10)
	var prior_yaw:=yaw
	touch_begin(11,Vector2(780,350))
	touch_move(11,Vector2(860,380))
	assert(absf(yaw-prior_yaw)>0.1 and joy_vector.y<-0.95)
	assert(pitch>0.33)
	touch_end(11,Vector2(860,380))
	assert(joy_id==10)
	touch_end(10,joy_center)
	assert(joy_vector==Vector2.ZERO and joy_id==NO_TOUCH)
	checks+=5
	var before_zoom:=camera_distance
	touch_begin(21,Vector2(690,315))
	touch_begin(22,Vector2(820,315))
	touch_move(22,Vector2(940,315))
	assert(camera_distance<before_zoom and camera_distance>=3.0)
	touch_end(21,Vector2(690,315))
	touch_end(22,Vector2(940,315))
	assert(look_touches.is_empty())
	checks+=2
	officer.position=Vector3(5,0.16,-20)
	yaw=0.0
	var before_move:=officer.position
	move_officer(Vector2(0,-1),0.2,false)
	assert(officer.position.z<before_move.z)
	var walk_step:=officer.position.distance_to(before_move)
	before_move=officer.position
	move_officer(Vector2(0,-1),0.2,true)
	assert(officer.position.distance_to(before_move)>walk_step)
	toggle_view()
	assert(first_person and not officer.visible and camera.position.distance_to(officer.position+Vector3(0,1.76,0))<0.001)
	toggle_view()
	assert(not first_person and officer.visible)
	checks+=4
	var before_sprint:=sprint_enabled
	var button_pos:=sprint_button.get_global_rect().get_center()
	touch_begin(32,button_pos)
	touch_end(32,button_pos)
	assert(sprint_enabled!=before_sprint)
	touch_begin(33,button_pos)
	touch_end(33,button_pos,true)
	assert(sprint_enabled!=before_sprint)
	touch_begin(34,joy_center)
	clear_touches()
	assert(joy_id==NO_TOUCH and joy_vector==Vector2.ZERO and look_touches.is_empty() and action_touches.is_empty())
	checks+=3
	for size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		apply_layout(size)
		for button in action_buttons:
			var rect:=button.get_global_rect()
			assert(rect.position.x>=0 and rect.position.y>=0 and rect.end.x<=size.x+0.01 and rect.end.y<=size.y+0.01)
			checks+=1
		assert(joy_center.y+JOY_RADIUS<size.y)
		checks+=1
	layout_hud()
	print("CONTROLS_SMOKE_OK checks=",checks)
	return checks

func visual_smoke() -> int:
	assert(art.road_mat.albedo_texture!=null)
	assert(art.stone_mat.albedo_texture!=null)
	assert(art.wall_mats.size()==5)
	assert(art.batch_original>100 and art.batch_renderers<art.batch_original)
	var styles: Dictionary={}
	for car in cars:
		var n:=car["node"] as Node3D
		var style: int=n.get_meta("vehicle_style")
		styles[style]=true
		assert(n.get_child_count()>25)
	assert(styles.size()==3)
	for style in range(3):
		var mesh: ArrayMesh=art.mesh_cache["body%d"%style]
		assert(mesh.get_surface_count()==1)
		assert(mesh.get_aabb().size.z>4.2 and mesh.get_aabb().size.z<4.5)
	print("VISUAL_SMOKE_OK batched=",art.batch_original," batches=",art.batch_renderers," styles=",styles.size())
	return 31

func capture_visuals() -> void:
	var args:=OS.get_cmdline_user_args()
	var index:=args.find("--visual-preview")
	if index<0 or index+1>=args.size():
		get_tree().quit(2)
		return
	var out: String=args[index+1]
	DirAccess.make_dir_recursive_absolute(out)
	# Populate real vehicles at distinct places without changing player saves.
	for k in range(300):
		advance_traffic(0.05)
	officer.position=Vector3(8.6,0.15,-16.0)
	yaw=PI
	officer.rotation.y=yaw
	pitch=0.29
	camera_distance=5.2
	update_camera(1.0)
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("01_patrol.png"))!=OK:
		get_tree().quit(3)
		return
	# Close view of an actual traffic car and the original officer model.
	var car: Node3D=cars[0]["node"]
	officer.position=car.position+Vector3(2.6,0.15,1.6)
	officer.rotation.y=PI*0.65
	camera.position=car.position+Vector3(5.6,3.0,-6.5)
	camera.look_at(car.position+Vector3(0,0.8,0))
	ui.visible=false
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("02_vehicle.png"))!=OK:
		get_tree().quit(4)
		return
	# Actual driving UI and cockpit captures.
	ui.visible=true
	patrol_car.position=Vector3(5.5,0.08,-25.0)
	patrol_car.rotation.y=0.0
	officer.position=patrol_car.position+Vector3(2,0.1,0)
	enter_exit_vehicle()
	patrol_car.set_siren(true,false)
	patrol_car.speed=8.0
	update_camera(1.0)
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("03_driving.png"))!=OK:
		get_tree().quit(5)
		return
	toggle_view()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("04_cockpit.png"))!=OK:
		get_tree().quit(6)
		return
	print("VISUAL_CAPTURE_OK")
	get_tree().quit()

func vehicle_smoke() -> int:
	var checks:=0
	var empty: Array[Node3D]=[]
	patrol_car.position=Vector3(5.0,0.08,-20.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	officer.position=patrol_car.position+Vector3(2.0,0.08,0)
	update_hud()
	assert(nearby_patrol_car() and enter_button.visible)
	enter_exit_vehicle()
	assert(driving and not officer.visible and gas_button.visible)
	assert(not can_examine())
	var start:=patrol_car.position
	for i in range(25):
		assert(not patrol_car.step(1.0,0.0,false,0.1,empty))
	assert(patrol_car.speed>9.0 and patrol_car.position.z<start.z-5.0)
	checks+=29
	var before:=patrol_car.position
	enter_exit_vehicle()
	assert(driving and patrol_car.position==before)
	for i in range(30):
		patrol_car.step(0.0,0.0,true,0.1,empty)
	assert(absf(patrol_car.speed)<0.01)
	var angle:=patrol_car.rotation.y
	for i in range(8):
		patrol_car.step(-1.0,0.35,false,0.1,empty)
	assert(patrol_car.speed<-1.0 and absf(patrol_car.rotation.y-angle)>0.01)
	checks+=3
	patrol_car.position=Vector3(7.7,0.08,-30.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	assert(patrol_car.road_clear(patrol_car.position,0.0))
	assert(not patrol_car.road_clear(Vector3(14,0,-30),0.0))
	var blocker:=Node3D.new()
	add_child(blocker)
	blocker.position=patrol_car.position+Vector3(0,0,-5.0)
	var obstacles: Array[Node3D]=[blocker]
	var hit:=false
	for i in range(30):
		if patrol_car.step(1.0,0.0,false,0.1,obstacles):
			hit=true
			break
	assert(hit and absf(patrol_car.speed)<0.01)
	assert(not patrol_car.overlaps(patrol_car.position,patrol_car.rotation.y,blocker))
	blocker.queue_free()
	checks+=4
	toggle_siren()
	assert(patrol_car.siren_on)
	patrol_car.update_lights(0.2)
	assert(patrol_car.blue_material.emission_energy_multiplier+patrol_car.red_material.emission_energy_multiplier>0.0)
	toggle_view()
	assert(first_person and patrol_car.cockpit.visible and not patrol_car.shell.visible)
	toggle_view()
	assert(not first_person and patrol_car.shell.visible and not patrol_car.cockpit.visible)
	var gas_pos:=gas_button.get_global_rect().get_center()
	touch_begin(61,gas_pos)
	assert(held.get("gas",false))
	touch_end(61,gas_pos,true)
	assert(not held.get("gas",false))
	enter_exit_vehicle()
	assert(not driving and officer.visible and not patrol_car.siren_on)
	assert(not gas_button.visible)
	checks+=8
	print("VEHICLE_SMOKE_OK checks=",checks)
	return checks
