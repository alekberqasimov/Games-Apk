extends SceneTree
const Lantern=preload("res://scripts/lantern_park.gd")
const Social=preload("res://scripts/social_city.gd")
var g
var failures: Array[String]=[]
var max_poses:=0

func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	if ok: return
	failures.append(label)
	printerr("LANTERN_PARK_FAIL ",label)

func walk_to(target: Vector3,steps: int) -> float:
	var moved:=0.0
	for i in range(steps):
		var at: Vector3=g.officer.position
		var d:=Vector2(target.x-at.x,target.z-at.z)
		if d.length()<0.15: break
		g.move_officer(d.limit_length(1.0),0.035,false)
		moved+=at.distance_to(g.officer.position)
		if i%6==0:
			g.social.tick(0.168,13.0,g.officer.position)
			g.gather_city_contacts()
	return moved

func inspect_guests(hour: float,steps: int) -> float:
	var moves:=0.0
	for i in range(steps):
		var prior: Vector3=g.social.people[31].node.position
		g.social.tick(0.168,hour,g.officer.position)
		g.gather_city_contacts()
		max_poses=maxi(max_poses,g.social.nearby_animators)
		moves+=prior.distance_to(g.social.people[31].node.position)
		for id in range(30,36):
			var row: Dictionary=g.social.people[id]
			var at: Vector3=row.node.position
			var plane:=Vector2(at.x,at.z)
			check(row.node.visible and Lantern.AREA.has_point(plane) and not g.RoadNetwork.corridor(plane),"visible off-road guest "+str(id))
			for j in range(id+1,36):
				check(at.distance_squared_to(g.social.people[j].node.position)>0.5*0.5,"guest separation")
	return moves

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(3): await process_frame
	check(g.test_mode and g.cars.size()==48 and g.population.people.size()==70 and g.social.people.size()==36,"stable traffic and citizen slot IDs")
	check(g.social.mounted_count()==30 and not g.social.lantern_mounted and not g.social.people[30].node.is_inside_tree(),"fresh scene has 30 materialized guests")
	g.social.tick(0.25,13.0,Social.ZONES[0].center)
	check(g.social.people[0].node.visible and g.social.people[1].activity=="jog","original western venue remains live")
	var events_before: Array[Dictionary]=g.social_dispatch.candidates()
	check(not events_before.is_empty() and g.social.begin_gathering(5,"park")==0,"verified original candidate suite and no fake east gathering")
	var distance: float=Lantern.CENTER.distance_to(Social.ZONES[0].center)
	check(distance>200.0 and not g.RoadNetwork.corridor(Vector2(Lantern.CENTER.x,Lantern.CENTER.z)),"separate park and no road intrusion")
	check(not g.city_space.vehicle_ground(Vector2(Lantern.CENTER.x,Lantern.CENTER.z)),"not an unauthorized car/fleet forecourt")
	for i in range(g.fuel_stops.SITES.size()):
		check(Lantern.CENTER.distance_to(g.fuel_stops.site_position(i))>35.0,"no fuel bay overlap")
	for role in ["police","taxi","medical","fire"]:
		check(Lantern.CENTER.distance_to(g.parking.pose(role))>35.0,"no service bay overlap")
	g.officer.position=Lantern.WALK_IN
	g.yaw=0.0
	g.update_hud()
	check(g.walkable(Lantern.WALK_IN) and g.overlay.lantern_pos==Vector2(Lantern.CENTER.x,Lantern.CENTER.z) and g.district_label.text.contains(Lantern.NAME),"map marker and named public approach")
	var inner:=Vector3(126,0.16,-31.8)
	var inbound:=walk_to(inner,255)
	check(g.officer.position.distance_to(inner)<0.22 and inbound>20.0,"continuous walking from public sidewalk through gate")
	g.update_camera(1.0)
	check(g.camera.position.distance_to(g.officer.position)>2.4,"third-person view remains clear")
	check(g.social.lantern_mounted and g.social.mounted_count()==30 and not g.social.people[0].node.is_inside_tree(),"materials balance mounts through east activation")
	var before_xp: int=g.career.xp
	var before_rep: int=g.career.reputation
	var move_day:=inspect_guests(13.0,54)
	check(g.social.people[31].activity=="garden_jog" and move_day>8.0,"day walk route genuinely moving")
	check(g.social.people[32].activity=="lantern_chat" and g.social.people[33].activity=="lantern_chat","paired social activity")
	check(g.social.people[34].activity=="lantern_picture" and g.social.people[34].phone.visible,"visible handset viewing pose")
	var move_night:=inspect_guests(22.0,51)
	check(g.social.people[31].activity=="lantern_walk" and move_night>5.0,"night movement remains visible, not empty park")
	for guest in g.social.people.slice(30):
		check(guest.hidden=="clean","regular guests have no seeded offender flag")
	for q in g.social_dispatch.candidates():
		check(q.zone!=5,"east is not a crime/dispatch source")
	check(g.career.xp==before_xp and g.career.reputation==before_rep,"ambient routine not a career decision")
	var bump:=walk_to(Lantern.CENTER,145)
	check(bump<4.2 and g.officer.position.z>-35.9 and not g.walkable(Vector3(126,0.16,-35.90)),"reflecting pool rim blocks actual walk, cannot cross basin")
	var byway:=Vector3(114.8,0.16,g.officer.position.z)
	walk_to(byway,150)
	check(g.officer.position.distance_to(byway)<0.24,"side path remains open")
	var return_cross:=Vector3(114.8,0.16,-31.8)
	walk_to(return_cross,65)
	walk_to(inner,145)
	walk_to(Lantern.WALK_IN,255)
	check(g.officer.position.distance_to(Lantern.WALK_IN)<0.24,"same public route back to sidewalk")
	g.officer.position=Social.ZONES[0].center
	g.social.tick(0.23,13.0,g.officer.position)
	g.gather_city_contacts()
	check(g.social.mounted_count()==30 and g.social.people[0].node.is_inside_tree() and not g.social.people[30].node.is_inside_tree(),"deactivation restores western materialization")
	check(not g.social_dispatch.candidates().is_empty() and max_poses<=12,"old dispatch candidates/near animation bound preserved")
	for i in range(180): g.advance_traffic(1.0/60.0)
	check(g.cars.size()==48 and g.population.people.size()==70,"live traffic and crossing counts remain constant")
	if failures.is_empty():
		print("LANTERN_PARK_OK parks=2 mounted=30 slots=36 traffic=48/70 walked=",snappedf(inbound,0.01)," day_motion=",snappedf(move_day,0.01)," night_motion=",snappedf(move_night,0.01)," peak_local=",max_poses," readable_map=true public_return=true solid_rim=true neutral=true")
	quit(0 if failures.is_empty() else 1)
