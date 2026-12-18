extends RefCounted
const HOSPITAL := Vector3(8.4,0.16,23)
const FIRE_STATION := Vector3(8.4,0.16,52)
const SERVICE_ROLES := ["medical","fire"]
const CYAN := Color("#80f1e5")
const CORAL := Color("#ff9570")
var smoke: Node3D
var stands: Dictionary={}

func base(role: String) -> Vector3:
	return HOSPITAL if role=="medical" else FIRE_STATION

func curb(role: String) -> Vector3:
	var p:=base(role)
	p.x=7.5
	p.y=0.08
	return p

func name_for(role: String) -> String:
	return "Городская больница" if role=="medical" else "Пожарное депо № 2"

func accent_for(role: String) -> Color:
	return CYAN if role=="medical" else CORAL

func truck_paint(role: String) -> Color:
	return Color("#e6efed") if role=="medical" else Color("#b53536")

func plates(role: String) -> String:
	return "MED 02" if role=="medical" else "FIRE 02"

func icon(art, root: Node3D, p: Vector3, role: String, mat: Material) -> void:
	if role=="medical":
		art.cube(root,p,Vector3(0.13,1.36,0.39),mat)
		art.cube(root,p,Vector3(0.13,0.39,1.36),mat)
	else:
		var lo: Node3D=art.cube(root,p+Vector3(0,-0.08,-0.25),Vector3(0.14,1.17,0.38),mat)
		lo.rotation.x=0.47
		var hi: Node3D=art.cube(root,p+Vector3(0,-0.08,0.25),Vector3(0.14,1.17,0.38),mat)
		hi.rotation.x=-0.47
		art.cube(root,p+Vector3(0,-0.30,0),Vector3(0.14,0.28,0.73),mat)

func build_facade(g, helper, role: String) -> void:
	var art=g.art
	var medical:=role=="medical"
	var z:=base(role).z
	var y:=7.5 if medical else 6.3
	var wall: Material=art.material(Color("#26525c") if medical else Color("#603e47"),0.86)
	var trim: Material=art.material(Color("#152936"),0.8)
	var glass: Material=art.material(Color("#648991"),0.42)
	var lit: Material=art.material(accent_for(role),0.49,0,0.8)
	var warm: Material=art.material(Color("#ffdb97"),0.5,0,0.62)
	art.cube(g,Vector3(21,y*0.5,z),Vector3(16,y,16),wall)
	art.cube(g,Vector3(21,y+0.1,z),Vector3(16.4,0.2,16.4),trim)
	art.cube(g,Vector3(21,y+0.35,z),Vector3(12,0.30,15),wall)
	art.cube(g,Vector3(12.0,3.15,z),Vector3(2.2,0.28,15.8),trim)
	art.cube(g,Vector3(10.87,3.14,z),Vector3(0.1,0.10,15.7),lit)
	art.cube(g,Vector3(12.83,4.10,z),Vector3(0.27,1.31,15.50),trim)
	helper.label3(g,"ГОРОДСКАЯ БОЛЬНИЦА" if medical else "ПОЖАРНОЕ ДЕПО  № 2",Vector3(12.66,4.13,z+0.6),0.011,accent_for(role),-PI/2)
	icon(art,g,Vector3(12.60,y-1.15,z-6.4),role,lit)
	for i in range(4 if medical else 3):
		var zz:=z-5.75+float(i)*(3.8 if medical else 5.7)
		art.cube(g,Vector3(12.94,1.53,zz),Vector3(0.17,2.7,3.4 if medical else 4.2),trim)
		art.cube(g,Vector3(12.82,1.53,zz),Vector3(0.12,2.38,3.12 if medical else 3.98),glass if medical else wall)
		if medical:
			art.cube(g,Vector3(12.72,1.52,zz),Vector3(0.11,2.22,0.075),trim)
			art.cube(g,Vector3(12.72,2.06,zz),Vector3(0.11,0.08,3.0),warm)
			art.cube(g,Vector3(12.93,5.77,zz),Vector3(0.14,0.65,2.6),warm if i%2==0 else glass)
		else:
			for j in range(4):
				art.cube(g,Vector3(12.72,0.72+j*0.39,zz),Vector3(0.11,0.047,3.93),trim)
			helper.label3(g,"0%d"%(i+1),Vector3(12.65,2.41,zz),0.006,Color("#ffe4c0"),-PI/2)
	# Wall-mounted desk beacon: keep both marked exits physically clear.
	art.cube(g,Vector3(12.68,0.76,z-2),Vector3(0.22,1.50,0.24),trim)
	art.cube(g,Vector3(12.68,1.51,z-2),Vector3(0.32,0.19,0.55),lit)
	art.cube(g,Vector3(8.95,0.158,z),Vector3(0.26,0.019,5.6),lit)
	for end in [-1,1]:
		art.cube(g,Vector3(9.46,0.158,z+end*2.74),Vector3(1.18,0.019,0.16),lit)

