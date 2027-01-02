class_name SettingsPanel extends Control
## Настройки: вкладки сверху, под ними разделы, строки «название — значение», сброс внизу. Меняется сразу.
signal closed
const TABS := {
	"Видео": [["Изображение", ["brightness", "boost"]], ["Дополнительно", ["preset", "res_scale", "msaa", "shadows", "relief", "particles", "fps", "vsync", "auto_quality"]]],
	"Звук": [["Звук", ["vol_master", "vol_sfx", "vol_ambient", "vol_ui"]], ["Раунд", ["vol_start", "vol_end", "vol_uplink", "vol_ten"]]],
	"Игра": [
		["Игра", ["lang", "difficulty"]],
		["Интерфейс", ["hud_scale", "hud_color", "text_scale", "hitmarker", "less_flash", "less_motion"]],
		["Команда", ["teamid", "team_color"]],
		["Предмет", ["vm_preset", "vm_fov", "vm_x", "vm_y", "vm_z", "hand", "tracers", "inventory", "bob"]],
		["Прицел", []],
		["Оптика", ["rezoom", "scope_inacc", "scope_width"]],
		["Радар", ["minimap", "radar_center", "radar_rotate", "radar_alpha", "radar_size", "radar_zoom", "radar_square"]],
		["Телеметрия", ["show_fps", "fps_poor"]]],
	"Управление": [
		["Касания", ["sens", "sens_scope", "sens_v", "invert_y", "crouch_toggle", "walk_toggle", "auto_reload", "vibration"]],
		["Кнопки", ["layout", "joy_type", "joy_dead"]],
		["Гироскоп", ["gyro", "gyro_x", "gyro_y"]]]}
static var _last := "Игра"
var _tabs: Dictionary = {}
var _chips: HBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _heads: Dictionary = {}

func _ready() -> void:
	theme = Ui.theme()
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0a0c12", 0.97)
	add_child(Ui.full(bg))
	var s := Ui.safe(self)
	var root := Ui.vbox(0)
	add_child(Ui.full(root))
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _flat(Color(1, 1, 1, 0.05), maxf(s.x, 24), maxf(s.y, 6)))
	root.add_child(top)
	var h := Ui.hbox(4)
	top.add_child(h)
	var back := _tab("‹", close)
	back.custom_minimum_size.x = 64
	back.add_theme_font_size_override("font_size", 40)
	h.add_child(back)
	for n: String in TABS:
		var b := _tab(n, func() -> void: show_tab(n))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
		_tabs[n] = b
	var mid := MarginContainer.new()
	mid.size_flags_vertical = SIZE_EXPAND_FILL
	for m: Array in [["margin_left", maxf(s.x, 24)], ["margin_right", maxf(s.z, 24)], ["margin_top", 8], ["margin_bottom", maxf(s.w, 8)]]: mid.add_theme_constant_override(m[0], int(m[1]))
	root.add_child(mid)
	var v := Ui.vbox(8)
	mid.add_child(v)
	var cs := ScrollContainer.new()
	cs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	cs.custom_minimum_size.y = 46
	v.add_child(cs)
	_chips = Ui.hbox(4)
	_chips.size_flags_horizontal = SIZE_EXPAND_FILL
	_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	cs.add_child(_chips)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	show_tab(_last)

static func _flat(c: Color, px: float, py: float) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = c
	f.content_margin_left = px
	f.content_margin_right = px
	f.content_margin_top = py
	return f

func _tab(t: String, cb: Callable) -> Button:
	var b := Ui.button(t, cb, false, 24, 58)
	b.add_theme_font_override("font", Ui.font("head"))
	_light(b, false)
	return b

## Выбранная вкладка — светлый текст и черта снизу.
func _light(b: Button, on: bool) -> void:
	var f := _flat(Color(1, 1, 1, 0.08 if on else 0.0), 10, 4)
	f.border_width_bottom = 4 if on else 0
	f.border_color = Ui.MILK
	for s: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, f)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, Ui.MILK if on else Color("9a9ea6"))

func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()

func show_tab(n: String) -> void:
	_last = n
	for k: String in _tabs: _light(_tabs[k], k == n)
	if _body:
		_scroll.remove_child(_body)
		_body.queue_free()
	for c in _chips.get_children(): c.queue_free()
	_heads.clear()
	_scroll.scroll_vertical = 0
	_body = Ui.vbox(3)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	var keys: Array = []
	for sec: Array in TABS[n]:
		var hd := Ui.label(sec[0], 24, Ui.MILK, "head")
		hd.custom_minimum_size.y = 46
		hd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_body.add_child(hd)
		_heads[sec[0]] = hd
		var chip := Ui.button(sec[0], jump.bind(sec[0]), false, 16, 42)
		_light(chip, false)
		_chips.add_child(chip)
		for k: String in sec[1]: _body.add_child(OptionRows.row(k))
		keys.append_array(sec[1])
		match sec[0]:
			"Прицел":
				var t := TuningPanel.new()
				t.embedded = true
				_body.add_child(t)
			"Касания": _body.add_child(OptionRows.line("Калибровка поворота", CalibrationRow.new()))
			"Кнопки": _body.add_child(OptionRows.line("Место, размер и прозрачность кнопок", Ui.button("Изменить расположение кнопок", func() -> void: add_child(HudEditor.new()), true, 18, 48)))
			"Гироскоп": _gyro_page()
	var foot := Ui.hbox(8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.custom_minimum_size.y = 64
	_body.add_child(foot)
	foot.add_child(Ui.button("Сбросить настройки вкладки", func() -> void:
		if n == "Игра":
			Settings.crosshairs.assign(CrosshairData.presets())
			Settings.crosshair_id = 0
			Settings.touch_crosshair()
		Settings.reset_keys(keys.filter(func(k: String) -> bool: return k != "lang"))
		show_tab.call_deferred(n), false, 18, 50))

func jump(sec: String) -> void:
	_scroll.scroll_vertical = int((_heads[sec] as Control).position.y)

func _gyro_page() -> void:
	var b: Button
	b = Ui.button("Положи телефон неподвижно и нажми", func() -> void:
		var sum := Vector3.ZERO
		for i in 60:
			await get_tree().process_frame
			sum += Input.get_gyroscope()
		sum /= 60.0
		Settings.put("gyro_bias_x", sum.x)
		Settings.put("gyro_bias_y", sum.y)
		Settings.put("gyro_bias_z", sum.z)
		if is_instance_valid(b): b.text = "Датчик не отвечает" if sum == Vector3.ZERO else "Готово", false, 17, 46)
	_body.add_child(OptionRows.line("Калибровка гироскопа", b))
