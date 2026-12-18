extends RefCounted
# Ambient plaza guests are separate from the original 70 crossing walkers.
# No plazas intersect the driveable envelope or alter the traffic/crossing index.
const Hangouts = preload("res://scripts/social_hangouts.gd")
const Lantern=preload("res://scripts/lantern_park.gd")
const GUESTS_PER_ZONE:=6
const LEGACY_VENUES:=5
const DISPATCH_POOL:=LEGACY_VENUES*GUESTS_PER_ZONE
const ZONES := [
	{"id":"park","name":"Западный парк","center":Vector3(-126,0.16,63),"inside":Rect2(-146,54,40,20)},
	{"id":"stop","name":"Остановка «Причал»","center":Vector3(10.8,0.16,39),"inside":Rect2(9.55,34,3.0,11)},
	{"id":"market","name":"Рынок «Янтарь»","center":Vector3(-10.7,0.16,-66),"inside":Rect2(-12.65,-73,3.12,13)},
	{"id":"alley","name":"Аллея у перехода","center":Vector3(10.8,0.16,-53),"inside":Rect2(9.55,-59,3.0,13)},
	{"id":"court","name":"Двор у пожарного депо","center":Vector3(10.8,0.16,66),"inside":Rect2(9.55,61,3.0,11)},
	{"id":"lantern","name":Lantern.NAME,"center":Lantern.CENTER,"inside":Lantern.AREA}
]
const SLOTS := [
	[["bench",Vector3(-141.5,0.16,60.0)],["path",Vector3(-130,0.16,57.1)],["talk",Vector3(-120.8,0.16,57.6)],["talk",Vector3(-119.0,0.16,57.7)],["shelter",Vector3(-138.4,0.16,68.3)],["linger",Vector3(-129.0,0.16,69.0)]],
	[["platform",Vector3(10.6,0.16,35.5)],["platform",Vector3(11.5,0.16,37.2)],["talk",Vector3(10.0,0.16,39.2)],["talk",Vector3(11.6,0.16,39.8)],["bench",Vector3(11.7,0.16,42.85)],["linger",Vector3(10.0,0.16,44.1)]],
	[["trade",Vector3(-12.0,0.16,-68.9)],["path",Vector3(-9.75,0.16,-68.3)],["talk",Vector3(-11.6,0.16,-66.0)],["talk",Vector3(-10.75,0.16,-65.85)],["trade",Vector3(-12.0,0.16,-63.6)],["shelter",Vector3(-11.4,0.16,-71.8)]],
	[["bench",Vector3(11.65,0.16,-57.2)],["path",Vector3(10.0,0.16,-55.7)],["linger",Vector3(11.8,0.16,-54.2)],["shelter",Vector3(11.65,0.16,-52.0)],["shelter",Vector3(10.1,0.16,-50.9)],["linger",Vector3(11.7,0.16,-47.5)]],
	[["bench",Vector3(11.5,0.16,62.6)],["talk",Vector3(10.0,0.16,64.8)],["talk",Vector3(11.7,0.16,65.1)],["path",Vector3(10.0,0.16,67.4)],["bench",Vector3(11.6,0.16,69.0)],["linger",Vector3(9.9,0.16,70.3)]],
	[["bench",Vector3(117.12,0.16,-46.0)],["path",Vector3(114.85,0.16,-37.0)],["talk",Vector3(135.80,0.16,-37.3)],["talk",Vector3(137.60,0.16,-38.1)],["linger",Vector3(135.00,0.16,-48.7)],["path",Vector3(136.50,0.16,-53.7)]]
]
const COLOR := [Color("#47676b"),Color("#765b57"),Color("#6b6683"),Color("#486189"),Color("#8d7554"),Color("#3a6555")]
const CONDITIONS := ["clean","wanted","has_contraband","drunk","aggressive"]
const ACTIVATE_RANGE := 67.0
const ANIMATE_RANGE := 32.0
const THINK_DT := 0.16
var people: Array[Dictionary]=[]
var game
var acc:=0.0
var clock_acc:=0.0
var last_night:=false
var current_hour:=12.0
var active_count:=0
var nearby_animators:=0
var seed_shift:=0
var held_key:=-1
var pins: Array=[]
var gatherings: Dictionary={}
var lantern_mounted:=false

