extends Node3D
# Arcade kinematic vehicle. Signed speed, bicycle steering, swept substeps.
const RoadNetwork = preload("res://scripts/road_network.gd")
const MAX_FORWARD := 23.0
const MAX_REVERSE := 6.0
const HALF_WIDTH := 1.10
const HALF_LENGTH := 2.26
const WHEELBASE := 2.68
var bike_mode := false
var hull_width := HALF_WIDTH
var hull_length := HALF_LENGTH
var wheelbase := WHEELBASE
var max_forward := MAX_FORWARD
var acceleration := 4.2
var brake_power := 12.0
var traction := 1.0
var head_beam: SpotLight3D
var speed := 0.0
var steering := 0.0
var steering_response := 5.0
var siren_on := false
var siren_audible := true
var siren_volume := 40
var beacon_role := "police"
var local_siren := false
var cabin_siren: AudioStreamPlayer
var beacon_mount: MeshInstance3D
var beacon_stock_height:=1.74
var beacon_nonsvc:=false
var silent_beacons := false
var high_beam := false
var indicator := 0 # -1 left, +1 right, 2 hazard
var blink_time := 0.0
var blinkers: Array[StandardMaterial3D]=[]
var blades: Array[Node3D]=[]
var wiper_time := 0.0
var horn: AudioStreamPlayer
var needles: Array[Node3D]=[]
var dial_ink: StandardMaterial3D
var flash_phase := 0.0
const PatrolDoors=preload("res://scripts/patrol_doors.gd")
var doors: PatrolDoors
var shell: Node3D
var cockpit: Node3D
var blue: MeshInstance3D
var red: MeshInstance3D
var blue_material: StandardMaterial3D
var red_material: StandardMaterial3D
var siren_audio: AudioStreamPlayer3D
var wheel: Node3D
var chassis: Node3D
var wheel_rigs: Array[Node3D]=[]
var beacon_light: OmniLight3D
var brake_material: StandardMaterial3D
var reverse_material: StandardMaterial3D
var engine_audio: AudioStreamPlayer3D
var tire_audio: AudioStreamPlayer3D
var impact_audio: AudioStreamPlayer3D
var traffic_audio: AudioStreamPlayer
var fx_ready := false
var fx_position := Vector3.ZERO
var fx_heading := 0.0
var fx_speed := 0.0
var wheel_phase := 0.0
var brake_command := false
var body_pitch := 0.0
var body_roll := 0.0
var motion_decel := 0.0
var beacon_enabled := false
var city_space # injected for the player and service navigation units

func axes(angle: float) -> Array[Vector2]:
	return [Vector2(cos(angle),-sin(angle)),Vector2(-sin(angle),-cos(angle))]

func road_clear(pos: Vector3, angle: float) -> bool:
	var basis2:=axes(angle)
	for x in [-hull_width,hull_width]:
		for z in [-hull_length,hull_length]:
			var point:=Vector2(pos.x,pos.z)+basis2[0]*float(x)+basis2[1]*float(z)
			if not (city_space.vehicle_ground(point) if city_space!=null else RoadNetwork.corridor(point)):
				return false
	return city_space==null or city_space.box_clear(pos,angle,hull_width,hull_length)

func overlap_depth(pos: Vector3, angle: float, other: Node3D) -> float:
	var delta:=Vector2(other.position.x-pos.x,other.position.z-pos.z)
	if delta.length_squared()>=36.0:
		return 0.0
	var own:=axes(angle)
	var theirs:=axes(other.rotation.y)
	var all_axes: Array[Vector2]=[own[0],own[1],theirs[0],theirs[1]]
	var depth:=INF
	for axis in all_axes:
		var a:=absf(axis.dot(own[0]))*hull_width+absf(axis.dot(own[1]))*hull_length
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
		if not is_instance_valid(other) or other==self or not other.visible:
			continue
		var depth:=overlap_depth(pos,angle,other)
		if depth>0.0:
			# Only reverse out of an existing overlap; never enter a new one.
			if not recover or depth>=overlap_depth(position,rotation.y,other)-0.00001:
				return false
	for person in pedestrians:
		if is_instance_valid(person) and person.visible and pos.distance_squared_to(person.position)<10.0 and footprint_hits_point(pos,angle,person.position):
			return false
	return true

