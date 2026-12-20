extends RefCounted
const City=preload("res://scripts/social_city.gd")
const LABELS := {
	"park":"Подозрительный человек в парке",
	"fight":"Драка у остановки",
	"sleep":"Человек спит у рынка",
	"wanted":"Сообщение о человеке в розыске",
	"crossing":"Пьяный на переходе",
	"theft":"Кража на рынке"
}
const DISTRICT_COOLDOWN:=76.0
const GLOBAL_COOLDOWN:=12.0
const OFFER_SECONDS:=32.0
const CASE_SECONDS:=135.0
var g
var city
var call: Dictionary={}
var district_times: Dictionary={}
var now:=0.0
var next_offer:=20.0
var scan_at:=0.0
var next_market:=16.0
var theft: Dictionary={}
var marker: Node3D
var placard: Label3D
var pocket: MeshInstance3D
var reaction: Dictionary={}
var shift_locked:=-1
var last_kind:=""

func setup(game, social) -> void:
	g=game
	city=social
	marker=Node3D.new()
	g.add_child(marker)
	var ring:=TorusMesh.new()
	ring.inner_radius=1.17
	ring.outer_radius=1.35
	ring.rings=16
	ring.ring_segments=6
	g.art.mesh_node(marker,ring,Vector3(0,0.085,0),g.art.material(Color("#ffc381"),0.63,0,0.67))
	placard=g.taxi.label3(marker,"МЕСТО ВЫЗОВА",Vector3(0,2.16,0),0.0055,Color("#ffce96"))
	placard.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.hide()
	pocket=g.art.cube(g,Vector3.ZERO,Vector3(0.16,0.11,0.22),g.art.material(Color("#8a624c"),0.82))
	pocket.hide()

func active() -> bool: return not call.is_empty() and call.phase=="accepted"
func occupied() -> bool: return active() or not reaction.is_empty()
func offered() -> bool: return not call.is_empty() and call.phase=="offered"

func scene() -> Vector3:
	return City.ZONES[int(call.get("zone",0))]["center"]

func text() -> String:
	if call.is_empty(): return ""
	var progress: String="ОФЕР • " if offered() else ("НА МЕСТЕ • " if g.officer.position.distance_to(scene())<17.0 else "В ПУТИ • ")
	return progress+LABELS.get(String(call.kind),"Городской вызов")

func goal() -> Dictionary:
	return call.get("route",{}) if active() else {}

func related(key: int) -> bool:
	return active() and (call.key==key or (call.kind=="fight" and call.get("partner",-1)==key))

func public_evidence(key: int) -> Dictionary:
	if related(key):
		match call.kind:
			"theft":
				if theft.get("key",-1)==key and theft.get("seen",false):
					return {"incident":"theft","evidence":"Продавец указал на передачу сумки; вещь у проверяемого."}
			"fight":
				return {"incident":"fight","evidence":"На месте наблюдается перепалка, проверьте именно действия человека."}
			"crossing":
				return {"incident":"crossing","evidence":"Освидетельствование подтвердило опьянение; нарушение на переходе зафиксировано."}
	return {}

func simulate_market() -> void:
	if not theft.is_empty():
		var courier: Dictionary=city.by_key(int(theft.key))
		if now>=float(theft.expires) or courier.is_empty():
			theft.clear()
			pocket.hide()
		else:
			var body: Node3D=courier.node
			pocket.visible=body.visible
			pocket.position=body.position+Vector3(-0.24,0.87,0.08)
		return
	if now<next_market: return
	var trader: Dictionary=city.people[12]
	var walker: Dictionary=city.people[13]
	var merchant: Node3D=trader.node
	var carrier: Node3D=walker.node
	# An actual local inventory hand-off: a merchant at the counter, another actor
	# in reach and moving; witness and carried article are the evidence, not a label.
	if trader.state=="standing" and walker.state=="walking" and walker.away_until<=city.clock_acc and carrier.position.distance_squared_to(merchant.position)<11.0:
		theft={"key":walker.key,"seen":true,"zone":2,"created":now,"expires":now+51.0}
		next_market=now+92.0
		if merchant.visible:
			(trader.arms[1] as Node3D).rotation.x=-1.39
	else:
		next_market=now+3.0

func push_candidate(out: Array[Dictionary], p: Dictionary, what: String, extra: Dictionary={}) -> void:
	if p.checked==g.career.shift_number or g.citizens.already_checked(int(p.key),g.career.shift_number): return
	if p.away_until>city.clock_acc or now<float(district_times.get(int(p.zone),0.0)): return
	var q: Dictionary={"kind":what,"zone":p.zone,"key":p.key}
	q.merge(extra)
	out.append(q)

