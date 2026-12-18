extends SceneTree
# No APK, mocked collision or change to world timings: compare actual frozen
# broad-phase membership against the previous exact rebuild on live actors.
const Population=preload("res://scripts/pedestrian_population.gd")
const PASSES:=1200
var legacy_buckets: Dictionary={}

func _initialize() -> void:
	call_deferred("run")

func build_legacy(actors: Array[Node3D]) -> void:
	legacy_buckets.clear()
	for body in actors:
		if not body.visible: continue
		var p:=body.position
		var x0:=floori((p.x-Population.WALK_RADIUS)/Population.WALK_CELL)
		var z0:=floori((p.z-Population.WALK_RADIUS)/Population.WALK_CELL)
		var x1:=floori((p.x+Population.WALK_RADIUS)/Population.WALK_CELL)
		var z1:=floori((p.z+Population.WALK_RADIUS)/Population.WALK_CELL)
		for x in range(x0,x1+1):
			for z in range(z0,z1+1):
				var key:=Vector2i(x,z)
				if not legacy_buckets.has(key): legacy_buckets[key]=[]
				legacy_buckets[key].append(body)

func run() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	var p:=Population.new()
	var temp:=Node3D.new()
	root.add_child(temp)
	for i in range(70):
		var body:=Node3D.new()
		temp.add_child(body)
		body.position=Vector3(float(i/2)*13.0+float(i%5),0,float(i%3)*13.0)
		p.bodies.append(body)
	var old_elapsed:=0
	var new_elapsed:=0
	var checks:=0
	for frame in range(PASSES):
		for j in range(8):
			var body:=p.bodies[(j*7+frame/200)%p.bodies.size()]
			body.position.x+=0.082 if (frame/112)%2==0 else -0.082
		if frame%29==0:
			var altered:=p.bodies[frame%p.bodies.size()]
			altered.visible=not altered.visible
		if frame==630:
			# Replace an actor without changing count; no stale spatial handle.
			var removed:=p.bodies[21]
			var replacement:=Node3D.new()
			temp.add_child(replacement)
			replacement.position=removed.position+Vector3(20,0,2)
			p.bodies[21]=replacement
			removed.free()
		# Alternate run order to reduce timing-order bias.
		var started:=Time.get_ticks_usec()
		if frame%2==0:
			build_legacy(p.bodies)
			old_elapsed+=Time.get_ticks_usec()-started
			started=Time.get_ticks_usec()
			p.begin_vehicle_pass()
			new_elapsed+=Time.get_ticks_usec()-started
		else:
			p.begin_vehicle_pass()
			new_elapsed+=Time.get_ticks_usec()-started
			started=Time.get_ticks_usec()
			build_legacy(p.bodies)
			old_elapsed+=Time.get_ticks_usec()-started
		if p.walker_grid.size()!=legacy_buckets.size():
			push_error("WALKER_GRID_PARITY_FAIL key count")
			quit(1)
			return
		for key in legacy_buckets:
			var same: Array=p.walker_grid.get(key,[])
			var expected: Array=legacy_buckets[key]
			if same.size()!=expected.size():
				push_error("WALKER_GRID_PARITY_FAIL bucket size")
				quit(1)
				return
			for body in expected:
				if not same.has(body):
					push_error("WALKER_GRID_PARITY_FAIL lost live actor")
					quit(1)
					return
				checks+=1
		p.end_vehicle_pass()
	print("WALKER_GRID_AB_OK actors=70 passes=",PASSES," memberships=",checks," legacy_us=",float(old_elapsed)/PASSES," incremental_us=",float(new_elapsed)/PASSES)
	temp.free()
	quit()
