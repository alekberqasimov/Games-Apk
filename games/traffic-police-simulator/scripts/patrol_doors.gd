extends RefCounted
# A chassis owns its four hinge pivots. Collision geometry stays on the car.
const FRONT_LEFT:=0
const FRONT_RIGHT:=1
const REAR_LEFT:=2
const REAR_RIGHT:=3
const SWING:=1.10
var hinges: Array[Node3D]=[]
var elapsed: Array[float]=[0.0,0.0,0.0,0.0]
var duration: Array[float]=[0.0,0.0,0.0,0.0]
var active_mask:=0

func play(slot: int,seconds: float=1.15) -> void:
	if slot<0 or slot>=hinges.size():
		return
	# A second tap while the panel is open extends the hold without a snap.
	if duration[slot]>0.0 and elapsed[slot]>0.0:
		var angle:=absf(hinges[slot].rotation.y)/SWING
		elapsed[slot]=clampf(angle,0.0,1.0)*0.32
	else:
		elapsed[slot]=0.0
	duration[slot]=maxf(seconds,0.74)
	active_mask|=1<<slot

func tick(dt: float,moving: bool=false) -> void:
	if active_mask==0:
		return
	for i in range(4):
		if (active_mask & (1<<i))==0:
			continue
		elapsed[i]+=maxf(0.0,dt)
		var angle: float
		if moving:
			angle=move_toward(absf(hinges[i].rotation.y),0.0,dt*7.5)
		else:
			var swing:=minf(smoothstep(0.0,0.32,elapsed[i]),smoothstep(0.0,0.36,duration[i]-elapsed[i]))
			angle=swing*SWING
		hinges[i].rotation.y=angle*(-1.0 if i%2==0 else 1.0)
		if (moving and angle<=0.00001) or elapsed[i]>=duration[i]:
			hinges[i].rotation.y=0.0
			elapsed[i]=0.0
			duration[i]=0.0
			active_mask&=~(1<<i)

func build(art,body: Node3D,paint: Material,tall: float,style: int,taxi_livery: bool=false,private_livery: bool=false) -> void:
	var rubber: Material=art.material(Color("#1c2a35"),0.72)
	var seat: Material=art.material(Color("#425769"),0.92)
	var blue: Material=art.material(Color("#37332e") if taxi_livery else Color("#175a9c"),0.36,0.1)
	var trim: Material=art.material(Color("#bbc8cd"),0.25,0.55)
	var glass: Material=art.material(Color("#395a72"),0.20,0.18)
	var waist:=0.955+tall*0.5
	var top:=1.465+tall
	var height:=top-waist
	art.cube(body,Vector3(0,0.385,0.05),Vector3(1.80,0.11,1.98),rubber)
	for z in [-0.18,0.72]:
		art.cube(body,Vector3(0,0.61,z-0.12),Vector3(1.42,0.16,0.51),seat)
		art.cube(body,Vector3(0,0.86,z+0.07),Vector3(1.39,0.52,0.14),seat).rotation.x=0.12
		for side in [-1,1]:
			art.oval(body,Vector3(side*0.43,1.16,z+0.10),Vector3(0.29,0.24,0.15),rubber)
	for side in [-1,1]:
		art.cube(body,Vector3(side*0.86,0.385,0.05),Vector3(0.092,0.10,1.98),paint)
		art.cube(body,Vector3(side*0.75,1.0,0.075),Vector3(0.084,top-0.54,0.066),rubber)
	for slot in range(4):
		var side: float=-1.0 if slot%2==0 else 1.0
		var front:=slot<2
		var z0: float=-0.91 if front else 0.09
		var length: float=0.97 if front else 0.89
		var pivot:=Node3D.new()
		pivot.name=["FrontLeft","FrontRight","RearLeft","RearRight"][slot]
		pivot.position=Vector3(side*0.863,0,z0)
		body.add_child(pivot)
		hinges.append(pivot)
		var mid:=length*0.5
		art.cube(pivot,Vector3(0,(waist+0.44)*0.5,mid),Vector3(0.098,waist-0.44,length),paint)
		if not private_livery: art.cube(pivot,Vector3(side*0.053,0.695,mid),Vector3(0.014,0.19,length-0.01),blue)
		art.cube(pivot,Vector3(side*0.064,0.86+tall*0.5,length-0.16),Vector3(0.04,0.038,0.185),trim)
		art.cube(pivot,Vector3(-side*0.057,0.76,mid),Vector3(0.043,0.245,length-0.06),rubber)
		art.cube(pivot,Vector3(-side*0.088,0.78,mid),Vector3(0.045,0.037,0.32),trim)
		# The sloping glass, frame and mirror travel with each leaf.
		var inset:=0.435 if front else 0.0
		var end_inset:=0.09 if not front and style==0 else 0.0
		var a:=Vector3(-side*0.063,waist,0)
		var b:=Vector3(-side*0.063,waist,length)
		var c:=Vector3(-side*0.18,top,length-end_inset)
		var d:=Vector3(-side*0.18,top,inset)
		var mesh_key:="panel_%d_%d"%[style,slot]
		if not art.mesh_cache.has(mesh_key):
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			art.triangle(st,a,b,c)
			art.triangle(st,a,c,d)
			art.triangle(st,c,b,a)
			art.triangle(st,d,c,a)
			art.mesh_cache[mesh_key]=st.commit()
		art.mesh_node(pivot,art.mesh_cache[mesh_key],Vector3.ZERO,glass)
		for pair in [[a,d],[b,c],[c,d],[a,b]]:
			var v: Vector3=pair[1]-pair[0]
			var bar: Node3D=art.cube(pivot,(pair[0]+pair[1])*0.5,Vector3(0.041,v.length()+0.012,0.04),rubber)
			bar.quaternion=Quaternion(Vector3.UP,v.normalized())
		if front:
			art.oval(pivot,Vector3(side*0.132,waist+height*0.16,0.20),Vector3(0.24,0.11,0.19),paint)
