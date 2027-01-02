class_name ViewModel extends Node3D
## Руки и оружие от первого лица. Только картинка: на расчёт выстрела не влияет.
const SLEEVE := Color("33444f")
const SLEEVE_D := Color("25323a")
const GLOVE := Color("66757b")
const GLOVE_L := Color("9fb0b6")
const BASE := Vector3(0.235, -0.235, -0.57)
var id := ""
var _sway := Node3D.new()
var _kick := Node3D.new()
var _pose := Node3D.new()
var _gun := Node3D.new()
var _body := MeshInstance3D.new()
var _bolt := Node3D.new()
var _bolt_mesh := MeshInstance3D.new()
var _mag := Node3D.new()
var _mag_mesh := MeshInstance3D.new()
var _arm_r := Node3D.new()
var _arm_l := Node3D.new()
var _flash := MeshInstance3D.new()
var _anim := AnimationPlayer.new()
var _kick_goal := 0.0
var _kick_now := 0.0
var _kick_side := 0.0
var _bolt_t := 1.0
var _flash_t := 0.0
var _time := 0.0
var _walk := 0.0
var _bob := 0.0
var _land := 0.0
var _lag := Vector2.ZERO
var _wall := 0.0
var recoil := Vector2.ZERO           ## остаток отдачи сверх поворота камеры, градусы
var _data: WeaponData
static var _libs: Dictionary = {}

func _init() -> void:
	_sway.name = "Sway"; _kick.name = "Kick"; _pose.name = "Pose"; _gun.name = "Gun"; _bolt.name = "Bolt"; _mag.name = "Mag"; _arm_l.name = "ArmL"; _arm_r.name = "ArmR"
	add_child(_sway)
	_sway.add_child(_kick)
	_kick.add_child(_pose)
	_pose.add_child(_gun)
	_gun.add_child(_body)
	_gun.add_child(_bolt)
	_bolt.add_child(_bolt_mesh)
	_gun.add_child(_mag)
	_mag.add_child(_mag_mesh)
	_pose.add_child(_arm_r)
	_pose.add_child(_arm_l)
	_arm_r.add_child(_mesh(_arm(1.0)))
	_arm_l.add_child(_mesh(_arm(-1.0)))
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load("res://assets/textures/flash.png")
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fm.use_z_clip_scale = true
	fm.z_clip_scale = 0.12
	fm.use_fov_override = true
	fm.fov_override = 58.0
	q.material = fm
	_flash.mesh = q
	_flash.visible = false
	_gun.add_child(_flash)
	_anim.name = "Anim"
	add_child(_anim)
	for m: MeshInstance3D in [_body, _bolt_mesh, _mag_mesh, _flash]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mesh(m: Mesh) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

## Рука: ладонь в начале координат, предплечье уходит назад, вниз и наружу.
static func _arm(side: float) -> ArrayMesh:
	var b := BoxBuilder.new()
	var r := Vector3(0.42, -0.22 * side, 0) if side > 0 else Vector3(0.38, 0.5, 0)
	var back := Basis.from_euler(r) * Vector3.BACK
	var up := Basis.from_euler(r) * Vector3.UP
	if side > 0:
		b.box(Vector3(0.012, -0.03, 0.035), Vector3(0.07, 0.085, 0.07), GLOVE, "cloth", 0, Vector3(0.25, 0, 0))
		for i in 3: b.box(Vector3(-0.012, -0.022 - i * 0.026, -0.012 + i * 0.006), Vector3(0.068, 0.022, 0.03), GLOVE_L if i == 0 else GLOVE, "cloth", 0, Vector3(0.1, 0, 0))
		b.box(Vector3(0.026, 0.016, -0.03), Vector3(0.016, 0.02, 0.075), GLOVE, "cloth")     # указательный
		b.box(Vector3(-0.03, 0.02, 0.02), Vector3(0.018, 0.022, 0.06), GLOVE, "cloth")       # большой
		b.box(Vector3(0.05, -0.02, 0.035), Vector3(0.006, 0.03, 0.04), Color("60d0c2"), "cloth")
	else:
		b.box(Vector3(-0.012, -0.018, 0.0), Vector3(0.09, 0.05, 0.085), GLOVE, "cloth")
		for i in 4: b.box(Vector3(0.042, 0.012, -0.033 + i * 0.022), Vector3(0.018, 0.05, 0.019), GLOVE_L if i % 2 == 0 else GLOVE, "cloth")
		b.box(Vector3(-0.052, 0.016, -0.012), Vector3(0.02, 0.056, 0.03), GLOVE, "cloth")
		b.box(Vector3(-0.012, -0.045, 0.0), Vector3(0.05, 0.006, 0.05), Color("60d0c2"), "cloth")
	var w := Vector3(0.012, -0.035, 0.05) if side > 0 else Vector3(-0.02, -0.025, 0.03)
	b.box(w + back * 0.05, Vector3(0.075, 0.07, 0.05), GLOVE_L, "cloth", 0, r)                # манжета
	b.box(w + back * 0.05 + up * 0.037, Vector3(0.04, 0.008, 0.03), Color("f4b551"), "cloth", 0, r)
	b.box(w + back * 0.1, Vector3(0.095, 0.092, 0.05), SLEEVE_D, "cloth", 0, r)
	b.box(w + back * 0.27, Vector3(0.105, 0.102, 0.3), SLEEVE, "cloth", 0, r)
	b.box(w + back * 0.24, Vector3(0.109, 0.106, 0.045), Color("dfe3df"), "cloth", 0, r)
	return b.commit(true)