func build_geometry(g) -> void:
	var art=g.art
	var base: Material=art.material(Color("#9e9c91"),0.98)
	var trim: Material=art.material(Color("#31515c"),0.87)
	var timber: Material=art.material(Color("#88664b"),0.93)
	var amber: Material=art.material(Color("#ffce87"),0.6,0,0.42)
	for zi in range(1,LEGACY_VENUES):
		var region: Rect2=ZONES[zi]["inside"]
		var p:=Vector3(region.get_center().x,0.115,region.get_center().y)
		art.cube(g,p,Vector3(region.size.x,0.10,region.size.y),base)
		var outer: float=region.end.x-0.22 if zi!=2 else region.position.x+0.22
		var front:=Vector3(outer,2.05,region.position.y+1.18)
		var label: Label3D=g.taxi.label3(g,String(ZONES[zi]["name"]).to_upper(),front,0.0058,Color("#ffe3ac"))
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=40.0
		art.cube(g,Vector3(outer,1.03,front.z),Vector3(0.14,1.94,0.19),trim)
		if zi==1 or zi==3:
			for dz in [2.0,6.2]:
				art.cube(g,Vector3(outer,1.08,region.position.y+dz),Vector3(0.10,2.15,0.10),trim)
			art.cube(g,Vector3(outer-0.9,2.26,region.position.y+4.10),Vector3(2.0,0.16,4.9),trim)
			art.cube(g,Vector3(outer-1.91,2.16,region.position.y+4.10),Vector3(0.12,0.11,4.90),amber)
	for zi in [1,3,4]:
		for slot in SLOTS[zi]:
			if slot[0]!="bench": continue
			var p: Vector3=slot[1]
			art.cube(g,p+Vector3(0,0.43,0),Vector3(0.62,0.13,1.84),timber)
			art.cube(g,p+Vector3(0.27,0.71,0),Vector3(0.12,0.53,1.84),timber)
			for dz in [-0.75,0.75]:
				art.cube(g,p+Vector3(0,0.21,dz),Vector3(0.44,0.42,0.10),trim)
	# Sheltered props remain visual; open exits keep the walkway passable.
	for zi in [0,2,3]:
		for slot in SLOTS[zi]:
			if slot[0]!="shelter": continue
			var p: Vector3=slot[1]
			art.cube(g,p+Vector3(0,0.007,0),Vector3(0.62,0.025,1.40),timber)
	for j in range(3):
		art.cube(g,Vector3(-12.45,0.31,-69.8+j*0.30),Vector3(0.30,0.34,0.26),timber)
		art.oval(g,Vector3(-12.49,0.50,-69.8+j*0.30),Vector3(0.20,0.14,0.17),amber)

	Hangouts.accents(g)

func public_walkable(p: Vector3) -> bool:
	var plane:=Vector2(p.x,p.z)
	for zi in range(1,ZONES.size()):
		if (ZONES[zi]["inside"] as Rect2).grow(0.16).has_point(plane): return true
	return false

