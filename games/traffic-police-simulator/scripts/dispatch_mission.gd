extends RefCounted
# Fictional dispatch scenarios; all timings and rewards are game balance.
const OFFER_TIME := 25.0
const CALL_TIME := 180.0
const SERVICE_TIME := 5.0
const MULTI_CRASH := 5
const ROADWORKS := 6
const LOST_CARGO := 7
const CATALOG := [
	{"name":"ДТП","clue":"Повреждён бампер, на дороге обломки. Водитель в безопасности.","bonus":100,"points":35,"priority":1,"service":"tow"},
	{"name":"Поломка","clue":"Двигатель не запускается, горит аварийная сигнализация. Следов удара нет.","bonus":70,"points":25,"priority":0,"service":"tow"},
	{"name":"Помощь водителю","clue":"Автомобиль исправен. Водитель просит помощь в продолжении пути.","bonus":45,"points":20,"priority":0,"service":""},
	{"name":"Медицинская помощь","clue":"Водитель остановился и просит медицинскую помощь. Машина без повреждений.","bonus":120,"points":40,"priority":2,"service":"ambulance"},
	{"name":"Задымление авто","clue":"Из моторного отсека идёт дым. Водитель покинул автомобиль.","bonus":140,"points":45,"priority":2,"service":"fire"},
	{"name":"ДТП","clue":"На одной полосе остановлены два автомобиля со следами повреждений. Движение затруднено.","bonus":160,"points":50,"priority":1,"service":"tow"},
	{"name":"Дорожные работы","clue":"Машина дорожной службы и временные знаки сужения полосы. Требуется организовать проезд.","bonus":80,"points":30,"priority":1,"service":""},
	{"name":"Потерянный груз","clue":"Оба предмета убраны. Проверьте, что движение можно возобновить.","bonus":65,"points":25,"priority":0,"service":""}
]
# Scene-specific procedures and a single actionable confirmation.
# These are fictional game tasks, not real-world emergency instructions.
const OPERATIONS := [
	{"secure":"Оградить место","survey":"Осмотреть ущерб","secure_hint":"Обозначьте место ДТП и ограничьте проезд.","survey_hint":"Зафиксируйте повреждения и отсутствие пострадавших."},
	{"secure":"Обозначить авто","survey":"Проверить поломку","secure_hint":"Обозначьте остановившийся автомобиль.","survey_hint":"Выясните причину остановки: поломка или столкновение."},
	{"secure":"Подойти к водителю","survey":"Уточнить просьбу","secure_hint":"Установите контакт с водителем.","survey_hint":"Уточните, почему водитель остановился и какая помощь нужна."},
	{"secure":"Оградить место","survey":"Уточнить состояние","secure_hint":"Обеспечьте доступ медицинской службы.","survey_hint":"Подтвердите запрос медицинской помощи."},
	{"secure":"Оградить зону","survey":"Осмотреть издали","secure_hint":"Обозначьте опасную зону, не приближайтесь к дыму.","survey_hint":"Подтвердите задымление и что водитель вне авто."},
	{"secure":"Оградить оба авто","survey":"Учесть участников","secure_hint":"Обозначьте оба автомобиля и затруднение движения.","survey_hint":"Зафиксируйте двух участников и оба номерных знака."},
	{"secure":"Обозначить сужение","survey":"Проверить проезд","secure_hint":"Обозначьте участок дорожных работ.","survey_hint":"Проверьте, что проезд организован и не требует эвакуации."},
	{"secure":"Убрать предмет 1/2","survey":"Убрать предмет 2/2","secure_hint":"Подойдите к метке первого предмета.","survey_hint":"Подойдите к метке второго предмета."}
]
var decision_text := ""
var phase := "idle"
var target := -1
var kind := 0
var serial := 0
var remaining := 0.0
var elapsed := 0.0
var errors := 0
var cargo_collected := 0

func service_role() -> String:
	return String(CATALOG[kind]["service"]) if active() else ""

func priority_name() -> String:
	return ["Обычный","Повышенный","Срочный"][int(CATALOG[kind]["priority"])]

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
	cargo_collected=0
	decision_text=""
	return true

func reset() -> void:
	phase="idle"
	target=-1
	remaining=0.0
	elapsed=0.0
	errors=0
	cargo_collected=0
	decision_text=""

func cargo_index() -> int:
	if kind!=LOST_CARGO: return -1
	return 0 if phase=="secure" else (1 if phase=="survey" else -1)

func act(on_foot_near: bool) -> bool:
	match phase:
		"offered":
			phase="enroute"
			remaining=120.0 if int(CATALOG[kind]["priority"])==2 else CALL_TIME
			return true
		"enroute":
			if on_foot_near:
				phase="secure"
				return true
		"secure":
			if on_foot_near:
				if kind==LOST_CARGO: cargo_collected=1
				phase="survey"
				return true
		"survey":
			if on_foot_near:
				if kind==LOST_CARGO: cargo_collected=2
				phase="decision"
				return true
	return false

func participant_count() -> int:
	return 2 if kind==MULTI_CRASH else 1

func incident_title() -> String:
	if kind in [0,MULTI_CRASH]:
		return "ДТП · %d авто"%participant_count()
	return String(CATALOG[kind]["name"])

# The scene already identifies the incident. Show one relevant next action,
# not a quiz containing impossible scenarios or deliberate wrong choices.
func decision_options() -> Array:
	match kind:
		0: return ["Оформить ДТП · 1 авто"]
		1: return ["Оформить поломку · эвакуатор"]
		2: return ["Подтвердить оказание помощи"]
		3: return ["Передать скорой помощи"]
		4: return ["Передать пожарной службе"]
		MULTI_CRASH: return ["Оформить ДТП · 2 авто"]
		ROADWORKS: return ["Подтвердить безопасный проезд"]
		LOST_CARGO: return ["Открыть проезд"]
	return []

func expected_decision() -> int:
	return 0

func decide(choice: int,on_foot_near: bool) -> String:
	if phase!="decision" or not on_foot_near or choice<0 or choice>=decision_options().size():
		return ""
	if kind==LOST_CARGO and cargo_collected!=2: return ""
	decision_text=String(decision_options()[choice])
	phase="service"
	remaining=SERVICE_TIME
	return "accepted"

func tick(dt: float) -> String:
	if not active():
		return ""
	remaining=maxf(0.0,remaining-dt)
	if phase!="offered":
		elapsed+=dt
	if remaining>0.00001:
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
		"secure": return String(OPERATIONS[kind]["secure"])
		"survey": return String(OPERATIONS[kind]["survey"])
		"service": return "Служба в пути"
		_: return ""

func instructions() -> String:
	match phase:
		"offered": return "Приоритет: %s. Сообщение об остановившемся автомобиле."%priority_name()
		"enroute": return "Следуйте к оранжевой метке, выйдите и подойдите к автомобилю."
		"secure": return String(OPERATIONS[kind]["secure_hint"])
		"survey": return String(OPERATIONS[kind]["survey_hint"])
		"decision": return incident_title()+" · "+String(CATALOG[kind]["clue"])
		"service": return "Решение принято. Завершение через 5 секунд."
		_: return ""
