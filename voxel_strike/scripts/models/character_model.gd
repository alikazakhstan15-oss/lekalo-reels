class_name CharacterModel extends Node3D
## Кубический персонаж: одна сетка с жёсткими костями. Ноги по скорости, верх по взгляду.
enum B {PELVIS, TORSO, HEAD, UARM_L, FARM_L, UARM_R, FARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R}
const SKIN := Color("d9a77c")
const VISOR := Color("3d5560")
const THIGH := 0.38
const SHIN := 0.40
const UARM := 0.28
const FARM := 0.27
const TEAMS := [   ## куртка, тёмная, полосы, брюки
	[[Color("2f4560"), Color("22313f"), Color("e9ecea"), Color("38434a")], [Color("c98f3f"), Color("9c6a2c"), Color("3a2f25"), Color("6e6350")]],
	[[Color("2c8a86"), Color("1d5a5a"), Color("eafaf5"), Color("2c4347")], [Color("f0b040"), Color("b57d22"), Color("3a2a14"), Color("6b5a3a")]],
	[[Color("dfe3e4"), Color("a8b0b4"), Color("2a3a48"), Color("707a80")], [Color("b8463c"), Color("7e2d28"), Color("2a1614"), Color("5a3c38")]]]
static var _meshes: Dictionary = {}
var skel := Skeleton3D.new()
var body := MeshInstance3D.new()
var gun := MeshInstance3D.new()
var flash := MeshInstance3D.new()
var gun_id := ""
var phase := 0.0
var gesture := 0.0             ## меню: поправить перчатку
var gesture_kind := 0
var menu_pose := false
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

func _init(team := 0, detailed := false) -> void:
	for i in B.size(): skel.add_bone(B.keys()[i])
	add_child(skel)
	body.mesh = mesh_for(team, detailed)
	skel.add_child(body)
	body.skeleton = body.get_path_to(skel) if body.is_inside_tree() else NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.8, 0, -0.9), Vector3(1.6, 2.1, 1.8))
	_contrast()
	Settings.changed.connect(func(k: String) -> void: if k == "boost": _contrast())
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

