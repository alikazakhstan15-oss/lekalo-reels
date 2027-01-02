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
	await call("_" + a[1], float(a[3]) if a.size() > 3 else 1.0)
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	if a[1] == "play":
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