func equip(d: WeaponData) -> void:
	_data = d
	id = d.id
	var p := WeaponModels.parts(id, true)
	_body.mesh = p.body
	_bolt_mesh.mesh = p.bolt
	_mag_mesh.mesh = p.mag
	var pt: Dictionary = WeaponModels.POINTS[id]
	_flash.position = pt.muzzle + Vector3(0, 0, -0.06)
	if not _libs.has(id): _libs[id] = _make_library(d, pt)
	if _anim.has_animation_library(""): _anim.remove_animation_library("")
	_anim.add_animation_library("", _libs[id])
	_rest()
	_kick_goal = 0.0
	_kick_now = 0.0
	_bolt_t = 1.0
	_anim.play("deploy")

func _rest() -> void:
	var pt: Dictionary = WeaponModels.POINTS[id]
	_pose.position = Vector3.ZERO
	_pose.rotation = Vector3.ZERO
	_arm_r.position = Vector3(0, -0.005, 0.02)
	_arm_r.rotation = Vector3.ZERO
	_arm_l.position = pt.l
	_arm_l.rotation = Vector3.ZERO
	_mag.position = pt.mag
	_mag.rotation = Vector3.ZERO
	_mag.visible = true
	_bolt.position = Vector3.ZERO

func play_reload(empty: bool) -> void: _anim.play("reload_empty" if empty else "reload", 0.06)
func play_inspect() -> void:
	if _anim.current_animation != "inspect": _anim.play("inspect", 0.08)
func stop_gesture() -> void:
	if _anim.current_animation in ["reload", "reload_empty", "inspect"]:
		_anim.play("idle", 0.09)
		_mag.visible = true

func fire() -> void:
	if _anim.current_animation == "inspect" or _anim.current_animation == "deploy":
		_anim.play("idle", 0.05)
	_kick_goal = minf(_kick_goal + 1.0, 1.55)
	_kick_side = randf_range(-1.0, 1.0)
	_bolt_t = 0.0
	_flash_t = 0.034
	_flash.visible = true
	_flash.rotation.z = (randi() % 4) * PI * 0.5 + PI * 0.25 * (randi() % 2)
	_flash.scale = Vector3.ONE * (0.45 if Settings.flag("less_flash") else randf_range(0.85, 1.1))

func land(speed: float) -> void: _land = clampf(speed / 9.0, 0.2, 1.0)
func look(delta: Vector2) -> void: _lag = (_lag + delta * 0.6).limit_length(3.0)

## Точка дула в мире с поправкой на собственное поле зрения модели.
func muzzle_world(cam: Camera3D) -> Vector3:
	var l := cam.global_transform.affine_inverse() * _flash.global_position
	var k := tan(deg_to_rad(cam.fov * 0.5)) / tan(deg_to_rad(29.0))
	return cam.global_transform * Vector3(l.x * k, l.y * k, l.z)

