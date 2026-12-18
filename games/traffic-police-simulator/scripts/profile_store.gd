extends RefCounted
## Keep the previous complete checkpoint. Promotion of a verified, same-directory
## staging file is the only operation that changes the primary player save.

const PRIMARY := "user://patrol_profile.cfg"
const BACKUP := PRIMARY + ".bak"
const STAGED := PRIMARY + ".next"
const BACKUP_STAGE := BACKUP + ".next"

static func _read(path: String, cfg: ConfigFile) -> bool:
	cfg.clear()
	if not FileAccess.file_exists(path) or cfg.load(path)!=OK:
		return false
	# Legacy profiles can have several layouts. An empty or settings-only file
	# is never a valid gameplay checkpoint.
	return cfg.has_section_key("career","score") or cfg.has_section_key("progression","state") or cfg.has_section_key("employment","state") or cfg.has_section_key("civilian_taxi","state")

static func load_into(cfg: ConfigFile) -> String:
	if _read(PRIMARY,cfg):
		return "primary"
	if _read(BACKUP,cfg):
		return "backup"
	cfg.clear()
	return "damaged" if FileAccess.file_exists(PRIMARY) or FileAccess.file_exists(BACKUP) else "new"

static func _copy(from: String, to: String) -> Error:
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(from),ProjectSettings.globalize_path(to))

static func _replace(from: String, to: String) -> Error:
	# Both paths are siblings, so the filesystem can replace the name in place.
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from),ProjectSettings.globalize_path(to))

static func save(cfg: ConfigFile) -> Error:
	var result:=cfg.save(STAGED)
	if result!=OK: return result
	var check:=ConfigFile.new()
	if not _read(STAGED,check): return ERR_FILE_CORRUPT
	# Verify the emitted bytes, not Variant equality after parsing. ConfigFile
	# intentionally rounds serialized vectors and canonicalizes typed values.
	if FileAccess.get_file_as_string(STAGED)!=cfg.encode_to_text():
		return ERR_FILE_CORRUPT

	if FileAccess.file_exists(PRIMARY):
		var old:=ConfigFile.new()
		if _read(PRIMARY,old):
			result=_copy(PRIMARY,BACKUP_STAGE)
			if result!=OK: return result
			result=_replace(BACKUP_STAGE,BACKUP)
			if result!=OK: return result
		else:
			# Keep the damaged bytes for recovery rather than silently replacing them.
			var path: String=PRIMARY+".corrupt."+str(int(Time.get_unix_time_from_system()))+"."+str(Time.get_ticks_usec())
			result=_copy(PRIMARY,path)
			if result!=OK: return result
	return _replace(STAGED,PRIMARY)
