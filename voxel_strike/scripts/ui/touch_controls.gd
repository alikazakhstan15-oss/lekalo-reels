class_name TouchControls extends Control
## Касания: каждый палец закреплён за своим действием до отпускания.
signal layout_edited
signal spectate_tap
const LOOK := "look"
const JOY := "joy"
## Кнопка: [угол, x, y, радиус]. Отступы от угла безопасной области.
const BASE := {
	"fire": ["R", 150, 225, 60], "jump": ["R", 62, 340, 38], "crouch": ["R", 64, 96, 38], "reload": ["R", 268, 92, 36],
	"swap": ["R", 360, 64, 34], "scope": ["R", 268, 330, 38], "inspect": ["R", 440, 142, 26], "use": ["R", 420, 250, 46],
	"screen": ["R", 330, 190, 32], "walk": ["L", 330, 138, 30], "fire_l": ["L", 90, 400, 44], "joy": ["L", 175, 175, 92]}
const ICONS := {
	"fire": ["....##....", "...####...", "...####...", "...####...", "..######..", "..######..", "..######..", "..........", "..######..", "..######.."],
	"jump": ["....##....", "...####...", "..######..", ".########.", "....##....", "....##....", "....##....", "..........", ".########.", "........"],
	"crouch": [".########.", "..........", "....##....", "....##....", "....##....", ".########.", "..######..", "...####...", "....##....", ".........."],
	"reload": ["...####.#.", "..##..###.", ".##...###.", ".#........", ".#......#.", ".#......#.", ".##....##.", "..##..##..", "...####...", ".........."],
	"swap": ["......#...", "......##..", ".########.", "......##..", "......#...", "...#......", "..##......", ".########.", "..##......", "...#......"],
	"scope": ["...####...", "..#....#..", ".#..##..#.", ".#..##..#.", ".#.####.#.", ".#..##..#.", ".#......#.", "..#....#..", "...####...", ".........."],
	"inspect": ["..........", "...####...", ".##....##.", "#...##...#", "#..####..#", "#...##...#", ".##....##.", "...####...", "..........", ".........."],
	"use": ["....#.#...", "..#.#.#.#.", "..#.#.#.#.", "..#.#.#.#.", "..#######.", "#.#######.", "#########.", ".########.", "..######..", "...####..."],
	"screen": ["##.##.##.#", "##.##.##.#", "..........", "#.##.##.##", "#.##.##.##", "..........", "##.##.##.#", "...#..#...", "#....#...#", ".........."],
	"walk": ["..##......", "..###.....", "..###.....", "...##.....", "..........", "..##.###..", ".....###..", ".....###..", "......##..", "......##.."]}
var rig: PlayerRig
var editing := false
var selected := ""
var hidden_ids: Dictionary = {"use": true, "screen": true, "scope": true}
var use_progress := 0.0
var _owner: Dictionary = {}        ## index -> действие
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _edit_grab := Vector2.ZERO
var _pos: Dictionary = {}
var _undo: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Ui.full(self)
	resized.connect(relayout)
	Settings.changed.connect(func(k: String) -> void:
		if k == "layout" or k == "hud_layout":
			release_all()
			relayout())
	relayout.call_deferred()

func layout_key() -> String: return "l%d" % Settings.idx("layout")

func relayout() -> void:
	var s := Ui.safe(self)
	var o: Dictionary = Settings.layouts.get(layout_key(), {})
	var mode := Settings.idx("layout")
	_pos.clear()
	for id: String in BASE:
		var b: Array = BASE[id]
		if id == "fire_l" and mode == 0: continue
		var x: float = b[1]
		var y: float = b[2]
		var r: float = b[3]
		if mode == 2 and id == "scope": x = 250; y = 400; r = 42
		if mode == 2 and id == "fire_l": x = 120; y = 430; r = 50
		var left: bool = b[0] == "L"
		if mode == 3: left = not left
		var c: Array = o.get(id, [x, y, 1.0, 0.62])
		if c.size() != 4: c = [x, y, 1.0, 0.62]
		r *= clampf(c[2], 0.6, 1.8)
		_pos[id] = {"c": Vector2(s.x + c[0] if left else size.x - s.z - c[0], size.y - s.w - c[1]), "r": r, "a": clampf(c[3], 0.15, 1.0), "left": left, "raw": c}
	queue_redraw()

