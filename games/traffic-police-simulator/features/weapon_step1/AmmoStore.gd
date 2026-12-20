extends RefCounted
## Минимальный контракт хранилища. Нет сервиса, сохранений и экономики.
func available(_token: StringName) -> int:
	return 0

## Возвращает фактически снятое целое количество от 0 до requested.
func withdraw(_token: StringName, _requested: int) -> int:
	return 0
