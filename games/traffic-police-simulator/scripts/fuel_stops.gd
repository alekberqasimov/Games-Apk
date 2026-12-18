extends RefCounted
# Local game economy only. The visible pump, painted bay and debit use one registry.
const CAPACITY:=45.0
const LITRES_PER_METRE:=0.003
const CAN_LITRES:=5.0
const EMERGENCY_LITRES:=2.0
const SITES := [
	{"id":"north","name":"Северная","bank":0.0,"side":1.0,"z":-118.0,"price":1.20},
	{"id":"west","name":"Западная","bank":-168.0,"side":-1.0,"z":-38.0,"price":1.35},
	{"id":"east","name":"Восточная","bank":168.0,"side":1.0,"z":55.0,"price":1.10},
]
const VEHICLES := ["police0","police1","police2","police3","taxi","medical","fire","personal"]
const SILVER:=Color("#bbd6db")
const AMBER:=Color("#ffbb4e")
var g
var levels: Dictionary={}
var cans: Dictionary={}
var foot_recovery:=false
var stranded_key:=""
var last_empty_notice:=-999.0

func setup(game) -> void:
	g=game
	for i in range(SITES.size()): g.city_space.add_forecourt(apron(i))

func key() -> String:
	if foot_recovery and not stranded_key.is_empty(): return stranded_key
	if g.employment.personal_driving: return g.employment.private_garage.active if not g.employment.private_garage.active.is_empty() else "personal"
	if g.taxi.allowed(g): return String(g.taxi.role)
	return "police"+str(clampi(int(g.fleet.selected),0,3))

func level(vehicle: String="") -> float:
	return float(levels.get(key() if vehicle.is_empty() else vehicle,CAPACITY))

func ratio() -> float: return level()/CAPACITY

func empty() -> bool: return level()<=0.0001

func finite_amount(raw: Variant,limit: float, fallback: float) -> float:
	if raw is not int and raw is not float: return fallback
	var amount:=float(raw)
	return clampf(amount,0.0,limit) if is_finite(amount) else fallback

func set_level(amount: float, vehicle: String="") -> void:
	var id:=key() if vehicle.is_empty() else vehicle
	if id in VEHICLES or g.employment.private_garage.owns_id(id): levels[id]=finite_amount(amount,CAPACITY,CAPACITY)

func write_cfg(cfg: ConfigFile) -> void:
	cfg.set_value("fuel_stops","schema",1)
	cfg.set_value("fuel_stops","tanks",levels.duplicate())
	cfg.set_value("fuel_stops","cans",cans.duplicate())
	# Old test builds can still display a reasonable legacy gauge after a downgrade.
	cfg.set_value("vehicle","fuel",ratio())

func read_cfg(cfg: ConfigFile) -> void:
	levels.clear()
	cans.clear()
	foot_recovery=false
	stranded_key=""
	var version: Variant=cfg.get_value("fuel_stops","schema",0)
	if version==1:
		var tanks: Variant=cfg.get_value("fuel_stops","tanks",{})
		var saved_cans: Variant=cfg.get_value("fuel_stops","cans",{})
		for id in Array(VEHICLES)+g.employment.private_garage.ids():
			if tanks is Dictionary and tanks.has(id): levels[id]=finite_amount(tanks[id],CAPACITY,CAPACITY)
			if saved_cans is Dictionary and saved_cans.has(id): cans[id]=finite_amount(saved_cans[id],CAN_LITRES,0.0)
	elif not cfg.has_section_key("fuel_stops","schema"):
		var gauge:=finite_amount(cfg.get_value("vehicle","fuel",1.0),1.0,1.0)
		# RC3 permitted driving with a zero cosmetic reading. Give that specific
		# legacy state a starter reserve once; explicit v1 empty tanks stay empty.
		var legacy_id:=String(g.taxi.role) if g.taxi.active() and g.profession==g.taxi.role else key()
		set_level(CAPACITY*(gauge if gauge>0.01 else 0.12),legacy_id)

func motion(previous: Vector3, throttle: float) -> void:
	if not g.driving: return
	var moved:=previous.distance_to(g.patrol_car.position)
	if moved<=0.0001: return
	var was:=level()
	var wear: float=g.employment.private_garage.consumption() if g.employment.personal_driving else 1.0
	set_level(maxf(0.0,was-moved*LITRES_PER_METRE*wear*(0.85+0.20*clampf(absf(throttle),0.0,1.0))))
	if was>0.0001 and empty():
		block_drive(true)
		if not g.test_mode and not g.preview_mode: g.save_profile()
	elif was>5.0 and level()<=5.0:
		g.notice="Мало топлива. Ближайшая АЗС: "+nearest_description(g.patrol_car.position)