static func footprint_hits_point(pos: Vector3,angle: float,point: Vector3) -> bool:
	var delta:=Vector2(point.x-pos.x,point.z-pos.z)
	var side:=Vector2(cos(angle),-sin(angle))
	var forward:=Vector2(-sin(angle),-cos(angle))
	return absf(delta.dot(side))<HALF_WIDTH+0.34 and absf(delta.dot(forward))<HALF_LENGTH+0.34

# Restore responsive city-speed steering. Only blend into a high-speed limit;
# the previous hard lateral cap made normal 90-degree street turns impossible.
func steering_limit_at(velocity: float) -> float:
	var magnitude:=absf(velocity)
	var original:=lerpf(0.51,0.16,clampf(magnitude/maxf(1.0,max_forward),0.0,1.0))
	var high_speed:=minf(original,atan(13.0*wheelbase/maxf(1.0,velocity*velocity)))
	var limit:=lerpf(original,high_speed,smoothstep(12.5,25.0,magnitude))
	return limit*lerpf(0.76,1.0,clampf(traction,0.0,1.0))

# Holding gas during a sharp turn no longer forces acceleration into a curb.
# Straight-line top speed and swept collision/reverse handling are unchanged.
func corner_speed_at(steer_amount: float) -> float:
	var curve:=smoothstep(0.22,1.0,absf(steer_amount))
	return lerpf(max_forward,8.5*lerpf(0.78,1.0,traction),curve)

func acceleration_factor(velocity: float) -> float:
	return 1.0-0.22*smoothstep(0.55,1.0,absf(velocity)/maxf(1.0,max_forward))

func step(throttle: float, steer: float, brake: bool, dt: float, obstacles: Array[Node3D], pedestrians: Array[Node3D]=[]) -> bool:
	brake_command=brake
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
			var target:=minf(max_forward*throttle,corner_speed_at(steering)) if throttle>0.0 else MAX_REVERSE*throttle
			var rate:=acceleration*acceleration_factor(speed) if throttle>0.0 else 2.8
			if throttle>0.0 and speed>target:
				rate=5.8
			speed=move_toward(speed,target,rate*traction*sub)
		if not brake and speed>corner_speed_at(steering) and absf(steering)>0.22:
			speed=move_toward(speed,corner_speed_at(steering),3.5*traction*sub)
		var limit:=steering_limit_at(speed)
		var angle:=wrapf(rotation.y-speed/wheelbase*tan(steering*limit)*sub,-PI,PI)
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

