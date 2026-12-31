class_name UI
const ACC := Color(.86, .62, .28)
const BG := Color(.035, .037, .040, .92)
const BLUE := Color(.78, .66, .44)
const GRN := Color(.27, .36, .18)
const LB := Color(.80, .69, .48)      # выбранное
const SEL := Color(.80, .85, .90)
static var head: Font = load("res://assets/font/head.tres")
static var body: Font = load("res://assets/font/body.tres")
static var _th: Theme

static func sb(c: Color, r := 2, bw := 0, bc := Color.TRANSPARENT, mg := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(bw); s.border_color = bc
	s.content_margin_left = mg; s.content_margin_right = mg; s.content_margin_top = mg * .6; s.content_margin_bottom = mg * .6; return s

static func theme() -> Theme:
	if _th: return _th
	var t := Theme.new(); t.default_font_size = 20; t.default_font = body
	t.set_stylebox("normal", "Button", sb(Color(.15,.17,.20,.80))); t.set_stylebox("hover", "Button", sb(Color(.24,.27,.31,.9))); t.set_stylebox("pressed", "Button", sb(SEL)); t.set_stylebox("focus", "Button", StyleBoxEmpty.new()); t.set_stylebox("disabled", "Button", sb(Color(.09,.1,.12,.8))); t.set_stylebox("hover_pressed", "Button", sb(ACC.lightened(.1)))
	t.set_color("font_color", "Button", Color(.92,.94,.97)); t.set_color("font_pressed_color", "Button", Color(.08,.07,.05)); t.set_color("font_hover_pressed_color", "Button", Color(.08,.07,.05)); t.set_color("font_disabled_color", "Button", Color(.4,.43,.48))
	t.set_stylebox("panel", "PanelContainer", sb(BG, 0, 1, Color(.55,.7,.82,.2), 20))
	t.set_stylebox("slider", "HSlider", sb(Color(1,1,1,.16), 0, 0, Color(), 2)); t.set_stylebox("grabber_area", "HSlider", sb(LB, 0, 0, Color(), 2)); t.set_stylebox("grabber_area_highlight", "HSlider", sb(LB, 0, 0, Color(), 2))
	var g := Image.create(20, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 20: g.set_pixel(x, y, Color(1,1,1,1) if x > 3 and x < 16 else Color(1,1,1,0))
	var gt := ImageTexture.create_from_image(g); for n in ["grabber", "grabber_highlight"]: t.set_icon(n, "HSlider", gt)
	_th = t; return t

static func btn(text: String, cb: Callable, fs := 20, mn := Vector2(0, 50)) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = mn; b.add_theme_font_size_override("font_size", fs); b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.ui("ui", -6); cb.call()); return b
static func primary(text: String, cb: Callable, fs := 26, mn := Vector2(0, 64)) -> Button:
	var b := btn(text, cb, fs, mn); b.add_theme_stylebox_override("normal", sb(GRN)); b.add_theme_stylebox_override("hover", sb(GRN.lightened(.12))); b.add_theme_stylebox_override("pressed", sb(GRN.darkened(.2)))
	for c in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(c, Color.WHITE)
	return b
static func lbl(text: String, fs := 20, c := Color(.92,.94,.97)) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", fs + (0 if fs > 17 else 2)); l.add_theme_color_override("font_color", c); return l
## Сегменты как в CS: справа, выбранный — светло-голубой
static func opts(names: Array, sel: int, cb: Callable, fs := 18) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 2); var g := ButtonGroup.new(); h.alignment = BoxContainer.ALIGNMENT_END
	for i in names.size():
		var b := btn(names[i].to_upper(), func(): cb.call(i), fs, Vector2(108 if names.size() < 5 else 84, 42)); b.toggle_mode = true; b.button_group = g; b.button_pressed = i == sel; h.add_child(b)
		b.add_theme_font_override("font", head); b.add_theme_stylebox_override("normal", sb(Color(.03,.04,.055,.62), 0)); b.add_theme_stylebox_override("hover", sb(Color(1,1,1,.12), 0)); b.add_theme_stylebox_override("pressed", sb(LB, 0)); b.add_theme_stylebox_override("hover_pressed", sb(LB, 0)); b.add_theme_color_override("font_color", Color(.62,.68,.76))
	return h
static func row(name: String, c: Control) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", sb(Color(1,1,1,.045), 0, 0, Color(), 8)); p.custom_minimum_size.y = 52; var h := HBoxContainer.new(); p.add_child(h)
	var l := lbl(name, 20, Color(.86,.89,.94)); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); c.size_flags_horizontal = Control.SIZE_SHRINK_END; h.add_child(c); return p