func block_drive(show_notice: bool) -> bool:
	if not g.driving or not empty(): return false
	g.cancel_navigation(true)
	g.patrol_car.speed=0.0
	if show_notice and g.clock-last_empty_notice>=2.5:
		last_empty_notice=g.clock
		g.notice="Бак пуст. На АЗС заправьтесь; в дороге выберите «Пешком за топливом»."
	return true

func site_position(index: int) -> Vector3:
	var s: Dictionary=SITES[index]
	return Vector3(float(s.bank)+float(s.side)*10.78,0.08,float(s.z))

func kiosk(index: int) -> Vector3:
	var s: Dictionary=SITES[index]
	return Vector3(float(s.bank)+float(s.side)*13.13,0.13,float(s.z))

func apron(index: int) -> Rect2:
	var s: Dictionary=SITES[index]
	var a:=float(s.bank)+float(s.side)*5.0
	var b:=float(s.bank)+float(s.side)*13.65
	return Rect2(minf(a,b),float(s.z)-10.0,absf(a-b),20.0)

func map_points() -> Array[Vector2]:
	var points: Array[Vector2]=[]
	for i in range(SITES.size()):
		var p:=site_position(i)
		points.append(Vector2(p.x,p.z))
	return points

func build() -> void:
	var art=g.art
	var floor: Material=art.material(Color("#354750"),0.91)
	var warm_floor: Material=art.material(Color("#51616a"),0.88)
	var sign_mat: Material=art.material(Color("#1a3740"),0.50)
	var stripe: Material=art.material(AMBER,0.45,0,0.28)
	var silver: Material=art.material(SILVER,0.61)
	for i in range(SITES.size()):
		var s: Dictionary=SITES[i]
		var p:=site_position(i)
		var machine:=kiosk(i)
		var side:=float(s.side)
		var r:=apron(i)
		var area:=r.get_center()
		art.cube(g,Vector3(area.x,0.122,area.y),Vector3(r.size.x,0.05,r.size.y),floor)
		art.cube(g,p+Vector3(0,0.074,0),Vector3(3.05,0.06,6.55),warm_floor)
		for lr in [-1,1]:
			art.cube(g,p+Vector3(float(lr)*1.54,.112,0),Vector3(.075,.019,6.55),stripe)
			art.cube(g,p+Vector3(0,.112,float(lr)*3.28),Vector3(3.10,.019,.075),stripe)
			# Two paint-only access arrows, no obstacles in the turning envelope.
			var arrow: Node3D=art.cube(g,p+Vector3(-1.91*side,.107,4.4+float(lr)*1.05),Vector3(.70,.02,.10),silver)
			arrow.rotation.y=float(lr)*PI/4.0
		art.cube(g,machine+Vector3(0,.065,0),Vector3(.92,.12,1.20),sign_mat)
		art.cube(g,machine+Vector3(0,.84,0),Vector3(.55,1.48,.71),silver)
		art.cube(g,machine+Vector3(-.298*side,1.12,-.03),Vector3(.055,.34,.49),sign_mat)
		art.cube(g,machine+Vector3(-.33*side,1.23,-.08),Vector3(.017,.095,.34),stripe)
		art.cube(g,machine+Vector3(-.05,.92,-.43),Vector3(.105,.77,.09),sign_mat)
		art.cube(g,machine+Vector3(-.08,.53,-.50),Vector3(.12,.08,.19),sign_mat)
		# High sign readable from the moving lane; static geometry, no extra lights.
		art.cube(g,machine+Vector3(.11*side,1.91,0),Vector3(.12,1.35,.10),silver)
		art.cube(g,machine+Vector3(.11*side,2.70,0),Vector3(.27,.64,2.20),sign_mat)
		art.cube(g,machine+Vector3(-.045*side,2.96,0),Vector3(.038,.07,2.20),stripe)
		var marker: Label3D=g.taxi.label3(g,"АЗС • "+String(s.name),machine+Vector3(-.31*side,3.30,0),0.0065,AMBER)
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.visibility_range_end=72.0

func nearest_description(point: Vector3) -> String:
	var idx:=0
	var closest:=INF
	for i in range(SITES.size()):
		var gap:=point.distance_squared_to(site_position(i))
		if gap<closest:
			idx=i; closest=gap
	return "%s (%d м)"%[String(SITES[idx].name),int(sqrt(closest))]

