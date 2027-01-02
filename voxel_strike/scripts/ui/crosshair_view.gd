class_name CrosshairView extends Control
## Прицел по физической пиксельной сетке. Не влияет на механику.
var profile: Dictionary = {}       ## пусто — активный профиль
var fighter: Fighter
var camera: Camera3D
var sample_gap := 0.0
var _sig := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	var c := current()
	var gap := 0.0
	var off := Vector2.ZERO
	var k := get_viewport().get_final_transform().get_scale().y * get_global_transform().get_scale().y
	if fighter and camera and fighter.alive and fighter.weapon():
		var h := size.y * k * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
		if c.mode == 1: gap = tan(deg_to_rad(fighter.current_spread())) * h
		if c.mode == 2:
			var r := fighter.weapon().recoil_offset()
			off = Vector2(tan(deg_to_rad(r.x)), -tan(deg_to_rad(r.y))) * h
		visible = not (fighter.scope_t > 0.5)
	elif fighter: visible = false
	elif c.mode == 1: gap = sample_gap
	var s := "%s|%d|%s|%s|%.2f" % [CrosshairData.encode(c), roundi(gap), off.round(), size, k]
	if s != _sig:
		_sig = s
		set_meta("gap", roundi(gap))
		set_meta("off", off.round())
		set_meta("k", k)
		queue_redraw()

func current() -> Dictionary: return profile if not profile.is_empty() else Settings.crosshair()

func _draw() -> void:
	var c := current()
	var k: float = get_meta("k", 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / k)
	var u := maxi(1, roundi(k))            # один «пиксель» прицела
	var o: Vector2 = (size * k * 0.5).round() + (get_meta("off", Vector2.ZERO) as Vector2)
	var gap: int = c.gap * u + int(get_meta("gap", 0))
	var t: int = c.thick * u
	var l: int = c.len * u
	var h := floori(t * 0.5)
	var rects: Array[Rect2] = []
	if l > 0:
		rects.append(Rect2(o.x + gap, o.y - h, l, t))
		rects.append(Rect2(o.x - gap - l, o.y - h, l, t))
		rects.append(Rect2(o.x - h, o.y + gap, t, l))
		if c.top: rects.append(Rect2(o.x - h, o.y - gap - l, t, l))
	if c.dot:
		var d: int = c.dot_size * u
		rects.append(Rect2(o.x - floori(d * 0.5), o.y - floori(d * 0.5), d, d))
	var a: float = c.alpha / 100.0
	if c.outline:
		var oc := Color(c.ocolor as String)
		oc.a = a
		for r in rects: draw_rect(r.grow(c.othick * u), oc)
	var col := Color(c.color as String)
	col.a = a
	for r in rects: draw_rect(r, col)
