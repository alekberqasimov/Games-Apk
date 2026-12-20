extends Node3D
## Заглушка мини-игры: результат случайный, не является измерением.
signal tested(result: float)

func use_on(target: Node) -> float:
	if not is_instance_valid(target) or not target.is_in_group(&"stage1_fictional_targets"):
		# Отказ не публикует результат; ноль остаётся в диапазоне интерфейса.
		return 0.0
	# TODO: позже заменить на target.get_alcohol_level()
	var result := randf()
	tested.emit(result)
	return result
