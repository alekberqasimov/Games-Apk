extends RefCounted
# One non-interactive briefing and an existing action moved into the right thumb lane.
# This does not own input, create duplicate buttons, or change the driving dashboard.
var g
var card: Panel
var title: Label
var step: Label
var goal:=Vector3.INF
var vehicle_intro_until:=-1.0
var primary: Button
var original: Rect2
var last_rect:=Rect2()
var base_skin: Dictionary={}
var accent_skin: Dictionary={}
var last_notice: String
var notice_until:=-1.0
var legacy:=false
const STATES:=["normal","hover","pressed","disabled"]

func install(game) -> void:
	g=game
	last_notice=g.notice
	card=Panel.new()
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("#10232ce8")
	bg.border_color=Color("#83b0b9b0")
	bg.set_border_width_all(1)
	bg.border_width_left=4
	bg.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel",bg)
	g.ui.add_child(card)
	title=card_label(16,Color("#9fddd2"))
	step=card_label(22,Color("#f0f5f4"))
	card.hide()
	for state in STATES:
		var skin:=StyleBoxFlat.new()
		skin.bg_color={"normal":Color("#23554f"),"hover":Color("#2e6c60"),"pressed":Color("#3c796c"),"disabled":Color("#203338")}[state]
		skin.border_color=Color("#94daca")
		skin.set_border_width_all(1)
		skin.border_width_bottom=3 if state!="pressed" else 1
		skin.set_corner_radius_all(12)
		accent_skin[state]=skin

func card_label(px: int,ink: Color) -> Label:
	var out:=Label.new()
	out.mouse_filter=Control.MOUSE_FILTER_IGNORE
	out.clip_text=true
	out.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	out.add_theme_font_size_override("font_size",px)
	out.add_theme_color_override("font_color",ink)
	card.add_child(out)
	return out

func modal() -> bool:
	return g.radio_panel.visible or g.tablet_open or g.history_open or g.profession_select.visible or g.foot_tools_open

func before_driving() -> void:
	if not g.driving: return
	vehicle_intro_until=-1.0
	hide_brief()
	replace_primary(null)
	# DriveConsole is the sole owner of controls and HUD geometry in the car.

func hide_brief() -> void:
	card.hide()
	goal=Vector3.INF
	g.overlay.foot_goal_visible=false
	g.overlay.foot_world_visible=false

func short_distance(p: Vector3) -> String:
	return " · %.0f м"%g.officer.position.distance_to(p)

func brief(subject: String,next_step: String,destination:=Vector3.INF) -> void:
	title.text=subject
	step.text=next_step
	goal=destination
	card.show()
	position_card()
	update_marker()

func position_card() -> void:
	if not card.visible: return
	var width:=minf(496.0,g.overlay.size.x-550.0)
	g.place_control(card,Rect2(170,14,width,78))
	g.place_control(title,Rect2(16,8,width-30,22))
	g.place_control(step,Rect2(16,32,width-30,35))

func update_marker() -> void:
	var overlay=g.overlay
	overlay.foot_goal_visible=goal.is_finite() and not g.indoors and not g.driving
	overlay.foot_world_visible=false
	if not overlay.foot_goal_visible: return
	overlay.foot_goal_pos=Vector2(goal.x,goal.z)
	var point:=goal+Vector3(0,0.48,0)
	if g.officer.position.distance_to(goal)>65.0 or g.camera.is_position_behind(point): return
	var projected: Vector2=g.ui.transform.affine_inverse()*g.camera.unproject_position(point)
	if Rect2(Vector2(186,132),overlay.size-Vector2(442,315)).has_point(projected):
		overlay.foot_world_visible=true
		overlay.foot_world_pos=projected

func usable(b: Button) -> bool:
	return b.visible and not b.disabled

func replace_primary(next: Button) -> void:
	if primary==next: return
	if is_instance_valid(primary):
		for kind in STATES:
			primary.add_theme_stylebox_override(kind,base_skin[kind])
		# Some world modes put this same button somewhere else before refresh.
		if primary.get_rect()==last_rect:
			g.place_control(primary,original)
	primary=next
	base_skin.clear()
	if is_instance_valid(primary):
		original=primary.get_rect()
		last_rect=original
		for kind in STATES:
			base_skin[kind]=primary.get_theme_stylebox(kind)
			primary.add_theme_stylebox_override(kind,accent_skin[kind])

func position_primary() -> void:
	if not is_instance_valid(primary): return
	var s: Vector2=g.overlay.size
	for lane in [0,1,2]:
		var target:=Rect2(s.x-264,s.y-87-lane*77,244,70)
		var blocked:=false
		for b in g.action_buttons:
			if b!=primary and b.visible and target.grow(2.0).intersects(b.get_rect()):
				blocked=true
				break
		if blocked: continue
		if primary.get_rect()!=last_rect:
			original=primary.get_rect()
		g.place_control(primary,target)
		last_rect=target
		return
	if primary.get_rect()==last_rect:
		g.place_control(primary,original)
	last_rect=original

func relayout() -> void:
	if not is_instance_valid(g) or not is_instance_valid(g.radio_panel) or g.driving: return
	position_card()
	if g.dispatch_request_button.visible:
		var width: float=g.overlay.size.x
		g.place_control(g.dispatch_request_button,Rect2(width-142,232,126,44))
	if not modal(): position_primary()

