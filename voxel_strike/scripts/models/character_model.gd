class_name CharacterModel extends Node3D
## Боец из Blender (tools/blender_models.py): одна сетка с жёсткими костями. Ноги по скорости, верх по взгляду.
enum B {PELVIS, TORSO, HEAD, UARM_L, FARM_L, UARM_R, FARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R}
const THIGH := 0.38
const SHIN := 0.40
const UARM := 0.28
const FARM := 0.27
const TEAMS := [   ## куртка, тёмная, полосы, брюки — те же цвета, что в tools/blender_models.py
	[[Color("3b445a"), Color("2f374b"), Color("e9ecea"), Color("2b3243")], [Color("b9955c"), Color("94764a"), Color("3a2f25"), Color("695e3d")]],
	[[Color("1f6b6b"), Color("195757"), Color("eafaf5"), Color("1b4848")], [Color("d79a35"), Color("ae7a26"), Color("3a2a14"), Color("6b5a35")]],
	[[Color("a9b1ba"), Color("8b949f"), Color("2a3a48"), Color("5d6672")], [Color("a8483c"), Color("86372e"), Color("2a1614"), Color("4f3632")]]]
var _look := 0
var _hero := false
var skel := Skeleton3D.new()
var body := MeshInstance3D.new()
var gun := MeshInstance3D.new()
var flash := MeshInstance3D.new()
var gun_id := ""
var phase := 0.0
var gesture := 0.0             ## меню: поправить перчатку
var gesture_kind := 0
var menu_pose := false
var pose := "calm"             ## меню: calm, ready, crossed
var look := Vector2.ZERO       ## меню: куда повёрнута голова
var action_t := 0.0            ## работа у терминала
var reload_t := -1.0
var _vel := Vector2.ZERO
var _kick := 0.0
var _flash_t := 0.0
var _time := randf() * 10.0
var _crouch := 0.0
var _air := 0.0
var _land := 0.0
var _facing := 0.0
var _init_face := false

func _init(look_id := 0, hero := false) -> void:
	_look = look_id
	_hero = hero
	for i in B.size(): skel.add_bone(B.keys()[i])
	if hero: skel.set_bone_pose_scale(B.HEAD, Vector3.ONE * 0.9)
	add_child(skel)
	body.mesh = mesh_for(look_id, hero)
	_paint()
	skel.add_child(body)
	body.skeleton = body.get_path_to(skel) if body.is_inside_tree() else NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.8, 0, -0.9), Vector3(1.6, 2.1, 1.8))
	_contrast()
	Settings.changed.connect(func(k: String) -> void: 
		if k == "boost": _contrast()
		elif k == "team_color": _paint())
	skel.add_child(gun)
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/flash.png")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	flash.mesh = q
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun.add_child(flash)

static var _rim: ShaderMaterial
## Повышенный контраст: светлая кромка, чтобы фигура не сливалась со стеной.
func _contrast() -> void:
	if _rim == null:
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nvoid fragment(){ float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = vec3(0.9, 0.95, 1.0) * (0.05 + f * 0.3); }"
		_rim = ShaderMaterial.new()
		_rim.shader = s
	body.material_overlay = _rim if Settings.flag("boost") else null

## Облик: 0 — капюшон, 1 — каска, 2 — девушка. Первая команда — 0 и 2, вторая — 1.
static func mesh_for(look: int, hero: bool) -> ArrayMesh: return load("res://assets/models/%s_%d.res" % ["hero" if hero else "char", look])

func _paint() -> void: body.material_override = Mats.model("hero_%d" % _look if _hero else "char_%d_%d" % [_look, Settings.idx("team_color")])

func set_gun(id: String) -> void:
	gun_id = id
	if id == "":
		gun.mesh = null
		return
	gun.mesh = WeaponModels.parts(id).whole
	gun.material_override = Mats.model(id)
	flash.position = WeaponModels.POINTS[id].muzzle + Vector3(0, 0, -0.08)

func fire() -> void:
	_kick = minf(_kick + 1.0, 1.5)
	_flash_t = 0.04
	flash.visible = true

func land() -> void: _land = 1.0
func muzzle() -> Vector3: return flash.global_position