func make_motorcycle(art,paint: Color,plate: String) -> void:
	# Original procedural two-wheel police vehicle; no external assets.
	var body:=Node3D.new()
	body.name="MotorcycleBody"
	shell.add_child(body)
	var white: Material=art.material(paint,0.4,0.18)
	var dark: Material=art.material(Color("#172630"),0.8)
	var rubber: Material=art.material(Color("#111a20"),0.94)
	var steel: Material=art.material(Color("#a8bdc6"),0.35,0.48)
	var blue_paint: Material=art.material(Color("#235c9b"),0.48,0.14)
	art.oval(body,Vector3(0,0.82,0.0),Vector3(0.62,0.32,1.70),white)
	art.oval(body,Vector3(0,1.07,0.26),Vector3(0.55,0.22,0.73),rubber)
	art.cube(body,Vector3(0,0.87,-0.67),Vector3(0.54,0.36,0.66),blue_paint)
	art.cube(body,Vector3(0,1.06,-0.67),Vector3(0.84,0.065,0.08),steel)
	art.cube(body,Vector3(0,0.58,0.38),Vector3(0.28,0.16,1.26),steel)
	for side in [-1,1]:
		art.cube(body,Vector3(float(side)*0.23,0.56,0.39),Vector3(0.06,0.08,1.0),steel)
		art.cube(body,Vector3(float(side)*0.30,0.82,0.68),Vector3(0.29,0.36,0.32),white)
		art.cube(body,Vector3(float(side)*0.34,0.96,-0.84),Vector3(0.05,0.30,0.09),steel)
	var rigs: Array[Node3D]=[]
	for front in [true,false]:
		var rig:=Node3D.new()
		rig.position=Vector3(0,0.40,-1.03 if front else 1.03)
		rig.set_meta("front",front)
		body.add_child(rig)
		var spin:=Node3D.new()
		rig.add_child(spin)
		rig.set_meta("spin",spin)
		art.oval(spin,Vector3.ZERO,Vector3(0.20,0.78,0.78),rubber)
		art.oval(spin,Vector3.ZERO,Vector3(0.23,0.43,0.43),steel)
		for k in range(6):
			var angle:=float(k)*TAU/6.0
			art.cube(spin,Vector3(0,sin(angle)*0.25,cos(angle)*0.25),Vector3(0.24,0.06,0.06),dark)
		rigs.append(rig)
	# Stylized rider remains visible while the officer is driving.
	art.oval(body,Vector3(0,1.50,0.28),Vector3(0.51,0.65,0.36),dark)
	art.oval(body,Vector3(0,1.92,0.06),Vector3(0.39,0.39,0.39),white)
	art.cube(body,Vector3(0,1.90,-0.16),Vector3(0.25,0.13,0.045),blue_paint)
	for side in [-1,1]:
		art.cube(body,Vector3(float(side)*0.23,1.43,-0.35),Vector3(0.14,0.12,0.69),dark)
		art.cube(body,Vector3(float(side)*0.26,1.02,0.44),Vector3(0.15,0.70,0.13),dark)
	var blue_lens: MeshInstance3D=art.cube(body,Vector3(-0.18,1.24,-0.72),Vector3(0.18,0.12,0.13),steel)
	var red_lens: MeshInstance3D=art.cube(body,Vector3(0.18,1.24,-0.72),Vector3(0.18,0.12,0.13),steel)
	var head: MeshInstance3D=art.cube(body,Vector3(0,0.88,-1.14),Vector3(0.26,0.23,0.09),steel)
	head.name="MotorcycleHeadlamp"
	shell.set_meta("doors",PatrolDoors.new())
	shell.set_meta("chassis",body)
	shell.set_meta("wheel_rigs",rigs)
	shell.set_meta("blue_lens",blue_lens)
	shell.set_meta("red_lens",red_lens)
	shell.set_meta("vehicle_plate",plate)

