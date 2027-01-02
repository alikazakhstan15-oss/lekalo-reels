class_name CrosshairView extends Control
## Прицел по физической пиксельной сетке; размеры заданы для высоты 1080. Не влияет на механику.
var profile: Dictionary = {}       ## пусто — активный профиль
var fighter: Fighter
var camera: Camera3D
var sample_gap := 0.0
var _sig := ""
var _k := 1.0
var _u := 1.0
var _spread := 0.0
var _off := Vector2.ZERO

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	process_priority = 10            # после камеры

func current() -> Dictionary: return profile if not profile.is_empty() else Settings.crosshair()

func _process(_dt: float) -> void:
	var c := current()
	_spread = 0.0
	_off = Vector2.ZERO
	_k = get_viewport().get_final_transform().get_scale().y * get_global_transform().get_scale().y
	_u = get_viewport_rect().size.y * _k / 1080.0
	if fighter and camera and fighter.alive and fighter.weapon():
		var w := fighter.weapon()
		var h := size.y * _k * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
		if c.style in [0, 1, 2, 7]: _spread = tan(deg_to_rad(fighter.current_spread())) * h
		elif c.style == 5: _spread = w.penalty * h
		if c.recoil:
			var r := w.prev_punch.lerp(w.punch, Engine.get_physics_interpolation_fraction()) * WeaponSim.RECOIL_SCALE
			_off = (camera.unproject_position(camera.global_position + Ballistics.direction(fighter.aim(), r) * 50.0) - get_viewport_rect().size * 0.5) * _k
		visible = not (fighter.scope_t > 0.5) and w.data.scope_fov <= 0.0      # у снайперской винтовки прицела без оптики нет
	elif fighter: visible = false
	elif c.style in [0, 1, 2, 5, 7]: _spread = sample_gap * _u
	_spread = roundf(minf(_spread, c.limit * _u))
	_off = _off.round()
	var s := "%s|%d|%s|%s|%.2f" % [CrosshairData.encode(c), _spread, _off, size, _k]
	if s != _sig:
		_sig = s
		queue_redraw()

func _bar(r: Rect2, col: Color, c: Dictionary) -> void:
	if r.size.x <= 0 or r.size.y <= 0: return
	if c.outline:
		var oc := Color(c.ocolor as String)
		oc.a = c.oalpha / 255.0 * col.a
		draw_rect(r.grow(1) if c.outline == 1 else Rect2(r.position, r.size + Vector2.ONE), oc)
	draw_rect(r, col)

func _ring(o: Vector2, r: float, t: float, a: float, b: float, col: Color, c: Dictionary) -> void:
	var n := 48 if b - a > 5.0 else 14
	if c.outline:
		var oc := Color(c.ocolor as String)
		oc.a = c.oalpha / 255.0 * col.a
		draw_arc(o, r, a, b, n, oc, t + 2)
	draw_arc(o, r, a, b, n, col, t)

func _cross(o: Vector2, gap: float, l: float, t: float, col: Color, c: Dictionary) -> void:
	var h := floorf(t * 0.5)
	_bar(Rect2(o.x + gap, o.y - h, l, t), col, c)
	_bar(Rect2(o.x - gap - l + 1, o.y - h, l, t), col, c)
	_bar(Rect2(o.x - h, o.y + gap, t, l), col, c)
	if not c.t: _bar(Rect2(o.x - h, o.y - gap - l + 1, t, l), col, c)

func _draw() -> void:
	var c := current()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _k)
	var o := (size * _k * 0.5).round() + _off
	var gap := roundf(c.gap * _u) + _spread
	var t := maxf(1.0, roundf(c.thick * _u))
	var l := roundf(c.len * _u)
	var col := Color(c.color as String)
	col.a = c.alpha / 255.0
	match int(c.style):
		0, 4, 5: _cross(o, gap, l, t, col, c)
		2:
			var d := roundf(c.split * _u)
			if _spread <= d: _cross(o, gap, l, t, col, c)
			else:
				var ro: float = c.ratio / 100.0
				var ci := col
				ci.a *= c.inner / 100.0
				var co := col
				co.a *= c.outer / 100.0
				_cross(o, roundf(c.gap * _u) + d, roundf(l * (1.0 - ro)), t, ci, c)
				_cross(o, gap, roundf(l * ro), t, co, c)
		1, 3: _ring(o, maxf(2, gap + l), t, 0, TAU, col, c)
		7, 9:
			var w: float = PI * 0.5 * clampf(c.ratio / 100.0, 0.08, 1.0)
			for i in 4:
				_ring(o, maxf(2, gap + l), t, PI / 4 + i * PI / 2 - w / 2, PI / 4 + i * PI / 2 + w / 2, col, c)
		8:
			var r := maxf(2, gap + l)
			for a: Rect2 in [Rect2(-r, -r, r * 2, t), Rect2(-r, r - t, r * 2, t), Rect2(-r, -r + t, t, r * 2 - t * 2), Rect2(r - t, -r + t, t, r * 2 - t * 2)]: _bar(Rect2(a.position + o, a.size), col, c)
	if c.dot or c.style == 6: _bar(Rect2(o.x - floorf(t * 0.5), o.y - floorf(t * 0.5), t, t), col, c)
