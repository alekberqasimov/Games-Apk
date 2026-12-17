extends RefCounted
# Reusable foot patrol actors; no navigation or physics bodies.
var units: Array[Node3D]=[]
var origins: Array[Vector3]=[]
var phase:=0.0
var accumulator:=0.0
var backup_near:=false

func setup(root: Node3D,art,venues) -> void:
	var uniform: Material=art.material(Color("#293f55"),0.9)
	var skin: Material=art.material(Color("#b89278"),0.9)
	for i in range(6):
		var unit:=Node3D.new()
		root.add_child(unit)
		unit.name="FootPatrol%d"%i
		var origin: Vector3=venues.site_position(i)
		origins.append(origin)
		unit.position=origin
		units.append(unit)
		for mesh in [art.oval(unit,Vector3(0,1.1,0),Vector3(0.5,0.65,0.35),uniform),art.oval(unit,Vector3(0,1.65,0),Vector3(0.26,0.28,0.26),skin),art.cube(unit,Vector3(0,0.45,0),Vector3(0.35,0.65,0.23),uniform)]:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.visibility_range_end=65.0
			mesh.visibility_range_end_margin=5.0

func tick(dt: float,player: Vector3,hour: float,can_walk: Callable,crime) -> void:
	accumulator+=dt
	if accumulator<0.15:
		return
	var step:=minf(accumulator,0.3)
	accumulator=0.0
	phase+=step
	backup_near=false
	var night:=hour<6.0 or hour>=22.0
	for i in range(units.size()):
		var unit:=units[i]
		unit.visible=unit.position.distance_squared_to(player)<4900.0
		var origin:=origins[i]
		var target:=origin+Vector3(sin(phase*0.12+i)*5.0,0,cos(phase*0.12+i)*5.0)
		if crime.active() and unit.position.distance_squared_to(crime.position())<625.0:
			target=crime.position()
			if unit.position.distance_squared_to(target)<16.0:
				backup_near=true
		var next:=unit.position.move_toward(target,step*(1.5 if night else 1.9))
		if bool(can_walk.call(next)):
			var delta:=next-unit.position
			if delta.length_squared()>0.0001:
				unit.rotation.y=atan2(-delta.x,-delta.z)
			unit.position=next