func make_guest(i: int,sheltered: bool,mounted:=true) -> Dictionary:
	var art=game.art
	var node:=Node3D.new()
	node.name="SocialGuest_%d"%i
	if mounted: game.add_child(node)
	var rig:=Node3D.new()
	node.add_child(rig)
	var cloth: Material=art.material(COLOR[posmod(i,COLOR.size())] if not sheltered else Color("#69614e"),0.93)
	var pants: Material=art.material(Color("#353c44"),0.91)
	var skin: Material=art.material(Color("#b69076") if i%2==0 else Color("#9d735e"),0.86)
	var eyes: Material=art.material(Color("#2c2929"),0.92)
	art.oval(rig,Vector3(0,1.12,0),Vector3(0.445,0.65,0.31),cloth)
	var head:=Node3D.new()
	head.position=Vector3(0,1.61,0)
	rig.add_child(head)
	art.oval(head,Vector3.ZERO,Vector3(0.25,0.277,0.245),skin)
	art.oval(head,Vector3(0,0.08,0.02),Vector3(0.27,0.143,0.27),pants if not sheltered else cloth)
	var eye_lines:=Node3D.new()
	var eye_open:=Node3D.new()
	head.add_child(eye_lines)
	head.add_child(eye_open)
	for side in [-1,1]:
		art.cube(eye_open,Vector3(side*0.048,0.04,-0.12),Vector3(0.021,0.025,0.009),eyes)
		art.cube(eye_lines,Vector3(side*0.048,0.035,-0.12),Vector3(0.031,0.007,0.009),eyes)
	eye_lines.visible=false
	var arms: Array[Node3D]=[]
	var legs: Array[Node3D]=[]
	var knees: Array[Node3D]=[]
	for side in [-1,1]:
		var upper:=Node3D.new()
		upper.position=Vector3(side*0.112,0.79,0)
		rig.add_child(upper)
		legs.append(upper)
		art.taper(upper,Vector3(0,-0.20,0),0.084,0.075,0.39,pants)
		var k:=Node3D.new()
		k.position=Vector3(0,-0.38,0)
		upper.add_child(k)
		knees.append(k)
		art.taper(k,Vector3(0,-0.18,0),0.072,0.053,0.35,pants)
		art.oval(k,Vector3(0,-0.35,-0.056),Vector3(0.16,0.10,0.25),eyes)
		var arm:=Node3D.new()
		arm.position=Vector3(side*0.25,1.31,0)
		rig.add_child(arm)
		arms.append(arm)
		art.taper(arm,Vector3(0,-0.20,0),0.072,0.052,0.40,cloth)
		art.oval(arm,Vector3(0,-0.437,0),Vector3(0.086,0.12,0.082),skin)
	var phone: Node3D=art.cube(arms[0],Vector3(-0.01,-0.46,-0.064),Vector3(0.071,0.010,0.122),eyes)
	phone.visible=false
	if sheltered:
		art.cube(rig,Vector3(0.00,1.16,-0.159),Vector3(0.23,0.068,0.038),art.material(Color("#aa7547"),0.86))
		art.cube(rig,Vector3(0.195,0.79,0.08),Vector3(0.20,0.26,0.26),pants)
	mobile_parts(node)
	return {"node":node,"rig":rig,"head":head,"eyes":eye_open,"closed":eye_lines,"arms":arms,"legs":legs,"knees":knees,"phone":phone}

func mobile_parts(n: Node) -> void:
	if n is MeshInstance3D:
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end=ACTIVATE_RANGE
		n.visibility_range_end_margin=8.0
	for child in n.get_children(): mobile_parts(child)

func build(g) -> void:
	game=g
	for z in range(ZONES.size()):
		for j in range(SLOTS[z].size()):
			var definition: Array=SLOTS[z][j]
			var shelter:=String(definition[0])=="shelter"
			var i:=people.size()
			var p:=make_guest(i,shelter,z<LEGACY_VENUES)
			p.merge({"id":i,"key":210000+i,"zone":z,"slot":j,"role":definition[0],"home":definition[1],"homeless":shelter,
				"state":"", "hidden":"clean","until":0.0,"cycle":0,"checked":-1,"away_until":0.0,"motion":0.0,"viewing":false})
			people.append(p)
			p["activity"]=Hangouts.activity(p,false)
			(p.node as Node3D).position=p.home
			set_pose(p,role_state(p,false))
			(p.node as Node3D).visible=false
	sync_shift(1)
	game.tree_exiting.connect(dispose_offtree,CONNECT_ONE_SHOT)

func mounted_count() -> int:
	var tally:=0
	for p in people:
		if (p.node as Node3D).get_parent()==game: tally+=1
	return tally

