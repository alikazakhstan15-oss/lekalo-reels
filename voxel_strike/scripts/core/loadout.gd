class_name Loadout extends RefCounted
## Баланс и покупки одного участника. Возврат восстанавливает прежний комплект и деньги.
var money := MatchRules.START_MONEY
var cap := MatchRules.MAX_MONEY
var primary := ""
var pistol := "shtrih"
var screen := false            ## «Ширма»
var armor := 0
var nades: Array[String] = []
var _undo: Array[Dictionary] = []

func begin_round() -> void:
	_undo.clear()
	screen = false

func reset(amount: int) -> void:
	money = amount
	lose_items()
	begin_round()

func earn(amount: int) -> void:
	money = mini(cap, money + amount)

func price(item: String) -> int: return Gear.price(item)

func can_buy(item: String) -> bool:
	if item == "screen" and screen or item == "armor" and armor >= 100 or item == primary or item == pistol: return false
	if item in Gear.NADES and (nades.size() >= Gear.MAX_NADES or nades.count(item) >= Gear.ITEMS[item][2]): return false
	return price(item) > 0 and money >= price(item)

func buy(item: String) -> bool:
	if not can_buy(item): return false
	_undo.append({"money": money, "primary": primary, "pistol": pistol, "screen": screen, "armor": armor, "nades": nades.duplicate()})
	money -= price(item)
	if item == "screen": screen = true
	elif item == "armor": armor = 100
	elif item in Gear.NADES: nades.append(item)
	elif WeaponData.get_by_id(item).is_pistol(): pistol = item
	else: primary = item
	return true

func can_refund() -> bool: return not _undo.is_empty()

func refund() -> bool:
	if _undo.is_empty(): return false
	var u: Dictionary = _undo.pop_back()
	for k: String in u: set(k, u[k])
	return true

func lose_items() -> void:
	pistol = "shtrih"
	primary = ""
	screen = false
	armor = 0
	nades.clear()
