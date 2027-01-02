class_name MenuScene extends Node3D
## Живая сцена главного меню: три бойца у стены контейнера. Каждого можно крутить пальцем,
## касание вызывает жест. В «Арсенале» камера уезжает к стойке с оружием.
const FOV := 28.0
const PLACES := [   ## облик, место, разворот к камере, поза
	[1, Vector3(-0.015, 0, 0), 0.14, "ready"],
	[0, Vector3(-0.45, 0.10, -1.0), 0.34, "calm"],
	[2, Vector3(0.79, 0.11, -0.95), -0.46, "crossed"]]
const HOME := Vector3(0, 1.22, 2.16)
const KEY := Vector3(-9.0, 1.3, 0.2)
var cam := Camera3D.new()
var heroes: Array[CharacterModel] = []
var stand := Node3D.new()
var _yaw: Array[float] = []         ## поворот пальцем
var _vel_h: Array[float] = []       ## инерция
var _rest: Array[float] = []        ## сколько секунд не трогали
var _next_g: Array[float] = []
var _held := -1
var _moved := 0.0
var _look := Vector2.ZERO
var _look_t := 0.0
var _parts: Array[MeshInstance3D] = []
var _weapon := "rif"
var _tw: Tween
var _spin := Vector2(PI, 0.15)
var _vel := Vector2(0.25, 0)
var _insp := -1.0
var _arsenal := 0.0
var _left := Node3D.new()

func _ready() -> void:
	_build_wall()
	_build_light()
	for i in PLACES.size():
		var a := CharacterModel.new(PLACES[i][0], true)
		a.menu_pose = true
		a.pose = PLACES[i][3]
		a.position = PLACES[i][1]
		add_child(a)
		heroes.append(a)
		_yaw.append(0.0)
		_vel_h.append(0.0)
		_rest.append(9.0)
		_next_g.append(3.0 + i * 2.6)
	add_child(_left)
	_left.position = KEY
	_left.add_child(stand)
	for i in 3:
		var m := MeshInstance3D.new()
		stand.add_child(m)
		_parts.append(m)
	cam.fov = FOV
	cam.position = HOME
	cam.rotation_degrees.x = 1.6
	cam.near = 0.1
	cam.far = 40
	add_child(cam)
	cam.make_current()
	show_weapon("rif")
	Sfx.ambient(true)

## Гофрированная стена, нижняя балка, рама и косынка справа — настоящая геометрия.
func _build_wall() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.0, 0.0], [0.05, 0.06], [0.13, 0.06], [0.18, 0.0], [0.24, 0.0]]
	for i in 92:
		var x0 := -15.0 + i * 0.24
		for k in 4:
			var a := Vector3(x0 + prof[k][0], -0.4, prof[k][1])
			var b := Vector3(x0 + prof[k + 1][0], -0.4, prof[k + 1][1])
			var up := Vector3(0, 4.4, 0)
			var n := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized()
			for q: Array in [[a, 4.4], [a + up, 0.0], [b + up, 0.0], [a, 4.4], [b + up, 0.0], [b, 4.4]]:
				st.set_normal(n)
				st.set_uv(Vector2((q[0] as Vector3).x + (q[0] as Vector3).z, q[1]) * 0.5)
				st.set_color(Color.WHITE)
				st.add_vertex(q[0])
	var w := MeshInstance3D.new()
	w.mesh = st.commit()
	w.material_override = _mat("wall_dark", Vector3.ONE)
	w.position.z = -2.15
	add_child(w)
	_box(Vector3(-4, -0.05, 0), Vector3(24, 0.1, 6), "concrete")
	_box(Vector3(1.66, 1.5, -2.0), Vector3(0.14, 4.0, 0.2), "metal_dark")
	_box(Vector3(2.35, 2.12, -2.0), Vector3(1.9, 0.12, 0.16), "metal_dark", -0.62)
	_box(Vector3(-4, 3.0, -2.0), Vector3(24, 0.16, 0.2), "metal_dark")
	_box(Vector3(-5.2, 1.5, -2.0), Vector3(0.16, 4.0, 0.22), "metal_dark")
	_box(KEY + Vector3(2.1, -1.0, -1.3), Vector3(0.8, 0.8, 0.8), "crate")
	_box(KEY + Vector3(2.9, -0.95, -1.5), Vector3(0.7, 0.7, 0.7), "crate")
	_box(KEY + Vector3(2.3, -0.28, -1.35), Vector3(0.6, 0.6, 0.6), "crate")

