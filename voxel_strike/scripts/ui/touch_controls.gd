class_name TouchControls extends Control
## Касания: каждый палец закреплён за своим действием до отпускания.
signal layout_edited
signal spectate_tap
const LOOK := "look"
const JOY := "joy"
## Кнопка: [угол, x, y, радиус]. Отступы от угла безопасной области.
const BASE := {
	"joy": ["L", 178, 178, 94], "fire_l": ["L", 92, 394, 46], "walk": ["L", 338, 120, 30],
	"fire": ["R", 168, 232, 64], "scope": ["R", 306, 318, 42], "jump": ["R", 58, 352, 42], "crouch": ["R", 60, 104, 42], "reload": ["R", 300, 112, 36],
	"inspect": ["R", 404, 84, 26], "use": ["R", 436, 232, 46], "screen": ["R", 414, 330, 32],
	"nade": ["R", 220, 402, 37], "nade_next": ["R", 294, 414, 24],
	"slot0": ["R", 92, 502, 28], "slot1": ["R", 92, 438, 28]}
## Готовые наборы: что стоит иначе, чем в BASE. Левша — зеркало первого.
const PRESETS := [{},
	{"scope": [300, 560, 44], "use": [420, 560, 44], "jump": [62, 340, 44], "screen": [424, 210, 32]},
	{"fire_l": [110, 394, 46], "jump": [250, 560, 44], "scope": [356, 560, 44], "crouch": [462, 560, 42], "use": [62, 110, 46], "reload": [306, 120, 38], "screen": [300, 330, 34]},
	{}]
const SLOT_W := 2.9               ## плашка оружия: ширина к высоте
const ICONS := {
	"fire": ["....##....", "...####...", "...####...", "...####...", "..######..", "..######..", "..######..", "..........", "..######..", "..######.."],
	"jump": ["....##....", "...####...", "..######..", ".########.", "....##....", "....##....", "....##....", "..........", ".########.", "........"],
	"crouch": [".########.", "..........", "....##....", "....##....", "....##....", ".########.", "..######..", "...####...", "....##....", ".........."],
	"reload": ["...####.#.", "..##..###.", ".##...###.", ".#........", ".#......#.", ".#......#.", ".##....##.", "..##..##..", "...####...", ".........."],
	"scope": ["...####...", "..#....#..", ".#..##..#.", ".#..##..#.", ".#.####.#.", ".#..##..#.", ".#......#.", "..#....#..", "...####...", ".........."],
	"inspect": ["..........", "...####...", ".##....##.", "#...##...#", "#..####..#", "#...##...#", ".##....##.", "...####...", "..........", ".........."],
	"use": ["....#.#...", "..#.#.#.#.", "..#.#.#.#.", "..#.#.#.#.", "..#######.", "#.#######.", "#########.", ".########.", "..######..", "...####..."],
	"screen": ["##.##.##.#", "##.##.##.#", "..........", "#.##.##.##", "#.##.##.##", "..........", "##.##.##.#", "...#..#...", "#....#...#", ".........."],
	"n_smoke": ["...####...", ".########.", "##########", "##########", ".########.", "...####...", "...####...", "...####...", "...####...", "...####..."],
	"n_flash": ["#...##...#", ".#..##..#.", "..........", "...####...", "##.####.##", "...####...", "...####...", "..........", ".#..##..#.", "#...##...#"],
	"n_frag": ["....###...", "....#..#..", "...####.#.", "..######..", ".##.##.##.", ".########.", ".##.##.##.", ".########.", "..######..", "...####..."],
	"n_fire": ["....#.....", "....##....", "...###.#..", "..####.##.", ".#########", ".###.#####", ".##...###.", ".##...###.", "..##..##..", "...####..."],
	"n_armor": [".##....##.", "####..####", "##########", "##########", ".########.", ".########.", ".########.", ".########.", ".########.", "..######.."],
	"nade_next": ["..........", "..#######.", "..#.....#.", "..#.....#.", "........#.", ".#......#.", "###.....#.", ".#......#.", ".########.", ".........."],
	"walk": ["..##......", "..###.....", "..###.....", "...##.....", "..........", "..##.###..", ".....###..", ".....###..", "......##..", "......##.."]}