static func sect(t: String) -> Label: var l := lbl(t.to_upper(), 17, LB); l.add_theme_font_override("font", head); l.custom_minimum_size.y = 36; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; return l
static func slider(name: String, key: String, a: float, b: float, st: float, cb := Callable(), pct := true, dec := 0) -> PanelContainer:
	var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = st; s.value = Game.cfg[key]; s.custom_minimum_size = Vector2(260, 44); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.focus_mode = Control.FOCUS_NONE
	var h := row(name, s); s.custom_minimum_size.x = 330; var v := lbl("", 20); v.add_theme_font_override("font", head); v.add_theme_stylebox_override("normal", sb(Color(.03,.04,.055,.62), 0, 0, Color(), 4)); v.custom_minimum_size.x = 86; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.get_child(0).add_child(v)
	var f := func(x): v.text = ("%.2f" % x) if dec == 2 else (("%d%%" % roundi(x * 100)) if pct else (("%.1f" % x) if dec == 1 else "%d" % roundi(x)))
	f.call(s.value); s.value_changed.connect(func(x): Game.cfg[key] = x; f.call(x); Game.apply(); if cb.is_valid(): cb.call()); return h
static func toggle(name: String, key: String, cb := Callable()) -> PanelContainer:
	return row(name, opts(["Выкл", "Вкл"], int(Game.cfg[key]), func(i): Game.cfg[key] = i == 1; Game.apply(); if cb.is_valid(): cb.call()))

