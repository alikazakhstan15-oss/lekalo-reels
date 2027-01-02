class_name SeriesPlot extends Control
## Увеличенный разбор серии в градусах: точки, расчётная линия отдачи, прошлая серия серым.
var _cur: Array[Vector2] = []
var _ideal: Array[Vector2] = []
var _old: Array[Vector2] = []
var _num := false

func _ready() -> void:
	custom_minimum_size = Vector2(220, 226)
	mouse_filter = MOUSE_FILTER_IGNORE

func add(recoil: Vector2, spread: Vector2) -> void:
	_ideal.append(recoil)
	_cur.append(recoil + spread)
	queue_redraw()

func push_old() -> void: _old = _cur.duplicate()
func show_numbers() -> void:
	_num = true
	queue_redraw()
func reset_current() -> void:
	_cur.clear()
	_ideal.clear()
	_num = false
	queue_redraw()
func clear() -> void:
	_old.clear()
	reset_current()

func _draw() -> void:
	var top := 2.0
	for a: Array in [_cur, _old]: for p: Vector2 in a: top = maxf(top, maxf(p.y + 0.3, absf(p.x) * 2.0))
	var k := (size.y - 26.0) / top
	var o := Vector2(size.x * 0.5, size.y - 14)
	draw_rect(Rect2(Vector2.ZERO, size), Color("1c2a33"))
	var d := 0.0
	while d <= top:
		draw_line(Vector2(6, o.y - d * k), Vector2(size.x - 6, o.y - d * k), Color(1, 1, 1, 0.07))
		Ui.text(self, Vector2(6, o.y - d * k - 2), "%d°" % int(d), 11, Color(Ui.GREY, 0.7))
		d += 1.0
	draw_line(Vector2(o.x, 6), Vector2(o.x, size.y - 6), Color(1, 1, 1, 0.07))
	for p in _old: draw_rect(Rect2(o + Vector2(p.x, -p.y) * k - Vector2(2, 2), Vector2(4, 4)), Color("7f97a3"))
	for i in range(1, _ideal.size()): draw_line(o + Vector2(_ideal[i - 1].x, -_ideal[i - 1].y) * k, o + Vector2(_ideal[i].x, -_ideal[i].y) * k, Ui.TEAL, 1.5)
	for i in _cur.size():
		var q := o + Vector2(_cur[i].x, -_cur[i].y) * k
		draw_rect(Rect2(q - Vector2(2.5, 2.5), Vector2(5, 5)), Ui.AMBER if i == 0 else Ui.MILK)
		if _num: Ui.text(self, q + Vector2(5 if i % 2 == 0 else -5, 4), str(i + 1), 12, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT if i % 2 == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
