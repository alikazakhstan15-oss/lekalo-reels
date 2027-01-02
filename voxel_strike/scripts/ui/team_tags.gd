class_name TeamTags extends Control
## Метки союзников над головой, видны сквозь стены и бледнеют возле прицела.
var arena: Arena

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	process_priority = 11

func _process(_dt: float) -> void: queue_redraw()

func _draw() -> void:
	var mode := Settings.idx("teamid")
	var p := arena.player
	if mode == 3 or p == null or p.scope_t > 0.5: return
	var cam := arena.rig.camera
	var col := arena.hud.team_color(p.team)
	for f in arena.fighters:
		if f == p or not f.alive or f.team != p.team or f == arena.rig.spectate: continue
		var w := f.prev_pos.lerp(f.global_position, Engine.get_physics_interpolation_fraction()) + Vector3.UP * (f.eye_height() + 0.5)
		if cam.is_position_behind(w): continue
		var c := cam.unproject_position(w)
		var a := clampf(c.distance_to(size * 0.5) / 120.0, 0.25, 0.9)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -8), c + Vector2(6, -8), c]), Color(col, a))
		if mode > 1 or w.distance_to(cam.global_position) > 30.0: continue
		Ui.text(self, c + Vector2(0, -13 if mode == 1 else -21), f.display_name, 14, Color(Ui.MILK, a), HORIZONTAL_ALIGNMENT_CENTER)
		if mode == 0:
			draw_rect(Rect2(c + Vector2(-20, -16), Vector2(40, 4)), Color(0, 0, 0, a * 0.6))
			draw_rect(Rect2(c + Vector2(-20, -16), Vector2(0.4 * f.health, 4)), Color(col, a))