func candidates() -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for p in city.people:
		# This leisure venue is not an incident generator. Guests can still
		# interact through the normal citizen UI with ordinary checks/outcomes.
		if int(p.zone)>=City.LEGACY_VENUES: continue
		if p.zone==0 and (p.state=="loitering" or p.get("private_behavior")=="suspicious"): push_candidate(result,p,"park")
		if p.zone==1 and p.state=="talking" and p.hidden=="aggressive":
			var peer: Dictionary=city.talk_partner(p)
			if not peer.is_empty() and peer.state=="talking" and (peer.node as Node3D).position.distance_squared_to((p.node as Node3D).position)<=6.25:
				push_candidate(result,p,"fight",{"partner":peer.key})
		if p.zone==2 and p.homeless and p.state=="sleeping": push_candidate(result,p,"sleep")
		if p.hidden=="wanted": push_candidate(result,p,"wanted")
		if p.zone==3 and p.hidden=="drunk" and p.state in ["walking","standing","loitering"]: push_candidate(result,p,"crossing")
		if not theft.is_empty() and p.key==theft.key and theft.seen: push_candidate(result,p,"theft")
	return result

func offer_from_world() -> bool:
	if not call.is_empty() or not reaction.is_empty() or now<next_offer or not g.career.can_accept() or g.traffic_offer_node>=0 or g.traffic_job_node>=0 or g.dispatch.active() or not g.base_case_clear():
		return false
	var pick: Dictionary={}
	var best:=INF
	for q in candidates():
		var position: Vector3=City.ZONES[int(q.zone)]["center"]
		var score_dist: float=position.distance_squared_to(g.officer.position)+1900.0
		if q.kind==last_kind: score_dist+=6500.0
		if q.kind in ["theft","fight","sleep"]: score_dist*=0.48
		if score_dist<best:
			pick=q
			best=score_dist
	if pick.is_empty(): return false
	call=pick
	call.phase="offered"
	call.until=now+OFFER_SECONDS
	g.notice="Диспетчер: "+LABELS[call.kind]+". Вызов необязательный."
	g.update_hud()
	return true

func accept() -> bool:
	if not offered() or not g.career.can_accept() or not g.base_case_clear() or g.traffic_offer_node>=0 or g.traffic_job_node>=0 or g.dispatch.active(): return false
	# Revalidate offer against the current world; no fabricated replacement guest.
	var still_valid:=false
	for q in candidates():
		if q.key==call.key and q.kind==call.kind: still_valid=true
	if not still_valid:
		clear_call("Ситуация изменилась; выезд снят.",false)
		return false
	call.phase="accepted"
	call.until=now+CASE_SECONDS
	call.route=route_to(scene())
	marker.position=scene()
	marker.visible=true
	if call.kind=="theft": theft.expires=call.until
	g.notice=LABELS[call.kind]+". Проверьте людей на месте; сообщение не является доказательством."
	g.update_hud()
	return true

func route_to(point: Vector3) -> Dictionary:
	var best:=INF
	var plan: Dictionary={}
	for edge in g.roads.edges:
		var forward: Vector3=g.roads.direction_vector(int(edge.dir))
		var s:=clampf((point-Vector3(edge.start)).dot(forward),5.0,float(edge.length)-5.0)
		var stop: Vector3=Vector3(edge.start)+forward*s
		var dist:=stop.distance_squared_to(point)
		if dist<best:
			best=dist
			plan={"node":marker,"edge":int(edge.id),"s":s,"stop_position":stop,"turning":false}
	return plan

func pinned() -> Array:
	return [call.key,call.get("partner",-1)] if active() else []

func clear_call(message: String, done: bool) -> void:
	if call.is_empty(): return
	district_times[int(call.zone)]=now+DISTRICT_COOLDOWN
	next_offer=now+GLOBAL_COOLDOWN
	last_kind=String(call.kind)
	if active(): g.cancel_navigation(true)
	if call.kind=="theft" and done:
		theft.clear()
		pocket.hide()
	call={}
	marker.hide()
	if not message.is_empty(): g.notice=message
	g.update_hud()

func resolve(key: int, correct: bool, decision: String) -> void:
	if not active() or call.key!=key: return
	clear_call("Социальный вызов закрыт: "+decision+(" · решение обосновано" if correct else " · решение ошибочно"),true)

