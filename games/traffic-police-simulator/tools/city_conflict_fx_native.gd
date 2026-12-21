extends "res://tools/equipment_integrated_blackbox.gd"
## Цветные сигналы проверяются как индикаторы игрового события, без модели реального оружия.
var pulses: Array[Vector2i]=[]
var observed_actor_visibility: Array[bool]=[]
var observed_fx: Array[bool]=[]

func on_exchange(from: int,to: int) -> void:
	pulses.append(Vector2i(from,to))
	var scene=g.city_conflict
	observed_fx.append(scene.tracer.visible and scene.flashes[from].visible and not scene.flashes[to].visible and scene.recoil[from]>0.5 and scene.flinch[to]>0.5 and scene.emitters[from].stream!=null and scene.emitters[from].playing)
	observed_actor_visibility.append(g.city_conflict.actors[from].is_visible_in_tree() and g.city_conflict.actors[to].is_visible_in_tree())

func finish_run() -> void:
	if errors.is_empty(): print("CITY_CONFLICT_QA_OK checks=",assertions," pairs=",pulses)
	else: printerr("CITY_CONFLICT_QA_FAILED ",errors)
	quit(0 if errors.is_empty() else 1)

func count_rows(pairs: Array[Vector2i], from: int,to: int) -> int:
	return pairs.filter(func(pair): return pair.x==from and pair.y==to).size()

func walk_into(area: Vector3) -> bool:
	# Начальная позиция фиксируется в стороне; последние метры проходим обычным тачем.
	for d: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var from:=area+d*29.4
		if not g.walkable(from) or not g.walkable(from-d*2.0): continue
		at(from)
		g.yaw=0.0
		var p: Vector2=g.ui.transform*(g.joy_center+Vector2(-d.x,-d.z)*g.overlay.joy_radius)
		native_touch(p,89,true)
		for i in range(21): g.move_officer(g.joy_vector,0.08,false)
		native_touch(p,89,false)
		if g.officer.position.distance_to(area)<28.8 and g.officer.position.distance_to(from)>1.0 and g.city_conflict.view_opens_from(g.officer.position): return true
	return false

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if FileAccess.file_exists(Profiles.PRIMARY): quit(2); return
	if not await open_scene(): finish_run(); return
	check(not g.test_mode and not g.route_qa and not g.preview_mode,"не демо, обычная сцена")
	if "baseline" in args:
		check(not "city_conflict" in g,"RC6: в штатной сцене нет такого автономного события")
		check(g.social.mounted_count()==30 and g.population.bodies.size()==70,"обычные старые независимые жители активны")
		finish_run()
		return
	if not "city_conflict" in g: check(false,"нет нового игрового события"); finish_run(); return
	var event=g.city_conflict
	if not event.present(): check(false,"не удалось установить игровую область"); finish_run(); return
	check(inv.owned.is_empty() and inv.loaned.is_empty() and kit.selected.is_empty() and not is_instance_valid(kit.weapon),"у игрока пустые руки")
	at(g.STATION_POINT)
	if not visible_tap(g.workplace_button) or not visible_tap(g.shift_board_button): finish_run(); return
	check(g.duty_shift_active(),"первая настоящая смена")
	if not visible_tap(g.dispatch_request_button): finish_run(); return
	await wait_frames()
	if not visible_tap(g.radio_menu_actions[0]): finish_run(); return
	if g.dispatch.phase=="offered":
		await wait_frames()
		if not visible_tap(g.radio_menu_actions[0]): finish_run(); return
	check(g.personal_dispatch_active(),"другой обычный вызов принят по рации до события")
	var serial: int=g.dispatch.serial
	var phase: String=g.dispatch.phase
	var cash:=cash_state()
	var social_ids: Array=[]
	for person in g.social.people: social_ids.append(person.key)
	var popsize: int=g.population.bodies.size()
	var site: Vector3=event.site
	check(g.walkable(site) and event.actors.size()==2 and event.actors[0]!=event.actors[1],"две самостоятельные фигуры в доступной городской зоне")
	event.shot.connect(on_exchange)
	var blocked:=Vector3.INF
	for i in range(24):
		var az:=float(i)*TAU/24.0
		var probe:=site+Vector3(cos(az),0.0,sin(az))*24.0
		if g.walkable(probe) and not event.view_opens_from(probe):
			blocked=probe
			break
	check(blocked.is_finite(),"существующая городская преграда действительно перекрывает фигуры в пределах радиуса")
	if blocked.is_finite():
		at(blocked) # Только калибровка негативной проверки обзора, дальнейший подход выполняет джойстик.
		for i in range(145): g.advance_traffic(0.05)
		check(not event.active() and pulses.is_empty() and event.map_position()==event.approach_point and event.view_opens_from(event.approach_point),"за стеной эпизод не начинается; метка ждёт у проверенного открытого входа")
	if not walk_into(site): check(false,"джойстик не довёл в зону активации"); finish_run(); return
	var seen_marker: bool=event.visible_marker
	if "leave" in args:
		for i in range(360):
			g.advance_traffic(0.05)
			if not pulses.is_empty(): break
		check(not pulses.is_empty(),"событие началось без участия игрока")
		at(site+Vector3(85,0,50))
		for i in range(18): g.advance_traffic(0.05)
		check(not event.actors[0].visible and not event.actors[1].visible,"уход игрока убрал фигуры")
		check(g.dispatch.serial==serial and g.dispatch.phase==phase and cash_state()==cash,"уход не подменяет обычное дело и баланс")
		finish_run()
		return
	for i in range(520):
		g.advance_traffic(0.05)
		seen_marker=seen_marker or event.visible_marker
		if event.completed_count>0: break
	check(seen_marker,"индикатор настоящего события появился по ходу игры")
	check(observed_fx.size()==6 and observed_fx.all(func(flag): return flag),"шесть игровых обменов с лучом, вспышкой, анимацией реакции и активным звуковым узлом")
	check(not event.tracer.visible and not event.banner.visible and not event.emitters[0].playing and not event.emitters[1].playing,"у завершённого эпизода эффекты и звук выключены")
	check(event.completed_count==1 and not event.actors[0].visible and not event.actors[1].visible,"событие само завершилось и убрало фигуры")
	check(not pulses.is_empty() and count_rows(pulses,0,1)>0 and count_rows(pulses,1,0)>0,"обе стороны самостоятельно действовали друг на друга")
	check(observed_actor_visibility.all(func(flag): return flag),"обе настоящие фигуры видимы в момент каждого игрового действия")
	check(event.shot_counts[0]==count_rows(pulses,0,1) and event.shot_counts[1]==count_rows(pulses,1,0) and event.reaction_counts[0]>0 and event.reaction_counts[1]>0,"действия и реакции зарегистрированы по двум актёрам")
	check(g.dispatch.serial==serial and g.dispatch.phase==phase and cash_state()==cash,"обычный активный вызов и кошелёк не затронуты")
	var later_ids: Array=[]
	for person in g.social.people: later_ids.append(person.key)
	check(social_ids==later_ids and g.population.bodies.size()==popsize,"привычные жители не заменены и не удалены")
	check(inv.owned.is_empty() and inv.loaned.is_empty() and kit.selected.is_empty() and not is_instance_valid(kit.weapon),"игрок всё время ничего не экипировал")
	finish_run()