func _bone(i: int, origin: Vector3, basis: Basis) -> void:
	skel.set_bone_pose_position(i, origin)
	skel.set_bone_pose_rotation(i, basis.get_rotation_quaternion())

## Двухзвенный шарнир: корень, цель, сгиб в сторону pole. Звенья смотрят по −Y.
func _limb(a: int, b: int, root: Vector3, goal: Vector3, la: float, lb: float, pole: Vector3, front := 1.0, twist := Vector3.ZERO) -> void:
	var v := goal - root
	var d := clampf(v.length(), 0.05, la + lb - 0.002)
	var dir := v.normalized()
	var x := (la * la - lb * lb + d * d) / (2.0 * d)
	var h := sqrt(maxf(la * la - x * x, 0.0))
	var side := (pole - dir * pole.dot(dir)).normalized()
	var knee := root + dir * x + side * h
	var face := pole * front if twist == Vector3.ZERO else twist     # куда смотрит тыл звена
	_bone(a, root, _aim(knee - root, face))
	_bone(b, knee, _aim(root + dir * d - knee, face))

static func _aim(down: Vector3, pole: Vector3) -> Basis:
	var y := -down.normalized()
	var x := pole.cross(y)
	x = Vector3.RIGHT if x.length() < 0.001 else x.normalized()
	return Basis(-x, y, (-x).cross(y))

