class_name Fx extends Node3D
## Повторно используемые эффекты: следы, осколки, трассеры. Три вызова отрисовки.
const MARKS := 96
const CHIPS := 72
const TRACERS := 14
const CHIP_COL := {"stone": [Color("f4f1e6"), Color("d8ccb0")], "metal": [Color("ffe9a8"), Color("f4b551")], "wood": [Color("d9a463"), Color("a97549")]}
var _marks := _mm(MARKS)
var _chips := _mm(CHIPS)
var _tr := _mm(TRACERS)
var _mi := 0
var _ci := 0
var _ti := 0
var _cd: Array[Dictionary] = []
var _td: Array[float] = []
var _rng := RandomNumberGenerator.new()

func _mm(n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.instance_count = 0
	m.set_meta("n", n)
	return m

func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/mark.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	q.material = m
	_setup(_marks, q)
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	var c := StandardMaterial3D.new()
	c.vertex_color_use_as_albedo = true
	c.vertex_color_is_srgb = true
	c.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	b.material = c
	_setup(_chips, b)
	var t := BoxMesh.new()
	t.size = Vector3(0.018, 0.018, 1.0)
	t.material = Mats.flat(Color("ffe2a0"))
	_setup(_tr, t)
	for i in CHIPS: _cd.append({"life": 0.0})
	for i in TRACERS: _td.append(0.0)

func _setup(m: MultiMesh, mesh: Mesh) -> void:
	m.mesh = mesh
	m.instance_count = m.get_meta("n")
	for i in m.instance_count:
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
		m.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-100, -20, -100), Vector3(300, 60, 300))
	add_child(mi)

func clear_marks() -> void:
	for i in MARKS: _marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))

func impact(pos: Vector3, normal: Vector3, surface: String) -> void:
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD
	_marks.set_instance_transform(_mi, Transform3D(Basis.looking_at(-normal, up), pos + normal * (0.006 + 0.0002 * (_mi % 10))))
	_mi = (_mi + 1) % MARKS
	var q := Settings.idx("particles")
	var n: int = {"stone": 2, "metal": 1, "wood": 2}[surface] + q
	for i in n:
		var v := (normal * _rng.randf_range(1.6, 3.2) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.4), _rng.randf_range(-1, 1)))
		chip(pos + normal * 0.03, v, _rng.randf_range(0.025, 0.05), 0.12 if surface == "metal" else 0.4, CHIP_COL[surface][i % 2])

func chip(pos: Vector3, vel: Vector3, size: float, life: float, color: Color) -> void:
	_cd[_ci] = {"p": pos, "v": vel, "s": size, "life": life, "max": life, "r": _rng.randf() * TAU}
	_chips.set_instance_color(_ci, color)
	_ci = (_ci + 1) % CHIPS

func fragments(pos: Vector3, colors: Array, dir: Vector3) -> void:
	for i in 14:
		var p := pos + Vector3(_rng.randf_range(-0.25, 0.25), 0.2 + i * 0.11, _rng.randf_range(-0.2, 0.2))
		chip(p, dir * 1.5 + Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(1.0, 3.5), _rng.randf_range(-1.6, 1.6)), _rng.randf_range(0.12, 0.24), _rng.randf_range(0.5, 0.8), colors[i % colors.size()])

func tracer(from: Vector3, to: Vector3) -> void:
	var v := to - from
	var l := v.length()
	if l < 1.2: return
	var d := v / l
	var seg := minf(l * 0.5, 7.0)
	var c := from + d * (minf(l * 0.35, 5.0) + seg * 0.5)
	var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	_tr.set_instance_transform(_ti, Transform3D(b.scaled_local(Vector3(1, 1, seg)), c))
	_td[_ti] = 0.045
	_ti = (_ti + 1) % TRACERS

func _process(dt: float) -> void:
	for i in TRACERS:
		if _td[i] > 0.0:
			_td[i] -= dt
			if _td[i] <= 0.0: _tr.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	for i in CHIPS:
		var c := _cd[i]
		if c.life <= 0.0: continue
		c.life -= dt
		c.v.y -= 11.0 * dt
		c.p += c.v * dt
		c.r += dt * 7.0
		var s: float = maxf(c.s * clampf(c.life / c.max * 2.5, 0.0, 1.0), 0.0001)
		_chips.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(c.r, c.r * 0.7, 0)) * Basis.from_scale(Vector3.ONE * s), c.p))
