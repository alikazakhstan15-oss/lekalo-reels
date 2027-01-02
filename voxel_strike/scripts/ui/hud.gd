class_name Hud extends Control
const COLORS: Array[String] = ["", "d9dee0", "ffffff", "9fd4f5", "5b8ff0", "b48cf0", "f06a5a", "f5a050", "f5e070", "7ee08a", "66e8d0", "f59ac8"]
const GUNS := {
	"shtrih": ["..................", ".###############..", "#################.", ".################.", "..####.##.........", "..####............", ".####.............", ".####............."],
	"roy": ["......####........", "..############....", "..##############..", "####..########....", "#.....###.##......", "......###.##......", "..........##......", "..........##......"],
	"rif": ["..........#.....#.", "####..############", "##################", "######.#####......", "##...##..###......", ".....##...###.....", "...........##.....", ".................."],
	"linza": [".....#######......", "......#.#.........", "##.###############", "###########.......", "####.##.##........", "##...#............", "..................", ".................."]}
## Боевой интерфейс. Рисуется одним узлом, данные берёт у площадки.
var arena: Arena
var info: Dictionary = {}          ## матч: score, time, alive, phase, money, status
var feed: Array[Dictionary] = []
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var hint := ""
var _mark := ""
var _mark_t := 0.0
var _arcs: Array[Dictionary] = []
var _acc := 0.0
var _inv_t := 3.0                   ## снаряжение видно несколько секунд после смены
var _last_w: WeaponSim

func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE

func hit_mark(kind: String) -> void:
	_mark = kind
	_mark_t = 0.2 if kind != "out" else 0.34

func hurt(from: Fighter) -> void:
	if from: _arcs.append({"pos": from.global_position, "t": 0.9})
	if _arcs.size() > 4: _arcs.pop_front()

func add_feed(a: String, at: int, w: String, b: String, bt: int, head: bool) -> void:
	feed.push_front({"a": a, "at": at, "w": w, "b": b, "bt": bt, "t": 5.0, "head": head})
	if feed.size() > 4: feed.resize(4)

func show_banner(t: String, sub := "", time := 3.0) -> void:
	banner = t
	banner_sub = sub
	banner_t = time

func _process(dt: float) -> void:
	_acc += dt
	var live := _mark_t > 0.0 or not _arcs.is_empty()
	_mark_t -= dt
	_inv_t -= dt
	if arena.player and arena.player.weapon() != _last_w:
		_last_w = arena.player.weapon()
		_inv_t = 3.0
	banner_t -= dt
	for a in _arcs: a.t -= dt
	_arcs = _arcs.filter(func(a: Dictionary) -> bool: return a.t > 0.0)
	for f in feed: f.t -= dt
	feed = feed.filter(func(f: Dictionary) -> bool: return f.t > 0.0)
	if live or _acc > 0.07 or arena.player and arena.player.scope_t > 0.0:
		_acc = 0.0
		queue_redraw()

func team_color(t: int) -> Color:
	return [[Color("86b8ea"), Color("f2b95e")], [Color("5fd6cf"), Color("ffc658")], [Color("eef2f3"), Color("f0857a")]][Settings.idx("team_color")][t]

func _panel(r: Rect2, a := 0.66) -> void:
	draw_rect(Rect2(r.position + Vector2(0, 4), r.size - Vector2(0, 8)), Color(Ui.GRAPHITE, a))
	draw_rect(Rect2(r.position + Vector2(4, 0), Vector2(r.size.x - 8, 4)), Color(Ui.GRAPHITE, a))
	draw_rect(Rect2(r.position + Vector2(4, r.size.y - 4), Vector2(r.size.x - 8, 4)), Color(Ui.GRAPHITE, a))