var rig: PlayerRig
var editing := false
var selected := ""
var hidden_ids: Dictionary = {"use": true, "screen": true, "scope": true, "nade": true, "nade_next": true}
var nade_kind := "frag"
var nade_n := 0
var use_progress := 0.0
var _owner: Dictionary = {}        ## index -> действие
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _edit_grab := Vector2.ZERO
var _pos: Dictionary = {}
var _undo: Array = []
var _from := Vector2.ZERO
var _moved := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Ui.full(self)
	resized.connect(relayout)
	Settings.changed.connect(func(k: String) -> void:
		if k == "layout" or k == "hud_layout":
			release_all()
			relayout())
	relayout.call_deferred()

func layout_key() -> String: return "s%d" % Settings.idx("layout")

func relayout() -> void:
	var s := Ui.safe(self)
	var o: Dictionary = Settings.layouts.get(layout_key(), {})
	var mode := Settings.idx("layout")
	_pos.clear()
	for id: String in BASE:
		var b: Array = BASE[id]
		var q: Array = PRESETS[mode].get(id, [b[1], b[2], b[3]])
		var left: bool = b[0] == "L"
		if mode == 3: left = not left
		var c: Array = (o.get(id, []) as Array).duplicate()
		if c.size() != 5: c = [q[0], q[1], 1.0, 0.7, 1.0]          # место, размер, прозрачность, видимость
		var r: float = q[2] * clampf(c[2], 0.5, 2.0)
		_pos[id] = {"c": Vector2(s.x + c[0] if left else size.x - s.z - c[0], size.y - s.w - c[1]), "r": r, "w": SLOT_W if id.begins_with("slot") else 1.0, "a": clampf(c[3], 0.1, 1.0), "on": c[4] > 0.5, "left": left, "raw": c}
	queue_redraw()

func set_nade(kind: String, n: int, kinds: int) -> void:
	set_hidden("nade", kind == "")
	set_hidden("nade_next", kinds < 2)
	if kind != "" and (kind != nade_kind or n != nade_n):
		nade_kind = kind
		nade_n = n
		queue_redraw()

func set_hidden(id: String, h: bool) -> void:
	if hidden_ids.get(id, false) != h:
		hidden_ids[id] = h
		queue_redraw()

## Кнопка нажимается: не убрана игроком и нужна сейчас.
func usable(id: String) -> bool:
	if editing: return true
	if hidden_ids.get(id, false) or not _pos[id].on: return false
	return not id.begins_with("slot") or (rig != null and rig.fighter != null and rig.fighter.weapons[int(id.right(1))] != null)

func button_at(p: Vector2) -> String:
	var best := ""
	var bd := 1.18
	for id: String in _pos:
		if id == JOY or not usable(id): continue
		var v: Vector2 = (p - _pos[id].c).abs() / _pos[id].r
		var d := maxf(v.x / _pos[id].w, v.y)
		if d < bd:
			bd = d
			best = id
	return best

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled: _down(e.index, e.position)
		else: _up(e.index, e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.screen_relative)
		get_viewport().set_input_as_handled()

func _down(i: int, p: Vector2) -> void:
	if _owner.has(i): _up(i, p)
	var b := button_at(p)
	if editing:
		if b == "" and _pos.has(JOY) and p.distance_to(_pos[JOY].c) < _pos[JOY].r: b = JOY
		if b == "": return
		selected = b
		_owner[i] = b
		_edit_grab = _pos[b].c - p
		_from = p
		_moved = false
		_undo.append((Settings.layouts.get(layout_key(), {}) as Dictionary).duplicate(true))
		layout_edited.emit()
		queue_redraw()
		return
	if rig.fighter and not rig.fighter.alive:
		spectate_tap.emit()
		return
	if b == "":
		var left := p.x < size.x * 0.42
		if Settings.idx("layout") == 3: left = p.x > size.x * 0.58
		if left and not _owner.values().has(JOY):
			_owner[i] = JOY
			_joy_origin = _pos[JOY].c if Settings.idx("joy_type") == 1 else p
			_joy(p)
		else: _owner[i] = LOOK
		return
	_owner[i] = b
	rig.action(b, true)
	queue_redraw()

func _up(i: int, _p: Vector2) -> void:
	if not _owner.has(i): return
	var b: String = _owner[i]
	_owner.erase(i)
	if not editing:
		if b == JOY:
			_joy_vec = Vector2.ZERO
			rig.move_input(Vector2.ZERO)
		elif b != LOOK: rig.action(b, false)
	queue_redraw()

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not _owner.has(i): return
	var b: String = _owner[i]
	if editing:
		_moved = _moved or p.distance_to(_from) > 8.0          # короткое касание только выбирает
		if _moved: _move_button(b, p + _edit_grab)
		return
	if b == JOY: _joy(p)
	elif b == LOOK or b == "fire" or b == "scope" or b == "jump" or b == "nade": rig.look(rel)

