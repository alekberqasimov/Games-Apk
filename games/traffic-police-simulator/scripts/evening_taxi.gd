extends RefCounted
# An optional civilian evening job. A break never settles police pay or awards XP.
const DEPOT := Vector3(-8.4,0.16,-23)
const CURB := Vector3(-7.6,0.08,-23)
const STOPS := [
	{"name":"Кинотеатр «Луна»","point":Vector3(-7.6,0.08,-57),"wait":Vector3(-9.0,0.17,-57)},
	{"name":"Часовая площадь","point":Vector3(-47,0.08,-77),"wait":Vector3(-47,0.17,-75.0)},
	{"name":"Паб «Причал»","point":Vector3(7.25,0.08,42),"wait":Vector3(9.0,0.17,42)},
	{"name":"Восточный вокзал","point":Vector3(210,0.08,-7.3),"wait":Vector3(210,0.17,-9.1)},
	{"name":"Стойка таксопарка","point":CURB,"wait":Vector3(-9.5,0.17,-21)}]
const ORDERS := [[4,1,18],[1,2,26],[2,3,38],[3,0,44],[0,4,22]]
var phase := "off" # off, pickup, onboard, home
var jobs := 0
var earned := 0
var target_node := Node3D.new()
var passenger := Node3D.new()
var beacon: MeshInstance3D
var placard: Label3D
var cached_goal: Dictionary={}
var completed_this_session := 0
var police_pose := Transform3D.IDENTITY
var standby: Node3D

func active() -> bool: return phase!="off"
func order() -> Array: return ORDERS[posmod(jobs,ORDERS.size())]
func stop_index() -> int: return int(order()[0 if phase=="pickup" else 1])
func target() -> Vector3: return CURB if phase=="home" or phase=="off" else STOPS[stop_index()]["point"]
func place_name() -> String: return "Таксопарк «Янтарь»" if phase=="home" or phase=="off" else String(STOPS[stop_index()]["name"])
func saved() -> Dictionary:
	return {"v":1,"jobs":jobs,"earned":earned,"phase":phase,"session":completed_this_session}
func restore(d: Dictionary) -> void:
	jobs=clampi(int(d.get("jobs",0)),0,1000000)
	earned=clampi(int(d.get("earned",0)),0,2000000000)
	completed_this_session=clampi(int(d.get("session",0)),0,3)
	var p:=String(d.get("phase","off"))
	phase=p if p in ["off","pickup","onboard","home"] else "off"

func label3(root: Node3D, text_value: String, pos: Vector3, sz: float, color: Color, angle:=0.0) -> Label3D:
	var n:=Label3D.new()
	n.text=text_value
	n.font_size=64
	n.pixel_size=sz
	n.outline_size=4
	n.double_sided=false
	n.position=pos
	n.rotation.y=angle
	n.modulate=color
	n.visibility_range_end=80.0
	n.visibility_range_end_margin=8
	root.add_child(n)
	return n

