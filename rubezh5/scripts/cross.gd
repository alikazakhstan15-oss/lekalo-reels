class_name Cross
const COLS := [Color(.35,1,.45), Color(.3,.95,1), Color.WHITE, Color(1,.95,.25), Color(1,.3,.25), Color(1,.4,.95), Color(1,.6,.15), Color(.35,.5,1)]
const NAMES := ["Зелёный","Голубой","Белый","Жёлтый","Красный","Розовый","Оранжевый","Синий"]
static func draw(c: CanvasItem, o: Vector2, spread: float, enemy: bool) -> void:
	var g := Game.cfg; var col: Color = COLS[g.cross % COLS.size()]
	if enemy: col = Color(1,.25,.2) if g.cross != 4 else Color.WHITE
	col.a = g.cr_alpha; var k := Color(0,0,0, .75 * g.cr_alpha); var gap: float = g.cr_gap + spread; var L: float = g.cr_len; var t: float = g.cr_thick
	for d in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
		if L < .5 or (g.cr_t and d.y < 0): continue
		if g.cr_out: c.draw_line(o + d*(gap-1), o + d*(gap+L+1), k, t+2)
		c.draw_line(o + d*gap, o + d*(gap+L), col, t)
	if g.cr_dot: var r := Vector2.ONE * maxf(t, 2); c.draw_rect(Rect2(o - r/2 - Vector2.ONE, r + Vector2.ONE*2), k if g.cr_out else Color(0,0,0,0)); c.draw_rect(Rect2(o - r/2, r), col)
