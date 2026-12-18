extends SceneTree

var game: Node
const ProfileStore = preload("res://scripts/profile_store.gd")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, problem: String) -> bool:
	if not ok:
		push_error("PROFILE_RECOVERY_FAIL "+problem)
		quit(1)
	return ok

func open_game() -> Node:
	var scene:=load("res://main.tscn") as PackedScene
	var item:=scene.instantiate()
	root.add_child(item)
	item.set_physics_process(false)
	return item

func run() -> void:
	if OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated":
		quit(2)
		return
	if not check(not FileAccess.file_exists(ProfileStore.PRIMARY),"fixture must not replace an existing profile"): return
	game=open_game()
	game.career.balance=120
	game.protocols.assign([{"number":1,"plate":"QA01","amount":12,"correct":true}])
	game.dispatch_log.assign([{"id":2,"type":"qa","plate":"QA01","result":"test","bonus":1}])
	game.save_profile()
	var cfg:=ConfigFile.new()
	if not check(ProfileStore.load_into(cfg)=="primary" and cfg.get_value("progression","state")["balance"]==120,"first checkpoint"): return
	game.career.balance=150
	game.save_profile()
	if not check(ProfileStore.load_into(cfg)=="primary" and cfg.get_value("progression","state")["balance"]==150 and FileAccess.file_exists(ProfileStore.BACKUP),"second checkpoint and backup"): return
	var damaged:=ConfigFile.new()
	damaged.set_value("controls","sensitivity",1.2)
	if not check(damaged.save(ProfileStore.PRIMARY)==OK,"simulate truncated/partial profile"): return
	game.free()
	game=open_game()
	if not check(game.profile_load_state=="backup" and game.career.balance==120 and game.protocols.size()==1 and game.dispatch_log.size()==1,"restart restored last good checkpoint"): return
	game.load_profile()
	if not check(game.protocols.size()==1 and game.dispatch_log.size()==1 and game.dispatch.serial==2,"reload must not duplicate records"): return
	# An abandoned partial staging file is not picked as a checkpoint.
	damaged.save(ProfileStore.STAGED)
	if not check(ProfileStore.load_into(cfg)=="backup","do not load abandoned staging file"): return
	game.career.balance=180
	game.save_profile()
	var copy_count:=0
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("patrol_profile.cfg.corrupt."):
			copy_count+=1
			if not check(cfg.load("user://"+file)==OK and cfg.has_section("controls"),"damaged bytes preserved"): return
	if not check(copy_count==1 and FileAccess.file_exists(ProfileStore.BACKUP),"backup and damaged snapshot preserved after successful new save"): return
	game.free()
	game=open_game()
	if not check(game.profile_load_state=="primary" and game.career.balance==180,"new checkpoint survives restart"): return
	print("PROFILE_RECOVERY_OK atomic=true backup=true damaged_preserved=true staging_ignored=true history_dedup=true")
	game.free()
	quit()
