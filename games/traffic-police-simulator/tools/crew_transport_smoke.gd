extends SceneTree
# Real world, real traffic and case handlers. Keep the player's profile isolated.
func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")

func probe() -> void:
	var hz:=60 if "--physics-60" in OS.get_cmdline_user_args() else 20
	var dt:=1.0/float(hz)
	var packed=load("res://main.tscn")
	var game=packed.instantiate()
	root.add_child(game)
	# Restrict this queue-capacity scenario to two units; the real city keeps eight.
	assert(game.ambient_patrol_ids.size()>=2)
	game.ambient_patrol_ids.resize(2)
	assert(game.test_mode and not game.is_physics_processing())
	assert(game.cars.size()==48 and game.population.people.size()==70)
	var car=game.patrol_car
	for style in [0,1,2]:
		car.rebuild_shell(game.art,style,"TEST")
		var doors=car.doors
		assert(doors.hinges.size()==4)
		for slot in range(4):
			doors.play(slot)
			doors.tick(0.4)
			assert(doors.active_mask==1<<slot)
			assert(doors.hinges[slot].rotation.y*(-1 if slot%2==0 else 1)>1.0)
			doors.tick(0.2,true)
			assert(doors.active_mask==0 and doors.hinges[slot].rotation.y==0.0)
	game.officer.position=car.position+Vector3(1.95,0,0).rotated(Vector3.UP,car.rotation.y)
	game.enter_exit_vehicle()
	assert(game.driving and car.doors.active_mask==2)
	car.doors.tick(1.6)
	game.enter_exit_vehicle()
	assert(not game.driving and car.doors.active_mask in [1,2])
	car.doors.tick(1.6)
	var person=game.population.people[3]
	game.officer.position=person["body"].position
	game.open_citizen_contact()
	game.query_citizen("documents")
	game.query_citizen("database")
	game.request_or_handoff("citizen")
	game.update_field_support(4.9)
	game.request_or_handoff("citizen")
	assert(game.field_support.active() and game.transfers.jobs.is_empty())
	game.update_field_support(0.1)
	game.request_or_handoff("citizen")
	assert(game.no_open_cases() and not game.field_support.active())
	assert(game.transfers.jobs.size()==1 and not person["body"].visible)
	assert(game.custody.history[0]["transfer"]=="inbound")
	var other=game.cars[7]
	other.merge(game.PoliceRecords.profile(7),true)
	other["state"]="parked"
	game.officer.position=other["node"].position+Vector3(2.0,0.16,0)
	game.stopped_car=7
	game.inspect_documents()
	for group in range(game.Rulebook.GROUPS.size()):
		game.run_check(group)
	game.charges.assign(game.Rulebook.actual(other))
	game.request_or_handoff("driver")
	game.update_field_support(5.0)
	game.request_or_handoff("driver")
	assert(game.no_open_cases() and game.transfers.jobs.size()==2)
	assert(game.custody.history[1]["source"]=="driver" and other["state"]=="impounded")
	var third=game.custody.handoff("citizen",game.PoliceRecords.citizen_profile(19),1,true)
	game.transfers.enqueue(game,third,Vector3(-8,0.16,33))
	assert(third["transfer"]=="queued" and game.transfers.waiting.size()==1)
	var rep=game.career.reputation
	game.update_hud()
	assert(game.overlay.transport_positions.size()==2 and game.overlay.ambient_patrol_positions.size()==game.AMBIENT_PATROL_COUNT-2)
	game.show_history()
	game.show_custody_history()
	assert(game.tablet_result.text.contains("К месту") and game.tablet_result.text.contains("Ожидает машину"))
	game.close_tablet()
	var phases={}
	var previous={}
	var snapshot=""
	var t=0
	while not game.transfers.jobs.is_empty() and t<720*hz:
		game.advance_traffic(dt)
		t+=1
		for id in game.transfers.jobs.keys():
			var c=game.cars[id]
			var body=c["node"]
			var job=game.transfers.jobs[id]
			var row=job["row"]
			var phase=row["transfer"]
			var stamp=str(row["id"])+phase
			if not phases.has(stamp):
				print("CREW unit=",c["plate"]," case=",row["id"]," phase=",phase," seconds=",t*dt," lane=",c["edge"])
				phases[stamp]=true
			if previous.has(id):
				assert(body.position.distance_to(previous[id])<0.8)
			previous[id]=body.position
			if phase in ["boarding","intake"]:
				assert(not c["turning"] and c["speed"]==0.0 and c["state"]=="parked")
				if phase=="intake":
					assert(body.position.distance_to(game.STATION_POINT)<=17.0)
				if job["t"]>0.4 and job["t"]<1.8:
					assert(job["doors"].hinges[3].rotation.y>1.0)
					assert(job["passenger"].visible and job["deputy"].visible)
					phases[stamp+"open"]=true
			elif phase=="enroute":
				assert(job["doors"].active_mask==0 and not job["passenger"].visible)
				if snapshot.is_empty():
					var file=ConfigFile.new()
					file.set_value("custody","state",game.custody.serialize())
					snapshot=file.encode_to_text()
		for id in game.ambient_patrol_ids:
			if not game.transfers.jobs.has(id):
				previous.erase(id)
	if not game.transfers.jobs.is_empty():
		for id in game.transfers.jobs.keys():
			var c=game.cars[id]
			var job=game.transfers.jobs[id]
			print("CREW_TIMEOUT ",id," phase=",job["row"]["transfer"]," edge=",c["edge"]," s=",c["s"]," turning=",c["turning"]," stop=",job["stop"]["edge"]," s=",job["stop"]["s"])
		quit(4)
		return
	for row in game.custody.history:
		assert(row["transfer"]=="delivered" and not row.has("delivery_rep"))
		for key in ["boardingopen","enroute","intakeopen"]:
			assert(phases.has(str(row["id"])+key))
	assert(game.career.reputation==rep and game.custody.history.size()==3)
	assert(game.transfers.waiting.is_empty() and game.cars.size()==48)
	game.update_hud()
	assert(game.overlay.transport_positions.is_empty() and game.overlay.ambient_patrol_positions.size()==game.AMBIENT_PATROL_COUNT)
	var finished=game.custody.serialize()
	game.free()
	var next=packed.instantiate()
	root.add_child(next)
	next.ambient_patrol_ids.resize(2)
	var file=ConfigFile.new()
	assert(file.parse(snapshot)==OK)
	next.custody.restore(file.get_value("custody","state"))
	next.restore_custody_world()
	next.transfers.restore(next)
	next.transfers.restore(next)
	assert(next.transfers.jobs.size()==2 and next.transfers.waiting.size()==1)
	var loaded=false
	for job in next.transfers.jobs.values():
		if job["row"]["transfer"]=="enroute":
			assert(job["stop"]["edge"]==next.station_destination["edge"] and not job["passenger"].visible)
			loaded=true
	assert(loaded and not next.custody.active() and next.no_open_cases())
	next.free()
	var end=packed.instantiate()
	root.add_child(end)
	end.ambient_patrol_ids.resize(2)
	end.custody.restore(finished)
	end.transfers.restore(end)
	assert(end.transfers.jobs.is_empty() and end.custody.history.size()==3)
	assert(end.custody.handoff("citizen",end.PoliceRecords.citizen_profile(19),1,true).is_empty())
	assert(end.custody.begin("citizen",end.PoliceRecords.citizen_profile(31),1,true,false))
	end.officer.position=end.patrol_car.position+Vector3(2,0,0)
	end.custody_actor.position=end.officer.position
	end.custody_action()
	assert(end.custody.stage()=="onboard" and end.patrol_car.doors.active_mask in [4,8])
	print("CREW_TRANSPORT_SMOKE_OK delivered=3 crews=2 cars=48 citizens=70 doors=12 reload=true repeat_bonus=false seconds=",t*dt," hz=",hz)
	quit()
