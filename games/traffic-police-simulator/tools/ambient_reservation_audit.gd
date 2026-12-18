extends SceneTree
var g
var failures:=0
func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated" or "--traffic-qa" not in OS.get_cmdline_user_args(): quit(2); return
	call_deferred("run")
func check(value: bool,text: String) -> void:
	if value: return
	failures+=1
	printerr("AMBIENT_RESERVATION_FAIL ",text)
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var all: Array[int]=g.ambient_patrol_ids.duplicate()
	var event: Dictionary={}
	for id in all:
		var car: Dictionary=g.cars[id]
		if car.get("unit_kind")=="motorcycle" or car.node.position.distance_to(g.STATION_POINT)<65.0: continue
		g.ambient_patrol_ids.assign([id])
		if g.zone_events.try_start(3):
			event=g.zone_events.last_event
			break
	if event.is_empty():
		check(false,"fixture needs a single suitable car for a live district dispatch")
		quit(1)
		return
	var unit: int=event.unit
	g.officer.position=Vector3(-7.0,0.16,118.0)
	g.career.rank_index=9
	g.career.player_on_duty=true
	g.career.active=true
	var mode: String=OS.get_cmdline_user_args()[0]
	if mode=="escort":
		g.begin_escort_duty()
		print("AMBIENT_RESERVATION escort=",g.escort_unit_id," reserved=",unit," route=",g.cars[unit].patrol_goals," notice=",g.notice)
		check(g.escort_unit_id<0,"a district unit is not offered for escort while dispatched")
		if g.escort_unit_id==unit:
			var escort_route: Array=g.cars[unit].patrol_goals.duplicate()
			g.zone_events.settle(event.district)
			print("AMBIENT_SETTLE escort route_before=",escort_route," route_after=",g.cars[unit].patrol_goals)
			check(g.cars[unit].patrol_goals==escort_route,"district cleanup must not overwrite an active escort route")
	else:
		var row: Dictionary=g.custody.handoff("citizen",g.PoliceRecords.citizen_profile(19),1,true)
		g.transfers.enqueue(g,row,g.officer.position)
		print("AMBIENT_RESERVATION custody=",row.get("transfer")," active=",g.transfers.jobs.keys()," reserved=",unit)
		check(row.get("transfer")=="queued" and not g.transfers.jobs.has(unit),"custody waits when the only physical crew is booked")
		g.zone_events.settle(event.district)
		g.transfers.assign(g)
		check(row.get("transfer")=="inbound" and g.transfers.jobs.has(unit),"released physical crew now serves queued transfer")
	if failures==0: print("AMBIENT_RESERVATION_OK ",mode)
	quit(0 if failures==0 else 1)