func _box(c: Vector3, d: Vector3, tex: String, roll := 0.0) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = d
	m.mesh = b
	m.position = c
	m.rotation.z = roll
	m.material_override = _mat(tex, Vector3(3, 2, 1) if tex == "crate" else d)
	add_child(m)

func _mat(tex: String, d: Vector3) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_texture = load("res://assets/textures/%s.png" % tex)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	s.roughness = 1.0
	if tex == "crate": s.uv1_scale = d
	elif tex != "wall_dark":
		s.uv1_triplanar = true
		s.uv1_scale = Vector3.ONE * 0.5
	return s

func _build_light() -> void:
	var e := WorldEnvironment.new()
	var v := Environment.new()
	v.background_mode = Environment.BG_COLOR
	v.background_color = Color("06070b")
	v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	v.ambient_light_color = Color("949aa6")
	v.ambient_light_energy = 0.22
	e.environment = v
	e.add_to_group("env")
	add_child(e)
	Settings.apply_env(e)
	_spot(Vector3(-2.3, 3.3, 2.7), Vector3(0.1, 1.2, -0.3), Color("eef2ff"), 4.1, 30.0, true)      # основной, сверху слева
	_spot(Vector3(2.1, 2.3, -1.7), Vector3(0.1, 1.25, 0.1), Color("ffc078"), 9.0, 42.0, false)      # тёплая кромка справа сзади
	_spot(Vector3(2.9, 1.7, 0.7), Vector3(0.5, 1.2, -0.9), Color("ffb870"), 2.0, 34.0, false)
	_spot(Vector3(-1.5, 2.9, -0.5), Vector3(-0.62, 1.7, -2.2), Color("b9c6da"), 13.0, 34.0, false)  # холодное пятно на стене
	_spot(Vector3(2.8, 2.9, -0.6), Vector3(1.75, 1.2, -2.2), Color("d8bf9f"), 8.0, 38.0, false)
	_spot(KEY + Vector3(-1.6, 2.4, 2.4), KEY + Vector3(0, 0, -0.2), Color("eaf1ff"), 6.5, 30.0, true)
	_spot(KEY + Vector3(1.9, 1.0, -1.2), KEY, Color("ffc078"), 7.0, 40.0, false)
	_spot(KEY + Vector3(0.3, 2.2, -0.6), KEY + Vector3(0.1, 0.2, -2.3), Color("8fb0dc"), 3.2, 40.0, false)

func _spot(from: Vector3, to: Vector3, c: Color, power: float, angle: float, shadow: bool) -> void:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = power
	l.spot_range = 7.5
	l.spot_angle = angle
	l.spot_attenuation = 1.0
	l.spot_angle_attenuation = 1.3
	l.light_specular = 0.0
	l.shadow_enabled = shadow and Settings.idx("shadows") > 0
	l.shadow_blur = 3.5
	l.shadow_bias = 0.06
	l.shadow_normal_bias = 1.6
	add_child(l)
	l.look_at_from_position(from, to)

# ---------- бойцы ----------
func hero_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_held = pick(e.position)
			_moved = 0.0
			if _held >= 0: _vel_h[_held] = 0.0
		else:
			if _held >= 0 and _moved < 12.0: wave(_held)
			_held = -1
	elif e is InputEventMouseMotion:
		_look = Vector2(e.position.x / get_viewport().get_visible_rect().size.x - 0.63, e.position.y / get_viewport().get_visible_rect().size.y - 0.3)
		_look_t = 2.0
		if _held >= 0 and e.button_mask:
			_moved += absf(e.relative.x) + absf(e.relative.y)
			_yaw[_held] += e.relative.x * 0.011
			_vel_h[_held] = e.relative.x * 0.011 / maxf(get_process_delta_time(), 0.008)
			_rest[_held] = 0.0

## Боец под пальцем; передний закрывает задних.
func pick(p: Vector2) -> int:
	for i in heroes.size():
		var c: Vector3 = heroes[i].global_position
		var k := cam.unproject_position(c + Vector3(0, 1.66, 0))
		var half := absf(cam.unproject_position(c + Vector3(0.36, 1.66, 0)).x - k.x)
		var top := cam.unproject_position(c + Vector3(0, 1.85, 0)).y
		if absf(p.x - k.x) < (half if p.y > k.y + half * 0.7 else half * 0.55) and p.y > top: return i
	return -1

