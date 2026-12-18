extends RefCounted
# Separate walkable station interior. Local collision rectangles match the furniture.
const ORIGIN := Vector3(310,0,0)
const ENTRY := Vector3(310,0.16,6.6)
const ZONES := [
	{"name":"Рапорт и аттестация","point":Vector3(-7.5,0,-3.0),"action":"Подать рапорт · звание"},
	{"name":"Диспетчерская","point":Vector3(0,0,-3.0),"action":"Журнал вызовов"},
	{"name":"Раздевалка","point":Vector3(7.5,0,-3.0),"action":"Сменить жилет"}
]
var root: Node3D
var obstacles: Array[Rect2]=[]

func block(art,parent: Node3D,pos: Vector3,dimensions: Vector3,material: Material) -> void:
	art.cube(parent,pos,dimensions,material)
	obstacles.append(Rect2(Vector2(pos.x-dimensions.x*0.5,pos.z-dimensions.z*0.5),Vector2(dimensions.x,dimensions.z)).grow(0.28))

func add_room_sign(parent: Node3D,where: Vector3,value: String) -> void:
	var l:=Label3D.new()
	l.position=where
	l.text=value
	l.font_size=64
	l.pixel_size=0.008
	l.modulate=Color("#f0f4fa")
	parent.add_child(l)

func build(parent: Node3D,art) -> void:
	root=Node3D.new()
	root.name="StationInterior"
	root.position=ORIGIN
	parent.add_child(root)
	var floor_mat: Material=art.stone_mat
	var wall: Material=art.material(Color("#d7dee1"),0.85)
	var navy: Material=art.material(Color("#28465f"),0.8)
	var steel: Material=art.material(Color("#73808a"),0.6)
	var wood: Material=art.material(Color("#977a5d"),0.8)
	var screen: Material=art.material(Color("#28577a"),0.25,0.0,0.5)
	art.cube(root,Vector3(0,-0.10,0),Vector3(24,0.20,16),floor_mat)
	for x in [-12.0,12.0]:
		art.cube(root,Vector3(x,1.75,0),Vector3(0.22,3.5,16),wall)
	art.cube(root,Vector3(0,1.75,-8),Vector3(24,3.5,0.22),wall)
	art.cube(root,Vector3(-7.0,1.75,8),Vector3(10,3.5,0.22),wall)
	art.cube(root,Vector3(7.0,1.75,8),Vector3(10,3.5,0.22),wall)
	for x in [-4.0,4.0]:
		block(art,root,Vector3(x,1.65,-3.1),Vector3(0.22,3.3,9.6),wall)
		art.cube(root,Vector3(x,0.16,-3.1),Vector3(0.28,0.32,9.6),navy)
	for x in [-8.0,0.0,8.0]:
		art.cube(root,Vector3(x,3.22,-5.0),Vector3(6.9,0.40,0.15),navy)
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(x,3.05,-0.5)
		lamp.omni_range=11.5
		lamp.light_energy=1.0
		lamp.shadow_enabled=false
		root.add_child(lamp)
	# Work areas: desks, terminals, lockers and benches.
	for x in [-8.0,0.0]:
		block(art,root,Vector3(x,0.58,-5.9),Vector3(3.5,1.16,1.45),wood)
		for side in [-0.85,0.85]:
			art.cube(root,Vector3(x+side,1.52,-6.35),Vector3(1.24,0.72,0.12),screen)
			art.cube(root,Vector3(x+side,1.20,-6.33),Vector3(0.13,0.24,0.22),steel)
		block(art,root,Vector3(x,0.45,-4.55),Vector3(0.82,0.90,0.78),navy)
	for x in [5.2,6.55,7.9,9.25,10.6]:
		block(art,root,Vector3(x,1.18,-7.15),Vector3(1.20,2.36,1.05),steel)
		art.cube(root,Vector3(x+0.35,1.25,-6.60),Vector3(0.10,0.35,0.07),navy)
	block(art,root,Vector3(8,0.32,-5.15),Vector3(4.2,0.64,0.72),wood)
	# In-world floor wayfinding and signs.
	for i in range(ZONES.size()):
		var z: Dictionary=ZONES[i]
		var pt: Vector3=z["point"]
		art.cube(root,pt+Vector3(0,0.014,0),Vector3(2.8,0.028,2.0),navy)
		add_room_sign(root,Vector3(pt.x,2.78,-7.82),String(z["name"]))
	art.cube(root,Vector3(0,0.015,6.5),Vector3(3.6,0.03,1.8),navy)
	add_room_sign(root,Vector3(0,2.7,7.75),"ВЫХОД")
	root.visible=false

func walkable(pos: Vector3) -> bool:
	var q:=Vector2(pos.x-ORIGIN.x,pos.z-ORIGIN.z)
	if absf(q.x)>11.55 or absf(q.y)>7.55:
		return false
	for rect in obstacles:
		if rect.has_point(q):
			return false
	return true

func zone(pos: Vector3) -> int:
	var local:=pos-ORIGIN
	local.y=0.0
	for i in range(ZONES.size()):
		if local.distance_to(ZONES[i]["point"])<2.4:
			return i
	return -1

func at_exit(pos: Vector3) -> bool:
	return pos.distance_to(ENTRY)<2.5
