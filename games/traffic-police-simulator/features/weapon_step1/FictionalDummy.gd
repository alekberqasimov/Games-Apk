extends Area3D
## Нейтральный испытательный объект. Реальные игровые NPC не включены в эту группу.
var health: int = 100
var hits: int = 0

func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0: return
	hits += 1
	health = maxi(0, health - amount)
	_label_health()

func reset_arcade() -> void:
	health=100
	_label_health()

func _label_health() -> void:
	if has_node("Label"):
		var label := get_node("Label") as Label3D
		label.text = "ИГРОВАЯ МИШЕНЬ · %d/100" % health
