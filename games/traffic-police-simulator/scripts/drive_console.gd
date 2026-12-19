extends Control
# The existing Button objects remain the single source of hit areas and actions.
# This layer paints their driving appearance, below all modal tablet controls.
const WHITE:=Color("#f1f7fa")
const DIM:=Color("#adc3d0")
const ICE:=Color("#5ce1ff")
const GREEN:=Color("#5affaf")
const GOLD:=Color("#ffc55a")
const RED:=Color("#ff665e")
const DARK:=Color("#09141eef")
const EDGE:=Color("#65859ba6")
const SIZES:=[0.86,1.0,1.10]
const OPACITY:=[0.58,0.78,0.94]
const INSET:=[0.0,22.0,44.0]
const TOOLS:=["siren","flash","lamps","high","auto","view","center","recover","setup","exit"]
const OPTIONS:=["scale","alpha","reach","fill","camera","quality","weather","mirror","close","siren_mix"]
const GEARS:=["P","R","N","D"]
var g
var car
var keys: Dictionary={}
var own: Array[Button]=[]
var context: Array[Button]=[]
var duty_actions: Array[Button]=[]
# Ownership survives temporary hiding in settings, radio, and context changes.
var painted_buttons: Dictionary[Button,bool]={}
var hidden_info: Array[Control]=[]
var gear:="D"
var parked:=false
var settings:=false
var scale_index:=1
var opacity_index:=2
var inset_index:=0
var rpm:=850.0
var fuel: float:
	get: return g.fuel_stops.ratio() if is_instance_valid(g) else 1.0
	set(value):
		if is_instance_valid(g): g.fuel_stops.set_level(45.0*value)
var siren_mix:=40
var gas_depth:=0.0
var brake_depth:=0.0
var mirror: SubViewport
var rear: Camera3D
var mirror_delay:=0.0
var mirror_live:=false
# Secondary 3D rendering is opt-in on Android; saved per player.
var mirror_enabled:=OS.get_name()!="Android"
var mirror_refreshes:=0
var paint_acc:=0.0
var styles: Dictionary={}
var panel_rect:=Rect2()
var wheel_radius:=102.0

func setup(game) -> void:
	g=game
	car=g.patrol_car
	keys={"siren":g.siren_button,"lamps":g.headlamp_button,"auto":g.auto_button,
		"view":g.view_button,"center":g.reset_button,"recover":g.recover_button,"exit":g.enter_button,
		"camera":g.sensitivity_button,"quality":g.quality_button,"weather":g.weather_button,
		"mode":g.drive_mode_button,"left":g.steer_left_button,"right":g.steer_right_button,
		"gas":g.gas_button,"brake":g.brake_button,"back":g.reverse_button}
	for id in ["flash","high","setup","signal_l","signal_r","hazard","horn","park","scale","alpha","reach","fill","mirror","close","siren_mix"]+GEARS:
		var b: Button=g.button_at("",Rect2(1,1,48,48),activate.bind(id),"horn" if id=="horn" else "")
		b.name="Driving_"+id
		b.visible=false
		own.append(b)
		keys[id]=b
	hidden_info.assign([g.status,g.evidence,g.hint,g.climate_label,g.district_label,g.hud_panel,g.auto_label])
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.ui.add_child(self)
	visible=false
	# Rear camera shares the city's 3D world but has no copy of the driving UI.
	mirror=SubViewport.new()
	mirror.size=Vector2i(320,88)
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.gui_disable_input=true
	mirror.positional_shadow_atlas_size=0
	mirror.world_3d=g.get_viewport().world_3d
	add_child(mirror)
	rear=Camera3D.new()
	rear.keep_aspect=Camera3D.KEEP_WIDTH
	rear.fov=97.0
	rear.far=65.0
	mirror.add_child(rear)
	rear.current=true

func write_settings(cfg: ConfigFile) -> void:
	cfg.set_value("controls","pedal_scale",scale_index)
	cfg.set_value("controls","opacity",opacity_index)
	cfg.set_value("controls","inset",inset_index)
	g.fuel_stops.write_cfg(cfg)
	cfg.set_value("audio","service_siren",siren_mix)
	cfg.set_value("graphics","rear_view",mirror_enabled)

