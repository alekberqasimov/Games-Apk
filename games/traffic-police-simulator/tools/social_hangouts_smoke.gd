extends SceneTree
const Social=preload("res://scripts/social_city.gd")
var g
var faults: Array[String]=[]
var moves:=0
var max_local_animators:=0
func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	if ok: return
	faults.append(label)
	printerr("HANGOUTS_FAIL ",label)

func behavior(key: int,want: String) -> void:
	var p: Dictionary=g.social.people[key]
	check(p.activity==want and p.node.visible,"real visible activity "+want+" at slot "+str(key))

func scan(zone: int,hour: float,steps: int) -> void:
	var center: Vector3=Social.ZONES[zone].center
	g.officer.position=center+Vector3(0,0,2.4)
	for frame in range(steps):
		var prev: PackedVector3Array=[]
		for p in g.social.people: prev.append(p.node.position)
		g.social.tick(0.165,hour,center,true)
		g.gather_city_contacts()
		max_local_animators=maxi(max_local_animators,g.social.nearby_animators)
		for p in g.social.people:
			if not p.node.visible: continue
			var pos: Vector3=p.node.position
			check(not g.RoadNetwork.corridor(Vector2(pos.x,pos.z),-0.15),"visible actor stays on foot area "+str(p.id))
			var delta:=pos.distance_to(prev[int(p.id)])
			check(delta<0.41,"no hard snaps under local routine "+str(p.id)+" "+str(delta))
			if delta>0.025: moves+=1
		if frame%15==0:
			for i in range(zone*6,zone*6+6):
				for j in range(i+1,zone*6+6):
					var a: Node3D=g.social.people[i].node
					var b: Node3D=g.social.people[j].node
					check(a.position.distance_to(b.position)>0.50,"no actor overlap in zone "+str(zone)+" "+str(i)+"/"+str(j))
	
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(3): await process_frame
	check(g.cars.size()==48 and g.population.people.size()==70 and g.social.mounted_count()==30 and g.social.people.size()==36,"unchanged population caps")
	var count_start: int=g.career.xp
	var rep_start: int=g.career.reputation
	var cash_start: int=g.career.balance
	scan(0,13.0,30)
	behavior(0,"bench_rest")
	var sitter: Dictionary=g.social.people[0]
	var upper: Node3D=sitter.legs[0]
	var knee: Node3D=sitter.knees[0]
	check((knee.global_position-upper.global_position).dot(-sitter.node.global_basis.z)>0.3,"seated legs face forward rather than into the backrest")
	behavior(1,"jog")
	behavior(2,"park_chat")
	behavior(5,"stretch")
	var runner: Node3D=g.social.people[1].node
	g.officer.position=runner.position+Vector3(0.50,0,0)
	check(not g.social.step_allowed(g.social.people[1],g.officer.position),"runner avoids standing player")
	g.officer.position=Vector3(100,0.16,100)
	check(not g.social.step_allowed(g.social.people[1],Vector3(-126,0.16,84)),"runner never cut through street")
	scan(1,13.0,35)
	behavior(6,"bus_wait")
	behavior(11,"route_check")
	check(g.social.people[11].phone.visible,"route check uses visible prop")
	scan(2,13.0,45)
	behavior(12,"stall_sell")
	behavior(13,"stall_browse")
	behavior(14,"stall_queue")
	scan(3,13.0,40)
	behavior(18,"quiet_read")
	check(g.social.people[18].phone.visible,"quiet reading prop")
	scan(4,13.0,35)
	behavior(25,"yard_game")
	behavior(27,"yard_walk")
	var gathering: int=g.social.begin_gathering(1,"stop")
	check(gathering>=2 and g.social.begin_gathering(1,"stop")==0 and g.social.gatherings.size()==1,"one event reuses existing actors, cannot stack")
	scan(1,13.0,55)
	g.social.end_gathering(1)
	scan(1,13.0,64)
	check(not g.social.gatherings.has(1),"event disperses")
	check(g.social.begin_gathering(2,"market")>=2,"new event owns distinct region")
	scan(2,23.0,367)
	check(not g.social.gatherings.has(2),"missing external end is bounded")
	behavior(17,"market_rest")
	check(g.social.people[17].state in ["sleeping","sitting"],"shelter guest has visible night pose")
	check(g.career.xp==count_start and g.career.reputation==rep_start and g.career.balance==cash_start and g.citizens.observations.is_empty(),"ambient behavior does not auto-inspect or change pay/reputation")
	check(moves>100 and max_local_animators<18,"productive motion within nearby pose budget")
	if faults.is_empty(): print("SOCIAL_HANGOUTS_OK zones=5 slots=30 traffic=48/70 motion=",moves," peak_poses=",max_local_animators," no_snap=true player_gap=true no_penalty=true bounded_events=true")
	quit(0 if faults.is_empty() else 1)
