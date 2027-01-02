class_name BuyCard extends Button
## Карточка: модель, цена и остаток после покупки.
var item := ""
var owned := false
var left := 0
func _ready() -> void:
	custom_minimum_size = Vector2(162, 106)
	focus_mode = FOCUS_NONE
	action_mode = ACTION_MODE_BUTTON_PRESS

func _draw() -> void:
	var col := Color("6f7680") if disabled else Ui.MILK
	if owned: draw_rect(Rect2(1, size.y - 5, size.x - 2, 4), Ui.TEAL)
	var ic := Ui.TEAL if owned else col
	if item in Gear.NADES or item == "armor":
		TouchControls.icon(self, "n_" + item, Vector2(size.x * 0.5, 31), 44, ic)
	elif item == "screen":
		for i in 15: draw_rect(Rect2(size.x * 0.5 - 40 + (i % 5) * 16, 11 + (i / 5) * 13, 14, 11), ic)
	else:
		var t := WeaponModels.icon(item)
		var k := minf(126.0 / t.get_width(), 42.0 / t.get_height())
		draw_texture_rect(t, Rect2(Vector2(size.x * 0.5, 31) - t.get_size() * k * 0.5, t.get_size() * k), false, ic)
	var n := Gear.title(item)
	Ui.text(self, Vector2(10, 79), tr(n), 21, col, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	var p := Gear.price(item)
	Ui.text(self, Vector2(size.x - 10, 79), str(p), 20, Ui.AMBER if not disabled else col, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
	var s := tr("Куплено") if owned else (tr("Не хватает %d") % -left if left < 0 else tr("Останется %d") % left)
	Ui.text(self, Vector2(10, 97), s, 12, Ui.TEAL if owned else Ui.GREY)
