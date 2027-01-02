class_name BuyCard extends Button
## Карточка: модель, цена и остаток после покупки.
var item := ""
var owned := false
var left := 0
func _ready() -> void:
	custom_minimum_size = Vector2(204, 138)
	focus_mode = FOCUS_NONE
	action_mode = ACTION_MODE_BUTTON_PRESS

func _draw() -> void:
	var col := Color("6f7680") if disabled else Ui.MILK
	if owned: draw_rect(Rect2(1, size.y - 5, size.x - 2, 4), Ui.TEAL)
	var ic := Ui.TEAL if owned else col
	if item == "screen":
		for i in 15: draw_rect(Rect2(size.x * 0.5 - 52 + (i % 5) * 21, 16 + (i / 5) * 17, 18, 14), ic)
	else:
		var t := WeaponModels.icon(item)
		var k := minf(160.0 / t.get_width(), 54.0 / t.get_height())
		draw_texture_rect(t, Rect2(Vector2(size.x * 0.5, 42) - t.get_size() * k * 0.5, t.get_size() * k), false, ic)
	var n := "ШИРМА" if item == "screen" else WeaponData.get_by_id(item).title
	Ui.text(self, Vector2(14, 102), tr(n), 27, col, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	var p := Loadout.SCREEN_PRICE if item == "screen" else WeaponData.get_by_id(item).price
	Ui.text(self, Vector2(size.x - 14, 102), str(p), 24, Ui.AMBER if not disabled else col, HORIZONTAL_ALIGNMENT_RIGHT, -1, "head")
	var s := tr("Куплено") if owned else (tr("Не хватает %d") % -left if left < 0 else tr("Останется %d") % left)
	Ui.text(self, Vector2(14, 124), s, 14, Ui.TEAL if owned else Ui.GREY)
