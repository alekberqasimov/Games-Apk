extends RefCounted
# Accessible, separate interior scenes. The single world entrance control remembers
# the exact exterior doorstep; no interior actor joins the city traffic/social lists.
const KINDS := ["police","medical","fire"]
const EXTERIOR := {"medical":Vector3(11.05,0.16,17.6),"fire":Vector3(11.05,0.16,46.0)}
const ORIGINS := {"medical":Vector3(310,0,32),"fire":Vector3(310,0,-32)}
const TITLES := {"police":"Участок ДПС","medical":"Городская больница","fire":"Пожарное депо № 2"}
const AREAS := {
	"medical":[{"point":Vector3(-5.6,0,2.1),"name":"Регистратура","action":"Спросить в регистратуре"},{"point":Vector3(2.15,0,-3.5),"name":"Палата","action":"Узнать порядок посещения"}],
	"fire":[{"point":Vector3(6.1,0,-2.55),"name":"Шкафчики и экипировка","action":"Проверить экипировку"},{"point":Vector3(-5.8,0,1.65),"name":"Гаражный бокс","action":"Осмотреть машину"}]}
const COLORS := {"police":Color("#4096c7"),"medical":Color("#43b6ae"),"fire":Color("#df754b")}
const BODY_RADIUS:=0.56
var active:=""
var outside_yaw:=0.0
var rooms: Dictionary={}
var people: Dictionary={"police":[],"medical":[],"fire":[]}
var patient_rows: Array[Dictionary]=[]
var time:=0.0
var runtime: Node3D
var door_marker: Dictionary={}
var briefing:=""
var last_action:=-1
var brief_count:=0
var skin: Array[Material]=[]
var steel: Material
var trim: Material

func create(parent: Node3D, art, station, public_services) -> void:
	runtime=parent
	steel=art.material(Color("#90a3a9"),0.65)
	trim=art.material(Color("#253847"),0.85)
	skin.assign([art.material(Color("#c58f6e"),0.84),art.material(Color("#a6765d"),0.84),art.material(Color("#ddad86"),0.84)])
	for kind in ["medical","fire"]:
		build_room(parent,art,kind)
		build_door(parent,art,kind)
	crew(station.root,art,"police",Vector3(-8.95,0,-3.7),Vector3(-9.4,0,-2.8),"Дежурный инспектор",0)
	crew(station.root,art,"police",Vector3(-2.38,0,-6.05),Vector3(-2.38,0,-6.05),"Диспетчер",1)
	crew(station.root,art,"police",Vector3(10.80,0,-3.8),Vector3(10.38,0,-1.4),"Сотрудник ДПС",2)
	crew(station.root,art,"police",Vector3(5.75,0,3.8),Vector3(8.6,0,3.8),"Сотрудник ДПС",3)
	build_hospital(art)
	build_fire(art,public_services)

func build_door(parent: Node3D,art,kind: String) -> void:
	# Door marker is a facade plaque; no new solid protrudes into the marked bays.
	var anchor: Vector3=EXTERIOR[kind]
	var door:=Node3D.new()
	door.name=kind.capitalize()+"PublicDoor"
	door.position=Vector3(12.56,0,anchor.z)
	parent.add_child(door)
	var accent: Material=art.material(COLORS[kind],0.55,0,0.48)
	art.cube(door,Vector3.ZERO+Vector3(0,1.29,0),Vector3(0.06,2.53,2.18),trim)
	art.cube(door,Vector3(-0.035,1.27,0),Vector3(0.04,2.34,1.98),art.material(Color("#456775"),0.5))
	for offset in [-0.98,0.98]:
		art.cube(door,Vector3(-0.065,1.27,offset),Vector3(0.03,2.37,0.075),accent)
	art.cube(door,Vector3(-0.070,1.05,0.61),Vector3(0.045,0.21,0.055),steel)
	art.cube(door,Vector3(-0.065,2.47,0),Vector3(0.03,0.08,2.09),accent)
	put_sign(door,Vector3(-0.075,2.72,0),"ВХОД",Color("#f4ecdc"),-PI/2)
	art.cube(parent,anchor+Vector3(0,-0.009,0),Vector3(1.38,0.018,1.88),accent)
	door_marker[kind]=door

func room_node(kind: String) -> Node3D:
	return rooms[kind].node as Node3D

