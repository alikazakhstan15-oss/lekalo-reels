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
	m._ui.show_page("АРСЕНАЛ")
	await secs(0.8)
func _settings(m: Node) -> void:
	m._ui.open_settings()
	await secs(0.3)
## Картинки интерфейса снимаются с самой игры: портрет и карточка карты.
func _avatar(m: Node) -> void:
	m._ui.visible = false
	var w: MenuScene = m._world
	w.set_process(false)
	w.heroes[0].look = Vector2(-0.35, 0)
	w.cam.fov = 9.5
	w.cam.position = Vector3(0, 1.545, 2.6)
	w.cam.rotation = Vector3.ZERO
	w.heroes[0].idle(0.0, PI)
	for h in [1, 2]: w.heroes[h].visible = false
	await wait(3)
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	var h := i.get_height()
	i = i.get_region(Rect2i((i.get_width() - h) / 2, 0, h, h))
	i.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	i.save_png("res://assets/icons/avatar.png")
func _portraits(m: Node) -> void:      # лица для верхней панели боя: снимок моделей меню
	m._ui.visible = false
	var w: MenuScene = m._world
	await secs(0.5)
	w.set_process(false)
	for i in 3:
		for k in 3: w.heroes[k].visible = k == i
		w.heroes[i].rotation.y = PI + 0.25
		w.cam.fov = 10.5
		w.cam.position = w.heroes[i].position + Vector3(0, 1.6, 2.9)
		w.cam.rotation = Vector3.ZERO
		await wait(4)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(96, 96, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://assets/icons/face_%d.png" % w.heroes[i]._look)
func _fight(m: Node) -> void:          # лента, карточка убийцы и итог раунда
	var a: MatchArena = m._world
	var foe: Array = a.fighters.filter(func(f: Fighter) -> bool: return f.team != a.player.team)
	a.player.invulnerable = false
	foe[1].take_damage(50, a.fighters[1], "rif", "body")
	foe[1].take_damage(80, a.player, "deagle", "head")
	foe[2].take_damage(200, a.player, "rif", "body")
	foe[0].take_damage(34, a.player, "rif", "body")
	a.fighters[3].take_damage(200, foe[0], "ssg08", "head")
	await secs(0.15)
func _dying(m: Node) -> void:
	var a: MatchArena = m._world
	var foe: Array = a.fighters.filter(func(f: Fighter) -> bool: return f.team != a.player.team)
	a.player.invulnerable = false
	a.player.take_damage(40, foe[0], "m4a4", "body")
	a.player.take_damage(100, foe[0], "m4a4", "head")
	await secs(0.4)
func _uplink(m: Node) -> void:
	var a: MatchArena = m._world
	a.hud.info.phase = MatchRules.Phase.UPLINK
	a.set_process(false)
	await secs(0.3)
func _modes(m: Node) -> void:
	m._ui.pick_mode()
	await secs(0.3)
func _skin(m: Node) -> void:
	for p: Node in m._ui.get_children(): if p is ModePicker: p.queue_free()
	m._ui.show_page("АРСЕНАЛ")
	await secs(0.3)
	m._world.paint("tide")
	await secs(0.3)
func _skinhand(m: Node) -> void:
	m.start_range("rif")
	await secs(1.5)
	for p: MeshInstance3D in [m._world.rig.view._body, m._world.rig.view._bolt_mesh, m._world.rig.view._mag_mesh]: p.material_overlay = Skins.overlay("signal", true)
	m._world._nade_input("throw", true)
	await secs(0.3)
func _nades(m: Node) -> void:
	var a: Arena = m._world
	a._nade_input("throw", false)
	a.nades.clear()
	a.nades._smoke(Vector3(-4, 0.07, -11), a.player)
	a.nades._fire(Vector3(3.5, 0.07, -10), a.player)
	await secs(1.2)
	a.nades._frag(Vector3(0, 0.3, -9), a.player)
	await secs(0.08)
func _skirm(m: Node) -> void:
	m.start_match(2)
	await secs(0.5)
func _won(m: Node) -> void:
	var a: MatchArena = m._world
	a.hud.killer = {}
	for f: Fighter in a.fighters: if f.team != a.player.team: f.take_damage(300, a.fighters[1], "rif", "body")
	await secs(0.7)
func _faces(m: Node) -> void:          # лица крупно, для сверки с образцом
	m._ui.visible = false
	var w: MenuScene = m._world
	await secs(0.5)
	w.set_process(false)
	for i: int in [1, 2]:
		w.heroes[0].visible = false
		w.heroes[i].rotation.y = PI + [0.0, 0.75, -0.65][i]
		w.cam.fov = 15
		w.cam.position = w.heroes[i].position + Vector3(0, 1.5, 2.9)
		w.cam.rotation = Vector3.ZERO
		await wait(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/face%d.png" % i)
func _flat(_m: Node) -> void:
	Settings.put("relief", 0)
	await secs(0.1)
func _deep(_m: Node) -> void:
	Settings.put("relief", 3)
	await secs(0.1)
func _bare(m: Node) -> void:            # блоки вплотную, без интерфейса: плоско и с объёмом
	m._world.layer.visible = false
	m._world.rig.view.visible = false
	var sp := [[Vector3(6, 0, 35), 1.2, -0.1], [Vector3(25, 0, 20), -2.0, -0.35], [Vector3(6, 0, 35), -2.2, -0.3]]
	for i in sp.size():
		await _view(m, sp[i][0], sp[i][1], sp[i][2])
		for q: int in [0, 3]:
			Settings.put("relief", q)
			await wait(4)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/bare%d_%d.png" % [i, q])
## Только для снимка: выдуманные матчи живут в памяти и не сохраняются.
func _fakestats(_m: Node) -> void:
	Settings.career = Settings.empty_career()
	Settings.matches = []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 17:
		var k := r.randi_range(2, 16)
		var x := {"won": r.randi() % 2, "score": "4:%d" % (r.randi() % 4), "date": "%02d.01" % (i + 1), "full": true, "kills": k, "deaths": r.randi_range(2, 9), "assists": r.randi() % 5, "heads": k / 3, "damage": k * 95, "shots": k * 14, "hits": k * 4, "rounds": 6, "kast": 4, "mvp": r.randi() % 3, "first": r.randi() % 2, "plants": r.randi() % 2, "k2": 1, "time": 480, "guns": {"rif": {"kills": k / 2, "heads": k / 4, "shots": k * 8, "hits": k * 2, "damage": k * 50}, "deagle": {"kills": k - k / 2, "heads": k / 5, "shots": k * 6, "hits": k * 2, "damage": k * 45}}}
		Settings.matches.push_front(x)
		Settings._add_career(x)
func _profile1(m: Node) -> void:
	m._ui._pages["ПРОФИЛЬ"].show_tab(1)
	await secs(0.1)
func _profile2(m: Node) -> void:
	m._ui._pages["ПРОФИЛЬ"].show_tab(2)
	await secs(0.1)
func _newguns(m: Node) -> void:
	m._world.layer.visible = false
	for id: String in ["glock", "p250", "fiveseven", "tec9", "cz75", "deagle", "aug", "sg553", "ssg08"]:
		m._world.take(id)
		await secs(1.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/g_%s.png" % id)
	m._world.layer.visible = true
func _score(m: Node) -> void:
	m._world._board.visible = true
	await secs(0.2)
func _mapcard(m: Node) -> void:
	m._clear()
	var map: Node3D = load("res://scenes/maps/breakwater.scn").instantiate()
	m.add_child(map)
	Stage.light(map)
	Stage.water(map, Vector3(32, -1.5, -100), Vector2(360, 206))
	var c := Camera3D.new()
	map.add_child(c)
	c.look_at_from_position(Vector3(56, 6.0, -9), Vector3(31, 7.0, 4))
	c.fov = 44
	c.far = 300
	c.make_current()
	await wait(5)
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	var h := int(i.get_width() * 197.0 / 351.0)
	i = i.get_region(Rect2i(0, (i.get_height() - h) / 2, i.get_width(), h))
	i.resize(702, 394, Image.INTERPOLATE_LANCZOS)
	i.save_png("res://assets/icons/map_breakwater.png")
func _profile(m: Node) -> void:
	m._ui.show_page("ПРОФИЛЬ")
	await secs(0.6)
func _spun(m: Node) -> void:        # бойцы повёрнуты пальцем
	m._ui.show_page("ИГРАТЬ")
	for i in 3: m._world._yaw[i] = [2.6, 0.9, -1.2][i]
	m._world._rest.fill(0.0)
	await secs(0.5)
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
func _spraywall(m: Node) -> void:
	m._world.look_at_zone(true)
	await secs(0.5)
func _room(m: Node) -> void:
	m._world.open_room()
	await secs(0.2)
func _tuning(m: Node) -> void:
	m._world.toggle_side()
	await secs(1.5)
func _inspect(m: Node) -> void:
	await secs(2.0)
	m._world.rig.action("inspect", true)
	await secs(0.7)
func _guns(m: Node) -> void:          # все стволы от первого лица, по кадру на каждый
	m.start_range("roy")
	await secs(1.0)
	for i in WeaponData.ORDER.size():
		await secs(0.9)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/g%02d.png" % i)
		m._world.next_weapon()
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
func _ru(_m: Node) -> void:
	Settings.put("lang", 0)
	Settings.save()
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
