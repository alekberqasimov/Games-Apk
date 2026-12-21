extends Control
const RoadNetwork = preload("res://scripts/road_network.gd")
# Pure display. Input ownership is handled by the patrol controller.
var joy_center:=Vector2(128,594)
var joy_radius:=78.0
var joy_vector:=Vector2.ZERO
var fuel_points: Array[Vector2]=[]
var map_rect:=Rect2(1100,82,144,144)
var player_pos:=Vector2.ZERO
var player_yaw:=0.0
var car_positions: Array[Vector2]=[]
var ambient_patrol_positions: Array[Vector2]=[]
var transport_positions: Array[Vector2]=[]
var pedestrian_positions: Array[Vector2]=[]
var venue_positions: Array[Vector2]=[]
var lantern_pos:=Vector2.INF
var foot_patrol_positions: Array[Vector2]=[]
var street_crime_visible:=false
var street_crime_pos:=Vector2.ZERO
var city_conflict_pos:=Vector2.INF
var city_conflict_active:=false
var foot_goal_visible:=false
var foot_goal_pos:=Vector2.ZERO
var foot_world_visible:=false
var foot_world_pos:=Vector2.ZERO
var target_visible:=false
var pursuit_active:=false
var incident_visible:=false
var incident_pos:=Vector2.ZERO
var target_pos:=Vector2.ZERO
var driving:=false
var drive_mode:=0
var route_points: Array[Vector2]=[]
var patrol_pos:=Vector2.ZERO
var taxi_depot_pos:=Vector2.ZERO
var taxi_depot_mapped:=false
var hospital_pos:=Vector2.ZERO
var fire_base_pos:=Vector2.ZERO
var city_shop_pos:=Vector2.ZERO
var weapon_store_pos:=Vector2.INF
var personal_car_pos:=Vector2.ZERO
var personal_car_mapped:=false
var social_scene_visible:=false
var social_scene_pos:=Vector2.ZERO
var social_points: Array[Vector2]=[]
var station_pos:=Vector2(8.6,-21.0)
var indoors:=false
var interior_pos:=Vector2.ZERO
var interior_kind:=""
var response_visible:=false
var response_pos:=Vector2.ZERO
var rain_strength := 0.0
var rain_speed := 0.0
var rain_phase := 0.0
var rain_count := 48
var rain_redraw_rate:=30.0
var rain_redraw_acc:=0.0

func map_point(world: Vector2) -> Vector2:
	return map_rect.get_center()+world/Vector2(RoadNetwork.MAP_BOUND*2.0+20.0,RoadNetwork.Z_BOUND*2.0+20.0)*Vector2(map_rect.size.x-12.0,map_rect.size.y-12.0)

func _process(dt: float) -> void:
	if rain_strength>0.0 and not indoors:
		rain_phase=fposmod(rain_phase+dt*680.0,20000.0)
		rain_redraw_acc+=dt
		if rain_redraw_acc>=1.0/rain_redraw_rate:
			rain_redraw_acc=fmod(rain_redraw_acc,1.0/rain_redraw_rate)
			queue_redraw()
	else:
		rain_redraw_acc=0.0

