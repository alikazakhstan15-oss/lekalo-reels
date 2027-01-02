class_name PauseMenu extends Control
signal closed
signal exit
func _ready() -> void:
	Ui.full(self)
	var bg := ColorRect.new()
	bg.color = Color(Ui.GRAPHITE, 0.6)
	add_child(Ui.full(bg))
	var c := CenterContainer.new()
	add_child(Ui.full(c))
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(380, 0)
	c.add_child(p)
	var v := Ui.vbox(12)
	p.add_child(v)
	v.add_child(Ui.label("ПАУЗА", 40, Ui.MILK, "head"))
	v.add_child(Ui.button("Продолжить", close, true, 24, 60))
	v.add_child(Ui.button("Настройки", func() -> void:
		var s := SettingsPanel.new()
		add_child(s), false, 20, 56))
	v.add_child(Ui.button("Раскладка кнопок", func() -> void: add_child(HudEditor.new()), false, 20, 56))
	v.add_child(Ui.button("Выйти в меню", func() -> void: exit.emit(), false, 20, 56))

func close() -> void:
	closed.emit()
	queue_free()
