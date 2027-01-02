class_name Hud extends Control
const COLORS: Array[String] = ["", "d9dee0", "ffffff", "9fd4f5", "5b8ff0", "b48cf0", "f06a5a", "f5a050", "f5e070", "7ee08a", "66e8d0", "f59ac8"]
## Боевой интерфейс. Рисуется одним узлом, данные берёт у площадки.
var arena: Arena
var info: Dictionary = {}          ## матч: score, time, alive, phase, money, status
var feed: Array[Dictionary] = []
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var hint := ""
var win: Dictionary = {}           ## итог раунда: team, reason, mvp, why, fact, t
var killer: Dictionary = {}        ## кто выбил игрока: f, w, hp, given, taken, t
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

func add_feed(a: String, at: int, w: String, b: String, bt: int, head: bool, help := "") -> void:
	feed.push_front({"a": a, "at": at, "w": w, "b": b, "bt": bt, "t": 5.0, "head": head, "help": help})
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
	for d: Dictionary in [win, killer]: if not d.is_empty(): d.t -= dt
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
	if p.alive and p.weapon() and (Settings.flag("inventory") or _inv_t > 0.0): _gun_name(p, s, h)
	if not info.is_empty(): _match_hud(s, cx, h)
	if feed.size() > 0: _feed(s)
	if _mark_t > 0.0 and Settings.flag("hitmarker"): _draw_mark()
	for a in _arcs: _arc(a)
	if not killer.is_empty() and killer.t > 0.0 and not p.alive: _killer_card(cx, size.y - s.w)
	elif not info.is_empty() and info.spectate: _spectate_card(info.spectate, cx, size.y - s.w)
	if not win.is_empty() and win.t > 0.0: _win_panel(cx)
	elif banner_t > 0.0:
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
	if p.armor > 0:                     # броня — щит и тонкая полоса
		draw_rect(Rect2(-148, -19, 92 * p.armor / 100.0, 3), Color(Ui.MILK, 0.85))
		for q: Array in [[0, 0, 10, 6], [1, 6, 8, 2], [3, 8, 4, 2]]: draw_rect(Rect2(-52 + q[0], -31 + q[1], q[2], q[3]), Color(Ui.MILK, 0.85))
	var w := p.weapon()
	var low := w.mag <= w.data.magazine / 5
	var ac := Ui.RED if low else col
	Ui.draw_digits(self, str(w.mag), Vector2(78, -25), 32, ac)
	Ui.text(self, Vector2(104, -18), "/ " + ("—" if w.infinite_reserve else str(w.reserve)), 19, Color(col, 0.8))
	var n := w.data.magazine             # каждая риска — патрон в магазине
	var step := 78.0 / n
	for i in n: draw_rect(Rect2(158 + i * step, -33, maxf(1.0, step - 1.2), 16), ac if i < w.mag else Color(0, 0, 0, 0.45))
	var rk: int = info.get("kills", 0)
	for i in mini(rk, 5): _skull(Vector2((i - (mini(rk, 5) - 1) * 0.5) * 15.0, -25), 1.5, Ui.AMBER)
	if w.reloading: draw_rect(Rect2(158, -13, 78.0 * clampf((w.clock - w.reload_start) / w.data.reload_time, 0, 1), 3), col)
	draw_set_transform(Vector2.ZERO)

## Тёмная подложка, исчезающая к внешнему краю.
func _fade(r: Rect2, left: bool) -> void:
	var a := Color(0, 0, 0, 0.0 if left else 0.78)
	var b := Color(0, 0, 0, 0.78 if left else 0.0)
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, b, b, a]))

func _gun(id: String, o: Vector2, u: float, col: Color) -> void:
	var t := WeaponModels.icon(id)
	var k := minf(18.0 * u / t.get_width(), 8.0 * u / t.get_height())
	draw_texture_rect(t, Rect2(o + Vector2(18.0 * u - t.get_width() * k, (8.0 * u - t.get_height() * k) * 0.5), t.get_size() * k), false, col)

