class_name MainMenu extends Control
## Главное меню поверх живой сцены.
signal play_range(weapon: String)
signal play_match
var scene: MenuScene
var _pages: Dictionary = {}
var _tabs: Dictionary = {}
var _page := ""
var _tw: Tween
var _touch: Control
var _nick: Label

func _ready() -> void:
	theme = Ui.theme()
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	var s := Ui.safe(self)
	var l := maxf(s.x + 24, 82)
	var r := maxf(s.z + 24, 63)
	_shade(Color(Ui.GRAPHITE, 0.94), Vector2.ZERO, Vector2(1, 0), PRESET_LEFT_WIDE, Vector2(660, 0))
	_shade(Color(Ui.GRAPHITE, 0.8), Vector2.ZERO, Vector2(0, 1), PRESET_TOP_WIDE, Vector2(0, 150))
	_touch = Control.new()
	_touch.mouse_filter = MOUSE_FILTER_STOP
	_touch.gui_input.connect(func(e: InputEvent) -> void: scene.hero_input(e))
	add_child(Ui.full(_touch))
	var top := Ui.hbox(0)
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_left = l + 11
	top.offset_right = -r
	top.offset_top = maxf(s.y, 30)
	top.offset_bottom = top.offset_top + 54
	top.add_child(MenuLogo.new())
	top.add_child(_gap(40))
	for n: String in ["ИГРАТЬ", "АРСЕНАЛ", "ПРОФИЛЬ"]:
		var b := Ui.button(n, func() -> void: show_page(n), false, 32, 54)
		b.add_theme_font_override("font", Ui.font("head"))
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		top.add_child(b)
		top.add_child(_gap(38))
		_tabs[n] = b
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	sp.mouse_filter = MOUSE_FILTER_IGNORE
	top.add_child(sp)
	_line(top)
	var ava := TextureRect.new()
	ava.texture = load("res://assets/icons/avatar.png")
	ava.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ava.custom_minimum_size = Vector2(43, 43)
	ava.size_flags_vertical = SIZE_SHRINK_CENTER
	ava.mouse_filter = MOUSE_FILTER_IGNORE
	ava.draw.connect(func() -> void: ava.draw_rect(Rect2(Vector2.ZERO, ava.size), Color(Ui.MILK, 0.8), false, 1.5))
	top.add_child(ava)
	top.add_child(_gap(16))
	_nick = Ui.label(Settings.nick, 34, Ui.MILK, "head")
	_nick.size_flags_vertical = SIZE_SHRINK_CENTER
	top.add_child(_nick)
	top.add_child(_gap(26))
	_line(top)
	var gear := Ui.button("", open_settings, false, 22, 46)
	gear.custom_minimum_size = Vector2(46, 46)
	gear.size_flags_vertical = SIZE_SHRINK_CENTER
	gear.draw.connect(func() -> void:
		var c := gear.size * 0.5
		for a in 4: gear.draw_set_transform(c, a * PI / 4); gear.draw_rect(Rect2(-2.8, -11.5, 5.6, 23), Ui.MILK)
		gear.draw_set_transform(c, 0)
		gear.draw_circle(Vector2.ZERO, 8.2, Ui.MILK)
		gear.draw_circle(Vector2.ZERO, 3.6, Color("0d1017")))
	top.add_child(gear)
	_pages["ИГРАТЬ"] = _play_page(l)
	_pages["АРСЕНАЛ"] = ArsenalPage.new()
	(_pages["АРСЕНАЛ"] as ArsenalPage).menu = self
	_pages["ПРОФИЛЬ"] = _profile_page(l, r)
	for p: Control in _pages.values():
		p.visible = false
		add_child(p)
	show_page("ИГРАТЬ")

func open_settings() -> void:
	var p := SettingsPanel.new()
	p.closed.connect(func() -> void: _nick.text = Settings.nick)
	add_child(p)

