extends RefCounted
# Fictional dispatch scenarios; all timings and rewards are game balance.
const OFFER_TIME := 25.0
const CALL_TIME := 180.0
const SERVICE_TIME := 8.0
const CATALOG := [
	{"name":"ДТП","clue":"Повреждён бампер, на дороге обломки. Водитель в безопасности.","bonus":100,"points":35},
	{"name":"Поломка","clue":"Двигатель не запускается, горит аварийная сигнализация. Следов удара нет.","bonus":70,"points":25},
	{"name":"Помощь водителю","clue":"Автомобиль исправен. Водитель просит помощь в продолжении пути.","bonus":45,"points":20}
]
var phase := "idle"
var target := -1
var kind := 0
var serial := 0
var remaining := 0.0
var elapsed := 0.0
var errors := 0

func active() -> bool:
	return phase!="idle"

func begin(index: int,scenario: int) -> bool:
	if active() or index<0 or scenario<0 or scenario>=CATALOG.size():
		return false
	serial+=1
	target=index
	kind=scenario
	phase="offered"
	remaining=OFFER_TIME
	elapsed=0.0
	errors=0
	return true

func reset() -> void:
	phase="idle"
	target=-1
	remaining=0.0
	elapsed=0.0
	errors=0

func act(on_foot_near: bool) -> bool:
	match phase:
		"offered":
			phase="enroute"
			remaining=CALL_TIME
			return true
		"enroute":
			if on_foot_near:
				phase="secure"
				return true
		"secure":
			if on_foot_near:
				phase="survey"
				return true
		"survey":
			if on_foot_near:
				phase="report"
				return true
	return false

func classify(choice: int,on_foot_near: bool) -> String:
	if phase!="report" or not on_foot_near:
		return ""
	if choice!=kind:
		errors+=1
		return "wrong"
	phase="service"
	remaining=SERVICE_TIME
	return "accepted"

func tick(dt: float) -> String:
	if not active():
		return ""
	remaining=maxf(0.0,remaining-dt)
	if phase!="offered":
		elapsed+=dt
	if remaining>0.0:
		return ""
	if phase=="offered":
		return "expired"
	if phase=="service":
		return "complete"
	return "timeout"

func action_text() -> String:
	match phase:
		"offered": return "Принять вызов"
		"enroute": return "На месте"
		"secure": return "Поставить конусы"
		"survey": return "Осмотреть"
		"service": return "Служба в пути"
		_: return ""

func instructions() -> String:
	match phase:
		"offered": return "Диспетчер: сообщение об автомобиле, остановившемся на дороге."
		"enroute": return "Следуйте к оранжевой метке, выйдите и подойдите к автомобилю."
		"secure": return "Установите сигнальные конусы."
		"survey": return "Осмотрите автомобиль и выясните причину."
		"report": return String(CATALOG[kind]["clue"])
		"service": return "Заявка оформлена. Ожидайте расчистки участка."
		_: return ""
