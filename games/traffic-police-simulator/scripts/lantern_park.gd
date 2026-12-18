extends RefCounted
# Eastern park geometry stands on the site of one removed office block.
# Paving and low lanterns are authored objects, no per-frame scripts or lights.
const CENTER := Vector3(126,0.16,-42)
const WALK_IN := Vector3(126,0.16,-10.4)
const AREA := Rect2(98.0,-69.0,56.0,54.0)
const NAME := "Сад фонарей"

static func hosts_block(p: Vector3) -> bool:
	return p.x==CENTER.x and p.z==CENTER.z

static func build(g,art) -> void:
	var grass: Material=art.material(Color("#5c7f6c"),0.94)
	var gold: Material=art.material(Color("#a47547"),0.77)
	var deck: Material=art.material(Color("#ae9e93"),0.93)
	var brick: Material=art.material(Color("#8d625d"),0.93)
	var jade: Material=art.material(Color("#416963"),0.87)
	var basalt: Material=art.material(Color("#4d5970"),0.85)
	var water: Material=art.material(Color("#2d6e83"),0.37,0.07,0.16)
	var liner: Material=art.material(Color("#88aeb1"),0.76)
	var amber: Material=art.material(Color("#ffd093"),0.64,0,0.88)
	var glow: Material=art.material(Color("#8cd4d1"),0.58,0,0.58)
	art.cube(g,Vector3(126,0.06,-42),Vector3(58.0,0.13,59.0),grass)
	# One clear spine from the north-facing sidewalk, joined to the side walkways.
	art.cube(g,Vector3(126,0.155,-22.0),Vector3(5.5,0.10,23.0),deck)
	for x in [114.8,136.4]:
		art.cube(g,Vector3(x,0.155,-42.5),Vector3(4.6,0.10,30.0),deck)
	for z in [-32.0,-53.7]:
		art.cube(g,Vector3(126,0.155,z),Vector3(25.5,0.10,4.25),deck)
	for x in [113.65,115.95,135.20,137.58]:
		for z in range(-56,-28,3):
			art.cube(g,Vector3(x,0.211,z),Vector3(0.18,0.014,1.68),brick)
	# Entrance portal with clear headroom and a pair of low silhouette lanterns.
	for x in [122.45,129.55]:
		art.cube(g,Vector3(x,1.52,-21.7),Vector3(0.68,3.04,0.92),brick)
		art.cube(g,Vector3(x,3.12,-21.7),Vector3(1.13,0.20,1.30),gold)
		art.cube(g,Vector3(x,3.39,-21.7),Vector3(0.53,0.37,0.56),amber)
	art.cube(g,Vector3(126,2.75,-21.65),Vector3(6.85,0.55,0.66),basalt)
	var front:=Label3D.new()
	front.name="LanternGardenGate"
	front.text=NAME.to_upper()
	front.font_size=62
	front.pixel_size=0.007
	front.position=Vector3(126,2.77,-21.28)
	front.modulate=Color("#ffdeac")
	front.outline_size=3
	front.outline_modulate=Color("#312c3d")
	front.visibility_range_end=78.0
	g.add_child(front)
	# Reflecting pool is visual, not traversable; the actual rim collides.
	art.cube(g,Vector3(126,0.24,-42.4),Vector3(8.75,0.15,12.5),water)
	for x in [121.6,130.4]:
		art.cube(g,Vector3(x,0.32,-42.4),Vector3(0.46,0.66,13.0),basalt)
		art.cube(g,Vector3(x,0.67,-42.4),Vector3(0.59,0.12,13.04),liner)
	for z in [-48.90,-35.90]:
		art.cube(g,Vector3(126,0.32,z),Vector3(8.38,0.66,0.46),basalt)
		art.cube(g,Vector3(126,0.67,z),Vector3(8.46,0.12,0.59),liner)
	for f in [Vector3(124.3,0.33,-46.7),Vector3(127.0,0.33,-43.0),Vector3(125.6,0.33,-38.20)]:
		art.oval(g,f,Vector3(1.03,0.05,0.72),jade)
		art.oval(g,f+Vector3(0,0.09,0),Vector3(0.33,0.18,0.27),glow)
	for x in [118.8,133.0]:
		for z in [-51.8,-45.7,-39.6,-33.3]:
			art.cube(g,Vector3(x,0.38,z),Vector3(0.26,0.72,0.26),basalt)
			art.cube(g,Vector3(x,0.83,z),Vector3(0.33,0.21,0.33),amber)
	# Lilac groves on both flanks; trees and planters stay off the path.
	var blossoms: Material=art.material(Color("#a47d97"),0.92)
	var leaf: Material=art.material(Color("#695f80"),0.93)
	for x in [106.7,145.2]:
		for z in [-31,-43,-55]:
			art.cube(g,Vector3(x,0.18,z),Vector3(3.5,0.36,3.7),brick)
			art.taper(g,Vector3(x,1.58,z),0.14,0.24,2.88,gold)
			art.oval(g,Vector3(x,3.55,z),Vector3(3.65,2.78,3.75),leaf)
			art.oval(g,Vector3(x-0.65,3.89,z+0.29),Vector3(2.57,2.13,2.77),blossoms)
	# Western bench seat and eastern opposite seat, not in the route width.
	for x in [117.12,139.50]:
		var z: float=-46.0 if x<120 else -48.0
		art.cube(g,Vector3(x,0.56,z),Vector3(0.78,0.13,2.25),gold)
		art.cube(g,Vector3(x+0.31,0.84,z),Vector3(0.13,0.51,2.25),gold)
		for leg in [-0.84,0.84]: art.cube(g,Vector3(x,0.30,z+leg),Vector3(0.19,0.60,0.16),basalt)
	# Rear gazebo: open-sided, high enough to move beneath, anchored outside routes.
	for x in [122.9,129.1]:
		for z in [-58.8,-64.0]: art.cube(g,Vector3(x,1.45,z),Vector3(0.56,2.90,0.56),brick)
	art.cube(g,Vector3(126,3.04,-61.3),Vector3(7.3,0.31,6.38),basalt)
	for x in [123.5,124.5,125.5,126.5,127.5,128.5]:
		art.cube(g,Vector3(x,3.25,-61.3),Vector3(0.48,0.19,6.54),jade)
	art.cube(g,Vector3(126,0.15,-61.3),Vector3(6.65,0.17,6.2),deck)
	art.cube(g,Vector3(126,2.77,-60.2),Vector3(2.6,0.10,0.20),amber)
