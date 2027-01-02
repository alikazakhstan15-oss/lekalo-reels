class_name Minimap extends Control
## Схема карты. Соперник виден, только если его сейчас видит союзник.
var arena: MatchArena
var _tex: Texture2D = load("res://assets/textures/minimap.png")
var _acc := 0.0
const S := Vector2(240, 180)

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	var s := Ui.safe(self)
	position = Vector2(s.x, s.y)
	size = S
	visible = Settings.flag("minimap")
	Settings.changed.connect(func(k: String) -> void: if k == "minimap": visible = Settings.flag("minimap"))

func _process(dt: float) -> void:
	_acc += dt
	if _acc > 0.1:
		_acc = 0.0
		queue_redraw()

func _m(p: Vector3) -> Vector2: return (Vector2(p.x / Breakwater.W, p.z / Breakwater.D) * S).round()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(Ui.GRAPHITE, 0.55))
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, S), false, Color(1, 1, 1, 0.9))
	for k: String in Breakwater.TERMINALS:
		var c := _m(Breakwater.TERMINALS[k])
		if k == "A": for i in 3: draw_rect(Rect2(c + Vector2(-8 + i * 6, 3 - i * 4), Vector2(4, 4 + i * 4)), Color("22595b"))
		else: draw_arc(c, 7, 0.5, TAU - 0.4, 14, Color("22595b"), 3)
	if arena.rules.final_round: draw_rect(Rect2(_m(Breakwater.BEACON) - Vector2(4, 4), Vector2(8, 8)), Ui.AMBER)
	var p := arena.player
	for f in arena.fighters:
		if not f.alive: continue
		var c := _m(f.global_position)
		if f == p:
			var d := Vector2(-sin(f.cmd_yaw), -cos(f.cmd_yaw))
			draw_colored_polygon(PackedVector2Array([c + d * 9, c + d.rotated(2.4) * 6, c + d.rotated(-2.4) * 6]), Ui.AMBER)
		elif f.team == p.team: draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Color("2f6fb0"))
		elif _spotted(f):
			draw_line(c - Vector2(4, 4), c + Vector2(4, 4), Color("c0392b"), 3)
			draw_line(c - Vector2(4, -4), c + Vector2(4, -4), Color("c0392b"), 3)
	if not arena.rules.final_round and arena.module_term == "" and p.team == arena.rules.attackers:
		var q := _m(arena.carrier.global_position if arena.carrier else arena.module_pos)
		draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Ui.AMBER, false, 2)

func _spotted(e: Fighter) -> bool:
	for f: Fighter in arena.bots:
		if f.team == arena.player.team and f.alive and arena.bots[f].target == e and arena.bots[f].target_visible: return true
	return false
