class_name Minimap extends Control
## Радар. Соперник виден, только если его сейчас видит союзник.
const BASE := 190.0
var arena: MatchArena
var _tex: Texture2D = load("res://assets/textures/minimap.png")
var _acc := 0.0
var _r := 95.0
var _ppm := 4.0                    ## пикселей на метр
var _rot := 0.0
var _mid := Vector2.ZERO           ## точка карты в центре радара
var _sq := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	var s := Ui.safe(self)
	position = Vector2(s.x, s.y)
	_setup("")
	Settings.changed.connect(_setup)

func _setup(k: String) -> void:
	if k != "" and k != "minimap" and k != "radar_size": return
	visible = Settings.flag("minimap")
	size = Vector2(BASE, BASE) * Settings.num("radar_size")

func _process(dt: float) -> void:
	_acc += dt
	if _acc > 0.033:
		_acc = 0.0
		queue_redraw()

func _xz(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
func _m(p: Vector3) -> Vector2: return size * 0.5 + ((_xz(p) - _mid) * _ppm).rotated(_rot)

## Значок за границей прижимается к краю.
func _edge(c: Vector2) -> Vector2:
	var v := c - size * 0.5
	return size * 0.5 + (v.clamp(Vector2(-_r, -_r), Vector2(_r, _r)) if _sq else v.limit_length(_r))

func _draw() -> void:
	var p := arena.player
	_r = size.x * 0.5 - 5
	_sq = Settings.flag("radar_square")
	_ppm = size.x * Settings.num("radar_zoom") / 32.0
	_rot = p.cmd_yaw if Settings.flag("radar_rotate") else 0.0
	_mid = _xz(p.global_position)
	var world := Vector2(Breakwater.W, Breakwater.D)
	if not Settings.flag("radar_center"):        # карта заполняет радар, игрок сдвигается к краю
		var half := Vector2(_r, _r) / _ppm
		_mid = Vector2(world.x / 2 if half.x * 2 > world.x else clampf(_mid.x, half.x, world.x - half.x), world.y / 2 if half.y * 2 > world.y else clampf(_mid.y, half.y, world.y - half.y))
	var c := size * 0.5
	var shape := PackedVector2Array()
	if _sq: shape = PackedVector2Array([c + Vector2(-_r, -_r), c + Vector2(_r, -_r), c + Vector2(_r, _r), c + Vector2(-_r, _r)])
	else: for i in 48: shape.append(c + Vector2.from_angle(i * TAU / 48) * _r)
	draw_colored_polygon(shape, Color(0.04, 0.06, 0.07, Settings.num("radar_alpha")))
	var quad := PackedVector2Array()
	for q: Vector2 in [Vector2.ZERO, Vector2(world.x, 0), world, Vector2(0, world.y)]: quad.append(_m(Vector3(q.x, 0, q.y)))
	for poly in Geometry2D.intersect_polygons(shape, quad):
		var uv := PackedVector2Array()
		for q in poly: uv.append(((q - c).rotated(-_rot) / _ppm + _mid) / world)
		draw_colored_polygon(poly, Color(1, 1, 1, 0.85), uv, _tex)
	shape.append(shape[0])
	draw_polyline(shape, Color(0, 0, 0, 0.6), 2)
	for k: String in Breakwater.TERMINALS: Ui.text(self, size * 0.5 + (_edge(_m(Breakwater.TERMINALS[k])) - size * 0.5) * 0.9 + Vector2(0, 7), "А" if k == "A" else "Б", 18, Color("f5e070"), HORIZONTAL_ALIGNMENT_CENTER, -1, "head")
	if arena.rules.final_round: draw_rect(Rect2(_edge(_m(Breakwater.BEACON)) - Vector2(4, 4), Vector2(8, 8)), Ui.AMBER)
	var team := arena.hud.team_color(p.team)
	for f in arena.fighters:
		if not f.alive or f == p: continue
		var q := _edge(_m(f.global_position))
		if f.team == p.team: _dot(q, -f.cmd_yaw + _rot, team)
		elif _spotted(f): draw_circle(q, 5, Color("e0352b"))
	if not arena.rules.final_round and arena.module_term == "" and p.team == arena.rules.attackers:
		draw_rect(Rect2(_edge(_m(arena.carrier.global_position if arena.carrier else arena.module_pos)) - Vector2(6, 6), Vector2(12, 12)), Ui.AMBER, false, 2)
	if p.alive: _dot(_m(p.global_position), -p.cmd_yaw + _rot, Ui.MILK)

func _dot(c: Vector2, a: float, col: Color) -> void:
	var d := Vector2.UP.rotated(a)
	draw_colored_polygon(PackedVector2Array([c + d * 10, c + d.rotated(1.0) * 5, c + d.rotated(-1.0) * 5]), col)
	draw_circle(c, 5, col)

func _spotted(e: Fighter) -> bool:
	for f: Fighter in arena.bots:
		if f.team == arena.player.team and f.alive and arena.bots[f].target == e and arena.bots[f].target_visible: return true
	return false
