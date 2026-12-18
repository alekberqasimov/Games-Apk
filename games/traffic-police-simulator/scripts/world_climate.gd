extends RefCounted
# Fictional accelerated day and weather, independent of mission timers.
const DAY_SECONDS := 1200.0
const CLEAR := 0
const RAIN := 1
const FOG := 2
const NAMES := ["Ясно","Дождь","Туман"]
const MODES := ["Авто","Ясно","Дождь","Туман"]
var elapsed := DAY_SECONDS/3.0
var weather_elapsed := 0.0
var mode := 0
var wetness := 0.0
var lamp_mode := 0 # automatic / on / off

func hour() -> float:
	return fposmod(elapsed,DAY_SECONDS)/DAY_SECONDS*24.0

func time_text() -> String:
	var minutes:=floori(hour()*60.0)
	return "%02d:%02d"%[floori(float(minutes)/60.0),minutes%60]

func daylight() -> float:
	return smoothstep(-0.20,0.28,sin((hour()-6.0)*TAU/24.0))

func condition() -> int:
	if mode>0:
		return mode-1
	var phase:=fposmod(weather_elapsed,480.0)
	if phase<170.0 or phase>=410.0:
		return CLEAR
	return RAIN if phase<300.0 else FOG

func tick(dt: float) -> void:
	var step:=maxf(0.0,dt)
	elapsed=fposmod(elapsed+step,DAY_SECONDS)
	weather_elapsed=fposmod(weather_elapsed+step,480.0)
	wetness=move_toward(wetness,1.0 if condition()==RAIN else 0.0,step*(0.20 if condition()==RAIN else 0.045))

func grip() -> float:
	return lerpf(1.0,0.72,wetness)

func traffic_factor() -> float:
	return minf(lerpf(1.0,0.80,wetness),0.70 if condition()==FOG else 1.0)

func rush_hour() -> bool:
	var h:=hour()
	return (h>=7.0 and h<9.5) or (h>=16.5 and h<19.5)

func flow_factor() -> float:
	# Same population, more cautious and queued driving during peak hours.
	return 0.82 if rush_hour() else (0.94 if daylight()<0.25 else 1.0)

func visibility_factor() -> float:
	return minf(traffic_factor(),0.88 if daylight()<0.35 else 1.0)

func lights_needed() -> bool:
	return daylight()<0.55 or condition()!=CLEAR

func headlights() -> bool:
	return lamp_mode==1 or (lamp_mode==0 and lights_needed())

func serialize() -> Dictionary:
	return {"elapsed":elapsed,"weather_elapsed":weather_elapsed,"mode":mode,"wetness":wetness,"lamp_mode":lamp_mode}

func restore(data: Dictionary) -> void:
	elapsed=fposmod(float(data.get("elapsed",DAY_SECONDS/3.0)),DAY_SECONDS)
	weather_elapsed=fposmod(float(data.get("weather_elapsed",0.0)),480.0)
	mode=clampi(int(data.get("mode",0)),0,3)
	wetness=clampf(float(data.get("wetness",0.0)),0.0,1.0)
	lamp_mode=clampi(int(data.get("lamp_mode",0)),0,2)