func refresh() -> void:
	if g.driving: return
	hide_brief()
	legacy=false
	if g.notice!=last_notice:
		last_notice=g.notice
		notice_until=g.clock+3.0
	var open:=modal()
	g.hud_panel.visible=false
	g.status.visible=false
	g.evidence.visible=false
	g.hint.visible=not open and g.clock<notice_until and not last_notice.is_empty()
	if open:
		replace_primary(null)
		return
	var choice: Button=null
	var employment=g.employment
	if g.indoors:
		legacy=true # The room labels and actions are game-critical; keep established flow.
		if usable(g.station_action_button): choice=g.station_action_button
		elif usable(g.station_button): choice=g.station_button
	elif g.profession=="none":
		var desk: String=employment.near(g)
		if not desk.is_empty() and usable(g.workplace_button):
			brief("ПЕРВАЯ РАБОТА  /  "+String(employment.PLACES[desk]),"Нажмите «Устроиться на работу».")
			choice=g.workplace_button
		else:
			var role: String="police"
			var destination: Vector3=g.STATION_POINT
			for candidate in ["taxi","medical","fire"]:
				var point: Vector3=g.taxi.base_for(candidate)
				if g.officer.position.distance_squared_to(point)<g.officer.position.distance_squared_to(destination):
					role=candidate
					destination=point
			brief("ПЕРВАЯ РАБОТА  /  "+String(employment.PLACES[role]),"Идите к отметке на карте"+short_distance(destination),destination)
	elif g.profession=="police" and not g.career.active and g.no_open_cases():
		if usable(g.shift_board_button):
			brief("ПАТРУЛЬНАЯ СМЕНА","Начните смену у стойки.")
			choice=g.shift_board_button
		else:
			brief("ПАТРУЛЬНАЯ СМЕНА","Вернитесь к стойке участка"+short_distance(g.STATION_POINT),g.STATION_POINT)
	elif g.profession in ["taxi","medical","fire"] and not g.taxi.active() and not g.service_release_pending:
		var base: Vector3=g.taxi.base_for(g.profession)
		if usable(g.taxi_button):
			brief("НАЧАЛО СМЕНЫ","Нажмите «"+g.taxi_button.text+"».")
			choice=g.taxi_button
		else:
			brief("НАЧАЛО СМЕНЫ  /  "+String(employment.PLACES[g.profession]),"Подойдите к своей базе"+short_distance(base),base)
	elif g.profession=="police" and g.dispatch.active() and g.dispatch.phase not in ["decision","service"]:
		var phase: String=g.dispatch.phase
		var location: Vector3=(g.cars[g.dispatch.target]["node"] as Node3D).position
		var caption_line:=g.dispatch.instructions() as String
		var destination:=Vector3.INF
		if phase=="offered": caption_line="Откройте рацию или примите вызов."
		elif phase=="enroute" and not usable(g.dispatch_action_button):
			caption_line="Подойдите к отметке"+short_distance(location)
			destination=location
		elif usable(g.dispatch_action_button): caption_line="Нажмите «"+g.dispatch_action_button.text+"»."
		brief("ВЫЗОВ %03d  /  %s"%[g.dispatch.serial,g.dispatch.incident_title()],caption_line,destination)
		if usable(g.dispatch_action_button): choice=g.dispatch_action_button
	elif g.profession=="police" and g.roads.manual_node>=0:
		var queue_count: int=g.queued_traffic(g.roads.manual_node)
		brief("РЕГУЛИРОВАНИЕ  /  ПЕРЕКРЁСТОК","Очередь: %d · проехало: %d / 3"%[queue_count,g.traffic_passed])
	elif g.profession=="police" and g.traffic_job_node>=0 and g.regulator_marker.visible:
		var place: Vector3=g.roads.nodes[g.traffic_job_node]
		if g.officer.position.distance_to(place)>g.REGULATOR_ENTRY_RADIUS:
			brief("ВЫЗОВ  /  ПРОБКА","Встаньте в голубой круг"+short_distance(place),place)
		else:
			brief("ВЫЗОВ  /  ПРОБКА","Вы в круге. Начните регулирование.")
			if usable(g.traffic_button): choice=g.traffic_button
	elif g.profession=="police" and g.clock<vehicle_intro_until and g.career.active and g.no_open_cases():
		var where: Vector3=g.patrol_car.position
		if usable(g.enter_button) and g.enter_button.text=="В патрульную":
			brief("ПАТРУЛЬНАЯ МАШИНА","Машина рядом. Можно сесть или идти пешком.")
		else:
			brief("ПАТРУЛЬНАЯ МАШИНА","Подойдите к машине"+short_distance(where),where)
	else:
		legacy=not g.no_open_cases() or not g.transfers.jobs.is_empty() or g.field_support.active() or g.taxi.active() or g.service_release_pending or g.response_id>=0 or (g.profession=="police" and g.selected>=0)
	if not is_instance_valid(choice):
		if usable(g.citizen_button) and not g.no_open_cases(): choice=g.citizen_button
		elif usable(g.station_button): choice=g.station_button
		elif usable(g.enter_button): choice=g.enter_button
		elif usable(g.citizen_button): choice=g.citizen_button
		# No inactive interact prompt: the real proximity gates alone decide availability.
	g.hud_panel.visible=legacy and not card.visible
	g.status.visible=g.hud_panel.visible
	g.evidence.visible=g.hud_panel.visible
	replace_primary(choice)
	relayout()