func park_pool(viewer: Vector3) -> void:
	# Only one set of park rigs is mounted at a time. Their logical contacts
	# and saved IDs remain independent; no node/model moves across the map.
	var distance:=viewer.distance_squared_to(Lantern.CENTER)
	var east:=distance<(91.0*91.0 if lantern_mounted else 80.0*80.0)
	if east==lantern_mounted: return
	var release:=0 if east else DISPATCH_POOL
	var acquire:=DISPATCH_POOL if east else 0
	for i in range(GUESTS_PER_ZONE):
		var guest: Dictionary=people[release+i]
		var node: Node3D=guest.node
		node.hide()
		guest.viewing=false
		game.remove_child(node)
	for i in range(GUESTS_PER_ZONE):
		game.add_child(people[acquire+i].node)
	lantern_mounted=east

func dispose_offtree() -> void:
	for p in people:
		var body: Node3D=p.node
		if is_instance_valid(body) and body.get_parent()==null: body.free()

func sync_shift(shift: int) -> void:
	seed_shift=shift
	for p in people:
		var i: int=p.id
		# Sheltered residents are independently distributed; most are always clean.
		var n:=posmod(i*17+shift*7,43)
		var hidden: String="clean" if n>8 else CONDITIONS[1+posmod(n,4)]
		if p.homeless: hidden="clean" if n>2 else "aggressive"
		if p.zone==1 and p.slot in [2,3]: hidden="aggressive" if shift%3!=0 else "clean"
		if p.zone==3 and p.slot==2: hidden="drunk" if shift%3!=0 else "clean"
		if i==posmod(shift*7,DISPATCH_POOL) and not p.homeless: hidden="wanted"
		p.hidden=hidden if i<DISPATCH_POOL else "clean"

func role_state(p: Dictionary,night: bool) -> String:
	var role: String=p.role
	var phase:=posmod(int(p.cycle),4)
	match role:
		"bench": return "sitting"
		"path": return "standing" if not night and phase==3 else "walking"
		"talk": return "talking" if not night or phase<2 else "standing"
		"platform": return "standing" if phase==3 else "waiting"
		"shelter": return "sleeping" if night and phase<3 else ("loitering" if phase%2==0 else "sitting")
		"linger": return "standing" if not night and phase==3 else "loitering"
		"trade": return "standing" if phase<3 else "walking"
	return "walking"

func set_pose(p: Dictionary,state: String) -> void:
	p.state=state
	var shape: Node3D=p.rig
	var node: Node3D=p.node
	var pos: Vector3=p.home
	node.rotation.y=PI*0.5 if pos.x>0.0 else -PI*0.5
	shape.position=Vector3.ZERO
	shape.rotation=Vector3.ZERO
	(p.head as Node3D).rotation=Vector3.ZERO
	for i in range(2):
		(p.arms[i] as Node3D).rotation=Vector3.ZERO
		(p.legs[i] as Node3D).rotation=Vector3.ZERO
		(p.knees[i] as Node3D).rotation=Vector3.ZERO
	(p.eyes as Node3D).visible=state!="sleeping"
	(p.closed as Node3D).visible=state=="sleeping"
	var reader: bool=p.activity in ["quiet_read","route_check","lantern_picture"] and state in ["standing","sitting","loitering","waiting"]
	(p.phone as Node3D).visible=reader or (state=="standing" and not p.homeless and p.id%3==0)
	(p.phone as Node3D).scale=Vector3(1.42,1.0,1.17) if reader else Vector3.ONE
	if (p.phone as Node3D).visible: (p.arms[0] as Node3D).rotation.x=0.91
	match state:
		"sitting":
			shape.position.y=-0.29 if p.role=="bench" else -0.41
			shape.position.z=-0.14 if p.role=="bench" else 0.0
			if p.zone==0 and p.role=="bench": node.rotation.y=0
			for i in range(2):
				(p.legs[i] as Node3D).rotation.x=1.58
				(p.knees[i] as Node3D).rotation.x=-1.50
				(p.arms[i] as Node3D).rotation.x=0.82 if i==0 and reader else 0.49
		"sleeping":
			shape.rotation=Vector3(0,0,PI*0.5)
			shape.position=Vector3(0.75,0.23,0)
			(p.legs[0] as Node3D).rotation.x=-0.42
			node.rotation.y=PI*0.5
		"talking":
			var partner:=talk_partner(p)
			if not partner.is_empty(): face(node,partner.home)
		"waiting":
			(p.head as Node3D).rotation.y=0.29
		"loitering":
			(p.head as Node3D).rotation.y=0.42
			(p.arms[0] as Node3D).rotation.x=-0.34

	var face_point:=Hangouts.facing(p)
	if face_point!=pos and state!="sleeping": face(node,face_point)

