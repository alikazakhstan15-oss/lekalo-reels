class_name SettingsPanel extends Control
## Экран настроек: разделы, сохранение и отмена.
signal closed
const TABS: Array[String] = ["Управление", "Гироскоп", "Прицел", "Экран", "Видео", "Звук", "Язык"]
const KEYS := {
	"Управление": ["sens", "sens_v", "sens_scope", "accel", "layout", "joy_type", "joy_dead", "crouch_toggle", "walk_toggle", "scope_toggle", "auto_reload", "invert_x", "invert_y"],
	"Гироскоп": ["gyro", "gyro_x", "gyro_y"],
	"Экран": ["fov", "hand", "vm_scale", "minimap", "text_scale", "hitmarker", "team_color", "bob", "less_flash", "less_motion", "vibration"],
	"Видео": ["quality", "res_scale", "auto_quality", "fps", "show_fps"],
	"Звук": ["vol_master", "vol_sfx", "vol_ambient", "vol_ui"], "Язык": ["lang"]}
var _snap: Dictionary
var _page: Control
var _tabs: Array[Button] = []
var _scroll: ScrollContainer

func _ready() -> void:
	_snap = Settings.snapshot()
	Ui.full(self)
	var bg := ColorRect.new()
	bg.color = Color(Ui.GRAPHITE, 0.97)
	add_child(Ui.full(bg))
	var s := Ui.safe(self)
	var root := Ui.vbox(12)
	add_child(Ui.full(root))
	root.offset_left = maxf(s.x, 48)
	root.offset_right = -maxf(s.z, 48)
	root.offset_top = maxf(s.y, 16)
	root.offset_bottom = -maxf(s.w, 12)
	var top := Ui.hbox(12)
	root.add_child(top)
	var t := Ui.label("НАСТРОЙКИ", 40, Ui.MILK, "head")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(Ui.button("Отменить", func() -> void:
		Settings.restore(_snap)
		_close(), false, 19, 50))
	top.add_child(Ui.button("Сохранить", func() -> void:
		Settings.save()
		_close(), true, 20, 50))
	var h := Ui.hbox(24)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	var side := Ui.vbox(6)
	side.custom_minimum_size.x = 210
	h.add_child(side)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	for n in TABS:
		var b := Ui.button(n, func() -> void: show_tab(n), false, 20, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(b)
		_tabs.append(b)
	show_tab(TABS[0])

func _close() -> void:
	closed.emit()
	queue_free()

func show_tab(n: String) -> void:
	for i in _tabs.size(): Ui.mark_selected(_tabs[i], TABS[i] == n)
	if _page: _page.queue_free()
	_scroll.scroll_vertical = 0
	if n == "Прицел":
		var t := TuningPanel.new()
		t.embedded = true
		t.custom_minimum_size.y = 540
		_page = t
	else:
		_page = Ui.vbox(10)
		for k: String in KEYS[n]: _page.add_child(OptionRows.row(k))
		if n == "Управление":
			_page.add_child(CalibrationRow.new())
			_page.add_child(Ui.button("Расположение кнопок", func() -> void: add_child(HudEditor.new()), false, 19, 54))
		if n == "Гироскоп": _gyro_page()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_page)

func _gyro_page() -> void:
	var l := Ui.label("Положи телефон неподвижно и нажми калибровку", 17, Ui.GREY)
	_page.add_child(l)
	_page.add_child(Ui.button("Калибровать дрейф", func() -> void:
		var sum := Vector3.ZERO
		for i in 60:
			await get_tree().process_frame
			sum += Input.get_gyroscope()
		sum /= 60.0
		Settings.put("gyro_bias_x", sum.x)
		Settings.put("gyro_bias_y", sum.y)
		Settings.put("gyro_bias_z", sum.z)
		if is_instance_valid(l): l.text = "Датчик не отвечает" if sum == Vector3.ZERO else "Готово", false, 19, 54))
