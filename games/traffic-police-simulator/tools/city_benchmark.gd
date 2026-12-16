extends SceneTree
func _initialize() -> void:
	if not "--traffic-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("probe")
func probe() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	assert(game.test_mode and not game.is_physics_processing())
	assert(game.cars.size()==48 and game.population.people.size()==34)
	var samples=PackedInt64Array()
	var counter=0
	var sum=0
	for t in range(2700):
		var t0=Time.get_ticks_usec()
		game.advance_traffic(1.0/60.0)
		var cost=Time.get_ticks_usec()-t0
		if t>=300:
			samples.append(cost)
			sum+=cost
			if cost>16667:
				counter+=1
	samples.sort()
	print("CITY_BENCH samples=",samples.size()," mean_us=",sum/float(samples.size())," p50_us=",samples[1200]," p95_us=",samples[2280]," p99_us=",samples[2376]," max_us=",samples[-1]," over_16ms=",counter," hops=",game.route_transitions," walkers=",game.population.completed)
	quit()
