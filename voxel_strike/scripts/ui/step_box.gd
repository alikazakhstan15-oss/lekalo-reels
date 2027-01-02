class_name StepBox extends StyleBox
## Прямоугольник с тонкой рамкой — основной элемент интерфейса.
var color := Color.WHITE
var border := Color(1, 1, 1, 0.0)
var line := 1.0
var under := Color(1, 1, 1, 0.0)      ## черта снизу

func _draw(ci: RID, r: Rect2) -> void:
	r = Rect2(r.position.round(), r.size.round())
	RenderingServer.canvas_item_add_rect(ci, r, color)
	if under.a > 0.0: RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x, r.end.y - 4, r.size.x, 4), under)
	if border.a <= 0.0: return
	for q: Rect2 in [Rect2(r.position, Vector2(r.size.x, line)), Rect2(r.position.x, r.end.y - line, r.size.x, line), Rect2(r.position.x, r.position.y + line, line, r.size.y - 2 * line), Rect2(r.end.x - line, r.position.y + line, line, r.size.y - 2 * line)]:
		RenderingServer.canvas_item_add_rect(ci, q, border)
