extends RefCounted
# Broad-phase bins from the actual pre-batch visible solids, not a road mask.
# One shared, inexpensive XZ query; no physics body per window, tree or NPC.
const RoadNetwork=preload("res://scripts/road_network.gd")
const CELL:=8.0
const FOOT:=0.28
const CAR_WIDTH:=1.10
const CAR_LENGTH:=2.25
var cells: Dictionary={}
var solids: Array[Dictionary]=[]
var forecourts: Array[Rect2]=[]
var cameras: Dictionary={}

func vector(p: Vector3) -> Vector2: return Vector2(p.x,p.z)
func bin(p: Vector2) -> Vector2i: return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func collect(root: Node3D) -> void:
	cells.clear()
	cameras.clear()
	solids.clear()
	for child in root.get_children(): harvest(child)

func harvest(child: Node) -> void:
	if child is MeshInstance3D and child.visible:
		var mesh: Mesh=child.mesh
		if mesh is BoxMesh or mesh is CylinderMesh:
			var frame: Transform3D=child.global_transform
			var bounds: AABB=frame*mesh.get_aabb()
			# Lamp canopies and arches that clear the head do not become walls.
			# Bare curbs/markings/adaptive paving do not become ankle traps.
			if bounds.end.y>0.40:
				var side:=vector(frame.basis.x).normalized()
				var front:=vector(frame.basis.z).normalized()
				var local_box:=mesh.get_aabb()
				var half:=Vector2(local_box.size.x*frame.basis.x.length(),local_box.size.z*frame.basis.z.length())*0.5
				if half.x>0.025 and half.y>0.025:
					var row: Dictionary={"pos":vector(bounds.get_center()),"side":side,"front":front,"half":half,"round":mesh is CylinderMesh,"bottom":bounds.position.y,"top":bounds.end.y}
					var blocks_feet:=bounds.position.y<1.94
					if blocks_feet: solids.append(row)
					var first:=bin(vector(bounds.position)-Vector2(3.25,3.25))
					var last:=bin(vector(bounds.end)+Vector2(3.25,3.25))
					for xx in range(first.x,last.x+1):
						for zz in range(first.y,last.y+1):
							var id:=Vector2i(xx,zz)
							if not cameras.has(id): cameras[id]=[]
							cameras[id].append(row)
							if blocks_feet:
								if not cells.has(id): cells[id]=[]
								cells[id].append(row)
	for node in child.get_children(): harvest(node)

func foot_metric(p: Vector2,row: Dictionary,r: float) -> float:
	var delta: Vector2=p-row.pos
	if row.round: return delta.length()-float(maxf(row.half.x,row.half.y))-r
	var local:=Vector2(absf(delta.dot(row.side)),absf(delta.dot(row.front)))-Vector2(row.half)
	return maxf(local.x,local.y)-r

func camera_open(pos: Vector3) -> bool:
	if pos.y<0.45 or not bounds().grow(-0.16).has_point(vector(pos)): return false
	for row in cameras.get(bin(vector(pos)),[]):
		if pos.y>=float(row.bottom)-0.12 and pos.y<=float(row.top)+0.12 and foot_metric(vector(pos),row,0.16)<0.0: return false
	return true

func foot_open(pos: Vector3,r:=FOOT) -> bool:
	if not pos.is_finite() or absf(pos.x)>RoadNetwork.MAP_BOUND-r or absf(pos.z)>RoadNetwork.Z_BOUND-r: return false
	var p:=vector(pos)
	for row in cells.get(bin(p),[]):
		if foot_metric(p,row,r)<0.0: return false
	return true

func foot_step(old: Vector3,pos: Vector3) -> bool:
	if not pos.is_finite() or absf(pos.x)>RoadNetwork.MAP_BOUND-FOOT or absf(pos.z)>RoadNetwork.Z_BOUND-FOOT: return false
	var p:=vector(pos)
	for row in cells.get(bin(p),[]):
		var depth:=foot_metric(p,row,FOOT)
		# A legacy spawn touching a wall can move out, but not farther through it.
		if depth<0.0 and depth<=foot_metric(vector(old),row,FOOT)+0.00001: return false
	return true

func bounds() -> Rect2:
	return Rect2(-RoadNetwork.MAP_BOUND,-RoadNetwork.Z_BOUND,RoadNetwork.MAP_BOUND*2, RoadNetwork.Z_BOUND*2)

func add_forecourt(rect: Rect2) -> void:
	forecourts.append(rect)

func vehicle_ground(p: Vector2) -> bool:
	if RoadNetwork.corridor(p): return true
	for rect in forecourts:
		if rect.has_point(p): return true
	return false

func box_clear(pos: Vector3,angle: float,width: float,length: float) -> bool:
	var p:=vector(pos)
	var axes: Array[Vector2]=[Vector2(cos(angle),-sin(angle)),Vector2(sin(angle),cos(angle))]
	for row in cells.get(bin(p),[]):
		var delta: Vector2=row.pos-p
		if row.round:
			var local:=Vector2(absf(delta.dot(axes[0]))-width,absf(delta.dot(axes[1]))-length)
			if local.max(Vector2.ZERO).length()<maxf(row.half.x,row.half.y): return false
			continue
		var separated:=false
		for side in [axes[0],axes[1],row.side,row.front]:
			var sample: Vector2=side
			var own:=absf(sample.dot(axes[0]))*width+absf(sample.dot(axes[1]))*length
			var other:=absf(sample.dot(row.side))*float(row.half.x)+absf(sample.dot(row.front))*float(row.half.y)
			if absf(sample.dot(delta))>=own+other:
				separated=true
				break
		if not separated: return false
	return true

static func vehicle_person(p: Vector3,angle: float,q: Vector3,width:=CAR_WIDTH,length:=CAR_LENGTH) -> bool:
	var dx:=q.x-p.x
	var dz:=q.z-p.z
	if dx*dx+dz*dz>10.5 or absf(q.y-p.y)>1.0: return false
	return absf(dx*cos(angle)-dz*sin(angle))<width+FOOT and absf(dx*sin(angle)+dz*cos(angle))<length+FOOT

static func sweep_hits_person(from: Vector3,heading: float,to: Vector3,goal_heading: float,person: Vector3) -> bool:
	if to.distance_squared_to(person)>18.0 and from.distance_squared_to(person)>18.0: return false
	var samples:=clampi(ceili(from.distance_to(to)/0.21),1,6)
	for i in range(1,samples+1):
		var t:=float(i)/float(samples)
		if vehicle_person(from.lerp(to,t),lerp_angle(heading,goal_heading,t),person): return true
	return false
