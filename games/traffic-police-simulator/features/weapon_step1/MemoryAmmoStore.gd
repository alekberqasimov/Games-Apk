extends "res://features/weapon_step1/AmmoStore.gd"
## Изолированное демонстрационное хранилище. Не сохраняет данные игрока.
var _stock: Dictionary = {}

func seed(stock: Dictionary) -> void:
	_stock.clear()
	for token in stock:
		if token is StringName or token is String:
			var amount: Variant = stock[token]
			if amount is int and int(amount) > 0:
				_stock[StringName(token)] = mini(int(amount), 99)

func available(token: StringName) -> int:
	return int(_stock.get(token, 0))

func withdraw(token: StringName, requested: int) -> int:
	var taken: int = clampi(requested, 0, available(token))
	if taken > 0: _stock[token] = available(token) - taken
	return taken