func build_room(parent: Node3D,art,kind: String) -> void:
	var setting:=Node3D.new()
	setting.name=kind.capitalize()+"Interior"
	setting.position=ORIGINS[kind]
	setting.visible=false
	parent.add_child(setting)
	var accent: Color=COLORS[kind]
	var wall: Material=art.material(Color("#d0dcd6") if kind=="medical" else Color("#a7aeb3"),0.87)
	var floor: Material=art.material(Color("#637a81") if kind=="medical" else Color("#48545e"),0.91)
	var band: Material=art.material(accent,0.61)
	var lamp_mat: Material=art.material(Color("#edf3ff") if kind=="medical" else Color("#ffeacb"),0.54,0,0.9)
	var obstacles: Array[Dictionary]=[]
	rooms[kind]={"node":setting,"obstacles":obstacles}
	art.cube(setting,Vector3(0,-0.11,0),Vector3(24,0.22,16),floor)
	for x in [-12.0,12.0]:
		block(art,kind,Vector3(x,1.65,0),Vector3(0.24,3.3,16),wall)
		art.cube(setting,Vector3(x*0.989,0.88,0),Vector3(0.04,0.22,15.75),band)
	block(art,kind,Vector3(0,1.65,-8),Vector3(24,3.3,0.24),wall)
	for x in [-7.0,7.0]:
		block(art,kind,Vector3(x,1.65,8),Vector3(10.0,3.3,0.24),wall)
	art.cube(setting,Vector3(0,2.80,7.98),Vector3(4.1,0.25,0.22),band)
	for x in [-1.98,1.98]:
		art.cube(setting,Vector3(x,1.32,7.95),Vector3(0.13,2.8,0.20),band)
	art.cube(setting,Vector3(0,0.015,6.64),Vector3(3.8,0.03,1.5),band)
	put_sign(setting,Vector3(0,2.64,7.76),"ВЫХОД",Color("#edf5f2"),PI)
	for x in [-8.0,0.0,8.0]:
		for z in [-4.5,2.6]:
			art.cube(setting,Vector3(x,3.19,z),Vector3(3.9,0.08,0.34),lamp_mat)
			var light:=OmniLight3D.new()
			light.position=Vector3(x,3.10,z)
			light.omni_range=10
			light.light_energy=0.75
			light.shadow_enabled=false
			setting.add_child(light)
	for x in range(-11,12,2):
		art.cube(setting,Vector3(x,0.009,0),Vector3(0.02,0.018,15.8),trim)
	for region in AREAS[kind]:
		var point:Vector3=region.point
		art.cube(setting,point+Vector3(0,0.018,0),Vector3(1.78,0.018,1.48),band)

func block(art,kind: String,point: Vector3,size: Vector3,mat: Material) -> void:
	art.cube(room_node(kind),point,size,mat)
	add_obstacle(kind,point,size)

func add_obstacle(kind: String,point: Vector3,size: Vector3) -> void:
	var half:=Vector2(size.x,size.z)*0.5
	var box:=Rect2(Vector2(point.x,point.z)-half,half*2)
	rooms[kind].obstacles.append({"box":box,"top":point.y+size.y*0.5,"bottom":point.y-size.y*0.5})

func put_sign(root: Node3D,point: Vector3,caption: String,color: Color,turn:=0.0) -> void:
	var label:=Label3D.new()
	label.position=point
	label.rotation.y=turn
	label.text=caption
	label.font_size=54
	label.pixel_size=0.0065
	label.outline_size=4
	label.outline_modulate=Color("#20343e")
	label.modulate=color
	root.add_child(label)

