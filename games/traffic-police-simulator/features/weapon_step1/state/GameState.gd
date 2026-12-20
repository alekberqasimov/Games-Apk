extends Node
## Совместимый интерфейс к настоящим кошельку и должности Patrol, без дублирования полей или файлов.
enum Job { NONE, DPS, POLICE }
signal money_changed(amount: int)
signal job_changed(value: int)
var _owner: WeakRef
var money: int:
	get:
		var gear=_gear()
		return gear.money() if gear!=null else 0
var current_job: Job:
	get:
		var gear=_gear()
		return (gear.job() as Job) if gear!=null else Job.NONE

func _gear():
	var game: Node=_owner.get_ref() as Node if _owner!=null else null
	return game.player_gear if is_instance_valid(game) and not game.is_queued_for_deletion() else null

func bind_game(game: Node) -> void:
	var old=_gear()
	if old!=null:
		if old.money_changed.is_connected(_money): old.money_changed.disconnect(_money)
		if old.job_changed.is_connected(_job): old.job_changed.disconnect(_job)
	_owner=weakref(game)
	game.player_gear.money_changed.connect(_money)
	game.player_gear.job_changed.connect(_job)

func _money(value: int) -> void:
	money_changed.emit(value)

func _job(value: int) -> void:
	job_changed.emit(value)
