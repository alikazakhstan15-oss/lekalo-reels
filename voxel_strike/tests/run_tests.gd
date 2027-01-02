extends Node
## Автотесты логики: godot --headless --fixed-fps 60 res://tests/run_tests.tscn
var ok := 0
var bad := 0
const DT := 1.0 / 60.0

func check(n: String, c: bool, extra := "") -> void:
	if c: ok += 1
	else: bad += 1
	print(("  пройдено  " if c else "  ОШИБКА    ") + n + ("" if c else "  " + extra))

func sim(id: String, rng_seed := 1) -> WeaponSim:
	var w := WeaponSim.new(WeaponData.get_by_id(id), rng_seed)
	w.active = true
	return w

func ctx(speed := 0.0) -> Dictionary: return {"aim": Vector2.ZERO, "speed": speed, "airborne": false, "crouch": 0.0, "scoped": false, "walk": false, "vy": 0.0, "top": 5.461}

func hold(w: WeaponSim, t: float) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	w.press(Vector2.ZERO)
	for i in roundi(t / DT): r.append_array(w.step(DT, ctx()))
	w.release()
	return r

func idle(w: WeaponSim, t: float) -> void:
	for i in roundi(t / DT): w.step(DT, ctx())

func _ready() -> void:
	Engine.max_fps = 0
	get_window().size = Vector2i(1600, 720)
	# части для параллельного запуска: base, map, range; число — матч ботов с этим зерном; без аргументов — всё
	var arg := OS.get_cmdline_user_args()
	var parts := {"base": ["_weapons", "_rules", "_armory", "_data", "_physics", "_menu"], "map": ["_bots_map", "_sessions"], "gear": ["_gear", "_skirmish"], "range": ["_range", "_layout", "_profile"]}
	var run: Array = []
	if arg.is_empty(): for k: String in parts: run.append_array(parts[k])
	else: run = parts.get(arg[0], ["_full_match"])
	for m: String in run: await call(m)
	print("ИТОГ: пройдено %d, ошибок %d" % [ok, bad])
	get_tree().quit(1 if bad else 0)

