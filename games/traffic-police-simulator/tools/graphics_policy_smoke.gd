extends SceneTree
const ProfileStore=preload("res://scripts/profile_store.gd")
var g

func _initialize() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated": quit(2); return
	call_deferred("run")

func launch() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)

func restart() -> void:
	g.free()
	launch()

func tap(b: Button) -> void:
	if b in [g.quality_button,g.quality_mode_button] and not g.foot_tools_open:
		tap(g.foot_tools_button)
	var p:=b.get_global_rect().get_center()
	assert(b.visible and not b.disabled and g.hit_button(p)==b)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=11
		e.position=g.ui.transform*p
		e.pressed=down
		root.push_input(e,true)

func stressed() -> int:
	var advanced:=0
	for i in range(420):
		if g.observe_graphics_frame(0.2): advanced+=1
	return advanced

func legacy(profile: int, ultra: bool) -> void:
	var state:=ConfigFile.new()
	state.set_value("career","score",99)
	state.set_value("graphics","quality",profile)
	state.set_value("graphics","ultra_low",ultra)
	assert(ProfileStore.save(state)==OK)

func run() -> void:
	assert(not FileAccess.file_exists(ProfileStore.PRIMARY))
	launch()
	assert(g.profession=="none" and not g.graphics_auto and g.effective_quality()==1 and Engine.max_fps==45)
	assert(g.foot_tools_button.visible and not g.quality_button.visible and not g.weather_button.visible)
	tap(g.foot_tools_button)
	assert(g.quality_button.visible and g.weather_button.visible)
	tap(g.foot_tools_button)
	assert(not g.quality_button.visible and not g.weather_button.visible)
	tap(g.quality_button)
	assert(g.effective_quality()==2 and g.quality_button.text=="High · 60" and g.quality_mode_button.text=="Графика: вручную")
	for i in range(3):
		g._notification(NOTIFICATION_APPLICATION_PAUSED)
		g._notification(NOTIFICATION_APPLICATION_RESUMED)
		assert(stressed()==0 and g.effective_quality()==2 and not g.effective_ultra() and g.camera.far==180.0 and Engine.max_fps==60)
	restart()
	assert(not g.graphics_auto and g.effective_quality()==2 and not g.effective_ultra() and Engine.max_fps==60)
	tap(g.quality_button)
	assert(g.effective_ultra() and g.camera.far==75.0)
	restart()
	assert(g.effective_ultra() and g.quality_button.text=="Ultra Low · 30")
	tap(g.quality_button)
	assert(not g.effective_ultra() and g.effective_quality()==0 and g.camera.far==100.0)
	restart()
	assert(not g.graphics_auto and g.effective_quality()==0 and not g.effective_ultra() and g.camera.far==100.0)
	tap(g.quality_mode_button)
	assert(g.graphics_auto and g.effective_quality()==2 and g.quality_mode_button.text=="Авто · мин. Low")
	assert(stressed()==2 and g.effective_quality()==0 and not g.effective_ultra() and g.camera.far==100.0)
	tap(g.quality_mode_button)
	assert(g.graphics_floor==1 and g.quality_mode_button.text=="Авто · мин. Med")
	assert(stressed()==1 and g.effective_quality()==1 and not g.effective_ultra())
	restart()
	assert(g.graphics_auto and g.graphics_floor==1 and g.effective_quality()==2 and stressed()==1 and g.effective_quality()==1)
	tap(g.quality_button)
	assert(not g.graphics_auto and g.effective_quality()==0 and not g.effective_ultra())
	legacy(2,false)
	restart()
	assert(g.score==99 and not g.graphics_auto and g.effective_quality()==2 and stressed()==0)
	legacy(0,true)
	restart()
	assert(g.score==99 and not g.graphics_auto and g.effective_ultra())
	print("GRAPHICS_POLICY_OK manual=true startup=true resume=true restart=true low_not_ultra=true legacy=true auto_floor=Low/Med real_touch=true")
	quit()