func rebuild_shell(art,style: int,plate: String,paint: Color=Color("#e7e9e8"),taxi_livery: bool=false,private_livery: bool=false) -> void:
	beacon_nonsvc=taxi_livery or private_livery
	beacon_stock_height=1.74+(0.23 if style==1 else 0.0)
	if is_instance_valid(shell):
		remove_child(shell)
		shell.queue_free()
	shell=Node3D.new()
	add_child(shell)
	bike_mode=style==3
	hull_width=0.55 if bike_mode else HALF_WIDTH
	hull_length=1.26 if bike_mode else HALF_LENGTH
	wheelbase=2.06 if bike_mode else WHEELBASE
	if bike_mode:
		make_motorcycle(art,paint,plate)
	else:
		art.make_vehicle(shell,paint,style,true,plate,true,taxi_livery,private_livery)
	doors=shell.get_meta("doors") as PatrolDoors
	chassis=shell.get_meta("chassis") as Node3D
	wheel_rigs.assign(shell.get_meta("wheel_rigs",[]))
	fx_ready=false
	wheel_phase=0.0
	body_pitch=0.0
	body_roll=0.0
	blue_material=StandardMaterial3D.new()
	blue_material.albedo_color=Color("#2048a0")
	blue_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blue_material.emission_enabled=true
	blue_material.emission=Color("#307aff")
	red_material=StandardMaterial3D.new()
	red_material.albedo_color=Color("#9d2535")
	red_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	red_material.emission_enabled=true
	red_material.emission=Color("#ff3344")
	blue=shell.get_meta("blue_lens") as MeshInstance3D
	red=shell.get_meta("red_lens") as MeshInstance3D
	blue.material_override=blue_material
	red.material_override=red_material
	blue.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	red.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon_mount=art.cube(chassis,Vector3.ZERO,Vector3(1.21,0.075,0.43),art.material(Color("#14222c"),0.72))
	set_beacon_role(beacon_role)
	brake_material=StandardMaterial3D.new()
	brake_material.albedo_color=Color("#8f2934")
	brake_material.emission_enabled=true
	brake_material.emission=Color("#ff333c")
	reverse_material=StandardMaterial3D.new()
	reverse_material.albedo_color=Color("#b8b5aa")
	reverse_material.emission_enabled=true
	reverse_material.emission=Color("#fff5df")
	var tall:=0.23 if style==1 else 0.0
	blinkers.clear()
	for side in [-1,1]:
		var amber:=StandardMaterial3D.new()
		amber.albedo_color=Color("#613719")
		amber.emission_enabled=true
		amber.emission=Color("#ff9c22")
		blinkers.append(amber)
		art.cube(chassis,Vector3(side*(0.24 if bike_mode else 0.835),0.80+tall*0.5,1.12 if bike_mode else 2.07),Vector3(0.09,0.10,0.10),amber)
		art.cube(chassis,Vector3(side*(0.25 if bike_mode else 0.825),0.79+tall*0.5,-1.14 if bike_mode else -2.04),Vector3(0.09,0.095,0.10),amber)
		art.cube(chassis,Vector3(side*(0.16 if bike_mode else 0.64),0.91+tall*0.5,1.14 if bike_mode else 2.08),Vector3(0.14 if bike_mode else 0.27,0.065,0.085),brake_material)
		art.cube(chassis,Vector3(side*(0.16 if bike_mode else 0.37),0.81+tall*0.5,1.15 if bike_mode else 2.09),Vector3(0.12,0.065,0.08),reverse_material)
	brake_material.emission_energy_multiplier=0.0
	reverse_material.emission_energy_multiplier=0.0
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
	build_instruments(art,dash)
	siren_audio=AudioStreamPlayer3D.new()
	siren_audio.stream=make_siren()
	set_siren_volume(siren_volume)
	siren_audio.unit_size=13.0
	siren_audio.max_distance=77.0
	add_child(siren_audio)
	cabin_siren=AudioStreamPlayer.new()
	cabin_siren.stream=siren_audio.stream
	add_child(cabin_siren)
	set_siren_volume(siren_volume)
	engine_audio=make_spatial_loop(0,8.0)
	tire_audio=make_spatial_loop(1,6.0)
	impact_audio=AudioStreamPlayer3D.new()
	impact_audio.stream=make_motion_sound(3)
	impact_audio.volume_db=-18.0
	impact_audio.unit_size=6.0
	add_child(impact_audio)
	traffic_audio=AudioStreamPlayer.new()
	traffic_audio.stream=make_motion_sound(2)
	traffic_audio.volume_db=-50.0
	add_child(traffic_audio)
	beacon_light=OmniLight3D.new()
	beacon_light.position=Vector3(0,1.85,0.12)
	beacon_light.omni_range=7.0
	beacon_light.shadow_enabled=false
	beacon_light.visible=false
	add_child(beacon_light)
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