func _weapons() -> void:
	print("1-5. Оружие")
	var n0 := 0
	var bad_reload := []
	var w := sim("shtrih")
	w.press(Vector2(0.5, 0)); w.release()
	var s := w.step(DT, ctx())
	check("тап между шагами — один выстрел с направлением нажатия", s.size() == 1 and s[0].aim.x == 0.5)
	idle(w, 1.0)
	check("лишних выстрелов нет", w.mag == 11)
	n0 = hold(w, 0.95).size()
	check("пистолет стреляет зажатием: 6 выстрелов за 0,95 с", n0 == 6, str(n0))
	w = sim("rif")
	var n := hold(w, 0.95).size()
	check("«Риф» 0,95 с: 10 выстрелов, остаток 20", n == 10 and w.mag == 20, "%d/%d" % [n, w.mag])
	w = sim("roy")
	n = hold(w, 0.95).size()
	check("«Рой» 0,95 с: 13 выстрелов, остаток 17", n == 13 and w.mag == 17, "%d/%d" % [n, w.mag])
	w = sim("rif")
	w.press(Vector2.ZERO); w.press(Vector2.ZERO)
	n = 0
	for i in 57: n += w.step(DT, ctx()).size()
	check("два источника огня не удваивают темп", n == 10)
	for id in WeaponData.ORDER:             # зажатый спуск во время перезарядки: после неё обычный темп
		w = sim(id)
		if not w.data.automatic: continue
		w.mag = 1
		var most := 0
		var after := 0
		w.press(Vector2.ZERO)
		for i in roundi((w.data.reload_time + 1.0) / DT):
			if w.mag == 0 and not w.reloading: w.start_reload()
			var z := w.step(DT, ctx()).size()
			most = maxi(most, z)
			if w.clock > w.data.reload_time + w.data.interval: after += z
		if most > 1 or after > ceili(1.0 / w.data.interval) + 2 or after < 3: bad_reload.append("%s %d %d" % [id, most, after])
	check("зажатый огонь при перезарядке не выпускает магазин разом", bad_reload.is_empty(), str(bad_reload))
	# рисунок отдачи
	w = sim("rif"); w.spread_enabled = false
	var shots := hold(w, 3.0)
	var pts: Array = shots.map(func(x: Dictionary) -> Vector2: return x.recoil)
	var up := 0.0; var lo := 0.0; var hi := 0.0
	for q: Vector2 in pts: up = maxf(up, q.y); lo = minf(lo, q.x); hi = maxf(hi, q.x)
	check("«Риф»: 30 пуль, подъём 11–12,5°, ширина 6,5–8,5°", shots.size() == 30 and up > 11.0 and up < 12.5 and hi - lo > 6.5 and hi - lo < 8.5, "%d %.2f %.2f" % [shots.size(), up, hi - lo])
	check("«Риф»: 8 пуль вверх, затем вправо, затем влево", absf(pts[7].x) < 2.0 and pts[7].y > 8.5 and pts[13].x > 3.0 and pts[19].x < -1.0, str(pts))
	var w2 := sim("rif", 99); w2.spread_enabled = false
	check("рисунок всегда один и тот же", hold(w2, 3.0).map(func(x: Dictionary) -> Vector2: return x.recoil) == pts)
	w = sim("rif"); hold(w, 0.5)
	check("камера уходит вместе со стволом", w.camera_offset() == w.recoil_offset() and w.recoil_offset().y > 4.0)
	var off_max := 0.0
	for p: float in [-1.2, -0.5, 0.0, 0.6, 1.1]:
		for q: Vector2 in pts:
			if rad_to_deg(p) + q.y > 88.0: continue
			off_max = maxf(off_max, (-Basis.from_euler(PlayerRig.look_rotation(Vector2(2.1, p), q)).z).angle_to(Ballistics.direction(Vector2(2.1, p), q)))
	check("центр экрана совпадает с направлением каждой пули", off_max < 0.001, str(off_max))
	for id: String in ["roy", "shtrih", "linza"]:
		var d := WeaponData.get_by_id(id)
		var alike := true
		for i in 30: alike = alike and d.kick(i, false).is_equal_approx(WeaponData.get_by_id("rif").kick(i, false))
		check("рисунок «%s» такой же, как у «Рифа»" % d.title, alike)
	var ws := sim("roy"); ws.spread_enabled = false
	var far := 0.0; var k := 0
	for x in hold(ws, 2.2):
		far = maxf(far, (x.recoil as Vector2).distance_to(pts[k])); k += 1
	check("«Рой» в очереди повторяет «Риф»", k >= 29 and far < 1.3, "%d %.2f" % [k, far])
	for id: String in ["rif", "roy", "shtrih", "linza"]:     # рывков нет ни стоя, ни на бегу
		ws = sim(id)
		var jump := 0.0; var wide := 0.0; var was := 0.0
		for t in 8:
			ws.press(Vector2.ZERO)
			for i in 30:
				if i == 4: ws.release()
				for x in ws.step(DT, ctx(5.461)): wide = maxf(wide, (x.spread as Vector2).length())
				jump = maxf(jump, ws.camera_offset().y - was); was = ws.camera_offset().y
		check("«%s»: без рывка вверх" % id, jump < 1.3 and (wide < 3.5 or id == "linza"), "%.2f %.2f" % [jump, wide])
	idle(w, 1.5); w.refill()
	check("после паузы отдача полностью сходит", w.recoil_offset().length() < 0.01 and w.heat < 0.01)
	w = sim("rif"); hold(w, 1.0); idle(w, 0.15)
	check("короткая пауза сохраняет часть отдачи", w.recoil_offset().y > 1.0)
	w = sim("rif")
	var acc := [w.spread_degrees(ctx(0.0)), w.spread_degrees(ctx(5.461 * 0.3)), w.spread_degrees(ctx(5.461))]
	check("до 34% скорости точность как стоя, на бегу до 3°", acc[0] == acc[1] and absf(acc[0] - 0.40) < 0.02 and acc[2] > 1.5 and acc[2] < 3.0, str(acc))
	var a := sim("rif", 77); var b := sim("rif", 77)
	var sa := hold(a, 2.0); var sb := hold(b, 2.0)
	var same := sa.size() == sb.size()
	for i in sa.size(): same = same and sa[i].spread == sb[i].spread
	check("одинаковое зерно — одинаковый разброс", same and sa[10].spread != Vector2.ZERO)
	check("первый выстрел стоя в пределах 0,41°", (sa[0].spread as Vector2).length() < 0.41)
	w = sim("rif"); w.mag = 20
	w.start_reload(); idle(w, 1.5); w.holster()
	check("отмена до фиксации: 20/90", w.mag == 20 and w.reserve == 90)
	w.deploy(); idle(w, 1.1); w.start_reload(); idle(w, 1.7); w.holster()
	check("отмена после фиксации: 30/80", w.mag == 30 and w.reserve == 80, "%d/%d" % [w.mag, w.reserve])
	w.deploy(); idle(w, 3.0)
	check("повторное переключение не дублирует", w.mag == 30 and w.reserve == 80)
	w = sim("rif"); w.mag = 0; w.events.clear()
	hold(w, 1.0)
	check("пустой магазин: один щелчок", w.events.filter(func(e: Dictionary) -> bool: return e.type == "dry").size() == 1)
	w = sim("rif"); w.start_inspect(); var insp := w.state() == WeaponSim.State.INSPECT
	check("огонь прерывает осмотр", insp and hold(w, DT).size() == 1 and w.state() != WeaponSim.State.INSPECT)
	w = sim("linza"); w.last_shot = 0.0; w.next_time = 1.455; idle(w, 0.1); w.holster(); w.deploy(); idle(w, 1.28)
	check("смена не сбрасывает задержку", hold(w, DT).is_empty())

func _armory() -> void:
	print("7а. Все стволы")
	var ak := WeaponData.get_by_id("rif")
	var ok := true
	var whole := true
	for id in WeaponData.ORDER:
		var d := WeaponData.get_by_id(id)
		if d.kind in ["Автомат", "Пистолет-пулемёт"]:
			ok = ok and d.interval > 0.05 and d.magazine >= 20
			for q: Dictionary in d.get_property_list():
				if (q.name as String).begins_with("recoil"): ok = ok and d.get(q.name) == ak.get(q.name)
		var p := WeaponModels.parts(id)
		for k: String in ["body", "bolt", "mag", "whole"]: whole = whole and p[k] != null and (p[k] as ArrayMesh).get_surface_count() > 0
		whole = whole and WeaponModels.icon(id) != null and WeaponModels.POINTS[id].muzzle.z < -0.1
	check("отдача у автоматов и ПП одна", ok and ak.magazine == 30)
	check("у каждого ствола есть части, точки и значок", whole)

