extends CanvasLayer
## Просмотр хайлайта: камера за плечом, замедление на убийствах.
var m: Match
var clip: Dictionary
var cam: Camera3D
var t := 0.0
var ei := 0
var ui: Control
var bars := 1.0
var kills := []
var over := false
var cut_t := 0.0
func _ready() -> void:
	layer = 6; clip = Game.match_opts.clip; cam = Camera3D.new(); m.add_child(cam); cam.current = true; cam.fov = 58; cam.near = .05
	for e in clip.evs:
		if e[1] == "kill" and e[2][0] == clip.who: kills.append(e[0])
	ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.theme = UI.theme(); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(ui); ui.draw.connect(_paint)
	var h := HBoxContainer.new(); h.position = Vector2(24, 16); h.add_theme_constant_override("separation", 10); ui.add_child(h); h.add_child(UI.btn("Назад", func(): Game.open_page = "clips"; Game.to_menu())); h.add_child(UI.btn("Сначала", rewind))
	rewind()
func rewind() -> void:

	t = clip.frames[0][0]; ei = 0; over = false; m.feed.clear(); m.fx.clear()
	for i in m.actors.size():
		var f: Array = clip.frames[0][1][i]; var a := m.actors[i]; a.spawn(f[0], f[1])
		if not f[6]: a.alive = false; a.visible = false; a.body.die()
	m.apply_fast(clip.frames[0][1]); _snap_cam(1.0)
func _process(dt: float) -> void:
	if m.actors.is_empty(): return
	var slow := 1.0
	for k in kills:
		if t > k - .22 and t < k + .5: slow = .3
	if not over: t += dt * slow; m.now = t
	for a in m.actors: a.set_physics_process(not over)
	var fr: Array = clip.frames
	for i in range(fr.size() - 1, -1, -1):
		if fr[i][0] <= t: m.apply_fast(fr[i][1]); break
	while ei < clip.evs.size() and clip.evs[ei][0] <= t:
		m.apply_ev(clip.evs[ei][1], clip.evs[ei][2]); ei += 1
	if t >= fr[-1][0]: over = true
	_snap_cam(minf(1, dt * 12)); ui.queue_redraw()
func _snap_cam(k: float) -> void:
	var a := m.actors[clip.who]; var f := a.look_dir(); var r := f.cross(Vector3.UP).normalized(); var o := a.eye() + Vector3(0, .18, 0); var to := o - f * 1.5 + r * .5
	var hit := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, to, 1)) if m.is_inside_tree() else {}
	if not hit.is_empty(): to = o.lerp(hit.position, .8)
	cam.global_position = cam.global_position.lerp(to, k); cam.global_basis = cam.global_basis.slerp(Basis.looking_at(f), k).orthonormalized()
func _paint() -> void:
	var S := ui.size; var f := ui.get_theme_default_font(); ui.draw_rect(Rect2(0, S.y - 74, S.x, 74), Color(0,0,0,.72)); ui.draw_rect(Rect2(0, 0, S.x, 74), Color(0,0,0,.72))
	ui.draw_string(f, Vector2(30, S.y - 28), clip.title, 0, -1, 30, UI.ACC); ui.draw_string(f, Vector2(0, S.y - 30), "%s, %s" % [clip.nick, Game.MAPS[clip.map].name], 2, S.x - 30, 20, Color.WHITE)
	var a: float = clip.frames[0][0]; var b: float = clip.frames[-1][0]; ui.draw_rect(Rect2(0, S.y - 78, S.x, 4), Color(1,1,1,.2)); ui.draw_rect(Rect2(0, S.y - 78, S.x * clampf((t - a) / (b - a), 0, 1), 4), UI.ACC)
	for k in kills: ui.draw_rect(Rect2(S.x * (k - a) / (b - a) - 2, S.y - 84, 4, 14), Color(1,.3,.25))
	var y := 92.0
	for q in m.feed:
		var s := "%s  >  %s%s" % [q.k, q.v, "  в голову" if q.hs else ""]; ui.draw_string_outline(f, Vector2(0, y + 18), s, 2, S.x - 24, 19, 5, Color(0,0,0,.6)); ui.draw_string(f, Vector2(0, y + 18), s, 2, S.x - 24, 19, Color.WHITE); y += 28
