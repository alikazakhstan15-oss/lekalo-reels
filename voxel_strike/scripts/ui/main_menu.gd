class_name MainMenu extends Control
## Главное меню поверх живой сцены.
signal play_range(weapon: String)
signal play_match
var scene: MenuScene
var _pages: Dictionary = {}
var _tabs: Dictionary = {}
var _page := ""
var _tw: Tween

func _ready() -> void:
	theme = Ui.theme()
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	var s := Ui.safe(self)
	var l := maxf(s.x, 48)
	var r := maxf(s.z, 48)
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(Ui.GRAPHITE, 0.86))
	g.gradient.set_color(1, Color(Ui.GRAPHITE, 0.0))
	g.fill_to = Vector2(1, 0)
	shade.texture = g
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	shade.offset_right = 700
	var logo := MenuLogo.new()
	add_child(logo)
	logo.position = Vector2(l, maxf(s.y, 20))
	var tabs := Ui.hbox(6)
	add_child(tabs)
	tabs.set_anchors_preset(PRESET_TOP_RIGHT)
	tabs.grow_horizontal = GROW_DIRECTION_BEGIN
	tabs.offset_right = -r
	tabs.offset_left = -r
	tabs.offset_top = maxf(s.y, 16)
	for n: String in ["Играть", "Арсенал", "Профиль"]:
		var b := Ui.button(n, func() -> void: show_page(n), false, 22, 54)
		tabs.add_child(b)
		_tabs[n] = b
	var gear := Ui.button("", func() -> void: add_child(SettingsPanel.new()), false, 22, 54)
	gear.custom_minimum_size.x = 58
	gear.draw.connect(func() -> void:
		var c := gear.size * 0.5
		for a in 4: gear.draw_set_transform(c, a * PI / 4); gear.draw_rect(Rect2(-3.5, -14, 7, 28), Ui.MILK)
		gear.draw_set_transform(c, 0)
		gear.draw_rect(Rect2(-9, -9, 18, 18), Ui.MILK)
		gear.draw_rect(Rect2(-4, -4, 8, 8), Ui.GRAPHITE))
	tabs.add_child(gear)
	_pages["Играть"] = _play_page(l)
	_pages["Арсенал"] = ArsenalPage.new()
	(_pages["Арсенал"] as ArsenalPage).menu = self
	_pages["Профиль"] = _profile_page(l, r)
	for p: Control in _pages.values():
		p.visible = false
		add_child(p)
	show_page("Играть")

func _play_page(l: float) -> Control:
	var v := Ui.vbox(6)
	v.set_anchors_preset(PRESET_CENTER_LEFT)
	v.grow_vertical = GROW_DIRECTION_BOTH
	v.offset_left = l
	v.offset_top = 30
	v.offset_bottom = 30
	v.custom_minimum_size.x = 420
	v.add_child(Ui.label("5 × 5   /   ПЕРЕХВАТ", 20, Ui.TEAL, "medium"))
	var big := Ui.label("ВОЛНОРЕЗ", 64, Ui.MILK, "head")
	v.add_child(big)
	v.add_child(Ui.label("Матч с ботами", 20, Ui.GREY))
	var ch := OptionRows.choice(Settings.DEF.difficulty[1], Settings.idx("difficulty"), func(i: int) -> void: Settings.put("difficulty", i))
	ch.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_child(ch)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	v.add_child(gap)
	v.add_child(Ui.button("В БОЙ", func() -> void: play_match.emit(), true, 34, 76))
	v.add_child(Ui.button("ПОЛИГОН", func() -> void: play_range.emit("rif"), false, 24, 62))
	return v

func _profile_page(l: float, r: float) -> Control:
	var p := PanelContainer.new()
	p.set_anchors_preset(PRESET_LEFT_WIDE)
	p.offset_left = l
	p.offset_right = 760
	p.offset_top = 100
	p.offset_bottom = -32
	var v := Ui.vbox(10)
	p.add_child(v)
	v.add_child(Ui.label("ПРОФИЛЬ", 40, Ui.MILK, "head"))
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
	for k: String in _tabs: Ui.mark_selected(_tabs[k], k == n)
	for k: String in _pages: _pages[k].visible = k == n
	if _tw: _tw.kill()
	var p: Control = _pages[n]
	p.modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(p, "modulate:a", 1.0, 0.16)
	if scene: scene.focus_arsenal(n == "Арсенал")
	if n == "Арсенал": (p as ArsenalPage).refresh()
