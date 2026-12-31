class_name LayoutEdit extends Control
## Редактор раскладки: перетащи кнопку пальцем.
var drag := ""
var done: Callable
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); theme = UI.theme(); mouse_filter = MOUSE_FILTER_STOP
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); h.position.y = 40; h.add_theme_constant_override("separation", 12); add_child(h); h.grow_horizontal = GROW_DIRECTION_BOTH
	h.add_child(UI.btn("Сбросить", func(): Game.cfg.layout = {}; queue_redraw())); h.add_child(UI.primary("Готово", func(): Game.save(); done.call(); queue_free(), 22, Vector2(160, 50)))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == 1:
		drag = ""
		if e.pressed:
			for n in TouchPad.DEF:
				if TouchPad.pos(n, size).distance_to(e.position) < TouchPad.rad(n): drag = n
	elif e is InputEventMouseMotion and drag != "":
		var r := TouchPad.rad(drag); Game.cfg.layout[drag] = [clampf(e.position.x, r, size.x - r) / size.x, clampf(e.position.y, r, size.y - r) / size.y]
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.04,.05,.07,.94)); var f := get_theme_default_font()
	draw_string(f, Vector2(0, 150), "Перетащи кнопки туда, где удобно. Стик появляется под пальцем в %s половине." % ("правой" if Game.cfg.swap else "левой"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(.8,.84,.9))
	for n in TouchPad.DEF:
		var p := TouchPad.pos(n, size); var r := TouchPad.rad(n); TouchPad.draw(self, n, p, r, drag == n, maxf(.5, Game.cfg.btn_alpha)); draw_string(f, p + Vector2(-60, r + 18), TouchPad.NAMES[n], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(.8,.84,.9))
