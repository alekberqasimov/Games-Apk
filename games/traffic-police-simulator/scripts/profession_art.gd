extends RefCounted
# Role silhouettes share the same animated rig and collision envelope.
const PALETTES := {
	"none":[Color("#556877"),Color("#30393f"),Color("#a7a199")],
	"police":[Color("#263e57"),Color("#202e44"),Color("#adbfd4")],
	"taxi":[Color("#a37435"),Color("#3e4050"),Color("#eab866")],
	"medical":[Color("#137778"),Color("#1e4451"),Color("#abefe2")],
	"fire":[Color("#98643d"),Color("#493c38"),Color("#ffb866")]
}
var details: Dictionary={}
var profile: Dictionary={}

func build(g) -> void:
	var art=g.art
	var root: Node3D=g.officer
	for role in PALETTES:
		var group:=Node3D.new()
		group.name="Uniform_"+role
		root.add_child(group)
		details[role]=group
		var palette: Array=PALETTES[role]
		var paint: Material=art.material(palette[0],0.86)
		var dark: Material=art.material(palette[1],0.86)
		var lit: Material=art.material(palette[2],0.52,0,0.44 if role!="police" else 0.15)
		var a:=0.255 if role=="fire" else 0.217
		art.cube(group,Vector3(0,1.17,0.129),Vector3(a*2,0.44,0.11),paint)
		art.cube(group,Vector3(0,1.15,-0.132),Vector3(a*2,0.39,0.112),paint)
		art.cube(group,Vector3(0,1.15,-0.195),Vector3(0.018,0.36,0.012),dark)
		for side in [-1,1]:
			var x:=float(side)*0.135
			var seam: Node3D=art.cube(group,Vector3(x*0.68,1.36,-0.13),Vector3(0.13,0.035,0.145),dark)
			seam.rotation.y=float(side)*0.29
			art.cube(group,Vector3(x,1.13,-0.196),Vector3(0.13,0.094,0.032),dark)
			art.cube(group,Vector3(x,1.175,-0.212),Vector3(0.13,0.022,0.022),lit)
		if role=="police":
			art.cube(group,Vector3(0.15,1.28,-0.202),Vector3(0.11,0.042,0.024),lit)
			art.cube(group,Vector3(0,1.241,0.195),Vector3(0.30,0.048,0.026),lit)
		else:
			var headband: Material=art.material(palette[0].lightened(0.2),0.73)
			art.taper(group,Vector3(0,1.81,0),0.153,0.158,0.081,headband)
			match role:
				"none":
					art.oval(group,Vector3(0,1.797,0.022),Vector3(0.272,0.102,0.24),dark)
					art.cube(group,Vector3(0,1.041,0.198),Vector3(0.25,0.19,0.07),dark)
				"taxi":
					art.oval(group,Vector3(0,1.83,-0.014),Vector3(0.31,0.145,0.30),paint)
					art.oval(group,Vector3(0,1.78,-0.16),Vector3(0.237,0.026,0.19),dark)
					art.cube(group,Vector3(0.0,1.813,-0.16),Vector3(0.067,0.027,0.013),lit)
					art.cube(group,Vector3(0.15,1.385,-0.042),Vector3(0.067,0.026,0.12),lit)
				"medical":
					art.oval(group,Vector3(0,1.82,0.022),Vector3(0.319,0.12,0.31),dark)
					art.cube(group,Vector3(0,1.15,0.20),Vector3(0.09,0.25,0.035),lit)
					art.cube(group,Vector3(0,1.15,0.20),Vector3(0.25,0.083,0.035),lit)
					art.cube(group,Vector3(0.21,0.78,0.10),Vector3(0.12,0.15,0.12),dark)
				"fire":
					art.oval(group,Vector3(0,1.865,0.008),Vector3(0.351,0.247,0.346),lit)
					art.oval(group,Vector3(0,1.798,-0.015),Vector3(0.421,0.051,0.444),paint)
					art.cube(group,Vector3(0,1.78,0.135),Vector3(0.25,0.126,0.059),dark)
					art.cube(group,Vector3(0,1.10,0.215),Vector3(0.29,0.35,0.144),dark)
					for side in [-1,1]:
						art.taper(group,Vector3(float(side)*0.093,1.10,0.318),0.065,0.065,0.34,lit)
			for z in [-0.208,0.208]:
				art.cube(group,Vector3(0,1.005,z),Vector3(0.47,0.043,0.021),lit)
		group.visible=role=="police"

func change(g,which: String) -> void:
	var palette: Array=PALETTES[which]
	var art=g.art
	for role in details: details[role].visible=role==which
	for node in g.role_jacket: node.material_override=art.material(palette[0],0.89)
	for node in g.role_trousers: node.material_override=art.material(palette[1],0.93)
	for node in g.police_only_avatar: node.visible=which=="police"
	for marks in g.rank_marks: marks.visible=which=="police"
	g.refresh_uniform()

static func coachwork(g, car, role: String) -> void:
	if car.bike_mode: return
	# Wrap inherited shell in trim within the existing 4.5 x 2.1 m collision footprint.
	var art=g.art
	var chassis: Node3D=car.chassis
	if chassis.has_meta("coachwork"): return
	chassis.set_meta("coachwork",true)
	var dark: Material=art.material(Color("#192d40"),0.55,0.47)
	var silver: Material=art.material(Color("#abc3cc"),0.48,0.48)
	var daytime: Material=art.material(Color("#c9f0ff"),0.36,0,0.58)
	var tail: Material=art.material(Color("#ed5361"),0.38,0,0.65)
	var accent: Material=art.material(PALETTES[role][2],0.48,0.16,0.33)
	art.cube(chassis,Vector3(0,0.56,-2.204),Vector3(1.37,0.155,0.067),dark)
	art.cube(chassis,Vector3(0,0.64,-2.243),Vector3(0.87,0.037,0.022),silver)
	art.cube(chassis,Vector3(0,0.56,2.203),Vector3(1.33,0.12,0.060),dark)
	for side in [-1.0,1.0]:
		art.cube(chassis,Vector3(side*0.72,0.64,-2.118),Vector3(0.30,0.054,0.055),daytime)
		art.cube(chassis,Vector3(side*0.68,0.69,2.139),Vector3(0.34,0.053,0.055),tail)
		art.cube(chassis,Vector3(side*0.929,0.393,0.1),Vector3(0.056,0.071,1.77),dark)
		art.cube(chassis,Vector3(side*0.948,0.445,-0.62),Vector3(0.02,0.035,0.55),accent)
		for i in range(3):
			var rib: Node3D=art.cube(chassis,Vector3(side*(0.33+i*0.11),0.61,2.153),Vector3(0.082,0.036,0.039),accent)
			rib.rotation.z=side*0.30
	if role=="police":
		art.cube(chassis,Vector3(0,0.826,-1.61),Vector3(0.47,0.028,0.39),dark)
		art.cube(chassis,Vector3(0,0.845,-1.61),Vector3(0.22,0.028,0.087),accent)
	if role=="taxi":
		for j in range(4):
			art.cube(chassis,Vector3(-0.26+j*0.17,0.824,-1.70),Vector3(0.15,0.024,0.13),accent if j%2==0 else dark)
