class_name ProfilePage extends Control
## Профиль: вся статистика матчей на этом телефоне. Считается из сыгранного, ничего не придумано.
signal nick_changed
const PANEL := Color(0.035, 0.042, 0.062, 0.86)
const GOOD := Color("4a8fbd")
const BAD := Color("d9775f")
var _l := 82.0
var _r := 63.0
var _tab := 0
var _btns: Array[Button] = []
var _over: Control
var _scroll: ScrollContainer
var _list: VBoxContainer
var _reset: Button
var _sure := false
var _sel := 0                       ## выбранный столбец графика, 0 — последний матч

func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_PASS
	var s := Ui.safe(self)
	_l = maxf(s.x + 24, 82)
	_r = maxf(s.z + 24, 63)
	var ed := LineEdit.new()
	ed.text = Settings.nick
	ed.max_length = 12
	ed.add_theme_font_override("font", Ui.font("head"))
	ed.add_theme_font_size_override("font_size", 34)
	ed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ed)
	ed.position = Vector2(_l + 18, 288)
	ed.size = Vector2(244, 50)
	ed.text_changed.connect(func(t: String) -> void:
		Settings.set_nick(t)
		nick_changed.emit())
	ed.text_submitted.connect(func(_t: String) -> void: ed.release_focus())
	var idb := Ui.button("", Callable(), false, 15, 34)
	idb.text = "ID  " + Settings.pid
	idb.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Settings.pid)
		idb.text = tr("Скопировано")
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(idb): idb.text = "ID  " + Settings.pid)
	idb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(idb)
	idb.position = Vector2(_l + 18, 342)
	idb.size = Vector2(244, 34)
	var h := Ui.hbox(8)
	add_child(h)
	h.position = Vector2(_l + 300, 112)
	for i in 3:
		var b := Ui.button(["Обзор", "Оружие", "Матчи"][i], func() -> void: show_tab(i), false, 19, 44)
		b.custom_minimum_size.x = 130
		h.add_child(b)
		_btns.append(b)
	_reset = Ui.button("Сбросить статистику", func() -> void:
		if _sure: Settings.reset_stats()
		_sure = not _sure
		refresh(), false, 15, 38)
	add_child(_reset)
	_reset.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_reset.offset_left = _l + 18
	_reset.offset_right = _l + 262
	_reset.offset_top = -66
	_reset.offset_bottom = -28
	_over = Control.new()
	_over.mouse_filter = MOUSE_FILTER_STOP
	_over.draw.connect(_draw_over)
	_over.gui_input.connect(_tap)
	add_child(_over)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	for c: Control in [_over, _scroll]:
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		c.offset_left = _l + 300
		c.offset_right = -_r
		c.offset_top = 166
		c.offset_bottom = -20
	_list = Ui.vbox(6)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	visibility_changed.connect(func() -> void: if visible:
		_sure = false
		refresh())
	show_tab(0)

func show_tab(i: int) -> void:
	_tab = i
	refresh()

func refresh() -> void:
	for i in 3: Ui.mark_selected(_btns[i], i == _tab)
	_over.visible = _tab == 0
	_scroll.visible = _tab != 0
	_scroll.scroll_vertical = 0
	_reset.visible = Settings.career.all.matches > 0
	_reset.text = "Точно сбросить?" if _sure else "Сбросить статистику"
	for c in _list.get_children(): c.queue_free()
	if _tab == 1: _guns()
	elif _tab == 2: _games()
	queue_redraw()
	_over.queue_redraw()

func num(x: float) -> String: return ("%.2f" % x).replace(".", "," if Settings.idx("lang") == 0 else ".")

static func favourite() -> String:
	var g: Dictionary = Settings.career.guns
	var best := ""
	for id: String in g: if int(g[id].get("kills", 0)) > (int(g[best].kills) if best != "" else 0): best = id
	return best

