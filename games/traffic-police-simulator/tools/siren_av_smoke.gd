extends SceneTree
# Measured Godot mixer output and real rendered roof pixels. No simulation flags
# are accepted as proof of actual sound or visibility.
var g
var cap:=AudioEffectCapture.new()
var role:="medical"
var mode:="audio"
var variant:="player"
var out:=""
var issues: Array[String]=[]
var legacy_compare:=false
var fixture_legacy:=false
func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.size()>=4 or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	mode=args[0]
	role=args[1]
	variant=args[2]
	out=args[3]
	legacy_compare=args.has("measure-rc2")
	fixture_legacy=args.has("old-profile")
	call_deferred("run")

func require(ok: bool,reason: String) -> void:
	if not ok:
		issues.append(reason)
		printerr("SIREN_AV_FAIL ",reason)

func pause(seconds: float) -> void:
	await create_timer(seconds).timeout

func add_game() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)

func tap(b: Button) -> void:
	if not b.visible or b.disabled or g.hit_button(b.get_global_rect().get_center())!=b:
		require(false,"touch control missed "+b.text)
		return
	var p: Vector2=g.ui.transform*b.get_global_rect().get_center()
	for state in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=32
		e.position=p
		e.pressed=state
		root.push_input(e,true)

func acquire() -> void:
	g.officer.position=g.STATION_POINT if role=="police" else g.taxi.base_for(role)
	g.update_hud()
	tap(g.workplace_button)
	require(g.profession==role,"world hire")
	if role=="police":
		tap(g.shift_board_button)
		g.officer.position=g.patrol_car.position+Vector3(-1.75,0.08,0.40)
		g.update_hud()
		tap(g.enter_button)
		require(g.career.active and g.driving,"actual police shift and car entry")
	else:
		tap(g.taxi_button)
		require(g.taxi.phase=="awaiting" and g.driving,"service checkout")
		if not legacy_compare: require(g.siren_button.visible,"authorized siren visible immediately at checkout")
		tap(g.dispatch_request_button)
		for j in range(5): await process_frame
		tap(g.service_radio_controls[0])
		require(g.taxi.phase=="pickup","dispatch accepted with screen touch")
	g.update_camera(1.0)
	g.update_hud()
	require(g.siren_button.visible and not g.siren_button.disabled,"HUD siren visible and enabled")

func reserve_unit() -> Node3D:
	tap(g.dispatch_request_button)
	for i in range(5): await process_frame
	var row: Button=g.service_command_buttons["self"] if role=="police" else g.service_radio_controls[1]
	for j in range(12):
		var r: Rect2=g.radio_scroll.get_global_rect()
		if r.grow(-6).has_point(row.get_global_rect().get_center()): break
		var start: Vector2=g.ui.transform*(r.get_center()+Vector2(0,r.size.y*0.27))
		var end: Vector2=g.ui.transform*(r.get_center()-Vector2(0,r.size.y*0.27))
		var e:=InputEventScreenTouch.new()
		e.index=33; e.position=start; e.pressed=true
		root.push_input(e,true)
		var d:=InputEventScreenDrag.new()
		d.index=33; d.position=end
		root.push_input(d,true)
		e.position=end; e.pressed=false
		root.push_input(e,true)
		for f in range(2): await process_frame
	tap(row)
	require(g.service_radio.phase=="outbound","radio started real reserve")
	g.close_radio_for_action()
	var car: Node3D=g.service_radio.car
	var origin: Vector3=car.position
	for i in range(85): g.advance_traffic(0.05)
	require(car.visible and car.siren_on and car.position.distance_to(origin)>1.0,"reserve physically moved with active siren")
	return car

func run() -> void:
	AudioServer.add_bus_effect(0,cap)
	add_game()
	for i in range(5): await process_frame
	if fixture_legacy:
		g.career.balance=137
		g.save_profile()
		var cfg:=ConfigFile.new()
		require(cfg.load("user://patrol_profile.cfg")==OK,"legacy fixture from actual profile")
		cfg.erase_section("audio")
		cfg.set_value("graphics","quality",0)
		cfg.set_value("graphics","ultra_low",true)
		cfg.save("user://patrol_profile.cfg")
		g.queue_free()
		await process_frame
		add_game()
		for i in range(5): await process_frame
		require(g.career.balance==137 and g.dash.siren_mix==40,"old no-audio profile retains progress and initial audible mix")
	require(g.profession=="none" and not g.siren_button.visible,"fresh/old civilian no siren")
	g.toggle_siren()
	require(not g.patrol_car.siren_on,"civilian input cannot bypass permissions")
	await acquire()
	g.ultra_low=true
	g.quality=0
	g.apply_quality()
	root.scaling_3d_scale=0.5
	var car: Node3D=g.patrol_car
	if variant=="reserve":
		car=await reserve_unit()
	else:
		tap(g.siren_button)
		require(car.siren_on,"real siren touch enables player")
	if mode=="visual":
		await frames(car)
	else:
		await audio(car)
	quit(0 if issues.is_empty() else 1)

func db(x: float) -> float: return 20.0*log(maxf(x,0.00000001))/log(10.0)

func sample_window() -> Dictionary:
	cap.clear_buffer()
	await pause(0.42)
	var b:=cap.get_buffer(cap.get_frames_available())
	var sum:=0.0
	var peak:=0.0
	var swaps:=0
	var previous:=0.0
	for f in b:
		sum+=0.5*(f.x*f.x+f.y*f.y)
		peak=maxf(peak,maxf(f.x if f.x>=0 else -f.x,f.y if f.y>=0 else -f.y))
		if signf(f.x)>0.0 and previous<0.0: swaps+=1
		previous=f.x
	return {"rms":sqrt(sum/maxi(1,b.size())),"peak":peak,"samples":b.size(),"hz":swaps*float(AudioServer.get_mix_rate())/maxi(1,b.size())}

