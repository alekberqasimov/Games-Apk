extends RefCounted
# A consenting fictional seller and one immutable local offer. This is not the duty/citizen-check path.
const OFFER:="market-kedr-01"
const MODEL:="sedan"
const PRICE:=195
const FUEL:=17.0
const SELLER_POS:=Vector3(12.1,0.14,-70.7)
const SALE_BAY:=1
const REACH:=3.6
var g
var seller: Node3D
var car_display: Node3D
var inspect_button: Button
var attempt_at:=-1.0

func install(game) -> void:
	g=game
	var body: Dictionary=g.social.make_guest(42,false,false)
	seller=body.node
	seller.name="PrivateMarketSeller"
	g.add_child(seller)
	seller.position=SELLER_POS
	seller.rotation.y=-PI/2
	var label: Label3D=g.taxi.label3(seller,"ЧАСТНОЕ ОБЪЯВЛЕНИЕ",Vector3(0,2.34,0),0.0058,Color("#f7dfb4"))
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=32.0
	car_display=Node3D.new()
	car_display.name="PrivateMarketDisplay"
	g.add_child(car_display)
	g.parked_bodies.append(car_display)
	var model: Dictionary=g.employment.private_garage.MODELS[MODEL]
	g.art.make_vehicle(car_display,model.paint,int(model.style),false,"ЧАСТНАЯ")
	g.art.optimize_civilian(car_display)
	car_display.position=slot()
	car_display.rotation.y=g.parking.yaw("market")
	car_display.hide()
	inspect_button=g.button_at("Объявление у рынка",Rect2(0,0,247,51),open_offer)
	g.hud_button_style(inspect_button,"access")
	inspect_button.hide()

func slot() -> Vector3:
	return g.parking.pose("market",SALE_BAY)

func lot_free() -> bool:
	return g.employment.private_garage.pose_free(g,g.employment,slot(),g.parking.yaw("market"),false,true,car_display)

func sync_offer() -> void:
	if not is_instance_valid(car_display): return
	if g.employment.private_garage.used_market_taken: car_display.hide()
	elif not car_display.visible and lot_free(): car_display.show()

func at_seller() -> bool:
	return is_instance_valid(seller) and is_instance_valid(g.officer) and not g.driving and not g.indoors and g.officer.position.distance_squared_to(seller.position)<REACH*REACH

func personally_available() -> bool:
	return at_seller() and not g.duty_shift_active() and not g.taxi.active() and not g.employment.blocked_cases(g) and not g.fuel_stops.foot_recovery

func modal_active() -> bool:
	return g.profession_select.visible and g.profession_select.used_stage!="" and not (g.radio_panel.visible or g.tablet_open or g.history_open or g.foot_tools_open)

func quote_reason(id: String,confirm:=false,check_parking:=false) -> String:
	if id!=OFFER: return "Это объявление больше недоступно."
	if not personally_available() or not modal_active():
		return "Подойдите к продавцу пешком и вне смены."
	if confirm and g.profession_select.used_stage!="confirm":
		return "Сначала осмотрите автомобиль и подтвердите покупку."
	var garage=g.employment.private_garage
	if garage.used_market_taken: return "Это предложение уже закрыто."
	if garage.records.size()>=garage.LIMIT or garage.next_id>100000000: return "Нет места в личном гараже."
	if not car_display.visible or (check_parking and not lot_free()):
		return "Место передачи занято. Деньги не списаны."
	if g.career.balance<PRICE: return "Недостаточно игровых денег."
	return ""

func layout() -> void:
	if not is_instance_valid(inspect_button): return
	g.place_control(inspect_button,Rect2(242,560,247,51))

func refresh() -> void:
	if not is_instance_valid(inspect_button): return
	var ready: bool=personally_available() and g.employment.visible_controls(g) and not g.foot_tools_open
	if ready and not car_display.visible and not g.employment.private_garage.used_market_taken and g.clock>=attempt_at:
		attempt_at=g.clock+1.0
		sync_offer()
	inspect_button.visible=ready
	inspect_button.text="Чек частной покупки" if g.employment.private_garage.used_market_taken else "Объявление у рынка"
	layout()

func open_offer() -> void:
	if not personally_available() or not g.employment.visible_controls(g) or g.foot_tools_open: return
	g.clear_touches()
	g.notice="Предложение частного продавца. Оплата только игровыми AZN."
	g.profession_select.present_used()
	g.update_hud()