func face(node: Node3D,point: Vector3) -> void:
	var d:=point-node.position
	if d.length_squared()>0.001: node.rotation.y=atan2(-d.x,-d.z)

func talk_partner(p: Dictionary) -> Dictionary:
	for other in people:
		if other.zone==p.zone and other.id!=p.id and other.role=="talk": return other
	return {}

func step_allowed(p: Dictionary,next: Vector3) -> bool:
	if not (ZONES[int(p.zone)].inside as Rect2).grow(0.42).has_point(Vector2(next.x,next.z)): return false
	if game.RoadNetwork.corridor(Vector2(next.x,next.z),-0.15): return false
	var node: Node3D=p.node
	# Use the six local contacts directly as well as the game's broad phase.
	# This also catches a peer who became visible in the current social tick.
	var base: int=int(p.zone)*GUESTS_PER_ZONE
	for id in range(base,base+SLOTS[int(p.zone)].size()):
		var other: Node3D=people[id].node
		if other==node or not other.visible: continue
		var depth:=other.position.distance_squared_to(next)
		if depth<0.56*0.56 and depth<=other.position.distance_squared_to(node.position)+0.00001: return false
	return game.guest_step(node,next)

func begin_gathering(zone: int,kind: String) -> int:
	if zone<0 or zone>=LEGACY_VENUES or gatherings.has(zone): return 0
	var members: Dictionary={}
	var focus: Vector3=ZONES[zone].center
	var visitor_ids: Array=[2,3,5] if zone==1 else ([1,2,3,4] if zone==2 else [2,3,4])
	for p in people:
		if int(p.zone)!=zone or not visitor_ids.has(int(p.slot)) or p.key==held_key or pins.has(p.key) or p.away_until>clock_acc: continue
		for shift in [-1.45,-0.68,0.12,1.0,1.72,-2.13,2.42]:
			var spot:=focus+Vector3(-0.25 if kind!="alley" else 0.05,0,shift)
			if game.RoadNetwork.corridor(Vector2(spot.x,spot.z),-0.15) or not game.walkable(spot) or members.values().any(func(q): return Vector3(q).distance_squared_to(spot)<0.65*0.65): continue
			members[p.key]=spot
			break
	if members.size()>=2: gatherings[zone]={"targets":members,"disperse":false,"until":clock_acc+56.0}
	return members.size()

func end_gathering(zone: int) -> void:
	if gatherings.has(zone):
		gatherings[zone].disperse=true
		gatherings[zone].until=clock_acc+9.0

func gathering_step(p: Dictionary,near: bool,step: float) -> bool:
	if not gatherings.has(p.zone) or p.key==held_key or pins.has(p.key): return false
	var event: Dictionary=gatherings[p.zone]
	if not event.targets.has(p.key): return false
	var node: Node3D=p.node
	var spot: Vector3=p.home if event.disperse else event.targets[p.key]
	if not near: return true
	var moving:=node.position.distance_squared_to(spot)>0.16
	var state: String="walking" if moving else ("standing" if p.homeless else "talking")
	if state!=p.state:
		var original:=node.position
		set_pose(p,state)
		node.position=original
	if moving:
		var proposal:=node.position.move_toward(spot,step*1.3)
		if step_allowed(p,proposal): node.position=proposal
		face(node,spot)
		for i in range(2): (p.legs[i] as Node3D).rotation.x=0.46*sin(clock_acc*6.0+i*PI)
	else:
		face(node,ZONES[int(p.zone)].center)
		if p.state=="talking": (p.arms[1] as Node3D).rotation.x=-0.38+0.26*sin(clock_acc*3.5+float(p.id))
	return true

