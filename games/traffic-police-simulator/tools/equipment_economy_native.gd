extends SceneTree
## Изолированная Godot-проверка. Никогда не использует сохранения обычного игрока.
const InventoryModel = preload("res://features/weapon_step1/StageInventory.gd")
const Tx = preload("res://features/weapon_step1/EquipmentTransaction.gd")
const Catalog = preload("res://features/weapon_step1/LoadoutCatalog.gd")
const Store = preload("res://features/weapon_step1/InventoryAmmo.gd")
const Career = preload("res://scripts/career_state.gd")
const Profile = preload("res://scripts/profile_store.gd")
const NONE = Catalog.Job.NONE
const DPS = Catalog.Job.DPS
const POLICE = Catalog.Job.POLICE

class FaultyWallet extends RefCounted:
	var balance := 300
	var wallet_history: Array[Dictionary] = [{"old":true}]
	var service_stats := {"expenses":7}
	func spend(amount: int,_label: String) -> bool:
		balance -= amount
		wallet_history.clear()
		service_stats.expenses += amount
		return false

class JobHost extends RefCounted:
	var profession := "police"
	var career := Career.new()

var inventory := InventoryModel.new()
var career := Career.new()
var tx := Tx.new()
var checks := 0
var failures := 0
var saves := 0
var notices := 0
var nested_code := ""

