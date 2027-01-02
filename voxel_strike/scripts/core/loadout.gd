class_name Loadout extends RefCounted
## Баланс и покупки одного участника. Возврат восстанавливает прежний комплект и деньги.
const SCREEN_PRICE := 400
var money := MatchRules.START_MONEY
var primary := ""
var pistol := "shtrih"
var screen := false            ## «Ширма»
var _undo: Array[Dictionary] = []

func begin_round() -> void:
	_undo.clear()
	screen = false

func reset(amount: int) -> void:
	money = amount
	lose_items()
	begin_round()

func earn(amount: int) -> void:
	money = mini(MatchRules.MAX_MONEY, money + amount)

func price(item: String) -> int:
	return SCREEN_PRICE if item == "screen" else WeaponData.get_by_id(item).price

func can_buy(item: String) -> bool:
	if item == "screen" and screen or item == primary or item == pistol: return false
	return price(item) > 0 and money >= price(item)

func buy(item: String) -> bool:
	if not can_buy(item): return false
	_undo.append({"money": money, "primary": primary, "pistol": pistol, "screen": screen})
	money -= price(item)
	if item == "screen": screen = true
	elif WeaponData.get_by_id(item).is_pistol(): pistol = item
	else: primary = item
	return true

func can_refund() -> bool: return not _undo.is_empty()

func refund() -> bool:
	if _undo.is_empty(): return false
	var u: Dictionary = _undo.pop_back()
	money = u.money
	primary = u.primary
	pistol = u.pistol
	screen = u.screen
	return true

func lose_items() -> void:
	pistol = "shtrih"
	primary = ""
	screen = false
