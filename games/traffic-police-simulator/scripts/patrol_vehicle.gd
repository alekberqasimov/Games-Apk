extends Node3D
# Arcade kinematic vehicle. Signed speed, bicycle steering, swept substeps.
const RoadNetwork = preload("res://scripts/road_network.gd")
const MAX_FORWARD := 23.0
const MAX_REVERSE := 6.0
const HALF_WIDTH := 1.10
const HALF_LENGTH := 2.26
const WHEELBASE := 2.68
var max_forward := MAX_FORWARD
var acceleration := 4.2
var brake_power := 12.0
var traction := 1.0
var head_beam: SpotLight3D
var speed := 0.0
var steering := 0.0
var steering_response := 5.0
var siren_on := false
var flash_phase := 0.0
var shell: Node3D
var cockpit: Node3D
var blue: MeshInstance3D
var red: MeshInstance3D
var blue_material: StandardMaterial3D
var red_material: StandardMaterial3D
var siren_audio: AudioStreamPlayer3D
var wheel: Node3D

func axes(angle: float) -> Array[Vector2]:
	return [Vector2(cos(angle),-sin(angle)),Vector2(-sin(angle),-cos(angle))]

func road_clear(pos: Vector3, angle: float) -> bool:
	var basis2:=axes(angle)
	for x in [-HALF_WIDTH,HALF_WIDTH]:
		for z in [-HALF_LENGTH,HALF_LENGTH]:
			var point:=Vector2(pos.x,pos.z)+basis2[0]*float(x)+basis2[1]*float(z)
			if not RoadNetwork.corridor(point):
				return false
	return true

func overlap_depth(pos: Vector3, angle: float, other: Node3D) -> float:
	var delta:=Vector2(other.position.x-pos.x,other.position.z-pos.z)
	if delta.length_squared()>=36.0:
		return 0.0
	var own:=axes(angle)
	var theirs:=axes(other.rotation.y)
	var all_axes: Array[Vector2]=[own[0],own[1],theirs[0],theirs[1]]
	var depth:=INF
	for axis in all_axes:
		var a:=absf(axis.dot(own[0]))*HALF_WIDTH+absf(axis.dot(own[1]))*HALF_LENGTH
		var b:=absf(axis.dot(theirs[0]))*1.10+absf(axis.dot(theirs[1]))*2.25
		var penetration:=a+b+0.08-absf(delta.dot(axis))
		if penetration<=0.0:
			return 0.0
		depth=minf(depth,penetration)
	return depth

func overlaps(pos: Vector3, angle: float, other: Node3D) -> bool:
	return overlap_depth(pos,angle,other)>0.0

func move_clear(pos: Vector3,angle: float,obstacles: Array[Node3D],pedestrians: Array[Node3D],recover: bool) -> bool:
	if not road_clear(pos,angle):
		return false
	for other in obstacles:
		if not is_instance_valid(other) or other==self:
			continue
		var depth:=overlap_depth(pos,angle,other)
		if depth>0.0:
			# Only reverse out of an existing overlap; never enter a new one.
			if not recover or depth>=overlap_depth(position,rotation.y,other)-0.00001:
				return false
	for person in pedestrians:
		if is_instance_valid(person) and pos.distance_squared_to(person.position)<10.0 and footprint_hits_point(pos,angle,person.position):
			return false
	return true

static func footprint_hits_point(pos: Vector3,angle: float,point: Vector3) -> bool:
	var delta:=Vector2(point.x-pos.x,point.z-pos.z)
	var side:=Vector2(cos(angle),-sin(angle))
	var forward:=Vector2(-sin(angle),-cos(angle))
	return absf(delta.dot(side))<HALF_WIDTH+0.34 and absf(delta.dot(forward))<HALF_LENGTH+0.34

func step(throttle: float, steer: float, brake: bool, dt: float, obstacles: Array[Node3D], pedestrians: Array[Node3D]=[]) -> bool:
	var time:=clampf(dt,0.0,0.2)
	var count:=maxi(1,ceili(time/0.02))
	var sub:=time/float(count)
	var collided:=false
	for i in range(count):
		steering=move_toward(steering,clampf(steer,-1.0,1.0),steering_response*sub)
		if brake:
			speed=move_toward(speed,0.0,brake_power*traction*sub)
		elif absf(throttle)<0.06:
			speed=move_toward(speed,0.0,1.35*sub)
		elif throttle*speed<-0.04:
			speed=move_toward(speed,0.0,9.5*traction*sub)
		else:
			var target:=max_forward*throttle if throttle>0.0 else MAX_REVERSE*throttle
			speed=move_toward(speed,target,(acceleration if throttle>0.0 else 2.8)*traction*sub)
		var limit:=lerpf(0.51,0.16,clampf(absf(speed)/max_forward,0.0,1.0))
		var angle:=wrapf(rotation.y-speed/WHEELBASE*tan(steering*limit*lerpf(0.78,1.0,traction))*sub,-PI,PI)
		var forward:=Vector3(-sin(angle),0,-cos(angle))
		var pos:=position+forward*speed*sub
		var recover:=throttle<-0.06 and speed<0.0 and not brake
		var clear:=move_clear(pos,angle,obstacles,pedestrians,recover)
		if not clear and recover and absf(steering)>0.01:
			# A blocked turning arc may still have a clear straight retreat.
			var straight:=position+Vector3(-sin(rotation.y),0,-cos(rotation.y))*speed*sub
			if move_clear(straight,rotation.y,obstacles,pedestrians,true):
				pos=straight
				angle=rotation.y
				clear=true
		if not clear:
			speed=0.0
			collided=true
			break
		position=pos
		rotation.y=angle
	if is_instance_valid(wheel):
		wheel.rotation.z=-steering*0.95
	return collided

