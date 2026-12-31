extends Node
## Снимки боя. SET=fp|tp|hud, OUT=папка. Запускать с --fixed-fps 60: пока ждём, кадры не рисуются
var m: Match
var out := OS.get_environment("OUT")
func w(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n: await get_tree().process_frame
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/g_%s.png" % [out, n])
func go(o: Dictionary) -> void:
	if m: m.queue_free(); await w(3)
	Game.match_opts = o; m = load("res://match.tscn").instantiate(); add_child(m); await w(30)
	while not m.live_: await w(5)
func _ready() -> void:
	seed(5); Game.skins["varan"] = 5; Game.skins["grifon"] = 14; Game.skins["osa"] = 11; Game.skins["molot"] = 10; Game.skins["bars"] = 13; Game.skins["ritm"] = 2; await call(OS.get_environment("SET")); get_tree().quit()
func fp() -> void:
	await go({"mode":"range","map":"hangar","diff":1}); var p = m.me
	for a in m.actors:
		if a is Bot: a.set_physics_process(false)
	for id in ["varan","grifon","osa","molot","bars","ritm"]:
		p.give(id); p.select(Weapons.D[id].slot, true); await w(100); await shot("fp_" + id)
	p.give("varan"); await w(90); p.ads = true; await w(30); await shot("fp_ads"); p.ads = false
	p.give("grifon"); await w(90); p.ads = true; await w(30); await shot("fp_ads2"); p.ads = false; p.select(2, true); await w(90); p.ads = true; await w(30); await shot("fp_ads3"); p.ads = false
	p.give("arktika"); await w(100); p.ads = true; await w(30); await shot("fp_scope"); p.ads = false
	p.select(3, true); await w(60); await shot("fp_knife")
	p.nades = ["he","flash","smoke","fire"]; p.select(4, true); await w(60); await shot("fp_nade")
func tp() -> void:
	await go({"mode":"range","map":"hangar","diff":1}); var c := Camera3D.new(); add_child(c); c.fov = 45; m.hud.visible = false
	var l: Array = m.actors.filter(func(a): return a is Bot); var guns := ["varan","iskra","arktika","osa"]; var o: Vector3 = m.me.global_position; c.current = true; c.global_position = o + Vector3(0, 1.5, 1.6); c.look_at(o + Vector3(0,1.0,-3)); m.me.global_position += Vector3(0,0,8); m.me.set_process(false)
	for a in l: a.set_physics_process(false); a.set_process(false)
	for i in mini(4, l.size()):
		var a = l[i]; a.global_position = o + Vector3(i * 1.3 - 2, 0, -3); a.yaw = PI + .5; a.reset_physics_interpolation(); a.give(guns[i]); a.select(Weapons.D[guns[i]].slot, true); a.body.rotation.y = a.yaw; a.body.set_gun(guns[i], [5,0,0,3][i])
	for k in 40:
		for i in mini(4, l.size()): l[i].anim(1/60.0); l[i].body.update(Vector2.ZERO, 0.0, 1.0 if i == 3 else 0.0, 1/60.0)
		RenderingServer.render_loop_enabled = true; await get_tree().process_frame
	c.global_position = o + Vector3(0, 1.5, 1.6); c.look_at(o + Vector3(0,1.0,-3)); 	c.current = true; await shot("tp_a")
	for i in mini(4, l.size()):
		for z in [["head", Vector3(.05,1.66,.11)], ["body", Vector3(.1,1.3,.15)], ["leg", Vector3(.1,.7,.1)]]:
			l[i].body.wound(l[i].global_position + Basis(Vector3.UP, 0) * z[1], z[0])
	c.global_position = o + Vector3(-1.4, 1.5, -.4); c.look_at(o + Vector3(-1.4,1.25,-3)); await shot("tp_wound")
	c.global_position = l[0].global_position + Vector3(1.1, 1.5, 1.4); c.look_at(l[0].global_position + Vector3(0,1.3,0)); await shot("tp_close"); c.global_position = l[1].global_position + Vector3(-1.1, 1.5, 1.4); c.look_at(l[1].global_position + Vector3(0,1.3,0)); await shot("tp_close2")
	for i in 2: l[i].body.die()
	c.global_position = o + Vector3(0, 1.8, 1.6); c.look_at(o + Vector3(0,.6,-3)); await w(90); await shot("tp_dead")
func hud() -> void:
	await go({"mode":"bomb","map":"bazar","diff":0,"side":1,"rounds":4}); var p = m.me; p.money = 16000; await w(20); await shot("hud_freeze")
	m.hud.buy_menu(); await w(10); await shot("hud_shop"); m.hud.close()
	m.buy(p, "grifon"); m.buy(p, "helmet"); await w(60 * 16); await shot("hud_live")
	m.throw(p, "smoke", p.eye() + p.look_dir(), p.look_dir() * 8 + Vector3(0,2,0)); m.throw(p, "fire", p.eye() + p.look_dir(), p.look_dir().rotated(Vector3.UP,.6) * 7 + Vector3(0,2,0)); await w(170); await shot("hud_smoke")
	p.on_hurt(p.global_position + Vector3(5,0,0), 40, null); p.hp = 32; await shot("hud_hurt")

## Анимации по кадрам: SET=an (вид от первого лица), SET=rag (падение), SET=act (закладка)
func an() -> void:
	await go({"mode":"range","map":"hangar","diff":1}); var p = m.me; p.yaw += .2
	for a in m.actors:
		if a is Bot: a.set_physics_process(false)
	p.give("varan"); p.select(1, true); await w(8); await shot("an_draw1"); await w(20); await shot("an_draw2"); await w(60); await shot("an_idle")
	p.slots[1].mag = 3; p.start_reload(); await w(26); await shot("an_rel1"); await w(22); await shot("an_rel2"); await w(38); await shot("an_rel3"); await w(28); await shot("an_rel4"); await w(60)
	p.trig = true; await w(4); await shot("an_fire"); p.trig = false; await w(30); p.inspect(); await w(60); await shot("an_look")
	p.give("iskra"); p.select(2, true); await w(90); await shot("an_pistol"); p.select(3, true); await w(70); await shot("an_knife"); p.on_fire(); await w(8); await shot("an_cut")
	p.give("arktika"); p.select(1, true); await w(120); await shot("an_awp")
func rag() -> void:
	await go({"mode":"range","map":"hangar","diff":1}); var p = m.me
	for a in m.actors:
		if a is Bot: a.set_physics_process(false)
	var l: Array = m.actors.filter(func(a): return a is Bot); var f: Vector3 = p.look_dir(); f.y = 0; var r := f.cross(Vector3.UP)
	for i in 3: l[i].global_position = p.global_position + f * 5 + r * (i * 1.5 - 1.5); l[i].yaw = p.yaw + PI; l[i].give(["varan","bars","osa"][i]); l[i].guard = 0; l[i].reset_physics_interpolation()
	await w(30); await shot("rag0")
	for i in 3: m.damage(p, l[i], 400, "varan", i == 1, 1.0, p.global_position)
	await w(10); await shot("rag1"); await w(20); await shot("rag2"); await w(90); await shot("rag3")
func act() -> void:
	await go({"mode":"bomb","map":"bazar","diff":0,"side":0,"rounds":4}); var p = m.me; await w(60 * 13)
	for a in m.actors:
		a.guard = 999.0
		if a is Bot: a.set_physics_process(false); a.global_position = Vector3(6 + a.i_ * 2, 0, 72)
		a.bomb = a == p
	p.global_position = m.map.pos_of([39, 9]); p.yaw = .5; p.pitch = -.35
	m.hud.btns[99] = "use"; await w(75)
	await shot("act_plant")
## Все стволы и ножи: SET=wp IDS=varan,kogot — покой, выстрел, осмотр
func wp() -> void:
	Game.skins.clear(); await go({"mode":"range","map":OS.get_environment("MAP") if OS.has_environment("MAP") else "hangar","diff":1}); var p = m.me; p.yaw += .2
	for a in m.actors:
		if a is Bot: a.set_physics_process(false)
	await w(200)
	for id in OS.get_environment("IDS").split(","):
		if id in Weapons.KNIVES: p.slots[3] = {"id": id, "mag": 1, "res": 0, "skin": 0}; p.select(3, true)
		else: p.give(id); p.select(Weapons.D[id].slot, true)
		await w(85); await shot("wp_%s_0" % id); p.trig = true; p._fire(p.wdef()); await w(1 if p.wdef().cls != "knife" else 9); await shot("wp_%s_1" % id); p.trig = false; await w(60); p.inspect(); await w(70); await shot("wp_%s_2" % id); await w(160)
func trn() -> void:
	await go({"mode":"range","map":"train","diff":1}); var p = m.me; await w(150); await shot("tr_0")
	p.give("varan"); await w(70); var o: Vector3 = p.eye(); var tg := Vector3(1.75 + 2 * 2.62, 3.85 - 2 * 1.42, 6.08); p.yaw = m.yaw_to(o, tg); p.pitch = asin((tg - o).normalized().y); await w(5); p._fire(p.wdef()); await w(1); await shot("tr_1"); print("print взял ", p.wid()); await w(70); await shot("tr_2")
	var b = m.actors[1]; p.give("varan"); p.yaw = m.yaw_to(p.eye(), b.chest()); p.pitch = asin((b.chest() - p.eye()).normalized().y); await w(70); p.yaw = m.yaw_to(p.eye(), b.chest()); await w(1); p._fire(p.wdef()); await w(3); await shot("tr_3"); print("print цель ", b.hp, " ", m.train.info.text)
