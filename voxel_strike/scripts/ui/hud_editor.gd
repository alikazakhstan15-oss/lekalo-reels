class_name HudEditor extends Control
## Редактор кнопок: набор, место, размер, прозрачность, скрытие, шаг назад и сброс. У каждого набора своя расстановка.
const TITLES := {"joy": "Джойстик", "fire": "Огонь", "fire_l": "Левый огонь", "scope": "Оптика", "jump": "Прыжок", "crouch": "Присед", "reload": "Перезарядка", "walk": "Тихий шаг", "inspect": "Осмотр оружия", "use": "Действие", "screen": "Ширма", "slot0": "Основное оружие", "slot1": "Пистолет"}
var _c := TouchControls.new()
var _scale: HSlider
var _alpha: HSlider
var _name: Label
var _hide: Button
var _sets: Array[Button] = []
var _body: Control
var _fold: Button

func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP           # касания не проходят к экрану под редактором
	var bg := TextureRect.new()
	bg.texture = WeaponModels.icon("map_breakwater")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.55, 0.58, 0.62)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(Ui.full(bg))
	_c.editing = true
	add_child(_c)
	var p := PanelContainer.new()
	add_child(p)
	p.custom_minimum_size.x = 560
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 8
	var all := Ui.vbox(6)
	p.add_child(all)
	var top := Ui.hbox(8)
	all.add_child(top)
	_name = Ui.label("Перетащи кнопку пальцем", 20, Ui.MILK, "head")
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.size_flags_vertical = SIZE_SHRINK_CENTER
	top.add_child(_name)
	_fold = Ui.button("Свернуть", func() -> void:
		_body.visible = not _body.visible
		_fold.text = "Свернуть" if _body.visible else "Развернуть"
		p.reset_size(), false, 17, 42)
	top.add_child(_fold)
	top.add_child(Ui.button("Готово", done, true, 20, 42))
	var v := Ui.vbox(6)
	_body = v
	all.add_child(v)
	var sets := Ui.hbox(6)
	v.add_child(sets)
	for i in 4:
		var b := Ui.button(Settings.DEF["layout"][1][i], func() -> void: pick_set(i), false, 16, 42)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		sets.add_child(b)
		_sets.append(b)
	for d: Array in [["Размер", 0.5, 2.0], ["Прозрачность", 0.1, 1.0]]:
		var h := Ui.hbox(8)
		var l := Ui.label(d[0], 17)
		l.custom_minimum_size.x = 150
		h.add_child(l)
		var s := OptionRows.slider(d[1], d[2], 0.05, 1.0, func(_x: float) -> void: _apply(), func(x: float) -> String: return "%d%%" % roundi(x * 100))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(s)
		v.add_child(h)
		if d[0] == "Размер": _scale = s.get_meta("slider")
		else: _alpha = s.get_meta("slider")
	var b := Ui.hbox(6)
	v.add_child(b)
	_hide = Ui.button("Скрыть кнопку", func() -> void:
		_c.toggle_selected()
		_sync(), false, 17, 42)
	b.add_child(_hide)
	b.add_child(Ui.button("Шаг назад", func() -> void:
		_c.undo()
		_sync(), false, 17, 42))
	b.add_child(Ui.button("Сбросить", func() -> void:
		_c.reset_layout()
		_sync(), false, 17, 42))
	for x: Button in b.get_children(): x.size_flags_horizontal = SIZE_EXPAND_FILL
	_c.layout_edited.connect(_sync)
	_sync()

func pick_set(i: int) -> void:
	_c.selected = ""
	_c._undo.clear()
	Settings.put("layout", i)
	_sync()

func done() -> void:
	Settings.changed.emit("hud_layout")
	Settings.save()
	queue_free()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled: _c._down(e.index, e.position)
		else: _c._up(e.index, e.position)
	elif e is InputEventScreenDrag: _c._drag(e.index, e.position, e.screen_relative)
	elif not DisplayServer.is_touchscreen_available() and e.device != InputEvent.DEVICE_ID_EMULATION:      # мышь для проверки на компьютере
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _c._down(0, e.position)
			else: _c._up(0, e.position)
		elif e is InputEventMouseMotion: _c._drag(0, e.position, e.relative)

func _sync() -> void:
	for i in 4: Ui.mark_selected(_sets[i], Settings.idx("layout") == i)
	var id := _c.selected
	_name.text = TITLES[id] if id != "" else "Перетащи кнопку пальцем"
	_hide.disabled = not _c.can_hide(id)
	_scale.editable = id != ""
	_alpha.editable = id != ""
	if id == "": return
	var r: Array = _c._pos[id].raw
	_hide.text = "Скрыть кнопку" if r[4] > 0.5 else "Вернуть кнопку"
	_scale.set_value_no_signal(r[2])
	_alpha.set_value_no_signal(r[3])
	for s: HSlider in [_scale, _alpha]: (s.get_parent().get_meta("label") as Label).text = "%d%%" % roundi(s.value * 100)

func _apply() -> void:
	_c.edit_selected(_scale.value, _alpha.value)
