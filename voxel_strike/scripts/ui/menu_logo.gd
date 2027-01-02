class_name MenuLogo extends Control
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(260, 48)
func _draw() -> void:
	var c: Array[Color] = [Color("9cd0b7"), Ui.TEAL, Ui.AMBER]
	for i in 3: draw_rect(Rect2(i * 14, 28 - i * 12, 11, 14 + i * 12), c[i])
	Ui.text(self, Vector2(54, 36), "VOXEL STRIKE", 30, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