func wave(i: int) -> void:
	heroes[i].gesture = 0.001
	heroes[i].gesture_kind = (heroes[i].gesture_kind + 1) % 3
	_next_g[i] = randf_range(6.0, 11.0)

func turn_of(i: int) -> float: return _yaw[i]

func _heroes(dt: float) -> void:
	_look_t -= dt
	for i in heroes.size():
		var a := heroes[i]
		if i != _held:
			_yaw[i] += _vel_h[i] * dt
			_vel_h[i] = lerpf(_vel_h[i], 0.0, 1.0 - exp(-dt * 2.2))
			_rest[i] += dt
			if _rest[i] > 4.0:          # постоял — плавно вернулся лицом к камере
				_yaw[i] = wrapf(_yaw[i], -PI, PI)
				_yaw[i] = lerpf(_yaw[i], 0.0, 1.0 - exp(-dt * 1.6))
		_next_g[i] -= dt
		if _next_g[i] < 0.0: wave(i)
		if a.gesture > 0.0:
			a.gesture += dt / 2.8
			if a.gesture >= 1.0: a.gesture = 0.0
		var t := Vector2.ZERO
		if _look_t > 0.0 and absf(wrapf(_yaw[i], -PI, PI)) < 0.8: t = Vector2(clampf(_look.x * 1.1, -0.55, 0.55), clampf(-_look.y * 0.5, -0.25, 0.25))
		a.look = a.look.lerp(t, 1.0 - exp(-dt * 3.5))
		a.idle(dt, PI + PLACES[i][2] + _yaw[i])

# ---------- арсенал ----------
func show_weapon(id: String) -> void:
	_weapon = id
	var p := WeaponModels.parts(id)
	_parts[0].mesh = p.body
	_parts[1].mesh = p.bolt
	_parts[2].mesh = p.mag
	for m in _parts: m.material_override = Mats.model(id)
	paint(Settings.skin(id))
	_spin = Vector2(PI + 0.25, 0.12)
	_insp = -1.0
	var bb: AABB = (p.whole as ArrayMesh).get_aabb()
	var c := bb.get_center()
	for i in 3: _parts[i].position = -c + (WeaponModels.POINTS[id].mag if i == 2 else Vector3.ZERO)
	stand.set_meta("k", 0.72 / maxf(bb.size.z, bb.size.y * 1.7))

## Расцветка на модели; закрытую можно примерить.
func paint(key: String) -> void: for m in _parts: m.material_overlay = Skins.overlay(key)

func inspect() -> void: _insp = 0.0
func spin(r: Vector2) -> void:
	_vel = Vector2(r.x, r.y) * 0.5
	_spin += r * 0.008

func focus_arsenal(on: bool) -> void:
	if _tw: _tw.kill()
	var to := 1.0 if on else 0.0
	if Settings.flag("less_motion"):
		_arsenal = to
		return
	_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "_arsenal", to, 0.55)

func _process(dt: float) -> void:
	if _arsenal < 0.99: _heroes(dt)
	var size := get_viewport().get_visible_rect().size
	var asp := size.x / maxf(size.y, 1.0)
	# герой стоит на 0.62 ширины на любом экране, как на образце; оружие — правее характеристик
	var half := tan(deg_to_rad(FOV * 0.5))
	var home := HOME + Vector3(-0.24 * asp * half * HOME.z, 0, 0)
	var key := KEY + Vector3(-0.30 * asp * half * 1.9, -0.10, 1.9)
	cam.position = home.lerp(key, _arsenal)
	cam.rotation_degrees.x = lerpf(1.6, 0.0, _arsenal)
	_vel = _vel.lerp(Vector2(0.18, 0), 1.0 - exp(-dt * 3.0))
	_spin += _vel * dt
	_spin.y = clampf(_spin.y, -0.9, 0.9)
	var b := Basis(Vector3.RIGHT, _spin.y) * Basis(Vector3.UP, _spin.x + PI / 2)
	if _insp >= 0.0:
		_insp += dt / WeaponSim.INSPECT_TIME
		b = b * Basis(Vector3.BACK, sin(_insp * TAU) * 1.1)
		if _insp >= 1.0: _insp = -1.0
	stand.basis = b * Basis.from_scale(Vector3.ONE * float(stand.get_meta("k", 1.0)))
	_left.scale.x = -1.0 if Settings.idx("hand") == 1 else 1.0
