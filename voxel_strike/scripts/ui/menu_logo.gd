class_name MenuLogo extends Control
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(218, 48)
func _draw() -> void:
	for i in 3: draw_rect(Rect2(i * 10.5, 30 - i * 10.5, 11, 11), Ui.MILK)
	draw_rect(Rect2(47, 5, 1.5, 35), Color(Ui.MILK, 0.6))
	Ui.text(self, Vector2(60, 35), "VOXEL STRIKE", 36, Ui.MILK, HORIZONTAL_ALIGNMENT_LEFT, -1, "head")
