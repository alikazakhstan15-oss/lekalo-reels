class_name BuyCard extends Button
## Карточка: модель, цена и остаток после покупки.
var item := ""
var owned := false
var left := 0
const SIL := {"rif": [[0, 8, 22, 9], [18, 5, 40, 12], [26, 2, 24, 3], [58, 7, 26, 9], [84, 10, 18, 4], [102, 8, 6, 8], [30, 17, 7, 12], [44, 17, 9, 18]],
	"roy": [[14, 4, 4, 18], [18, 9, 14, 4], [30, 4, 42, 15], [72, 7, 22, 9], [36, 19, 7, 12], [52, 19, 7, 24], [66, 19, 6, 9]],
	"linza": [[0, 9, 14, 14], [12, 10, 50, 9], [62, 11, 54, 5], [30, 0, 28, 9], [26, 19, 7, 11], [44, 19, 11, 9]],
	"screen": [[20, 0, 10, 10], [34, 0, 10, 10], [48, 0, 10, 10], [62, 0, 10, 10], [27, 13, 10, 10], [41, 13, 10, 10], [55, 13, 10, 10], [69, 13, 10, 10], [20, 26, 10, 10], [34, 26, 10, 10], [48, 26, 10, 10], [62, 26, 10, 10]]}

func _ready() -> void:
	custom_minimum_size = Vector2(186, 190)
	focus_mode = FOCUS_NONE
	action_mode = ACTION_MODE_BUTTON_PRESS

func _draw() -> void:
	var col := Color("7b8b94") if disabled else Ui.MILK
	if owned: draw_rect(Rect2(8, size.y - 8, size.x - 16, 4), Ui.TEAL)
	for r: Array in SIL[item]: draw_rect(Rect2(Vector2(size.x * 0.5 - 76, 28) + Vector2(r[0], r[1]) * 1.35, Vector2(r[2], r[3]) * 1.35), Ui.TEAL if owned else col)
	var t := "ШИРМА" if item == "screen" else WeaponData.get_by_id(item).title
	Ui.text(self, Vector2(16, 118), tr(t), 26, col, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
	var p := Loadout.SCREEN_PRICE if item == "screen" else WeaponData.get_by_id(item).price
	Ui.text(self, Vector2(16, 145), str(p), 21, Ui.AMBER if not disabled else col)
	var s := tr("Куплено") if owned else (tr("Не хватает %d") % -left if left < 0 else tr("Останется %d") % left)
	Ui.text(self, Vector2(16, 170), s, 15, Ui.TEAL if owned else Ui.GREY)
