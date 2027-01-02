class_name Grenades extends Node3D
## Метательное: полёт с отскоками, дым из кубиков, вспышка, осколки, огонь. Своим не вредит, бросившему — вредит.
signal flashed(f: Fighter, time: float)
const SPEED := 17.5
const GRAVITY := 13.0
const LIFT := 6.0                  ## бросок чуть выше прицела, градусы
const BOUNCE := 0.42
const SMOKE_R := 3.0
const SMOKE_TIME := 15.0
const FIRE_R := 2.6
const FIRE_TIME := 7.0
const FIRE_DPS := 40.0
const FRAG_R := 8.5
const FRAG_DAMAGE := 76.0
const TINT := {"smoke": Color("8fa3ad"), "flash": Color("f1ead8"), "frag": Color("66773f"), "fire": Color("d1562f")}
var arena: Arena
var live: Array[Dictionary] = []
var smokes: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var _path := MultiMeshInstance3D.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_path.multimesh = _cubes(40, Mats.flat(Color("f4f1e6")), false)
	_path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_path.custom_aabb = AABB(Vector3(-100, -20, -100), Vector3(300, 60, 300))
	add_child(_path)

static func _cubes(n: int, mat: Material, colors: bool) -> MultiMesh:
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	b.material = mat
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = colors
	m.mesh = b
	m.instance_count = n
	m.visible_instance_count = 0
	return m

static func launch(f: Fighter, aim: Vector2) -> Array[Vector3]:
	return [f.eye(), Ballistics.direction(aim, Vector2(0, LIFT)) * SPEED + f.velocity * 0.5]

## Один шаг полёта: одна и та же функция для броска, подсказки дуги и расчёта ботов. Возвращает нормаль удара.
func _fly(s: Dictionary, dt: float) -> Vector3:
	s.v.y -= GRAVITY * dt
	var to: Vector3 = s.p + s.v * dt
	var h := Ballistics.ray(get_world_3d().direct_space_state, s.p, to + (s.v as Vector3).normalized() * 0.07, Ballistics.MASK_WORLD)
	if h.is_empty():
		s.p = to
		return Vector3.ZERO
	s.p = h.position + h.normal * 0.07
	s.v = (s.v as Vector3).bounce(h.normal) * BOUNCE
	return h.normal

static func _rest(s: Dictionary, n: Vector3) -> bool: return n.y > 0.7 and (s.v as Vector3).length() < 1.2

func predict(f: Fighter, aim: Vector2, kind: String) -> PackedVector3Array:
	var l := launch(f, aim)
	var s := {"p": l[0], "v": l[1]}
	var r := PackedVector3Array([s.p])
	var limit := 1.6 if kind in ["flash", "frag"] else 3.0
	for i in int(limit * 60.0):
		var n := _fly(s, 1.0 / 60.0)
		r.append(s.p)
		if kind == "fire" and n.y > 0.7 or _rest(s, n): break
	return r

func show_path(pts: PackedVector3Array) -> void:
	var m := _path.multimesh
	var n := mini(40, pts.size() / 3)
	for i in n:
		var p := pts[mini(pts.size() - 1, (i + 2) * (pts.size() - 1) / (n + 1))]
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.2 if i == n - 1 else 0.055)), p))
	m.visible_instance_count = n

func hide_path() -> void: _path.multimesh.visible_instance_count = 0

