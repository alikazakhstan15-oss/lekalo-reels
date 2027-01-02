class_name HudEditor extends Control
## Редактор кнопок: перетаскивание, масштаб, прозрачность, отмена и сброс.
var _c := TouchControls.new()
var _scale: HSlider
var _alpha: HSlider
var _name: Label

func _ready() -> void:
	Ui.full(self)
	var bg := ColorRect.new()
	bg.color = Color("5d7078")
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(Ui.full(bg))
	mouse_filter = MOUSE_FILTER_IGNORE
	_c.editing = true
	add_child(_c)
	var p := PanelContainer.new()
	add_child(p)
	p.custom_minimum_size.x = 640
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 8
	var v := Ui.vbox(6)
	p.add_child(v)
	_name = Ui.label("Перетащи кнопку пальцем", 18, Ui.TEAL)
	v.add_child(_name)
	for d: Array in [["Размер", 0.6, 1.8], ["Прозрачность", 0.15, 1.0]]:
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
	var b := Ui.hbox(8)
	v.add_child(b)
	b.add_child(Ui.button("Шаг назад", _c.undo, false, 17, 44))
	b.add_child(Ui.button("Сбросить раскладку", _c.reset_layout, false, 17, 44))
	b.add_child(Ui.button("Готово", func() -> void:
		Settings.changed.emit("hud_layout")
		Settings.save()
		queue_free(), true, 18, 44))
	_c.layout_edited.connect(func() -> void:
		var r: Array = _c._pos[_c.selected].raw
		_scale.set_value_no_signal(r[2])
		_alpha.set_value_no_signal(r[3]))

func _apply() -> void:
	_c.edit_selected(_scale.value, _alpha.value)
