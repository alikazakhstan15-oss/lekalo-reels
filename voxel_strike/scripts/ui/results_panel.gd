class_name ResultsPanel extends Control
signal again
signal leave
var arena: MatchArena
func _ready() -> void:
	Ui.full(self)
	var h := Ui.hbox(16)
	add_child(h)
	h.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	h.grow_horizontal = GROW_DIRECTION_BOTH
	h.grow_vertical = GROW_DIRECTION_BEGIN
	h.offset_top = -24
	h.offset_bottom = -24
	var a := Ui.button("Ещё матч", func() -> void: again.emit(), true, 24, 58)
	a.custom_minimum_size.x = 260
	h.add_child(a)
	var l := Ui.button("В меню", func() -> void: leave.emit(), false, 20, 58)
	l.custom_minimum_size.x = 200
	h.add_child(l)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.GRAPHITE, 0.72))
	var r := arena.rules
	var t := arena.player.team
	var cx := size.x * 0.5
	Ui.text(self, Vector2(cx, 60), tr("НИЧЬЯ") if r.winner < 0 else (tr("ПОБЕДА") if r.winner == t else tr("ПОРАЖЕНИЕ")), 48, Ui.MILK if r.winner < 0 else (Ui.TEAL if r.winner == t else Ui.RED), HORIZONTAL_ALIGNMENT_CENTER, -1, "head")
	Ui.draw_digits(self, "%d:%d" % [r.score[t], r.score[1 - t]], Vector2(cx, 88), 36, Ui.MILK)
	ScoreBoard.table(self, arena, Vector2(cx - 380, 118), 760)
	if r.history.is_empty(): return
	var w := minf(40.0, (size.x - 80.0) / r.history.size())
	var x := cx - w * 0.5 * r.history.size()
	for h in r.history:
		var c := Color("7b8b94") if h.team < 0 else arena.hud.team_color(h.team)
		draw_rect(Rect2(x, 550, w - 6, 34), c)
		Ui.draw_digits(self, str(h.round), Vector2(x + (w - 6) * 0.5, 567), 20, Ui.GRAPHITE)
		x += w
	Ui.text(self, Vector2(cx, 610), tr("Последний раунд: ") + tr(r.history.back().reason), 18, Ui.GREY, HORIZONTAL_ALIGNMENT_CENTER)