func dress_truck(g, root: Node3D, role: String) -> void:
	var art=g.art
	var medical:=role=="medical"
	var paint: Material=art.material(truck_paint(role),0.6)
	var stripe: Material=art.material(Color("#258c88") if medical else Color("#ffd177"),0.63)
	var steel: Material=art.material(Color("#8ea8af"),0.68)
	art.cube(root,Vector3(0.0,1.49,0.92),Vector3(1.78,1.23,2.25),paint)
	var seam: Material=art.material(Color("#34485a"),0.55,0.43)
	art.cube(root,Vector3(0,2.08,0.92),Vector3(1.80,0.10,2.28),seam)
	art.cube(root,Vector3(0,1.04,2.06),Vector3(1.12,0.55,0.052),seam)
	art.cube(root,Vector3(0,1.04,2.098),Vector3(1.03,0.46,0.042),paint)
	art.cube(root,Vector3(0,1.67,2.061),Vector3(0.023,1.02,0.031),seam)
	for side in [-1,1]:
		art.cube(root,Vector3(side*0.895,1.17,0.91),Vector3(0.016,0.14,2.19),stripe)
		if medical:
			art.cube(root,Vector3(side*0.90,1.63,0.72),Vector3(0.028,0.48,0.115),stripe)
			art.cube(root,Vector3(side*0.90,1.63,0.72),Vector3(0.028,0.115,0.48),stripe)
		else:
			for j in range(4):
				art.cube(root,Vector3(side*0.90,1.57,0.38+j*0.36),Vector3(0.03,0.48,0.29),steel)
	art.cube(root,Vector3(0,1.20,2.06),Vector3(1.72,0.15,0.024),stripe)
	if not medical:
		for rail in [-1,1]:
			art.cube(root,Vector3(rail*0.29,2.12,0.89),Vector3(0.075,0.08,1.96),steel)
		for rung in range(6):
			art.cube(root,Vector3(0,2.13,0.06+float(rung)*0.32),Vector3(0.52,0.05,0.055),steel)

func build(g) -> void:
	for role in SERVICE_ROLES:
		var standby:=Node3D.new()
		standby.position=g.parking.pose(role)
		standby.rotation.y=g.parking.yaw(role)
		g.add_child(standby)
		g.art.make_vehicle(standby,truck_paint(role),1,false,plates(role))
		dress_truck(g,standby,role)
		g.art.optimize_civilian(standby)
		stands[role]=standby
		g.parked_bodies.append(standby)
	smoke=Node3D.new()
	g.add_child(smoke)
	var material: Material=g.art.material(Color("#8d98a6"),0.96)
	for i in range(5):
		g.art.oval(smoke,Vector3(0.15+sin(float(i)*2)*0.19,0.48+i*0.52,0.0),Vector3(0.62+i*0.19,0.66+i*0.21,0.6+i*0.13),material)
	smoke.visible=false

func primary_smoke_point(target: Vector3) -> Vector3:
	return target+Vector3(1.48 if target.x>0.0 else -1.48,0,1.52)

func sync(g, helper) -> void:
	for role in SERVICE_ROLES:
		stands[role].visible=not helper.active() or helper.role!=role or not helper.vehicle_checked_out
	smoke.visible=helper.allowed(g) and helper.role=="fire" and helper.phase in ["pickup","working"]
	if smoke.visible:
		smoke.position=primary_smoke_point(helper.target())
		smoke.scale=Vector3.ONE