func throw(f: Fighter, kind: String, aim: Vector2) -> void:
	var l := launch(f, aim)
	var b := BoxBuilder.new()
	b.box(Vector3.ZERO, Vector3(0.11, 0.17, 0.11), TINT[kind])
	b.box(Vector3(0, 0.05, 0), Vector3(0.125, 0.035, 0.125), Color("2c333b"))
	b.box(Vector3(0, 0.11, 0), Vector3(0.05, 0.06, 0.05), Color("a7adb0"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit()
	add_child(mi)
	mi.global_position = l[0]
	live.append({"p": l[0], "v": l[1], "kind": kind, "by": f, "t": 0.0, "node": mi})
	Sfx.play_at("throw", l[0], 0.0, 1.0, 20.0)

func clear() -> void:
	for a: Array in [live, smokes, fires]:
		for s: Dictionary in a: (s.node as Node).queue_free()
		a.clear()
	hide_path()

func _physics_process(dt: float) -> void:
	for s in live.duplicate():
		s.t += dt
		var was: float = (s.v as Vector3).length()
		var n := _fly(s, dt)
		(s.node as Node3D).global_position = s.p
		if was > 1.0: (s.node as Node3D).rotation += Vector3(7, 4, 0) * dt
		if n != Vector3.ZERO and was > 2.5: Sfx.play_at("bounce", s.p, -4.0, randf_range(0.9, 1.1), 22.0)
		var boom: bool = s.t >= 1.6 if s.kind in ["flash", "frag"] else (s.t >= 3.0 or _rest(s, n) or s.kind == "fire" and n.y > 0.7)
		if boom:
			live.erase(s)
			(s.node as Node).queue_free()
			call("_" + s.kind, s.p, s.by)
	for s in smokes.duplicate():
		s.t += dt
		var k := minf(s.t / 0.7, 1.0) * clampf((SMOKE_TIME - s.t) / 1.2, 0.0, 1.0)
		if k != s.k:
			s.k = k
			_grow(s)
		if s.t > SMOKE_TIME:
			smokes.erase(s)
			(s.node as Node).queue_free()
	for s in fires.duplicate():
		s.t += dt
		s.tick += dt
		if s.t > FIRE_TIME or smoked(s.p):
			fires.erase(s)
			(s.node as Node).queue_free()
			continue
		_burn(s)
		if s.tick >= 0.2:
			s.tick -= 0.2
			for f in arena.fighters:
				if f.alive and _hurts(s.by, f) and in_fire(s, f.global_position) and _sees(s.p + Vector3.UP * 0.4, f.global_position + Vector3.UP * 0.4): f.take_damage(int(FIRE_DPS * 0.2), s.by, "fire", "legs")

func _hurts(by: Fighter, f: Fighter) -> bool: return f == by or f.team != by.team
func _sees(a: Vector3, b: Vector3) -> bool: return Ballistics.ray(get_world_3d().direct_space_state, a, b, Ballistics.MASK_WORLD).is_empty()

# ---------- осколочная и вспышка ----------
func _frag(p: Vector3, by: Fighter) -> void:
	Sfx.play_at("boom", p, 8.0, randf_range(0.95, 1.05), 90.0)
	arena.noise.emit(p, by.team, 40.0)
	for i in 26:
		var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.1, 1.2), _rng.randf_range(-1, 1)).normalized()
		arena.fx.chip(p + v * 0.2, v * _rng.randf_range(4, 9), _rng.randf_range(0.08, 0.3), _rng.randf_range(0.25, 0.6), [Color("ffd27a"), Color("f0803a"), Color("4a4f55"), Color("8b8f92")][i % 4])
	for f in arena.fighters:
		if not f.alive or not _hurts(by, f): continue
		var c := f.global_position + Vector3.UP * 0.9
		var d := p.distance_to(c)
		if d > FRAG_R or not (_sees(p + Vector3.UP * 0.15, c) or _sees(p + Vector3.UP * 0.15, f.eye())): continue
		f.take_damage(maxi(1, int(FRAG_DAMAGE * exp(-pow(d / 4.4, 2.0)))), by, "frag", "body")

func _flash(p: Vector3, by: Fighter) -> void:
	Sfx.play_at("bang", p, 6.0, 1.0, 80.0)
	arena.noise.emit(p, by.team, 30.0)
	for i in 12: arena.fx.chip(p, Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 1), _rng.randf_range(-1, 1)) * 7.0, 0.1, 0.2, Color("fffbe8"))
	for f in arena.fighters:
		if not f.alive or not _hurts(by, f): continue
		var t := blind_time(f, p)
		if t > 0.1: flashed.emit(f, t)

## На сколько секунд ослепит: близость, направление взгляда, преграды и дым.
func blind_time(f: Fighter, p: Vector3) -> float:
	var v := p - f.eye()
	var d := v.length()
	if d > 28.0 or not _sees(f.eye(), p) or blocks(f.eye(), p): return 0.0
	var c := v.normalized().dot(Ballistics.direction(f.aim(), Vector2.ZERO))
	return 3.4 * clampf(1.15 - d / 30.0, 0.0, 1.0) * (1.0 if c > 0.5 else (0.5 if c > -0.1 else 0.15))

# ---------- дым ----------
func _smoke(p: Vector3, by: Fighter) -> void:
	Sfx.play_at("hiss", p, 2.0, 1.0, 40.0)
	arena.noise.emit(p, by.team, 12.0)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := p + Vector3.UP * 1.1
	if not _sees(p, c): c = p
	var cells: Array[Transform3D] = []
	for x in range(-4, 5): for y in range(-2, 5): for z in range(-4, 5):
		var o := Vector3(x, y, z) * 0.75
		if (o * Vector3(1, 1.1, 1)).length() > SMOKE_R or c.y + o.y < p.y - 0.2 or not _sees(c, c + o): continue      # дым не проходит сквозь стены
		cells.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.76, 0.98)), o + Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.1, 0.1))))
	var m := _cubes(cells.size(), mat, true)
	for i in cells.size(): m.set_instance_color(i, Color("aab4ba").lerp(Color("d6dbdd"), _rng.randf()))
	m.visible_instance_count = -1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(-Vector3.ONE * 4, Vector3.ONE * 8)
	add_child(mi)
	mi.global_position = c
	var s := {"p": c, "t": 0.0, "k": 0.01, "node": mi, "cells": cells}
	_grow(s)
	smokes.append(s)