## Настройки: одна панель для меню и паузы
static func settings(changed: Callable, edit_layout: Callable) -> Control:
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var fill_ref := [Callable()]
	var fill := func(tab: int):
		for c in sc.get_children(): c.queue_free()
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 8); sc.add_child(v)
		match tab:
			0:
				v.add_child(sect("Обзор")); v.add_child(slider("Чувствительность", "sens", .1, 4.0, .05, changed, false, 2)); v.add_child(slider("По вертикали", "sens_y", .3, 1.5, .05, changed)); v.add_child(slider("В прицеле", "ads_sens", .2, 2.0, .05, changed, false, 2)); v.add_child(slider("Ускорение", "accel", 0, 1, .05, changed))
				v.add_child(sect("Гироскоп")); v.add_child(row("Гироскоп", opts(["Выключен","В прицеле","Всегда"], Game.cfg.gyro, func(i): Game.cfg.gyro = i))); v.add_child(slider("Гироскоп: скорость", "gyro_sens", .2, 4.0, .05, changed, false, 2)); v.add_child(slider("Гироскоп: вертикаль", "gyro_y", .2, 2.0, .05, changed)); v.add_child(toggle("Гироскоп: инверсия вбок", "gyro_ix", changed)); v.add_child(toggle("Гироскоп: инверсия вверх", "gyro_iy", changed))
				v.add_child(sect("Стрельба и кнопки")); v.add_child(toggle("Помощь в наведении", "assist", changed)); v.add_child(toggle("Автоогонь", "autofire", changed)); v.add_child(toggle("Второй огонь слева", "left_fire", changed)); v.add_child(toggle("Стик справа (для левши)", "swap", changed))
				v.add_child(slider("Размер кнопок", "btn_scale", .7, 1.5, .05, changed)); v.add_child(slider("Прозрачность кнопок", "btn_alpha", .15, 1.0, .05, changed))
				v.add_child(btn("Расставить кнопки", edit_layout))
			1:
				v.add_child(sect("Изображение")); v.add_child(slider("Гамма", "gamma", .6, 1.6, .02, changed)); v.add_child(slider("Контраст", "contrast", .7, 1.4, .02, changed)); v.add_child(slider("Насыщенность", "sat", 0, 1.6, .05, changed)); v.add_child(slider("Поле зрения", "fov", 50, 80, 1, changed, false))
				v.add_child(sect("Графика")); v.add_child(row("Качество графики", opts(["Низко","Нормально","Высоко","Максимум"], Game.cfg.gfx, func(i): Game.preset(i); changed.call(); fill_ref[0].call(1)))); v.add_child(row("Тени", opts(["Выкл","Низкие","Средние","Высокие"], Game.cfg.shq, func(i): Game.cfg.shq = i; Game.apply(); changed.call()))); v.add_child(slider("Чёткость (меньше — быстрее)", "scale3d", .5, 1.0, .05, changed)); v.add_child(toggle("Кровь и раны", "blood", changed)); v.add_child(toggle("Счётчик кадров", "fps", changed))
			2:
				var pv := Control.new(); pv.custom_minimum_size.y = 130; pv.clip_contents = true; v.add_child(pv)
				pv.draw.connect(func(): pv.draw_style_box(sb(Color(.42,.44,.42), 10), Rect2(Vector2.ZERO, pv.size)); pv.draw_rect(Rect2(pv.size.x*.5, 0, pv.size.x*.25, pv.size.y), Color(.78,.7,.55)); pv.draw_rect(Rect2(pv.size.x*.75, 0, pv.size.x*.25, pv.size.y), Color(.12,.13,.16)); for q in [.25, .5, .625, .875]: Cross.draw(pv, Vector2(pv.size.x*q, pv.size.y/2), 0, false))
				var rd := func(): pv.queue_redraw(); changed.call()
				v.add_child(row("Цвет", opts(Cross.NAMES.slice(0,4), Game.cfg.cross if Game.cfg.cross < 4 else -1, func(i): Game.cfg.cross = i; rd.call(), 16))); v.add_child(row("", opts(Cross.NAMES.slice(4,8), Game.cfg.cross - 4, func(i): Game.cfg.cross = i + 4; rd.call(), 16)))
				v.add_child(slider("Зазор", "cr_gap", 0, 20, .5, rd, false, 1)); v.add_child(slider("Длина", "cr_len", 0, 30, .5, rd, false, 1)); v.add_child(slider("Толщина", "cr_thick", 1, 8, .5, rd, false, 1)); v.add_child(slider("Непрозрачность", "cr_alpha", .2, 1, .05, rd))
				v.add_child(toggle("Точка в центре", "cr_dot", rd)); v.add_child(toggle("Обводка", "cr_out", rd)); v.add_child(toggle("Динамическое", "cr_dyn", rd)); v.add_child(toggle("Т-форма (без верхней линии)", "cr_t", rd))
				v.add_child(sect("Камера")); v.add_child(slider("Отдача камеры", "recoil_view", 0, 1, .05, changed)); v.add_child(slider("Тряска экрана", "shake", 0, 1.5, .05, changed))
			3:
				v.add_child(slider("Громкость", "vol", 0, 1, .02, changed))
				var le := LineEdit.new(); le.text = Game.cfg.nick; le.max_length = 14; le.custom_minimum_size.y = 46; le.text_changed.connect(func(t): Game.cfg.nick = t if t != "" else "Игрок"); v.add_child(row("Имя в игре", le))
	fill_ref[0] = fill; var cur := {"t": 0}; var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 26); var g := ButtonGroup.new(); var nm := ["УПРАВЛЕНИЕ","ИЗОБРАЖЕНИЕ","ПРИЦЕЛ","ЗВУК И ИМЯ"]
	for i in 4:
		var b := btn(nm[i], func(): cur.t = i; fill.call(i), 24, Vector2(0, 46)); b.toggle_mode = true; b.button_group = g; b.button_pressed = i == 0; b.add_theme_font_override("font", head); bar.add_child(b)
		for st in ["normal","hover","pressed","hover_pressed"]: var x := sb(Color(0,0,0,0), 0, 0, LB, 2); x.border_width_bottom = 3 if "pressed" in st else 0; b.add_theme_stylebox_override(st, x)
		b.add_theme_color_override("font_color", Color(.6,.66,.74)); for c in ["font_pressed_color","font_hover_pressed_color"]: b.add_theme_color_override(c, LB)
	root.add_child(bar); root.add_child(sc)
	var ft := HBoxContainer.new(); ft.alignment = BoxContainer.ALIGNMENT_END; ft.add_child(btn("СБРОСИТЬ РАЗДЕЛ", func(): _reset(cur.t); changed.call(); fill.call(cur.t), 18, Vector2(190, 44))); root.add_child(ft)
	fill.call(0); return root
const KEYS := [["sens","sens_y","ads_sens","accel","gyro","gyro_sens","gyro_y","gyro_ix","gyro_iy","assist","autofire","left_fire","swap","btn_scale","btn_alpha"], ["gamma","contrast","sat","fov","scale3d","gfx","shq","blood","fps"], ["cross","cr_gap","cr_len","cr_thick","cr_alpha","cr_dot","cr_out","cr_dyn","cr_t","recoil_view","shake"], ["vol"]]
static func _reset(t: int) -> void:
	for k in KEYS[t]:
		if Game.DEF.has(k): Game.cfg[k] = Game.DEF[k]
	Game.apply()