func _draw() -> void:
	var p := arena.player
	if p == null: return
	var s := Ui.safe(self)
	var cx := size.x * 0.5
	var k := Settings.num("text_scale")
	if p.alive and p.scope_t > 0.5: _scope()
	var h := Settings.num("hud_scale")
	if p.alive and p.weapon(): _bottom(p, Vector2(cx, size.y - s.w), h * k)
	if p.alive and p.weapon() and (Settings.flag("inventory") or _inv_t > 0.0): _inventory(p, s, h)
	if not info.is_empty(): _match_hud(s, cx, h)
	if feed.size() > 0: _feed(s)
	if _mark_t > 0.0 and Settings.flag("hitmarker"): _draw_mark()
	for a in _arcs: _arc(a)
	if banner_t > 0.0:
		var a := clampf(banner_t * 3.0, 0, 1)
		var bw := 560.0
		_panel(Rect2(cx - bw / 2, 128, bw, 92 if banner_sub != "" else 62), 0.8 * a)
		Ui.text(self, Vector2(cx, 172), tr(banner), 36, Color(Ui.MILK, a), HORIZONTAL_ALIGNMENT_CENTER, -1, "head")
		if banner_sub != "": Ui.text(self, Vector2(cx, 205), tr(banner_sub), 20, Color(Ui.GREY, a), HORIZONTAL_ALIGNMENT_CENTER)
	if hint != "":
		var hw := Ui.font("medium").get_string_size(tr(hint), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32
		_panel(Rect2(cx - hw / 2, size.y - s.w - 118, hw, 36))
		Ui.text(self, Vector2(cx, size.y - s.w - 93), tr(hint), 20, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER)
	var poor: bool = Engine.get_frames_per_second() > 0 and 1000.0 / Engine.get_frames_per_second() > Settings.num("fps_poor")
	if Settings.idx("show_fps") == 2 or Settings.idx("show_fps") == 1 and poor:
		Ui.text(self, Vector2(size.x - s.z - 4, size.y - s.w - 4), "%d FPS   %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)], 16, Ui.RED if poor else Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT)

func tint() -> Color:
	var i := Settings.idx("hud_color")
	return team_color(arena.player.team).lightened(0.25) if i == 0 else Color(COLORS[i])

## Полоса внизу: здоровье слева от центра, патроны справа.
func _bottom(p: Fighter, base: Vector2, h: float) -> void:
	var col := tint()
	draw_set_transform(base, 0, Vector2(h, h))
	_fade(Rect2(-250, -50, 210, 46), true)
	_fade(Rect2(40, -50, 210, 46), false)
	var hp := p.health
	var hc := col if hp > 20 else Ui.RED
	draw_rect(Rect2(-228, -32, 5, 15), hc)
	draw_rect(Rect2(-233, -27, 15, 5), hc)
	Ui.draw_digits(self, str(hp), Vector2(-184, -25), 32, hc)
	draw_rect(Rect2(-148, -28, 92, 6), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(-148, -28, 92 * hp / 100.0, 6), hc)
	var w := p.weapon()
	var low := w.mag <= w.data.magazine / 5
	var ac := Ui.RED if low else col
	Ui.draw_digits(self, str(w.mag), Vector2(78, -25), 32, ac)
	Ui.text(self, Vector2(104, -18), "/ " + ("—" if w.infinite_reserve else str(w.reserve)), 19, Color(col, 0.8))
	var n := w.data.magazine             # каждая риска — патрон в магазине
	var step := 78.0 / n
	for i in n: draw_rect(Rect2(158 + i * step, -33, maxf(1.0, step - 1.2), 16), ac if i < w.mag else Color(0, 0, 0, 0.45))
	if w.reloading: draw_rect(Rect2(158, -13, 78.0 * clampf((w.clock - w.reload_start) / w.data.reload_time, 0, 1), 3), col)
	draw_set_transform(Vector2.ZERO)

## Тёмная подложка, исчезающая к внешнему краю.
func _fade(r: Rect2, left: bool) -> void:
	var a := Color(0, 0, 0, 0.0 if left else 0.78)
	var b := Color(0, 0, 0, 0.78 if left else 0.0)
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, b, b, a]))

func _gun(id: String, o: Vector2, u: float, col: Color) -> void:
	var rows: Array = GUNS[id]
	for y in rows.size():
		var r: String = rows[y]
		var x := 0
		while x < r.length():
			var w := 0
			while x + w < r.length() and r[x + w] == "#": w += 1
			if w > 0: draw_rect(Rect2(o + Vector2(x, y) * u, Vector2(w, 1) * u), col)
			x += maxi(w, 1)

