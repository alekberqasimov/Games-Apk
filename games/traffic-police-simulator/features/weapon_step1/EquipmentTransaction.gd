extends RefCounted
## Операция над игровым кошельком CareerState и единственным профилем Patrol.
## Доступ к окну и точке карты проверяет вызывающий PlayerLoadout, а предмет, роль и остатки — сам обмен.
const InventoryModel = preload("res://features/weapon_step1/StageInventory.gd")
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")

static func _reply(ok: bool, code: String, message: String) -> Dictionary:
	return {"ok":ok,"code":code,"message":message}

static func check(mode: String,id: String,career,inventory: InventoryModel,active_role: int,shift: int,expected_revision: int = -1) -> Dictionary:
	if inventory == null or not is_instance_valid(career) or not career.has_method(&"spend"):
		return _reply(false,"unavailable","Профиль или игровой кошелёк недоступен.")
	if typeof(career.get("balance")) != TYPE_INT or not career.get("wallet_history") is Array or not career.get("service_stats") is Dictionary:
		return _reply(false,"unavailable","Игровой кошелёк недоступен.")
	if not InventoryModel._valid_context(active_role,shift): return _reply(false,"invalid","Неизвестное состояние смены.")
	if expected_revision < -1 or (expected_revision >= 0 and expected_revision != inventory.exchange_revision):
		return _reply(false,"stale","Список уже изменился. Выберите товар ещё раз.")
	if mode == "shop":
		if id not in Catalog.SHOPS or not Catalog.STOCK.has(id): return _reply(false,"invalid","Такого товара нет в магазине.")
		var item: Dictionary = Catalog.STOCK[id]
		if Catalog.DATA.has(id) and inventory.owned.has(id): return _reply(false,"already_owned","Уже есть в личном инвентаре.")
		if not Catalog.DATA.has(id) and int(item.pack) > InventoryModel.MAX_RESERVE-inventory.get_ammo(item.token):
			return _reply(false,"full","Для целой пачки нет места. Игровые деньги не сняты.")
		if int(career.balance) < int(item.price): return _reply(false,"funds","Не хватает игровых AZN.")
	elif mode in ["dps","police"]:
		var wants: int = Catalog.Job.DPS if mode == "dps" else Catalog.Job.POLICE
		if active_role != wants: return _reply(false,"wrong_role","Нужен допуск: "+Catalog.job_name(wants)+".")
		if shift <= 0: return _reply(false,"off_shift","Выдача только во время вашей смены.")
		if inventory.loan_role != wants or inventory.loan_shift != shift: return _reply(false,"stale_role","Смена или допуск уже изменились.")
		if id not in Catalog.issued(wants): return _reply(false,"invalid","Нет в комплекте этой службы.")
		if inventory.given_once.has("%d_%s" % [wants,id]) or inventory.loaned.has(id):
			return _reply(false,"already_issued","Уже выдано в эту смену.")
		if id in ["blue","orange"]:
			var pack: Dictionary = Catalog.STOCK[id]
			if int(pack.pack) > InventoryModel.MAX_RESERVE-inventory.get_ammo(pack.token,true):
				return _reply(false,"full","Для целой служебной пачки нет места.")
	else: return _reply(false,"invalid","Здесь нет магазина или шкафчика.")
	return _reply(true,"eligible","")

## expected_revision — номер состояния, который видел игрок в начале жеста; повтор команды не спишет ещё одну пачку.
func apply(mode: String,id: String,career,inventory: InventoryModel,active_role: int,shift: int,save: Callable,expected_revision: int = -1) -> Dictionary:
	if inventory == null or not save.is_valid(): return _reply(false,"unavailable","Сохранение профиля недоступно.")
	if not inventory.begin_exchange(): return _reply(false,"busy","Предыдущая операция ещё сохраняется.")
	var gate := check(mode,id,career,inventory,active_role,shift,expected_revision)
	if not gate.ok:
		inventory.end_exchange(false)
		return gate
	var before := inventory.snapshot()
	var cash: int = career.balance
	var ledger: Array = career.wallet_history.duplicate(true)
	var stats: Dictionary = career.service_stats.duplicate(true)
	var updated := false
	var result: Dictionary
	if mode == "shop":
		var row: Dictionary = Catalog.STOCK[id]
		var paid: Variant = career.spend(int(row.price),String(row.name))
		if typeof(paid) == TYPE_BOOL and paid:
			updated = inventory.add_weapon(Catalog.DATA[id]) if Catalog.DATA.has(id) else inventory.add_ammo(row.token,int(row.pack)) == int(row.pack)
			result = _reply(true,"purchased","Оплачено %d игровых AZN. Добавлено в личный инвентарь." % int(row.price))
		else: result = _reply(false,"payment_failed","Покупка отменена. Игровые деньги не сняты.")
	else:
		updated = inventory.issue(id)
		result = _reply(true,"issued","Выдано на смену. Личные покупки отдельно.")
	if updated:
		inventory.exchange_revision += 1
		# Синхронно записывается и проверяется исходный ConfigFile со всеми прежними разделами.
		var saved: Variant = save.call()
		if typeof(saved) == TYPE_INT and saved == OK:
			inventory.end_exchange(true)
			return result
		result = _reply(false,"save_failed","Не удалось сохранить профиль. Баланс и инвентарь не изменились.")
	elif result.ok: result = _reply(false,"not_applied","Ничего не выдано и не списано.")
	career.balance = cash
	career.wallet_history.assign(ledger)
	career.service_stats = stats
	inventory.restore(before,int(before.role),int(before.shift))
	inventory.end_exchange(false)
	return result