func build_hospital(art) -> void:
	var k:="medical"
	var room:=room_node(k)
	var top: Material=art.material(Color("#e9eeea"),0.62)
	var soft: Material=art.material(Color("#78bbba"),0.87)
	var dark: Material=art.material(Color("#2c695f"),0.77)
	block(art,k,Vector3(-5.60,0.64,0.56),Vector3(4.4,1.28,0.92),dark)
	art.cube(room,Vector3(-5.60,1.28,0.56),Vector3(4.58,0.1,1.01),top)
	art.cube(room,Vector3(-4.65,1.58,0.34),Vector3(0.65,0.46,0.12),trim)
	put_sign(room,Vector3(-5.6,2.53,-0.22),"РЕГИСТРАТУРА",Color("#c6f7e9"))
	put_sign(room,Vector3(5.97,2.58,-7.75),"ПАЛАТА • 4 КОЙКИ",Color("#d5fff3"))
	for z in [-5.12,-1.40]:
		for x in [4.22,8.85]:
			var center:=Vector3(x,0,z)
			block(art,k,center+Vector3(0,0.29,0),Vector3(1.55,0.58,2.65),steel)
			art.cube(room,center+Vector3(0,0.63,0),Vector3(1.47,0.22,2.53),top)
			art.cube(room,center+Vector3(0,0.79,-0.82),Vector3(0.77,0.15,0.43),top)
			for side in [-1.0,1.0]:
				art.cube(room,center+Vector3(side*0.76,0.85,-0.03),Vector3(0.065,0.48,0.91),steel)
			var info:=body(room,art,center+Vector3(0,0.91,0.79),soft,patient_rows.size())
			info.pose.rotation.x=-PI*0.5
			# A separate blanket covers the legs but leaves the patient's face visible.
			art.cube(room,center+Vector3(0,1.015,0.285),Vector3(1.13,0.12,1.25),soft)
			info["rhythm"]=float(patient_rows.size())*0.80
			patient_rows.append(info)
	for x in [-10.3,-9.10]:
		block(art,k,Vector3(x,0.30,3.55),Vector3(0.9,0.6,0.85),dark)
		art.cube(room,Vector3(x,0.85,3.93),Vector3(0.9,0.56,0.10),soft)
	crew(room,art,k,Vector3(-5.3,0,-0.50),Vector3(-5.3,0,-0.50),"Регистратор",0)
	crew(room,art,k,Vector3(-2.45,0,-5.6),Vector3(-2.45,0,-1.85),"Медсестра",1)
	crew(room,art,k,Vector3(2.02,0,-6.30),Vector3(2.02,0,-0.45),"Врач",2)
	crew(room,art,k,Vector3(-9.10,0,-2.75),Vector3(-7.4,0,-2.75),"Санитар",3)

func build_fire(art,public_services) -> void:
	var k:="fire"
	var room:=room_node(k)
	var locker: Material=art.material(Color("#926457"),0.76)
	var stripe: Material=art.material(Color("#ec9d64"),0.66)
	var tooldark: Material=art.material(Color("#503e35"),0.86)
	put_sign(room,Vector3(8.0,2.73,-7.68),"ЭКИПИРОВКА",Color("#ffcf9c"))
	put_sign(room,Vector3(-5.8,2.58,-7.72),"БОКС 02",Color("#ffcf9c"))
	for i in range(5):
		var x:=5.20+float(i)*1.37
		block(art,k,Vector3(x,1.23,-7.17),Vector3(1.20,2.46,1.04),locker)
		art.cube(room,Vector3(x+0.36,1.13,-6.61),Vector3(0.06,0.36,0.045),steel)
		for z in [0.88,1.6,2.15]:
			art.cube(room,Vector3(x,z,-6.63),Vector3(0.66,0.045,0.03),tooldark)
	block(art,k,Vector3(7.23,0.35,-4.99),Vector3(4.5,0.70,0.80),tooldark)
	for x in [5.9,7.15,8.55]:
		art.oval(room,Vector3(x,0.85,-5.0),Vector3(0.46,0.32,0.41),stripe)
		art.cube(room,Vector3(x-0.14,0.72,-4.96),Vector3(0.50,0.06,0.37),locker)
	var vehicle:=Node3D.new()
	vehicle.name="TrainingBayFireEngine"
	vehicle.position=Vector3(-5.8,0.08,-2.37)
	vehicle.rotation.y=PI
	room.add_child(vehicle)
	art.make_vehicle(vehicle,public_services.truck_paint("fire"),1,false,"FIRE 02")
	public_services.dress_truck(runtime,vehicle,"fire")
	art.optimize_civilian(vehicle)
	add_obstacle(k,Vector3(-5.8,0.99,-2.37),Vector3(2.12,2.08,4.52))
	for x in [-7.45,-4.15]:
		art.cube(room,Vector3(x,0.01,-2.45),Vector3(0.08,0.025,5.8),stripe)
	crew(room,art,k,Vector3(-8.2,0,-4.2),Vector3(-8.2,0,-1.65),"Механик",0)
	crew(room,art,k,Vector3(1.22,0,-5.1),Vector3(1.22,0,-1.4),"Пожарный",1)
	crew(room,art,k,Vector3(5.05,0,-3.58),Vector3(5.05,0,-3.58),"Начальник караула",2)
	crew(room,art,k,Vector3(9.94,0,-2.75),Vector3(8.92,0,-0.6),"Пожарный",3)

