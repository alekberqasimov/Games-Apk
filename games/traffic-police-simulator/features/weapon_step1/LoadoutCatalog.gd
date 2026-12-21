extends RefCounted
## Вымышленный городской каталог; названия жетонов — только строки интерфейса.
enum Job { NONE, DPS, POLICE }
const IDS := ["baton","knife","pistol","rifle","smg","alcohol","pistol_ember","pistol_slate","rifle_gale","rifle_guard"]
const DATA := {
	"rifle_guard":preload("res://features/weapon_step1/items/rifle_guard.tres"),
	"rifle_gale":preload("res://features/weapon_step1/items/rifle_gale.tres"),
	"pistol_slate":preload("res://features/weapon_step1/items/pistol_slate.tres"),
	"pistol_ember":preload("res://features/weapon_step1/items/pistol_ember.tres"),
	"baton":preload("res://features/weapon_step1/items/baton.tres"),
	"knife":preload("res://features/weapon_step1/items/knife.tres"),
	"pistol":preload("res://features/weapon_step1/items/pistol.tres"),
	"rifle":preload("res://features/weapon_step1/items/rifle.tres"),
	"smg":preload("res://features/weapon_step1/items/smg.tres")
}
const TOKENS := [&"demo_blue",&"demo_orange"]
const SHOP_PAGES := [["pistol","rifle","blue","orange","smg"],["pistol_ember","pistol_slate","rifle_gale","rifle_guard"]]
const SHOPS := ["pistol","rifle","blue","orange","smg","pistol_ember","pistol_slate","rifle_gale","rifle_guard"]
const STOCK := {
	"rifle_guard":{"name":"Автомат «Страж»","price":149,"pack":0,"token":&""},
	"rifle_gale":{"name":"Автомат «Вихрь»","price":133,"pack":0,"token":&""},
	"pistol_slate":{"name":"Пистолет «Сланец»","price":88,"pack":0,"token":&""},
	"pistol_ember":{"name":"Пистолет «Искра»","price":79,"pack":0,"token":&""},
	"pistol":{"name":"Пистолет «Бриз»","price":68, "pack":0,"token":&""},
	"rifle":{"name":"Автомат «Пульс»","price":119, "pack":0,"token":&""},
	"blue":{"name":"Патроны 9 мм · 8 шт.","price":10,"pack":8,"token":&"demo_blue"},
	"smg":{"name":"Пистолет-пулемёт «Сигнал»","price":86,"pack":0,"token":&""},
	"orange":{"name":"Патроны 5.45 · 8 шт.","price":16,"pack":8,"token":&"demo_orange"}
}
const DPS_ITEMS := ["baton","knife","pistol","blue"]
const POLICE_ITEMS := ["baton","knife","pistol","rifle","blue","orange","alcohol"]

static func job(game) -> Job:
	if game.profession != "police": return Job.NONE
	var specialty: int = game.career.shift_specialty if game.career.active else game.career.specialty
	return Job.DPS if specialty == 1 else Job.POLICE

static func job_name(role: Job) -> String:
	return ["Нет допуска","ДПС","Полиция"][int(role)]

static func issued(role: Job) -> Array:
	return DPS_ITEMS if role == Job.DPS else (POLICE_ITEMS if role == Job.POLICE else [])

static func name_for(id: String) -> String:
	return "Алкотест · демо" if id=="alcohol" else (DATA[id].item_name if DATA.has(id) else "—")