func pump_for_car() -> int:
	if not g.driving: return -1
	var c=g.patrol_car
	var heading:=absf(cos(float(c.rotation.y)))
	if heading<0.89: return -1
	for i in range(SITES.size()):
		var p:=site_position(i)
		var q: Vector3=c.position
		if absf(q.x-p.x)<0.95 and absf(q.z-p.z)<2.05 and absf(q.y-p.y)<0.70: return i
	return -1

func pump_for_walker() -> int:
	if g.driving or g.indoors: return -1
	for i in range(SITES.size()):
		if g.officer.position.distance_squared_to(kiosk(i))<4.3*4.3: return i
	return -1

func bill(index: int) -> Dictionary:
	var room:=CAPACITY-level()
	var rate:=float(SITES[index].price)
	var possible:=minf(room,floorf(float(g.career.balance)/rate*10.0)/10.0)
	var litres:=room if ceili(room*rate-0.0001)<=g.career.balance else possible
	return {"litres":litres,"fee":ceili(litres*rate-0.0001)}

func quote() -> String:
	if g.driving:
		var at:=pump_for_car()
		if at>=0:
			if absf(g.patrol_car.speed)>0.42: return "Остановитесь у АЗС"
			if level()>=CAPACITY-0.05: return "Бак полон · %.1f л"%level()
			var receipt:=bill(at)
			if int(receipt.fee)<=0 or float(receipt.litres)<0.1:
				if empty():
					return "Залить запас топлива" if float(cans.get(key(),0.0))>0.0 else "Пешком за резервом"
				return "АЗС · нет средств"
			return "АЗС · +%.1f л · %d AZN"%[float(receipt.litres),int(receipt.fee)]
		if empty():
			return "Залить запас топлива" if float(cans.get(key(),0.0))>0.0 else "Пешком за топливом"
		return "Топливо · %.0f л"%level()
	if not foot_recovery: return ""
	var can:=float(cans.get(key(),0.0))>0.0
	var near:=pump_for_walker()
	if near>=0 and not can:
		var fee:=ceili(CAN_LITRES*float(SITES[near].price))
		return "Канистра · %d AZN"%fee if g.career.balance>=fee else "Резерв АЗС · 2 л"
	if g.officer.position.distance_squared_to(g.patrol_car.position)<5.1*5.1:
		return "Залить запас и сесть" if can else "Сесть в машину"
	return "Канистра уже с вами" if can and near>=0 else ""

func refresh_hud(button: Button) -> void:
	button.visible=false
	if g.indoors or g.tablet_open or g.history_open or g.profession_select.visible or g.radio_panel.visible: return
	button.text=quote()
	button.visible=(g.driving and (pump_for_car()>=0 or empty()) and not g.dash.settings) or (foot_recovery and not g.driving and not button.text.is_empty())
	if foot_recovery and not g.driving:
		g.workplace_button.visible=false
		g.shift_board_button.visible=false
		g.shop_button.visible=false
		g.station_button.visible=false
		if button.text.is_empty():
			g.evidence.text+="\nПешком к АЗС: "+nearest_description(g.officer.position)+". Вернитесь к машине с канистрой."
	if g.driving and empty():
		g.recover_button.visible=false
	if not g.driving and g.workplace_button.visible and g.profession!="none" and empty():
		g.evidence.text+="\nБак пуст; это не мешает сдаче машины или увольнению."

func save_and_refresh() -> void:
	if not g.test_mode and not g.preview_mode: g.save_profile()
	g.update_hud()