func body(parent: Node3D,art,where: Vector3,uniform: Material,i: int) -> Dictionary:
	var root:=Node3D.new()
	root.position=where
	parent.add_child(root)
	var pose:=Node3D.new()
	root.add_child(pose)
	var head:=Node3D.new()
	head.position=Vector3(0,1.53,0)
	pose.add_child(head)
	var face: Material=skin[posmod(i,skin.size())]
	art.oval(head,Vector3(0,0.10,0),Vector3(0.29,0.32,0.27),face)
	art.oval(head,Vector3(0,0.22,0.02),Vector3(0.31,0.14,0.30),trim)
	art.cube(pose,Vector3(0,1.17,0),Vector3(0.44,0.57,0.28),uniform)
	art.cube(pose,Vector3(-0.11,1.34,-0.146),Vector3(0.082,0.059,0.015),steel)
	var arms: Array[Node3D]=[]
	var legs: Array[Node3D]=[]
	for side in [-1.0,1.0]:
		var arm:=Node3D.new()
		arm.position=Vector3(side*0.255,1.37,0)
		pose.add_child(arm)
		art.cube(arm,Vector3(0,-0.25,0),Vector3(0.15,0.50,0.15),uniform)
		art.oval(arm,Vector3(0,-0.53,0),Vector3(0.13,0.13,0.13),face)
		arms.append(arm)
		var leg:=Node3D.new()
		leg.position=Vector3(side*0.11,0.87,0)
		pose.add_child(leg)
		art.cube(leg,Vector3(0,-0.37,0),Vector3(0.17,0.73,0.16),trim)
		art.cube(leg,Vector3(0,-0.79,-0.048),Vector3(0.17,0.13,0.27),trim)
		legs.append(leg)
	return {"node":root,"pose":pose,"head":head,"arms":arms,"legs":legs}

func crew(parent: Node3D,art,kind: String,home: Vector3,destination: Vector3,job: String,i: int) -> void:
	var uniform: Material=art.material(COLORS[kind].lightened(0.19) if i==0 else COLORS[kind].darkened(0.36),0.87)
	var row:=body(parent,art,home,uniform,i)
	var head: Node3D=row.head
	if kind=="fire":
		var hi: Material=art.material(Color("#e8c271"),0.63)
		art.oval(head,Vector3(0,0.23,0),Vector3(0.40,0.16,0.37),hi)
		art.cube(row.pose,Vector3(0,1.038,-0.148),Vector3(0.445,0.065,0.025),hi)
	if kind=="medical" and i in [0,2]:
		var white: Material=art.material(Color("#d8eae3"),0.64)
		art.cube(row.pose,Vector3(-0.146,1.16,-0.144),Vector3(0.11,0.56,0.025),white)
		art.cube(row.pose,Vector3(0.146,1.16,-0.144),Vector3(0.11,0.56,0.025),white)
	var lens:=Label3D.new()
	lens.text=job
	lens.position=Vector3(0,1.92,0)
	lens.font_size=42
	lens.pixel_size=0.0039
	lens.modulate=Color("#e5f2ed")
	lens.outline_size=3
	lens.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	lens.visibility_range_end=12.0
	(row.node as Node3D).add_child(lens)
	row["home"]=home
	row["destination"]=destination
	row["until"]=1.55+float(i)*0.80
	row["leg_time"]=float(i)
	row["outbound"]=true
	people[kind].append(row)

func exterior(kind: String, station_point: Vector3) -> Vector3:
	return station_point if kind=="police" else EXTERIOR[kind]

func nearby(point: Vector3,station_point: Vector3,police_access: bool) -> String:
	if police_access and point.distance_to(station_point)<4.5: return "police"
	for kind in ["medical","fire"]:
		if point.distance_to(EXTERIOR[kind])<1.85: return kind
	return ""

