extends RefCounted
const PatrolDoors=preload("res://scripts/patrol_doors.gd")
# Original procedural geometry and tile textures, no third-party art.
var palette: Dictionary = {}
var mesh_cache: Dictionary = {}
var tile_cache: Dictionary = {}
var batch_original := 0
var batch_renderers := 0
var junction_instances:=0
var junction_batches:=0
var road_mat: StandardMaterial3D
var paint_materials: Dictionary={}
const ASPHALT_DRY := Color("#626a70")
const ASPHALT_WET := Color("#454e56")
var stone_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var wall_mats: Array[StandardMaterial3D] = []
var window_mat: StandardMaterial3D

func material(color: Color, rough: float=0.8, metal: float=0.0, glow: float=0.0) -> StandardMaterial3D:
	var key: String=color.to_html()+":%.2f:%.2f:%.2f"%[rough,metal,glow]
	if palette.has(key):
		return palette[key] as StandardMaterial3D
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=rough
	m.metallic=metal
	if glow>0.0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=glow
	palette[key]=m
	return m

func texture_tile(kind: String) -> Texture2D:
	if tile_cache.has(kind):
		return tile_cache[kind] as Texture2D
	var img:=Image.create(128,128,false,Image.FORMAT_RGB8)
	var random:=RandomNumberGenerator.new()
	random.seed=19761+kind.length()*531
	for y in range(128):
		for x in range(128):
			var grain:=random.randf_range(-0.075,0.075)
			var shade:=0.74+grain
			match kind:
				"asphalt":
					shade=0.71+grain+sin(float(x)*0.19+sin(float(y)*0.31))*0.018
					if random.randf()<0.035:
						shade+=0.14
				"paving":
					var tx:=posmod(x+(32 if (y/32)%2==1 else 0),64)
					var ty:=posmod(y,32)
					shade=0.50+grain if tx<2 or ty<2 else 0.88+grain*0.6
				"masonry":
					var tx:=posmod(x+(32 if (y/32)%2==1 else 0),64)
					var ty:=posmod(y,32)
					shade=0.75+grain if tx<1 or ty<1 else 0.95+grain*0.45
				"grass":
					shade=0.83+grain*1.5
			img.set_pixel(x,y,Color(shade,shade,shade))
	img.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(img)
	tile_cache[kind]=tex
	return tex

