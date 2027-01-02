class_name Hud extends Control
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
var _fps_t := 0.0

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
	banner_t -= dt
	for a in _arcs: a.t -= dt
	_arcs = _arcs.filter(func(a: Dictionary) -> bool: return a.t > 0.0)
	for f in feed: f.t -= dt
	feed = feed.filter(func(f: Dictionary) -> bool: return f.t > 0.0)
	if live or _acc > 0.07:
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
	# патроны
	if p.alive and p.weapon():
		var w := p.weapon()
		var bx := cx + 62
		var by := size.y - s.w - 34
		_panel(Rect2(bx - 74, by - 26, 190, 52))
		Ui.draw_digits(self, str(w.mag), Vector2(bx - 38, by), roundi(34 * k), Ui.RED if w.mag <= w.data.magazine / 4 else Ui.MILK)
		Ui.text(self, Vector2(bx + 2, by + 8), "—" if w.infinite_reserve else str(w.reserve), roundi(22 * k), Ui.GREY)
		Ui.text(self, Vector2(bx + 104, by + 7), tr(w.data.title), 18, Ui.TEAL, HORIZONTAL_ALIGNMENT_RIGHT)
		if w.reloading:
			var f := clampf((w.clock - w.reload_start) / w.data.reload_time, 0, 1)
			draw_rect(Rect2(bx - 66, by + 20, 174 * f, 4), Ui.TEAL)
	if not info.is_empty(): _match_hud(s, cx, k)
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
	if Settings.flag("show_fps"):
		Ui.text(self, Vector2(size.x - s.z - 4, size.y - s.w - 4), "%d FPS" % Engine.get_frames_per_second(), 16, Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT)

func _match_hud(s: Vector4, cx: float, k: float) -> void:
	var p := arena.player
	_panel(Rect2(cx - 170, s.y, 340, 58), 0.72)
	Ui.draw_digits(self, "%02d:%02d" % [int(ceilf(info.time)) / 60, int(ceilf(info.time)) % 60], Vector2(cx, s.y + 22), 32, Ui.RED if info.phase == MatchRules.Phase.UPLINK else Ui.MILK)
	Ui.text(self, Vector2(cx, s.y + 52), tr(info.label), 15, Ui.AMBER if info.phase == MatchRules.Phase.UPLINK else Ui.GREY, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var t: int = p.team if i == 0 else 1 - p.team
		var x := cx - 105 if i == 0 else cx + 105
		Ui.draw_digits(self, str(info.score[t]), Vector2(x, s.y + 20), 32, team_color(t))
		for n in 5:
			var on: bool = n < info.alive[t]
			draw_rect(Rect2(x - 29 + n * 12, s.y + 42, 9, 9), team_color(t) if on else Color(1, 1, 1, 0.15))
	# здоровье и баланс
	var by := size.y - s.w - 34
	cx -= 54
	_panel(Rect2(cx - 226, by - 26, 176, 52))
	var hp: int = p.health
	draw_rect(Rect2(cx - 207, by - 11, 6, 18), Ui.TEAL if hp > 30 else Ui.RED)
	draw_rect(Rect2(cx - 213, by - 5, 18, 6), Ui.TEAL if hp > 30 else Ui.RED)
	Ui.draw_digits(self, str(hp), Vector2(cx - 158, by), roundi(34 * k), Ui.MILK if hp > 30 else Ui.RED)
	Ui.text(self, Vector2(cx - 62, by + 8), str(info.money), roundi(20 * k), Ui.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(cx - 218, by + 20, 160 * hp / 100.0, 3), Ui.TEAL if hp > 30 else Ui.RED)
	if info.get("carrier", false):
		_panel(Rect2(cx - 56, s.y + 62, 220, 28))
		Ui.text(self, Vector2(cx + 54, s.y + 82), tr("Модуль связи у тебя"), 17, Ui.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	if info.get("spectate", "") != "": Ui.text(self, Vector2(cx + 54, size.y - s.w - 84), tr("Наблюдение: ") + info.spectate, 20, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER)

func _feed(s: Vector4) -> void:
	var y := s.y + 72
	for f in feed:
		var fn := Ui.font("medium")
		var wn := "%s%s" % [tr(f.w), " ◆" if f.head else ""]
		var wa := fn.get_string_size(f.a, 0, -1, 17).x
		var wb := fn.get_string_size(f.b, 0, -1, 17).x
		var ww := fn.get_string_size(wn, 0, -1, 15).x
		var x := size.x - s.z - wa - wb - ww - 48
		_panel(Rect2(x, y, wa + wb + ww + 44, 28), 0.6)
		Ui.text(self, Vector2(x + 10, y + 20), f.a, 17, team_color(f.at))
		Ui.text(self, Vector2(x + 22 + wa, y + 19), wn, 15, Ui.GREY)
		Ui.text(self, Vector2(x + 34 + wa + ww, y + 20), f.b, 17, team_color(f.bt))
		y += 32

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

func _scope() -> void:      # квадратная оптика со срезанными углами
	var h := size.y * 0.92
	var o := (size - Vector2(h, h)) * 0.5
	var b := Color("0b1115")
	draw_rect(Rect2(0, 0, o.x, size.y), b)
	draw_rect(Rect2(o.x + h, 0, size.x - o.x - h, size.y), b)
	draw_rect(Rect2(o.x, 0, h, o.y), b)
	draw_rect(Rect2(o.x, o.y + h, h, o.y), b)
	for i in 6:
		var w := h * 0.03 * (6 - i)
		var t := h * 0.03
		for y: float in [o.y + i * t, o.y + h - (i + 1) * t]:
			draw_rect(Rect2(o.x, y, w, t + 0.5), b)
			draw_rect(Rect2(o.x + h - w, y, w, t + 0.5), b)
	var c := size * 0.5
	draw_rect(Rect2(c.x - 1, o.y, 2, h * 0.5 - 14), b)
	draw_rect(Rect2(c.x - 1, c.y + 14, 2, h * 0.5 - 14), b)
	draw_rect(Rect2(o.x, c.y - 1, h * 0.5 - 14, 2), b)
	draw_rect(Rect2(c.x + 14, c.y - 1, h * 0.5 - 14, 2), b)
	draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), Ui.TEAL)