func origin(station) -> Vector3:
	return station.ORIGIN if active=="police" else ORIGINS.get(active,Vector3.ZERO)

func arrive(kind: String,station) -> Vector3:
	active=kind
	briefing=""
	last_action=-1
	if kind=="police":
		station.root.visible=true
		return station.ENTRY
	room_node(kind).visible=true
	return ORIGINS[kind]+Vector3(0,0.16,6.62)

func leave(station) -> void:
	if active=="police": station.root.visible=false
	elif rooms.has(active): room_node(active).visible=false
	active=""
	briefing=""
	last_action=-1

func at_exit(point: Vector3,station) -> bool:
	if active=="police": return station.at_exit(point)
	return rooms.has(active) and point.distance_to(ORIGINS[active]+Vector3(0,0.16,7.0))<1.79

func area(point: Vector3,station) -> int:
	if active=="police": return station.zone(point)
	if not AREAS.has(active): return -1
	var local:=point-origin(station)
	local.y=0.0
	for i in range(AREAS[active].size()):
		if local.distance_to(AREAS[active][i].point)<1.6: return i
	return -1

func area_data(index: int,station) -> Dictionary:
	return station.ZONES[index] if active=="police" else AREAS[active][index]

func move_open(pos:Vector3,station,ignore:Node3D=null,with_actors:=true) -> bool:
	if active=="police":
		if not station.walkable(pos): return false
	elif rooms.has(active):
		var loc:=pos-origin(station)
		var p:=Vector2(loc.x,loc.z)
		# The closed transition is intentional: enter/leave through the marked door.
		if absf(p.x)>11.60 or absf(p.y)>7.61: return false
		for obstacle in rooms[active].obstacles:
			if obstacle.box.grow(0.27).has_point(p): return false
	else: return false
	if with_actors:
		for row in people.get(active,[]):
			var actor: Node3D=row.node
			if actor!=ignore and Vector2(actor.global_position.x-pos.x,actor.global_position.z-pos.z).length_squared()<BODY_RADIUS*BODY_RADIUS:
				return false
	return true

func camera_open(pos: Vector3,station) -> bool:
	if pos.y<=0.34 or pos.y>=3.55: return false
	if active=="police": return station.walkable(pos)
	var local:=pos-origin(station)
	var p:=Vector2(local.x,local.z)
	if absf(p.x)>11.79 or absf(p.y)>7.82: return false
	for r in rooms.get(active,{}).get("obstacles",[]):
		if local.y>float(r.bottom)-0.10 and local.y<float(r.top)+0.13 and r.box.grow(0.10).has_point(p):
			return false
	return true

func tick(dt: float,officer: Vector3,station) -> void:
	if active.is_empty(): return
	time+=dt
	for row in people[active]:
		var actor: Node3D=row.node
		var target: Vector3=row.destination if row.outbound else row.home
		var velocity:=target-actor.position
		var gait:=0.0
		if row.home!=row.destination and time>=float(row.until) and velocity.length()>0.11:
			var motion:=velocity.limit_length(dt*1.10)
			var point:=actor.global_position+motion
			if move_open(point,station,actor) and Vector2(point.x-officer.x,point.z-officer.z).length_squared()>=BODY_RADIUS*BODY_RADIUS:
				actor.position+=motion
				var yaw:=atan2(-motion.x,-motion.z)
				actor.rotation.y=lerp_angle(actor.rotation.y,yaw,minf(1.0,dt*8.0))
				row.leg_time=float(row.leg_time)+motion.length()*6.8
				gait=sin(row.leg_time)*0.57
		elif row.home!=row.destination and time>=float(row.until):
			row.outbound=not row.outbound
			row.until=time+2.05
		for limb in range(2):
			row.legs[limb].rotation.x=gait if limb==0 else -gait
			row.arms[limb].rotation.x=-gait if limb==0 else gait
		if absf(gait)<0.02: row.arms[0].rotation.x=-0.66+0.12*sin(time*1.8+row.leg_time)
		row.head.rotation.y=sin(time*0.73+row.leg_time)*0.25
	if active=="medical":
		for patient in patient_rows:
			patient.pose.scale.y=1.0+0.003*sin(time*1.9+float(patient.rhythm))
			patient.head.rotation.y=sin(time*0.8+float(patient.rhythm))*0.08