# Small original procedural PCM loops: no asset download, no per-car emitters.
func build_instruments(art,trim: Material) -> void:
	for x in [-0.13,0.55]:
		var hinge:=Node3D.new()
		cockpit.add_child(hinge)
		hinge.position=Vector3(x,1.304,-1.075)
		hinge.rotation.z=1.53
		art.cube(hinge,Vector3(0,0.164,0),Vector3(0.011,0.33,0.016),trim)
		art.cube(hinge,Vector3(0,0.405,0),Vector3(0.019,0.414,0.016),trim)
		blades.append(hinge)
	dial_ink=StandardMaterial3D.new()
	dial_ink.albedo_color=Color("#b1e6ed")
	dial_ink.emission_enabled=true
	dial_ink.emission=Color("#5fccff")
	var needle_ink:=StandardMaterial3D.new()
	needle_ink.albedo_color=Color("#ff5638")
	needle_ink.emission_enabled=true
	needle_ink.emission=Color("#ff5430")
	for x in [-0.593,-0.233]:
		var center:=Vector3(x,1.32,-0.686)
		art.cube(cockpit,center-Vector3(0,0,0.009),Vector3(0.139,0.13,0.014),trim)
		for i in range(13):
			var a:=lerpf(-2.24,2.24,float(i)/12.0)
			var mark: MeshInstance3D=art.cube(cockpit,center+Vector3(sin(a),cos(a),0)*0.052,Vector3(0.0035,0.009,0.004),dial_ink)
			mark.rotation.z=-a
		var pivot:=Node3D.new()
		cockpit.add_child(pivot)
		pivot.position=center+Vector3(0,0,0.004)
		art.cube(pivot,Vector3(0,0.021,0),Vector3(0.0045,0.048,0.004),needle_ink)
		needles.append(pivot)
	horn=AudioStreamPlayer.new()
	add_child(horn)
	var wave:=AudioStreamWAV.new()
	var pcm:=PackedByteArray()
	var samples:=11025
	pcm.resize(samples*2)
	for i in range(samples):
		var t:=TAU*float(i)/22050.0
		pcm.encode_s16(i*2,roundi(9200.0*(sin(410.0*t)+sin(510.0*t)+0.32*sin(820.0*t))))
	wave.data=pcm
	wave.mix_rate=22050
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=samples
	horn.volume_db=-12
	horn.stream=wave

func sound_horn(enabled: bool) -> void:
	if not is_instance_valid(horn):
		return
	if enabled and not horn.playing:
		horn.play()
	elif not enabled:
		horn.stop()

func update_instruments(dt: float,rpm: float,rain: bool,night: bool) -> void:
	if not cockpit.visible:
		return
	dial_ink.emission_energy_multiplier=1.6 if night else 0.2
	needles[0].rotation.z=2.24-4.48*clampf(rpm/8000.0,0.0,1.0)
	needles[1].rotation.z=2.24-4.48*clampf(absf(speed)*3.6/120.0,0.0,1.0)
	if rain or wiper_time>0.0:
		wiper_time+=dt*5.2
		if wiper_time>=TAU:
			wiper_time=fmod(wiper_time,TAU) if rain else 0.0
		for hinge in blades:
			hinge.rotation.z=1.53-0.78*(1.0-cos(wiper_time))

func make_motion_sound(kind: int) -> AudioStreamWAV:
	var rate:=22050
	var frames:=rate
	var samples:=PackedByteArray()
	samples.resize(frames*2)
	for k in range(frames):
		var t:=float(k)/float(rate)
		var sample:=0.0
		match kind:
			0:
				sample=0.55*sin(TAU*46.0*t)+0.22*sin(TAU*92.0*t)+0.12*sin(TAU*138.0*t)+0.06*sin(TAU*231.0*t)
			1:
				sample=(sin(TAU*89.0*t)+sin(TAU*157.0*t+0.6*sin(TAU*13.0*t))+sin(TAU*271.0*t)+sin(TAU*409.0*t))/5.0
			2:
				sample=0.32*sin(TAU*38.0*t)+0.25*sin(TAU*53.0*t)+0.13*sin(TAU*107.0*t)+0.07*sin(TAU*197.0*t)
			_:
				sample=(sin(TAU*51.0*t)+0.35*sin(TAU*137.0*t))*exp(-t*18.0)*minf(1.0,t*200.0)
		samples.encode_s16(k*2,clampi(int(sample*10000.0),-32760,32760))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=samples
	stream.loop_mode=AudioStreamWAV.LOOP_DISABLED if kind==3 else AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=frames
	return stream

