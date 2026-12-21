extends RefCounted
## Игровая витрина на существующем фасаде, а не торговая точка авторынка.
const ACCESS_POINT := Vector3(12.30,0.16,-44.0)
const ACCESS_RADIUS := 2.65
var facade: Node3D
var sign: Label3D

func install(game) -> void:
	facade=Node3D.new()
	facade.name="WeaponStorefront"
	game.add_child(facade)
	facade.position=Vector3(12.96,0.0,-44.0)
	var ink:=Color("#173c46")
	var trim:=Color("#d6b37c")
	var glass:=Color("#264f65")
	# Панели лежат поверх существующего здания; границы тротуара не меняются.
	game.box(facade,Vector3(0.01,1.58,0),Vector3(0.15,2.82,8.2),ink)
	for side: float in [-1.0,1.0]:
		game.box(facade,Vector3(-0.10,1.51,side*2.50),Vector3(0.08,1.81,2.68),trim)
		game.box(facade,Vector3(-0.16,1.51,side*2.50),Vector3(0.05,1.57,2.43),glass)
		game.box(facade,Vector3(-0.21,1.51,side*2.50),Vector3(0.04,1.62,0.053),trim)
	game.box(facade,Vector3(-0.13,1.22,0),Vector3(0.11,2.38,1.77),trim)
	game.box(facade,Vector3(-0.20,1.22,0),Vector3(0.05,2.21,1.59),glass)
	game.box(facade,Vector3(-0.24,1.04,0.51),Vector3(0.12,0.085,0.29),trim)
	game.box(facade,Vector3(-0.23,3.20,0),Vector3(0.28,0.85,8.0),ink)
	game.box(facade,Vector3(-0.17,3.65,0),Vector3(0.36,0.10,8.22),trim)
	sign=game.taxi.label3(facade,"МАГАЗИН ОРУЖИЯ",Vector3(-0.40,3.21,0),0.016,Color("#ffdf9d"),-PI/2)
	sign.name="WeaponShopSign"
	sign.visibility_range_end=55.0
	game.taxi.label3(facade,"ОРУЖИЕ   •   ПАТРОНЫ",Vector3(-0.23,2.70,0),0.0085,Color("#e4edf4"),-PI/2)