func _draw() -> void:
	if rain_strength>0.0 and not indoors:
		var tint:=Color(0.74,0.85,0.93,rain_strength*0.32)
		for i in range(rain_count):
			var x:=fposmod(float(i*137)-rain_phase*0.16,maxf(1.0,size.x))
			var y:=fposmod(float(i*263)+rain_phase,maxf(1.0,size.y))
			draw_line(Vector2(x,y),Vector2(x-6.0-rain_speed*9.0,y+24.0+float(i%4)*5.0+rain_speed*18.0),tint,1.25,true)
	if not driving:
		draw_circle(joy_center,joy_radius+7.0,Color("#0d22364d"))
		draw_circle(joy_center,joy_radius,Color("#d9e9f249"),false,2.0,true)
		draw_circle(joy_center,joy_radius*0.72,Color("#dae4e024"),false,1.0,true)
		for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(joy_center+axis*(joy_radius-13.0),joy_center+axis*(joy_radius-4.0),Color("#e0ebf0a6"),3.0,true)
		var knob:=joy_center+joy_vector*joy_radius*0.72
		draw_circle(knob,27.0,Color("#18354ed9"))
		draw_circle(knob,24.0,Color("#c6d8dfaf"))
		draw_circle(knob,24.0,Color("#f0f4f2be"),false,2.0,true)
	if not driving and foot_world_visible:
		var q:=foot_world_pos
		draw_colored_polygon(PackedVector2Array([q+Vector2(0,5),q+Vector2(-7,-2),q+Vector2(0,-9),q+Vector2(7,-2)]),Color("#a7e8d0df"))
	draw_rect(map_rect,Color("#172c35d9"))
	draw_rect(map_rect,Color("#91a4acb0"),false,1.5)
	if indoors:
		var center:=map_rect.get_center()
		var scale:=5.0
		draw_rect(Rect2(center-Vector2(12,8)*scale,Vector2(24,16)*scale),Color("#627c8a"),false,2.0)
		var points: Array[Vector2]=[]
		match interior_kind:
			"medical":
				points.assign([Vector2(-5.6,2.1),Vector2(2.15,-3.50)])
				for x in [4.22,8.85]:
					for z in [-5.12,-1.40]:
						draw_rect(Rect2(center+Vector2(x-0.73,z-1.26)*scale,Vector2(1.46,2.52)*scale),Color("#7faeb6"))
			"fire":
				points.assign([Vector2(6.10,-2.55),Vector2(-5.80,1.65)])
				draw_rect(Rect2(center+Vector2(-6.88,-4.64)*scale,Vector2(2.10,4.51)*scale),Color("#cd856d"))
			_:
				for x in [-4.0,4.0]:
					draw_line(center+Vector2(x,-8)*scale,center+Vector2(x,1.7)*scale,Color("#95aab6"),2.0,true)
				points.assign([Vector2(-7.5,-3),Vector2(0,-3),Vector2(7.5,-3)])
		for pt in points:
			draw_circle(center+pt*scale,4.5,Color("#70d6e8"))
		draw_rect(Rect2(center+Vector2(-1.9,6.55)*scale,Vector2(3.8,0.61)*scale),Color("#f1cc7c"))
		draw_circle(center+interior_pos*scale,4.0,Color.WHITE)
		return
	for axis in RoadNetwork.AXES:
		var a:=map_point(Vector2(axis,-168.0))
		var b:=map_point(Vector2(axis,168.0))
		draw_line(a,b,Color("#86969c"),3.8,true)
	for axis in RoadNetwork.Z_AXES:
		var a:=map_point(Vector2(-252.0,axis))
		var b:=map_point(Vector2(252.0,axis))
		draw_line(a,b,Color("#b0c7ce") if RoadNetwork.wide_axis(float(axis)) else Color("#86969c"),5.5 if RoadNetwork.wide_axis(float(axis)) else 3.8,true)
	if route_points.size()>1:
		for i in range(1,route_points.size()):
			draw_line(map_point(route_points[i-1]),map_point(route_points[i]),Color("#58c9ef"),2.5,true)
	var base:=map_point(station_pos)
	draw_rect(Rect2(base-Vector2(5,5),Vector2(10,10)),Color("#1b7eb7"))
	draw_line(base-Vector2(3,0),base+Vector2(3,0),Color.WHITE,1.8,true)
	draw_line(base-Vector2(0,3),base+Vector2(0,3),Color.WHITE,1.8,true)
	if taxi_depot_mapped:
		var depot:=map_point(taxi_depot_pos)
		draw_rect(Rect2(depot-Vector2(4.0,4.0),Vector2(8,8)),Color("#ffca66"))
		draw_rect(Rect2(depot-Vector2(3.8,3.8),Vector2(3.8,3.8)),Color("#332c25"))
		draw_rect(Rect2(depot,Vector2(3.8,3.8)),Color("#332c25"))
		var med:=map_point(hospital_pos)
		draw_circle(med,4.2,Color("#166775"))
		draw_line(med-Vector2(2.5,0),med+Vector2(2.5,0),Color.WHITE,1.35,true)
		draw_line(med-Vector2(0,2.5),med+Vector2(0,2.5),Color.WHITE,1.35,true)
		var fire:=map_point(fire_base_pos)
		draw_rect(Rect2(fire-Vector2(3.7,3.7),Vector2(7.4,7.4)),Color("#bb523e"))
		draw_line(fire+Vector2(-2.0,1.6),fire+Vector2(0,-2.0),Color.WHITE,1.28,true)
		draw_line(fire+Vector2(0,-2.0),fire+Vector2(2.0,1.6),Color.WHITE,1.28,true)
		var shop:=map_point(city_shop_pos)
		draw_circle(shop,3.9,Color("#684895"))
		draw_line(shop-Vector2(2,0),shop+Vector2(2,0),Color.WHITE,1.3,true)
		if personal_car_mapped:
			var car:=map_point(personal_car_pos)
			draw_rect(Rect2(car-Vector2(4,2.5),Vector2(8,5)),Color("#90caed"))
	for pos in social_points:
		draw_circle(map_point(pos),2.4,Color("#dfab72"))
	if social_scene_visible:
		var scene:=map_point(social_scene_pos)
		draw_arc(scene,6.8,0,TAU,16,Color("#ffad6a"),2.0,true)
	for pos in fuel_points:
		var fuel:=map_point(pos)
		draw_rect(Rect2(fuel-Vector2(3.1,3.1),Vector2(6.2,6.2)),Color("#ffbc57"),false,1.1)
		draw_line(fuel+Vector2(0,-2.8),fuel+Vector2(0,1.4),Color("#ffe8b9"),1.1,true)
	for pos in venue_positions:
		var poi:=map_point(pos)
		draw_rect(Rect2(poi-Vector2(3,3),Vector2(6,6)),Color("#b9a3df"),false,1.5)
	if lantern_pos.is_finite():
		var lantern:=map_point(lantern_pos)
		draw_circle(lantern,5.0,Color("#203a32"))
		draw_circle(lantern,4.6,Color("#91d3a0"),false,1.15,true)
		draw_rect(Rect2(lantern-Vector2(1.6,2.2),Vector2(3.2,4.4)),Color("#ffe09d"))
	for pos in foot_patrol_positions:
		draw_circle(map_point(pos),2.8,Color("#72aeff"))
	for pos in car_positions:
		draw_circle(map_point(pos),2.1,Color("#b8c6c8"))
	for pos in ambient_patrol_positions:
		draw_rect(Rect2(map_point(pos)-Vector2(2.6,2.6),Vector2(5.2,5.2)),Color("#72aeff"))
		draw_rect(Rect2(map_point(pos)-Vector2(3.6,3.6),Vector2(7.2,7.2)),Color("#d5ebff"),false,1.0)
	for pos in transport_positions:
		var unit:=map_point(pos)
		draw_circle(unit,5.5,Color("#12283a"))
		draw_circle(unit,4.7,Color("#ffdb83"),false,1.7,true)
		draw_rect(Rect2(unit-Vector2(2,2),Vector2(4,4)),Color("#ffdb83"))
	for pos in pedestrian_positions:
		draw_circle(map_point(pos),1.25,Color("#8fdca7"))
	if weapon_store_pos.is_finite() and not driving:
		var shop:=map_point(weapon_store_pos)
		draw_circle(shop,5.1,Color("#102a38"))
		draw_rect(Rect2(shop-Vector2(4,2),Vector2(8,5)),Color("#ffda91"),false,1.4)
		draw_line(shop+Vector2(-4,-3),shop+Vector2(4,-3),Color("#ffda91"),1.6,true)
	if response_visible:
		draw_circle(map_point(response_pos),4.6,Color("#64baff"),false,2.0,true)
	if incident_visible:
		var p:=map_point(incident_pos)
		draw_circle(p,7.5,Color("#ffaf48"),false,2.0,true)
		draw_circle(p,3.8,Color("#ffcf79"))
	if street_crime_visible:
		draw_circle(map_point(street_crime_pos),6.5,Color("#ff665e"),false,2.0,true)
	if not driving and city_conflict_pos.is_finite():
		var conflict:=map_point(city_conflict_pos)
		var shade:=Color("#ffc089") if city_conflict_active else Color("#c58668")
		draw_colored_polygon(PackedVector2Array([conflict+Vector2(0,-6),conflict+Vector2(6,4),conflict+Vector2(-6,4)]),Color("#493137"))
		draw_polyline(PackedVector2Array([conflict+Vector2(0,-6),conflict+Vector2(6,4),conflict+Vector2(-6,4),conflict+Vector2(0,-6)]),shade,1.3,true)
		draw_line(conflict+Vector2(0,-2),conflict+Vector2(0,1),shade,1.35,true)
		if city_conflict_active and player_pos.distance_squared_to(city_conflict_pos)<55.0*55.0:
			draw_string(ThemeDB.fallback_font,Vector2(map_rect.position.x,map_rect.end.y+17.0),"Перестрелка",HORIZONTAL_ALIGNMENT_LEFT,-1,15,shade)
	if target_visible:
		draw_circle(map_point(target_pos),6.0 if pursuit_active else 4.5,Color("#ff665e") if pursuit_active else Color("#f5c66d"))
	draw_rect(Rect2(map_point(patrol_pos)-Vector2(3.0,3.0),Vector2(6.0,6.0)),Color("#4992e1"))
	if not driving and foot_goal_visible:
		var spot:=map_point(foot_goal_pos)
		draw_circle(spot,8.3,Color("#b5f3dcb0"),false,1.5,true)
		draw_circle(spot,3.0,Color("#b5f3dc"))
	var here:=map_point(player_pos)
	draw_circle(here,4.8,Color("#63d7ec"))
	var forward:=Vector2(-sin(player_yaw),-cos(player_yaw))
	draw_line(here,here+forward*10.0,Color("#e9fbff"),2.5,true)