func tick(dt: float,hour: float,viewer: Vector3,police_approaching:=false) -> void:
	current_hour=hour
	acc+=dt
	clock_acc+=dt
	if acc<THINK_DT: return
	var step:=minf(0.32,acc)
	acc=0.0
	var night:=hour>=20.0 or hour<6.0
	park_pool(viewer)
	for zone in gatherings.keys():
		if clock_acc>=float(gatherings[zone].until): gatherings.erase(zone)
	active_count=0
	nearby_animators=0
	for p in people:
		var node: Node3D=p.node
		var near: bool=node.get_parent()==game and viewer.distance_squared_to(p.home)<ACTIVATE_RANGE*ACTIVATE_RANGE
		# A warned/fined person actually steps away along the plaza, then leaves the
		# active slot temporarily. A detained person is replaced by the custody actor.
		var leaving: float=p.get("leaving_until",0.0)
		if leaving>clock_acc and held_key!=p.key:
			node.visible=near
			if near:
				var lane: Vector3=p.get("leave_direction",Vector3.BACK)
				var step_target:=node.position+lane*(step*1.38)
				if step_allowed(p,step_target):
					node.position=step_target
					face(node,step_target+lane)
				for i in range(2): (p.legs[i] as Node3D).rotation.x=0.48*sin(clock_acc*7.0)*(-1.0 if i==0 else 1.0)
				active_count+=1
			continue
		if p.away_until>clock_acc and held_key!=p.key: near=false
		node.visible=near
		p.viewing=near
		if near and p.away_until<=clock_acc and gathering_step(p,near,step):
			active_count+=1
			nearby_animators+=1
			continue
		if near and police_approaching and p.homeless and p.state in ["sitting","loitering"] and p.key!=held_key and not pins.has(p.key) and posmod(int(p.id)+int(p.cycle),3)==0 and viewer.distance_squared_to(node.position)<20.0:
			set_pose(p,"walking")
			p["settle"]="walking"
			p.until=clock_acc+13.0
		var mutable: bool=p.key!=held_key and not pins.has(p.key)
		if mutable and (p.until<=clock_acc or night!=last_night):
			if p.until<=clock_acc and p.until>0.1: p.cycle+=1
			p.until=clock_acc+22.0+float(posmod(int(p.id)*9,23))
			p.activity=Hangouts.activity(p,night)
			p["settle"]=role_state(p,night)
			if p.settle=="walking":
				set_pose(p,"walking")
		p["private_behavior"]="suspicious" if p.state=="loitering" and p.hidden!="clean" else ""
		if not near: continue
		active_count+=1
		if int(p.key)==held_key or viewer.distance_squared_to(node.position)>ANIMATE_RANGE*ANIMATE_RANGE: continue
		nearby_animators+=1
		var home: Vector3=p.home
		var desired: String=p.get("settle",p.state)
		if mutable and desired!="walking" and node.position.distance_squared_to(home)>0.16:
			if p.state!="walking": set_pose(p,"walking")
			move_activity(p,home,step,1.28)
			continue
		if mutable and desired!=p.state: set_pose(p,desired)
		animate_activity(p,step)
	last_night=night

func move_activity(p: Dictionary,target: Vector3,step: float,speed: float) -> void:
	var node: Node3D=p.node
	var next:=node.position.move_toward(target,step*speed)
	if step_allowed(p,next): node.position=next
	face(node,target)
	var phase:=clock_acc*(8.5 if p.activity in ["jog","garden_jog"] else 6.0)+float(p.id)
	for k in range(2):
		var swing: float=(0.66 if p.activity in ["jog","garden_jog"] else 0.43)*sin(phase)*(-1.0 if k==0 else 1.0)
		(p.legs[k] as Node3D).rotation.x=swing
		(p.arms[k] as Node3D).rotation.x=-swing*0.70

