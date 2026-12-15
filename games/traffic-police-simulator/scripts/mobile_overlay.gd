extends Control
const RoadNetwork = preload("res://scripts/road_network.gd")
# Pure display. Input ownership is handled by the patrol controller.
var joy_center:=Vector2(128,594)
var joy_radius:=78.0
var joy_vector:=Vector2.ZERO
var map_rect:=Rect2(1100,82,144,144)
var player_pos:=Vector2.ZERO
var player_yaw:=0.0
var car_positions: Array[Vector2]=[]
var ambient_patrol_positions: Array[Vector2]=[]
var pedestrian_positions: Array[Vector2]=[]
var target_visible:=false
var pursuit_active:=false
var incident_visible:=false
var incident_pos:=Vector2.ZERO
var target_pos:=Vector2.ZERO
var driving:=false
var drive_mode:=0
var route_points: Array[Vector2]=[]
var patrol_pos:=Vector2.ZERO
var station_pos:=Vector2(8.6,-21.0)
var indoors:=false
var interior_pos:=Vector2.ZERO
var response_visible:=false
var response_pos:=Vector2.ZERO
var rain_strength := 0.0
var rain_speed := 0.0
var rain_phase := 0.0
var rain_count := 48

func map_point(world: Vector2) -> Vector2:
	return map_rect.get_center()+world/380.0*Vector2(map_rect.size.x-12.0,map_rect.size.y-12.0)

func _process(dt: float) -> void:
	if rain_strength>0.0 and not indoors:
		rain_phase=fposmod(rain_phase+dt*680.0,20000.0)
		queue_redraw()

func _draw() -> void:
	if rain_strength>0.0 and not indoors:
		var tint:=Color(0.74,0.85,0.93,rain_strength*0.32)
		for i in range(rain_count):
			var x:=fposmod(float(i*137)-rain_phase*0.16,maxf(1.0,size.x))
			var y:=fposmod(float(i*263)+rain_phase,maxf(1.0,size.y))
			draw_line(Vector2(x,y),Vector2(x-6.0-rain_speed*9.0,y+24.0+float(i%4)*5.0+rain_speed*18.0),tint,1.25,true)
	if not driving or drive_mode==0:
		draw_circle(joy_center,joy_radius+7.0,Color("#0d22364d"))
		draw_circle(joy_center,joy_radius,Color("#d9e9f249"),false,2.0,true)
		draw_circle(joy_center,joy_radius*0.72,Color("#dae4e024"),false,1.0,true)
		for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(joy_center+axis*(joy_radius-13.0),joy_center+axis*(joy_radius-4.0),Color("#e0ebf0a6"),3.0,true)
		var knob:=joy_center+joy_vector*joy_radius*0.72
		if driving:
			draw_arc(joy_center,joy_radius-12.0,PI*0.15,PI*0.85,24,Color("#dce8f0bc"),3.0,true)
		draw_circle(knob,27.0,Color("#18354ed9"))
		draw_circle(knob,24.0,Color("#c6d8dfaf"))
		draw_circle(knob,24.0,Color("#f0f4f2be"),false,2.0,true)
	elif drive_mode==2:
		draw_circle(joy_center,joy_radius+8.0,Color("#14232dd9"))
		draw_circle(joy_center,joy_radius-4.0,Color("#c3d4dc"),false,12.0,true)
		draw_circle(joy_center,joy_radius-12.0,Color("#5c7483"),false,2.0,true)
		var angle:=joy_vector.x*1.5
		for a in [0.0,TAU/3.0,2.0*TAU/3.0]:
			var axis:=Vector2(0,-1).rotated(float(a)+angle)
			draw_line(joy_center+axis*18.0,joy_center+axis*(joy_radius-13.0),Color("#93a7b2"),10.0,true)
		draw_circle(joy_center,26.0,Color("#334b5a"))
		draw_circle(joy_center,24.0,Color("#c9dce5"),false,2.0,true)
	draw_rect(map_rect,Color("#172c35d9"))
	draw_rect(map_rect,Color("#91a4acb0"),false,1.5)
	if indoors:
		var center:=map_rect.get_center()
		var scale:=5.0
		draw_rect(Rect2(center-Vector2(12,8)*scale,Vector2(24,16)*scale),Color("#627c8a"),false,2.0)
		for x in [-4.0,4.0]:
			draw_line(center+Vector2(x,-8)*scale,center+Vector2(x,1.7)*scale,Color("#95aab6"),2.0,true)
		for x in [-7.5,0.0,7.5]:
			draw_circle(center+Vector2(x,-3)*scale,5.0,Color("#70d6e8"))
		draw_circle(center+interior_pos*scale,4.0,Color.WHITE)
		return
	for axis in RoadNetwork.AXES:
		var a:=map_point(Vector2(axis,-168.0))
		var b:=map_point(Vector2(axis,168.0))
		draw_line(a,b,Color("#86969c"),3.8,true)
		a=map_point(Vector2(-168.0,axis))
		b=map_point(Vector2(168.0,axis))
		draw_line(a,b,Color("#b0c7ce") if RoadNetwork.wide_axis(float(axis)) else Color("#86969c"),5.5 if RoadNetwork.wide_axis(float(axis)) else 3.8,true)
	if route_points.size()>1:
		for i in range(1,route_points.size()):
			draw_line(map_point(route_points[i-1]),map_point(route_points[i]),Color("#58c9ef"),2.5,true)
	var base:=map_point(station_pos)
	draw_rect(Rect2(base-Vector2(5,5),Vector2(10,10)),Color("#1b7eb7"))
	draw_line(base-Vector2(3,0),base+Vector2(3,0),Color.WHITE,1.8,true)
	draw_line(base-Vector2(0,3),base+Vector2(0,3),Color.WHITE,1.8,true)
	for pos in car_positions:
		draw_circle(map_point(pos),2.1,Color("#b8c6c8"))
	for pos in ambient_patrol_positions:
		draw_rect(Rect2(map_point(pos)-Vector2(2.6,2.6),Vector2(5.2,5.2)),Color("#72aeff"))
		draw_rect(Rect2(map_point(pos)-Vector2(3.6,3.6),Vector2(7.2,7.2)),Color("#d5ebff"),false,1.0)
	for pos in pedestrian_positions:
		draw_circle(map_point(pos),1.25,Color("#8fdca7"))
	if response_visible:
		draw_circle(map_point(response_pos),4.6,Color("#64baff"),false,2.0,true)
	if incident_visible:
		var p:=map_point(incident_pos)
		draw_circle(p,7.5,Color("#ffaf48"),false,2.0,true)
		draw_circle(p,3.8,Color("#ffcf79"))
	if target_visible:
		draw_circle(map_point(target_pos),6.0 if pursuit_active else 4.5,Color("#ff665e") if pursuit_active else Color("#f5c66d"))
	draw_rect(Rect2(map_point(patrol_pos)-Vector2(3.0,3.0),Vector2(6.0,6.0)),Color("#4992e1"))
	var here:=map_point(player_pos)
	draw_circle(here,4.8,Color("#63d7ec"))
	var forward:=Vector2(-sin(player_yaw),-cos(player_yaw))
	draw_line(here,here+forward*10.0,Color("#e9fbff"),2.5,true)
