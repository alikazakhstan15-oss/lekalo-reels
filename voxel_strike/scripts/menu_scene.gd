class_name MenuScene extends Node3D
## Фон меню «Волнорез»: персонаж, кран, утро. В «Арсенале» камера переходит к модели.
const CAM := [Vector3(0.9, 1.55, 3.6), Vector3(-2.0, -4.0, 0)]
var cam := Camera3D.new()
var actor := CharacterModel.new(0)
var stand := Node3D.new()
var _parts: Array[MeshInstance3D] = []
var _gt := 3.0
var _tw: Tween
var _spin := Vector2(0.5, 0.15)
var _vel := Vector2(0.25, 0)
var _insp := -1.0
var _arsenal := false
var _key := Vector3(-9.0, 1.5, 1.0)

func _ready() -> void:
	add_child(Stage.make_menu())
	actor.menu_pose = true
	actor.position = Vector3(2.15, 0, 0.35)
	add_child(actor)
	add_child(stand)
	stand.position = _key
	for i in 3:
		var m := MeshInstance3D.new()
		stand.add_child(m)
		_parts.append(m)
	cam.fov = 38.0
	cam.position = CAM[0]
	cam.rotation_degrees = CAM[1]
	cam.far = 260
	add_child(cam)
	cam.make_current()
	for s: DirectionalLight3D in get_tree().get_nodes_in_group("sun"):
		Settings.apply_sun(s)
		s.directional_shadow_max_distance = 22.0
	show_weapon("rif")
	Sfx.ambient(true)

func show_weapon(id: String) -> void:
	var p := WeaponModels.parts(id)
	_parts[0].mesh = p.body
	_parts[1].mesh = p.bolt
	_parts[2].mesh = p.mag
	for m in _parts: m.material_override = Mats.model(id)
	_parts[2].position = WeaponModels.POINTS[id].mag
	_spin = Vector2(0.5, 0.15)
	_insp = -1.0
	var mid: float = (WeaponModels.POINTS[id].muzzle as Vector3).z * 0.5 + 0.1
	for m in _parts: m.set_meta("o", Vector3(0, -0.04, -mid))

func inspect() -> void: _insp = 0.0
func spin(r: Vector2) -> void:
	_vel = Vector2(r.x, r.y) * 0.5
	_spin += r * 0.008

func focus_arsenal(on: bool) -> void:
	_arsenal = on
	if _tw: _tw.kill()
	var p: Vector3 = _key + Vector3(-0.28, 0.1, 1.55) if on else CAM[0]
	var r: Vector3 = Vector3(-4, 0, 0) if on else CAM[1]
	if Settings.flag("less_motion"):
		cam.position = p
		cam.rotation_degrees = r
		return
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(cam, "position", p, 0.26)
	_tw.tween_property(cam, "rotation_degrees", r, 0.26)

func _process(dt: float) -> void:
	_gt -= dt
	if _gt < 0.0:
		_gt = randf_range(5.0, 9.0)
		actor.gesture_kind = randi() % 2
		actor.gesture = 0.001
	if actor.gesture > 0.0:
		actor.gesture += dt / 2.4
		if actor.gesture >= 1.0: actor.gesture = 0.0
	actor.animate(dt, Vector3.ZERO, PI + 0.32, 0.0, 0.0, false)
	_vel = _vel.lerp(Vector2(0.25, 0), 1.0 - exp(-dt * 3.0))
	_spin += _vel * dt
	_spin.y = clampf(_spin.y, -0.9, 0.9)
	var b := Basis(Vector3.RIGHT, _spin.y) * Basis(Vector3.UP, _spin.x - PI / 2)
	if _insp >= 0.0:
		_insp += dt / WeaponSim.INSPECT_TIME
		b = b * Basis(Vector3.BACK, sin(_insp * TAU) * 1.1)
		if _insp >= 1.0: _insp = -1.0
	stand.basis = b
	var left := Settings.idx("hand") == 1
	stand.scale = Vector3(-1 if left else 1, 1, 1)
	for i in 3: _parts[i].position = (_parts[i].get_meta("o", Vector3.ZERO) as Vector3) + (_parts[2].position - _parts[2].position if i < 2 else (WeaponModels.POINTS[_current()].mag as Vector3))

func _current() -> String:
	for id in WeaponData.ORDER:
		if WeaponModels.parts(id).body == _parts[0].mesh: return id
	return "rif"