static func mesh_for(team: int, detailed: bool) -> ArrayMesh:
	var c: Array = TEAMS[Settings.idx("team_color")][team]
	var key := "%d_%d_%s" % [Settings.idx("team_color"), team, detailed]
	if _meshes.has(key): return _meshes[key]
	var b := BoxBuilder.new()
	b.skinned = true
	b.density = 1.0
	var k := "cloth"
	# таз и торс из двух объёмов, нулевая точка — шарнир
	b.box(Vector3(0, 0.02, 0), Vector3(0.36, 0.16, 0.24), c[3], k, B.PELVIS)
	b.box(Vector3(0, 0.09, 0), Vector3(0.38, 0.05, 0.26), Color("2a2622"), "rubber", B.PELVIS)
	b.box(Vector3(0.0, 0.09, -0.135), Vector3(0.07, 0.045, 0.015), Color("f4b551"), "metal", B.PELVIS)
	b.box(Vector3(0, 0.11, 0), Vector3(0.38, 0.2, 0.24), c[1], k, B.TORSO)
	b.box(Vector3(0, 0.32, 0), Vector3(0.46, 0.25, 0.29), c[0], k, B.TORSO)
	b.box(Vector3(0, 0.465, 0), Vector3(0.24, 0.06, 0.22), c[1], k, B.TORSO)          # воротник
	if team == 0:
		b.box(Vector3(0, 0.31, 0), Vector3(0.466, 0.085, 0.297), c[2], k, B.TORSO)        # светлая поперечная полоса
		b.box(Vector3(0, 0.2, 0.17), Vector3(0.28, 0.3, 0.1), c[1], k, B.TORSO)
	else:
		for s: float in [-1.0, 1.0]: b.box(Vector3(s * 0.11, 0.25, 0), Vector3(0.065, 0.42, 0.298), c[2], k, B.TORSO)   # две вертикальные
		b.box(Vector3(0, 0.27, 0.18), Vector3(0.2, 0.2, 0.1), c[2], k, B.TORSO)
	# голова со срезанным углом визора
	b.box(Vector3(0, 0.15, 0.0), Vector3(0.28, 0.27, 0.28), SKIN, k, B.HEAD)
	b.box(Vector3(0, 0.235, 0.01), Vector3(0.32, 0.16, 0.31), c[0], k, B.HEAD)
	b.box(Vector3(0, 0.32, 0.02), Vector3(0.26, 0.04, 0.24), c[1], k, B.HEAD)
	b.box(Vector3(0, 0.16, -0.148), Vector3(0.29, 0.075, 0.03), VISOR, "metal", B.HEAD)
	b.box(Vector3(-0.03, 0.205, -0.148), Vector3(0.22, 0.03, 0.03), VISOR, "metal", B.HEAD)
	b.box(Vector3(-0.06, 0.175, -0.165), Vector3(0.09, 0.018, 0.006), Color("9cd0b7"), "metal", B.HEAD)
	b.box(Vector3(0, 0.04, -0.12), Vector3(0.18, 0.06, 0.06), c[1], k, B.HEAD)
	for s: float in [-1.0, 1.0]:
		var ua := B.UARM_L if s < 0 else B.UARM_R
		var fa := B.FARM_L if s < 0 else B.FARM_R
		var th := B.THIGH_L if s < 0 else B.THIGH_R
		var sh := B.SHIN_L if s < 0 else B.SHIN_R
		b.box(Vector3(0, -UARM * 0.5, 0), Vector3(0.14, UARM + 0.06, 0.15), c[0], k, ua)
		if team == 0: b.box(Vector3(s * 0.01, 0.0, 0), Vector3(0.18, 0.1, 0.19), c[2], k, ua)          # плоский наплечник
		else:
			b.box(Vector3(s * 0.02, 0.02, 0), Vector3(0.17, 0.08, 0.17), c[2], k, ua)                     # ступенчатый
			b.box(Vector3(s * 0.045, -0.05, 0), Vector3(0.13, 0.08, 0.2), c[1], k, ua)
		b.box(Vector3(0, -FARM * 0.42, 0), Vector3(0.12, FARM * 0.9, 0.13), c[1], k, fa)
		b.box(Vector3(0, -FARM, 0), Vector3(0.11, 0.11, 0.12), Color("3d4a50"), k, fa)
		b.box(Vector3(0, -THIGH * 0.5, 0), Vector3(0.165, THIGH + 0.04, 0.18), c[3], k, th)
		b.box(Vector3(0, 0.0, -0.01), Vector3(0.15, 0.1, 0.17), c[1], k, sh)
		b.box(Vector3(0, -SHIN * 0.5, 0), Vector3(0.14, SHIN, 0.15), c[3], k, sh)
		b.box(Vector3(0, -SHIN + 0.03, -0.035), Vector3(0.155, 0.11, 0.26), Color("2a2622"), "rubber", sh)
		if detailed:
			b.box(Vector3(0, -FARM * 0.7, 0), Vector3(0.13, 0.03, 0.14), Color("60d0c2"), k, fa)
			b.box(Vector3(s * 0.085, -THIGH * 0.55, 0), Vector3(0.02, 0.16, 0.13), c[1], k, th)
			b.box(Vector3(0, -0.11, -0.085), Vector3(0.1, 0.012, 0.012), c[2], k, sh)
	if detailed:   # швы, нашивка из трёх ступеней, застёжки
		b.box(Vector3(0, 0.3, -0.152), Vector3(0.012, 0.3, 0.008), c[1], k, B.TORSO)
		for i in 3: b.box(Vector3(0.1 + i * 0.03, 0.382 + i * 0.009, -0.153), Vector3(0.022, 0.024 + i * 0.018, 0.012), Color("f4b551") if i == 2 else Color("60d0c2"), "metal", B.TORSO)
		for i in 3: b.box(Vector3(0.016, 0.2 + i * 0.05, -0.15), Vector3(0.022, 0.016, 0.012), Color("c07a4d"), "metal", B.TORSO)
		b.box(Vector3(-0.13, 0.17, -0.14), Vector3(0.11, 0.1, 0.03), c[0], k, B.TORSO)
		b.box(Vector3(-0.13, 0.215, -0.15), Vector3(0.12, 0.025, 0.025), c[1], k, B.TORSO)
	_meshes[key] = b.commit()
	return _meshes[key]

