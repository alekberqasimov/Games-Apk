extends RefCounted
## Вымышленный городской каталог; названия жетонов — только строки интерфейса.
enum Job { NONE, DPS, POLICE }
const IDS := ["baton","knife","pistol","rifle","smg","alcohol"]
const DATA := {
	"baton":preload("res://features/weapon_step1/items/baton.tres"),
	"knife":preload("res://features/weapon_step1/items/knife.tres"),
	"pistol":preload("res://features/weapon_step1/items/pistol.tres"),
	"rifle":preload("res://features/weapon_step1/items/rifle.tres"),
	"smg":preload("res://features/weapon_step1/items/smg.tres")
}
const TOKENS := [&"demo_blue",&"demo_orange"]
const SHOPS := ["pistol","rifle","blue","orange","smg"]
const STOCK := {
	"pistol":{"name":"Пистолет · реквизит","price":68, "pack":0,"token":&""},
	"rifle":{"name":"Винтовка · реквизит","price":119, "pack":0,"token":&""},
	"blue":{"name":"Патроны 9 мм · 8 шт.","price":10,"pack":8,"token":&"demo_blue"},
	"smg":{"name":"ПП · игровой реквизит","price":86,"pack":0,"token":&""},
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
