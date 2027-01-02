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
@export_group("Отдача")
## x — номер выстрела, y/z — полное смещение вправо/вверх в градусах.
@export var recoil_curve: PackedVector3Array
@export var recoil_delay := 0.12
@export var recoil_return := 0.26
@export_group("Разброс, градусы")
@export var spread_burst := 0.22
@export var spread_burst_shots := 12
@export var spread_move := 1.6
@export var spread_air := 2.6
@export var spread_hip := 0.0
@export_group("Оптика")
@export var scope_fov := 0.0
@export_group("Анимация")
@export var kick_back := 0.045
@export var kick_up := 1.6
@export var kick_in := 0.04
@export var kick_out := 0.11

static var _all: Dictionary = {}
const ORDER: Array[String] = ["shtrih", "roy", "rif", "linza"]

static func get_by_id(key: String) -> WeaponData:
	if not _all.has(key):
		_all[key] = load("res://data/weapons/%s.tres" % key)
	return _all[key]

## Линейная интерполяция полной кривой отдачи по номеру выстрела (от 1).
func recoil_at(shot: float) -> Vector2:
	if recoil_curve.is_empty():
		return Vector2.ZERO
	var prev := recoil_curve[0]
	if shot <= prev.x:
		return Vector2(prev.y, prev.z)
	for p in recoil_curve:
		if shot <= p.x:
			var k := (shot - prev.x) / maxf(p.x - prev.x, 0.0001)
			return Vector2(lerpf(prev.y, p.y, k), lerpf(prev.z, p.z, k))
		prev = p
	return Vector2(prev.y, prev.z)
