extends RefCounted
# Small, unlabeled world decoration: flat paths and venue cues, no extra AI,
# no point lights, and no collision mesh in an active traffic corridor.
const STYLE:=["park","stop","market","alley","court"]

static func paint(g,point: Vector3,size: Vector3,mat: Material) -> void:
	g.art.cube(g,point,size,mat)

static func accents(g) -> void:
	var art=g.art
	var green: Material=art.material(Color("#698a73"),0.87)
	var warm: Material=art.material(Color("#daa85b"),0.81)
	var blue: Material=art.material(Color("#44798b"),0.79)
	var ink: Material=art.material(Color("#344b56"),0.88)
	var cream: Material=art.material(Color("#eee3bc"),0.82)
	# Park warm-up mark, jogging route breadcrumbs, conversational picnic space.
	for x in [-134,-132,-130,-128,-126]:
		paint(g,Vector3(x,0.24,55.95),Vector3(0.72,0.025,0.16),green)
	for x in [-121.35,-119.72,-118.09]:
		paint(g,Vector3(x,0.178,58.55),Vector3(1.52,0.025,0.48),green)
	paint(g,Vector3(-132.0,0.196,69.1),Vector3(3.2,0.027,1.52),green)
	for x in [-133.2,-131.4,-130.5]:
		paint(g,Vector3(x,0.217,69.1),Vector3(0.12,0.022,1.34),cream)
	# Bus stop queue bands and a recognizable route panel against the facade.
	for z in [35.40,36.77,38.12,39.45,40.78,42.11]:
		paint(g,Vector3(9.79,0.181,z),Vector3(0.26,0.014,0.83),warm)
	paint(g,Vector3(12.56,1.79,40.55),Vector3(0.06,0.81,0.78),blue)
	paint(g,Vector3(12.51,1.93,40.55),Vector3(0.032,0.075,0.56),cream)
	for z in [40.38,40.59,40.78]:
		paint(g,Vector3(12.51,1.67,z),Vector3(0.032,0.085,0.12),cream)
	# Market stall fabric and queue markers; roof clears standing pedestrians.
	for i in range(8):
		paint(g,Vector3(-11.93,2.67,-69.7+float(i)*0.43),Vector3(1.48,0.10,0.415),warm if i%2==0 else ink)
	for z in [-70.15,-68.3,-66.45,-64.6]:
		paint(g,Vector3(-10.33,0.181,z),Vector3(0.45,0.014,0.12),warm)
	# Alley reading nook: gently colored paving and a wall plaque.
	for z in [-54.2,-52.9,-51.6,-50.3]:
		paint(g,Vector3(12.27,0.18,z),Vector3(0.20,0.016,0.75),green)
	paint(g,Vector3(12.54,1.73,-50.9),Vector3(0.045,0.58,1.65),green)
	for z in [-51.41,-50.91,-50.41]:
		paint(g,Vector3(12.50,1.73,z),Vector3(0.042,0.16,0.24),cream)
	# Courtyard chalk game / hop markers well outside the drivable road.
	for row in range(6):
		var zx: float=63.18+float(row)*0.70
		for side in ([-1,1] if row%2 else [0]):
			paint(g,Vector3(10.93+0.36*side,0.18,zx),Vector3(0.55,0.016,0.56),blue if row%2==0 else warm)

static func activity(p: Dictionary,night: bool) -> String:
	var z: int=p.zone
	var k: int=p.slot
	if z==0:
		if k==0: return "bench_rest"
		if k==1: return "stroll" if night else "jog"
		if k in [2,3]: return "park_chat"
		if k==4: return "park_watch"
		return "stretch" if not night else "park_watch"
	if z==1:
		if k in [0,1]: return "bus_wait"
		if k in [2,3]: return "bus_chat"
		return "route_check"
	if z==2:
		if k in [0,4]: return "stall_sell"
		if k==1: return "stall_browse"
		if k in [2,3]: return "stall_queue"
		return "market_rest"
	if z==3:
		if k in [0,3,4]: return "quiet_read" if not night else "quiet_rest"
		if k==1: return "stroll"
		return "quiet_watch"
	if z==5:
		if k==0: return "lantern_rest"
		if k==1: return "garden_jog" if not night else "lantern_walk"
		if k in [2,3]: return "lantern_chat"
		if k==4: return "lantern_picture"
		return "pavilion_walk"
	if k==3: return "yard_walk"
	if k in [1,2,5]: return "yard_game" if not night else "yard_chat"
	return "yard_rest"

static func facing(p: Dictionary) -> Vector3:
	var home: Vector3=p.home
	match String(p.activity):
		"bus_wait": return home+Vector3(-1.0,0,0)
		"route_check": return Vector3(12.60,0.16,40.55)
		"stall_sell": return home+Vector3(1.0,0,0)
		"stall_queue","stall_browse": return Vector3(-12.0,0.16,-68.9)
		"yard_game": return Vector3(10.93,0.16,65.1)
		"lantern_picture": return Vector3(126.0,0.16,-42.4)
		"quiet_read","quiet_watch": return home+Vector3(-0.8,0,0.4)
	return home

static func movable(p: Dictionary,at: float) -> Vector3:
	var home: Vector3=p.home
	match String(p.activity):
		"jog","stroll":
			if p.zone==0: return home+Vector3(sin(at)*3.2,0,0.31*sin(at*2.0))
		"garden_jog","lantern_walk":
			return home+Vector3(0.27*sin(at*2.0),0,4.10*sin(at))
		"pavilion_walk":
			return home+Vector3(2.23*sin(at),0,0.20*sin(2.0*at))
		"stall_browse":
			return home+Vector3(-0.25*(0.5+0.5*sin(at)),0,1.02*sin(at))
		"yard_walk":
			return home+Vector3(0.24*sin(at*2.0),0,1.10*sin(at))
	return home+Vector3(0,0,1.14*sin(at))

static func pace(p: Dictionary) -> float:
	return 2.37 if p.activity in ["jog","garden_jog"] else (0.82 if p.activity=="stall_browse" else 1.33)
