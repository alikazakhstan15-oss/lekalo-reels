class_name OptionRows
## Строит строки настроек из описания Settings.DEF.
const NAMES := {
	"sens": "Чувствительность, ° за ширину экрана", "sens_v": "Коэффициент вертикали", "sens_scope": "Чувствительность с оптикой",
	"invert_y": "Инверсия вертикали", "invert_x": "Инверсия горизонтали", "accel": "Ускорение поворота", "layout": "Раскладка", "joy_type": "Джойстик", "joy_dead": "Мёртвая зона джойстика",
	"crouch_toggle": "Присед переключением", "walk_toggle": "Тихий шаг переключением", "scope_toggle": "Оптика переключением", "auto_reload": "Перезарядка на пустом магазине",
	"gyro": "Гироскоп", "gyro_x": "Гироскоп: по горизонтали", "gyro_y": "Гироскоп: по вертикали",
	"fov": "Поле зрения, вертикальное", "hand": "Рука", "vm_scale": "Масштаб модели", "minimap": "Мини-карта", "text_scale": "Размер текста", "bob": "Покачивание", "less_flash": "Меньше вспышек", "less_motion": "Меньше движения",
	"team_color": "Цвета команд", "hitmarker": "Отметка попадания", "quality": "Качество", "res_scale": "Разрешение 3D", "auto_quality": "Автоснижение качества", "fps": "Предел кадров", "show_fps": "Показывать FPS",
	"vol_master": "Общая громкость", "vol_sfx": "Эффекты", "vol_ambient": "Окружение", "vol_ui": "Интерфейс", "vibration": "Вибрация", "lang": "Язык", "difficulty": "Сложность"}

static func fmt(k: String, x: float) -> String:
	var st: float = Settings.DEF[k][3]
	if k == "sens" or k == "fov": return "%d°" % roundi(x)
	if k.begins_with("vol") or k == "res_scale" or k == "vm_scale" or k == "text_scale": return "%d%%" % roundi(x * 100)
	return "%.2f" % x if st < 0.1 else "%.1f" % x

static func row(k: String, narrow := false) -> Control:
	var d: Array = Settings.DEF[k]
	var b: BoxContainer = Ui.vbox(2) if narrow and d[0] is float else Ui.hbox(16)
	var l := Ui.label(NAMES[k], 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if d[0] is float:
		var s := slider(d[1], d[2], d[3], Settings.num(k), func(x: float) -> void: Settings.put(k, x), func(x: float) -> String: return fmt(k, x))
		if narrow:
			b.add_child(l)
			b.add_child(s)
		else:
			l.size_flags_stretch_ratio = 0.8
			b.add_child(l)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_child(s)
	elif d[0] is bool:
		b.add_child(l)
		var c := CheckButton.new()
		c.button_pressed = Settings.flag(k)
		c.focus_mode = Control.FOCUS_NONE
		c.custom_minimum_size = Vector2(72, 46)
		c.toggled.connect(func(on: bool) -> void:
			Sfx.ui()
			Settings.put(k, on))
		b.add_child(c)
	else:
		b.add_child(l)
		b.add_child(choice(d[1], Settings.idx(k), func(i: int) -> void: Settings.put(k, i), narrow))
	return b

static func slider(lo: float, hi: float, step: float, val: float, cb: Callable, f: Callable) -> HBoxContainer:
	var h := Ui.hbox(12)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.custom_minimum_size = Vector2(150, 42)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	var v := Ui.label(f.call(val), 18, Ui.TEAL, "medium")
	v.custom_minimum_size.x = 64
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(x: float) -> void:
		v.text = f.call(x)
		cb.call(x))
	h.add_child(s)
	h.add_child(v)
	h.set_meta("slider", s)
	return h

static func choice(items: Array, cur: int, cb: Callable, narrow := false) -> Control:
	var h := Ui.hbox(6)
	h.size_flags_horizontal = Control.SIZE_SHRINK_END
	var btns: Array[Button] = []
	if narrow and items.size() > 2:
		var b: Button
		b = Ui.button(items[cur], func() -> void:
			var n: int = (b.get_meta("i") + 1) % items.size()
			b.set_meta("i", n)
			b.text = items[n]
			cb.call(n), false, 17, 44)
		b.set_meta("i", cur)
		h.add_child(b)
		return h
	for i in items.size():
		var b := Ui.button(items[i], func() -> void:
			for j in btns.size(): Ui.mark_selected(btns[j], j == i)
			cb.call(i), false, 17, 44)
		btns.append(b)
		Ui.mark_selected(b, i == cur)
		h.add_child(b)
	return h