func read_settings(cfg: ConfigFile) -> void:
	scale_index=clampi(int(cfg.get_value("controls","pedal_scale",1)),0,2)
	opacity_index=clampi(int(cfg.get_value("controls","opacity",2)),0,2)
	inset_index=clampi(int(cfg.get_value("controls","inset",0)),0,2)
	g.fuel_stops.read_cfg(cfg)
	siren_mix=clampi(int(cfg.get_value("audio","service_siren",40)),0,100)
	g.apply_siren_volume(siren_mix)
	mirror_enabled=bool(cfg.get_value("graphics","rear_view",OS.get_name()!="Android"))

func release_controls() -> void:
	gas_depth=0.0
	brake_depth=0.0
	if is_instance_valid(car):
		car.sound_horn(false)
	queue_redraw()

func activate(id: String) -> void:
	if not g.driving:
		return
	var save:=false
	match id:
		"P","R","N","D":
			if absf(car.speed)>0.4:
				g.notice="Перед переключением передачи остановитесь."
			else:
				g.take_wheel()
				car.speed=0.0
				gear=id
				g.notice={"P":"Парковка","R":"Задний ход · нажмите газ","N":"Нейтраль","D":"Движение вперёд"}[id]
		"park":
			g.take_wheel()
			parked=not parked
			g.notice="Ручник затянут" if parked else "Ручник отпущен"
		"flash":
			if not g.can_use_siren(): return
			car.silent_beacons=not car.silent_beacons
			car.update_lights(0.0)
			g.notice="Маячки останутся включены без сирены." if car.silent_beacons else "Маячки работают только с сиреной."
		"high":
			car.high_beam=not car.high_beam
			g.apply_climate()
		"signal_l","signal_r","hazard":
			var code: int={"signal_l":-1,"signal_r":1,"hazard":2}[id]
			car.indicator=0 if car.indicator==code else code
			car.blink_time=0.0
			car.update_lights(0.0)
		"setup","close":
			settings=not settings
			g.clear_touches()
		"scale","alpha","reach":
			g.clear_touches()
			if id=="scale":
				scale_index=(scale_index+1)%3
			elif id=="alpha":
				opacity_index=(opacity_index+1)%3
			else:
				inset_index=(inset_index+1)%3
			save=true
		"siren_mix":
			var steps: Array[int]=[0,20,40,60,80,100]
			siren_mix=steps[posmod(steps.find(siren_mix)+1,steps.size())]
			g.apply_siren_volume(siren_mix)
			save=true
		"mirror":
			mirror_enabled=not mirror_enabled
			mirror_delay=0.0
			update_mirror(0.0)
			g.notice="Зеркало включено." if mirror_enabled else "Зеркало отключено для плавности."
			save=true
		"fill":
			if settings and g.fuel_stops.dashboard_action():
				settings=false
				g.clear_touches()
			g.update_hud()
			return
	if save and not g.test_mode and not g.preview_mode:
		g.save_profile()
	g.update_hud()

func update_mirror(dt: float) -> void:
	if not mirror_enabled or not g.driving or not g.first_person or g.tablet_open or g.history_open or g.application_suspended:
		mirror_live=false
		mirror_delay=0.0
		if mirror.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
			mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	mirror_live=true
	mirror_delay-=dt
	if mirror_delay>0.0:
		return
	var render_quality: int=g.effective_quality()
	mirror_delay=1.0/float([4,8,12][render_quality])
	var mirror_size: Vector2i=[Vector2i(160,44),Vector2i(224,62),Vector2i(288,79)][render_quality]
	rear.far=[30.0,40.0,55.0][render_quality]
	mirror_refreshes+=1
	if mirror.size!=mirror_size:
		mirror.size=mirror_size
	rear.global_transform=car.global_transform*Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-0.09),Vector3(0,1.63,1.94))
	if DisplayServer.get_name()!="headless":
		mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt: float,throttle: float,braking: bool) -> void:
	var kph:=absf(car.speed)*3.6
	var load:=0.0 if braking else absf(throttle)
	if g.navigation.active:
		load=0.6 if kph>2.0 else 0.0
	var ratio:=1.0+floorf(kph/25.0)*0.61
	rpm=move_toward(rpm,minf(7100.0,850.0+kph*138.0/ratio+load*1180.0),dt*5200.0)
	gas_depth=move_toward(gas_depth,1.0 if g.held.get("gas",false) or (load>0.0 and not g.navigation.active) else 0.0,dt*9.0)
	brake_depth=move_toward(brake_depth,1.0 if braking and (g.held.get("brake",false) or Input.is_physical_key_pressed(KEY_SPACE)) else 0.0,dt*11.0)
	car.update_instruments(dt,rpm,g.overlay.rain_strength>0.0,g.climate.daylight()<0.45)
	update_mirror(dt)
	paint_acc+=dt
	var interval:=1.0/float([30,30,60][g.effective_quality()])
	if paint_acc>=interval:
		paint_acc=fmod(paint_acc,interval)
		queue_redraw()