# ---------- карточка бойца ----------
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.GRAPHITE, 0.68))
	var a: Dictionary = Settings.career.all
	var box := Rect2(_l, 112, 280, size.y - 132)
	draw_rect(box, PANEL)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 4)), GOOD)
	draw_rect(box, Ui.EDGE, false, 1.0)
	var x := box.position.x
	var cx := box.get_center().x
	var av := Rect2(cx - 72, 132, 144, 144)
	draw_texture_rect(load("res://assets/icons/avatar.png"), av, false)
	draw_rect(av, Color(Ui.MILK, 0.8), false, 2.0)
	Ui.text(self, Vector2(cx, 396), tr("Вахта: уровень %d   %d / %d") % Settings.level(), 14, Ui.GREY, HORIZONTAL_ALIGNMENT_CENTER)
	# победы: одна полоса из частей, подписи рядом
	var n := int(a.matches)
	Ui.text(self, Vector2(x + 18, 424), tr("Матчи"), 16, Ui.GREY)
	Ui.text(self, Vector2(x + 262, 426), str(n), 28, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
	var bx := x + 18
	draw_rect(Rect2(bx, 434, 244, 12), Color(1, 1, 1, 0.08))
	var parts := [["wins", GOOD, "Победы"], ["losses", BAD, "Поражения"], ["draws", Color("8d949e"), "Ничьи"], ["left", Color("565d68"), "Прерваны"]]
	for p: Array in parts:
		if n == 0: break
		var w := 244.0 * int(a[p[0]]) / n
		if w > 0: draw_rect(Rect2(bx, 434, maxf(w - 2, 2), 12), p[1])
		bx += w
	for i in 4:
		var q := Vector2(x + 18 + (i % 2) * 126, 468 + (i / 2) * 24)
		draw_rect(Rect2(q + Vector2(0, -11), Vector2(10, 10)), parts[i][1])
		Ui.text(self, q + Vector2(16, 0), "%s  %d" % [tr(parts[i][2]), a[parts[i][0]]], 14, Ui.MILK)
	var f := favourite()
	Ui.text(self, Vector2(x + 18, 528), tr("Любимое оружие"), 16, Ui.GREY)
	if f == "":
		Ui.text(self, Vector2(x + 18, 554), "—", 22, Ui.MILK)
		return
	var t := WeaponModels.icon(f)
	var k := minf(150.0 / t.get_width(), 56.0 / t.get_height())
	draw_texture_rect(t, Rect2(Vector2(x + 18, 538), t.get_size() * k), false)
	Ui.text(self, Vector2(x + 262, 560), tr(WeaponData.get_by_id(f).title), 22, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
	Ui.text(self, Vector2(x + 262, 582), tr("Убийств: %d") % Settings.career.guns[f].kills, 14, Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT)

# ---------- обзор ----------
func _draw_over() -> void:
	var o := _over
	var a: Dictionary = Settings.career.all
	var c: Dictionary = Settings.career.full
	var w := o.size.x
	var some := int(a.matches) > 0
	var full := int(c.get("rounds", 0)) > 0
	var tw := (w - 36) / 4
	var tiles := [
		["К/Д", num(MatchStats.kd(a)) if some else "—", tr("%d убийств / %d смертей") % [a.kills, a.deaths]],
		["РЕЙТИНГ", num(MatchStats.rating(c)) if full else "—", tr("1,00 — средний боец")],
		["В ГОЛОВУ", "%d%%" % MatchStats.share(c.heads, c.kills) if full and c.kills > 0 else "—", tr("%d из %d убийств") % [c.get("heads", 0), c.get("kills", 0)]],
		["УРОН ЗА РАУНД", str(roundi(MatchStats.per_round(c, "damage"))) if full else "—", tr("%d раундов") % c.get("rounds", 0)]]
	for i in 4:
		var r := Rect2(i * (tw + 12), 0, tw, 124)
		o.draw_rect(r, PANEL)
		o.draw_rect(r, Ui.EDGE, false, 1.0)
		if i == 0: o.draw_rect(Rect2(r.position, Vector2(tw, 4)), GOOD)
		Ui.text(o, r.position + Vector2(16, 29), tr(tiles[i][0]), 16, Ui.GREY)
		Ui.text(o, r.position + Vector2(16, 86), tiles[i][1], 56, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
		Ui.text(o, r.position + Vector2(16, 110), tiles[i][2], 13, Ui.GREY)
	_chart(Rect2(0, 136, w, 176))
	var acc := "%d%%" % MatchStats.share(a.hits, a.shots) if a.shots > 0 else "—"
	var dash := func(v: String) -> String: return v if full else "—"
	var h := int(c.get("time", 0)) / 60
	var cells := [
		["Убийства", str(a.kills)], ["Смерти", str(a.deaths)], ["Помощь", dash.call(str(c.get("assists", 0)))], ["Точность", acc],
		["Убийств за раунд", dash.call(num(MatchStats.per_round(c, "kills")))], ["Смертей за раунд", dash.call(num(MatchStats.per_round(c, "deaths")))], ["KAST", dash.call("%d%%" % roundi(100 * MatchStats.per_round(c, "kast")))], ["Победы", "%d%%" % MatchStats.share(a.wins, a.matches - a.left) if a.matches - a.left > 0 else "—"],
		["Лучший в раунде", dash.call(str(c.get("mvp", 0)))], ["Первые убийства", dash.call(str(c.get("first", 0)))], ["Запуски / откл.", dash.call("%d / %d" % [c.get("plants", 0), c.get("defuses", 0)])], ["Весь урон", dash.call(str(c.get("damage", 0)))],
		["2 / 3 за раунд", dash.call("%d / %d" % [c.get("k2", 0), c.get("k3", 0)])], ["4 / 5 за раунд", dash.call("%d / %d" % [c.get("k4", 0), c.get("k5", 0)])], ["Серия побед", "%d" % a.top_streak if some else "—"], ["В бою", dash.call(tr("%d ч %d мин") % [h / 60, h % 60])]]
	var y := 324.0
	var ch := minf(54.0, (o.size.y - y - 18) / 4)
	for i in cells.size():
		var r := Rect2((i % 4) * (tw + 12), y + (i / 4) * (ch + 6), tw, ch)
		o.draw_rect(r, Color(0.035, 0.042, 0.062, 0.78))
		Ui.text(o, r.position + Vector2(12, ch * 0.5 + 5), tr(cells[i][0]), 14, Ui.GREY)
		Ui.text(o, Vector2(r.end.x - 12, r.position.y + ch * 0.5 + 9), cells[i][1], 25, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")

func _bars_rect() -> Rect2: return Rect2(50, 176, _over.size.x - 66, 104)

## К/Д по матчам: столбцы растут от линии 1,00. Касание показывает сам матч.
func _chart(r: Rect2) -> void:
	var o := _over
	o.draw_rect(r, PANEL)
	o.draw_rect(r, Ui.EDGE, false, 1.0)
	var ms: Array = Settings.matches.slice(0, 20)
	Ui.text(o, r.position + Vector2(16, 26), tr("К/Д ПО МАТЧАМ"), 16, Ui.GREY)
	if ms.is_empty():
		Ui.text(o, r.get_center() + Vector2(0, 8), tr("Сыграй матч с ботами — статистика появится здесь"), 19, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var b := _bars_rect()
	# шкала отношений: 2,00 и 0,50 стоят на равном расстоянии от 1,00
	var at := func(v: float) -> float: return b.end.y - b.size.y * (log(clampf(v, 0.25, 5.0)) - log(0.25)) / (log(5.0) - log(0.25))
	for v: float in [0.5, 1.0, 2.0, 4.0]:
		o.draw_line(Vector2(b.position.x, at.call(v)), Vector2(b.end.x, at.call(v)), Color(1, 1, 1, 0.34 if v == 1.0 else 0.09), 1.0)
		Ui.text(o, Vector2(b.position.x - 8, at.call(v) + 5), num(v).left(3) if v < 1.0 else str(int(v)), 13, Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT)
	var step := b.size.x / 20.0
	for i in ms.size():
		var kd := MatchStats.kd(ms[i])
		var x := b.position.x + (ms.size() - 1 - i) * step
		var y0: float = at.call(1.0)
		var y1: float = at.call(kd)
		if i == _sel: o.draw_rect(Rect2(x, b.position.y - 4, step, b.size.y + 8), Color(1, 1, 1, 0.08))
		o.draw_rect(Rect2(x + step * 0.5 - 9, minf(y0, y1), 18, maxf(absf(y1 - y0), 3.0)), GOOD if kd >= 1.0 else BAD)
	var m: Dictionary = ms[mini(_sel, ms.size() - 1)]
	Ui.text(o, r.position + Vector2(r.size.x - 16, 26), "%s   %s %s   %d / %d   %s %s" % [m.get("date", ""), tr(_result(m)), m.get("score", ""), m.get("kills", 0), m.get("deaths", 0), tr("К/Д"), num(MatchStats.kd(m))], 15, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(o, Vector2(b.position.x, r.end.y - 11), tr("Слева старые матчи, справа новые. Коснись столбца"), 12, Ui.GREY)

func _tap(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed): return
	var b := _bars_rect()
	if not b.grow(14).has_point(e.position): return
	var n := mini(Settings.matches.size(), 20)
	var i := n - 1 - int((e.position.x - b.position.x) / (b.size.x / 20.0))
	if i >= 0 and i < n:
		_sel = i
		Sfx.ui()
		_over.queue_redraw()

static func _result(m: Dictionary) -> String: return ["Поражение", "Победа", "Ничья", "Прерван"][clampi(int(m.get("won", 0)), 0, 3)]

# ---------- таблицы ----------
func _row(h: float, paint: Callable) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = MOUSE_FILTER_PASS
	c.draw.connect(func() -> void: paint.call(c))
	_list.add_child(c)

func _head(cols: Array) -> void:
	_row(28, func(c: Control) -> void:
		for q: Array in cols: Ui.text(c, Vector2(c.size.x * q[1], 20), tr(q[0]), 14, Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT if q[1] > 0.3 else HORIZONTAL_ALIGNMENT_LEFT))

func _empty() -> void: _list.add_child(Ui.label("Сыграй матч с ботами — статистика появится здесь", 20, Ui.GREY))

func _guns() -> void:
	var g: Dictionary = Settings.career.guns
	if g.is_empty(): return _empty()
	var ids := g.keys().filter(func(id: String) -> bool: return id in WeaponData.ORDER)
	ids.sort_custom(func(a: String, b: String) -> bool: return [g[a].kills, g[a].damage] > [g[b].kills, g[b].damage])
	_head([["Оружие", 0.02], ["Убийства", 0.56], ["В голову", 0.7], ["Точность", 0.84], ["Урон", 0.98]])
	var top := maxf(1.0, g[ids[0]].kills)
	for id: String in ids:
		var s: Dictionary = g[id]
		_row(62, func(c: Control) -> void:
			c.draw_rect(Rect2(Vector2.ZERO, c.size), PANEL)
			c.draw_rect(Rect2(0, c.size.y - 4, c.size.x * s.kills / top, 4), GOOD)
			var t := WeaponModels.icon(id)
			var k := minf(110.0 / t.get_width(), 42.0 / t.get_height())
			c.draw_texture_rect(t, Rect2(Vector2(c.size.x * 0.02 + 55, 29) - t.get_size() * k * 0.5, t.get_size() * k), false)
			Ui.text(c, Vector2(c.size.x * 0.02 + 130, 39), tr(WeaponData.get_by_id(id).title), 26, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
			for q: Array in [[str(s.kills), 0.56], ["%d%%" % MatchStats.share(s.heads, s.kills) if s.kills > 0 else "—", 0.7], ["%d%%" % MatchStats.share(s.hits, s.shots) if s.shots > 0 else "—", 0.84], [str(s.damage), 0.98]]: Ui.text(c, Vector2(c.size.x * q[1], 39), q[0], 25, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head"))

func _games() -> void:
	if Settings.matches.is_empty(): return _empty()
	_head([["Матч", 0.02], ["Счёт", 0.36], ["У / С / П", 0.5], ["К/Д", 0.6], ["В голову", 0.73], ["Урон за раунд", 0.87], ["Рейтинг", 0.98]])
	for m: Dictionary in Settings.matches:
		_row(54, func(c: Control) -> void:
			c.draw_rect(Rect2(Vector2.ZERO, c.size), PANEL)
			c.draw_rect(Rect2(0, 0, 5, c.size.y), [BAD, GOOD, Color("8d949e"), Color("565d68")][clampi(int(m.get("won", 0)), 0, 3)])
			Ui.text(c, Vector2(c.size.x * 0.02, 25), tr(_result(m)), 20, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
			Ui.text(c, Vector2(c.size.x * 0.02, 44), "%s   %s" % [m.get("date", ""), tr(m.get("map", "Волнорез"))], 13, Ui.GREY)
			var f: bool = m.get("full", false)
			for q: Array in [[m.get("score", ""), 0.36], ["%d / %d / %s" % [m.get("kills", 0), m.get("deaths", 0), str(m.assists) if f else "—"], 0.5], [num(MatchStats.kd(m)), 0.6], ["%d%%" % MatchStats.share(m.heads, m.kills) if f and m.kills > 0 else "—", 0.73], [str(roundi(MatchStats.per_round(m, "damage"))) if f else "—", 0.87], [num(MatchStats.rating(m)) if f and m.rounds > 0 else "—", 0.98]]: Ui.text(c, Vector2(c.size.x * q[1], 35), q[0], 23, Ui.MILK, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head"))