func ck(value: bool,case_name: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ",case_name)

func finish(stage: String) -> void:
	print("EQUIPMENT_ECONOMY_",stage," checks=",checks," failures=",failures," profile_saves=",saves)
	quit(1 if failures > 0 else 0)

func saved_profile() -> Error:
	saves += 1
	var cfg := ConfigFile.new()
	cfg.set_value("career","score",7)
	cfg.set_value("ordinary_world","untouched","city")
	cfg.set_value("progression","state",career.serialize())
	cfg.set_value("fictional_equipment","state",inventory.snapshot())
	return Profile.save(cfg)

func nested_save() -> Error:
	var other := Tx.new()
	nested_code = other.apply("shop","orange",career,inventory,inventory.loan_role,inventory.loan_shift,saved_profile).code
	return saved_profile()

func buy(id: String,rev: int = -1) -> Dictionary:
	return tx.apply("shop",id,career,inventory,inventory.loan_role,inventory.loan_shift,saved_profile,rev)

func issue(mode: String,id: String) -> Dictionary:
	return tx.apply(mode,id,career,inventory,inventory.loan_role,inventory.loan_shift,saved_profile)

func touched() -> void:
	notices += 1

func model_tests() -> void:
	var model := InventoryModel.new()
	ck(model.restore({},NONE,0) and model.owned.is_empty(),"миграция старого профиля без раздела")
	ck(model.add_weapon(Catalog.DATA.pistol) and not model.add_weapon(Catalog.DATA.pistol),"личный предмет добавлен единожды")
	ck(model.add_ammo(&"9mm",97) == 97 and model.add_ammo(&"demo_blue",3) == 0 and model.get_ammo(&"9мм") == 97,"пачка целиком, единый ключ")
	ck(not model.consume_ammo(&"demo_blue",99) and model.get_ammo(&"demo_blue") == 97,"неполное списание отклонено")
	ck(not model.consume_ammo(&"no",1) and not model.consume_ammo(&"9mm",-2) and model.add_ammo(&"no",2) == 0,"неверный вид и количество")
	var bridge := Store.new()
	bridge.inventory = model
	ck(bridge.withdraw(&"9mm",99) == 97 and bridge.withdraw(&"9mm",2) == 0,"адаптер пополняет только на фактический остаток")
	ck(model.set_magazine("pistol",false,2) and not model.set_magazine("pistol",false,999) and model.magazine("pistol",false) == 2,"ёмкость магазина проверена")
	ck(not model.set_magazine("rifle",false,2) and not model.set_magazine("pistol",true,2),"нет фантомного магазина")
	model.reconcile(DPS,5)
	ck(Catalog.issued(DPS) == ["baton","knife","pistol","blue"] and Catalog.issued(POLICE) == ["baton","knife","pistol","rifle","blue","orange","alcohol"],"точная матрица обеих служб")
	ck(model.add_ammo(&"5.45",1,true) == 0,"ДПС не получает полицейский вид")
	model.add_ammo(&"9mm",96,true)
	var old := model.snapshot()
	ck(not model.issue("blue") and old == model.snapshot(),"переполненная служебная пачка не меняет остаток/квоту")
	ck(model.issue("pistol") and model.is_loan("pistol") and model.set_magazine("pistol",true,1),"личный и служебный экземпляры различаются")
	old = model.snapshot()
	ck(not model.reconcile(DPS,5) and old == model.snapshot(),"та же смена/роль ничего не стирает")
	var again := InventoryModel.new()
	ck(again.restore(old,DPS,5) and old == again.snapshot(),"точное восстановление всех штатных полей")
	ck(again.restore(old,POLICE,0) and again.is_loan("pistol") and again.owned.has("pistol") and again.magazine("pistol",false) == 2 and again.get_ammo(&"9mm",true)==96,"вне смены и после изменения специальности обе копии остаются")
	ck(not again.issue("blue"),"вне смены новой выдачи нет")
	ck(again.consume_ammo(&"9mm",96,true),"служебный запас доступен после смены")
	ck(not again.reconcile(DPS,6) and again.is_loan("pistol") and again.magazine("pistol",true)==1 and not again.issue("pistol"),"новая смена не отзывает и не дублирует предмет")
	ck(again.issue("blue") and again.consume_ammo(&"9mm",8,true),"ранее не востребованная пачка выдана ровно однажды")
	again.reconcile(POLICE,7)
	ck(not again.issue("blue") and again.issue("rifle") and again.issue("orange"),"общая квота обеих специальностей, новая услуга доступна по допуску")
	again.reconcile(DPS,8)
	ck(again.is_loan("rifle") and again.get_ammo(&"5.45",true)==8,"смена специализации сохраняет ранее законно выданное")
	var saved := again.snapshot()
	again.reconcile(NONE,0)
	ck(again.loaned.is_empty() and again.service_stock.is_empty() and again.service_mag.is_empty() and again.given_once.is_empty() and again.owned.has("pistol"),"увольнение очищает только служебные данные")
	ck(again.restore(saved,NONE,0) and not again.is_loan("rifle") and again.owned.has("pistol"),"профиль не выдаёт служебное без трудоустройства")
	var legacy: Dictionary = old.duplicate(true)
	legacy.schema = 1
	legacy.quota_shift = 5
	legacy.given = {"1_pistol":true,"2_blue":true}
	ck(again.restore(legacy,POLICE,0) and again.loaned.pistol and again.magazine("pistol",true)==1 and again.given_once.has("blue"),"реальный формат RC6 сохраняет ранее выданное вне смены")
	var off_shift_old := legacy.duplicate(true)
	off_shift_old.role=NONE
	off_shift_old.shift=0
	off_shift_old.loaned={}
	off_shift_old.service_stock={}
	off_shift_old.service_mag={}
	ck(again.restore(off_shift_old,POLICE,0) and again.loaned.is_empty() and again.service_stock.is_empty() and again.given_once.is_empty(),"истёкшая выдача RC6 не создаёт предметы и не запрещает получить их заново")
	for field in ["schema","quota_shift","revision"]: legacy.erase(field)
	ck(again.restore(legacy,DPS,0) and again.loaned.pistol and again.magazine("pistol",true)==1,"миграция прежнего неверсированного состояния")
	for damage in [["stock",&"demo_blue",-1],["stock",&"demo_blue",true],["stock",&"bad",6],["mag","pistol",999],["owned","pistol",1],["service_stock",&"rogue",3],["loaned","blue",true],["given","1_rogue",true]]:
		var bad: Dictionary = old.duplicate(true)
		bad[damage[0]][damage[1]] = damage[2]
		ck(not again.restore(bad,DPS,5) and again.owned.is_empty() and again.loaned.is_empty(),"повреждение не создаёт предметов: "+str(damage))
	var future: Dictionary = old.duplicate(true)
	future.schema = 91
	ck(not again.restore(future,DPS,5) and not again.restore("broken",DPS,5),"неподдерживаемый тип/версия")
	var person := JobHost.new()
	person.career.active = false
	person.career.specialty = 1
	ck(Catalog.job(person) == DPS,"плановая ДПС")
	person.career.active = true
	person.career.shift_specialty = 0
	ck(Catalog.job(person) == POLICE,"активная специальность важнее плановой")
	person.profession = "taxi"
	ck(Catalog.job(person) == NONE,"другие занятия не получают служебный комплект")

func transaction_tests() -> void:
	inventory.restore({},NONE,0)
	inventory.inventory_changed.connect(touched)
	career.balance = 500
	ck(saved_profile() == OK,"исходный профиль на диске")
	var before := inventory.snapshot()
	var s0 := saves
	ck(buy("missing").code == "invalid" and saves == s0 and inventory.snapshot() == before,"несуществующая покупка не пишет профиль")
	career.balance = 2
	ck(buy("pistol").code == "funds" and career.balance == 2 and career.wallet_history.is_empty() and saves == s0,"недостаток средств")
	career.balance = 500
	ck(buy("pistol").ok and career.balance == 432 and career.wallet_history.size() == 1 and career.service_stats.expenses == 68 and notices == 1,"личный предмет, настоящие расходы и одно уведомление")
	ck(buy("pistol").code == "already_owned" and career.wallet_history.size() == 1 and notices == 1,"дубликат предмета")
	var seen := inventory.exchange_revision
	ck(buy("blue",seen).ok and inventory.get_ammo(&"9mm") == 8,"покупка одного пакета")
	ck(buy("blue",seen).code == "stale" and inventory.get_ammo(&"9mm") == 8 and career.balance == 422,"повтор того же жеста не списывает второй пакет")
	ck(buy("blue",inventory.exchange_revision).ok and inventory.get_ammo(&"9mm") == 16,"отдельная подтверждённая покупка")
	inventory.add_ammo(&"9mm",80)
	var current_cash := career.balance
	ck(buy("blue").code == "full" and career.balance == current_cash and inventory.get_ammo(&"9mm")==96,"полный запас не расходует кошелёк")
	ck(buy("smg").ok and inventory.available("smg") and career.balance == current_cash-86,"пятый вид доступен отдельно за игровые деньги")
	var n := notices
	var ret: Dictionary = tx.apply("shop","orange",career,inventory,NONE,0,nested_save)
	ck(ret.ok and nested_code == "busy" and inventory.get_ammo(&"5.45") == 8 and notices == n+1,"разные обработчики не проводят вложенную оплату")
	var faulty := FaultyWallet.new()
	var bad := tx.apply("shop","rifle",faulty,inventory,NONE,0,saved_profile)
	ck(bad.code == "payment_failed" and faulty.balance == 300 and faulty.wallet_history == [{"old":true}] and faulty.service_stats == {"expenses":7} and not inventory.available("rifle"),"восстанавливаем даже частично изменённый отказавший кошелёк")
	ck(not tx.apply("shop","orange",career,inventory,NONE,0,Callable()).ok,"нет функции сохранения")
	inventory.reconcile(DPS,4)
	ck(issue("police","rifle").code=="wrong_role" and issue("dps","rifle").code=="invalid","чужой шкаф или предмет отклонён")
	ck(tx.apply("dps","pistol",career,inventory,DPS,3,saved_profile).code == "stale_role","устаревшая смена не может получить выдачу")
	ck(tx.apply("dps","pistol",career,inventory,DPS,0,saved_profile).code == "off_shift","вне смены нет выдачи")
	var role_cash := career.balance
	for id in Catalog.issued(DPS): ck(issue("dps",id).ok,"реальная выдача ДПС: "+id)
	ck(issue("dps","pistol").code == "already_issued" and career.balance == role_cash,"повтор служебного предмета без расходов")
	inventory.reconcile(POLICE,5)
	for id in Catalog.issued(POLICE):
		var result := issue("police",id)
		ck(result.ok if id not in Catalog.issued(DPS) else result.code=="already_issued","реальная выдача полиции без дублей: "+id)
	ck(inventory.loaned.has("alcohol") and inventory.available("rifle") and inventory.get_ammo(&"5.45",true)==8,"полиция: реквизит, демо-тест и второй вид")
	ck(saved_profile() == OK,"исходная точка перед ошибкой записи")
	var bytes := FileAccess.get_file_as_bytes(Profile.PRIMARY)
	before = inventory.snapshot()
	var wallet := career.serialize()
	n = notices
	# В этой одноразовой QA-папке директория мешает записи staging-файла и вызывает настоящий файловый Error.
	var staged := ProjectSettings.globalize_path(Profile.STAGED)
	ck(DirAccess.make_dir_absolute(staged) == OK,"создан контролируемый файловый отказ")
	var failed := buy("rifle")
	ck(failed.code == "save_failed" and inventory.snapshot() == before and career.serialize() == wallet and n == notices,"реальный отказ при записи: кошелёк, журнал, статистика, всё имущество и сигналы не изменились")
	ck(FileAccess.get_file_as_bytes(Profile.PRIMARY) == bytes,"прошлый файл побайтно тот же")
	ck(DirAccess.remove_absolute(staged) == OK,"убран только созданный этим тестом пустой каталог")
	inventory.reconcile(DPS,6)
	ck(issue("dps","pistol").code=="already_issued","следующая смена не даёт дубликат")
	inventory.reconcile(NONE,0)
	inventory.reconcile(DPS,7)
	before = inventory.snapshot()
	var callback_result := tx.apply("dps","pistol",career,inventory,DPS,7,func(): return false)
	ck(callback_result.code == "save_failed" and inventory.snapshot() == before,"false вместо Error не равен успешной записи и не сжигает квоту")
	ck(issue("dps","pistol").ok,"восстановленная выдача после отказа")
	var c := ConfigFile.new()
	ck(Profile.load_into(c) == "primary" and c.get_value("ordinary_world","untouched")=="city","штатный профиль и его другие разделы сохранились")

func write_restart() -> void:
	career = Career.new()
	career.balance = 300
	inventory = InventoryModel.new()
	inventory.restore({},DPS,17)
	ck(buy("pistol").ok and buy("blue").ok and issue("dps","pistol").ok and issue("dps","blue").ok,"подготовка смешанного профиля к новому процессу")
	ck(inventory.consume_ammo(&"9mm",2) and inventory.set_magazine("pistol",false,2),"личное состояние отдельно")
	ck(inventory.consume_ammo(&"9mm",3,true) and inventory.set_magazine("pistol",true,3),"служебное состояние отдельно")
	inventory.reconcile(DPS,0)
	ck(saved_profile() == OK,"финальная запись штатным ProfileStore после смены")

func verify_restart() -> void:
	var cfg := ConfigFile.new()
	ck(Profile.load_into(cfg) == "primary","свежий процесс находит основной профиль")
	if not cfg.has_section_key("fictional_equipment","state"):
		ck(false,"не найдено состояние оборудования")
		return
	career.restore(cfg.get_value("progression","state"))
	ck(inventory.restore(cfg.get_value("fictional_equipment","state"),DPS,0),"свежее восстановление инвентаря")
	ck(career.balance == 222 and career.wallet_history.size() == 2 and career.service_stats.expenses == 78,"свежий процесс: игровой баланс и обе операции")
	ck(inventory.get_ammo(&"9mm") == 6 and inventory.magazine("pistol",false) == 2 and inventory.get_ammo(&"9mm",true) == 5 and inventory.magazine("pistol",true) == 3,"свежий процесс: раздельные магазины и запасы")
	ck(issue("dps","blue").code == "off_shift","после выхода со смены нельзя получить новую пачку")
	inventory.reconcile(POLICE,18)
	ck(issue("police","blue").code == "already_issued" and buy("pistol").code == "already_owned","повтор после перезапуска и другой смены закрыт")
	inventory.reconcile(NONE,0)
	ck(inventory.owned.has("pistol") and not inventory.is_loan("pistol") and inventory.get_ammo(&"9mm") == 6 and inventory.magazine("pistol",false)==2 and inventory.service_mag.is_empty(),"увольнение сохраняет только личное с точным остатком")

func _initialize() -> void:
	var qa_root := OS.get_environment("TP_GEAR_QA_ROOT").simplify_path()
	var user_path := ProjectSettings.globalize_path("user://").simplify_path()
	if not qa_root.is_absolute_path() or not qa_root.ends_with("/.qa_userdata") or not user_path.begins_with(qa_root+"/"):
		printerr("REFUSED: используйте отдельный XDG_DATA_HOME=TP_GEAR_QA_ROOT=.../.qa_userdata")
		quit(2)
		return
	if "--reload" in OS.get_cmdline_user_args():
		verify_restart()
		finish("FRESH_PROCESS")
		return
	if FileAccess.file_exists(Profile.PRIMARY) or FileAccess.file_exists(Profile.BACKUP):
		printerr("REFUSED: для первого запуска нужна чистая QA-папка")
		quit(2)
		return
	model_tests()
	transaction_tests()
	write_restart()
	finish("NATIVE")