## Имя ствола рядом с плашками; сами плашки — кнопки в TouchControls.
func _gun_name(p: Fighter, _s: Vector4, _h: float) -> void:
	var c := arena.controls
	if not c._pos.has("slot0") or not c.visible: return
	var b: Dictionary = c._pos["slot%d" % p.slot]
	if not b.on: return
	var left: bool = b.left
	Ui.text(self, b.c + Vector2((b.r * b.w + 12) * (1 if left else -1), 7), tr(p.weapon().data.title), 20, Color(Ui.MILK, 1.0 if Settings.flag("inventory") else clampf(_inv_t, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")

## Верх: таймер, счёт, по пять плашек игроков с каждой стороны.
func _match_hud(s: Vector4, cx: float, h: float) -> void:
	var p := arena.player
	draw_set_transform(Vector2(cx, s.y), 0, Vector2(h, h))
	draw_rect(Rect2(-46, 0, 92, 34), Color(0, 0, 0, 0.62))
	if info.phase == MatchRules.Phase.UPLINK:             # как бомба: времени не видно, значок мигает всё чаще
		var left: float = info.time
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * lerpf(4.0, 1.0, clampf(left / MatchRules.UPLINK_TIME, 0, 1)))
		_module_icon(Vector2(0, 17), 2.0, Ui.RED.lerp(Color(0.35, 0.1, 0.08), beat))
	else: Ui.draw_digits(self, "%d:%02d" % [int(ceilf(info.time)) / 60, int(ceilf(info.time)) % 60], Vector2(0, 17), 28, Ui.RED if info.time < 10.0 and info.phase == MatchRules.Phase.ACTIVE else Ui.MILK)
	for i in 2:
		var t: int = p.team if i == 0 else 1 - p.team
		var col := team_color(t)
		var sx := -46.0 if i == 0 else 0.0
		draw_rect(Rect2(sx, 35, 45 if i == 0 else 46, 24), Color(0, 0, 0, 0.55))
		Ui.draw_digits(self, str(info.score[t]), Vector2(-23 if i == 0 else 23, 47), 20, col)
		var n := 0
		for f in arena.fighters:
			if f.team != t: continue
			var x := (-50.0 - (n + 1) * 44.0) if i == 0 else 50.0 + n * 44.0 + 2.0
			_face(f, Rect2(x, 0, 42, 42), col)
			if i == 0 and f.alive:
				draw_rect(Rect2(x, 43, 42, 5), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(x, 43, 42 * f.health / 100.0, 5), col if f.health > 20 else Ui.RED)
			if f == info.get("holder"): _module_icon(Vector2(x + 21, 56), 1.0, Ui.AMBER)
			n += 1
	draw_set_transform(Vector2.ZERO)
	var top := s.y + 64 * h
	var lw := Ui.font("text").get_string_size(tr(info.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
	draw_rect(Rect2(cx - lw / 2, top - 2, lw, 19), Color(0, 0, 0, 0.55))
	Ui.text(self, Vector2(cx, top + 12), tr(info.label), 14, Ui.AMBER if info.phase == MatchRules.Phase.UPLINK else Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER)
	# деньги под радаром
	var my := s.y + (Minimap.BASE * Settings.num("radar_size") + 32 if Settings.flag("minimap") else 30.0)
	draw_rect(Rect2(s.x, my - 21, 132, 27), Color(0, 0, 0, 0.5))
	Ui.text(self, Vector2(s.x + 6, my), "$ %d" % info.money, 24, Color("8fd66b"), HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	if info.phase == MatchRules.Phase.BUY:              # зона закупки: тележка из кубиков
		for q: Array in [[0, 0, 4, 2], [3, 2, 12, 7], [5, 11, 3, 3], [11, 11, 3, 3]]: draw_rect(Rect2(s.x + 108 + q[0], my - 17 + q[1], q[2], q[3]), Color("8fd66b"))
	if info.get("carrier", false):
		_panel(Rect2(s.x, my + 10, 196, 28), 0.5)
		_module_icon(Vector2(s.x + 15, my + 24), 1.0, Ui.AMBER)
		Ui.text(self, Vector2(s.x + 108, my + 30), tr("Модуль связи у тебя"), 16, Ui.AMBER, HORIZONTAL_ALIGNMENT_CENTER)

func _feed(s: Vector4) -> void:
	var y := s.y + 56
	var fn := Ui.font("medium")
	for f in feed:
		var wa := fn.get_string_size(f.a, 0, -1, 16).x
		var wh := 0.0 if f.help == "" else fn.get_string_size(" + " + f.help, 0, -1, 16).x
		var wb := fn.get_string_size(f.b, 0, -1, 16).x
		var ww := 54.0 + (26.0 if f.head else 0.0)
		var tw := wa + wh + wb + ww + 36
		var x := size.x - s.z - tw
		var me: String = arena.player.display_name
		var a := clampf(f.t * 2.0, 0.0, 1.0)
		TouchControls.tile(self, Vector2(x + tw * 0.5, y + 15), Vector2(tw * 0.5, 15), Color(0.02, 0.025, 0.035, 0.72 * a), Color("e0352b", a) if me in [f.a, f.help] else Color(0, 0, 0, 0.0), 2.0)
		if f.b == me: draw_rect(Rect2(x + 4, y + 3, tw - 8, 24), Color(0.55, 0.08, 0.06, 0.5 * a))
		Ui.text(self, Vector2(x + 10, y + 21), f.a, 16, Color(team_color(f.at), a))
		if f.help != "": Ui.text(self, Vector2(x + 10 + wa, y + 21), " + " + f.help, 16, Color(team_color(f.at), a * 0.8))
		_gun(f.w, Vector2(x + 18 + wa + wh, y + 5), 2.5, Color(Ui.MILK, a))
		if f.head: _skull(Vector2(x + 18 + wa + wh + 62, y + 15), 1.6, Color(Ui.MILK, a), true)
		Ui.text(self, Vector2(x + 26 + wa + wh + ww, y + 21), f.b, 16, Color(team_color(f.bt), a))
		y += 34

const SKULL: Array[String] = [".######.", "########", "#..##..#", "#..##..#", "########", ".##..##.", ".######.", ".#.##.#."]
## Череп из кубиков; hole — в голову, с красной полосой выстрела.
func _skull(c: Vector2, u: float, col: Color, hole := false) -> void:
	for y in 8: for x in 8: if SKULL[y][x] == "#": draw_rect(Rect2(c + Vector2(x - 4, y - 4) * u, Vector2(u, u)), col)
	if hole: for i in 7: draw_rect(Rect2(c + Vector2(-9 + i * 2.6, 2.0 - i * 0.7) * u * 0.8, Vector2(2.2, 1.2) * u), Color("e0352b", col.a))

## Модуль связи: коробка с антенной.
func _module_icon(c: Vector2, u: float, col: Color) -> void:
	for q: Array in [[-6, -3, 12, 7], [3, -7, 2, 4]]: draw_rect(Rect2(c + Vector2(q[0], q[1]) * u, Vector2(q[2], q[3]) * u), col)
	draw_rect(Rect2(c + Vector2(-4, -1) * u, Vector2(3, 3) * u), Color(0, 0, 0, 0.6))

## Портрет: у игрока лицо из профиля, у ботов — их модель. Выбывший темнеет и получает череп.
func _face(f: Fighter, r: Rect2, col: Color, tag := true) -> void:
	var look: int = (arena.models[f] as CharacterModel)._look if arena.models.has(f) else 1
	draw_rect(r, Color(col.darkened(0.55), 0.95))
	draw_texture_rect(WeaponModels.icon("face_%d" % look), r.grow(-2), false, Color.WHITE if f.alive or not tag else Color(0.22, 0.22, 0.25))
	if tag and not f.alive: _skull(r.get_center(), r.size.x / 15.0, Color(Ui.MILK, 0.85))
	draw_rect(r, Ui.MILK if f == arena.player else Color(col, 0.9 if f.alive or not tag else 0.3), false, 2.0)

## Итог раунда: цветная плашка со стрелками, лучший боец и факт раунда.
func _win_panel(cx: float) -> void:
	var a := clampf(win.t * 3.0, 0, 1) * clampf((4.6 - win.t) * 5.0, 0, 1)
	var col := team_color(win.team)
	var o := Vector2(cx - 270, 122)
	draw_rect(Rect2(o, Vector2(540, 56)), Color(col.darkened(0.5), 0.94 * a))
	draw_rect(Rect2(o, Vector2(540, 4)), Color(col, a))
	for side: float in [-1.0, 1.0]:
		for k in 2: TouchControls.chevron(self, Vector2(cx + side * (222 + k * 18), o.y + 30), Vector2(-side, 0), 5, Color(col, a * (0.5 + 0.5 * k)))
	Ui.text(self, Vector2(cx, o.y + 42), tr("РАУНД ЗА НАМИ") if win.team == arena.player.team else tr("РАУНД ЗА СОПЕРНИКОМ"), 36, Color(Ui.MILK, a), HORIZONTAL_ALIGNMENT_CENTER, -1, "head")
	draw_rect(Rect2(o + Vector2(0, 58), Vector2(540, 70)), Color(0.03, 0.035, 0.05, 0.86 * a))
	var m: Fighter = win.mvp
	if a > 0.5: _face(m, Rect2(o + Vector2(10, 66), Vector2(54, 54)), col, false)
	Ui.text(self, o + Vector2(78, 90), tr("ЛУЧШИЙ:") + " " + m.display_name, 23, Color(Ui.MILK, a), HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	Ui.text(self, o + Vector2(78, 114), tr(win.why), 16, Color(Ui.AMBER, a))
	Ui.text(self, o + Vector2(528, 90), tr(win.reason), 15, Color(Ui.GREY, a), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(o + Vector2(0, 130), Vector2(540, 28)), Color(0.03, 0.035, 0.05, 0.7 * a))
	Ui.text(self, Vector2(cx, o.y + 150), win.fact, 15, Color(Ui.GREY, a), HORIZONTAL_ALIGNMENT_CENTER)

## Кто выбил: портрет, остаток здоровья, ствол, урон в обе стороны.
func _killer_card(cx: float, bottom: float) -> void:
	var k := killer
	var f: Fighter = k.f
	var col := team_color(f.team)
	var o := Vector2(cx - 260, bottom - 196)
	TouchControls.tile(self, o + Vector2(260, 60), Vector2(260, 60), Color(0.03, 0.035, 0.05, 0.9), Color(col, 0.7))
	_face(f, Rect2(o + Vector2(14, 16), Vector2(78, 78)), col, false)
	draw_rect(Rect2(o + Vector2(14, 97), Vector2(78, 7)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(o + Vector2(14, 97), Vector2(78 * k.hp / 100.0, 7)), col)
	Ui.text(self, o + Vector2(108, 36), tr("Тебя убил"), 15, Ui.GREY)
	Ui.text(self, o + Vector2(108, 64), f.display_name, 27, col, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	Ui.text(self, o + Vector2(108, 86), tr("Осталось здоровья: %d") % k.hp, 14, Ui.MILK)
	_gun(k.w, o + Vector2(388, 12), 6.2, Ui.MILK)
	if k.head: _skull(o + Vector2(362, 36), 2.4, Ui.MILK, true)
	Ui.text(self, o + Vector2(506, 74), tr(Gear.title(k.w)), 18, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
	Ui.text(self, o + Vector2(506, 90), tr("Ты нанёс: %d, попаданий %d") % k.given, 13, Color("8fd66b"), HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(self, o + Vector2(506, 107), tr("Получил: %d, попаданий %d") % k.taken, 13, Ui.RED, HORIZONTAL_ALIGNMENT_RIGHT)

func _spectate_card(f: Fighter, cx: float, bottom: float) -> void:
	var col := team_color(f.team)
	var o := Vector2(cx - 190, bottom - 92)
	TouchControls.tile(self, o + Vector2(190, 40), Vector2(190, 40), Color(0.03, 0.035, 0.05, 0.86), Color(col, 0.6))
	_face(f, Rect2(o + Vector2(12, 11), Vector2(58, 58)), col, false)
	Ui.text(self, o + Vector2(84, 30), tr("Наблюдение"), 13, Ui.GREY)
	Ui.text(self, o + Vector2(84, 56), f.display_name, 24, col, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	draw_rect(Rect2(o + Vector2(84, 63), Vector2(150, 6)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(o + Vector2(84, 63), Vector2(1.5 * f.health, 6)), col if f.health > 20 else Ui.RED)
	_gun(f.weapon().data.id, o + Vector2(256, 16), 6.0, Ui.MILK)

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
