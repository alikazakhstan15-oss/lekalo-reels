class_name ArsenalPage extends Control
## Арсенал: живая модель, характеристики полосами, лента всех стволов внизу.
const BARS := [["Урон", "damage"], ["Темп", "rate"], ["Точность", "accuracy"], ["Мобильность", "speed"]]
var menu: MainMenu
var id := "rif"
var _btns: Dictionary = {}
var _info: Label
var _kind: Label
var _title: Label
var _bars: Control
var _ribbon: ScrollContainer
var _skins: Array[Button] = []
var _level: Label
var _try := ""

func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_PASS
	var s := Ui.safe(self)
	var l := maxf(s.x + 24, 82)
	var v := Ui.vbox(6)
	add_child(v)
	v.position = Vector2(l, 112)
	v.custom_minimum_size.x = 340
	_title = Ui.label("", 66, Ui.MILK, "head")
	_title.add_theme_constant_override("line_spacing", 0)
	v.add_child(_title)
	_kind = Ui.label("", 19, Color("b9bcc2"))
	v.add_child(_kind)
	_bars = Control.new()
	_bars.custom_minimum_size = Vector2(340, 132)
	_bars.mouse_filter = MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	v.add_child(_bars)
	_info = Ui.label("", 18, Ui.GREY)
	v.add_child(_info)
	var h := Ui.hbox(9)
	v.add_child(h)
	for b: Button in [Ui.button("Испытать", func() -> void: menu.play_range.emit(id), true, 30, 62), Ui.button("Осмотреть", func() -> void: menu.scene.inspect(), false, 20, 62)]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	var box := Ui.vbox(6)                       # расцветки справа: касание примеряет, открытая сразу ставится
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	box.grow_horizontal = GROW_DIRECTION_BEGIN
	box.offset_right = -maxf(s.z + 24, 63)
	box.offset_left = box.offset_right - 236
	box.offset_top = 104
	_level = Ui.label("", 16, Ui.AMBER)
	box.add_child(_level)
	for q: Array in Skins.LIST:
		var b := Ui.button("", func() -> void:
			_try = q[0]
			if Settings.level()[0] >= q[2]:
				Settings.skins[id] = q[0]
				Settings.save()
			menu.scene.paint(_try)
			_mark(), false, 18, 50)
		b.draw.connect(func() -> void:
			var open: bool = Settings.level()[0] >= q[2]
			if q[0] == "": b.draw_rect(Rect2(9, 9, 32, 32), Color("59616b"))
			else: b.draw_texture_rect(WeaponModels.icon("../textures/skin_" + q[0]), Rect2(9, 9, 32, 32), false)
			Ui.text(b, Vector2(52, 24 if not open else 32), tr(q[1]), 19, Ui.MILK if open else Ui.GREY, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
			if not open: Ui.text(b, Vector2(52, 41), tr("Откроется на уровне %d") % q[2], 12, Ui.GREY))
		box.add_child(b)
		_skins.append(b)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(sc)
	_ribbon = sc
	sc.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	sc.offset_left = l
	sc.offset_right = -maxf(s.z + 24, 63)
	sc.offset_top = -148
	sc.offset_bottom = -32
	var row := Ui.hbox(8)
	sc.add_child(row)
	for w in WeaponData.ORDER:
		var b := Ui.button("", func() -> void:
			id = w
			refresh(), false, 20, 112)
		b.custom_minimum_size.x = 158
		b.mouse_filter = MOUSE_FILTER_PASS
		b.draw.connect(func() -> void:
			var t := WeaponModels.icon(w)
			var k := minf(126.0 / t.get_width(), 50.0 / t.get_height())
			b.draw_texture_rect(t, Rect2(Vector2(b.size.x * 0.5, 44) - t.get_size() * k * 0.5, t.get_size() * k), false, Ui.MILK if w == id else Color("aeb4bd"))
			Ui.text(b, Vector2(b.size.x * 0.5, 98), tr(WeaponData.get_by_id(w).title), 24, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER, -1, "head"))
		row.add_child(b)
		_btns[w] = b

func _draw_bars() -> void:
	var d := WeaponData.get_by_id(id)
	var val := {"damage": clampf(d.damage / 40.0, 0, 1), "rate": clampf(0.07 / d.interval, 0.03, 1), "accuracy": clampf(1.15 - d.inacc_stand[1 if d.scope_fov > 0.0 else 0] / 0.011, 0.05, 1), "speed": clampf((d.max_speed.x - 170.0) / 80.0, 0.05, 1)}
	for i in BARS.size():
		var y := 12 + i * 32
		Ui.text(_bars, Vector2(0, y + 12), tr(BARS[i][0]), 18, Color("d5d8dd"))
		for k in 20: _bars.draw_rect(Rect2(140 + k * 10, y, 8, 12), Color("4a8fbd") if k < roundi(val[BARS[i][1]] * 20) else Color(1, 1, 1, 0.12))

func refresh() -> void:
	var d := WeaponData.get_by_id(id)
	for w: String in _btns:
		Ui.mark_selected(_btns[w], w == id)
		_btns[w].queue_redraw()
	_title.text = d.title
	_kind.text = tr("%s   /   Цена %d") % [tr(d.kind), d.price]
	_info.text = tr("Урон %d   В голову ×%s   Магазин %d / %d\nИнтервал %d мс   Перезарядка %.2f с") % [d.damage, ("%.2f" % d.head_mult).rstrip("0").trim_suffix("."), d.magazine, d.reserve, roundi(d.interval * 1000), d.reload_time]
	_bars.queue_redraw()
	_ribbon.ensure_control_visible.call_deferred(_btns[id])
	if menu.scene: menu.scene.show_weapon(id)
	_try = Settings.skin(id)
	var l: Array = Settings.level()
	_level.text = tr("Вахта: уровень %d   %d / %d") % l
	_mark()

func _mark() -> void:
	for i in _skins.size():
		Ui.mark_selected(_skins[i], Skins.LIST[i][0] == _try)
		_skins[i].queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask: menu.scene.spin(e.relative)
