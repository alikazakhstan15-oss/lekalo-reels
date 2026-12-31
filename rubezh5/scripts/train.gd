class_name TrainWall extends Node3D
## Тренировочная площадка: стреляй по плитке на стене, чтобы взять оружие или сменить режим целей.
const AMB := Color(.80, .62, .30)
var m: Node3D
var kind := 0            # 0 стоят, 1 ходят, 2 стреляют
var count := 6
var tiles := []
var head_only := false
var shots := 0
var hits := 0
var heads := 0
var info: Label3D
var react: MeshInstance3D
var react_l: Label3D
var rs := 0              # 0 ждёт запуска, 1 красный, 2 зелёный
var rt := 0.0
var best := 9.0

func setup(match_: Node3D, x0: float, z: float) -> void:
	m = match_; position = Vector3(x0, 0, z)
	_panel(Vector3(18, 2.35, .03), Vector2(35.2, 4.5), Color(.10, .115, .14)); _label(Vector3(1.0, 4.95, .06), "ПОЛИГОН 01", 150, Color.WHITE, 0); _label(Vector3(9.2, 4.95, .06), "выстрели в плитку", 80, AMB, 0)
	var ids: Array = Weapons.ORDER + Weapons.KNIVES + ["he", "flash", "smoke", "fire"]
	for i in ids.size():
		var id: String = ids[i]; var p := Vector3(1.75 + (i % 7) * 2.62, 3.85 - (i / 7) * 1.42, .08); _tile(p, Vector2(2.5, 1.3), id, Weapons.D[id].name, _give.bind(id), Weapons.icon(id))
	_label(Vector3(20.4, 4.3, .06), "ЦЕЛИ", 90, AMB, 0)
	for i in 3: _tile(Vector3(21.5 + i * 2.45, 3.5, .08), Vector2(2.3, .95), "k%d" % i, ["СТОЯТ", "ХОДЯТ", "СТРЕЛЯЮТ"][i], func(): kind = i; _mark())
	_tile(Vector3(21.5, 2.4, .08), Vector2(2.3, .95), "minus", "МЕНЬШЕ", func(): count = maxi(0, count - 1); _mark()); _tile(Vector3(23.95, 2.4, .08), Vector2(2.3, .95), "plus", "БОЛЬШЕ", func(): count = mini(6, count + 1); _mark()); _tile(Vector3(26.4, 2.4, .08), Vector2(2.3, .95), "head", "В ГОЛОВУ", func(): head_only = not head_only; _mark())
	_tile(Vector3(26.4, 1.2, .08), Vector2(2.3, .95), "reset", "СБРОС", func(): shots = 0; hits = 0; heads = 0; _mark()); info = _label(Vector3(20.4, 1.2, .07), "", 74, Color.WHITE, 0)
	react = _panel(Vector3(31.6, 2.75, .06), Vector2(6.6, 3.0), Color(.16, .19, .24)); react_l = _label(Vector3(31.6, 2.75, .10), "РЕАКЦИЯ\nвыстрели сюда", 110, Color.WHITE, 1); _body(Vector3(31.6, 2.75, .06), Vector2(6.6, 3.0), _react)
	# разметка площадки
	for i in 8: _line(Vector3(1 + i * 4.8, .02, 6), Vector2(.14, 9), Color(.62, .62, .60))
	_line(Vector3(18, .02, 1.6), Vector2(36, .16), AMB); _line(Vector3(18, .02, 10.6), Vector2(36, .16), AMB); _line(Vector3(18, .02, 22), Vector2(36, .16), Color(.62, .62, .60)); _mark()

func _mat(c: Color) -> StandardMaterial3D: var q := StandardMaterial3D.new(); q.albedo_color = c; q.roughness = .7; q.emission_enabled = true; q.emission = c * .12; return q
func _panel(p: Vector3, sz: Vector2, c: Color) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(sz.x, sz.y, .05); b.material = _mat(c); q.mesh = b; q.position = p; add_child(q); return q
func _line(p: Vector3, sz: Vector2, c: Color) -> void:
	var q := MeshInstance3D.new(); var b := PlaneMesh.new(); b.size = sz; b.material = _mat(c); q.mesh = b; q.position = p; q.cast_shadow = 0; add_child(q)
