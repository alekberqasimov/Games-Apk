extends RefCounted
# Lightweight procedural public locations. All geometry is static and batched
# by CityArt.batch_static; site metadata also drives pedestrian crime calls.
const RoadNetwork = preload("res://scripts/road_network.gd")
const SITES := [
	{"name":"Западный парк","kind":"park","x":-126.0,"z":70.0},
	{"name":"Паб «Причал»","kind":"pub","x":9.5,"z":42.0},
	{"name":"Магазин «Центр»","kind":"shop","x":42.0,"z":9.5},
	{"name":"Торговый квартал","kind":"mall","x":126.0,"z":9.5},
	{"name":"Автовокзал","kind":"station","x":210.0,"z":-9.5},
	{"name":"Промышленный склад","kind":"warehouse","x":126.0,"z":158.0}
]
var built := 0

func site_position(index: int) -> Vector3:
	var item: Dictionary=SITES[posmod(index,SITES.size())]
	return Vector3(float(item["x"]),0.16,float(item["z"]))

func public_walkable(pos: Vector3) -> bool:
	# The northern park promenade connects directly to the public street at z=84.
	# Do not make the entire block walkable: a maintenance building stands south.
	return pos.x>=-148.0 and pos.x<=-104.0 and pos.z>=38.0 and pos.z<=77.0

func build(root: Node3D,art) -> void:
	built=0
	var path: Material=art.material(Color("#c6c0ac"),0.93)
	var timber: Material=art.material(Color("#87674a"),0.9)
	var steel: Material=art.material(Color("#53606b"),0.85)
	var park: Vector3=site_position(0)
	# Park plaza, pedestrian route and two benches; no additional dynamic lights.
	art.cube(root,Vector3(-126.0,0.19,59.0),Vector3(6.0,0.12,36.0),path)
	art.cube(root,Vector3(-126.0,0.18,57.0),Vector3(38.0,0.10,3.0),path)
	for x in [-141.0,-111.0]:
		art.cube(root,Vector3(x,0.63,60.0),Vector3(2.8,0.17,0.8),timber)
		art.cube(root,Vector3(x,0.34,60.0),Vector3(0.18,0.56,0.70),steel)
		art.cube(root,Vector3(x,1.0,60.45),Vector3(2.8,0.9,0.13),timber)
	for index in range(SITES.size()):
		var site: Dictionary=SITES[index]
		var pos: Vector3=site_position(index)
		if index>0 and not RoadNetwork.corridor(Vector2(pos.x,pos.z),1.0):
			push_warning("Venue is not accessible from roadside: "+String(site["name"]))
		var sign:=Label3D.new()
		sign.text=String(site["name"]).to_upper()
		sign.font_size=42
		sign.pixel_size=0.009
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sign.modulate=Color("#f3eacb")
		sign.position=pos+Vector3(0,2.8,0)
		sign.visibility_range_end=85.0
		sign.visibility_range_end_margin=7.0
		root.add_child(sign)
		if index>0:
			var trim: Material=art.material(Color("#3d6a70") if index%2==0 else Color("#876044"),0.85)
			var off:=Vector3(1.6,0,0) if absf(pos.x)<12.0 else Vector3(0,0,1.6)
			art.cube(root,pos+off+Vector3(0,1.85,0),Vector3(2.5,0.22,0.65),trim)
		built+=1
