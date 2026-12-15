extends RefCounted
# Fictional dispatch scenarios; all timings and rewards are game balance.
const OFFER_TIME := 25.0
const CALL_TIME := 180.0
const SERVICE_TIME := 5.0
const MULTI_CRASH := 5
const ROADWORKS := 6
const CATALOG := [
	{"name":"ДТП","clue":"Повреждён бампер, на дороге обломки. Водитель в безопасности.","bonus":100,"points":35,"priority":1,"service":"tow"},
	{"name":"Поломка","clue":"Двигатель не запускается, горит аварийная сигнализация. Следов удара нет.","bonus":70,"points":25,"priority":0,"service":"tow"},
	{"name":"Помощь водителю","clue":"Автомобиль исправен. Водитель просит помощь в продолжении пути.","bonus":45,"points":20,"priority":0,"service":""},
	{"name":"Медицинская помощь","clue":"Водитель остановился и просит медицинскую помощь. Машина без повреждений.","bonus":120,"points":40,"priority":2,"service":"ambulance"},
	{"name":"Задымление авто","clue":"Из моторного отсека идёт дым. Водитель покинул автомобиль.","bonus":140,"points":45,"priority":2,"service":"fire"},
	{"name":"ДТП: два авто","clue":"На одной полосе остановлены два автомобиля со следами повреждений. Движение затруднено.","bonus":160,"points":50,"priority":1,"service":"tow"},
	{"name":"Дорожные работы","clue":"Машина дорожной службы и временные знаки сужения полосы. Требуется организовать проезд.","bonus":80,"points":30,"priority":1,"service":""}
]
var phase := "idle"
var target := -1
var kind := 0
var serial := 0
var remaining := 0.0
var elapsed := 0.0
var errors := 0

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
			remaining=120.0 if int(CATALOG[kind]["priority"])==2 else CALL_TIME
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
	if choice<0 or choice>=CATALOG.size():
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
		"secure": return "Поставить конусы"
		"survey": return "Осмотреть"
		"service": return "Служба в пути"
		_: return ""

func instructions() -> String:
	match phase:
		"offered": return "Приоритет: %s. Сообщение об остановившемся автомобиле."%priority_name()
		"enroute": return "Следуйте к оранжевой метке, выйдите и подойдите к автомобилю."
		"secure": return "Установите сигнальные конусы."
		"survey": return "Осмотрите автомобиль и выясните причину."
		"report": return String(CATALOG[kind]["clue"])
		"service": return "Доклад принят. Завершение через 5 секунд."
		_: return ""
