extends Node
## Снимки экранов для визуальной проверки: godot res://tests/shots.tscn -- <папка> <сцены через запятую>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await wait(20)
	for s in a[1].split(","):
		print("shot ", s)
		await call("_" + s, main)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir + "/" + s + ".png")
	get_tree().quit()

func wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func secs(t: float) -> void:   # отрисовка выключена, пока ждём; нужен --fixed-fps 60
	RenderingServer.render_loop_enabled = false
	await wait(int(t * 60))
	RenderingServer.render_loop_enabled = true
	await wait(5)
func _menu(_m: Node) -> void: await secs(1.0)
func _arsenal(m: Node) -> void:
	m._ui.show_page("Арсенал")
	await secs(0.8)
func _settings(m: Node) -> void:
	m._ui.add_child(SettingsPanel.new())
	await secs(0.3)
func _range(m: Node) -> void:
	m.start_range("rif")
	await secs(1.0)
func _spray(m: Node) -> void:
	m._world.rig.action("fire", true)
	await secs(1.3)
func _spray_end(m: Node) -> void:
	m._world.rig.action("fire", false)
	await secs(0.6)
func _reload(m: Node) -> void:
	m._world.rig.action("reload", true)
	await secs(0.75)
func _tuning(m: Node) -> void:
	m._world.toggle_side()
	await secs(1.5)
func _inspect(m: Node) -> void:
	await secs(2.0)
	m._world.rig.action("inspect", true)
	await secs(0.7)
func _next(m: Node) -> void:
	m._world.next_weapon()
	await secs(0.8)
func _next2(m: Node) -> void: await _next(m)
func _next3(m: Node) -> void: await _next(m)
func _match(m: Node) -> void:
	seed(4)
	m.start_match()
	await secs(0.6)
func _round(m: Node) -> void:
	m._world._buy.close()
	await secs(13.0)
	m._world.player.invulnerable = true
func _walk(m: Node) -> void:
	m._world.player.cmd_yaw = -PI / 2
	m._world.rig.move_input(Vector2(0.2, 1))
	await secs(3.2)
func _view(m: Node, p: Vector3, yaw: float, pitch := 0.0) -> void:
	m._world.rig.move_input(Vector2.ZERO)
	m._world.player.spawn(p, yaw)
	m._world.player.cmd_pitch = pitch
	await secs(0.4)
func _quay(m: Node) -> void: await _view(m, Vector3(13, 0, 10.5), -1.3, 0.05)
func _terma(m: Node) -> void: await _view(m, Vector3(38.5, 0, 10.5), -1.25)
func _yard(m: Node) -> void: await _view(m, Vector3(25, 0, 20), -2.0, 0.08)
func _canal(m: Node) -> void: await _view(m, Vector3(24, 0, 40), -PI / 2, -0.1)
func _termb(m: Node) -> void: await _view(m, Vector3(53, 0, 37), 1.9)
func _market(m: Node) -> void: await _view(m, Vector3(6, 0, 35), -2.2, 0.02)
func _ally(m: Node) -> void:
	var w: Node = m._world
	var f: Fighter = w.fighters[1]
	for x in w.fighters: if x.alive and x.is_bot and x.team == 0: f = x
	w.player.spawn(f.global_position + Basis(Vector3.UP, f.cmd_yaw) * Vector3(0.8, 0, -2.6), f.cmd_yaw + PI - 0.3)
	await secs(0.1)
func _dead(m: Node) -> void:
	m._world.player.eliminate({"victim": m._world.player, "from": m._world.fighters[6], "weapon": "rif", "zone": "head", "amount": 100})
	await secs(1.0)
func _results(m: Node) -> void:
	m._world.rules.history.append({"team": 0, "reason": "Защита выбыла", "round": 1})
	m._world.rules.winner = 0
	m._world._on_match_end(0)
	await secs(0.3)
func _en(m: Node) -> void:
	Settings.put("lang", 1)
	m.show_menu()
	await secs(0.6)
func _en_arsenal(m: Node) -> void: await _arsenal(m)
func _en_set(m: Node) -> void: await _settings(m)
func _en_match(m: Node) -> void: await _match(m)
func _ru(_m: Node) -> void: Settings.put("lang", 0)
func _hudedit(m: Node) -> void:
	m.show_menu()
	m._ui.add_child(HudEditor.new())
	await secs(0.3)

func _set_tab(m: Node, t: String, sec := "") -> void:
	for c in m._ui.get_children(): if c is SettingsPanel: c.free()
	SettingsPanel._last = t
	var p := SettingsPanel.new()
	m._ui.add_child(p)
	await secs(0.3)
	if sec != "": p.jump(sec)
	await secs(0.2)
func _s_video(m: Node) -> void: await _set_tab(m, "Видео")
func _s_audio(m: Node) -> void: await _set_tab(m, "Звук")
func _s_ctl(m: Node) -> void: await _set_tab(m, "Управление")
func _s_cross(m: Node) -> void: await _set_tab(m, "Игра", "Прицел")
func _s_item(m: Node) -> void: await _set_tab(m, "Игра", "Предмет")
func _spray2(m: Node) -> void:
	m._world.rig.action("fire", true)
	await secs(0.75)
	m._world.rig.action("fire", false)
func _edit(m: Node) -> void: await _hudedit(m)
func _spray3(m: Node) -> void:
	m._world.rig.action("fire", true)
	await secs(0.5)
func _sniper(m: Node) -> void:
	m._world.player.give("linza")
	await secs(1.6)
	m._world.rig.action("scope", true)
	await secs(0.3)
func _models(m: Node) -> void:       # бойцы обеих команд крупно, спереди и сзади
	m.start_range("rif")
	await secs(0.3)
	var w: Node = m._world
	w.controls.visible = false
	w.hud.visible = false
	w.rig.set_process(false)
	w.rig.view.visible = false
	var p := Vector3(0, 60, 0)
	for i in 6:
		var c := CharacterModel.new(i % 2)
		w.add_child(c)
		c.position = p + Vector3(i * 1.05 - 2.6, 0, 0)
		c.set_gun(["rif", "roy", "linza", "shtrih", "rif", "rif"][i])
		for k in 30: c.animate(0.016, Vector3.ZERO, PI + (0.5 if i % 2 else -0.5) if i < 4 else 0.4, 0.0, 0.0, false)
	w.rig.camera.global_position = p + Vector3(0, 1.1, 2.9)
	w.rig.camera.rotation = Vector3.ZERO
	w.rig.camera.fov = 48
	await wait(3)