func audio(car: Node3D) -> void:
	if variant=="reserve":
		g.camera.position=car.position+Vector3(-9.0,4.0,13.0)
		g.camera.look_at(car.position+Vector3(0,1.3,0))
	await pause(0.27)
	for phase in range(2):
		if phase==1: await pause(0.22)
		var data: Dictionary=await sample_window()
		require(data.samples>=1800,"mixer produced enough PCM samples")
		print("SIREN_MIX role=",role," source=",variant," phase=",phase," rms_db=",snappedf(db(data.rms),0.1)," peak_db=",snappedf(db(data.peak),0.1)," hz=",snappedf(data.hz,1.0)," frames=",data.samples)
		if not legacy_compare:
			require(data.rms>=(0.018 if variant=="reserve" else 0.038),"actual siren is not silent/faint")
			require(data.peak<0.80 and data.hz>500.0 and data.hz<1150.0,"audible swept tone, no clipping")
	g.dash.siren_mix=0
	g.apply_siren_volume(0)
	# Test that explicit mute suppresses the mixer but not the road warning state.
	await pause(0.17)
	var silent: Dictionary=await sample_window()
	require(silent.rms<0.001 and car.siren_on,"mute affects sound only")
	if not legacy_compare:
		g.save_profile()
		g.dash.siren_mix=40
		g.load_profile()
		require(g.dash.siren_mix==0,"explicit mute persisted")
	if issues.is_empty(): print("SIREN_AUDIO_SIGNAL_OK role=",role," source=",variant," migrated=",fixture_legacy," phases=2 measured=true mute=true")

func take(name: String) -> Image:
	for f in range(3): await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	require(not pic.is_empty() and pic.save_png(out.path_join(name))==OK,"rendered frame "+name)
	return pic

func color_signal(pic: Image,off: Image,point: Vector2,color: String, radius: int) -> int:
	var hits:=0
	for xx in range(maxi(0,int(point.x)-radius),mini(pic.get_width(),int(point.x)+radius+1)):
		for yy in range(maxi(0,int(point.y)-radius),mini(pic.get_height(),int(point.y)+radius+1)):
			var a:=pic.get_pixel(xx,yy)
			var b:=off.get_pixel(xx,yy)
			var target:=a.r if color=="red" else a.b
			var old:=b.r if color=="red" else b.b
			var opposition:=maxf(a.b,a.g) if color=="red" else maxf(a.r,a.g)
			if target>0.64 and target>opposition+0.17 and target>old+0.15: hits+=1
	return hits

func open_view(origin: Vector3,targets: Array) -> bool:
	for t in targets:
		var point: Vector3=t
		for i in range(1,31):
			if not g.city_space.camera_open(point.lerp(origin,float(i)/30.0)): return false
	return true

func daylight_vantage(car: Node3D,distance: float,side: float,points: Array) -> Vector3:
	var y:=2.5+distance*0.14
	var angles: Array[float]=[0.30*side,0.0,0.49*side,0.18*side,-0.20*side,PI,PI-0.28*side,PI+0.30*side,-PI*0.50,PI*0.50]
	for a in angles:
		var spot: Vector3=car.position+Vector3(sin(a)*distance,y,-cos(a)*distance)
		if open_view(spot,points): return spot
	return car.position+Vector3(0.0,y,-distance)

func frames(car: Node3D) -> void:
	require(DisplayServer.get_name()!="headless","real OpenGL display required")
	g.ui.hide()
	g.officer.hide()
	g.climate.elapsed=g.WorldClimate.DAY_SECONDS*13.0/24.0
	g.apply_climate()
	car.set_inside(false)
	car.beacon_enabled=false
	var phase_points: Array=[car.blue.global_position,car.red.global_position]
	var side: float=-signf(car.position.x) if absf(car.position.x)>5.0 else 1.0
	for distance in [11.0,29.0]:
		g.camera.fov=56.0
		g.camera.position=daylight_vantage(car,distance,side,phase_points)
		g.camera.look_at(car.position+Vector3(0,1.55,0))
		var prefix: String=role+"_"+variant+"_"+str(int(distance))
		car.set_siren(false,false)
		var off: Image=await take(prefix+"_off.png")
		var rect: Rect2=g.camera.get_viewport().get_visible_rect()
		var scale:=Vector2(off.get_size())/rect.size
		var points: Array=[(g.camera.unproject_position(phase_points[0])-rect.position)*scale,(g.camera.unproject_position(phase_points[1])-rect.position)*scale]
		print("SIREN_ROOF_ROI view=",rect," image=",off.get_size()," lenses=",points)
		car.set_siren(true,false)
		car.flash_phase=0.044
		car.update_lights(0.0)
		var a: Image=await take(prefix+"_A.png")
		car.flash_phase=0.446
		car.update_lights(0.0)
		var b: Image=await take(prefix+"_B.png")
		var rad:=14 if distance<15.0 else 8
		var first:=color_signal(a,off,points[0],"red" if role=="medical" else "blue",rad)
		var second:=color_signal(b,off,points[1],"red",rad)
		if not legacy_compare:
			require(first>=7 and second>=7,"bright roof blink exists in both phases at "+str(int(distance))+" m")
		print("SIREN_RENDER role=",role," source=",variant," distance=",distance," red_only=",role=="medical"," phase_A_pixels=",first," phase_B_pixels=",second)
	if issues.is_empty(): print("SIREN_VISUAL_SIGNAL_OK role=",role," source=",variant," daytime=true half_resolution=true distances=2")
