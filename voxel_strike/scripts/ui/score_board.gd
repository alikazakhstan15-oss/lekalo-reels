class_name ScoreBoard extends Control
var arena: MatchArena
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Ui.full(self)
func _process(_d: float) -> void: if visible: queue_redraw()
func _draw() -> void: table(self, arena, Vector2(size.x * 0.5 - 380, 84), 760)

static func table(ci: Control, arena: MatchArena, o: Vector2, w: float) -> void:
	ci.draw_rect(Rect2(o, Vector2(w, 420)), Color(Ui.GRAPHITE, 0.92))
	var y := o.y + 30
	for t: int in [arena.player.team, 1 - arena.player.team]:
		Ui.text(ci, Vector2(o.x + 20, y), ci.tr("Наша команда") if t == arena.player.team else ci.tr("Соперники"), 20, arena.hud.team_color(t))
		for c: Array in [["Выбил", 420], ["Выбыл", 540], ["Точность", 690]]: Ui.text(ci, Vector2(o.x + c[1], y), ci.tr(c[0]), 15, Ui.GREY, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 32
		for f in arena.fighters:
			if f.team != t: continue
			var s: Dictionary = arena.stats[f]
			var col := Ui.AMBER if f == arena.player else (Ui.MILK if f.alive else Color("7b8b94"))
			Ui.text(ci, Vector2(o.x + 20, y), f.display_name, 19, col)
			for c: Array in [[str(s.kills), 420], [str(s.deaths), 540], ["%d%%" % (100 * s.hits / maxi(s.shots, 1)), 690]]: Ui.text(ci, Vector2(o.x + c[1], y), c[0], 19, col, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 30
		y += 14
