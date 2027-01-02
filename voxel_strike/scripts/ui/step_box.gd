class_name StepBox extends StyleBox
## Фирменный ступенчатый срез: правый верхний и левый нижний углы.
var color := Color.WHITE
var cut := 8.0

func _draw(ci: RID, r: Rect2) -> void:
	r = Rect2(r.position.round(), r.size.round())
	if cut <= 0.0:
		RenderingServer.canvas_item_add_rect(ci, r, color)
		return
	var c := cut * 0.5
	for i in 2:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x, r.position.y + i * c, r.size.x - (2 - i) * c, c), color)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x + (i + 1) * c, r.end.y - (2 - i) * c, r.size.x - (i + 1) * c, c), color)
	RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x, r.position.y + 2 * c, r.size.x, r.size.y - 4 * c), color)