func _joy(p: Vector2) -> void:
	var r: float = _pos[JOY].r
	var v := (p - _joy_origin) / r
	if v.length() > 1.0:
		if Settings.idx("joy_type") == 0: _joy_origin = p - v.normalized() * r
		v = v.normalized()
	_joy_vec = v
	var d := Settings.num("joy_dead")
	var l := v.length()
	rig.move_input(Vector2.ZERO if l < d else Vector2(v.x, -v.y) / l)      # как на клавишах: сразу полный ход, тихий шаг отдельной кнопкой
	queue_redraw()

func release_all() -> void:
	_owner.clear()
	_joy_vec = Vector2.ZERO
	queue_redraw()

func _move_button(id: String, c: Vector2) -> void:
	var s := Ui.safe(self)
	c = c.clamp(Vector2(s.x + 20, s.y + 20), size - Vector2(s.z + 20, s.w + 20))
	var left: bool = _pos[id].left
	_store(id, [c.x - s.x if left else size.x - s.z - c.x, size.y - s.w - c.y, _pos[id].raw[2], _pos[id].raw[3], _pos[id].raw[4]])

func _store(id: String, raw: Array) -> void:
	var k := layout_key()
	if not Settings.layouts.has(k): Settings.layouts[k] = {}
	Settings.layouts[k][id] = raw
	relayout()

func edit_selected(scale_v: float, alpha: float) -> void:
	if selected != "": _store(selected, [_pos[selected].raw[0], _pos[selected].raw[1], scale_v, alpha, _pos[selected].raw[4]])

## Огонь и джойстик убрать нельзя: без них не поиграть.
func can_hide(id: String) -> bool: return id != "" and id != "fire" and id != JOY

func toggle_selected() -> void:
	if not can_hide(selected): return
	_undo.append((Settings.layouts.get(layout_key(), {}) as Dictionary).duplicate(true))
	var c: Array = _pos[selected].raw
	_store(selected, [c[0], c[1], c[2], c[3], 0.0 if c[4] > 0.5 else 1.0])

func undo() -> void:
	if _undo.is_empty(): return
	Settings.layouts[layout_key()] = _undo.pop_back()
	relayout()

func reset_layout() -> void:
	_undo.append((Settings.layouts.get(layout_key(), {}) as Dictionary).duplicate(true))
	Settings.layouts.erase(layout_key())
	relayout()

## Квадратная плашка со срезанными ступенькой углами: заливка и тонкая рамка.
static func tile(ci: CanvasItem, c: Vector2, half: Vector2, fill: Color, edge: Color, line := 2.0) -> void:
	c = c.round()
	half = half.round()
	var k := roundf(minf(half.x, half.y) * 0.2)
	ci.draw_rect(Rect2(c - Vector2(half.x - k, half.y), Vector2(half.x - k, half.y) * 2), fill)
	for s: float in [-1.0, 1.0]: ci.draw_rect(Rect2(c.x + (half.x - k if s > 0 else -half.x), c.y - half.y + k, k, (half.y - k) * 2), fill)
	for s: float in [-1.0, 1.0]:
		var y := c.y + s * half.y - (line if s > 0 else 0.0)
		var x := c.x + s * half.x - (line if s > 0 else 0.0)
		ci.draw_rect(Rect2(c.x - half.x + k, y, (half.x - k) * 2, line), edge)
		ci.draw_rect(Rect2(x, c.y - half.y + k, line, (half.y - k) * 2), edge)
		for q: float in [-1.0, 1.0]:                          # ступенька угла
			ci.draw_rect(Rect2(c.x + s * (half.x - k * 0.5) - k * 0.5, c.y + q * (half.y - k) - (line if q > 0 else 0.0), k, line), edge)
			ci.draw_rect(Rect2(c.x + s * (half.x - k) - (line if s > 0 else 0.0), c.y + q * (half.y - k * 0.5) - k * 0.5, line, k), edge)