func tiled(kind: String, tint: Color, scale_value: float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.albedo_texture=texture_tile(kind)
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*scale_value
	m.uv1_triplanar_sharpness=12.0
	m.roughness=0.95
	return m

func prepare() -> void:
	road_mat=tiled("asphalt",ASPHALT_DRY,0.65)
	road_mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	road_mat.metallic_specular=0.0
	stone_mat=tiled("paving",Color("#c7b9a4"),0.75)
	grass_mat=tiled("grass",Color("#82936c"),0.55)
	for color in [Color("#dcc8ac"),Color("#c5b29b"),Color("#c9cecb"),Color("#b9a69a"),Color("#d2d0bd")]:
		wall_mats.append(tiled("masonry",color,0.52))
	window_mat=material(Color("#526a78"),0.24,0.12)

func mesh_node(parent: Node3D, shape: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=m
	n.position=pos
	parent.add_child(n)
	return n

func cube(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var key: String="box:%.3f:%.3f:%.3f"%[size.x,size.y,size.z]
	var shape: BoxMesh
	if mesh_cache.has(key):
		shape=mesh_cache[key] as BoxMesh
	else:
		shape=BoxMesh.new()
		shape.size=size
		mesh_cache[key]=shape
	return mesh_node(parent,shape,pos,m)

# Group only the fixed parts of one junction at a time. A changing signal
# lens remains its own object, and offscreen intersections can still be culled.
func fixed_group(parent: Node3D,mesh: Mesh,m: Material,poses: Array[Transform3D],shadows: bool=true) -> MultiMeshInstance3D:
	var parts:=MultiMesh.new()
	parts.transform_format=MultiMesh.TRANSFORM_3D
	parts.mesh=mesh
	parts.instance_count=poses.size()
	for i in range(poses.size()):
		parts.set_instance_transform(i,poses[i])
	var group:=MultiMeshInstance3D.new()
	group.multimesh=parts
	group.material_override=m
	group.set_meta("junction_parts",true)
	if not shadows:
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	junction_instances+=poses.size()
	junction_batches+=1
	return group

func crosswalk(root: Node3D,x: float,z: float) -> void:
	if not mesh_cache.has("crosswalk"):
		var tile:=BoxMesh.new()
		tile.size=Vector3(0.92,0.022,2.25)
		mesh_cache["crosswalk"]=tile
	var poses: Array[Transform3D]=[]
	for i in range(8):
		poses.append(Transform3D(Basis.IDENTITY,Vector3(x-6.3+float(i)*1.8,0.125,z)))
	fixed_group(root,mesh_cache["crosswalk"],road_paint(Color("#e9e7dd")),poses,false)

func signal_hardware(root: Node3D,mounts: Dictionary,pole_paint: Material,case_paint: Material) -> void:
	var pole:=CylinderMesh.new()
	pole.top_radius=0.09
	pole.bottom_radius=0.09
	pole.height=3.6
	pole.radial_segments=12
	var housing:=BoxMesh.new()
	housing.size=Vector3(0.53,1.10,0.36)
	var socket:=SphereMesh.new()
	socket.radius=0.5
	socket.height=1.0
	socket.radial_segments=16
	socket.rings=8
	var dark:=material(Color("#232b2d"),0.35)
	for positions in mounts.values():
		var posts: Array[Transform3D]=[]
		var boxes: Array[Transform3D]=[]
		var sockets: Array[Transform3D]=[]
		for mount: Transform3D in positions:
			posts.append(mount.translated_local(Vector3(0,1.8,0)))
			boxes.append(mount.translated_local(Vector3(0,3.72,0)))
			for y in [3.38,3.73,4.08]:
				sockets.append(mount*Transform3D(Basis.from_scale(Vector3(0.28,0.28,0.10)),Vector3(0,y,0.20)))
		fixed_group(root,pole,pole_paint,posts)
		fixed_group(root,housing,case_paint,boxes)
		fixed_group(root,socket,dark,sockets)

func road_paint(color: Color) -> StandardMaterial3D:
	var key:=color.to_html()
	if not paint_materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.roughness=1.0
		m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		paint_materials[key]={"material":m,"base":color}
	return paint_materials[key]["material"]

func road_mark(root: Node3D,pos: Vector3,dims: Vector3,color: Color) -> MeshInstance3D:
	# Raise paint above overlapping asphalt and avoid shadow/depth interference.
	var corrected:=pos
	corrected.y=maxf(0.118,pos.y)
	var width:=dims
	width.y=maxf(0.022,dims.y)
	var node:=cube(root,corrected,width,road_paint(color))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func update_road_surface(daylight: float,wetness: float) -> void:
	road_mat.albedo_color=ASPHALT_DRY.lerp(ASPHALT_WET,wetness)
	road_mat.roughness=lerpf(0.96,0.78,wetness)
	for record in paint_materials.values():
		var base: Color=record["base"]
		var m: StandardMaterial3D=record["material"]
		m.albedo_color=base.lerp(Color("#aeb7bf") if base.r-base.b<0.1 else Color("#9c906f"),(1.0-daylight)*0.52)

func oval(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var key: String="sphere:%.3f:%.3f:%.3f"%[size.x,size.y,size.z]
	var shape: SphereMesh
	if mesh_cache.has(key):
		shape=mesh_cache[key] as SphereMesh
	else:
		shape=SphereMesh.new()
		shape.radius=0.5
		shape.height=1.0
		shape.radial_segments=16
		shape.rings=8
		mesh_cache[key]=shape
	var n:=mesh_node(parent,shape,pos,m)
	n.scale=size
	return n

func taper(parent: Node3D,pos: Vector3, top: float,bottom: float,height: float,m: Material) -> MeshInstance3D:
	var key: String="taper:%.3f:%.3f:%.3f"%[top,bottom,height]
	var shape: CylinderMesh
	if mesh_cache.has(key):
		shape=mesh_cache[key] as CylinderMesh
	else:
		shape=CylinderMesh.new()
		shape.top_radius=top
		shape.bottom_radius=bottom
		shape.height=height
		shape.radial_segments=16
		mesh_cache[key]=shape
	return mesh_node(parent,shape,pos,m)

# Generate bevelled closed hulls from longitudinal cross-sections.
# Profiles are z, half-width, bottom y, top y, corner bevel.
func cross_section(v: Vector4, bevel: float) -> PackedVector3Array:
	var z:=v.x
	var w:=v.y
	var lo:=v.z
	var hi:=v.w
	var b:=minf(bevel,minf(w*0.3,(hi-lo)*0.4))
	return PackedVector3Array([Vector3(-w+b,lo,z),Vector3(w-b,lo,z),Vector3(w,lo+b,z),Vector3(w,hi-b,z),Vector3(w-b,hi,z),Vector3(-w+b,hi,z),Vector3(-w,hi-b,z),Vector3(-w,lo+b,z)])

func triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	# Godot front-facing winding is clockwise.
	var n: Vector3=(c-a).cross(b-a).normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)

func loft(key: String, sections: Array[Vector4], bevel: float) -> ArrayMesh:
	if mesh_cache.has(key):
		return mesh_cache[key] as ArrayMesh
	var rings: Array[PackedVector3Array]=[]
	for v in sections:
		rings.append(cross_section(v,bevel))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings.size()-1):
		for j in range(8):
			var k: int=(j+1)%8
			var a: Vector3=rings[r][j]
			var b: Vector3=rings[r][k]
			var c: Vector3=rings[r+1][k]
			var d: Vector3=rings[r+1][j]
			triangle(st,a,d,c)
			triangle(st,a,c,b)
	var front: PackedVector3Array=rings[0]
	var back: PackedVector3Array=rings.back()
	for j in range(1,7):
		triangle(st,front[0],front[j],front[j+1])
		triangle(st,back[0],back[j+1],back[j])
	var shape:=st.commit()
	mesh_cache[key]=shape
	return shape

func make_vehicle(root: Node3D, color: Color, style: int, police: bool, plate: String,animated: bool=false,taxi_livery: bool=false,private_livery: bool=false) -> void:
	style=clampi(style,0,2)
	var body: Node3D=root
	var rigs: Array[Node3D]=[]
	if animated:
		body=Node3D.new()
		body.name="ChassisVisual"
		root.add_child(body)
		root.set_meta("chassis",body)
	var paint:=material(color,0.32,0.14)
	var glass:=material(Color("#344e62"),0.18,0.18)
	var rubber:=material(Color("#20262a"),0.94)
	var alloy:=material(Color("#b0b8bd"),0.32,0.55)
	var trim:=material(Color("#303b42"),0.66)
	var chrome:=material(Color("#c4ccd0"),0.25,0.55)
	var tall:=0.23 if style==1 else 0.0
	var rear:=1.73 if style==1 else (1.58 if style==2 else 0.87)
	var hinged:=police and animated
	if hinged and style==0:
		rear=1.35
	var body_profile: Array[Vector4]=[
		Vector4(-2.16,0.76,0.43,0.78+tall*0.5),
		Vector4(-1.94,0.89,0.35,0.90+tall*0.5),
		Vector4(-0.72,0.91,0.34,0.96+tall*0.5),
		Vector4(0.76,0.91,0.34,0.96+tall*0.5),
		Vector4(1.93,0.86,0.37,0.93+tall*0.5),
		Vector4(2.16,0.77,0.44,0.79+tall*0.5)]
	if hinged:
		var hood: Array[Vector4]=[body_profile[0],body_profile[1],Vector4(-0.915,0.91,0.34,0.955+tall*0.5)]
		var trunk: Array[Vector4]=[Vector4(0.988,0.91,0.34,0.955+tall*0.5),body_profile[4],body_profile[5]]
		mesh_node(body,loft("hood%d"%style,hood,0.09),Vector3.ZERO,paint)
		mesh_node(body,loft("trunk%d"%style,trunk,0.09),Vector3.ZERO,paint)
		var doors:=PatrolDoors.new()
		doors.build(self,body,paint,tall,style,taxi_livery,private_livery)
		root.set_meta("doors",doors)
	else:
		mesh_node(body,loft("body%d"%style,body_profile,0.11),Vector3.ZERO,paint)
	var cabin_profile: Array[Vector4]=[
		Vector4(-0.99,0.76,0.86+tall*0.5,1.03+tall),
		Vector4(-0.40,0.69,0.87+tall*0.5,1.48+tall),
		Vector4(rear-0.46,0.68,0.87+tall*0.5,1.48+tall),
		Vector4(rear,0.76,0.86+tall*0.5,1.02+tall)]
	if hinged:
		var windshield: Array[Vector4]=[cabin_profile[0],cabin_profile[1]]
		var tail_window: Array[Vector4]=[Vector4(0.96,0.68,0.87+tall*0.5,1.48+tall),cabin_profile[3]]
		if rear>1.5:
			tail_window.insert(1,cabin_profile[2])
		mesh_node(body,loft("windshield%d"%style,windshield,0.055),Vector3.ZERO,glass)
		mesh_node(body,loft("tailwindow%d"%style,tail_window,0.055),Vector3.ZERO,glass)
	else:
		mesh_node(body,loft("glass%d"%style,cabin_profile,0.07),Vector3.ZERO,glass)
	var roof_profile: Array[Vector4]=[
		Vector4(-0.46,0.61,1.43+tall,1.49+tall),
		Vector4(-0.30,0.66,1.43+tall,1.53+tall),
		Vector4(rear-0.55,0.65,1.43+tall,1.53+tall),
		Vector4(rear-0.38,0.59,1.43+tall,1.49+tall)]
	mesh_node(body,loft(("cabroof%d" if hinged else "roof%d")%style,roof_profile,0.025),Vector3.ZERO,paint)
	cube(body,Vector3(0,0.48,-2.17),Vector3(1.50,0.14,0.13),trim)
	cube(body,Vector3(0,0.68+tall*0.5,-2.175),Vector3(0.72,0.15,0.045),trim)
	for row in range(3):
		cube(body,Vector3(0,0.63+tall*0.5+row*0.043,-2.2),Vector3(0.64,0.014,0.015),chrome)
	cube(body,Vector3(0,0.46,2.17),Vector3(1.52,0.13,0.12),trim)
	for side in [-1,1]:
		for z in [-1.34,1.34]:
			var wheel_parent: Node3D=body
			var origin:=Vector3.ZERO
			if animated:
				var mount:=Node3D.new()
				mount.name="WheelMount_%d"%rigs.size()
				mount.position=Vector3(side*0.89,0.35,z)
				root.add_child(mount)
				var spin:=Node3D.new()
				mount.add_child(spin)
				mount.set_meta("spin",spin)
				mount.set_meta("front",z<0.0)
				rigs.append(mount)
				wheel_parent=spin
				origin=mount.position
			var tire:=taper(wheel_parent,Vector3(side*0.89,0.35,z)-origin,0.34,0.34,0.235,rubber)
			tire.rotation.z=PI*0.5
			var rim:=taper(wheel_parent,Vector3(side*1.018,0.35,z)-origin,0.232,0.232,0.035,alloy)
			rim.rotation.z=PI*0.5
			var inset:=taper(wheel_parent,Vector3(side*1.043,0.35,z)-origin,0.161,0.161,0.02,trim)
			inset.rotation.z=PI*0.5
			for spoke in range(5):
				var blade:=cube(wheel_parent,Vector3(side*1.057,0.35,z)-origin,Vector3(0.022,0.052,0.34),alloy)
				blade.rotation.x=spoke*PI/5.0
			var hub:=taper(wheel_parent,Vector3(side*1.07,0.35,z)-origin,0.065,0.065,0.023,chrome)
			hub.rotation.z=PI*0.5
		var head:=cube(body,Vector3(side*0.61,0.79+tall*0.5,-2.04),Vector3(0.35,0.095,0.14),material(Color("#f9e7bf"),0.22,0.05,0.5))
		head.rotation.y=side*0.23
		head.set_meta("weather_lamp","head")
		var tail:=cube(body,Vector3(side*0.64,0.80+tall*0.5,2.07),Vector3(0.32,0.10,0.13),material(Color("#b82f38"),0.25,0.0,0.32))
		tail.set_meta("weather_lamp","tail")
		if hinged:
			continue
		cube(body,Vector3(side*0.91,0.74+tall*0.5,0.18),Vector3(0.014,0.36,0.028),trim)
		for z in [-0.21,0.98]:
			cube(body,Vector3(side*0.918,0.88+tall*0.5,z),Vector3(0.035,0.045,0.17),chrome)
		cube(body,Vector3(side*0.71,1.19+tall*0.8,0.12),Vector3(0.055,0.37,0.095),trim)
		oval(body,Vector3(side*1.01,1.05+tall*0.65,-0.66),Vector3(0.27,0.12,0.20),paint)
		if police:
			cube(body,Vector3(side*0.922,0.70,0.0),Vector3(0.014,0.19,1.85),material(Color("#205b97"),0.52))
	if police:
		var light_rack:=cube(body,Vector3(0,1.63+tall,0.12),Vector3(1.05,0.12,0.33),trim)
		light_rack.visible=not private_livery
		var blue_lens:=cube(body,Vector3(-0.28,1.74+tall,0.12),Vector3(0.49,0.13,0.29),material(Color("#215ab6"),0.21,0.0,0.7))
		var red_lens:=cube(body,Vector3(0.28,1.74+tall,0.12),Vector3(0.49,0.13,0.29),material(Color("#c13d47"),0.21,0.0,0.6))
		if private_livery:
			blue_lens.visible=false
			red_lens.visible=false
		if taxi_livery:
			blue_lens.visible=false
			red_lens.visible=false
			var lamp:=cube(body,Vector3(0,1.77+tall,0.12),Vector3(0.88,0.25,0.38),material(Color("#ffc85b"),0.45,0,0.55))
			for side in [-1,1]:
				var text:=Label3D.new()
				text.text="TAXI"
				text.font_size=48
				text.pixel_size=0.004
				text.modulate=Color("#221c16")
				text.outline_size=0
				text.rotation.y=0.0 if side==1 else PI
				text.position=Vector3(0,0.01,side*0.195)
				lamp.add_child(text)
		if animated:
			root.set_meta("blue_lens",blue_lens)
			root.set_meta("red_lens",red_lens)
	for side in [-1,1]:
		cube(body,Vector3(0,0.50,side*2.245),Vector3(0.52,0.115,0.022),material(Color("#eeeae0"),0.65))
		var label:=Label3D.new()
		label.text=plate
		label.font_size=48
		label.pixel_size=0.0017
		label.outline_size=0
		label.modulate=Color("#242c32")
		label.position=Vector3(0,0.50,side*2.261)
		label.rotation.y=0.0 if side==1 else PI
		label.no_depth_test=false
		body.add_child(label)
	root.set_meta("vehicle_style",style)
	if animated:
		root.set_meta("wheel_rigs",rigs)

func decorate_building(root: Node3D, x: float, z: float, h: float, sx: int, sz: int, variant: int, near: bool) -> void:
	var wall: StandardMaterial3D=wall_mats[variant%wall_mats.size()]
	var ledge:=material(Color("#aa9b88"),0.9)
	var frame:=material(Color("#d3ccc0"),0.8)
	var base:=material(Color("#756e65"),0.91)
	var roof:=material(Color("#858c8b"),0.9)
	cube(root,Vector3(x,h*0.5,z),Vector3(15,h,15),wall)
	cube(root,Vector3(x,0.43,z),Vector3(15.18,0.86,15.18),base)
	cube(root,Vector3(x,h+0.23,z),Vector3(15.55,0.46,15.55),ledge)
	cube(root,Vector3(x,h+0.61,z),Vector3(14.9,0.34,14.9),roof)
	if near:
		cube(root,Vector3(x+2.5,h+1.25,z-2.5),Vector3(4,1.5,3.3),roof)
	for floor_i in range(int(h/3.0)):
		var y:=1.72+floor_i*3.0
		for col in [-4.75,0.0,4.75]:
			var win_h:=2.10 if floor_i==0 and near else 1.54
			var win_w:=2.75 if floor_i==0 and near else 1.95
			var front_z:=z-sz*7.54
			var front_x:=x-sx*7.54
			cube(root,Vector3(x+col,y,front_z),Vector3(win_w+0.22,win_h+0.22,0.12),frame)
			cube(root,Vector3(x+col,y,z-sz*7.62),Vector3(win_w,win_h,0.12),window_mat)
			cube(root,Vector3(front_x,y,z+col),Vector3(0.12,win_h+0.22,win_w+0.22),frame)
			cube(root,Vector3(x-sx*7.62,y,z+col),Vector3(0.12,win_h,win_w),window_mat)
			if near:
				cube(root,Vector3(x+col,y+0.1,z-sz*7.71),Vector3(0.07,win_h,0.07),frame)
				cube(root,Vector3(x-sx*7.71,y+0.1,z+col),Vector3(0.07,win_h,0.07),frame)
				cube(root,Vector3(x+col,y-win_h*0.5-0.1,z-sz*7.69),Vector3(win_w+0.38,0.13,0.38),ledge)
				cube(root,Vector3(x-sx*7.69,y-win_h*0.5-0.1,z+col),Vector3(0.38,0.13,win_w+0.38),ledge)
		if near and floor_i>0:
			cube(root,Vector3(x,y-1.39,z),Vector3(15.26,0.12,15.26),ledge)
	if near:
		var awning: StandardMaterial3D=material([Color("#416d68"),Color("#855e48"),Color("#3e6074")][variant%3],0.9)
		cube(root,Vector3(x,3.12,z-sz*8.03),Vector3(8.2,0.16,1.02),awning)
		cube(root,Vector3(x-sx*8.03,3.12,z),Vector3(1.02,0.16,8.2),awning)
		cube(root,Vector3(x,3.52,z-sz*7.66),Vector3(6.8,0.53,0.10),awning)

func street_details(root: Node3D,parking=null) -> void:
	var steel:=material(Color("#526065"),0.62,0.2)
	var wood:=material(Color("#9c7658"),0.85)
	var white:=material(Color("#e2e1d9"),0.8)
	for side in [-1,1]:
		for z in [-58,-25,26,59]:
			var x: float=side*9.25
			if parking!=null and parking.infrastructure(Vector3(x,0,z),1.1): continue
			for off in [-0.78,0.78]:
				cube(root,Vector3(x,0.37,z+off),Vector3(0.48,0.67,0.11),steel)
			cube(root,Vector3(x,0.72,z),Vector3(0.53,0.10,2.0),wood)
			cube(root,Vector3(x+side*0.28,1.07,z),Vector3(0.09,0.41,2.0),wood)
		for z in [-47,-17,17,47]:
			if parking!=null and parking.infrastructure(Vector3(side*9.6,0,z)): continue
			cube(root,Vector3(side*9.6,0.46,z),Vector3(0.48,0.86,0.48),steel)
			cube(root,Vector3(side*9.6,0.90,z),Vector3(0.53,0.08,0.53),white)
		for i in range(14,90,13):
			for axis in [0,1]:
				var pos:=Vector3(side*6.7,0.075,i)
				if axis==1:
					pos=Vector3(i,0.075,side*6.7)
				var size:=Vector3(0.11,0.02,9.0) if axis==0 else Vector3(9.0,0.02,0.11)
				road_mark(root,pos,size,Color("#e4e6e0"))
				pos.x=-pos.x
				pos.z=-pos.z
				road_mark(root,pos,size,Color("#e4e6e0"))

# Batch stationary direct-child boxes in local 40 m cells. Keep moving
# traffic and signal nodes separate. Retain material IDs and transforms.
func batch_static(root: Node3D) -> void:
	var groups: Dictionary={}
	for child in root.get_children():
		if not child is MeshInstance3D:
			continue
		var node:=child as MeshInstance3D
		if not node.mesh is BoxMesh or node.material_override==null:
			continue
		var cell:=Vector2i(floori(node.position.x/40.0),floori(node.position.z/40.0))
		var key:=str(node.material_override.get_instance_id())+":"+str(cell)
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(node)
	var unit:=BoxMesh.new()
	unit.size=Vector3.ONE
	for group in groups.values():
		if group.size()<3:
			continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=unit
		mm.instance_count=group.size()
		var combined:=MultiMeshInstance3D.new()
		combined.multimesh=mm
		var first: MeshInstance3D=group[0]
		combined.material_override=first.material_override
		combined.cast_shadow=first.cast_shadow
		combined.name="StaticCityBatch"
		root.add_child(combined)
		for i in range(group.size()):
			var node: MeshInstance3D=group[i]
			var dims: Vector3=(node.mesh as BoxMesh).size
			var t:=Transform3D(node.transform.basis*Basis.from_scale(dims),node.position)
			mm.set_instance_transform(i,t)
			root.remove_child(node)
			node.queue_free()
		batch_original+=group.size()
		batch_renderers+=1

func optimize_civilian(root: Node3D) -> void:
	# Batch repeating, immutable parts of each moving vehicle. Keep lamp meshes and
	# labels separate so weather, registration and close inspection still work.
	var groups: Dictionary={}
	var geometry_count:=0
	for child in root.get_children():
		if child is Label3D:
			child.visibility_range_end=24.0
			child.visibility_range_end_margin=4.0
		if not child is MeshInstance3D:
			continue
		var part:=child as MeshInstance3D
		geometry_count+=1
		if part.has_meta("weather_lamp") or part.mesh==null or part.material_override==null:
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var extent:=part.mesh.get_aabb().size*part.scale.abs()
		var detail:=maxf(extent.x,maxf(extent.y,extent.z))<=0.57
		var shadow:=maxf(extent.x,maxf(extent.y,extent.z))>1.8
		if detail:
			part.set_meta("civilian_detail",true)
			part.visibility_range_end=40.0
			part.visibility_range_end_margin=5.0
		if not shadow:
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var key:=str(part.mesh.get_instance_id())+":"+str(part.material_override.get_instance_id())+":"+str(int(detail))+":"+str(int(shadow))
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(part)
	var count:=geometry_count
	for group in groups.values():
		if group.size()<2:
			continue
		var first: MeshInstance3D=group[0]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=first.mesh
		mm.instance_count=group.size()
		var merged:=MultiMeshInstance3D.new()
		merged.multimesh=mm
		merged.material_override=first.material_override
		merged.cast_shadow=first.cast_shadow
		if first.has_meta("civilian_detail"):
			merged.set_meta("civilian_detail",true)
			merged.visibility_range_end=40.0
			merged.visibility_range_end_margin=5.0
		root.add_child(merged)
		for i in range(group.size()):
			var part: MeshInstance3D=group[i]
			mm.set_instance_transform(i,part.transform)
			root.remove_child(part)
			part.queue_free()
		count-=group.size()-1
	root.set_meta("original_geometry_count",geometry_count)
	root.set_meta("optimized_geometry_count",count)

func set_civilian_range(root: Node3D,distance: float) -> void:
	for child in root.get_children():
		if child is GeometryInstance3D and child.has_meta("civilian_detail"):
			child.visibility_range_end=distance
