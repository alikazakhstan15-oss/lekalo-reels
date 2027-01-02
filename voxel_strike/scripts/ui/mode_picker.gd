class_name ModePicker extends Control
## Выбор режима перед боем: три карточки со своими условиями.
signal chosen(mode: int)
const MODES := [
	["ПЕРЕХВАТ", "До 4 побед", ["Раунды с покупкой", "Роли меняются после 3-го", "При 3:3 — бой за маяк", "Около 10 минут"]],
	["ДЛИННЫЙ ПЕРЕХВАТ", "До 13 побед", ["Полная экономика", "Роли меняются после 12-го", "При 12:12 — бой за маяк", "Около 40 минут"]],
	["СТЫЧКА", "5 минут", ["Возвращение через 3 секунды", "Всё оружие бесплатно", "До 50 убийств команды", "В статистику не идёт"]]]

func _ready() -> void:
	Ui.full(self)
	var bg := ColorRect.new()
	bg.color = Color(Ui.GRAPHITE, 0.82)
	add_child(Ui.full(bg))
	bg.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: queue_free())
	var c := CenterContainer.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(Ui.full(c))
	var v := Ui.vbox(18)
	c.add_child(v)
	v.add_child(Ui.label("ВЫБЕРИ РЕЖИМ", 44, Ui.MILK, "head"))
	var h := Ui.hbox(16)
	v.add_child(h)
	for i in MODES.size():
		var b := Ui.button("", func() -> void: chosen.emit(i), false, 20, 330)
		b.name = "Mode%d" % i
		b.custom_minimum_size.x = 340
		b.draw.connect(_card.bind(b, i))
		h.add_child(b)
	v.add_child(Ui.button("Назад", queue_free, false, 20, 52))

func _card(b: Button, i: int) -> void:
	var m: Array = MODES[i]
	b.draw_rect(Rect2(1, 1, b.size.x - 2, 4), Ui.BLUE)
	for k in 3:                                # рисунок режима из кубиков
		var q := Vector2(26 + k * 34, 30)
		if i == 2: b.draw_rect(Rect2(q + Vector2(0, (k % 2) * 12), Vector2(26, 26)), Ui.AMBER if k == 1 else Ui.BLUE)
		else: for n in (k + 1) * (i + 1): b.draw_rect(Rect2(q + Vector2(0, 32 - n * 6), Vector2(26, 4)), Ui.BLUE)
	Ui.text(b, Vector2(26, 118), tr(m[0]), 34, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	Ui.text(b, Vector2(26, 150), tr(m[1]), 20, Ui.AMBER)
	for k in 4:
		b.draw_rect(Rect2(26, 188 + k * 32, 7, 7), Ui.BLUE)
		Ui.text(b, Vector2(44, 197 + k * 32), tr(m[2][k]), 17, Color("c3c7cd"))