func _menu() -> void:
	print("7б. Главное меню")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await steps(10)
	var ui: MainMenu = main._ui
	var sc: MenuScene = main._world
	check("в меню три бойца", sc.heroes.size() == 3)
	var h0 := sc.heroes[0].skel.get_bone_pose(CharacterModel.B.HEAD)
	var a0 := sc.heroes[0].skel.get_bone_pose(CharacterModel.B.FARM_R)
	await steps(90)
	check("голова, корпус и руки движутся", not h0.is_equal_approx(sc.heroes[0].skel.get_bone_pose(CharacterModel.B.HEAD)) and not a0.is_equal_approx(sc.heroes[0].skel.get_bone_pose(CharacterModel.B.FARM_R)))
	var turned := 0
	for i in 3:
		var c: Vector3 = sc.heroes[i].global_position
		var p := sc.cam.unproject_position(c + Vector3(0, 1.66, 0))
		if sc.pick(p) != i: continue
		for e: Array in [[true, false], [false, true], [false, false]]:
			var ev: InputEventMouse = InputEventMouseMotion.new() if e[1] else InputEventMouseButton.new()
			if e[1]:
				ev.relative = Vector2(140, 0)
				ev.button_mask = MOUSE_BUTTON_MASK_LEFT
			else:
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = e[0]
			ev.position = p
			sc.hero_input(ev)
		if sc.turn_of(i) > 1.0: turned += 1
	check("каждого бойца можно крутить", turned == 3, str(turned))
	await steps(600)
	check("потом боец встаёт лицом", absf(sc.turn_of(0)) < 0.05)
	for n: String in ["АРСЕНАЛ", "ПРОФИЛЬ", "ИГРАТЬ"]:
		ui._tabs[n].pressed.emit()
		await steps(4)
	check("вкладки переключаются", ui._pages["ИГРАТЬ"].visible and not ui._pages["АРСЕНАЛ"].visible)
	ui.open_settings()
	await steps(3)
	var opened := ui.get_children().any(func(n: Node) -> bool: return n is SettingsPanel)
	check("настройки открываются", opened)
	var got := []
	ui.play_match.disconnect(main.start_match)
	ui.play_range.disconnect(main.start_range)
	ui.play_match.connect(func(_m: int) -> void: got.append("match"))
	ui.play_range.connect(func(w: String) -> void: got.append(w))
	for b: Node in ui._pages["ИГРАТЬ"].get_children():
		if not b is Button: continue
		b.pressed.emit()
		for p: Node in ui.get_children():
			if p is ModePicker:
				(p.find_child("Mode0", true, false) as Button).pressed.emit()
				p.free()
	check("матч, полигон, арсенал и карта работают", got == ["match", "rif", "match"] and ui._pages["АРСЕНАЛ"].visible, str(got))
	main.queue_free()
	await steps(3)

func _rules() -> void:
	print("8. Правила и экономика")
	var l := Loadout.new()
	check("недостаток средств отклоняется", not l.buy("rif") and l.money == 1600)
	check("покупка и возврат", l.buy("roy") and l.money == 550 and l.refund() and l.money == 1600 and l.primary == "" and not l.refund())
	var full: Array[int] = [5, 5]
	var r := MatchRules.new()
	var count := [0]
	r.round_ended.connect(func(_t: int, _s: String) -> void: count[0] += 1)
	r.step(12.0, full)
	check("покупка длится 12 с", r.phase == MatchRules.Phase.ACTIVE and r.timer == 75.0)
	r.end_round(0, ""); r.end_round(0, "")
	check("два завершения — одно очко", r.score[0] == 1 and count[0] == 1)
	r = MatchRules.new(); r.step(12.0, full); r.step(74.99, full)
	check("активация перед истечением", r.activate_uplink() and r.timer == 24.0)
	var zero: Array[int] = [0, 3]
	r.step(1.0, zero)
	check("передача идёт без атаки", r.phase == MatchRules.Phase.UPLINK)
	r.step(23.0, zero)
	check("истёкший таймер важнее отключения", not r.disable_uplink() and r.score[0] == 1)
	r = MatchRules.new(); r.step(12.0, full); r.activate_uplink(); r.step(5.0, full)
	check("отключение даёт победу защите", r.disable_uplink() and r.score[1] == 1)
	r = MatchRules.new(); r.step(12.0, full); r.step(75.0, full)
	check("время вышло — защита", r.score[1] == 1)
	r = MatchRules.new()
	for t in [0, 1, 0, 1, 0, 1]:
		r.step(12.0, full); r.end_round(t, ""); r.step(5.0, full)
		if r.round_no == 4: check("после трёх раундов смена ролей", r.attackers == 1)
	check("при 3:3 решающий раунд", r.final_round and r.phase == MatchRules.Phase.BUY)
	r.step(12.0, full)
	for i in 8 * 60 + 1: r.step(DT, full, 1)
	check("маяк 8 с даёт победу", r.score[1] == 4)
	r.step(5.0, full)
	check("матч завершён", r.phase == MatchRules.Phase.OVER and r.winner == 1)
	r = MatchRules.new(); r.loss_streak = [2, 0]; r.history = [{"team": 1}]
	check("награды 1700 / 1300", r.award(1) == 1700 and r.award(0) == 1300)

func _data() -> void:
	print("7. Данные")
	var c: Dictionary = CrosshairData.presets()[1]
	check("VS2 туда и обратно", CrosshairData.decode(CrosshairData.encode(c)) == c)
	check("старая строка VS1 читается", CrosshairData.decode("VS1;ffffff;90;8;2;5;0;2;1;1;131d25;1;0").get("len") == 8)
	check("плохие строки отклонены", CrosshairData.decode("VS2;1").is_empty() and CrosshairData.decode("VS1;ffffff;900;8;2;5;0;2;1;1;131d25;1;0").is_empty() and CrosshairData.decode("x".repeat(500)).is_empty())
	check("неверные настройки заменяются", Settings._safe("sens", "abc") == 2.5 and Settings._safe("sens", 99999.0) == 8.0 and Settings._safe("lang", 9) == 1)
	var none := []
	for t: String in SettingsPanel.TABS: for sec: Array in SettingsPanel.TABS[t]: for k: String in sec[1]: if not Settings.DEF.has(k) or not OptionRows.NAMES.has(k): none.append(k)
	check("у каждой строки настроек есть значение и имя", none.is_empty(), str(none))
	var untr := []
	for k: String in OptionRows.NAMES:
		if not I18n.EN.has(OptionRows.NAMES[k]): untr.append(OptionRows.NAMES[k])
		if Settings.DEF.has(k) and Settings.DEF[k].size() == 2: for x: String in Settings.DEF[k][1]: if x.unicode_at(x.length() - 1) > 1000 and not I18n.EN.has(x): untr.append(x)
	untr.erase("Русский")
	for x in CrosshairData.STYLES: if not I18n.EN.has(x): untr.append(x)
	check("все строки настроек переведены", untr.is_empty(), str(untr))
	var sp := SettingsPanel.new()
	add_child(sp)
	var short := []
	for t: String in SettingsPanel.TABS:
		sp.show_tab(t)
		var n := 0
		for sec: Array in SettingsPanel.TABS[t]: n += 1 + sec[1].size()
		if sp._body.get_child_count() < n + 1: short.append(t)
	check("все вкладки настроек строятся целиком", short.is_empty(), str(short))
	sp.free()
	Settings.put("preset", 2)
	var hi: bool = Settings.idx("shadows") == 2 and Settings.num("res_scale") == 1.0
	Settings.put("shadows", 0)
	check("набор качества меняет строки, ручная правка даёт «Своё»", hi and Settings.idx("preset") == 4)
	Settings.put("preset", 1)
	var missing := []
	check("личный ID создан и верного вида", Settings._good_id(Settings.pid) and Settings._good_id(Settings.make_id()), Settings.pid)
	var ids := {}
	for i in 2000: ids[Settings.make_id()] = true
	check("ID не повторяются на 2000 проб", ids.size() == 2000, str(ids.size()))
	var was: String = Settings.pid
	Settings.save()
	Settings.load_file()
	check("ID сохраняется между запусками", Settings.pid == was, Settings.pid)
	for ch in "ЁЙЩёйщАЯQz0123456789×°%—«»": for f in ["head", "text", "medium"]: if not Ui.font(f).has_char(ch.unicode_at(0)): missing.append(ch + f)
	check("шрифты содержат нужные знаки", missing.is_empty(), str(missing))

