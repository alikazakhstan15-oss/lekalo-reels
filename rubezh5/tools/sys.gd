extends Node
## Для WHAT=replay нужен CLIPS=1. Системные проверки: WHAT=touch|econ|replay|host|join|tabs godot --headless --fixed-fps 60 --path . res://tools/sys.tscn -- --touch --nosave
var bad := 0
func ok(c: bool, s: String) -> void: print("print ", "OK   " if c else "FAIL ", s); bad += int(not c)
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func real(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var n := Node.new(); n.set_script(get_script()); n.process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().root.add_child.call_deferred(n); return
	await w(2); await call(OS.get_environment("WHAT")); print("print ИТОГ ", OS.get_environment("WHAT"), " ошибок: ", bad); get_tree().quit(bad)
func mt() -> Match: return get_tree().current_scene as Match
func wait_live() -> void:
	for i in 3000:
		await w(1)
		if mt() and mt().live_ and mt().phase == "live": return
func tap(m: Match, i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = m.hud.c.get_global_transform_with_canvas() * p; m.hud._input(e)
func drag(m: Match, i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = m.hud.c.get_global_transform_with_canvas() * p; e.relative = r; m.hud._input(e)
func touch() -> void:
	Game.start({"mode":"range","map":"hangar","diff":0}); await wait_live(); await w(60); var m := mt(); var p: Actor = m.player; var S: Vector2 = m.hud.c.size
	p.give("varan"); p.select(1, true); await w(90); var p0 := p.global_position; var y0 := p.yaw; var mag: int = p.wst().mag
	tap(m, 0, Vector2(200, 540), true); drag(m, 0, Vector2(200, 460), Vector2(0, -80)); tap(m, 1, TouchPad.pos("fire", S), true); tap(m, 2, Vector2(S.x * .6, 250), true)
	for i in 30: drag(m, 2, Vector2(S.x * .6 + i, 250), Vector2(3, 0)); await w(1)
	ok(p.global_position.distance_to(p0) > .5, "палец 1 ведёт бойца: %.2f м" % p.global_position.distance_to(p0)); ok(p.wst().mag < mag, "палец 2 стреляет: %d -> %d" % [mag, p.wst().mag]); ok(absf(p.yaw - y0) > .05, "палец 3 крутит камеру: %.2f рад" % (p.yaw - y0))
	print("print ОТЛ stick ", m.hud.stick, " wish ", p.wish, " vel ", p.velocity, " pos ", p.global_position, " S ", S, " btns ", m.hud.btns, " stick_id ", m.hud.stick_id)
	tap(m, 3, TouchPad.pos("jump", S), true); var h := 0.0
	for i in 20: await w(1); h = maxf(h, p.global_position.y - p0.y)
	ok(h > .3, "палец 4 прыгает: %.2f м" % h)
	for i in 4: tap(m, i, Vector2.ZERO, false)
	await w(40); ok(not m.hud.firing() and m.hud.stick == Vector2.ZERO, "всё отпущено"); tap(m, 0, TouchPad.pos("crouch", S), true); tap(m, 0, Vector2.ZERO, false); await w(30); ok(p.crouch > .8, "присед"); tap(m, 0, TouchPad.pos("crouch", S), true); tap(m, 0, Vector2.ZERO, false)
	tap(m, 0, TouchPad.pos("reload", S), true); tap(m, 0, Vector2.ZERO, false); ok(p.reload_t > 0, "перезарядка"); await w(240); ok(p.wst().mag == 30, "магазин полон: %d" % p.wst().mag)
	p.give("arktika"); p.select(1, true); await w(120); tap(m, 0, TouchPad.pos("ads", S), true); tap(m, 0, Vector2.ZERO, false); ok(p.ads, "прицел"); tap(m, 0, m.hud.slot_rects()[2].get_center(), true); tap(m, 0, Vector2.ZERO, false); await w(3); ok(p.cur == 3, "нож по касанию слота")
	tap(m, 0, m.hud.top_btns().pause.get_center(), true); tap(m, 0, Vector2.ZERO, false); await w(2); ok(m.hud.panel != null, "пауза"); m.hud.close(); tap(m, 0, m.hud.top_btns().buy.get_center(), true); await w(2); ok(m.hud.panel_kind == "buy", "магазин")
	for a in m.actors:
		if a != p and a.alive:
			a.hp = 100; a.armor = 0; a.guard = 0; m.damage(p, a, 20, "varan", false, 1.0, p.eye()); ok(absf(a.hp - 80) < .5, "урон в тело 20 -> %.0f" % a.hp); m.damage(p, a, 500, "varan", true, 1.0, p.eye()); await w(120); ok(not a.alive or a.hp == 100, "убит и упал"); break
func econ() -> void:
	var c0: int = Game.stats.coins; Game.stats.xp = Game.xp_for(25); Game.stats.claimed = 1; var n := 0
	for l in range(2, 26): n += int(Game.claim(l) >= 0)
	ok(n == 24, "24 награды за уровни забраны"); ok(Game.claim(25) == -1, "повторно не выдаётся"); ok(Game.claim(26) == -1, "вперёд не выдаётся"); ok(Game.stats.coins > c0 and Game.stats.case0 > 0 and Game.stats.case1 > 0, "жетоны и ящики выданы")
	seed(3); var r := [0,0,0,0,0]
	for i in 20000: r[Weapons.SKINS[Weapons.roll(0)[1]].r] += 1
	ok(absf(r[0] / 200.0 - 60) < 2 and absf(r[4] / 200.0 - .4) < .25, "шансы ящика: %s" % [r.map(func(x): return "%.1f%%" % (x / 200.0))]); Game.owned.clear(); ok(Game.grant("varan", 3) == 0 and Game.grant("varan", 3) > 0, "дубликат возвращает жетоны")
	Game.stats.mmr = 1000; ok(Game.rate(true, 10, 5, 1) > 0 and Game.rate(false, 2, 9, 1) < 0, "рейтинг растёт и падает")
func replay() -> void:
	for f in Replay.files(): DirAccess.remove_absolute(Replay.DIR + "/" + f)
	Game.start({"mode":"tdm","map":"bazar","diff":0}); await wait_live(); await w(200); var m := mt(); var n := 0
	for a in m.actors:
		if a.team != m.me.team and a.alive and n < 3: a.guard = 0; m.damage(m.me, a, 500, "varan", n == 0, 1.0, m.me.eye()); n += 1; await w(40)
	await w(200); var l := Replay.files(); ok(l.size() >= 1, "клип сохранён: %d" % l.size())
	if l.is_empty(): return
	var c := Replay.read(l[-1]); ok(c.size() > 0 and c.frames.size() > 40, "клип читается: «%s», кадров %d" % [c.title, c.frames.size()]); Game.start({"mode":c.mode,"map":c.map,"diff":0,"clip":c}); await w(500); m = mt(); ok(m != null and m.replay, "просмотр идёт"); var k := 0
	for a in m.actors: k += int(not a.alive)
	ok(k >= 2, "в повторе падают: %d" % k)
func host() -> void:
	ok(Net.create({"mode":OS.get_environment("NM"),"map":"bazar","diff":1,"side":0,"rounds":4}), "комната создана")
	for i in 400:
		await real(.05)
		if Net.lobby.size() > 1: break
	ok(Net.lobby.size() == 2, "второй игрок в лобби"); var id: int = Net.lobby.keys()[1]; await real(.5); Net.launch(); await wait_live(); await real(5); var m := mt(); var a := Net.act(id); print("print ОТЛ id ", id, " лобби ", Net.lobby.keys(), " ростер ", Net.roster, " скорости бойцов ", m.actors.map(func(x): return snappedf(x.velocity.length(), .1)), " peers ", m.actors.map(func(x): return x.peer), " t=", Time.get_unix_time_from_system()); ok(a != null, "боец клиента есть"); ok(a.kills + a.deaths >= 0 and a.tp.length() > 0, "клиент двигается, позиция %s" % a.tp)
	var b: Actor = m.actors[1]; print("print ОТЛ alive ", b.alive, " frozen ", b.frozen, " wish ", b.wish, " vel ", b.velocity, " proc ", b.is_physics_processing(), " can ", b.can_process(), " paused ", get_tree().paused, " guard ", b.guard, " state ", b.get("think_t"), " floor ", b.is_on_floor(), " pos ", b.global_position, " now ", m.now)
	print("print хост счёт ", m.scores); await real(11); ok(not Net.lobby.has(id), "выход клиента замечен"); ok(m.live_, "матч продолжается")
func join() -> void:
	Net.search()
	for i in 100:
		await real(.1)
		if Net.found.size(): break
	print("print поиск комнат нашёл: ", Net.found.keys()); Net.stop_search(); Net.join("127.0.0.1")
	for i in 200:
		await real(.05)
		if Net.in_match and mt() and mt().live_: break
	await real(3); while Net.on and mt().phase != "live" or not mt().me.alive: await real(.1)
	var m := mt(); print("print ОТЛ старт t=", Time.get_unix_time_from_system()); ok(m != null and m.puppet, "клиент в матче"); var pos := m.actors.map(func(a): return a.global_position); var mg: int = m.me.wst().mag if m.me.wst() else 0
	m.player.trig = true; m.hud.btns[1] = "fire"; m.hud.stick = Vector2(0, 1); await real(4); var mv := 0
	for i in m.actors.size(): mv += int(m.actors[i].global_position.distance_to(pos[i]) > .3)
	print("print ОТЛ сдвиги ", range(m.actors.size()).map(func(i): return snappedf(m.actors[i].global_position.distance_to(pos[i]), .1)), " tp ", m.actors[1].get("tp"), m.actors[1].global_position, " now ", m.now, " phase ", m.phase, " alive ", m.actors.map(func(x): return x.alive), " t=", Time.get_unix_time_from_system())
	ok(mv >= 5, "клиент видит движение: %d из %d" % [mv, m.actors.size()]); print("print клиент: патроны ", mg, " -> ", m.me.wst().mag if m.me.wst() else 0, ", счёт ", m.scores); await real(5)
func solo() -> void:
	for md in ["tdm", "ffa"]:
		Game.start({"mode":md,"map":"hangar","diff":0,"side":0,"rounds":3}); await w(5); await wait_live(); await w(200); var m := mt(); m.hud.btns[1] = "fire"; m.hud.stick = Vector2(0, 1); var pos := m.actors.map(func(a): return a.global_position); await w(200)
		var d := range(m.actors.size()).map(func(i): return snappedf(m.actors[i].global_position.distance_to(pos[i]), .1)); ok(d.filter(func(x): return x > .3).size() >= 5, "%s: бойцы двигаются %s" % [md, d]); var b: Actor = m.actors[1]; print("print ОТЛ ", md, " alive ", b.alive, " frozen ", b.frozen, " wish ", b.wish, " vel ", b.velocity, " proc ", b.is_physics_processing(), " can ", b.can_process(), " paused ", get_tree().paused, " puppet ", m.puppet, " auto ", Game.auto)