func sync() -> void:
	if not g.driving:
		if visible:
			visible=false
			settings=false
			gear="D"
			parked=false
			car.indicator=0
			car.silent_beacons=false
			car.high_beam=false
			car.update_lights(0.0)
			release_controls()
			update_mirror(0.0)
			g.apply_climate()
			for b in own:
				b.visible=false
			for b in painted_buttons:
				b.modulate=Color.WHITE
				b.clip_text=false
				b.add_theme_font_size_override("font_size",int(b.get_meta("original_px",20)))
			painted_buttons.clear()
			for label in [g.hud_panel,g.status,g.evidence,g.hint,g.sensitivity_button,g.quality_button]:
				label.visible=true
			g.apply_layout(g.overlay.size)
		return
	visible=true
	self_modulate.a=OPACITY[opacity_index]
	for c in hidden_info:
		c.visible=false
	for b in own:
		b.visible=settings if OPTIONS.has(String(b.name).trim_prefix("Driving_")) else true
	for id in OPTIONS:
		keys[id].visible=settings
	keys["view"].visible=true
	keys["center"].visible=true
	g.auto_button.visible=true
	keys["flash"].visible=g.can_use_siren()
	keys["siren"].visible=g.can_use_siren()
	context.clear()
	for b in [g.radar_button,g.target_button,g.stop_button,g.dispatch_request_button,g.backup_button,g.abort_button,g.custody_action_button,g.dispatch_action_button,g.dispatch_cancel_button,g.taxi_button,g.fuel_button,g.roadside_fuel_button,g.social_accept_button,g.social_cancel_button]+g.dispatch_report_buttons:
		if b.visible:
			context.append(b)
	duty_actions.clear()
	for b in [g.end_shift_button,g.handback_button]:
		if b.visible: duty_actions.append(b)
	for b in keys.values()+context+duty_actions:
		painted_buttons[b]=true
		if not b.has_meta("original_px"):
			b.set_meta("original_px",b.get_theme_font_size("font_size"))
		if not b.clip_text or b.modulate.a!=0.0:
			b.clip_text=true
			b.add_theme_font_size_override("font_size",10)
			b.modulate=Color(1,1,1,0)
	layout(g.overlay.size)
	update_mirror(0.0)
	queue_redraw()

func place(id: String,x: float,y: float,w: float,h: float) -> void:
	g.place_control(keys[id],Rect2(x,y,w,h))