func _grow(s: Dictionary) -> void:
	var m: MultiMesh = (s.node as MultiMeshInstance3D).multimesh
	for i in s.cells.size():
		var t: Transform3D = s.cells[i]
		m.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * maxf(s.k, 0.01)), t.origin * s.k))

func _dense(s: Dictionary) -> bool: return s.t > 0.5 and s.t < SMOKE_TIME - 0.6
func smoked(p: Vector3) -> bool: return smokes.any(func(s: Dictionary) -> bool: return _dense(s) and p.distance_to(s.p) < SMOKE_R)

## Луч закрыт, если идёт внутри облака дольше метра.
func blocks(a: Vector3, b: Vector3) -> bool:
	var l := a.distance_to(b)
	if l < 0.01: return false
	var d := (b - a) / l
	for s in smokes:
		if not _dense(s): continue
		var m := (s.p as Vector3 - a).dot(d)
		var q := SMOKE_R * SMOKE_R - (a + d * m).distance_squared_to(s.p)
		if q <= 0.0: continue
		q = sqrt(q)
		if minf(l, m + q) - maxf(0.0, m - q) > 1.0: return true
	return false

# ---------- огонь ----------
func _fire(p: Vector3, by: Fighter) -> void:
	var h := Ballistics.ray(get_world_3d().direct_space_state, p, p + Vector3.DOWN * 4.0, Ballistics.MASK_WORLD)
	if h: p = h.position + Vector3.UP * 0.03
	Sfx.play_at("ignite", p, 4.0, 1.0, 50.0)
	arena.noise.emit(p, by.team, 20.0)
	if smoked(p): return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var spots: Array[Vector3] = []
	for i in 90:
		var o := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * FIRE_R * sqrt(_rng.randf())
		o = Vector3(snappedf(o.x, 0.22), 0, snappedf(o.z, 0.22))
		if not o in spots and _sees(p + Vector3.UP * 0.3, p + o + Vector3.UP * 0.3) and not _sees(p + o + Vector3.UP * 0.3, p + o - Vector3.UP * 0.5): spots.append(o)
	var m := _cubes(spots.size(), mat, true)
	m.visible_instance_count = -1
	for i in spots.size(): m.set_instance_color(i, [Color("ffd35a"), Color("ff9a36"), Color("ee5a26")][i % 3])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 3, 6))
	add_child(mi)
	mi.global_position = p
	var s := {"p": p, "t": 0.0, "tick": 0.0, "by": by, "node": mi, "spots": spots}
	_burn(s)
	fires.append(s)

func _burn(s: Dictionary) -> void:
	var m: MultiMesh = (s.node as MultiMeshInstance3D).multimesh
	var k := minf(s.t * 4.0 + 0.1, 1.0) * clampf((FIRE_TIME - s.t) * 2.0, 0.05, 1.0)
	for i in s.spots.size():
		var h: float = (0.35 + 0.3 * sin(s.t * 9.0 + i * 1.7) + 0.12 * (i % 3)) * k + 0.05
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.2, h, 0.2)), s.spots[i] + Vector3.UP * h * 0.5))

func in_fire(s: Dictionary, p: Vector3) -> bool:
	return Vector2(p.x - s.p.x, p.z - s.p.z).length() < FIRE_R and absf(p.y - s.p.y) < 1.2

## Куда бежать из огня; ноль, если под ногами чисто.
func escape(p: Vector3) -> Vector3:
	for s in fires:
		if in_fire(s, p): return (Vector3(p.x - s.p.x, 0, p.z - s.p.z) + Vector3(0.01, 0, 0)).normalized()
	return Vector3.ZERO

## Наведение для броска в точку по пологой дуге. Пусто, если туда не долетает.
func solve(f: Fighter, to: Vector3, kind: String) -> Array:
	var v := to - f.eye()
	var x := Vector2(v.x, v.z).length()
	var q := pow(SPEED, 4.0) - GRAVITY * (GRAVITY * x * x + 2.0 * v.y * SPEED * SPEED)
	if x < 1.0 or q < 0.0: return []
	for high: float in [-1.0, 1.0]:
		var aim := Vector2(atan2(-v.x, -v.z), atan((SPEED * SPEED + high * sqrt(q)) / (GRAVITY * x)) - deg_to_rad(LIFT))
		if aim.y > 1.3: continue
		var pts := predict(f, aim, kind)
		if pts[pts.size() - 1].distance_to(to) < 4.0: return [aim]
	return []
