class_name WeaponData extends Resource
## Общие неизменяемые параметры модели оружия. Состояние экземпляра хранит WeaponSim.
@export var id := ""
@export var title := ""
@export var kind := ""
@export var price := 0
@export var automatic := false
@export var magazine := 12
@export var reserve := 36
@export var interval := 0.19
@export var damage := 25.0
@export var head_mult := 2.0
@export var leg_mult := 0.8
@export var deploy_time := 0.32
@export var reload_time := 1.35
@export var reload_commit := 0.9
@export var range_mod := 0.98        ## доля урона, остающаяся через каждые 12,7 м
@export var max_speed := Vector2(240, 240)   ## юнитов/с: обычная и с оптикой
@export_group("Отдача")
@export var recoil_seed := 1
@export var recoil_angle_var := 0.0
@export var recoil_mag := Vector2(30, 30)     ## обычный режим и оптика
@export var recoil_mag_var := Vector2.ZERO
@export_group("Неточность, радианы (обычная / с оптикой)")
@export var spread := Vector2(0.0006, 0.0006)
@export var inacc_stand := Vector2(0.006, 0.006)
@export var inacc_crouch := Vector2(0.005, 0.005)
@export var inacc_move := 0.1
@export var inacc_jump := 0.1
@export var inacc_land := 0.0002
@export var inacc_fire := 0.008
@export_group("Восстановление, с (стоя / сидя)")
@export var recovery := Vector2(0.37, 0.3)
@export var recovery_final := Vector2(0.5, 0.42)
@export var recovery_shots := Vector2i(2, 5)
@export_group("Оптика")
## Вертикальный угол обзора двух ступеней, 0 — без оптики.
@export var scope_fov := 0.0
@export var scope_fov2 := 0.0
@export var unzoom_after_shot := false
@export_group("Анимация")
@export var kick_back := 0.045
@export var kick_up := 1.6
@export var kick_in := 0.04
@export var kick_out := 0.11

static var _all: Dictionary = {}
const ORDER: Array[String] = ["shtrih", "glock", "p250", "fiveseven", "tec9", "cz75", "deagle", "roy", "mp9", "mp7", "mp5sd", "ump45", "p90", "bizon", "rif", "galil", "famas", "m4a4", "m4a1s", "aug", "sg553", "ssg08", "linza"]

func is_pistol() -> bool: return kind == "Пистолет"

static func get_by_id(key: String) -> WeaponData:
	if not _all.has(key):
		_all[key] = load("res://data/weapons/%s.tres" % key)
	return _all[key]

var _table: Array = []

## Толчок выстрела номер i: x — угол в градусах от вертикали, y — сила.
func kick(i: int, scoped: bool) -> Vector2:
	if _table.is_empty(): _build()
	var t: PackedVector2Array = _table[1 if scoped else 0]
	return t[i % t.size()]

## Соседние толчки сглаживаются — так получается узнаваемый рисунок.
func _build() -> void:
	for m in 2:
		var r := SourceRng.new(recoil_seed)
		var t := PackedVector2Array()
		var cur := Vector2.ZERO
		for i in 64:
			var n := Vector2(r.between(-recoil_angle_var, recoil_angle_var), recoil_mag[m] + r.between(-recoil_mag_var[m], recoil_mag_var[m]))
			cur = cur.lerp(n, 0.55) if i > 0 else n
			t.append(cur)
		_table.append(t)
