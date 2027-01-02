class_name CalibrationRow extends VBoxContainer
## Калибровка: проведи пальцем так, как удобно поворачиваться на 180°.
var _total := 0.0
var _label: Label

func _ready() -> void:
	_label = Ui.label("Проведи пальцем для поворота на 180°", 17, Ui.GREY)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)
	var p := ColorRect.new()
	p.color = Color("22313b")
	p.custom_minimum_size = Vector2(0, 90)
	add_child(p)
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.pressed: _total = 0.0
			elif absf(_total) > 0.08:
				Settings.put("sens", snappedf(180.0 / absf(_total) / PlayerRig.TURN, 0.05))
				_label.text = tr("Новая чувствительность: %.2f") % Settings.num("sens")
				Sfx.ui("ui_ok")
		elif e is InputEventMouseMotion and e.button_mask: _total += e.screen_relative.x / maxf(1.0, get_window().size.x))