func update(dt: float, speed: float, airborne: bool, wall_dist: float, scope: float) -> void:
	if _data == null: return
	_time += dt
	visible = scope < 0.6
	var s := 0.54
	scale = Vector3(-s if Settings.idx("hand") == 1 else s, s, s)
	var bob := Settings.flag("bob") and not Settings.flag("less_motion")
	# отдача рук: быстрый уход, мягкий возврат, импульсы складываются с ограничением
	if _kick_now < _kick_goal:
		_kick_now = minf(_kick_goal, _kick_now + dt / _data.kick_in * maxf(_kick_goal, 0.6))
		if _kick_now >= _kick_goal: _kick_goal = 0.0
	else:
		_kick_now = lerpf(_kick_now, 0.0, 1.0 - exp(-dt * 3.2 / _data.kick_out))
		_kick_goal = 0.0
	_kick.position = Vector3(_kick_side * 0.002, 0.004, _data.kick_back) * _kick_now
	_kick.rotation_degrees = Vector3(_data.kick_up * _kick_now, _kick_side * 0.25 * _kick_now, _kick_side * 0.8 * _kick_now)
	_bolt_t += dt
	var bt := clampf(_bolt_t / 0.085, 0.0, 1.0)
	_bolt_mesh.position.z = (bt / 0.35 if bt < 0.35 else 1.0 - (bt - 0.35) / 0.65) * (0.03 if id == "shtrih" else 0.05)
	_flash_t -= dt
	if _flash_t <= 0.0: _flash.visible = false
	# дыхание 4 с, шаг, приземление, инерция взгляда
	var br := sin(_time * TAU / 4.0)
	var wl := clampf(speed / Fighter.RUN, 0.0, 1.0) * (0.0 if airborne or not bob else 1.0)
	_bob = lerpf(_bob, wl, 1.0 - exp(-dt * 9.0))
	_walk += dt * speed * 1.5
	_land = move_toward(_land, 0.0, dt * 3.6)
	_lag = _lag.lerp(Vector2.ZERO, 1.0 - exp(-dt * 12.0))
	_wall = lerpf(_wall, clampf((0.95 - wall_dist) / 0.6, 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	var land := sin(_land * PI) * 0.035
	_sway.position = BASE + Vector3(sin(_walk) * 0.009 * _bob - _lag.x * 0.004, br * 0.0022 - absf(cos(_walk)) * 0.008 * _bob - land + _lag.y * 0.003 + (0.012 if airborne else 0.0), 0.016 * _bob + _wall * 0.17)
	# сдвиги как viewmodel_offset: x вправо, y вперёд, z вверх; больший угол обзора отодвигает модель
	_sway.position += Vector3(Settings.num("vm_x") - 1.0, Settings.num("vm_z") + 1.0, 1.0 - Settings.num("vm_y")) * 0.0254 + Vector3(0, -0.02, -0.075) * (Settings.num("vm_fov") - 60.0) / 8.0
	_sway.position = _sway.position.lerp(Vector3(0.0, BASE.y + 0.05, BASE.z + 0.05), scope)
	_sway.rotation_degrees = Vector3(recoil.y * 0.55 + br * 0.25 + _lag.y * 0.9 + _wall * 24.0 - land * 60.0, 1.6 - _lag.x * 1.1 - recoil.x * 0.55, -_lag.x * 1.2 + sin(_walk) * 0.7 * _bob)

static func _make_library(d: WeaponData, pt: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var l: Vector3 = pt.l
	var g: Vector3 = pt.mag
	var idle := _new_anim(0.1)
	_rest_tracks(idle, l, g, 0.0)
	lib.add_animation("idle", idle)
	# доставание: подъём снизу, вторая кисть находит опору, короткое затухание
	var a := _new_anim(d.deploy_time + 0.16)
	var t := d.deploy_time
	_key(a, "Sway/Kick/Pose:position", [[0, Vector3(0.05, -0.26, 0.06)], [t * 0.72, Vector3(0, 0.012, -0.008)], [t, Vector3(0, -0.004, 0)], [t + 0.16, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose:rotation_degrees", [[0, Vector3(-38, 22, -18)], [t * 0.72, Vector3(3.5, -1.5, 2)], [t, Vector3(-1, 0.5, 0)], [t + 0.16, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/ArmL:position", [[0, l + Vector3(-0.1, -0.16, 0.14)], [t * 0.45, l + Vector3(-0.06, -0.08, 0.06)], [t * 0.85, l]])
	_rest_mag(a, g)
	lib.add_animation("deploy", a)
	for empty: bool in [false, true]: lib.add_animation("reload_empty" if empty else "reload", _reload(d, l, g, empty))
	# осмотр: наклон к свету, палец по делениям, вторая сторона
	a = _new_anim(WeaponSim.INSPECT_TIME)
	_key(a, "Sway/Kick/Pose:position", [[0, Vector3.ZERO], [0.35, Vector3(-0.07, 0.05, 0.02)], [1.15, Vector3(-0.065, 0.055, 0.03)], [1.5, Vector3(-0.05, 0.05, 0.05)], [1.95, Vector3(-0.045, 0.045, 0.05)], [2.3, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose:rotation_degrees", [[0, Vector3.ZERO], [0.35, Vector3(8, -28, 34)], [1.15, Vector3(10, -32, 38)], [1.5, Vector3(12, 38, -30)], [1.95, Vector3(9, 42, -34)], [2.3, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/ArmL:position", [[0, l], [0.3, l + Vector3(-0.06, 0.0, 0.1)], [0.5, l + Vector3(-0.045, 0.075, 0.07)], [0.72, l + Vector3(-0.045, 0.075, 0.03)], [0.94, l + Vector3(-0.045, 0.075, -0.02)], [1.3, l + Vector3(-0.02, -0.02, 0.0)], [1.5, l], [2.3, l]])
	_rest_mag(a, g)
	lib.add_animation("inspect", a)
	return lib

static func _reload(d: WeaponData, l: Vector3, g: Vector3, empty: bool) -> Animation:
	var a := _new_anim(d.reload_time)
	# опорные времена «Рифа» масштабируются вокруг точки фиксации магазина
	var f := func(t: float) -> float: return t * d.reload_commit / 1.24 if t <= 1.24 else d.reload_commit + (t - 1.24) * (d.reload_time - d.reload_commit) / 0.66
	_key(a, "Sway/Kick/Pose:position", [[0, Vector3.ZERO], [f.call(0.28), Vector3(-0.03, 0.035, 0.03)], [f.call(0.55), Vector3(-0.03, 0.05, 0.035)], [f.call(0.93), Vector3(-0.035, 0.03, 0.03)], [f.call(1.2), Vector3(-0.03, 0.03, 0.03)], [f.call(1.27), Vector3(-0.025, 0.055, 0.03)], [f.call(1.58), Vector3(-0.008, 0.01, 0.008)], [f.call(1.9), Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose:rotation_degrees", [[0, Vector3.ZERO], [f.call(0.28), Vector3(13, 9, -24)], [f.call(0.55), Vector3(17, 11, -29)], [f.call(0.93), Vector3(12, 9, -26)], [f.call(1.2), Vector3(13, 9, -25)], [f.call(1.27), Vector3(19, 10, -22)], [f.call(1.58), Vector3(3, 2, -5 if not empty else 9)], [f.call(1.9), Vector3.ZERO]])
	var grab := g + Vector3(-0.012, -0.1, 0.01)
	var out := Vector3(-0.07, -0.3, 0.12)
	_key(a, "Sway/Kick/Pose/ArmL:position", [[0, l], [f.call(0.28), grab], [f.call(0.34), grab], [f.call(0.62), grab + out], [f.call(0.8), grab + out], [f.call(1.08), grab + Vector3(-0.015, -0.07, 0.015)], [f.call(1.24), grab], [f.call(1.34), grab], [f.call(1.58), l if not empty else l + Vector3(-0.03, 0.05, 0.16)], [f.call(1.72), l if not empty else l + Vector3(-0.03, 0.05, 0.22)], [f.call(1.88), l]])
	_key(a, "Sway/Kick/Pose/ArmL:rotation_degrees", [[0, Vector3.ZERO], [f.call(0.28), Vector3(18, 0, -14)], [f.call(1.34), Vector3(18, 0, -14)], [f.call(1.58), Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/Gun/Mag:position", [[0, g], [f.call(0.34), g], [f.call(0.55), g + Vector3(-0.02, -0.14, 0.03)], [f.call(0.66), g + out], [f.call(0.84), g + out], [f.call(1.08), g + Vector3(-0.015, -0.075, 0.015)], [f.call(1.24), g]])
	_key(a, "Sway/Kick/Pose/Gun/Mag:rotation_degrees", [[0, Vector3.ZERO], [f.call(0.34), Vector3.ZERO], [f.call(0.6), Vector3(-20, 0, 16)], [f.call(0.84), Vector3(-16, 0, 12)], [f.call(1.1), Vector3(-5, 0, 0)], [f.call(1.24), Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/Gun/Mag:visible", [[0, true], [f.call(0.66), false], [f.call(0.8), true]], true)
	var z := Vector3(0, 0, 0.055)
	_key(a, "Sway/Kick/Pose/Gun/Bolt:position", [[0, Vector3.ZERO if not empty else z * 0.7], [f.call(1.56), Vector3.ZERO if not empty else z * 0.7], [f.call(1.68), Vector3.ZERO if not empty else z], [f.call(1.74), Vector3.ZERO]])
	return a

static func _rest_mag(a: Animation, g: Vector3) -> void:
	_key(a, "Sway/Kick/Pose/Gun/Mag:position", [[0, g]])
	_key(a, "Sway/Kick/Pose/Gun/Mag:rotation_degrees", [[0, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/Gun/Mag:visible", [[0, true]], true)
	_key(a, "Sway/Kick/Pose/Gun/Bolt:position", [[0, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/ArmL:rotation_degrees", [[0, Vector3.ZERO]])

static func _rest_tracks(a: Animation, l: Vector3, g: Vector3, t: float) -> void:
	_key(a, "Sway/Kick/Pose:position", [[t, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose:rotation_degrees", [[t, Vector3.ZERO]])
	_key(a, "Sway/Kick/Pose/ArmL:position", [[t, l]])
	_rest_mag(a, g)

static func _new_anim(length: float) -> Animation:
	var a := Animation.new()
	a.length = length
	return a

static func _key(a: Animation, path: String, keys: Array, discrete := false) -> void:
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, NodePath(path))
	a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if discrete else Animation.UPDATE_CONTINUOUS)
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
	for k in keys: a.track_insert_key(t, k[0], k[1], 1.0 if discrete else -1.7)
