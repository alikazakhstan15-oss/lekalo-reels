class_name TuningPanel extends PanelContainer
## Боковая панель полигона: прицел, чувствительность, рука. Стрелять можно, не закрывая её.
signal closed
const LABELS := {"alpha": "Прозрачность", "len": "Длина линий", "thick": "Толщина", "gap": "Зазор", "dot_size": "Размер точки", "othick": "Толщина обводки"}
const COLORS: Array[String] = ["f5f0e5", "60d0c2", "f4b551", "e8836b", "8fe08a", "131d25"]
var embedded := false                  ## внутри экрана настроек
var _snap: Dictionary
var _box: VBoxContainer
var _preview: Array[CrosshairView] = []

func _ready() -> void:
	_snap = Settings.snapshot()
	var outer := Ui.vbox(8)
	add_child(outer)
	if embedded: Ui.full(self)
	else:
		var s := Ui.safe(self)
		set_anchors_preset(Control.PRESET_LEFT_WIDE)
		offset_left = s.x
		offset_right = s.x + 430
		offset_top = 64
		offset_bottom = -s.w
		var h := Ui.hbox(8)
		for b: Button in [Ui.button("Сохранить", _save, true, 19, 48), Ui.button("Отменить", _cancel, false, 18, 48)]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(b)
		outer.add_child(h)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	_box = Ui.vbox(8)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_box)
	_fill()

func _save() -> void:
	Settings.save()
	Sfx.ui("ui_ok")
	closed.emit()
	queue_free()

func _cancel() -> void:
	Settings.restore(_snap)
	closed.emit()
	queue_free()

func _fill() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_preview.clear()
	var c := Settings.crosshair()
	# профили
	var pr := Ui.hbox(6)
	var names: Array[String] = ["Мел", "Мята", "Контур"]
	for i in Settings.crosshairs.size():
		var b := Ui.button(names[i] if i < 3 else str(i + 1), func() -> void:
			Settings.crosshair_id = i
			Settings.touch_crosshair()
			_fill.call_deferred(), false, 17, 44)
		Ui.mark_selected(b, i == Settings.crosshair_id)
		pr.add_child(b)
	if Settings.crosshairs.size() < 6:
		pr.add_child(Ui.button("+", func() -> void:
			Settings.crosshairs.append(Settings.crosshair().duplicate())
			Settings.crosshair_id = Settings.crosshairs.size() - 1
			Settings.touch_crosshair()
			_fill.call_deferred(), false, 20, 44))
	_box.add_child(pr)
	var pv := Ui.hbox(6)
	for col: String in ["ebe0ca", "3a3a38", "c98f3f"]: pv.add_child(_sample(col))
	_box.add_child(pv)
	_box.add_child(OptionRows.choice(CrosshairData.MODES, c.mode, func(i: int) -> void:
		c.mode = i
		Settings.touch_crosshair(), false))
	_box.add_child(_color_row("Цвет", "color"))
	for k: String in ["alpha", "len", "thick", "gap"]: _num(k)
	_check("Верхний луч", "top")
	_check("Точка", "dot")
	_num("dot_size")
	_check("Обводка", "outline")
	_num("othick")
	_box.add_child(_color_row("Цвет обводки", "ocolor"))
	_share()
	if not embedded:
		_box.add_child(Ui.label("Управление и руки", 20, Ui.TEAL, "medium"))
		for k: String in ["sens", "sens_v", "sens_scope", "hand", "vm_scale", "fov", "bob"]: _box.add_child(OptionRows.row(k, true))
		_box.add_child(CalibrationRow.new())

func _sample(col: String) -> Control:
	var p := ColorRect.new()
	p.color = Color(col)
	p.custom_minimum_size = Vector2(118, 84)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := CrosshairView.new()
	v.sample_gap = 4.0
	p.add_child(Ui.full(v))
	_preview.append(v)
	return p

func _num(k: String) -> void:
	var c := Settings.crosshair()
	var r: Array = CrosshairData.RANGES[k]
	var h := Ui.hbox(8)
	var l := Ui.label(LABELS[k], 17)
	l.custom_minimum_size.x = 150
	h.add_child(l)
	var s := OptionRows.slider(r[0], r[1], 1, c[k], func(x: float) -> void:
		c[k] = int(x)
		Settings.touch_crosshair(), func(x: float) -> String: return str(int(x)))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	_box.add_child(h)

func _check(text: String, k: String) -> void:
	var c := Settings.crosshair()
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = c[k] == 1
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 42
	b.toggled.connect(func(on: bool) -> void:
		c[k] = 1 if on else 0
		Settings.touch_crosshair())
	_box.add_child(b)

func _color_row(text: String, k: String) -> Control:
	var c := Settings.crosshair()
	var h := Ui.hbox(6)
	var l := Ui.label(text, 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var hex := LineEdit.new()
	hex.text = c[k]
	hex.max_length = 7
	hex.custom_minimum_size = Vector2(96, 42)
	var apply := func(s: String) -> void:
		s = s.trim_prefix("#")
		if s.length() == 6 and s.is_valid_hex_number():
			c[k] = s.to_lower()
			Settings.touch_crosshair()
	hex.text_changed.connect(apply)
	for col in COLORS:
		var b := ColorRect.new()
		b.color = Color(col)
		b.custom_minimum_size = Vector2(26, 42)
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				hex.text = col
				apply.call(col))
		h.add_child(b)
	h.add_child(hex)
	return h

func _share() -> void:
	var h := Ui.hbox(6)
	var msg := Ui.label("Строка VS1: скопируй или вставь чужую", 16, Ui.GREY)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(msg)
	_box.add_child(h)
	h.add_child(Ui.button("Копировать", func() -> void:
		DisplayServer.clipboard_set(CrosshairData.encode(Settings.crosshair()))
		msg.text = "Скопировано", false, 16, 42))
	var ok: Button
	var got := {}
	ok = Ui.button("Применить", func() -> void:
		if got.has("c"):
			Settings.crosshairs[Settings.crosshair_id] = got.c
			Settings.touch_crosshair()
			_fill.call_deferred(), true, 16, 42)
	ok.visible = false
	h.add_child(Ui.button("Вставить", func() -> void:
		var d := CrosshairData.decode(DisplayServer.clipboard_get())
		if d.is_empty():
			msg.text = "Строка не подходит"
			Sfx.ui("ui_no")
			return
		got["c"] = d
		for p in _preview: p.profile = d
		msg.text = "Предпросмотр сверху. Применить?"
		ok.visible = true, false, 16, 42))
	h.add_child(ok)