func make_spatial_loop(kind: int,unit: float) -> AudioStreamPlayer3D:
	var player:=AudioStreamPlayer3D.new()
	player.stream=make_motion_sound(kind)
	player.volume_db=-50.0
	player.unit_size=unit
	player.max_distance=40.0
	add_child(player)
	return player

func update_motion_fx(dt: float,autopilot: bool,driving: bool) -> void:
	if not is_instance_valid(chassis):
		return
	var safe_dt:=clampf(dt,0.001,0.2)
	var travel:=position-fx_position
	var turn:=wrapf(rotation.y-fx_heading,-PI,PI)
	var magnitude:=absf(speed)
	var acceleration_now: float=0.0
	var yaw_rate: float=0.0
	if fx_ready and travel.length()<maxf(4.0,magnitude*safe_dt*2.0+0.5):
		var forward:=Vector3(-sin(rotation.y),0,-cos(rotation.y))
		wheel_phase=fposmod(wheel_phase-travel.dot(forward)/0.34,TAU)
		acceleration_now=clampf((magnitude-absf(fx_speed))/safe_dt,-16.0,8.0)
		yaw_rate=clampf(turn/safe_dt,-2.0,2.0)
	else:
		fx_ready=true
	fx_position=position
	fx_heading=rotation.y
	fx_speed=speed
	motion_decel=maxf(0.0,-acceleration_now)
	var target_pitch:=clampf(acceleration_now*0.0028,-0.045,0.028) if driving else 0.0
	var target_roll:=clampf(-yaw_rate*magnitude*0.004,-0.045,0.045) if driving else 0.0
	var response:=1.0-exp(-safe_dt*9.0)
	body_pitch=lerpf(body_pitch,target_pitch,response)
	body_roll=lerpf(body_roll,target_roll,response)
	chassis.rotation.x=body_pitch
	chassis.rotation.z=body_roll
	var steer_angle: float=steering*steering_limit_at(speed)
	if autopilot:
		steer_angle=atan(-yaw_rate*wheelbase/maxf(1.0,magnitude))
	for mount in wheel_rigs:
		mount.rotation.y=clampf(-steer_angle,-0.51,0.51) if bool(mount.get_meta("front",false)) and driving else 0.0
		var spin:=mount.get_meta("spin") as Node3D
		spin.rotation.x=wheel_phase
	if is_instance_valid(wheel):
		wheel.rotation.z=-clampf(steer_angle/0.51,-1.0,1.0)*0.95
	brake_material.emission_energy_multiplier=3.2 if driving and (motion_decel>1.2 or (brake_command and not autopilot)) else 0.0
	reverse_material.emission_energy_multiplier=1.7 if driving and speed<-0.15 else 0.0

func update_motion_audio(driving: bool,audible: bool,wetness: float,nearby: float) -> void:
	if not is_instance_valid(engine_audio):
		return
	var ratio:=clampf(absf(speed)/maxf(1.0,max_forward),0.0,1.0)
	engine_audio.pitch_scale=lerpf(0.85,2.1,ratio)
	engine_audio.volume_db=lerpf(-29.0,-15.0,ratio)
	tire_audio.pitch_scale=lerpf(0.72,1.5,ratio)
	tire_audio.volume_db=clampf(-43.0+ratio*21.0+wetness*4.0+minf(6.0,motion_decel*0.55),-48.0,-13.0)
	traffic_audio.volume_db=lerpf(-48.0,-29.0,clampf(nearby/8.0,0.0,1.0))
	for player in [engine_audio,tire_audio]:
		var enabled: bool=audible and driving and (player==engine_audio or ratio>0.06)
		if enabled and not player.playing:
			player.play()
		elif not enabled and player.playing:
			player.stop()
	if audible and nearby>0.0:
		if not traffic_audio.playing:
			traffic_audio.play()
	elif traffic_audio.playing:
		traffic_audio.stop()

func play_impact() -> void:
	if is_instance_valid(impact_audio):
		impact_audio.play()