func layout(screen: Vector2) -> void:
	size=screen
	var w:=screen.x
	var h:=screen.y
	var xpad: float=20.0+INSET[inset_index]
	var factor: float=SIZES[scale_index]
	var top_width:=minf(135.0,(w-40.0)/10.0)
	var start:=(w-10.0*top_width)*0.5
	for i in range(TOOLS.size()):
		place(TOOLS[i],start+i*top_width+3,12,top_width-6,66)
	g.overlay.map_rect=Rect2(w-166,92,146,146)
	var row:=0
	for button in context:
		if button==g.roadside_fuel_button:
			g.place_control(button,Rect2(w-166,246,146,48))
		else:
			g.place_control(button,Rect2(w-390,92+row*53,213,47))
			row+=1
	# Service actions stay below the panel, above steering at every dashboard size.
	for i in range(duty_actions.size()):
		g.place_control(duty_actions[i],Rect2(20,213+i*51,240,44))
	panel_rect=Rect2(w*0.5-240,205,424,252)
	for i in range(OPTIONS.size()):
		place(OPTIONS[i],panel_rect.position.x+12+(i%2)*203,217+floori(i/2.0)*47,197,42)
	# All bottom controls share a fixed screen edge and move inwards together.
	var u:=xpad+131.0*factor
	wheel_radius=101.0*factor
	g.joy_center=Vector2(u,h-23-104*factor)
	g.overlay.joy_center=g.joy_center
	g.overlay.joy_radius=wheel_radius
	place("mode",xpad,h-22-220*factor-119,262*factor,49)
	for i in range(4):
		place(["signal_l","hazard","signal_r","horn"][i],xpad+i*67*factor,h-22-220*factor-63,61*factor,55)
	place("left",xpad,h-26-148*factor,125*factor,132*factor)
	place("right",xpad+137*factor,h-26-148*factor,125*factor,132*factor)
	var right:=w-xpad
	var bottom:=h-24
	place("gas",right-103*factor,bottom-201*factor,103*factor,201*factor)
	place("brake",right-262*factor,bottom-137*factor,139*factor,137*factor)
	place("back",right-353*factor,bottom-100*factor,78*factor,100*factor)
	for i in range(4):
		place(GEARS[i],right-(353-i*65)*factor,bottom-207*factor-64,58*factor,60)
	place("park",right-88*factor,bottom-207*factor-64,88*factor,60)
	queue_redraw()

func area(id: String) -> Rect2:
	return keys[id].get_rect()

func box(r: Rect2,fill: Color,radius: int=10,stroke: Color=Color.TRANSPARENT) -> void:
	var k:=[fill,radius,stroke]
	if not styles.has(k):
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.bg_color=fill
		if stroke.a>0.0:
			style.border_color=stroke
			style.set_border_width_all(1)
		styles[k]=style
	draw_style_box(styles[k],r)

func caption(r: Rect2,s: String,px: int=17,ink: Color=WHITE) -> void:
	var face:=ThemeDB.fallback_font
	var font_size:=px
	while font_size>13 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>r.size.x-5:
		font_size-=1
	var y:=r.get_center().y+0.5*(face.get_ascent(font_size)-face.get_descent(font_size))
	draw_string(face,Vector2(r.position.x,roundf(y)),s,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,font_size,ink)

func stroke(points: Array,ink: Color,width: float=2.5) -> void:
	draw_polyline(PackedVector2Array(points),ink,width,true)

