extends RefCounted
# Scripted field handoff independent of traffic routing.
const ARRIVAL_SECONDS := 10.0
var source := ""
var key := -1
var remaining := 0.0

func active() -> bool:
	return key>=0

func request(kind: String,person_key: int) -> bool:
	if active() or person_key<0 or kind not in ["driver","citizen"]:
		return false
	source=kind
	key=person_key
	remaining=ARRIVAL_SECONDS
	return true

func matches(kind: String,person_key: int) -> bool:
	return active() and source==kind and key==person_key

func ready(kind: String,person_key: int) -> bool:
	return matches(kind,person_key) and remaining<=0.00001

func tick(dt: float) -> bool:
	if not active() or remaining<=0.00001:
		return false
	remaining=maxf(0.0,remaining-maxf(0.0,dt))
	return remaining<=0.00001

func reset() -> void:
	source=""
	key=-1
	remaining=0.0