## vel — локальная скорость (x вправо, y вперёд), pitch — наклон взгляда.
func animate(dt: float, world_vel: Vector3, yaw: float, pitch: float, crouch: float, air: bool) -> void:
	_time += dt
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-dt * 16.0))
	_flash_t -= dt
	if _flash_t <= 0.0: flash.visible = false
	_crouch = crouch
	_air = lerpf(_air, 1.0 if air else 0.0, 1.0 - exp(-dt * 14.0))
	_land = move_toward(_land, 0.0, dt * 4.0)
	# корпус догоняет взгляд, разворот стоя — доворотом
	if not _init_face:
		_facing = yaw
		_init_face = true
	var spd := Vector2(world_vel.x, world_vel.z).length()
	var diff := wrapf(yaw - _facing, -PI, PI)
	var turn := 10.0 if spd > 0.3 or absf(diff) > 0.9 else 1.2
	_facing += diff * (1.0 - exp(-dt * turn))
	diff = wrapf(yaw - _facing, -PI, PI)
	rotation.y = _facing
	var lv := Basis(Vector3.UP, -_facing) * world_vel
	_vel = _vel.lerp(Vector2(lv.x, -lv.z), 1.0 - exp(-dt * 14.0))
	var v := _vel.length()
	var cycle := clampf(0.95 - v * 0.065, 0.58, 0.95)        # с, длина цикла по скорости
	if v > 0.15: phase = fposmod(phase + dt / cycle, 1.0)
	var move := clampf(v / 1.2, 0.0, 1.0)
	var run := clampf((v - 2.0) / 3.0, 0.0, 1.0)
	var bounce := absf(sin(phase * TAU)) * 0.035 * move * (1.0 - _air)
	var hip := 0.80 - 0.30 * crouch - bounce - 0.02 * run - sin(_land * PI) * 0.1
	var breathe := sin(_time * TAU / 4.0) * 0.006
	var dir := Vector3(_vel.x, 0, -_vel.y).normalized() if v > 0.05 else Vector3.FORWARD
	# ноги: опорная стопа движется ровно против скорости корпуса
	for s in 2:
		var sx := -0.1 if s == 0 else 0.1
		var p := fposmod(phase + 0.5 * s, 1.0)
		var stance := lerpf(0.58, 0.46, run)
		var reach := v * cycle * stance * 0.5
		var along := 0.0
		var lift := 0.0
		if p < stance: along = lerpf(reach, -reach, p / stance)
		else:
			var q := (p - stance) / (1.0 - stance)
			along = lerpf(-reach, reach, smoothstep(0.0, 1.0, q))
			lift = sin(q * PI) * lerpf(0.09, 0.2, run)
		var rest := Vector3(sx * (1.15 + crouch * 0.5), 0.07, -0.02 + (-0.16 if s == 0 else 0.14) * (crouch + 0.35 * (1.0 - move)))
		var foot := rest.lerp(Vector3(sx, 0.07, 0), move) + dir * along * move + Vector3.UP * lift * move
		foot = foot.lerp(Vector3(sx, hip - 0.58 + 0.1 * s, -0.12 + 0.24 * s), _air)
		_limb(B.THIGH_L if s == 0 else B.THIGH_R, B.SHIN_L if s == 0 else B.SHIN_R, Vector3(sx, hip, 0), foot, THIGH, SHIN, Vector3(sx * 0.6, 0.1, -1), -1.0)   # колено и носок вперёд
	_bone(B.PELVIS, Vector3(0, hip, 0), Basis(Vector3.UP, diff * 0.3) * Basis(Vector3.BACK, sin(phase * TAU) * 0.05 * move))
	var up := Basis(Vector3.UP, diff)
	var lean := -(0.1 * run + 0.22 * crouch) + pitch * 0.28 - _kick * -0.03
	var tb := up * Basis(Vector3.RIGHT, lean)
	var tp := Vector3(0, hip + 0.1, 0)
	_bone(B.TORSO, tp, tb)
	var neck := tp + tb * Vector3(0, 0.47 + breathe, 0)
	var head := up * Basis(Vector3.RIGHT, pitch * 0.85)
	_bone(B.HEAD, neck, head)
	var sl := tp + tb * Vector3(-0.29, 0.37 + breathe, 0)
	var sr := tp + tb * Vector3(0.29, 0.37 + breathe, 0)
	if gun_id == "":
		_relaxed(sl, sr, tb)
		return
	# оружие держится у плеча и следует взгляду, кисти — точкам хвата
	var gb := up * Basis(Vector3.RIGHT, pitch + _kick * 0.05 - _air * 0.12)
	var short := WeaponData.get_by_id(gun_id).is_pistol()
	var gp := tp + tb * Vector3(0, 0.37, 0) + gb * (Vector3(0.1, -0.03, -0.42) if short else Vector3(0.13, -0.06, -0.26)) + gb * Vector3(0, 0, _kick * 0.04)
	var lo := 0.0
	if reload_t >= 0.0: lo = sin(clampf(reload_t, 0.0, 1.0) * PI)
	gb = gb * Basis(Vector3.BACK, lo * 0.5) * Basis(Vector3.RIGHT, lo * 0.35 - action_t * 0.9)
	gp.y -= action_t * 0.12
	gun.transform = Transform3D(gb, gp)
	var pt: Dictionary = WeaponModels.POINTS[gun_id]
	var lh: Vector3 = gp + gb * (pt.l as Vector3 + Vector3(0, -0.04, 0))
	if reload_t >= 0.0:
		var m := gp + gb * (pt.mag as Vector3 + Vector3(0, -0.14, 0))
		lh = lh.lerp(m.lerp(tp + tb * Vector3(-0.16, 0.02, -0.2), absf(sin(reload_t * TAU)) * 0.9), clampf(lo * 3.0, 0.0, 1.0))
	lh = lh.lerp(tp + up * Vector3(-0.12, 0.25 + sin(_time * 14.0) * 0.02, -0.5), action_t)
	_limb(B.UARM_R, B.FARM_R, sr, gp + gb * Vector3(0.01, -0.03, 0.04), UARM, FARM, tb * Vector3(0.9, -0.8, 0.4))
	_limb(B.UARM_L, B.FARM_L, sl, lh, UARM, FARM, tb * Vector3(-0.7, -0.9, 0.2))

func _relaxed(sl: Vector3, sr: Vector3, tb: Basis) -> void:
	_limb(B.UARM_L, B.FARM_L, sl, sl + tb * Vector3(-0.07, -0.5, -0.06), UARM, FARM, tb * Vector3(-0.5, -0.3, 0.9))
	_limb(B.UARM_R, B.FARM_R, sr, sr + tb * Vector3(0.07, -0.5, -0.06), UARM, FARM, tb * Vector3(0.5, -0.3, 0.9))