func _label(p: Vector3, t: String, fs: int, c: Color, al := 1) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = UI.head; l.font_size = fs; l.pixel_size = .0036; l.modulate = c; l.outline_size = 0; l.position = p; l.horizontal_alignment = al; add_child(l)
	if al == 0: l.offset.x = 0
	return l
func _body(p: Vector3, sz: Vector2, cb: Callable) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var cs := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(sz.x, sz.y, .1); cs.shape = s; b.add_child(cs); b.position = p; b.set_meta("hit", cb); add_child(b)
func _tile(p: Vector3, sz: Vector2, key: String, t: String, cb: Callable, ic: Texture2D = null) -> void:
	var pn := _panel(p, sz, Color(.2, .235, .29)); _body(p, sz, cb); var l := _label(p + Vector3(0, -sz.y * .5 + .2 if ic else 0.0, .04), t, 56 if ic else 72, Color.WHITE)
	var sp: Sprite3D = null
	if ic: sp = Sprite3D.new(); sp.texture = ic; sp.pixel_size = 1.8 / ic.get_width(); sp.position = p + Vector3(0, .16, .04); add_child(sp)
	tiles.append({"k": key, "n": pn, "l": l, "s": sp})
func _give(id: String) -> void:
	var p: Actor = m.player
	if p == null: return
	Sfx.ui("pick", -6)
	if id in Weapons.KNIVES: p.slots[3] = {"id": id, "mag": 1, "res": 0, "skin": Game.skins.get(id, 0)}; p.select(3, true)
	elif Weapons.D[id].slot == 4: p.nades = [id]; p.select(4, true)
	else: p.give(id)
	_mark.call_deferred()
func _mark() -> void:
	var w: String = m.player.wid() if m.player else ""
	for q in tiles:
		var on: bool = q.k == w or q.k == "k%d" % kind or q.k == "head" and head_only; q.n.mesh.material = _mat(AMB if on else Color(.2, .235, .29)); q.l.modulate = Color(.08, .07, .04) if on else Color.WHITE
		if q.s: q.s.modulate = Color(.08, .07, .04) if on else Color.WHITE
	if info: info.text = "Целей: %d\nТочность: %d%%\nВ голову: %d%%" % [count, 100 * hits / maxi(1, shots), 100 * heads / maxi(1, hits)]
func shot() -> void: shots += 1; _mark()
func hit(hs: bool) -> void: hits += 1; heads += int(hs); _mark()

## Проверка реакции: красный экран, потом зелёный. Стреляй, как только сменится цвет
func _react() -> void:
	match rs:
		0: rs = 1; rt = randf_range(1.4, 4.0); _scr(Color(.72, .10, .08), "ЖДИ ЗЕЛЁНЫЙ")
		1: rs = 0; _scr(Color(.55, .36, .05), "РАНО\nвыстрели, чтобы повторить")
		2: rs = 0; best = minf(best, rt); _scr(Color(.10, .25, .42), "%d мс\nлучшее: %d мс" % [rt * 1000, best * 1000]); Sfx.ui("pick", -4)
func _scr(c: Color, t: String) -> void: react.mesh.material = _mat(c); react_l.text = t
func _process(dt: float) -> void:
	if rs == 1:
		rt -= dt
		if rt <= 0: rs = 2; rt = 0; _scr(Color(.08, .75, .22), "СТРЕЛЯЙ")
	elif rs == 2: rt += dt
	for a in m.actors:
		if a == m.me: continue
		if a.idx >= count: m.respawns.erase(a); if a.alive or a.visible: a.alive = false; a.visible = false; a.cs.disabled = true
		elif not a.alive and not a.visible and not m.respawns.has(a): m.respawns[a] = .1