func _gear() -> void:
	print("Метательное и броня")
	var l := Loadout.new()
	l.money = 5000
	check("броня и гранаты покупаются с пределами", l.buy("armor") and not l.can_buy("armor") and l.buy("flash") and l.buy("flash") and not l.can_buy("flash") and l.buy("smoke") and l.buy("frag") and not l.can_buy("fire"))
	check("возврат гранаты", l.refund() and l.nades == (["flash", "flash", "smoke"] as Array[String]) and l.armor == 100)
	check("уровни: 0 очков — первый, 250 — второй", Skins.level(0)[0] == 1 and Skins.level(250)[0] == 2 and Skins.level(525)[0] == 3)
	var long := MatchRules.new()
	long.setup(MatchRules.Mode.LONG)
	var full: Array[int] = [5, 5]
	for i in 24:
		long.step(12.0, full); long.end_round(i % 2, ""); long.step(5.0, full)
		if i == 11: check("длинный матч: смена ролей после 12-го", long.attackers == 1 and long.round_no == 13)
	check("длинный матч: 12:12 — решающий", long.final_round and long.score == ([12, 12] as Array[int]))
	var r := RangeArena.new()
	add_child(r)
	await steps(5)
	for f in r.fighters: if f != r.player: f.spawn(Vector3(0, 0, -200), 0.0)
	r.set_physics_process(false)
	var g := r.nades
	var foe: Fighter = r._targets[0]
	var me := r.player
	me.spawn(Vector3(0, 0, 0), 0.0)
	me.cmd_pitch = 0.1
	await steps(3)
	var pts := g.predict(me, me.aim(), "frag")
	g.throw(me, "frag", me.aim())
	var last := Vector3.ZERO
	for i in 200:
		if not g.live.is_empty(): last = g.live[0].p
		await steps(1)
		if g.live.is_empty(): break
	check("дуга-подсказка совпадает с полётом", last.distance_to(pts[pts.size() - 1]) < 0.5, str(last.distance_to(pts[pts.size() - 1])))
	foe.spawn(Vector3(0, 0, -6), 0.0)
	me.health = 100
	await steps(2)
	g._frag(Vector3(0, 0.1, -5), me)
	check("осколки ранят соперника", foe.health < 60 and foe.alive, str(foe.health))
	foe.spawn(Vector3(0, 0, -6), 0.0)
	foe.armor = 0
	g._frag(Vector3(0, 0.1, -5), me)
	check("без брони урон больше", foe.health < 40, str(foe.health))
	foe.spawn(Vector3(0, 0, -6), PI)
	await steps(2)
	me.cmd_pitch = 0.0
	var face := g.blind_time(me, Vector3(0, 1.6, -5))
	me.cmd_yaw = PI
	check("вспышка: отвернувшегося слепит слабее", face > 2.0 and g.blind_time(me, Vector3(0, 1.6, -5)) < face * 0.3)
	me.cmd_yaw = 0.0
	g._smoke(Vector3(0, 0.07, -4), me)
	await steps(60)
	check("дым закрывает обзор", g.blocks(me.eye(), Vector3(0, 1.6, -9)) and not g.blocks(me.eye(), Vector3(9, 1.6, -4)))
	g._fire(Vector3(0, 0.07, -4), me)
	check("огонь в дыму не горит", g.fires.is_empty())
	g.clear()
	foe.spawn(Vector3(0, 0, -6), 0.0)
	await steps(2)
	g._fire(Vector3(0, 0.07, -6), me)
	await steps(61)
	check("огонь жжёт около 40 в секунду", foe.health >= 55 and foe.health <= 68, str(foe.health))
	var aim := g.solve(me, Vector3(3, 0, -12), "frag")
	check("бот находит бросок в точку", not aim.is_empty())
	r.queue_free()
	await steps(3)

func _skirmish() -> void:
	print("Стычка")
	var a := MatchArena.new()
	a.spectator_only = true
	a.mode = MatchRules.Mode.SKIRMISH
	a.match_seed = 4
	add_child(a)
	var thrown := {}
	var n := 0
	while a.rules.phase != MatchRules.Phase.OVER and n < 60 * 320:
		n += 1
		for s in a.nades.live: thrown[s.kind] = true
		await get_tree().physics_frame
	var back: int = 0
	for f in a.fighters: back += a.stats[f].deaths
	check("стычка доиграна, счёт %s" % [a.rules.score], a.rules.phase == MatchRules.Phase.OVER and a.rules.score.max() > 3)
	check("бойцы возвращаются", back > 10, str(back))
	check("боты бросают гранаты", thrown.size() >= 2, str(thrown.keys()))
	a.queue_free()
	await steps(3)