func _gap(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c

func _line(top: Control) -> void:
	var c := ColorRect.new()
	c.color = Color(Ui.MILK, 0.32)
	c.custom_minimum_size = Vector2(1.5, 38)
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	top.add_child(c)
	top.add_child(_gap(18))

func _shade(c: Color, from: Vector2, to: Vector2, side: int, size_: Vector2) -> void:
	var t := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, c)
	g.gradient.set_color(1, Color(c, 0.0))
	g.fill_from = from
	g.fill_to = to
	t.texture = g
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	t.set_anchors_and_offsets_preset(side)
	if size_.x > 0: t.offset_right = size_.x
	else: t.offset_bottom = size_.y

## Раскладка повторяет образец 1672 × 941 в масштабе экрана 720.
func _play_page(l: float) -> Control:
	var p := Control.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.set_anchors_preset(PRESET_CENTER_LEFT)
	var at := func(c: Control, x: float, y: float, w: float, h: float) -> void:
		p.add_child(c)
		c.position = Vector2(l + x, y - 360)
		c.size = Vector2(w, h)
	at.call(Ui.label("ГЛАВНАЯ", 62, Ui.MILK, "head"), 7, 144, 350, 74)
	at.call(Ui.label("Волнорез   /   5 × 5", 19, Color("b9bcc2")), 8, 208, 350, 30)
	var go := Ui.button("", func() -> void: play_match.emit(), true, 40, 81)
	go.draw.connect(func() -> void:
		Ui.text(go, Vector2(29, 55), tr("МАТЧ С БОТАМИ"), 43, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
		var x := go.size.x - 54
		go.draw_line(Vector2(x, 40.5), Vector2(x + 33, 40.5), Ui.MILK, 2.5)
		go.draw_polyline(PackedVector2Array([Vector2(x + 22, 29), Vector2(x + 33.5, 40.5), Vector2(x + 22, 52)]), Ui.MILK, 2.5))
	at.call(go, 0, 272, 351, 81)
	var rg := Ui.button("", func() -> void: play_range.emit("rif"), false, 30, 86)
	rg.draw.connect(func() -> void:
		var c := Vector2(37, 43)
		rg.draw_arc(c, 15.5, 0, TAU, 40, Ui.MILK, 2.2, true)
		for a in 4:
			var d := Vector2.from_angle(a * PI / 2)
			rg.draw_line(c + d * 9, c + d * 21.5, Ui.MILK, 2.2)
		rg.draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), Ui.MILK)
		Ui.text(rg, Vector2(70, 55), tr("ПОЛИГОН"), 32, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head"))
	at.call(rg, 0, 368, 171, 86)
	var ar := Ui.button("", func() -> void: show_page("АРСЕНАЛ"), false, 30, 86)
	ar.draw.connect(func() -> void:
		var c := Vector2(37, 43)
		var q := [c + Vector2(0, -20), c + Vector2(19, -11), c + Vector2(19, 11), c + Vector2(0, 20), c + Vector2(-19, 11), c + Vector2(-19, -11)]
		for i in 6: ar.draw_line(q[i], q[(i + 1) % 6], Ui.MILK, 2.2, true)
		for i: int in [1, 3, 5]: ar.draw_line(c + Vector2(0, -2), q[i], Ui.MILK, 2.2, true)
		for i in 2:
			ar.draw_line(c + Vector2(-13 + i * 6, -5.5 + i * 2.8), c + Vector2(-13 + i * 6, 12 + i * 2.8), Ui.MILK, 2.0)
			ar.draw_line(c + Vector2(-9.5 + i * 7, -14.5 - i * 3), c + Vector2(6 + i * 7, -6.5 - i * 3), Ui.MILK, 2.0)
		Ui.text(ar, Vector2(70, 55), tr("АРСЕНАЛ"), 32, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head"))
	at.call(ar, 180, 368, 171, 86)
	var map := Button.new()
	map.focus_mode = FOCUS_NONE
	map.clip_contents = true
	for st: String in ["normal", "hover", "pressed", "hover_pressed"]: map.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	map.pressed.connect(func() -> void:
		Sfx.ui()
		play_match.emit())
	map.draw.connect(func() -> void:
		var t := WeaponModels.icon("map_breakwater")
		map.draw_texture_rect(t, Rect2(Vector2.ZERO, map.size), false, Color.WHITE if not map.is_pressed() else Color(1.15, 1.15, 1.15))
		for i in 12: map.draw_rect(Rect2(0, map.size.y - 60 + i * 5, map.size.x, 5), Color(0.02, 0.03, 0.05, i * 0.055))
		map.draw_rect(Rect2(Vector2.ZERO, map.size), Color(0.8, 0.88, 0.95, 0.75), false, 1.5)
		Ui.text(map, Vector2(16, map.size.y - 15), tr("ВОЛНОРЕЗ"), 32, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head"))
	at.call(map, 0, 469, 351, 197)
	return p

func _profile_page(l: float, r: float) -> Control:
	var p := PanelContainer.new()
	p.set_anchors_preset(PRESET_LEFT_WIDE)
	p.offset_left = l
	p.offset_right = 760
	p.offset_top = 112
	p.offset_bottom = -32
	var v := Ui.vbox(10)
	p.add_child(v)
	v.add_child(Ui.label("ПРОФИЛЬ", 54, Ui.MILK, "head"))
	var row := Ui.hbox(12)
	v.add_child(row)
	var nl := Ui.label("Позывной", 20, Ui.GREY)
	nl.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(nl)
	var ed := LineEdit.new()
	ed.text = Settings.nick
	ed.max_length = 12
	ed.custom_minimum_size = Vector2(240, 48)
	ed.add_theme_font_size_override("font_size", 22)
	ed.text_changed.connect(func(t: String) -> void:
		Settings.set_nick(t)
		_nick.text = Settings.nick)
	ed.text_submitted.connect(func(_t: String) -> void: ed.release_focus())
	row.add_child(ed)
	var ms: Array = Settings.matches
	if ms.is_empty():
		v.add_child(Ui.label("Сыгранных матчей пока нет", 20, Ui.GREY))
		return p
	var shots := 0
	var hits := 0
	var wins := 0
	for m: Dictionary in ms:
		shots += int(m.get("shots", 0))
		hits += int(m.get("hits", 0))
		if m.get("won", 0) == 1: wins += 1
	v.add_child(Ui.label(tr("Матчей: %d   Побед: %d   Точность: %d%%") % [ms.size(), wins, 100 * hits / maxi(shots, 1)], 20, Ui.TEAL, "medium"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(sc)
	var list := Ui.vbox(6)
	sc.add_child(list)
	for m: Dictionary in ms:
		var res: String = tr(["Поражение", "Победа", "Ничья"][clampi(int(m.get("won", 0)), 0, 2)])
		list.add_child(Ui.label("%s   %s   %s   %d / %d   %d%%" % [m.get("date", ""), res, m.get("score", ""), int(m.get("kills", 0)), int(m.get("deaths", 0)), 100 * int(m.get("hits", 0)) / maxi(int(m.get("shots", 0)), 1)], 19))
	return p

func show_page(n: String) -> void:
	if n == _page: return
	_page = n
	for k: String in _tabs:
		var sb := Ui.box(Color(0, 0, 0, 0), 2, Color(0, 0, 0, 0))
		if k == n: sb.under = Ui.MILK
		for st: String in ["normal", "hover", "pressed", "hover_pressed"]: _tabs[k].add_theme_stylebox_override(st, sb)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]: _tabs[k].add_theme_color_override(c, Ui.MILK if k == n else Color("a9acb2"))
	for k: String in _pages: _pages[k].visible = k == n
	_touch.visible = n != "АРСЕНАЛ"
	if _tw: _tw.kill()
	var p: Control = _pages[n]
	p.modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(p, "modulate:a", 1.0, 0.16)
	if scene: scene.focus_arsenal(n == "АРСЕНАЛ")
	if n == "АРСЕНАЛ": (p as ArsenalPage).refresh()