func icon(id: String,c: Vector2,ink: Color) -> void:
	draw_set_transform(c)
	match id:
		"siren","flash":
			stroke([Vector2(-14,9),Vector2(14,9)],ink,3.0)
			draw_arc(Vector2.ZERO,9,PI,TAU,20,ink,2.4,true)
			for side in [-1,1]:
				draw_line(Vector2(side*9,0),Vector2(side*9,8),ink,2.4,true)
				draw_line(Vector2(side*12,-7),Vector2(side*16,-11),ink,2.1,true)
			if id=="flash":
				draw_rect(Rect2(-6,-2,6,8),Color("#ff6166"))
				draw_rect(Rect2(0,-2,6,8),Color("#ff6166") if g.profession=="medical" else Color("#429dff"))
			else:
				draw_line(Vector2(0,-12),Vector2(0,-16),ink,2.5,true)
				draw_arc(Vector2.ZERO,14,-0.22,0.35,12,ink,2.2,true)
				draw_arc(Vector2.ZERO,18,-0.32,0.38,12,ink,2.2,true)
		"lamps","high":
			draw_arc(Vector2(4,0),10,-PI/2,PI/2,24,ink,2.5,true)
			draw_line(Vector2(4,-11),Vector2(4,11),ink,2.5,true)
			for y in [-7,0,7]:
				draw_line(Vector2(-14,y+(5 if id=="lamps" else 0)),Vector2(0,y),ink,2.4,true)
		"view":
			box(Rect2(-15,-9,30,21),Color.TRANSPARENT,4,ink)
			draw_circle(Vector2(0,1),6,ink,false,2.4,true)
			draw_line(Vector2(-8,-11),Vector2(2,-11),ink,3.5,true)
		"center","setup","auto":
			draw_circle(Vector2.ZERO,11,ink,false,2.5,true)
			if id=="auto":
				stroke([Vector2(-10,-2),Vector2.ZERO,Vector2(10,-2)],ink)
				draw_line(Vector2.ZERO,Vector2(0,10),ink,3.0,true)
				draw_arc(Vector2.ZERO,16,-2.6,-0.54,18,ink,2,true)
			else:
				draw_circle(Vector2.ZERO,4,ink,id=="center",-1.0 if id=="center" else 2.0,true)
				var count:=8 if id=="setup" else 4
				for i in range(count):
					var v:=Vector2.from_angle(TAU*i/count)
					draw_line(v*9,v*15,ink,4.1 if count==8 else 2.5,true)
		"recover":
			for k in [-1,1]:
				draw_line(Vector2(7*k,-12),Vector2(16*k,12),ink,2.2,true)
			draw_line(Vector2(0,-9),Vector2(0,12),ink,2.6,true)
			stroke([Vector2(-5,-2),Vector2(0,-8),Vector2(5,-2)],ink)
		"exit":
			stroke([Vector2(2,-8),Vector2(2,-12),Vector2(-12,-12),Vector2(-12,12),Vector2(2,12),Vector2(2,8)],ink)
			draw_line(Vector2(-4,0),Vector2(15,0),ink,2.6,true)
			stroke([Vector2(8,-7),Vector2(15,0),Vector2(8,7)],ink)
		"hazard":
			stroke([Vector2(-14,11),Vector2(0,-13),Vector2(14,11),Vector2(-15,11)],ink,3)
			draw_line(Vector2(0,-4),Vector2(0,3),ink,2,true)
			draw_circle(Vector2(0,6),1.3,ink)
		"horn":
			stroke([Vector2(-13,5),Vector2(-13,-5),Vector2(-8,-5),Vector2(2,-12),Vector2(2,12),Vector2(-8,5),Vector2(-14,5)],ink)
			for rad in [9,14]:
				draw_arc(Vector2.ZERO,rad,-0.68,0.68,12,ink,2.6,true)
		"park":
			draw_circle(Vector2.ZERO,15,ink,false,2.5,true)
			for angle in [0.0,PI]:
				draw_arc(Vector2.ZERO,21,angle-0.74,angle+0.74,14,ink,2.5,true)
			caption(Rect2(-12,-14,24,28),"P",20,ink)
		"signal_l","signal_r","left","right":
			var d:=1 if id in ["right","signal_r"] else -1
			var m:=2.0 if id in ["left","right"] else 1.0
			draw_set_transform(c,0,Vector2(d*m,m))
			draw_colored_polygon(PackedVector2Array([Vector2(-14,-5),Vector2(0,-5),Vector2(0,-12),Vector2(15,0),Vector2(0,12),Vector2(0,5),Vector2(-14,5)]),ink)
	draw_set_transform(Vector2.ZERO)

func tool_row() -> void:
	var lights: bool=car.head_beam.visible
	var names:=["Сирена","Маячки",["Фары · А","Ближний","Фары выкл"][g.climate.lamp_mode],"Дальний","Автопилот","Снаружи" if g.first_person else "В салон","Центр","На полосу","Настройки","Выйти"]
	var active:=[car.siren_on,car.silent_beacons,lights and not car.high_beam,car.high_beam,g.navigation.active,g.first_person,false,false,settings,false]
	for i in range(TOOLS.size()):
		var id: String=TOOLS[i]
		if i in [0,1] and not keys[id].visible: continue
		var r:=area(id)
		if g.profession=="taxi" and g.taxi.active() and id=="exit": names[i]="В парк"
		var ink: Color=[RED,ICE,GREEN,Color("#77b5ff"),GREEN,ICE,ICE,ICE,ICE,RED][i]
		var on: bool=active[i] or g.action_touches.values().has(keys[id])
		var outline:=ink if on else EDGE
		var fg:=(ink if on else WHITE) if not keys[id].disabled else Color("#8095a3")
		box(r,Color("#163246f5") if on else DARK,12,outline)
		if on:
			box(Rect2(r.position+Vector2(22,0),Vector2(r.size.x-44,3)),ink,2)
		icon(id,r.get_center()-Vector2(0,10),fg)
		caption(Rect2(r.position+Vector2(2,39),Vector2(r.size.x-4,23)),names[i],16,fg)