func set_gun(id: String) -> void:
	gun_id = id
	if id == "":
		gun.mesh = null
		return
	gun.mesh = WeaponModels.parts(id, false).whole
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
func _limb(a: int, b: int, root: Vector3, goal: Vector3, la: float, lb: float, pole: Vector3) -> void:
	var v := goal - root
	var d := clampf(v.length(), 0.05, la + lb - 0.002)
	var dir := v.normalized()
	var x := (la * la - lb * lb + d * d) / (2.0 * d)
	var h := sqrt(maxf(la * la - x * x, 0.0))
	var side := (pole - dir * pole.dot(dir)).normalized()
	var knee := root + dir * x + side * h
	_bone(a, root, _aim(knee - root, pole))
	_bone(b, knee, _aim(root + dir * d - knee, pole))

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
		_limb(B.THIGH_L if s == 0 else B.THIGH_R, B.SHIN_L if s == 0 else B.SHIN_R, Vector3(sx, hip, 0), foot, THIGH, SHIN, Vector3(sx * 0.6, 0.1, -1))
	_bone(B.PELVIS, Vector3(0, hip, 0), Basis(Vector3.UP, diff * 0.3) * Basis(Vector3.BACK, sin(phase * TAU) * 0.05 * move))
	var up := Basis(Vector3.UP, diff)
	var lean := -(0.1 * run + 0.22 * crouch) + pitch * 0.28 - _kick * -0.03
	var tb := up * Basis(Vector3.RIGHT, lean)
	var tp := Vector3(0, hip + 0.1, 0)
	_bone(B.TORSO, tp, tb)
	var neck := tp + tb * Vector3(0, 0.47 + breathe, 0)
	var head := up * Basis(Vector3.RIGHT, pitch * 0.85)
	if menu_pose and gesture_kind == 1: head = up * Basis(Vector3.UP, sin(gesture * PI) * 0.55) * Basis(Vector3.RIGHT, -0.04)
	_bone(B.HEAD, neck, head)
	var sl := tp + tb * Vector3(-0.29, 0.37 + breathe, 0)
	var sr := tp + tb * Vector3(0.29, 0.37 + breathe, 0)
	if menu_pose or gun_id == "":
		_relaxed(sl, sr, tb)
		return
	# оружие держится у плеча и следует взгляду, кисти — точкам хвата
	var gb := up * Basis(Vector3.RIGHT, pitch + _kick * 0.05 - _air * 0.12)
	var short := gun_id == "shtrih"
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
	var l := sl + tb * Vector3(-0.07, -0.5, -0.06)
	var r := sr + tb * Vector3(0.07, -0.5, -0.06)
	if gesture_kind == 0 and gesture > 0.0:      # поправляет перчатку
		var k := smoothstep(0.0, 0.25, gesture) * (1.0 - smoothstep(0.75, 1.0, gesture))
		var tug := sin(gesture * TAU * 3.0) * 0.02 * k
		l = l.lerp(sl + tb * Vector3(0.22, -0.26, -0.33), k)
		r = r.lerp(sr + tb * Vector3(-0.2 + tug, -0.22, -0.36), k)
	_limb(B.UARM_L, B.FARM_L, sl, l, UARM, FARM, tb * Vector3(-0.5, -0.3, 0.9))
	_limb(B.UARM_R, B.FARM_R, sr, r, UARM, FARM, tb * Vector3(0.5, -0.3, 0.9))