static func chevron(ci: CanvasItem, c: Vector2, d: Vector2, u: float, col: Color) -> void:
	var n := Vector2(d.y, d.x)
	for i in range(-2, 3): ci.draw_rect(Rect2((c + n * i * u - d * absf(i) * u).round() - Vector2(u, u) * 0.5, Vector2(u, u)), col)

static func icon(ci: CanvasItem, id: String, c: Vector2, size_px: float, col: Color) -> void:
	var rows: Array = ICONS[id]
	var u := maxf(1.0, roundf(size_px / 10.0))
	var o := (c - Vector2(5, 5) * u).round()
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			if row[x] != "#":
				x += 1
				continue
			var w := 1
			while x + w < row.length() and row[x + w] == "#": w += 1
			ci.draw_rect(Rect2(o + Vector2(x, y) * u, Vector2(w, 1) * u), col)
			x += w

func _draw() -> void:
	if not editing and rig and rig.fighter and not rig.fighter.alive: return
	for id: String in _pos:
		var b: Dictionary = _pos[id]
		if not usable(id): continue
		var a: float = b.a * (1.0 if b.on else 0.3)
		var half := Vector2(b.r * b.w, b.r)
		if id == JOY: _draw_joy(b, a)
		elif id.begins_with("slot"): _draw_slot(id, b, a, half)
		else:
			var on: bool = _owner.values().has(id) and not editing
			if rig and not editing:
				if id == "crouch" and rig.crouch_on or id == "walk" and rig.walk_on or id == "scope" and rig.scope_on: on = true
			var fire := id.begins_with("fire")
			tile(self, b.c, half, Color(Ui.MILK, 0.62 * a) if on else Color(0.03, 0.04, 0.06, (0.5 if fire else 0.38) * a), Color(Ui.MILK, minf(1.0, 0.95 * a)), 3.0 if fire else 2.0)
			icon(self, "fire" if fire else ("n_" + nade_kind if id == "nade" else id), b.c, b.r * 1.1, Color(Ui.GRAPHITE, 0.95) if on else Color(Ui.MILK, minf(1.0, a * 1.4)))
			if id == "nade" and nade_n > 1: Ui.text(self, b.c + Vector2(b.r - 7, b.r - 7), str(nade_n), 15, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
			if id == "use" and use_progress > 0.0: draw_arc(b.c, b.r * 1.3, -PI / 2, -PI / 2 + TAU * use_progress, 40, Ui.TEAL, 7)
		if editing and selected == id: tile(self, b.c, half + Vector2(7, 7), Color(Ui.TEAL, 0.14), Ui.TEAL, 3.0)

func _draw_joy(b: Dictionary, a: float) -> void:
	var held: bool = _owner.values().has(JOY) and not editing
	var c: Vector2 = _joy_origin if held else b.c
	tile(self, c, Vector2(b.r, b.r), Color(0.03, 0.04, 0.06, 0.34 * a), Color(Ui.MILK, 0.6 * a))
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		chevron(self, c + d * b.r * 0.8, d, roundf(b.r * 0.055), Color(Ui.MILK, (0.95 if held and _joy_vec.dot(d) > 0.4 else 0.4) * a))
	tile(self, c + _joy_vec * b.r * 0.55, Vector2(b.r, b.r) * 0.38, Color(Ui.MILK, (0.7 if held else 0.4) * a), Color(Ui.MILK, a))

func _draw_slot(id: String, b: Dictionary, a: float, half: Vector2) -> void:
	var i := int(id.right(1))
	var w: WeaponSim = rig.fighter.weapons[i] if rig and rig.fighter else null
	var wid: String = w.data.id if w else ["rif", "shtrih"][i]
	var cur := rig != null and rig.fighter != null and rig.fighter.slot == i
	tile(self, b.c, half, Color(Ui.BLUE, 0.6 * a) if cur else Color(0.03, 0.04, 0.06, 0.42 * a), Color(Ui.MILK, (1.0 if cur else 0.5) * a))
	var t := WeaponModels.icon(wid)
	var k := minf(half.x * 1.35 / t.get_width(), half.y * 1.3 / t.get_height())
	draw_texture_rect(t, Rect2((b.c - t.get_size() * k * 0.5).round() + Vector2(4, 0), t.get_size() * k), false, Color(Ui.MILK, minf(1.0, (1.4 if cur else 0.9) * a)))
	Ui.text(self, b.c + Vector2(-half.x + 8, -half.y + 17), str(i + 1), 13, Color(Ui.MILK, a))