func building(g, z: float, kind: int) -> void:
	# Three coherent low-detail facades on the city block facing east across x=0.
	# Static boxes are created directly under the world so CityArt batches them.
	var art=g.art
	var x:=-21.0
	var height: float=[5.8,9.0,6.8][kind]
	var wall: Material=art.material([Color("#244953"),Color("#57465b"),Color("#365667")][kind],0.81)
	var warm: Material=art.material(Color("#ffd58d"),0.60,0.0,0.65)
	var cool: Material=art.material(Color("#62cabd"),0.54,0.0,0.5)
	var dark: Material=art.material(Color("#203143"),0.70)
	art.cube(g,Vector3(x,height*0.5,z),Vector3(16,height,16),wall)
	art.cube(g,Vector3(x,height+0.12,z),Vector3(16.35,0.24,16.35),dark)
	art.cube(g,Vector3(-12.65,2.94,z),Vector3(1.9,0.32,16.5),dark)
	art.cube(g,Vector3(-11.66,3.0,z),Vector3(0.13,0.16,16.4),warm if kind!=1 else cool)
	for col in range(5):
		var zz:=z-5.9+col*2.94
		art.cube(g,Vector3(-12.95,1.55,zz),Vector3(0.12,2.15,2.4),dark)
		art.cube(g,Vector3(-12.85,1.55,zz),Vector3(0.11,1.75,2.0),cool if col%3==0 else warm)
		if kind==1:
			art.cube(g,Vector3(-12.92,6.9,zz),Vector3(0.18,1.7,1.45),warm if col%2==0 else dark)
	var title: String=["ТАКСОПАРК  •  ЯНТАРЬ","КИНО  •  ЛУНА","НОЧНОЙ РЫНОК"][kind]
	label3(g,title,Vector3(-12.82,4.2,z),0.012,Color("#fff1c9"),PI/2)
	# Illuminated fin and marquee portholes; no new real-time light sources.
	art.cube(g,Vector3(-12.3,height*0.5,z-7.2),Vector3(0.45,height+0.8,0.40),cool)
	for k in range(6):
		art.cube(g,Vector3(-11.80,2.74,z-6.0+2.4*k),Vector3(0.16,0.12,0.3),warm)
	if kind==1:
		# Raised moon emblem on the cinema front; two inexpensive emissive discs.
		art.oval(g,Vector3(-12.78,7.1,z+5.0),Vector3(0.22,2.1,2.1),warm)
		art.oval(g,Vector3(-12.59,7.45,z+5.43),Vector3(0.16,1.85,1.85),wall)
	elif kind==2:
		for k in range(7):
			var awning: Node3D=art.cube(g,Vector3(-12.1,2.48,z-6.0+k*2.0),Vector3(1.8,0.14,1.9),cool if k%2==0 else wall)
			awning.rotation.z=-0.15
	if kind==0:
		for col in range(5):
			for row in range(2):
				art.cube(g,Vector3(-12.84,3.37+row*0.19,z-5.9+col*0.38+row*0.19),Vector3(0.13,0.19,0.19),warm)

func build(g) -> void:
	target_node.name="TaxiCurb"
	g.add_child(target_node)
	var art=g.art
	var mesh:=TorusMesh.new()
	mesh.inner_radius=1.04
	mesh.outer_radius=1.22
	mesh.rings=20
	mesh.ring_segments=6
	beacon=art.mesh_node(target_node,mesh,Vector3(0,0.14,0),art.material(Color("#ffd474"),0.60,0.0,0.7))
	placard=label3(target_node,"",Vector3(0,2.7,0),0.006,Color("#fff1ce"))
	placard.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	placard.double_sided=true
	target_node.visible=false
	g.add_child(passenger)
	var coat: Material=art.material(Color("#a64554"),0.86)
	var jeans: Material=art.material(Color("#36465b"),0.80)
	for side in [-1,1]:
		art.cube(passenger,Vector3(0.10*side,0.46,0),Vector3(0.14,0.85,0.18),jeans)
		art.cube(passenger,Vector3(0.245*side,1.05,0),Vector3(0.11,0.58,0.15),coat)
	art.oval(passenger,Vector3(0,1.16,0),Vector3(0.47,0.67,0.32),coat)
	art.oval(passenger,Vector3(0,1.65,0),Vector3(0.25,0.30,0.24),art.material(Color("#b77e64")))
	passenger.visible=false

func sync_target(g) -> void:
	target_node.position=target()
	target_node.visible=active()
	placard.text=place_name()
	passenger.visible=phase=="pickup"
	if passenger.visible: passenger.position=STOPS[stop_index()]["wait"]
	cached_goal={}
	if active():
		var best:=INF
		for e in g.roads.edges:
			var dir: Vector3=g.roads.direction_vector(int(e["dir"]))
			var s:=clampf((target()-Vector3(e["start"])).dot(dir),5.0,float(e["length"])-5.0)
			var pp: Vector3=e["start"]+dir*s
			if pp.distance_squared_to(target())<best:
				best=pp.distance_squared_to(target())
				cached_goal={"node":target_node,"turning":false,"edge":int(e["id"]),"s":s,"stop_position":pp}