func purchase(index: int) -> void:
	if absf(g.patrol_car.speed)>0.42:
		g.notice="Остановитесь в размеченном кармане АЗС."
		return
	if level()>=CAPACITY-0.05:
		g.notice="Бак уже полный. Оплата не списана."
		return
	var receipt:=bill(index)
	var fee:=int(receipt.fee)
	var added:=float(receipt.litres)
	if fee<=0 or added<0.1 or g.career.balance<fee:
		g.notice="Недостаточно средств на топливо. Оплата не списана."
		return
	var private: bool=g.employment.personal_driving
	var description:="АЗС "+String(SITES[index].name)+" · %.1f л"%added
	if private: description+=" · "+g.employment.private_garage.licence()
	var cash: int=g.career.balance
	var old_expenses: int=g.career.service_stats["expenses"]
	var prior_tank:=level()
	var prior_receipts: Array[Dictionary]=[]
	if private: prior_receipts=g.career.wallet_history.duplicate(true)
	if not g.career.spend(fee,description): return
	g.cancel_navigation(true)
	set_level(prior_tank+added)
	if private and not g.test_mode and not g.preview_mode:
		if g.save_profile()!=OK:
			set_level(prior_tank)
			g.career.balance=cash
			g.career.service_stats["expenses"]=old_expenses
			g.career.wallet_history=prior_receipts
			g.notice="Сохранение не удалось. Заправка и оплата отменены."
			g.update_hud()
			return
		g.notice="Топливо +%.1f л · оплачено %d AZN."%[added,fee]
		g.update_hud()
	else:
		g.notice="Топливо +%.1f л · оплачено %d AZN."%[added,fee]
		save_and_refresh()

func safe_step_out() -> Vector3:
	var c=g.patrol_car
	for side in [1.0,-1.0]:
		for fore in [0.25,1.0,-1.1]:
			var p: Vector3=c.position+Vector3(side*1.97,0.08,fore).rotated(Vector3.UP,c.rotation.y)
			if g.foot_body_clear(p,p): return p
	return Vector3.INF

func leave() -> void:
	if not empty() or absf(g.patrol_car.speed)>0.42 or g.indoors: return
	var p:=safe_step_out()
	if not p.is_finite():
		g.notice="Проход у дверей занят. Подождите, пока появится безопасный выход."
		return
	stranded_key=key()
	foot_recovery=true
	g.cancel_navigation(true)
	g.clear_touches()
	g.driving=false
	g.first_person=false
	g.patrol_car.speed=0.0
	g.patrol_car.set_siren(false)
	g.patrol_car.set_inside(false)
	g.officer.position=p
	g.notice="Машина и выезд сохранены. Ближайшая АЗС: "+nearest_description(p)
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()

func apply_can() -> bool:
	var id:=key()
	var reserve:=float(cans.get(id,0.0))
	if reserve<=0.0 or not empty(): return false
	set_level(reserve,id)
	cans.erase(id)
	g.notice="Залито %.1f л. Теперь можно доехать до АЗС."%reserve
	save_and_refresh()
	return true

func reenter() -> bool:
	if not foot_recovery: return false
	if g.officer.position.distance_squared_to(g.patrol_car.position)>5.1*5.1:
		g.notice="Подойдите к оставленной машине."
		g.update_hud()
		return true
	var fuel_added:=apply_can()
	foot_recovery=false
	stranded_key=""
	g.clear_touches()
	g.driving=true
	g.first_person=false
	g.patrol_car.speed=0.0
	g.officer.position=g.patrol_car.position
	g.yaw=g.patrol_car.rotation.y
	g.dash.gear="D"
	g.dash.parked=false
	if not fuel_added: g.notice="Машина найдена, но бак всё ещё пуст."
	g.layout_hud()
	g.update_camera(1.0)
	g.update_hud()
	return true

func action() -> void:
	if g.indoors or g.tablet_open or g.history_open or g.profession_select.visible or g.radio_panel.visible: return
	if g.driving:
		var at:=pump_for_car()
		if at>=0 and (not empty() or absf(g.patrol_car.speed)>0.42 or int(bill(at).fee)>0):
			purchase(at)
		elif not apply_can():
			if empty(): leave()
			else: g.notice="Заправка только у обозначенной колонки. Ближайшая: "+nearest_description(g.patrol_car.position)
	elif foot_recovery:
		var index:=pump_for_walker()
		var id:=key()
		if index>=0 and empty() and float(cans.get(id,0.0))<=0.0:
			var fee:=ceili(CAN_LITRES*float(SITES[index].price))
			if g.career.spend(fee,"Канистра · АЗС "+String(SITES[index].name)):
				cans[id]=CAN_LITRES
				g.notice="Канистра %.0f л получена. Вернитесь к оставленной машине."%CAN_LITRES
			else:
				# Explicit finite game rescue if unable to pay. It cannot be
				# collected remotely, while mobile, twice, or sold for money.
				cans[id]=EMERGENCY_LITRES
				g.notice="Получены %.0f л аварийного резерва. Вернитесь к машине."%EMERGENCY_LITRES
			save_and_refresh()
		elif g.officer.position.distance_squared_to(g.patrol_car.position)<5.1*5.1:
			reenter()
			return
	g.update_hud()