func information() -> void:
	var width:=minf(480.0,size.x*0.5-175)
	box(Rect2(20,92,width,112),DARK,13,EDGE)
	var title: String=g.status.text
	if g.profession=="police" and not g.employment.personal_driving and not g.dispatch.active() and not g.pursuit.active() and not g.custody.active():
		title="ДПС · "+g.career.rank_name()
	caption(Rect2(28,97,width-16,28),title,19,ICE)
	var lines: PackedStringArray=g.evidence.text.split("\n",false,1)
	if g.profession=="police" and not g.employment.personal_driving and not g.overlay.target_visible and not g.dispatch.active() and not g.pursuit.active() and not g.custody.active():
		lines=PackedStringArray(["%d XP   ·   Репутация %d/100"%( [g.career.xp,g.career.reputation] ),"Рост: "+g.career.next_rank_short()])
	for i in range(mini(2,lines.size())):
		caption(Rect2(28,129+i*22,width-16,22),lines[i],16,WHITE if i==0 else DIM)
	if g.navigation.active:
		caption(Rect2(28,175,width-16,23),g.auto_label.text,16,GREEN)
	else:
		caption(Rect2(28,175,width-16,23),g.climate_label.text if g.dispatch.active() or g.overlay.target_visible else "Сирена" if car.siren_on else ("Маячки без звука" if car.silent_beacons else "Патруль"),15,DIM)
	if mirror_live:
		var r:=Rect2(size.x/2-146,95,292,80)
		box(r.grow(6),Color("#11191f"),10,EDGE)
		if DisplayServer.get_name()!="headless":
			draw_set_transform(Vector2(size.x,0),0,Vector2(-1,1))
			draw_texture_rect(mirror.get_texture(),r,false)
			draw_set_transform(Vector2.ZERO)
	for b in context+duty_actions:
		var r:=b.get_rect()
		var tag: Color=GOLD if b in [g.stop_button,g.abort_button,g.dispatch_cancel_button,g.end_shift_button,g.roadside_fuel_button] else ICE
		box(r,Color("#204461f5") if g.action_touches.values().has(b) else DARK,10,EDGE)
		box(Rect2(r.position+Vector2(4,11),Vector2(3,25)),tag,2)
		caption(r.grow(-6),b.text,16 if b==g.roadside_fuel_button else 18,DIM if b.disabled else WHITE)
	var delivery_status: String=g.roadside_fuel.status_text()
	if (not g.notice.is_empty() or not delivery_status.is_empty()) and not settings:
		var w:=minf(size.x-950,518)
		var r:=Rect2((size.x-w)*0.5,size.y-235,w,66)
		box(r,Color("#09141ec9"),12)
		draw_multiline_string(ThemeDB.fallback_font,r.position+Vector2(7,18),g.notice if delivery_status.is_empty() else delivery_status,HORIZONTAL_ALIGNMENT_CENTER,w-14,15,3,WHITE)