func build_stand(g) -> void:
	standby=Node3D.new()
	standby.position=Vector3(-10.6,0.17,-23)
	g.add_child(standby)
	g.art.make_vehicle(standby,Color("#e9a741"),0,false,"TX 017")
	g.art.cube(standby,Vector3(0,1.68,0.11),Vector3(0.78,0.25,0.36),g.art.material(Color("#ffd777"),0.45,0,0.55))
	g.art.optimize_civilian(standby)

func free_curb(g) -> Vector3:
	# Only at handover, not in the simulation hot path. Keep clear of live traffic.
	for dz in [0.0,5.5,-5.5,11.0,-11.0,-17.0,-23.0,-29.0,-35.0]:
		var p: Vector3=CURB+Vector3(0,0,dz)
		var free:=true
		for c in g.cars:
			var n: Node3D=c["node"]
			if n.visible and handover_occupied(p,n.position):
				free=false
				break
		if free:
			for person in g.population.bodies:
				if person.visible and handover_occupied(p,person.position):
					free=false
					break
		if free: return p
	return Vector3.INF

func handover_occupied(p: Vector3,q: Vector3) -> bool:
	return absf(p.x-q.x)<3.15 and absf(p.z-q.z)<5.1

func sync_car(g, spawn: Vector3) -> void:
	police_pose=g.patrol_car.transform
	var c=g.patrol_car
	c.speed=0.0
	c.steering=0.0
	c.set_siren(false,false)
	c.silent_beacons=false
	c.rebuild_shell(g.art,0,"TX 017",Color("#e9a741"),true)
	c.set_meta("fleet_index",-1)
	c.position=spawn
	c.rotation.y=PI
	c.max_forward=21.0
	c.acceleration=4.2
	c.brake_power=12.0
	c.steering_response=5.0
	g.driving=true
	g.first_person=false
	g.officer.position=spawn
	g.yaw=c.rotation.y
	g.pitch=0.33
	g.camera_distance=8.0
	g.dash.gear="D"
	g.dash.parked=false
	g.selected=-1
	g.career.civilian_break=true
	standby.visible=false
	sync_target(g)
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()

func can_begin(g) -> bool:
	return not g.driving and not g.indoors and not g.tablet_open and not g.history_open and not g.radio_panel.visible and g.officer.position.distance_to(DEPOT)<6.25 and g.no_open_cases() and g.crew_radio_jobs.is_empty() and g.transfers.jobs.is_empty() and not g.field_support.active() and g.escort_unit_id<0

func start(g) -> void:
	if active() or not can_begin(g): return
	var spawn:=free_curb(g)
	if not spawn.is_finite():
		g.notice="Выезд с парковки занят. Подождите немного."
		g.update_hud()
		return
	# An unaccepted offer is not a case; decline it before taking the break.
	if g.dispatch.phase=="offered": g.cancel_dispatch()
	phase="pickup"
	completed_this_session=0
	if g.climate.hour()>=6.0 and g.climate.hour()<20.0:
		g.climate.elapsed=g.WorldClimate.DAY_SECONDS*20.0/24.0
		g.apply_climate()
	g.notice="Вечернее такси. Жёлтый круг на карте — посадка. Кнопка «В парк» завершит работу."
	sync_car(g,spawn)
	persist(g)

func resume(g) -> void:
	if not active(): return
	var spawn:=free_curb(g)
	if spawn.is_finite():
		sync_car(g,spawn)
		g.notice="Заказ сохранён. Машина снова у таксопарка."
	else:
		# Never place a loaded vehicle on another car. Completed earnings are intact.
		phase="off"
		g.notice="Выезд занят. Оплаченные поездки сохранены; такси можно взять позже."

func persist(g) -> void:
	if not g.test_mode and not g.preview_mode: g.save_profile()