## Живая стойка меню: дыхание, перенос веса, взгляд, кисти и жесты.
func idle(dt: float, yaw: float) -> void:
	_time += dt
	rotation.y = yaw
	var br := sin(_time * TAU / 3.8)                       # вдох и выдох
	var sway := sin(_time * TAU / 7.3) * 0.6 + sin(_time * TAU / 11.9) * 0.4
	var g := smoothstep(0.0, 0.22, gesture) * (1.0 - smoothstep(0.74, 1.0, gesture)) if gesture > 0.0 else 0.0
	var hip := 0.795 + absf(sway) * -0.006
	var side := sway * 0.022
	for s in 2:
		var x := -0.115 if s == 0 else 0.115
		_limb(B.THIGH_L if s == 0 else B.THIGH_R, B.SHIN_L if s == 0 else B.SHIN_R, Vector3(side + (-0.1 if s == 0 else 0.1), hip, 0), Vector3(x * 1.25, 0.07, -0.04 if s == 0 else 0.05), THIGH, SHIN, Vector3(x * 0.6, 0.1, -1), -1.0)
	_bone(B.PELVIS, Vector3(side, hip, 0), Basis(Vector3.BACK, -sway * 0.025))
	var tb := Basis(Vector3.UP, sway * 0.03) * Basis(Vector3.BACK, sway * 0.018) * Basis(Vector3.RIGHT, -0.015 + br * 0.011)
	var tp := Vector3(side, hip + 0.1, 0)
	_bone(B.TORSO, tp, tb)
	# взгляд: медленно осматривается, в жесте — кивок или поворот
	var hy := sin(_time * 0.53) * 0.10 + sin(_time * 0.29 + 1.7) * 0.11
	var hp := sin(_time * 0.41 + 0.6) * 0.035 + br * 0.008
	if gesture_kind == 1: hp += sin(gesture * TAU * 2.0) * 0.12 * g
	elif gesture_kind == 2: hy += sin(gesture * TAU) * 0.45
	_bone(B.HEAD, tp + tb * Vector3(0, 0.47 + br * 0.004, 0), Basis(Vector3.UP, hy - look.x) * Basis(Vector3.RIGHT, hp + look.y) * Basis(Vector3.BACK, sway * 0.02))
	var w := 0.24 if _look == 2 else 0.272
	var sl := tp + tb * Vector3(-w, 0.365 + br * 0.006, 0)
	var sr := tp + tb * Vector3(w, 0.365 + br * 0.006, 0)
	var f := sin(_time * 1.3) * 0.012
	var l := Vector3(-0.13, -0.47, -0.06 + f)
	var r := Vector3(0.13, -0.47, -0.06 - f)
	var pl := Vector3(-0.5, -0.1, 0.8)
	var pr := Vector3(0.5, -0.1, 0.8)
	if pose == "crossed":
		l = Vector3(0.29, -0.245 + br * 0.008, -0.27)
		r = Vector3(-0.27, -0.165 + br * 0.008, -0.33)
		pl = Vector3(-0.5, -1.0, -0.2)
		pr = Vector3(0.5, -1.0, -0.2)
		if gesture_kind == 0: r = r.lerp(Vector3(-0.12, 0.10, -0.32), g)    # поправляет прядь
	elif pose == "ready":
		l = Vector3(-0.045, -0.465, -0.11 + f)
		r = Vector3(0.045, -0.465, -0.11 - f)
		pl = Vector3(-0.9, 0.0, 0.5)
		pr = Vector3(0.9, 0.0, 0.5)
		if gesture_kind == 0:       # рука к гарнитуре
			r = r.lerp(Vector3(-0.07, 0.16, -0.16), g)
			pr = pr.lerp(Vector3(1.0, -0.4, -0.3), g)
	elif gesture_kind == 0:         # поправляет перчатку
		l = l.lerp(Vector3(0.22, -0.20, -0.33), g)
		r = r.lerp(Vector3(-0.2 + sin(gesture * TAU * 3.0) * 0.02, -0.16, -0.36), g)
	_limb(B.UARM_L, B.FARM_L, sl, sl + tb * l, UARM, FARM, tb * pl, 1.0, tb * Vector3(-0.25, 0.15, 1))
	_limb(B.UARM_R, B.FARM_R, sr, sr + tb * r, UARM, FARM, tb * pr, 1.0, tb * Vector3(0.25, 0.15, 1))