func preferences() -> void:
	box(panel_rect,Color("#081522ff"),16,EDGE)
	var texts:=["Размер  %d%%"%roundi(100*SIZES[scale_index]),"Видимость  %d%%"%roundi(100*OPACITY[opacity_index]),"Отступ  %d"%int(INSET[inset_index]),g.fuel_stops.dashboard_fuel_text(),g.sensitivity_button.text,g.quality_button.text,g.weather_button.text,"Зеркало: ВКЛ" if mirror_enabled else "Зеркало: ВЫКЛ","Готово","Сирена: %d%%"%siren_mix]
	for i in range(OPTIONS.size()):
		var r:=area(OPTIONS[i])
		box(r,Color("#1d5367") if OPTIONS[i]=="close" else Color("#182e40"),9,ICE if OPTIONS[i]=="close" else EDGE)
		caption(r,texts[i],16 if OPTIONS[i]=="fill" else 17)
	var hint:=Rect2(panel_rect.position.x,panel_rect.end.y+4.0,panel_rect.size.x,48.0)
	box(hint,Color("#081522f7"),10,EDGE)
	draw_multiline_string(ThemeDB.fallback_font,hint.position+Vector2(10,18),g.fuel_stops.dashboard_fuel_hint(),HORIZONTAL_ALIGNMENT_LEFT,hint.size.x-20,15,2,DIM)

func pedal(id:String,depth:float,ink:Color,label:String) -> void:
	var r:=area(id)
	box(r,Color("#07121ddc"),16,ink if depth>0.1 else EDGE)
	var face:=r.grow(-7-depth*4)
	face.position.y+=depth*6-3
	box(face,Color("#617484").lerp(ink,snappedf(depth,0.1)*0.6),12,WHITE)
	box(face.grow(-5),Color("#202e39"),9)
	var rows:=8 if id=="gas" else 4
	for i in range(rows):
		var y:=face.position.y+13+i*(face.size.y-51)/rows
		box(Rect2(face.position.x+11,y,face.size.x-22,7),Color("#071018"),3)
		box(Rect2(face.position.x+12,y,face.size.x-24,2),Color("#84929d"),1)
	caption(Rect2(face.position.x,face.end.y-36,face.size.x,28),label,18,ink)

func _draw() -> void:
	if not visible or not g.driving:
		return
	tool_row()
	information()
	for id in ["mode","signal_l","hazard","signal_r","horn","park","left","right","back"]+GEARS:
		if not keys[id].visible:
			continue
		var r:=area(id)
		var on:bool=g.action_touches.values().has(keys[id]) or gear==id or (id=="park" and parked) or (id=="hazard" and car.indicator==2) or (id=="signal_l" and car.indicator==-1) or (id=="signal_r" and car.indicator==1)
		var tint:=RED if id in ["hazard","park"] else ICE
		box(r,Color("#214960") if on else DARK,12,tint if on else EDGE)
		if id in GEARS or id in ["back","mode"]:
			caption(r,g.drive_mode_button.text if id=="mode" else ("НАЗАД" if id=="back" else id),20,tint if on else WHITE)
		else:
			icon(id,r.get_center(),tint if on or id=="hazard" else WHITE)
	if g.drive_mode!=1:
		var rad:=wheel_radius
		draw_set_transform(g.joy_center,g.wheel_angle if g.drive_mode==2 else 0.0)
		draw_circle(Vector2.ZERO,rad,Color("#0a152392"))
		draw_circle(Vector2.ZERO,rad-9,DARK,false,18,true)
		draw_circle(Vector2.ZERO,rad,EDGE,false,2,true)
		if g.drive_mode==2:
			for v in [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
				draw_line(Vector2.ZERO,v*(rad-13),DIM,14,true)
			draw_arc(Vector2.ZERO,rad-9,-1.67,-1.47,10,ICE,16,true)
			draw_circle(Vector2.ZERO,29,DARK)
		else:
			draw_circle(g.joy_vector*rad*0.68,25,ICE)
		draw_set_transform(Vector2.ZERO)
	pedal("gas",gas_depth,GREEN,"ГАЗ")
	pedal("brake",brake_depth,RED,"ТОРМОЗ")
	var center:=size.x/2
	var base:=size.y-115
	box(Rect2(center-136,base,272,99),DARK,18,EDGE)
	caption(Rect2(center-128,base+6,256,44),"%s    %03d км/ч"%[gear,roundi(absf(car.speed)*3.6)],31,WHITE)
	caption(Rect2(center-128,base+51,256,24),"%d об/мин    •    Бак %d%%"%[int(rpm),roundi(fuel*100)],16,DIM)
	box(Rect2(center-114,base+81,228*rpm/7200,5),ICE,2)
	if settings:
		preferences()