func ready_at(g) -> bool:
	# Same roadside, stopped, not merely the opposite side of the carriageway.
	return g.driving and not g.navigation.active and absf(g.patrol_car.speed)<0.48 and g.patrol_car.position.distance_to(target())<5.9

func service(g) -> void:
	if not active() or not ready_at(g): return
	if phase=="home":
		finish(g)
		return
	if phase=="pickup":
		phase="onboard"
		g.patrol_car.doors.play(3)
		g.notice="Пассажир сел. Пункт назначения отмечен на карте."
	else:
		var fare:=int(order()[2])
		jobs+=1
		earned+=fare
		completed_this_session+=1
		g.career.balance+=fare
		g.career.record_wallet("taxi",fare,"Поездка в такси")
		g.patrol_car.doors.play(3)
		phase="home" if completed_this_session>=3 else "pickup"
		g.notice="Поездка завершена: +%d AZN. %s"%[fare,"Возвращайтесь в таксопарк." if phase=="home" else "Новый заказ на карте."]
	sync_target(g)
	persist(g)
	g.update_hud()

func request_home(g) -> void:
	if not active(): return
	if phase=="onboard":
		g.notice="Сначала довезите пассажира. За незавершённую поездку оплаты нет."
	elif phase!="home":
		g.cancel_navigation(true)
		phase="home"
		sync_target(g)
		g.notice="Возвращайтесь к жёлтой отметке и сдайте такси."
		persist(g)
	g.update_hud()

func finish(g) -> void:
	if phase!="home" or not ready_at(g): return
	g.clear_touches()
	g.driving=false
	g.first_person=false
	g.patrol_car.speed=0.0
	g.patrol_car.transform=police_pose
	g.patrol_car.set_inside(false)
	g.career.civilian_break=false
	phase="off"
	g.apply_fleet()
	g.officer.position=DEPOT
	g.yaw=PI/2
	g.next_dispatch_at=g.clock+8.0
	standby.visible=true
	sync_target(g)
	g.notice="Такси сдано. "+("Полицейская смена продолжается." if g.career.active else "Начните новую смену через «Карьера».")
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()
	persist(g)

var hour_hand: Node3D
var minute_hand: Node3D
var last_minute:=-1

func clock_square(g) -> void:
	var base:=Node3D.new()
	base.name="ClockSquareDial"
	base.position=Vector3(-47,5.2,-74.74)
	base.rotation.y=PI
	g.add_child(base)
	var dark: Material=g.art.material(Color("#17343f"),0.69)
	var lit: Material=g.art.material(Color("#ffdc9b"),0.56,0,0.85)
	var accent: Material=g.art.material(Color("#70d5cc"),0.55,0,0.55)
	g.art.oval(base,Vector3.ZERO,Vector3(3.2,3.2,0.19),dark)
	for tick in range(12):
		var a:=tick*TAU/12.0
		var mark: Node3D=g.art.cube(base,Vector3(sin(a)*1.30,cos(a)*1.30,0.11),Vector3(0.08,0.23,0.055),lit)
		mark.rotation.z=-a
	hour_hand=Node3D.new()
	minute_hand=Node3D.new()
	base.add_child(hour_hand)
	base.add_child(minute_hand)
	g.art.cube(hour_hand,Vector3(0,0.36,0.17),Vector3(0.13,0.78,0.045),lit)
	g.art.cube(minute_hand,Vector3(0,0.56,0.20),Vector3(0.084,1.20,0.045),accent)
	label3(g,"ЧАСОВАЯ ПЛОЩАДЬ",Vector3(-47,3.10,-74.68),0.0075,Color("#ffda99"),PI)
func sync_clock(hour: float) -> void:
	var m:=floori(hour*60.0)
	if m==last_minute or not is_instance_valid(hour_hand): return
	last_minute=m
	hour_hand.rotation.z=-fmod(hour,12)*TAU/12
	minute_hand.rotation.z=-float(m%60)*TAU/60
