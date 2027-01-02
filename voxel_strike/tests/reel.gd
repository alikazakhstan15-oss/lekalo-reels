extends Node
## Съёмка кадров для ролика: godot --fixed-fps 30 res://tests/reel.tscn -- <папка> <сцена> <кадров> [пропустить секунд]
var main: Node
var _f := 0
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	RenderingServer.render_loop_enabled = false        # нужен --fixed-fps; кадры рисуются только при съёмке
	for i in 10: await get_tree().process_frame
	await call("_" + a[1] + ("_scene" if a[1] in ["tall", "cine"] else ""), float(a[3]) if a.size() > 3 else 1.0)
	RenderingServer.render_loop_enabled = true
	_tall = a[1] in ["tall", "nade", "spray", "cine"]
	process_priority = 1000
	for i in 4: await get_tree().process_frame
	if a[1] in ["play", "tall"]:
		main._world.player.fired.connect(func(_s: Dictionary, h: Dictionary) -> void: print("SHOT ", _f, " ", h.get("killed", false)))
	for i in int(a[2]):
		_f = i
		if has_method("_tick_" + a[1]): call("_tick_" + a[1], i)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		if a[1] in ["hero", "turn"]: im.save_png("%s/%04d.png" % [a[0], i])
		else: im.save_jpg("%s/%04d.jpg" % [a[0], i], 0.93)
	get_tree().quit()

func secs(t: float) -> void: for i in int(t * 30): await get_tree().process_frame

func _smoke(_t: float) -> void:
	main.start_range("rif")
	await secs(1.5)
func _tick_smoke(i: int) -> void:
	var r: Arena = main._world
	if i == 6: r.throw_nade(r.player, "smoke", Vector2(r.player.cmd_yaw, -0.22))

func _bot_play(t: float, hud: bool, s: int) -> void:
	seed(s)
	main.start_match(MatchRules.Mode.SKIRMISH)
	await secs(0.3)
	var w: MatchArena = main._world
	if w._buy: w._buy.close()
	w.try_buy("rif")
	w.try_buy("armor")
	var b := Bot.new()                    # за игрока играет бот: обычный бой, камера из глаз
	w.add_child(b)
	b.setup(w, w.player, 0, 2)
	w.bots[w.player] = b
	if not hud: w.layer.visible = false
	await secs(t)
func _play(t: float) -> void: await _bot_play(t, true, int(OS.get_cmdline_user_args()[4]))
func _scan(_t: float) -> void:            # поиск боя: когда игрок стреляет и попадает
	await _bot_play(0.0, true, int(OS.get_cmdline_user_args()[4]))
	var ev: Array[String] = []
	var n := [0]
	main._world.player.fired.connect(func(_s: Dictionary, h: Dictionary) -> void:
		if h.get("killed", false): ev.append("KILL %.1f" % (n[0] / 30.0))
		elif ev.is_empty() or not ev[-1].begins_with("s%d" % (n[0] / 30)): ev.append("s%d" % (n[0] / 30)))
	main._world.player.died.connect(func(_i: Dictionary) -> void: ev.append("DEAD %.1f" % (n[0] / 30.0)))
	for i in 1200:
		n[0] = i
		await get_tree().process_frame
	print("SCAN ", ev)
func _fight(t: float) -> void: await _bot_play(t, false, 4)