func tick(step: float) -> void:
	now+=step
	simulate_market()
	if not call.is_empty() and now>=float(call.until):
		clear_call("Сообщение устарело. Вызов снят без начисления.",false)
	if g.profession!="police" and not call.is_empty():
		clear_call("",false)
	if not g.test_mode and not g.preview_mode and now>=scan_at:
		scan_at=now+1.3
		offer_from_world()
	if not reaction.is_empty(): tick_reaction(step)

func start_reaction(key: int, behavior: String, node: Node3D, source_index: int, identity: Dictionary) -> bool:
	if not reaction.is_empty() or not is_instance_valid(node) or behavior not in ["flee","threat"]: return false
	reaction={"key":key,"kind":behavior,"node":node,"source_index":source_index,"elapsed":0.0,"step":0.0,
		"checked":identity.duplicate(),"shove":false}
	city.held_key=key
	if key<210000: g.population.contact_id=source_index
	g.notice="Проверенный человек побежал. Догоните пешком." if behavior=="flee" else "Человек резко приблизился. Отступите или задержите его."
	return true

func pause_verified_reaction(key: int,seconds: float) -> bool:
	if reaction.is_empty() or int(reaction.key)!=key or not reaction.kind in ["flee","threat"]: return false
	reaction["marker_pause"]=minf(6.0,maxf(float(reaction.get("marker_pause",0.0)),seconds))
	reaction["shove"]=false
	return true

func tick_reaction(dt: float) -> void:
	if reaction.is_empty(): return
	if float(reaction.get("marker_pause",0.0))>0.0:
		reaction.marker_pause=maxf(0.0,float(reaction.marker_pause)-dt)
		var halted: Node3D=reaction.node
		var posed: Dictionary=city.by_key(int(reaction.key))
		if not posed.is_empty():
			for limb in posed.arms: (limb as Node3D).rotation.x=-0.52
			for limb in posed.legs: (limb as Node3D).rotation.x=0.0
		city.face(halted,g.officer.position)
		return
	reaction.elapsed=float(reaction.elapsed)+dt
	var n: Node3D=reaction.node
	var delta: Vector3=n.position-g.officer.position
	delta.y=0.0
	if reaction.elapsed>65.0 or delta.length_squared()>105.0*105.0:
		finish_reaction(false)
		g.notice="Контакт прерван. Подтверждённые данные остались в журнале."
		return
	var guest: Dictionary=city.by_key(reaction.key)
	reaction.step=float(reaction.step)+dt
	if reaction.step<0.10: return
	var span:=minf(0.2,float(reaction.step))
	reaction.step=0.0
	n.visible=true
	if String(reaction.kind)=="flee":
		var direction:=delta.normalized() if delta.length()>0.1 else Vector3.LEFT
		var speeds: Array[Vector3]=[direction,(direction+Vector3(direction.z,0,-direction.x)).normalized(),(direction+Vector3(-direction.z,0,direction.x)).normalized(),Vector3.FORWARD,Vector3.BACK]
		for d in speeds:
			var p:=n.position+d*3.65*span
			if g.guest_step(n,p):
				n.position=p
				city.face(n,p+d)
				break
		var limbs: Array=guest.get("legs",[])
		if limbs.is_empty() and reaction.source_index<g.population.people.size():
			limbs=g.population.people[int(reaction.source_index)].legs
		for i in range(limbs.size()): (limbs[i] as Node3D).rotation.x=sin(float(reaction.elapsed)*10.0)*0.58*(-1.0 if i==0 else 1.0)
	else:
		city.face(n,g.officer.position)
		if not guest.is_empty():
			for limb in guest.arms: (limb as Node3D).rotation.x=-0.9
		if delta.length()>1.45 and delta.length()<7.0:
			var q:=n.position-delta.normalized()*2.05*span
			if g.guest_step(n,q): n.position=q
		elif delta.length()<=1.75 and not g.driving and not reaction.shove:
			reaction.shove=true
			g.stagger_until=g.clock+1.8
			g.notice="Человек толкнул вас. Восстановите дистанцию или задержите его."

func within_reach() -> bool:
	if reaction.is_empty() or g.driving or g.indoors or g.tablet_open or g.history_open: return false
	return (reaction.node as Node3D).position.distance_squared_to(g.officer.position)<=3.7*3.7

func finish_reaction(caught: bool) -> Dictionary:
	if reaction.is_empty(): return {}
	var r:=reaction.duplicate()
	reaction={}
	city.held_key=-1
	g.population.contact_id=-1
	if not caught:
		var p: Dictionary=city.by_key(int(r.key))
		if not p.is_empty(): 
			p.away_until=city.clock_acc+19.0
			(p.node as Node3D).hide()
		if related(int(r.key)): clear_call("Человек ушёл до окончания проверки. Начислений нет.",false)
	return r