func _inventory(p: Fighter, s: Vector4, h: float) -> void:
	var a := 1.0 if Settings.flag("inventory") else clampf(_inv_t, 0.0, 1.0)
	draw_set_transform(Vector2(size.x - s.z, 226), 0, Vector2(h, h))
	for i in 2:
		var w := p.weapons[i]
		if w == null: continue
		var on := i == p.slot
		var y := i * 50.0
		_gun(w.data.id, Vector2(-92, y), 4.0, Color(tint() if on else Ui.GREY, a * (1.0 if on else 0.45)))
		Ui.text(self, Vector2(-6, y + 12), str(i + 1), 13, Color(Ui.GREY, a * 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
		if on: Ui.text(self, Vector2(-102, y + 24), tr(w.data.title), 16, Color(Ui.MILK, a), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2.ZERO)

## Верх: таймер, счёт, по пять плашек игроков с каждой стороны.
func _match_hud(s: Vector4, cx: float, h: float) -> void:
	var p := arena.player
	draw_set_transform(Vector2(cx, s.y), 0, Vector2(h, h))
	draw_rect(Rect2(-46, 0, 92, 34), Color(0, 0, 0, 0.55))
	Ui.draw_digits(self, "%d:%02d" % [int(ceilf(info.time)) / 60, int(ceilf(info.time)) % 60], Vector2(0, 17), 28, Ui.RED if info.phase == MatchRules.Phase.UPLINK or info.time < 10.0 and info.phase == MatchRules.Phase.ACTIVE else Ui.MILK)
	for i in 2:
		var t: int = p.team if i == 0 else 1 - p.team
		var col := team_color(t)
		var sx := -46.0 if i == 0 else 0.0
		draw_rect(Rect2(sx, 35, 45 if i == 0 else 46, 24), Color(0, 0, 0, 0.55))
		Ui.draw_digits(self, str(info.score[t]), Vector2(-23 if i == 0 else 23, 47), 20, col)
		var n := 0
		for f in arena.fighters:
			if f.team != t: continue
			var x := (-50.0 - (n + 1) * 36.0) if i == 0 else 50.0 + n * 36.0 + 2.0
			draw_rect(Rect2(x, 0, 34, 34), Color(col.darkened(0.45), 0.9) if f.alive else Color(0, 0, 0, 0.45))
			if f.alive:
				draw_rect(Rect2(x + 12, 7, 10, 10), col)
				draw_rect(Rect2(x + 8, 19, 18, 11), col)
				if i == 0:
					draw_rect(Rect2(x, 35, 34, 4), Color(0, 0, 0, 0.55))
					draw_rect(Rect2(x, 35, 34 * f.health / 100.0, 4), col if f.health > 20 else Ui.RED)
			else:
				for q: float in [-1.0, 1.0]: draw_line(Vector2(x + 17 - 7 * q, 10), Vector2(x + 17 + 7 * q, 24), Color(Ui.GREY, 0.6), 2)
			if f == p: draw_rect(Rect2(x, 0, 34, 34), Ui.MILK, false, 2)
			n += 1
	draw_set_transform(Vector2.ZERO)
	var top := s.y + 64 * h
	Ui.text(self, Vector2(cx, top + 12), tr(info.label), 14, Ui.AMBER if info.phase == MatchRules.Phase.UPLINK else Ui.GREY, HORIZONTAL_ALIGNMENT_CENTER)
	# деньги под радаром
	var my := s.y + (Minimap.BASE * Settings.num("radar_size") + 32 if Settings.flag("minimap") else 30.0)
	Ui.text(self, Vector2(s.x + 6, my), "$ %d" % info.money, 24, Color("8fd66b"), HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	if info.get("carrier", false):
		_panel(Rect2(s.x, my + 10, 196, 28), 0.5)
		Ui.text(self, Vector2(s.x + 98, my + 30), tr("Модуль связи у тебя"), 16, Ui.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	if info.get("spectate", "") != "": Ui.text(self, Vector2(cx, size.y - s.w - 84), tr("Наблюдение: ") + info.spectate, 20, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER)

func _feed(s: Vector4) -> void:
	var y := s.y + 56
	for f in feed:
		var fn := Ui.font("medium")
		var wa := fn.get_string_size(f.a, 0, -1, 17).x
		var wb := fn.get_string_size(f.b, 0, -1, 17).x
		var ww := 54.0 + (22.0 if f.head else 0.0)
		var tw := wa + wb + ww + 36
		var x := size.x - s.z - tw
		var mine: bool = f.a == arena.player.display_name
		draw_rect(Rect2(x, y, tw, 30), Color(0, 0, 0, 0.62))
		if mine: draw_rect(Rect2(x, y, tw, 30), Color("d8342a"), false, 2)
		Ui.text(self, Vector2(x + 10, y + 21), f.a, 17, team_color(f.at))
		_gun(f.w, Vector2(x + 18 + wa, y + 5), 2.5, Ui.MILK)
		if f.head:
			var c := Vector2(x + 18 + wa + 60, y + 15)
			draw_rect(Rect2(c - Vector2(6, 7), Vector2(12, 12)), Ui.MILK)
			draw_line(c + Vector2(-11, 1), c + Vector2(11, -3), Color("d8342a"), 3)
		Ui.text(self, Vector2(x + 26 + wa + ww, y + 21), f.b, 17, team_color(f.bt))
		y += 34

func _draw_mark() -> void:
	var c := size * 0.5
	match _mark:
		"head":      # ромб
			for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var n := Vector2(-d.y, d.x)
				draw_line(c + d * 18, c + n * 18 * 0.0 + d * 12 + n * 6, Ui.AMBER, 2.5)
				draw_line(c + d * 18, c + d * 12 - n * 6, Ui.AMBER, 2.5)
		"out":       # скобки квадрата
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					var q := c + Vector2(x, y) * 19
					draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Ui.RED)
					draw_rect(Rect2(q + Vector2(-10 if x > 0 else 2, -2), Vector2(8, 4)), Ui.RED)
					draw_rect(Rect2(q + Vector2(-2, -10 if y > 0 else 2), Vector2(4, 8)), Ui.RED)
		_:
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]: draw_line(c + Vector2(x, y) * 9, c + Vector2(x, y) * 15, Ui.MILK, 2.5)

func _arc(a: Dictionary) -> void:
	var p := arena.player
	var v: Vector3 = a.pos - p.global_position
	var l := Basis(Vector3.UP, -p.cmd_yaw) * v
	var ang := atan2(l.x, -l.z) - PI / 2
	draw_arc(size * 0.5, size.y * 0.36, ang - 0.28, ang + 0.28, 14, Color(Ui.RED, clampf(a.t * 1.4, 0, 0.85)), 7)

## Оптика: круглое поле и перекрестие; размытая полоса показывает неточность.
func _scope() -> void:
	var p := arena.player
	var c := size * 0.5
	var r := size.y * 0.49
	var b := Color(0, 0, 0)
	var w := size.length()
	draw_arc(c, r + w * 0.5, 0, TAU, 96, b, w)
	var t := Settings.num("scope_width")
	if Settings.flag("scope_inacc"):
		var ina := tan(deg_to_rad(p.current_spread())) * size.y * 0.5 / tan(deg_to_rad(arena.rig.camera.fov * 0.5))
		if ina > 2.0:
			var a := clampf(0.5 - ina / 400.0, 0.1, 0.5)
			var q := minf(ina, r)
			draw_rect(Rect2(c.x - q, c.y - r, q * 2, r * 2), Color(0, 0, 0, a * 0.5))
			draw_rect(Rect2(c.x - r, c.y - q, r * 2, q * 2), Color(0, 0, 0, a * 0.5))
	draw_rect(Rect2(c.x - t * 0.5, c.y - r, t, r * 2), b)
	draw_rect(Rect2(c.x - r, c.y - t * 0.5, r * 2, t), b)
