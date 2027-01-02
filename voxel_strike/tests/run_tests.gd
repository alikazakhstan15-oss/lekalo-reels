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

func ctx(speed := 0.0) -> Dictionary: return {"aim": Vector2.ZERO, "speed": speed, "airborne": false, "crouched": false, "scoped": false}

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
	_weapons()
	_rules()
	_data()
	await _physics()
	for m in ["_bots_map", "_full_match"]:
		if has_method(m): await call(m)
	print("ИТОГ: пройдено %d, ошибок %d" % [ok, bad])
	get_tree().quit(1 if bad else 0)

func _weapons() -> void:
	print("1-5. Оружие")
	var w := sim("shtrih")
	w.press(Vector2(0.5, 0)); w.release()
	var s := w.step(DT, ctx())
	check("тап между шагами — один выстрел с направлением нажатия", s.size() == 1 and s[0].aim.x == 0.5)
	idle(w, 1.0)
	check("лишних выстрелов нет", w.mag == 11)
	check("удержание «Штриха» не повторяет", hold(w, 1.0).size() == 1)
	w = sim("rif")
	var n := hold(w, 0.95).size()
	check("«Риф» 0,95 с: 10 выстрелов, остаток 14", n == 10 and w.mag == 14, "%d/%d" % [n, w.mag])
	w = sim("roy")
	n = hold(w, 0.95).size()
	check("«Рой» 0,95 с: 13 выстрелов, остаток 17", n == 13 and w.mag == 17, "%d/%d" % [n, w.mag])
	w = sim("rif")
	w.press(Vector2.ZERO); w.press(Vector2.ZERO)
	n = 0
	for i in 57: n += w.step(DT, ctx()).size()
	check("два источника огня не удваивают темп", n == 10)
	w = sim("rif"); w.spread_enabled = false
	var shots := hold(w, 2.4)
	var fit := shots.size() == 24
	for i in shots.size(): fit = fit and (shots[i].recoil as Vector2).distance_to(w.data.recoil_at(i + 1)) < 0.0001
	check("24 выстрела без разброса лежат на кривой", fit, str(shots.size()))
	idle(w, 0.5); w.refill()
	check("после восстановления первый выстрел в центр", (hold(w, DT)[0].recoil as Vector2).length() < 0.0001)
	w = sim("rif"); hold(w, 1.0); idle(w, 0.2)
	var before := w.recoil_offset()
	var re := hold(w, DT)
	check("короткая пауза продолжает без скачка", before.length() > 0.1 and (re[0].recoil as Vector2).distance_to(before) < 0.15)
	var a := sim("rif", 77); var b := sim("rif", 77)
	var sa := hold(a, 2.0); var sb := hold(b, 2.0)
	var same := sa.size() == sb.size()
	for i in sa.size(): same = same and sa[i].spread == sb[i].spread
	check("одинаковое зерно — одинаковый разброс", same and sa[10].spread != Vector2.ZERO)
	check("первый точный выстрел без разброса", (sa[0].spread as Vector2) == Vector2.ZERO)
	w = sim("rif"); w.mag = 14
	w.start_reload(); idle(w, 1.2); w.holster()
	check("отмена до фиксации: 14/72", w.mag == 14 and w.reserve == 72)
	w.deploy(); idle(w, 0.5); w.start_reload(); idle(w, 1.3); w.holster()
	check("отмена после фиксации: 24/62", w.mag == 24 and w.reserve == 62, "%d/%d" % [w.mag, w.reserve])
	w.deploy(); idle(w, 3.0)
	check("повторное переключение не дублирует", w.mag == 24 and w.reserve == 62)
	w = sim("rif"); w.mag = 0; w.events.clear()
	hold(w, 1.0)
	check("пустой магазин: один щелчок", w.events.filter(func(e: Dictionary) -> bool: return e.type == "dry").size() == 1)
	w = sim("rif"); w.start_inspect(); var insp := w.state() == WeaponSim.State.INSPECT
	check("огонь прерывает осмотр", insp and hold(w, DT).size() == 1 and w.state() != WeaponSim.State.INSPECT)
	w = sim("linza"); hold(w, DT); w.holster(); w.deploy(); idle(w, 0.44)
	check("смена не сбрасывает задержку", hold(w, DT).is_empty())

func _rules() -> void:
	print("8. Правила и экономика")
	var l := Loadout.new()
	check("недостаток средств отклоняется", not l.buy("rif") and l.money == 1600)
	check("покупка и возврат", l.buy("roy") and l.money == 250 and l.refund() and l.money == 1600 and l.primary == "" and not l.refund())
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
	check("VS1 туда и обратно", CrosshairData.decode(CrosshairData.encode(c)) == c)
	check("плохие строки VS1 отклонены", CrosshairData.decode("VS2;1").is_empty() and CrosshairData.decode("VS1;ffffff;900;8;2;5;0;2;1;1;131d25;1;0").is_empty() and CrosshairData.decode("x".repeat(500)).is_empty())
	check("неверные настройки заменяются", Settings._safe("sens", "abc") == 240.0 and Settings._safe("sens", 99999.0) == 720.0 and Settings._safe("lang", 9) == 1)
	var missing := []
	for ch in "ЁЙЩёйщАЯQz0123456789×°%—«»": for f in ["head", "text", "medium"]: if not Ui.font(f).has_char(ch.unicode_at(0)): missing.append(ch + f)
	check("шрифты содержат нужные знаки", missing.is_empty(), str(missing))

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
	await steps(30)
	a.cmd_events.append({"type": "press", "aim": a.aim()}); a.cmd_events.append({"type": "release"})
	await steps(3)
	check("выстрел в голову: 102 урона и одно событие", got.size() == 1 and got[0].kind == "fighter" and got[0].zone == "head" and got[0].damage == 102 and hurt[0] == 1 and not b.alive, str(got))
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
	check("стык зон: засчитана одна", got.size() == 1 and b.health in [100 - 29, 0], str(b.health))
	# движение
	a.cmd_move = Vector2(1, 1)
	a.cmd_yaw = PI / 2
	await steps(40)
	check("диагональ не быстрее 5,2", absf(a.h_speed() - 5.2) < 0.05, str(a.h_speed()))
	a.cmd_move = Vector2.ZERO
	var k := 0
	while a.h_speed() > 0.01 and k < 30:
		k += 1
		await steps(1)
	check("торможение около 110 мс", k >= 6 and k <= 8, str(k))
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
	check("серия прыжков не разгоняет", top < 5.25, str(top))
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
	await steps(40)
	a.cmd_yaw = 0.0
	Settings.v["sens"] = 240.0
	rig.look(Vector2(get_window().size.x * 0.5, 0))
	check("свайп на половину ширины — 120°", absf(rad_to_deg(a.cmd_yaw) + 120.0) < 0.01, str(rad_to_deg(a.cmd_yaw)))
	var c: Vector2 = tc._pos["fire"].c
	_touch(1, Vector2(150, tc.size.y - 150), true)
	_drag_ev(1, Vector2(150, tc.size.y - 240), Vector2(0, -90))
	_touch(2, c, true)
	_drag_ev(2, tc._pos["jump"].c, Vector2(-50, 0))      # палец ушёл на соседнюю кнопку
	var yaw := a.cmd_yaw
	await steps(20)
	check("движение, поворот и огонь вместе", a.h_speed() > 3.0 and a.weapon().mag < 23 and a.cmd_yaw == yaw and not a.is_airborne(), "%s %s" % [a.h_speed(), a.weapon().mag])
	rig.release_all()
	var mag := a.weapon().mag
	await steps(30)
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
