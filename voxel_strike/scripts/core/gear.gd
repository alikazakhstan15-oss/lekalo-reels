class_name Gear
## Снаряжение, которое не ствол: метательное, броня, «Ширма».
const NADES: Array[String] = ["smoke", "flash", "frag", "fire"]
const ITEMS := {
	"armor": ["БРОНЯ", 1000, 1], "screen": ["ШИРМА", 400, 1],
	"smoke": ["ДЫМ", 300, 1], "flash": ["ВСПЫШКА", 200, 2], "frag": ["ОСКОЛОЧНАЯ", 300, 1], "fire": ["ОГНЕСМЕСЬ", 500, 1]}
const MAX_NADES := 4

static func is_gear(id: String) -> bool: return ITEMS.has(id)
static func title(id: String) -> String: return ITEMS[id][0] if ITEMS.has(id) else WeaponData.get_by_id(id).title
static func price(id: String) -> int: return ITEMS[id][1] if ITEMS.has(id) else WeaponData.get_by_id(id).price