func animate_activity(p: Dictionary,step: float) -> void:
	var node: Node3D=p.node
	var phase:=clock_acc+float(p.id)*0.42
	var arm: Node3D=p.arms[1]
	var head: Node3D=p.head
	if p.state=="walking":
		p.motion+=step*(0.72 if p.activity in ["jog","garden_jog"] else 1.42)
		move_activity(p,Hangouts.movable(p,float(p.motion)),step,Hangouts.pace(p))
	elif p.state not in ["sleeping","sitting"]:
		match String(p.activity):
			"park_chat","bus_chat","yard_chat","lantern_chat":
				if p.state=="talking": arm.rotation.x=0.38+0.28*sin(phase*3.2)
			"stretch":
				arm.rotation.z=-0.30-0.56*maxf(0.0,sin(phase*1.9))
				(p.arms[0] as Node3D).rotation.z=-arm.rotation.z
			"yard_game":
				arm.rotation.x=0.48+0.35*maxf(0.0,sin(phase*3.2))
				(p.rig as Node3D).rotation.x=0.14*maxf(0.0,sin(phase*3.2))
			"stall_sell":
				arm.rotation.x=0.60+0.26*sin(phase*2.5)
			"stall_queue","bus_wait":
				head.rotation.y=0.33*sin(phase*1.3)
			"route_check","quiet_read":
				head.rotation.x=-0.26+0.08*sin(phase*1.6)
			"lantern_picture":
				head.rotation.x=0.06*sin(phase*1.1)
				(p.arms[0] as Node3D).rotation.x=1.35+0.09*sin(phase*1.3)
			_:
				if p.state=="talking": arm.rotation.x=-0.26+0.18*sin(phase*2.8)
	elif p.state=="sitting" and p.activity=="quiet_read":
		head.rotation.x=-0.27+0.04*sin(phase*1.4)
	if p.hidden=="drunk" and p.state in ["walking","standing","loitering"]:
		(p.rig as Node3D).rotation.z=0.115*sin(clock_acc*3.25+float(p.id))

func by_key(key: int) -> Dictionary:
	var id:=key-210000
	return people[id] if id>=0 and id<people.size() else {}

func near_key(viewer: Vector3, shift: int) -> int:
	var best:=-1
	var distance:=4.55*4.55
	for p in people:
		var n: Node3D=p.node
		var d:=viewer.distance_squared_to(n.position)
		if n.visible and d<distance and p.checked!=shift and not game.citizens.already_checked(p.key,shift):
			best=p.key
			distance=d
	return best

func wake(p: Dictionary) -> void:
	if p.state=="sleeping":
		set_pose(p,"standing")
		p["settle"]="standing"
		p.until=clock_acc+18.0

func startle(key: int,origin: Vector3) -> void:
	var guest:=by_key(key)
	if guest.is_empty(): return
	var actor: Node3D=guest.node
	var before:=actor.position
	set_pose(guest,"walking")
	actor.position=before
	guest["leaving_until"]=clock_acc+3.8
	guest["leave_direction"]=Vector3(0,0,1.0 if actor.position.z>=origin.z else -1.0)
	guest.away_until=clock_acc+12.0
	guest.until=guest.away_until

func depart(key: int, shift: int, action: String) -> void:
	var p:=by_key(key)
	if p.is_empty(): return
	p.checked=shift
	if action=="detain":
		p.away_until=clock_acc+35.0
		(p.node as Node3D).visible=false
	elif action=="fine":
		set_pose(p,"walking")
		p["leaving_until"]=clock_acc+2.6
		p["leave_direction"]=Vector3.FORWARD if int(p.slot)%2==0 else Vector3.BACK
		p.away_until=clock_acc+35.0
		p.until=p.away_until
	else:
		set_pose(p,"walking")
		p["settle"]="walking"
		p.until=clock_acc+13.0
