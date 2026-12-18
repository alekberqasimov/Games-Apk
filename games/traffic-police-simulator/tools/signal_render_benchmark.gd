extends SceneTree
const FRAMES:=3200
var g
var cache:=PackedInt32Array()
var parity_checks:=0

func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args(): quit(2); return
	call_deferred("run")

func old_path(t: int,verify: bool) -> void:
	# The exact RC5 import-level visual path for before/after native CPU testing.
	cache.fill(-1)
	var now:=float(t)/60.0
	for item in g.traffic_signals:
		var node_id:=int(item["node"])
		if cache[node_id]<0:
			cache[node_id]=0
			if not g.population.junction_blocked(node_id):
				if g.roads.green(node_id,0,now): cache[node_id]|=1
				if g.roads.green(node_id,1,now): cache[node_id]|=2
		var green: bool=(cache[node_id] & (1 << (int(item["dir"])%2)))!=0
		if verify:
			var lens:=item["lens"] as MeshInstance3D
			assert(lens.material_override==(g.signal_green_material if green else g.signal_red_material))
			parity_checks+=1
		if item.has("green") and bool(item["green"])==green: continue
		item["green"]=green
		if not verify:
			var lens:=item["lens"] as MeshInstance3D
			lens.material_override=g.art.material(Color("#6cdb96") if green else Color("#e45445"),0.25,0,0.75)

func cue(t: int) -> void:
	g.roads.manual_node=11 if t>1100 and t<1390 else -1
	g.roads.manual_ready=20.0
	g.roads.manual_axis=1
	if (t/160)%2==0: g.population.active_nodes[10]=true
	else: g.population.active_nodes.erase(10)

func timed(old: bool) -> float:
	for item in g.traffic_signals: item.erase("green")
	g.signal_last_mask.fill(-1)
	var start:=Time.get_ticks_usec()
	for t in range(FRAMES):
		cue(t)
		if old: old_path(t,false)
		else: g.update_signal_lenses(float(t)/60.0)
	return float(Time.get_ticks_usec()-start)/FRAMES

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	assert(g.test_mode and g.cars.size()==48 and g.population.people.size()==70)
	cache.resize(g.roads.nodes.size())
	for t in range(FRAMES):
		var now:=float(t)/60.0
		cue(t)
		g.update_signal_lenses(now)
		old_path(t,true)
	# A/B/B/A order to reduce startup and load bias in the same Godot process.
	var a:=timed(true)
	var b:=timed(false)
	var c:=timed(false)
	var d:=timed(true)
	print("SIGNAL_RENDER_AB_OK frames_each=",FRAMES," heads=",g.traffic_signals.size()," junctions=",g.roads.nodes.size()," parity=",parity_checks," legacy_us_per_frame=",(a+d)*0.5," grouped_us_per_frame=",(b+c)*0.5)
	quit()