func set_beacon_role(role: String) -> void:
	beacon_role=role
	if not is_instance_valid(blue) or not is_instance_valid(red): return
	var usable:=role in ["police","medical","fire"] and not beacon_nonsvc
	var tall:=role in ["medical","fire"]
	var y:=2.43 if tall else beacon_stock_height+0.075
	if bike_mode: y=1.41
	var z:=0.76 if tall else (0.12 if not bike_mode else -0.66)
	var x:=0.295 if not bike_mode else 0.16
	var size:=Vector3(0.59,0.20,0.39) if not bike_mode else Vector3(0.30,0.15,0.20)
	for lens in [blue,red]:
		var lens_mesh:=BoxMesh.new()
		lens_mesh.size=size
		lens.mesh=lens_mesh
		lens.position=Vector3(-x if lens==blue else x,y,z)
		lens.visible=usable
	if is_instance_valid(beacon_mount):
		beacon_mount.position=Vector3(0,y-0.13,z)
		beacon_mount.visible=usable and not bike_mode
	if is_instance_valid(beacon_light): beacon_light.position=Vector3(0,y+0.12,z)
	update_lights(0.0)

static func siren_gain(volume: int) -> float:
	return -80.0 if volume<=0 else -1.5+linear_to_db(float(volume)/100.0)

func use_local_siren(enabled: bool) -> void:
	local_siren=enabled
	update_siren_playback()

func update_siren_playback() -> void:
	var play:=siren_on and siren_audible and siren_volume>0
	if is_instance_valid(siren_audio):
		if play and not local_siren:
			if not siren_audio.playing: siren_audio.play()
		elif siren_audio.playing: siren_audio.stop()
	if is_instance_valid(cabin_siren):
		if play and local_siren:
			if not cabin_siren.playing: cabin_siren.play()
		elif cabin_siren.playing: cabin_siren.stop()

func set_siren_volume(volume: int) -> void:
	siren_volume=clampi(volume,0,100)
	if is_instance_valid(siren_audio): siren_audio.volume_db=siren_gain(siren_volume)
	if is_instance_valid(cabin_siren): cabin_siren.volume_db=siren_gain(siren_volume)
	update_siren_playback()

func set_siren(enabled: bool,audible: bool=true) -> void:
	siren_on=enabled
	siren_audible=audible
	update_siren_playback()
	update_lights(0.0)

static func paint_lens(m: StandardMaterial3D,color: Color,active: bool) -> void:
	m.albedo_color=color if active else color.darkened(0.83)
	m.emission=color
	m.emission_energy_multiplier=1.68 if active else 0.0

func update_lights(dt: float) -> void:
	flash_phase=fmod(flash_phase+dt,0.8)
	blink_time=fmod(blink_time+dt,0.86)
	for i in range(blinkers.size()):
		blinkers[i].emission_energy_multiplier=3.0 if blink_time<0.43 and (indicator==2 or indicator==i*2-1) else 0.0
	var flash: bool=(siren_on or silent_beacons) and not beacon_nonsvc
	# Wide, unshaded lenses remain readable at Android half resolution, even
	# without dynamic lights in daylight/Low. Distinct left and right pulses.
	var side_a:=flash_phase<0.4
	var pulse_on:=fposmod(flash_phase,0.2)<0.14
	if is_instance_valid(blue_material):
		paint_lens(blue_material,Color("#0876ff") if beacon_role!="medical" else Color("#ff222c"),flash and side_a and pulse_on)
		paint_lens(red_material,Color("#ff222c"),flash and not side_a and pulse_on)
	if is_instance_valid(beacon_light):
		beacon_light.visible=flash and beacon_enabled and pulse_on
		beacon_light.light_color=Color("#3779ff") if side_a and beacon_role!="medical" else Color("#ff3448")
		beacon_light.light_energy=0.9 if pulse_on else 0.0

func set_inside(inside: bool) -> void:
	shell.visible=not inside
	cockpit.visible=inside and not bike_mode
