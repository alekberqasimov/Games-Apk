extends RefCounted
const CitySpace=preload("res://scripts/city_space.gd")
const PatrolVehicle=preload("res://scripts/patrol_vehicle.gd")
const CENTERS := {
	"police":[Vector3(11.13,0.08,-19),Vector3(11.13,0.08,-26)],
	"taxi":[Vector3(-11.13,0.08,-23),Vector3(-11.13,0.08,-32.4)],
	"medical":[Vector3(11.13,0.08,23.5),Vector3(11.13,0.08,30.5)],
	"fire":[Vector3(11.13,0.08,51.5),Vector3(11.13,0.08,58.0)],
	"market":[Vector3(11.13,0.08,-66.7),Vector3(11.13,0.08,-74.1)],
	"cinema":[Vector3(-11.13,0.08,-43.0),Vector3(-11.13,0.08,-54.0)]
}
const APRONS := {
	"police":Rect2(6.2,-31.3,6.6,17.35),
	"taxi":Rect2(-12.8,-37.4,6.6,19.65),
	"medical":Rect2(6.2,18.4,6.6,17.25),
	"fire":Rect2(6.2,46.4,6.6,16.45),
	"cinema":Rect2(-12.8,-58.0,6.6,19.3),
	"market":Rect2(6.2,-78.9,6.6,16.7)
}
const PRIVATE_BAYS := [Vector3(-11.13,.08,19.7),Vector3(-11.13,.08,27.4)]
const PRIVATE_APRON := Rect2(-12.8,15.9,6.6,15.1)
const SLOT_HALF:=Vector2(1.48,2.99)
const LABELS := {"police":"ДПС","taxi":"ТАКСИ","medical":"СКОРАЯ","fire":"ПОЖАРНЫЕ","market":"РЫНОК","cinema":"КИНО"}
var g
var chosen: Dictionary={}
var signs: Dictionary={}

func setup(game) -> void:
	g=game
	for rect in APRONS.values(): g.city_space.add_forecourt(rect)
	g.city_space.add_forecourt(PRIVATE_APRON)

func infrastructure(pos: Vector3,margin:=0.36) -> bool:
	var p:=Vector2(pos.x,pos.z)
	if PRIVATE_APRON.grow(margin).has_point(p): return true
	for rect in APRONS.values():
		if (rect as Rect2).grow(margin).has_point(p): return true
	return false

func private_lamp_offset(pole: Vector3) -> float:
	if not PRIVATE_APRON.grow(.36).has_point(Vector2(pole.x,pole.z)): return 0.0
	var before:=PRIVATE_APRON.position.y-.70-pole.z
	var after:=PRIVATE_APRON.end.y+.70-pole.z
	for dz in ([before,after] if absf(before)<absf(after) else [after,before]):
		var p:=pole+Vector3(0,0,float(dz))
		if not infrastructure(p) and g.RoadNetwork.roadside_clear(p,.15): return float(dz)
	return 0.0

func pose(role: String, index:=0) -> Vector3:
	return CENTERS[role][index]

func yaw(role: String) -> float:
	return PI if pose(role).x<0 else 0.0

func build() -> void:
	var art=g.art
	var surface: Material=art.material(Color("#243847"),0.93)
	var paint: Material=art.material(Color("#a6d7e4"),0.55,0,0.24)
	var stop_mark: Material=art.material(Color("#ffe49b"),0.55,0,0.32)
	for rect in APRONS.values()+[PRIVATE_APRON]:
		var q: Rect2=rect
		var p:=q.get_center()
		art.cube(g,Vector3(p.x,0.103,p.y),Vector3(q.size.x,0.10,q.size.y),surface)
	for role in CENTERS:
		for i in range(CENTERS[role].size()):
			var p:=pose(role,i)
			for direction in [-1,1]:
				art.cube(g,p+Vector3(direction*SLOT_HALF.x,0.101,0),Vector3(0.094,0.022,SLOT_HALF.y*2),paint)
				art.cube(g,p+Vector3(0,0.103,direction*SLOT_HALF.y),Vector3(SLOT_HALF.x*2,0.023,0.105),paint)
			for stripe in range(3):
				art.cube(g,p+Vector3(-0.64+stripe*0.64,0.108,1.94),Vector3(0.31,0.023,0.092),stop_mark)
		var p:=pose(role,0)
		var left:=p.x<0.0
		var marker: Label3D=g.taxi.label3(g,"P · "+String(LABELS[role]),p+Vector3(-1.35 if left else 1.35,1.92,-2.8),0.0058,Color("#c4f1ff"))
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.visibility_range_end=52.0
		signs[role]=marker

	for p in PRIVATE_BAYS:
		for direction in [-1,1]:
			art.cube(g,p+Vector3(direction*SLOT_HALF.x,0.106,0),Vector3(.085,.02,SLOT_HALF.y*2),paint)
			art.cube(g,p+Vector3(0,.106,direction*SLOT_HALF.y),Vector3(SLOT_HALF.x*2,.02,.098),paint)
		art.cube(g,p+Vector3(0,.107,1.89),Vector3(1.08,.019,.11),stop_mark)
	var tag: Label3D=g.taxi.label3(g,"P · ВЫДАЧА",Vector3(-11.42,2.44,24.9),.0048,Color("#dec2ff"))
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.visibility_range_end=34.0

func fits_private_pose(p: Vector3,angle: float) -> bool:
	for point in PRIVATE_BAYS:
		if fits_pose(p,angle,PatrolVehicle.HALF_WIDTH,PatrolVehicle.HALF_LENGTH,point): return true
	return false

func private_parked(car) -> bool:
	for point in PRIVATE_BAYS:
		if fits(car,point): return true
	return false

func fits_pose(p: Vector3,angle: float,w: float,l: float,center: Vector3) -> bool:
	if not p.is_finite() or not is_finite(angle) or absf(p.y-center.y)>0.45: return false
	if absf(cos(angle))<0.955: return false
	var lateral:=absf(cos(angle))*w+absf(sin(angle))*l
	var longitudinal:=absf(sin(angle))*w+absf(cos(angle))*l
	return absf(p.x-center.x)+lateral<SLOT_HALF.x and absf(p.z-center.z)+longitudinal<SLOT_HALF.y

func fits(car,center: Vector3) -> bool:
	return absf(car.speed)<=0.42 and fits_pose(car.position,car.rotation.y,car.hull_width,car.hull_length,center)

func parked(role: String,car) -> bool:
	if not CENTERS.has(role): return false
	for p in CENTERS[role]:
		if fits(car,p): return true
	return false

func find_free(role: String, ignore: Node3D=null) -> Vector3:
	for p in CENTERS[role]:
		if not g.patrol_car.road_clear(p,yaw(role)): continue
		var free:=true
		for other in g.drive_obstacles+g.parked_bodies:
			if not is_instance_valid(other) or not other.visible or other==ignore or other==g.patrol_car: continue
			if g.patrol_car.overlaps(p,yaw(role),other): free=false;break
		if not free: continue
		for body in g.population.bodies+g.moving_contacts:
			if body.visible and CitySpace.vehicle_person(p,yaw(role),body.position): free=false;break
		if free: return p
	return Vector3.INF