func set_hidden(id: String, h: bool) -> void:
	if hidden_ids.get(id, false) != h:
		hidden_ids[id] = h
		queue_redraw()

func button_at(p: Vector2) -> String:
	var best := ""
	var bd := 1.25
	for id: String in _pos:
		if id == JOY or (hidden_ids.get(id, false) and not editing): continue
		var d: float = p.distance_to(_pos[id].c) / _pos[id].r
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
		_move_button(b, p + _edit_grab)
		return
	if b == JOY: _joy(p)
	elif b == LOOK or b == "fire" or b == "scope" or b == "jump": rig.look(rel)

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
	_store(id, [c.x - s.x if left else size.x - s.z - c.x, size.y - s.w - c.y, _pos[id].raw[2], _pos[id].raw[3]])

func _store(id: String, raw: Array) -> void:
	var k := layout_key()
	if not Settings.layouts.has(k): Settings.layouts[k] = {}
	Settings.layouts[k][id] = raw
	relayout()

func edit_selected(scale_v: float, alpha: float) -> void:
	if selected != "": _store(selected, [_pos[selected].raw[0], _pos[selected].raw[1], scale_v, alpha])

func undo() -> void:
	if _undo.is_empty(): return
	Settings.layouts[layout_key()] = _undo.pop_back()
	relayout()

func reset_layout() -> void:
	_undo.append((Settings.layouts.get(layout_key(), {}) as Dictionary).duplicate(true))
	Settings.layouts.erase(layout_key())
	relayout()

static func step_disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var u := r / 4.0       # круг из четырёх ступеней, без наложений
	c = c.round()
	var prev := 0.0
	for s: Array in [[1.0, 4.0], [2.0, 3.5], [3.0, 2.75], [4.0, 1.5]]:
		var h: float = roundf(s[0] * u)
		var w: float = roundf(s[1] * u)
		ci.draw_rect(Rect2(c.x - w, c.y - h, w * 2, h - prev), col)
		ci.draw_rect(Rect2(c.x - w, c.y + prev, w * 2, h - prev), col)
		prev = h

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
		if hidden_ids.get(id, false) and not editing: continue
		var a: float = b.a
		if id == JOY:
			var held: bool = _owner.values().has(JOY)
			var c: Vector2 = _joy_origin if held and not editing else b.c
			step_disc(self, c, b.r, Color(0.07, 0.11, 0.145, 0.34 * a))
			step_disc(self, c + _joy_vec * b.r * 0.62, b.r * 0.42, Color(Ui.MILK, (0.75 if held else 0.45) * a))
			if editing and selected == JOY: draw_arc(b.c, b.r + 6, 0, TAU, 32, Ui.TEAL, 3)
			continue
		var on: bool = _owner.values().has(id) and not editing
		if rig and not editing:
			if id == "crouch" and rig.crouch_on or id == "walk" and rig.walk_on or id == "scope" and rig.scope_on: on = true
		var fire := id.begins_with("fire")
		step_disc(self, b.c, b.r + 2.5, Color(Ui.MILK, 0.16 * a))
		step_disc(self, b.c, b.r, Color(Ui.AMBER if fire else Ui.MILK, 0.85 * a) if on else Color(0.07, 0.11, 0.145, 0.62 * a))
		icon(self, "fire" if fire else id, b.c, b.r * 1.05, Color(Ui.GRAPHITE, 0.95) if on else Color(Ui.AMBER if fire else Ui.MILK, minf(1.0, a * 1.45)))
		if id == "use" and use_progress > 0.0: draw_arc(b.c, b.r + 7, -PI / 2, -PI / 2 + TAU * use_progress, 40, Ui.TEAL, 7)
		if editing and selected == id: draw_arc(b.c, b.r + 6, 0, TAU, 32, Ui.TEAL, 3)