func _fighter(p: Vector3, yaw := 0.0) -> Fighter:
	var f := Fighter.new()
	add_child(f)
	f.setup(3)
	f.spawn(p, yaw)
	return f

func steps(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _solid(p: Vector3, s: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = s
	c.shape = x
	b.add_child(c)
	b.position = p
	add_child(b)
	return b

func _physics() -> void:
	print("4, 6, 7. Физика, попадания, касания")
	var floor_b := _solid(Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	var a := _fighter(Vector3.ZERO)
	var b := _fighter(Vector3(0, 0, -8), PI)
	var got: Array[Dictionary] = []
	a.fired.connect(func(_s: Dictionary, h: Dictionary) -> void: got.append(h))
	var hurt := [0]
	b.damaged.connect(func(_i: Dictionary) -> void: hurt[0] += 1)
	a.give("rif")
	await steps(70)
	a.weapon().spread_enabled = false
	a.cmd_events.append({"type": "press", "aim": a.aim()}); a.cmd_events.append({"type": "release"})
	await steps(3)
	check("выстрел в голову: 110 урона и одно событие", got.size() == 1 and got[0].kind == "fighter" and got[0].zone == "head" and got[0].damage == 110 and hurt[0] == 1 and not b.alive, str(got))
	b.spawn(Vector3(0, 0, -8), PI)
	await steps(30)
	got.clear()
	var wall := _solid(Vector3(0, 1, -5), Vector3(2, 3, 0.5))
	await steps(2)
	a.cmd_events.append({"type": "press", "aim": a.aim()}); a.cmd_events.append({"type": "release"})
	await steps(3)
	check("стена перед целью — ноль урона", got.size() == 1 and got[0].kind == "world" and b.health == 100)
	wall.queue_free()
	await steps(40)
	got.clear()
	var low := Vector2(0, -atan(0.22 / 8.0) )
	a.cmd_events.append({"type": "press", "aim": low}); a.cmd_events.append({"type": "release"})
	await steps(3)
	check("стык зон: засчитана одна", got.size() == 1 and b.health in [100 - 27, 0], str(b.health))
	# движение
	a.cmd_move = Vector2(1, 1)
	a.cmd_yaw = PI / 2
	await steps(40)
	check("диагональ не быстрее 215 ю/с", absf(a.h_speed() - 5.461) < 0.05, str(a.h_speed()))
	var stop := func(rev: bool) -> int:
		a.cmd_move = Vector2(1, 1)
		await steps(60)
		a.cmd_move = Vector2(-1, -1) if rev else Vector2.ZERO
		var k := 0
		while a.h_speed() > 5.461 * 0.34 and k < 60:
			k += 1
			await steps(1)
		a.cmd_move = Vector2.ZERO
		return k
	var free: int = await stop.call(false)
	var rev: int = await stop.call(true)
	check("контрстрейф останавливает вдвое быстрее", free >= 10 and free <= 14 and rev >= 4 and rev <= 7, "%d / %d шагов" % [free, rev])
	a.cmd_yaw = 0.0
	await steps(60)
	var y0 := a.global_position.y; var ymax := 0.0
	a.cmd_jump = true
	for i in 50:
		await steps(1)
		ymax = maxf(ymax, a.global_position.y - y0)
	check("прыжок около 57 юнитов (1,45 м)", absf(ymax - 1.42) < 0.08, str(ymax))
	a.give("linza")
	await steps(80)
	a.cmd_scope = true
	await steps(6)
	var zoomed := a.scope_t >= 1.0 and absf(a.top_speed() - 2.54) < 0.01
	a.cmd_events.append({"type": "press", "aim": a.aim()}); a.cmd_events.append({"type": "release"})
	await steps(8)
	var un := a.scope_t == 0.0
	await steps(90)
	check("«Линза»: после выстрела оптика опускается и возвращается", zoomed and un and a.scope_t >= 1.0)
	a.cmd_scope = false
	a.give("rif")
	_solid(Vector3(40, 0.25, 0), Vector3(2, 0.5, 4))
	a.spawn(Vector3(37, 0, 0), -PI / 2)
	a.cmd_move = Vector2(0, 1)
	await steps(50)
	check("ступень полблока преодолевается", a.global_position.x > 39.5, str(a.global_position))
	var top := 0.0
	a.spawn(Vector3(-40, 0, 0), 0)
	a.cmd_move = Vector2(0, 1)
	for i in 240:
		a.cmd_jump = true
		await steps(1)
		top = maxf(top, a.h_speed())
	check("серия прыжков вперёд не разгоняет", top < 5.6, str(top))
	a.spawn(Vector3(-40, 0, 20), 0); a.cmd_crouch = true
	await steps(15)
	var beam := _solid(Vector3(-40, 1.65, 20), Vector3(3, 0.5, 3))
	await steps(2)
	a.cmd_crouch = false
	await steps(20)
	check("под балкой встать нельзя", a.crouch_t > 0.9)
	beam.queue_free()
	await steps(20)
	check("без балки встаёт", a.crouch_t < 0.1)
	# поворот и касания
	var rig := PlayerRig.new()
	add_child(rig)
	var tc := TouchControls.new()
	tc.rig = rig
	rig.controls = tc
	var root := Control.new()
	add_child(root)
	Ui.full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tc)
	a.give("rif")
	rig.bind(a)
	await steps(80)
	a.cmd_yaw = 0.0
	Settings.v["sens"] = 2.5
	rig.look(Vector2(get_window().size.x * 0.5, 0))
	check("свайп на половину ширины — 120°", absf(rad_to_deg(a.cmd_yaw) + 120.0) < 0.01, str(rad_to_deg(a.cmd_yaw)))
	var c: Vector2 = tc._pos["fire"].c
	_touch(1, Vector2(150, tc.size.y - 150), true)
	_drag_ev(1, Vector2(150, tc.size.y - 240), Vector2(0, -90))
	_touch(2, c, true)
	_drag_ev(2, tc._pos["jump"].c, Vector2(-50, 0))      # палец ушёл на соседнюю кнопку
	var yaw := a.cmd_yaw
	await steps(20)
	check("движение, поворот и огонь вместе", a.h_speed() > 3.0 and a.weapon().mag < 29 and a.cmd_yaw == yaw and not a.is_airborne(), "%s %s" % [a.h_speed(), a.weapon().mag])
	rig.release_all()
	var mag := a.weapon().mag
	await steps(45)
	check("после сброса нет залипания", a.weapon().mag == mag and a.h_speed() < 0.01)
	_touch(2, c, false)
	_touch(3, c, true); _touch(3, c, false)
	await steps(5)
	check("после меню тап даёт один выстрел", a.weapon().mag == mag - 1)
	for n: Node in [rig, root, a, b, floor_b]: n.queue_free()
	await steps(2)

func _touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	get_viewport().push_input(e, true)

func _drag_ev(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = rel
	e.screen_relative = rel
	get_viewport().push_input(e, true)

func _aim(r: RangeArena, p: Vector3) -> void:
	var d := p - r.player.eye()
	r.player.cmd_yaw = atan2(-d.x, -d.z)
	r.player.cmd_pitch = atan2(d.y, Vector2(d.x, d.z).length())

func _shoot(r: RangeArena, n := 1) -> void:
	for i in n:
		r.rig.action("fire", true)
		await steps(2)
		r.rig.action("fire", false)
		await steps(30)

func _range() -> void:
	print("Полигон")
	var r := RangeArena.new()
	r.start_weapon = "rif"
	add_child(r)
	await steps(90)
	check("десять ботов перед игроком", r._targets.size() == 10 and r._targets.all(func(f: Fighter) -> bool: return f.alive and f.global_position.z < -2.0))
	check("боты ходят", r._targets.any(func(f: Fighter) -> bool: return f.h_speed() > 0.5))
	r.set_option("move", false)
	await steps(40)
	# сверху вниз список зон: стреляем в бота, которого не загораживают
	var f: Fighter = r._targets[0]
	for o in r._targets: if o != f: o.spawn(Vector3(-12 + r._targets.find(o) * 0.8, 0, -21), 0)
	f.spawn(Vector3(2, 0, -8), 0)
	r.set_option("heads", true)
	await steps(5)
	_aim(r, f.global_position + Vector3.UP * 0.95)
	await _shoot(r)
	check("только в голову: корпус не ранит", f.health == 100 and r.hits_n == 1, "%d %d" % [f.health, r.hits_n])
	r.set_option("heads", false)
	await _shoot(r)
	check("попадание в корпус ранит", f.health < 100)
	var n := 0
	while r.kills == 0 and n < 8:
		await _shoot(r)
		n += 1
	check("бот выбит и посчитан", r.kills == 1, str(r.kills))
	await steps(60)
	check("бот вернулся с полным здоровьем", f.alive and f.health == 100)
	r.look_at_zone(true)
	await steps(20)
	for id: String in ["gun:mp9", "opt:bots", "opt:peek", "opt:slow"]:
		var pad: Dictionary = r._pads.filter(func(p: Dictionary) -> bool: return p.act == id)[0]
		var was: bool = r.opt.get(id.substr(4), false)
		await steps(90)
		_aim(r, (pad.box as AABB).get_center() + Vector3(0, 0, 0.3))
		await _shoot(r)
		if id == "gun:mp9": check("выстрел по кнопке выдаёт оружие", r.player.weapon().data.id == "mp9", r.player.weapon().data.id)
		else: check("выстрел переключает " + id, r.opt[id.substr(4)] != was)
	check("боты убраны, стенки стоят, время замедлено", r._targets.all(func(o: Fighter) -> bool: return not o.alive) and r._walls[0].collision_layer == 1 and Engine.time_scale == 0.5)
	r.set_option("slow", false)
	r.take("rif")
	await steps(90)
	r.look_at_zone(true)
	await steps(5)
	r.clear_series()
	var got: Array[Vector2] = []
	r.player.fired.connect(func(q: Dictionary, _h: Dictionary) -> void: got.append(q.recoil))
	r.rig.action("fire", true)
	await steps(150)
	r.rig.action("fire", false)
	var far := 0.0
	for i in mini(got.size(), r._pattern.size()): far = maxf(far, got[i].distance_to(r._pattern[i]))
	check("рисунок на щите совпадает с очередью", r._pattern.size() == 30 and got.size() >= 20 and far < 0.4, "%d %d %.2f" % [r._pattern.size(), got.size(), far])
	print("    наибольшее расхождение, градусов: %.3f, пуль: %d" % [far, got.size()])
	r.set_option("slow", true)
	r.queue_free()
	await steps(3)
	check("после выхода время обычное", Engine.time_scale == 1.0)

func _profile() -> void:
	print("Профиль и учёт")
	var keep := [Settings.career, Settings.matches, Settings.pending]
	Settings.career = Settings.empty_career()
	Settings.matches = []
	Settings.pending = {}
	var m := MatchArena.new()
	m.match_seed = 3
	add_child(m)
	await steps(5)
	for b: Node in m.bots.values(): b.process_mode = Node.PROCESS_MODE_DISABLED
	if m._buy: m._buy.close()
	m.rules.timer = 0.0
	await steps(3)
	var me := m.player
	var foes := m.fighters.filter(func(f: Fighter) -> bool: return f.team != me.team)
	var pal: Fighter = m.fighters.filter(func(f: Fighter) -> bool: return f.team == me.team and f != me)[0]
	for f: Fighter in foes: f.armor = 100
	foes[0].take_damage(500, me, "shtrih", "head")
	foes[1].take_damage(45, me, "shtrih", "body")
	foes[1].take_damage(100, pal, "rif", "body")
	foes[2].take_damage(100, me, "shtrih", "body")
	var s: Dictionary = m.stats[me]
	check("убийства, помощь, голова, урон без перебора", s.kills == 2 and s.assists == 1 and s.heads == 1 and s.damage == 245 and s.first == 1, str(s))
	foes[3].take_damage(100, pal, "rif", "body")
	foes[4].take_damage(100, pal, "rif", "body")
	await steps(4)
	check("раунд посчитан, черновик сохранён", s.rounds == 1 and s.k2 == 1 and s.kast == 1 and Settings.pending.get("kills", 0) == 2, str(s))
	check("лучший раунда один", m.fighters.reduce(func(n: int, f: Fighter) -> int: return n + m.stats[f].mvp, 0) == 1)
	me.take_damage(500, foes[0], "rif", "body")
	m.queue_free()
	await steps(3)
	var a: Dictionary = Settings.career.all
	check("выход из матча засчитан как прерванный", a.matches == 1 and a.left == 1 and a.kills == 2 and a.deaths == 1 and Settings.pending.is_empty(), str(a))
	check("учёт по стволам", Settings.career.guns.shtrih.kills == 2 and Settings.career.guns.shtrih.heads == 1)
	Settings.add_match({"won": 1, "kills": 10, "deaths": 4, "shots": 100, "hits": 30, "score": "4:1"})
	check("К/Д за всё время", is_equal_approx(MatchStats.kd(Settings.career.all), 12.0 / 5.0) and Settings.career.all.wins == 1)
	var r := MatchStats.rating({"rounds": 100, "kills": 68, "deaths": 68, "assists": 12, "damage": 7500, "kast": 70})
	check("средний боец получает рейтинг около 1", absf(r - 1.0) < 0.08, str(r))
	Settings.save()
	Settings.load_file()
	check("статистика переживает перезапуск", Settings.career.all.kills == 12 and Settings.matches.size() == 2)
	var pg := ProfilePage.new()
	add_child(pg)
	for i in 3:
		pg.show_tab(i)
		await steps(2)
	check("вкладки профиля строятся", pg._list.get_child_count() == 3, str(pg._list.get_child_count()))
	pg.queue_free()
	Settings.career = keep[0]
	Settings.matches = keep[1]
	Settings.pending = keep[2]
	Settings.save()
	await steps(2)

func _layout() -> void:
	print("Раскладка кнопок")
	var keep: Dictionary = Settings.layouts.duplicate(true)
	var mode := Settings.idx("layout")
	Settings.layouts.clear()
	for m in 4:
		Settings.put("layout", m)
		var e := HudEditor.new()
		add_child(e)
		await steps(3)
		var c := e._c
		var clash := ""
		for a: String in c._pos:
			var ra := Rect2(c._pos[a].c - Vector2(c._pos[a].r * c._pos[a].w, c._pos[a].r), Vector2(c._pos[a].r * c._pos[a].w, c._pos[a].r) * 2)
			if not Rect2(Vector2.ZERO, c.size).encloses(ra): clash += a + " за краем; "
			for b: String in c._pos:
				if a < b and ra.intersects(Rect2(c._pos[b].c - Vector2(c._pos[b].r * c._pos[b].w, c._pos[b].r), Vector2(c._pos[b].r * c._pos[b].w, c._pos[b].r) * 2)): clash += a + "×" + b + "; "
		check("набор %d: кнопки на экране и не налезают" % m, clash == "", clash)
		e.queue_free()
		await steps(2)
	Settings.put("layout", 0)
	var ed := HudEditor.new()
	add_child(ed)
	await steps(3)
	var tc := ed._c
	var p0: Vector2 = tc._pos["jump"].c
	tc._down(0, p0)
	tc._drag(0, p0 + Vector2(-120, -60), Vector2(-120, -60))
	tc._up(0, p0 + Vector2(-120, -60))
	check("кнопка переезжает за пальцем", (tc._pos["jump"].c as Vector2).distance_to(p0 + Vector2(-120, -60)) < 12.0, str(tc._pos["jump"].c - p0))
	var r0: float = tc._pos["jump"].r
	tc.edit_selected(1.5, 0.5)
	check("размер и прозрачность", absf(tc._pos["jump"].r / r0 - 1.5) < 0.01 and absf(tc._pos["jump"].a - 0.5) < 0.01)
	tc.toggle_selected()
	check("кнопка скрывается", not tc._pos["jump"].on)
	check("огонь и джойстик скрыть нельзя", not tc.can_hide("fire") and not tc.can_hide("joy"))
	var moved: Vector2 = tc._pos["jump"].c
	ed.pick_set(1)
	check("у другого набора своя расстановка", tc._pos["jump"].on and (tc._pos["jump"].c as Vector2).distance_to(moved) > 5.0)
	ed.pick_set(0)
	check("первая расстановка сохранилась", not tc._pos["jump"].on and tc._pos["jump"].c == moved)
	tc.reset_layout()
	check("сброс возвращает место", tc._pos["jump"].on and (tc._pos["jump"].c as Vector2).distance_to(p0) < 1.0)
	ed.queue_free()
	# плашки оружия в бою
	var f := _fighter(Vector3(0, 0, 0))
	var rig := PlayerRig.new()
	add_child(rig)
	f.give("shtrih")
	f.give("rif")
	rig.bind(f)
	rig.action("slot1", true)
	await steps(3)
	check("касание плашки достаёт пистолет", f.slot == 1)
	rig.action("slot0", true)
	await steps(3)
	check("касание плашки возвращает автомат", f.slot == 0)
	rig.queue_free()
	f.queue_free()
	Settings.layouts.clear()
	Settings.layouts.merge(keep)
	Settings.put("layout", mode)
	await steps(2)

func _path_len(map: RID, a: Vector3, b: Vector3) -> float:
	var p := NavigationServer3D.map_get_path(map, a, b, true)
	var l := 0.0
	for i in range(1, p.size()): l += p[i].distance_to(p[i - 1])
	return l if p.size() > 1 and p[-1].distance_to(b) < 1.0 else -1.0

func _bots_map() -> void:
	print("Карта")
	var m: Node3D = load("res://scenes/maps/breakwater.scn").instantiate()
	add_child(m)
	await steps(6)
	var nav := get_viewport().find_world_3d().navigation_map
	nav = (m.get_node("Nav") as NavigationRegion3D).get_navigation_map()
	for i in 300:          # синхронизация карты идёт в фоне
		if _path_len(nav, Vector3(6.5, 0, 24.5), Vector3(32, 0, 20)) > 0.0: break
		OS.delay_msec(5)
		await steps(1)
	await steps(4)
	var pts: Array = [Breakwater.BEACON, Breakwater.TERMINALS.A + Vector3(0, 0, 1), Breakwater.TERMINALS.B - Vector3(0, 0, 1)]
	pts.append_array(Breakwater.HOLD_A + Breakwater.HOLD_B + Breakwater.HOLD_MID)
	for k: String in Breakwater.ROUTES: for r: Array in Breakwater.ROUTES[k]: pts.append_array(r)
	for s: Array in Breakwater.SCREENS: pts.append(s[0])
	var fail := []
	for side: Array in Breakwater.SPAWNS:
		for p: Vector3 in pts:
			if _path_len(nav, side[0], p) < 0.0 or _path_len(nav, p, side[0]) < 0.0: fail.append(p)
	check("все точки достижимы с обеих баз и обратно", fail.is_empty(), str(fail))
	var da := _path_len(nav, Breakwater.FINAL_SPAWNS[0][0], Breakwater.BEACON)
	var db := _path_len(nav, Breakwater.FINAL_SPAWNS[1][0], Breakwater.BEACON)
	check("решающий раунд: равные пути к маяку (%.1f / %.1f)" % [da, db], absf(da - db) < 1.0)
	print("  пути: атака A %.0f B %.0f, защита A %.0f B %.0f" % [_path_len(nav, Breakwater.SPAWNS[0][0], pts[1]), _path_len(nav, Breakwater.SPAWNS[0][0], pts[2]), _path_len(nav, Breakwater.SPAWNS[1][0], pts[1]), _path_len(nav, Breakwater.SPAWNS[1][0], pts[2])])
	var los := 0
	var space := get_viewport().find_world_3d().direct_space_state
	for ax in range(3, 12, 2):
		for az in range(19, 31, 2):
			for bz in range(19, 31, 2):
				for bx in range(53, 62, 3):
					if Ballistics.ray(space, Vector3(ax, 1.6, az), Vector3(bx, 1.6, bz), 1).is_empty(): los += 1
	check("базы не простреливаются на старте", los == 0, str(los))
	# ногами через канал в обе стороны
	var f := _fighter(Vector3(24.5, 0, 39.5), -PI / 2)
	f.cmd_move = Vector2(0, 1)
	await steps(260)
	check("канал: запад → восток", f.global_position.x > 40.0, str(f.global_position))
	f.spawn(Vector3(41.5, 0, 39.5), PI / 2)
	f.cmd_move = Vector2(0, 1)
	await steps(260)
	check("канал: восток → запад", f.global_position.x < 25.8, str(f.global_position))
	f.queue_free(); m.queue_free()
	await steps(2)

func _full_match() -> void:
	print("Матч ботов")
	var a := MatchArena.new()
	a.spectator_only = true
	var arg := OS.get_cmdline_user_args()
	a.match_seed = int(arg[0]) if arg.size() > 0 else 5
	add_child(a)
	a.rules.round_ended.connect(func(t: int, r: String) -> void: print("  раунд %d: команда %d, %s, живы %s" % [a.rules.round_no, t, r, a.alive_counts()]))
	var n := 0
	var t0 := Time.get_ticks_usec()
	while a.rules.phase != MatchRules.Phase.OVER and n < 60 * 800:
		n += 1
		await get_tree().physics_frame
	check("два состава ботов закончили матч, счёт %s" % [a.rules.score], a.rules.phase == MatchRules.Phase.OVER)
	print("  шагов %d, среднее на шаг %.2f мс" % [n, (Time.get_ticks_usec() - t0) / 1000.0 / n])
	var sh := 0
	var hi := 0
	for s: Dictionary in a.stats.values(): sh += s.shots; hi += s.hits
	print("  выстрелов %d, попаданий %d" % [sh, hi])
	a.queue_free()
	await steps(3)

func _sessions() -> void:
	print("9. Повторные матчи и перезапуск")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await steps(5)
	var base := 0
	var same := true
	for i in 3:
		main.start_match()
		await steps(30)
		var n := get_tree().get_node_count()
		if i == 0: base = n
		same = same and absi(n - base) <= 2 and main._world.fighters.size() == 10 and main._world.bots.size() == 9
		var r: MatchRules = main._world.rules
		r.phase = MatchRules.Phase.ACTIVE
		r.score = [3, 1]
		r.end_round(0, "Время вышло")
		for k in 310: await get_tree().physics_frame
		same = same and r.phase == MatchRules.Phase.OVER
		if i == 1:
			main.show_menu()
			await steps(5)
	check("три матча подряд без дублей узлов и ботов", same, str(base))
	main.queue_free()
	Settings.put("lang", 1)
	Settings.crosshair_id = 2
	Settings.layouts = {"l0": {"fire": [200.0, 200.0, 1.2, 0.5]}}
	Settings.save()
	Settings.v["lang"] = 0
	Settings.layouts = {}
	Settings.crosshair_id = 0
	Settings.load_file()
	check("язык, прицел и раскладка сохраняются", Settings.idx("lang") == 1 and Settings.crosshair_id == 2 and Settings.layouts.l0.fire[2] == 1.2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	await steps(3)
