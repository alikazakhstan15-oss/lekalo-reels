class_name Ui
## Единая тема: шрифты, цвета, ступенчатый срез.
const GRAPHITE := Color("131d25")
const MILK := Color("f5f0e5")
const GREY := Color("afc1ca")
const AMBER := Color("f4b551")
const TEAL := Color("60d0c2")
const RED := Color("e8836b")
static var _theme: Theme
static var _fonts: Dictionary = {}

static func font(kind := "text") -> Font:
	if not _fonts.has(kind):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/RobotoCondensed.ttf" if kind == "head" else "res://assets/fonts/GolosText.ttf")
		f.variation_opentype = {"wght": {"head": 700, "text": 400, "medium": 500}[kind]}
		_fonts[kind] = f
	return _fonts[kind]

static func box(c: Color, pad := 16, cut := true) -> StyleBox:
	var s := StepBox.new()
	s.color = c
	s.cut = 8.0 if cut else 0.0
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	t.default_font = font("text")
	t.default_font_size = 19
	t.set_color("font_color", "Label", MILK)
	for s: Array in [["normal", Color(0.16, 0.235, 0.29, 0.92)], ["hover", Color(0.2, 0.29, 0.35, 0.95)], ["pressed", Color(0.29, 0.43, 0.48, 1)], ["disabled", Color(0.12, 0.17, 0.21, 0.75)]]:
		t.set_stylebox(s[0], "Button", box(s[1]))
		t.set_stylebox(s[0], "OptionButton", box(s[1]))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	for s: String in ["focus", "normal", "hover", "pressed", "hover_pressed", "disabled"]: t.set_stylebox(s, "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover_pressed", "Button", box(Color(0.29, 0.43, 0.48, 1)))
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", MILK)
		t.set_color(c, "OptionButton", MILK)
		t.set_color(c, "CheckButton", MILK)
	t.set_color("font_pressed_color", "Button", MILK)
	t.set_color("font_disabled_color", "Button", Color("7b8b94"))
	t.set_font("font", "Button", font("medium"))
	t.set_stylebox("panel", "PanelContainer", box(Color(0.0745, 0.1137, 0.1451, 0.93), 20))
	t.set_stylebox("panel", "PopupMenu", box(GRAPHITE, 8, false))
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_constant("v_separation", "PopupMenu", 16)
	var line := StyleBoxFlat.new()
	line.bg_color = Color("3a4c57")
	line.content_margin_top = 4
	line.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", line)
	var fill := line.duplicate()
	fill.bg_color = TEAL
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var im := Image.create(26, 34, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(4, 0, 18, 34), MILK)
	im.fill_rect(Rect2i(0, 4, 26, 26), MILK)
	var g := ImageTexture.create_from_image(im)
	for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(n, "HSlider", g)
	for st: Array in [["unchecked", Color("3a4c57"), 0], ["checked", TEAL, 1]]:
		var ck := Image.create(56, 30, false, Image.FORMAT_RGBA8)
		ck.fill_rect(Rect2i(4, 0, 48, 30), st[1])
		ck.fill_rect(Rect2i(0, 4, 56, 22), st[1])
		ck.fill_rect(Rect2i(30 if st[2] else 4, 4, 22, 22), GRAPHITE if st[2] else GREY)
		t.set_icon(st[0], "CheckButton", ImageTexture.create_from_image(ck))
	var le := StyleBoxFlat.new()
	le.bg_color = Color("1c2a33")
	le.set_content_margin_all(8)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le)
	t.set_color("font_color", "LineEdit", MILK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("4b626f")
	sb.content_margin_left = 6
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	_theme = t
	return t

static func label(text: String, size := 19, color := MILK, kind := "text") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", roundi(size * Settings.num("text_scale")) if size < 30 else size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, cb: Callable, primary := false, size := 20, height := 52) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = height
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	if primary:
		b.add_theme_font_override("font", font("head"))
		for s: Array in [["normal", AMBER], ["hover", Color("f8c46c")], ["pressed", Color("ffdc9a")], ["hover_pressed", Color("ffdc9a")]]: b.add_theme_stylebox_override(s[0], box(s[1], 24))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, GRAPHITE)
	b.pressed.connect(func() -> void:
		Sfx.ui()
		cb.call())
	return b

static func mark_selected(b: Button, on: bool) -> void:
	if on:
		for s: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, box(TEAL, 16))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, GRAPHITE)
	else:
		for s: String in ["normal", "hover", "pressed"]: b.remove_theme_stylebox_override(s)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.remove_theme_color_override(c)

static func vbox(sep := 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func hbox(sep := 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

## Отступы безопасной области в единицах интерфейса: x слева, y сверху, z справа, w снизу.
static func safe(c: Control) -> Vector4:
	var win := Vector2(DisplayServer.window_get_size())
	var vp := c.get_viewport_rect().size
	if win.x < 1.0 or not OS.has_feature("mobile"): return Vector4(16, 8, 16, 8)
	var r := Rect2(DisplayServer.get_display_safe_area())
	var k := vp / win
	return Vector4(maxf(r.position.x * k.x, 16), maxf(r.position.y * k.y, 8), maxf((win.x - r.end.x) * k.x, 16), maxf((win.y - r.end.y) * k.y, 8))

## Цифры в ячейках постоянной ширины, чтобы таймер не прыгал.
static func draw_digits(ci: CanvasItem, text: String, center: Vector2, size: int, color: Color) -> void:
	var f := font("head")
	var w := f.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var total := 0.0
	for ch in text: total += w if ch != ":" else w * 0.5
	var x := center.x - total * 0.5
	for ch in text:
		var cw := w if ch != ":" else w * 0.5
		var gw := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		ci.draw_string(f, Vector2(x + (cw - gw) * 0.5, center.y + size * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		x += cw

static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, kind := "medium") -> void:
	var f := font(kind)
	if align == HORIZONTAL_ALIGNMENT_RIGHT and width < 0: pos.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	elif align == HORIZONTAL_ALIGNMENT_CENTER and width < 0: pos.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)
