extends RefCounted
# Arcade mission rules. No ramming, weapons, or real police procedures.
const TIME_LIMIT := 90.0
const LOST_LIMIT := 18.0
const HOLD_SECONDS := 6.0
const BACKUP_DELAY := 20.0
var target := -1
var elapsed := 0.0
var lost_time := 0.0
var compliance := 0.0
var backup_requested := false
var backup_eta := 0.0

func active() -> bool:
	return target>=0

func reset() -> void:
	target=-1
	elapsed=0.0
	lost_time=0.0
	compliance=0.0
	backup_requested=false
	backup_eta=0.0

func start(index: int) -> void:
	reset()
	target=index

func request_backup() -> bool:
	if not active() or backup_requested:
		return false
	backup_requested=true
	backup_eta=BACKUP_DELAY
	return true

func tick(dt: float,distance: float,siren: bool,in_car: bool) -> String:
	if not active():
		return ""
	elapsed+=dt
	if backup_requested:
		backup_eta=maxf(0.0,backup_eta-dt)
	if distance>65.0:
		lost_time+=dt
	else:
		lost_time=maxf(0.0,lost_time-dt*2.0)
	if elapsed>=TIME_LIMIT or lost_time>=LOST_LIMIT:
		return "lost"
	var supported:=backup_requested and backup_eta<=0.0
	if in_car and siren and distance<=(32.0 if supported else 20.0):
		compliance=minf(HOLD_SECONDS,compliance+dt*(1.6 if supported else 1.0))
	else:
		compliance=maxf(0.0,compliance-dt*0.65)
	return "surrender" if compliance>=HOLD_SECONDS-0.0001 else ""
