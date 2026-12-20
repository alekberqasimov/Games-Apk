extends Control
## Указатель виртуальной области в окне игры, не отдельная камера.
var compact := false

func _draw() -> void:
	var gap: float = 4.0 if compact else 9.0
	var length: float = 7.5 if compact else 10.0
	var color := Color("#9cf1dd") if compact else Color("#d4e4ec")
	for ray in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(ray*gap,ray*(gap+length),Color("#1b2630"),4.0,true)
		draw_line(ray*gap,ray*(gap+length),color,2.0,true)