var _m: CharacterModel
func _hero(_t: float) -> void:
	main.queue_free()
	await get_tree().process_frame
	get_viewport().transparent_bg = true
	_m = CharacterModel.new(1, true)
	_m.menu_pose = true
	_m.pose = "calm"
	add_child(_m)
	var c := Camera3D.new()
	c.fov = 24
	c.position = Vector3(0, 1.2, 4.6)
	add_child(c)
	c.make_current()
	for q: Array in [[Vector3(-35, -35, 0), 1.5, Color("fff3dc")], [Vector3(-10, 130, 0), 0.9, Color("9fd0ff")], [Vector3(-60, 40, 0), 0.5, Color.WHITE]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		add_child(l)
func _tick_hero(i: int) -> void:
	_m.look = _m.look.lerp(Vector2(-0.9, 0) if i < 22 else (Vector2(0.9, 0) if i < 48 else Vector2(0, 0)), 0.2)
	_m.idle(1.0 / 30.0, PI)

var _gun := Node3D.new()
func _gun_scene() -> void:
	main.queue_free()
	await get_tree().process_frame
	get_viewport().transparent_bg = true
	add_child(_gun)
	var id := "rif"
	var p := WeaponModels.parts(id)
	var bb: AABB = (p.whole as ArrayMesh).get_aabb()
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = [p.body, p.bolt, p.mag][i]
		m.material_override = Mats.model(id)
		m.position = -bb.get_center() + (WeaponModels.POINTS[id].mag if i == 2 else Vector3.ZERO)
		_gun.add_child(m)
	_gun.scale = Vector3.ONE / bb.size.z
	var c := Camera3D.new()
	c.fov = 30
	c.position = Vector3(0, 0, 2.3)
	add_child(c)
	c.make_current()
	for q: Array in [[Vector3(-40, -30, 0), 1.7, Color("fff3dc")], [Vector3(-10, 140, 0), 1.3, Color("9fd0ff")], [Vector3(10, 30, 0), 0.7, Color.WHITE]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		add_child(l)
func _turn(_t: float) -> void: await _gun_scene()
func _tick_turn(i: int) -> void: _gun.rotation = Vector3(0.12, PI / 2 + TAU * i / 60.0, 0)
func _clip(t: float) -> void:            # бой без интерфейса для карточек
	await _bot_play(t, false, int(OS.get_cmdline_user_args()[4]))

var _tall := false                       # вертикальный кадр: держим ширину обзора, чтобы оружие влезало целиком
func _process(d: float) -> void:
	var c := get_viewport().get_camera_3d()
	if _tall and c and not _cine:
		c.keep_aspect = Camera3D.KEEP_WIDTH
		c.fov = 62
		main._world.rig.view.position = Vector3(-0.10, 0.03, 0)
	if _cine and _tall: _follow(d)
var _cine: Camera3D
var _tg: Fighter
var _off := Vector3(0.7, 0.1, 2.1)
var _cy := 0.0
func _cine_scene(t: float) -> void:      # камера рядом с бойцом: аргументы зерно, номер бойца, ракурс
	var a := OS.get_cmdline_user_args()
	await _bot_play(t, false, int(a[4]))
	_cine = Camera3D.new()
	_cine.keep_aspect = Camera3D.KEEP_WIDTH
	_cine.fov = 58
	_cine.far = 300
	main._world.add_child(_cine)
	_cine.make_current()
	main._world.rig.view.scale = Vector3.ONE * 0.001
	_tg = main._world.fighters[int(a[5])]
	_cy = _tg.cmd_yaw
	if int(a[6]) == 1: _off = Vector3(-0.9, -0.5, -2.3)
	_tg.fired.connect(func(_s: Dictionary, h: Dictionary) -> void: print("SHOT ", _f, " ", h.get("killed", false)))
func _follow(d: float) -> void:
	if not _tg.alive:
		for f: Fighter in main._world.fighters:
			if f.alive and f != main._world.player and (not _tg.alive or f.global_position.distance_to(_cine.global_position) < _tg.global_position.distance_to(_cine.global_position)): _tg = f
	_cy = lerp_angle(_cy, _tg.cmd_yaw, 1.0 - exp(-d * 6.0))
	var p := _tg.global_position + Vector3.UP * 1.45
	var at := p + Basis(Vector3.UP, _cy) * _off
	var h := Ballistics.ray(main._world.get_world_3d().direct_space_state, p, at, Ballistics.MASK_WORLD)
	if h: at = p.lerp(h.position, 0.85)
	_cine.global_position = at
	_cine.look_at(p + (Basis(Vector3.UP, _cy) * Vector3(0.25, 0, -6) if _off.z > 0 else Vector3.ZERO))
	_cine.make_current()
func _tall_scene(t: float) -> void: await _bot_play(t, false, int(OS.get_cmdline_user_args()[4]))
func _nade(_t: float) -> void:
	main.start_range("rif")
	await secs(1.5)
	main._world.layer.visible = false
func _tick_nade(i: int) -> void:
	var r: Arena = main._world
	if i == 2: r.throw_nade(r.player, "frag", Vector2(r.player.cmd_yaw + 0.02, -0.3))
	if i == 50: r.throw_nade(r.player, "smoke", Vector2(r.player.cmd_yaw + 0.02, -0.28))

var _base := Vector3.ZERO
var _fw := Vector3.ZERO
func _blast(_t: float) -> void:          # граната и дым крупно, камера стоит на полигоне
	main.start_range("rif")
	await secs(1.5)
	var r: Arena = main._world
	r.layer.visible = false
	_fw = Basis(Vector3.UP, r.player.cmd_yaw) * Vector3.FORWARD
	_base = r.player.global_position
	_tall = false
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = 55
	r.add_child(c)
	c.global_position = _base + _fw * 8.8 + Vector3.UP * 0.9
	for l: Node in r.find_children("*", "Label3D", true, false): l.visible = false
	c.look_at(_base + _fw * 15.0 + Vector3.UP * 1.9)
	_cine = c
	r.rig.view.scale = Vector3.ONE * 0.001
func _tick_blast(i: int) -> void:
	var r: Arena = main._world
	_cine.make_current()
	if i == 1: r.throw_nade(r.player, "frag", Vector2(r.player.cmd_yaw, -0.1))
	if i == 75: r.throw_nade(r.player, "smoke", Vector2(r.player.cmd_yaw, -0.1))
	for n in r.nades.get_children():
		if i % 15 == 0 and n is Node3D: print("N ", i, " ", (n.global_position - _base).dot(_fw), " ", n.global_position.y - _base.y)
