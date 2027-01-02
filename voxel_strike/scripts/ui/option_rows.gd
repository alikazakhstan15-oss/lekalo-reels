class_name OptionRows
## Строит строки настроек из описания Settings.DEF: слева название, справа значение.
const NAMES := {
	"sens": "Чувствительность", "sens_scope": "Множитель чувствительности в прицеле", "sens_v": "Вертикальный множитель",
	"invert_y": "Обратная вертикаль", "crouch_toggle": "Режим приседания", "walk_toggle": "Режим тихого шага", "auto_reload": "Перезарядка на пустом магазине",
	"layout": "Раскладка", "joy_type": "Джойстик", "joy_dead": "Мёртвая зона джойстика", "vibration": "Вибрация",
	"gyro": "Гироскоп", "gyro_x": "Гироскоп: по горизонтали", "gyro_y": "Гироскоп: по вертикали", "lang": "Язык", "difficulty": "Сложность ботов",
	"hud_scale": "Масштаб интерфейса", "hud_color": "Цвет интерфейса", "text_scale": "Размер текста", "hitmarker": "Отметка попадания", "less_flash": "Меньше вспышек", "less_motion": "Меньше движения камеры",
	"team_color": "Цвета команд", "teamid": "Метки союзников сквозь стены",
	"vm_preset": "Положение модели оружия", "vm_fov": "Угол обзора модели", "vm_x": "Сдвиг модели X", "vm_y": "Сдвиг модели Y", "vm_z": "Сдвиг модели Z", "hand": "Ведущая рука", "tracers": "Трассеры от первого лица", "inventory": "Всегда показывать снаряжение", "bob": "Покачивание",
	"minimap": "Показывать радар", "radar_center": "Игрок в центре радара", "radar_rotate": "Радар вращается", "radar_alpha": "Непрозрачность фона радара", "radar_size": "Размер радара", "radar_zoom": "Масштаб карты на радаре", "radar_square": "Всегда квадратный радар",
	"rezoom": "Возвращать оптику после выстрела", "scope_inacc": "Показывать неточность в оптике", "scope_width": "Толщина линий оптики",
	"show_fps": "Показывать время кадра и FPS", "fps_poor": "Порог времени кадра, мс",
	"brightness": "Яркость", "boost": "Повышенный контраст игроков", "preset": "Набор параметров", "res_scale": "Разрешение 3D", "shadows": "Качество теней", "msaa": "Сглаживание", "particles": "Детализация частиц", "relief": "Объём блоков", "fps": "Предел FPS в игре", "vsync": "Вертикальная синхронизация", "auto_quality": "Снижать разрешение при просадках",
	"vol_master": "Общая громкость", "vol_sfx": "Эффекты", "vol_ambient": "Окружение", "vol_ui": "Интерфейс", "vol_start": "Начало раунда", "vol_end": "Конец раунда", "vol_uplink": "Передача", "vol_ten": "Предупреждение за 10 секунд"}

static func fmt(k: String, x: float) -> String:
	if k.begins_with("vol") or k in ["res_scale", "text_scale", "radar_size", "hud_scale"]: return "%d%%" % roundi(x * 100)
	if Settings.DEF[k][3] >= 1.0: return str(roundi(x))
	return "%.2f" % x if Settings.DEF[k][3] < 0.1 else "%.1f" % x

## Плоская строка: при узкой панели ползунок уходит под название.
static func line(text: String, control: Control, stacked := false) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.035)
	sb.set_content_margin_all(4)
	sb.content_margin_left = 16
	sb.content_margin_right = 10
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.custom_minimum_size.y = 52
	var b: BoxContainer = Ui.vbox(0) if stacked else Ui.hbox(16)
	p.add_child(b)
	var l := Ui.label(text, 18, Color("d5dde1"))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(control)
	return p

static func row(k: String, narrow := false) -> Control:
	var d: Array = Settings.DEF[k]
	var c: Control
	if d[0] is float:
		c = slider(d[1], d[2], d[3], Settings.num(k), func(x: float) -> void: Settings.put(k, x), func(x: float) -> String: return fmt(k, x))
		var s: HSlider = c.get_meta("slider")
		_follow(c, k, func() -> void:
			s.set_value_no_signal(Settings.num(k))
			(c.get_meta("label") as Label).text = fmt(k, Settings.num(k)))
	elif d[0] is bool:
		c = choice(["Нет", "Да"], int(Settings.flag(k)), func(i: int) -> void: Settings.put(k, i == 1))
		_follow(c, k, func() -> void: (c.get_meta("mark") as Callable).call(int(Settings.flag(k))))
	else:
		c = choice(d[1], Settings.idx(k), func(i: int) -> void: Settings.put(k, i))
		_follow(c, k, func() -> void: (c.get_meta("mark") as Callable).call(Settings.idx(k)))
	return line(NAMES[k], c, narrow and (d[0] is float))

## Строка сама обновляется, когда значение меняет набор или сброс.
static func _follow(c: Control, k: String, cb: Callable) -> void:
	var f := func(x: String) -> void: if x == k: cb.call()
	c.tree_entered.connect(func() -> void: if not Settings.changed.is_connected(f): Settings.changed.connect(f))
	c.tree_exiting.connect(func() -> void: if Settings.changed.is_connected(f): Settings.changed.disconnect(f))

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
	s.scrollable = false
	var v := Ui.label(f.call(val), 18, Ui.MILK, "medium")
	v.custom_minimum_size.x = 64
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(x: float) -> void:
		v.text = f.call(x)
		cb.call(x))
	h.add_child(s)
	h.add_child(v)
	h.set_meta("slider", s)
	h.set_meta("label", v)
	return h

## До трёх вариантов — кнопки в ряд, больше — раскрывающийся список.
static func choice(items: Array, cur: int, cb: Callable, _narrow := false) -> Control:
	if items.size() > 3 or items.size() == 3 and items.any(func(x: String) -> bool: return x.length() > 15):
		var o := OptionButton.new()
		for x: String in items: o.add_item(x)
		o.select(cur)
		o.focus_mode = Control.FOCUS_NONE
		o.fit_to_longest_item = false
		o.clip_text = true
		o.custom_minimum_size = Vector2(170, 44)
		for i in o.item_count: o.get_popup().set_item_as_radio_checkable(i, false)
		o.item_selected.connect(func(i: int) -> void:
			Sfx.ui()
			cb.call(i))
		o.set_meta("mark", func(i: int) -> void: o.select(i))
		return o
	var h := Ui.hbox(2)
	var btns: Array[Button] = []
	var mark := func(i: int) -> void: for j in btns.size(): Ui.mark_selected(btns[j], j == i)
	for i in items.size():
		var b := Ui.button(items[i], func() -> void:
			mark.call(i)
			cb.call(i), false, 17, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = items.size() > 2
		btns.append(b)
		Ui.mark_selected(b, i == cur)
		h.add_child(b)
	h.set_meta("mark", mark)
	return h
