extends SceneTree
const ProfileStore=preload("res://scripts/profile_store.gd")
# Run only with an isolated XDG_DATA_HOME and explicit permission to write a QA profile.
func _initialize() -> void:
	if "--traffic-qa" not in OS.get_cmdline_user_args() or OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	call_deferred("probe")

func probe() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	assert(g.test_mode)
	if "--write-legacy" in OS.get_cmdline_user_args():
		g.score=321
		g.cases=7
		g.fine_total=240
		g.career.balance=1900
		g.quality=2
		g.sensitivity=1.4
		g.drive_mode=1
		g.dash.scale_index=2
		g.dash.inset_index=1
		g.dash.opacity_index=0
		g.dash.fuel=0.65
		g.save_profile()
		var legacy:=ConfigFile.new()
		assert(ProfileStore.load_into(legacy)=="primary")
		for key in ["mode","auto_floor"]: legacy.erase_section_key("graphics",key)
		assert(ProfileStore.save(legacy)==OK)
		print("PROFILE_LEGACY_WRITTEN")
	else:
		g.load_profile()
		assert(g.score==321 and g.cases==7 and g.fine_total==240 and g.career.balance==1900)
		assert(g.quality==2 and not g.graphics_auto and is_equal_approx(g.sensitivity,1.4) and g.drive_mode==1)
		assert(g.dash.scale_index==2 and g.dash.inset_index==1 and g.dash.opacity_index==0 and is_equal_approx(g.dash.fuel,0.65))
		g.frame_budget.limit=0
		g.apply_quality()
		g.save_profile()
		g.quality=1
		g.load_profile()
		assert(g.quality==2 and g.effective_quality()==2 and not g.graphics_auto)
		print("PROFILE_COMPAT_SMOKE_OK career=true controls=true preferred_quality=true fuel=true")
	quit()