func make_siren() -> AudioStreamWAV:
	# Original synthesized two-tone siren, seamless 1.6 s cycle.
	var sample_rate:=22050
	var samples:=35280
	var data:=PackedByteArray()
	data.resize(samples*2)
	var phase:=0.0
	for i in range(samples):
		var t:=float(i)/float(sample_rate)
		var hz:=650.0+260.0*(0.5-0.5*cos(TAU*t/1.6))
		phase+=TAU*hz/float(sample_rate)
		var sample:=int((sin(phase)+0.16*sin(phase*2.0))*8500.0)
		data.encode_s16(i*2,sample)
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=sample_rate
	stream.stereo=false
	stream.data=data
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=samples
	return stream

func rebuild_shell(art,style: int,plate: String,paint: Color=Color("#e7e9e8")) -> void:
	if is_instance_valid(shell):
		remove_child(shell)
		shell.queue_free()
	shell=Node3D.new()
	add_child(shell)
	art.make_vehicle(shell,paint,style,true,plate)
	blue_material=StandardMaterial3D.new()
	blue_material.albedo_color=Color("#2048a0")
	blue_material.emission_enabled=true
	blue_material.emission=Color("#307aff")
	red_material=StandardMaterial3D.new()
	red_material.albedo_color=Color("#9d2535")
	red_material.emission_enabled=true
	red_material.emission=Color("#ff3344")
	blue=art.cube(shell,Vector3(-0.27,2.05,0.12),Vector3(0.48,0.12,0.32),blue_material)
	red=art.cube(shell,Vector3(0.27,2.05,0.12),Vector3(0.48,0.12,0.32),red_material)
	update_lights(0.0)

func setup_visuals(art) -> void:
	rebuild_shell(art,1,"PATROL 01")
	cockpit=Node3D.new()
	add_child(cockpit)
	var dash=art.material(Color("#29333a"),0.9)
	var trim=art.material(Color("#172126"),0.8)
	var paint=art.material(Color("#e0e6e9"),0.4,0.1)
	art.cube(cockpit,Vector3(0,0.92,-1.45),Vector3(1.65,0.12,1.20),paint)
	art.cube(cockpit,Vector3(0,1.15,-0.91),Vector3(1.65,0.26,0.45),dash)
	art.cube(cockpit,Vector3(-0.44,1.29,-0.80),Vector3(0.55,0.14,0.20),trim)
	for side in [-1,1]:
		var pillar: MeshInstance3D=art.cube(cockpit,Vector3(side*0.78,1.52,-0.79),Vector3(0.09,0.72,0.11),dash)
		pillar.rotation.x=-0.30
		art.cube(cockpit,Vector3(side*0.78,1.07,0.1),Vector3(0.15,0.44,1.6),dash)
	wheel=Node3D.new()
	wheel.position=Vector3(-0.40,1.28,-0.59)
	wheel.rotation.x=-0.25
	cockpit.add_child(wheel)
	var ring:=TorusMesh.new()
	ring.inner_radius=0.125
	ring.outer_radius=0.185
	ring.rings=16
	ring.ring_segments=10
	var rim: MeshInstance3D=art.mesh_node(wheel,ring,Vector3.ZERO,trim)
	rim.rotation.x=PI*0.5
	art.cube(wheel,Vector3.ZERO,Vector3(0.29,0.055,0.055),trim)
	art.cube(wheel,Vector3(0,-0.07,0),Vector3(0.055,0.16,0.055),trim)
	siren_audio=AudioStreamPlayer3D.new()
	siren_audio.stream=make_siren()
	siren_audio.volume_db=-19.0
	siren_audio.unit_size=5.0
	siren_audio.max_distance=60.0
	add_child(siren_audio)
	head_beam=SpotLight3D.new()
	add_child(head_beam)
	head_beam.position=Vector3(0,0.92,-2.12)
	head_beam.rotation_degrees.x=-7.0
	head_beam.light_color=Color("#fff3d9")
	head_beam.light_energy=2.6
	head_beam.spot_range=36.0
	head_beam.spot_angle=33.0
	head_beam.spot_attenuation=1.05
	head_beam.shadow_enabled=false
	head_beam.visible=false
	cockpit.visible=false
	set_siren(false,false)

func set_siren(enabled: bool, audible: bool=true) -> void:
	siren_on=enabled
	if is_instance_valid(siren_audio):
		if enabled and audible:
			if not siren_audio.playing:
				siren_audio.play()
		else:
			siren_audio.stop()
	update_lights(0.0)

func update_lights(dt: float) -> void:
	flash_phase=fmod(flash_phase+dt,0.8)
	if is_instance_valid(blue_material):
		blue_material.emission_energy_multiplier=3.5 if siren_on and flash_phase<0.4 else 0.0
		red_material.emission_energy_multiplier=3.5 if siren_on and flash_phase>=0.4 else 0.0

func set_inside(inside: bool) -> void:
	shell.visible=not inside
	cockpit.visible=inside
