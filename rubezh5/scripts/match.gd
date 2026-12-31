class_name Match extends Node3D
## Правила матча: режимы, раунды, экономика, урон, гранаты, заряд.
const BOT_NAMES := ["Кефир","Гвоздь","Тундра","Борщ","Сквозняк","Пломбир","Шпала","Искандер","Вьюга","Чингиз","Лапша","Компас","Барсик","Дизель","Гусь","Форточка","Молния","Филин","Кирпич","Буран"]
var mode := "bomb"
var map: GameMap
var fx: Fx
var hud: Hud
var actors: Array[Actor] = []
var player: Player
var me: Actor
var diff := 1
var now := 0.0
var phase := "freeze"
var phase_t := 0.0
var scores := [0, 0]
var round_n := 0
var to_win := 7
var loss := [0, 0]
var time_left := 0.0
var limit := 50
var feed := []
var noises := []
var smokes := []       # {p, r, until}
var fires := []        # {p, r, until, by}
var nades := []
var respawns := {}
var train: TrainWall
# заряд
var bomb_state := "none"
var bomb_pos := Vector3.ZERO
var bomb_t := 0.0
var bomb_beep := 0.0
var bomb_node: Node3D
var defused_by = null
var plan := {"site": 0, "route": 0, "def": {}}
# волны
var wave := 0
var wave_queue := 0
var wave_buy := 0.0
var result := ""
var over := false
var live_ := false
var puppet := false       # клиент сети или повтор: правила не считаем
var replay := false
var hold := false          # хост ждёт клиентов: счёт и время стоят
var rec: Replay
var rayn := 0
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var banner_col := Color.WHITE
var log_fast := false

func _ready() -> void:
	randomize()
	var o: Dictionary = Game.match_opts
	mode = o.get("mode", "bomb"); diff = o.get("diff", 1); to_win = o.get("rounds", 7)
	replay = o.has("clip"); puppet = replay or Net.client()
	if Net.on: Net.m = self
	map = GameMap.new(); add_child(map); map.setup(o.get("map", "bazar"))
	if map.id == "train": train = TrainWall.new(); add_child(train); train.setup(self, 0.0, 6.0)
	fx = Fx.new(); add_child(fx)
	apply_picture()
	Sfx.loop("amb", -20)
	_make_bomb()
	_make_actors(o.get("side", 2))
	if replay:
		live_ = true; phase = "live"; var rv: Node = load("res://scripts/replay_view.gd").new(); rv.m = self; add_child(rv); return
	hud = Hud.new(); hud.m = self; add_child(hud)
	var nm := get_world_3d().navigation_map
	for k in 120:
		await get_tree().physics_frame
		if k > 3 and NavigationServer3D.map_get_iteration_id(nm) > 0 and NavigationServer3D.map_get_path(nm, map.pos_of(map.d.dm[0]), map.pos_of(map.d.dm[1]), true).size() > 1: break
	hold = Net.on and not puppet; live_ = true
	if puppet: return
	if Net.on: await get_tree().create_timer(1.5).timeout     # даём клиентам загрузиться
	hold = false
	match mode:
		"bomb": time_left = 0; new_round()
		"tdm": limit = 50; time_left = 600
		"ffa": limit = 25; time_left = 600
		"race": time_left = 900
		"range": time_left = 0
		"waves": time_left = 0
	if mode != "bomb":
		phase = "live"
		for a in actors:
			if mode == "waves" and a.team == 0: a.spawn(Vector3(0, -50, 0), 0); a.alive = false; a.visible = false; a.cs.disabled = true; continue
			_loadout(a); _place(a)
		if mode == "waves": wave_buy = 14.0; say("Подготовка", "Купи снаряжение: первая волна близко", Color(.5,.8,1), 4)
		elif mode == "race": say("Гонка стволов", "Убийство — новый ствол. Финал — нож", Color(1,.8,.3), 4)
		else: say(Game.MODES[mode].name, "До %d убийств" % limit if mode != "range" else "Открой магазин и выбирай оружие", Color(1,.8,.3), 4)

func apply_picture() -> void:
	var e := map.env; e.adjustment_enabled = true
	e.adjustment_brightness = Game.cfg.gamma; e.adjustment_contrast = Game.cfg.contrast * 1.08; e.adjustment_saturation = Game.cfg.sat * .88
	map.light_quality()

func say(t: String, s := "", c := Color.WHITE, d := 3.0) -> void: _say(t, s, c, d); ev("say", [t, s, c, d])
func _say(t: String, s: String, c: Color, d: float) -> void: banner = t; banner_sub = s; banner_col = c; banner_t = d

func _make_bomb() -> void:
	bomb_node = Node3D.new(); add_child(bomb_node); bomb_node.visible = false
	var bm: Node3D = load("res://assets/w2/bomb.glb").instantiate(); bm.scale = Vector3.ONE * .42; bm.rotation.y = PI / 2; bomb_node.add_child(bm)
	var l := OmniLight3D.new(); l.name = "L"; l.light_color = Color(1,.1,.05); l.omni_range = 3; l.position.y = .4; l.light_energy = 0; bomb_node.add_child(l)

func _make_actors(side: int) -> void:
	if replay or Net.on:
		var ros: Array = Game.match_opts.clip.roster if replay else Net.roster; var cn := {}
		for i in ros.size():
			var q: Array = ros[i]; var a: Actor; var mine: bool = not replay and q[3] == multiplayer.get_unique_id()
			if mine and Game.auto: a = Bot.new(); me = a
			elif mine: player = Player.new(); a = player; me = a
			elif replay or q[3] > 0 or puppet: a = Puppet.new()
			else: a = Bot.new()
			a.match_ = self; a.team = q[0]; a.side = q[1]; a.nick = q[2]; a.peer = q[3]; a.is_human = q[3] > 0; a.i_ = i; a.idx = q[4] if q.size() > 4 else cn.get(a.side, 0); cn[a.side] = cn.get(a.side, 0) + 1
			add_child(a); actors.append(a); a.base_setup(); a.setup()
			if puppet and not replay: a.spawn(Vector3(4, -30, 4), 0); a.alive = false; a.visible = false
		if me == null: me = actors[Game.match_opts.clip.who if replay else 0]
		return
	if side == 2: side = randi() % 2
	var names := BOT_NAMES.duplicate(); names.shuffle()
	var specs := []      # [team, side]
	match mode:
		"bomb", "tdm":
			for i in 5: specs.append([side, side])
			for i in 5: specs.append([1 - side, 1 - side])
		"ffa", "race":
			for i in 8: specs.append([10 + i, i % 2])
		"waves":
			for i in 3: specs.append([1, 1])
			for i in 8: specs.append([0, 0])
		"range":
			specs.append([1, 1])
			for i in 6: specs.append([0, 0])
	var cnt := {}
	for i in specs.size():
		var a: Actor
		if i == 0 and not Game.auto: player = Player.new(); a = player; a.is_human = true; a.nick = Game.cfg.nick
		else: a = Bot.new(); a.nick = names[i % names.size()]
		if i == 0: me = a
		a.i_ = i; a.match_ = self; a.team = specs[i][0]; a.side = specs[i][1]; a.idx = cnt.get(a.side, 0); cnt[a.side] = a.idx + 1
		add_child(a); actors.append(a); a.base_setup(); a.setup()

# ---------- появление ----------
func yaw_to(from: Vector3, to: Vector3) -> float:
	var v := to - from; return atan2(-v.x, -v.z)

func _sp(a: Actor, p: Vector3, y: float) -> void: a.spawn(p, y); ev("spawn", [a.i_, p, y]); Net.send_inv(a)

func _place(a: Actor) -> void:
	var c := Vector3(map.W, 0, map.H)
	if mode in ["bomb", "waves", "range"]:
		var sp: Array = map.d.spawns[a.side]; var p := map.pos_of(sp[a.idx % sp.size()])
		if mode == "range" and a != me: p = map.pos_of([[13,6],[18,10],[22,8],[13,16],[20,2],[8,5]][a.idx % 6] if map.id == "hangar" else map.d.dm[a.idx % map.d.dm.size()])
		_sp(a, p, yaw_to(p, map.pos_of(map.d.mids[0]) if mode != "range" or a == me else me.global_position)); return
	var pts := []
	for q in map.d.dm: pts.append(map.pos_of(q))
	if mode == "tdm":
		for q in map.d.spawns[a.side]: pts.append(map.pos_of(q))
	var best := -INF; var bp: Vector3 = pts[0]
	for p: Vector3 in pts:
		var s := randf() * 9.0; var mn := 60.0
		for o in actors:
			if not o.alive or o == a: continue
			var dd := o.global_position.distance_to(p)
			if a.enemy_of(o): mn = minf(mn, dd)
			elif dd < 2: s -= 40
			else: s -= minf(dd, 40) * .12
		s += minf(mn, 34)
		if mn < 9: s -= 60
		if s > best: best = s; bp = p
	_sp(a, bp, yaw_to(bp, c)); a.guard = 1.5

func _loadout(a: Actor) -> void:
	if mode == "race":
		a.strip(); var id: String = Weapons.RACE[a.race_i]
		if id != "knife": a.give(id, false)
		a.armor = 100; a.helmet = true; return
	if mode == "waves":
		if a.team == 1 and a.slots[2] == null: a.strip(); a.give("sokol", false); a.armor = 100; a.money = 2400
		return
	if mode == "range":
		if a.slots[2] == null: a.strip(); a.give("sokol", false); a.give("grifon", false); a.money = 16000
		a.nades = ["he","flash","smoke","fire"]
		if a != me: a.strip(); a.armor = 100 if a.idx % 2 else 0
		return
	# командный бой и «каждый за себя»: своё оружие сохраняется, боты берут случайное
	a.armor = 100; a.helmet = true; a.money = 16000
	if a is Bot or a.slots[1] == null:
		a.strip(); a.armor = 100; a.helmet = true
		a.give(["varan","grifon","bars","varan","grifon","ritm","osa","grom","arktika","strizh"][randi() % 10] if a is Bot else ("varan" if a.side == 0 else "grifon"), false)
		a.give("sokol" if a.side else "iskra", false)
	if a.nades.is_empty(): a.give(["he","flash","smoke","fire"][randi() % 4]); a.give("he")

func free_ammo(_a: Actor) -> bool: return mode in ["range", "race", "ffa", "tdm"]

# ---------- магазин ----------
func can_buy(a: Actor) -> bool:
	if not a.alive or over: return false
	match mode:
		"bomb":
			if phase == "freeze": return true
			return phase == "live" and phase_t < 15 and a.global_position.distance_to(map.pos_of(map.d.spawns[a.side][0])) < 22
		"waves": return a.team == 1 and wave_buy > 0
		"race": return false
	return true

func price(a: Actor, id: String) -> int:
	if mode in ["tdm", "ffa", "range"]: return 0
	match id:
		"armor": return 650
		"helmet": return 350 if a.armor > 0 else 1000
		"kit": return 400
	return Weapons.D[id].price

func buy(a: Actor, id: String) -> bool:
	if not can_buy(a): return false
	if puppet: Net.c_buy.rpc_id(1, id); Sfx.ui("buy", -8); return false
	var p := price(a, id)
	if a.money < p: return false
	match id:
		"armor":
			if a.armor >= 100: return false
			a.armor = 100
		"helmet":
			if a.helmet and a.armor >= 100: return false
			a.armor = 100; a.helmet = true
		"kit":
			if a.kit or a.side != 1: return false
			a.kit = true
		_:
			var d: Dictionary = Weapons.D[id]
			if mode == "bomb" and Weapons.SIDE.get(id, a.side) != a.side: return false
			if d.slot == 4:
				if a.nades.size() >= 4 or a.nades.count(id) >= (2 if id == "flash" else 1): return false
			elif a.slots[d.slot] and a.slots[d.slot].id == id: return false
			a.give(id, d.slot != 4)
	a.money -= p
	if a == me and not Game.auto: Sfx.ui("buy", -6)
	return true

# ---------- раунды «Закладки» ----------
func new_round() -> void:
	round_n += 1
	if round_n == to_win:       # смена сторон
		scores.reverse(); loss = [0, 0]
		_swap(); ev("swap", [])
		say("Смена сторон", "Теперь ты за: " + Game.TEAM_NAME[me.team] if not Net.on else "Команды поменялись ролями", Game.TEAM_COL[me.team], 5)
	phase = "freeze"; phase_t = 0; time_left = 12.0 if not Game.auto else 1.0
	nades.map(func(n): n.node.queue_free()); nades.clear(); smokes.clear(); fires.clear(); noises.clear(); fx.clear()
	bomb_state = "carried"; bomb_node.visible = false; defused_by = null; bomb_t = 0
	var att := []; var holds := []
	for a in actors:
		if a.slots[2] == null: a.give("sokol" if a.side else "iskra", false)
		a.bomb = false; a.use_t = 0; a.use_hold = false
		_place(a); a.frozen = true
		if a.team == 0: att.append(a)
	# заряд чаще у игрока-атакующего не лежит: отдаём боту, если он есть
	var c: Actor = att[randi() % att.size()]; c.bomb = true
	plan.site = randi() % 2; plan.route = randi() % 3; plan.def = {}
	var di := 0; var hold_site := [0, 1, 0, 1, 2]; hold_site.shuffle()
	for a in actors:
		if a.team == 1: plan.def[a] = hold_site[di % 5]; di += 1
		if a is Bot: a.round_start()
	if round_n != to_win: say("Раунд %d" % round_n, "Закупка", Color(1,.85,.45), 2.5)
	ev("round", [])
	if is_instance_valid(hud): hud.on_round()
	Sfx.ui("round", -8)

func _swap() -> void:
	for a in actors:
		a.team = 1 - a.team; a.side = a.team; a.money = 800; a.strip(); a.bomb = false
		a.body.queue_free(); a.body = Body.new(); a.add_child(a.body); a.body.setup(a.side, a.idx); a.on_body(); a.alive = true

func alive_n(t: int) -> int:
	var n := 0
	for a in actors: n += int(a.alive and a.team == t)
	return n

func end_round(win: int, why: String) -> void:
	if phase == "end" or over: return
	phase = "end"; phase_t = 0; scores[win] += 1
	loss[1 - win] = mini(loss[1 - win] + 1, 5); loss[win] = maxi(loss[win] - 1, 0)
	for a in actors:
		if a.team == win: a.money += 3500 if why in ["Заряд взорван", "Заряд обезврежен"] else 3250
		else: a.money += mini(1400 + 500 * (loss[a.team] - 1), 3400) + (800 if a.team == 0 and bomb_state in ["defused", "planted"] else 0)
		a.money = mini(a.money, 16000)
	var mine := me.team == win
	say("Раунд за командой «%s»" % Game.TEAM_NAME[win], why, Game.TEAM_COL[win], 4.5); Sfx.ui("win" if mine else "lose", -6)
	if scores[win] >= to_win: finish(mine)

func finish(win: bool, wa: Actor = null) -> void:
	if over: return
	if not puppet: ev("finish", [(me.team if win else 1 - me.team) if mode != "ffa" and mode != "race" else -1, wa.i_ if wa else -1])
	if rec: rec.flush()
	over = true; phase = "over"; result = "ПОБЕДА" if win else "ПОРАЖЕНИЕ"; phase_t = 0
	Engine.time_scale = 1.0 if not Game.auto else Engine.time_scale
	if mode != "bomb": Sfx.ui("win" if win else "lose", -4)
	if not Game.auto and mode != "range":
		var xp := me.kills * 12 + me.assists * 5 + (150 if win else 40) + (wave * 25 if mode == "waves" else 0)
		var l0 := Game.level(); Game.stats.xp += xp; Game.stats.games += 1; Game.stats.wins += int(win)
		if mode == "waves": Game.stats.best_wave = maxi(Game.stats.best_wave, wave)
		Game.save(); hud.final_xp = xp
		var coins := me.kills * 8 + me.assists * 3 + (120 if win else 40) + wave * 20 + (200 * (Game.level() - l0)); Game.stats.coins += coins; hud.final_coins = coins
		if mode != "waves": hud.final_mmr = Game.rate(win, me.kills, me.deaths, diff)
		Game.save(); hud.level_up = Game.level() > l0
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(hud): hud.show_final()

# ---------- главный цикл ----------
func _process(dt: float) -> void:
	if live_: Game.watch_fps(dt)

func _physics_process(dt: float) -> void:
	if not live_: return
	if replay: _nades(dt); _fires(dt); return
	now += dt; phase_t += dt; banner_t -= dt
	if rec and not over: rec.tick(dt)
	Net.tick(dt)
	noises = noises.filter(func(n): return now - n.t < 1.2)
	smokes = smokes.filter(func(s): return s.until > now)
	_nades(dt); _fires(dt)
	if over or hold: return
	if puppet:
		time_left -= dt; bomb_t -= dt
		if bomb_state == "planted":
			bomb_beep -= dt; var bl: OmniLight3D = bomb_node.get_node("L"); bl.light_energy = move_toward(bl.light_energy, 0, dt * 14)
			if bomb_beep <= 0: bomb_beep = clampf(bomb_t / 40.0, .1, 1.0); bl.light_energy = 3; Sfx.at("beep", bomb_pos, 4)
		for a in respawns.keys():
			respawns[a] = maxf(0, respawns[a] - dt)
		return
	match mode:
		"bomb": _tick_bomb(dt)
		"waves": _tick_waves(dt)
		"range": pass
		_:
			time_left -= dt
			if time_left <= 0: _time_over()
	for a in respawns.keys():
		respawns[a] -= dt
		if respawns[a] <= 0:
			respawns.erase(a); _loadout(a); _place(a)
			if a is Bot: a.round_start()

func _time_over() -> void:
	if mode == "tdm": finish(scores[me.team] >= scores[1 - me.team])
	else:
		var b := me
		for a in actors:
			if (a.kills if mode == "ffa" else a.race_i) > (b.kills if mode == "ffa" else b.race_i): b = a
		say("Победил: " + b.nick, "", Color(1,.8,.3), 6); finish(b == me, b)

func _tick_bomb(dt: float) -> void:
	match phase:
		"freeze":
			time_left -= dt
			if time_left <= 0:
				phase = "live"; phase_t = 0; time_left = 105
				for a in actors: a.frozen = false
		"live":
			if bomb_state != "planted":
				time_left -= dt
				if time_left <= 0: end_round(1, "Время вышло"); return
			if alive_n(0) == 0 and bomb_state != "planted": end_round(1, "Рейдеры уничтожены"); return
			if alive_n(1) == 0: end_round(0, "Щит уничтожен"); return
			_tick_charge(dt)
		"end":
			if bomb_state == "planted" and bomb_t > 0: _tick_charge(dt)
			if phase_t > (5.0 if not Game.auto else 1.0): new_round()

## Ближайшая проходимая точка; до первой синхронизации навигации возвращает исходную
func nav_near(p: Vector3) -> Vector3:
	var nm := get_world_3d().navigation_map; return NavigationServer3D.map_get_closest_point(nm, p) if NavigationServer3D.map_get_iteration_id(nm) > 0 else p
func can_plant(a: Actor) -> bool: return a.bomb and a.alive and map.in_site(a.global_position) >= 0 and a.is_on_floor() and phase == "live"
func can_defuse(a: Actor) -> bool: return a.alive and a.team == 1 and bomb_state == "planted" and a.global_position.distance_to(bomb_pos) < 1.7

func _tick_charge(dt: float) -> void:
	for a in actors:
		if not a.alive: continue
		if a.use_hold and can_plant(a):
			if a.use_t == 0: Sfx.at("plant", a.global_position, -4); bomb_node.scale = Vector3.ONE
			if a.use_t > .35: bomb_node.visible = true; bomb_node.global_position = a.global_position - Vector3(sin(a.yaw), 0, cos(a.yaw)) * .42      # заряд уже на земле, руки набирают код
			a.use_t += dt; a.velocity.x = 0; a.velocity.z = 0
			if a.use_t >= 3.0:
				a.bomb = false; a.use_t = 0; bomb_state = "planted"; bomb_t = 40; bomb_beep = 0; bomb_pos = a.global_position - Vector3(sin(a.yaw), 0, cos(a.yaw)) * .42; a.money = mini(a.money + 300, 16000); a.score += 2
				bomb_node.global_position = bomb_pos; bomb_node.visible = true
				say("Заряд установлен", "40 секунд до взрыва", Color(1,.4,.2), 3); Sfx.ui("round", -6, .8)
		elif a.use_hold and can_defuse(a):
			if a.use_t == 0: Sfx.at("defuse", a.global_position, 0)
			a.use_t += dt; a.velocity.x = 0; a.velocity.z = 0
			if a.use_t >= (5.0 if a.kit else 10.0):
				a.use_t = 0; bomb_state = "defused"; defused_by = a; a.score += 3; a.money = mini(a.money + 300, 16000); Sfx.at("defuse", bomb_pos, 2); bomb_node.get_node("L").light_energy = 0; end_round(1, "Заряд обезврежен"); return
		else:
			if a.bomb and a.use_t > 0 and bomb_state == "carried": bomb_node.visible = false
			a.use_t = 0
	if bomb_state == "dropped":
		for a in actors:
			if a.alive and a.team == 0 and a.global_position.distance_to(bomb_pos) < 1.3:
				a.bomb = true; bomb_state = "carried"; bomb_node.visible = false; Sfx.at("pick", bomb_pos); break
	if bomb_state == "planted":
		bomb_t -= dt; bomb_beep -= dt; var l: OmniLight3D = bomb_node.get_node("L"); l.light_energy = move_toward(l.light_energy, 0, dt * 14)
		if bomb_beep <= 0: bomb_beep = clampf(bomb_t / 40.0, .1, 1.0); l.light_energy = 3; Sfx.at("beep", bomb_pos, 4)
		if bomb_t <= 0:
			bomb_state = "exploded"; bomb_node.visible = false; fx.explosion(bomb_pos + Vector3(0,.6,0), 3.4); Sfx.ui("bomb", 0)
			if player: player.shake(2.5)
			end_round(0, "Заряд взорван")
			for a in actors:
				if a.alive:
					var dd := a.global_position.distance_to(bomb_pos)
					if dd < 24: damage(null, a, 260.0 * (1 - dd / 24.0), "bomb", false, .8, bomb_pos)

func drop_bomb(a: Actor) -> void:
	a.bomb = false; bomb_state = "dropped"; var p := a.global_position
	var np := nav_near(p)
	bomb_pos = Vector3(np.x, map.top(int(np.x / 2), int(np.z / 2)) if map.cell_at(np) == "p" else 0.0, np.z); bomb_node.global_position = bomb_pos; bomb_node.visible = true
	if a.team == me.team: _say("Заряд потерян", "Подбери его", Color(1,.6,.2), 2)

func _tick_waves(dt: float) -> void:
	if wave_buy > 0:
		wave_buy -= dt * (1.0 if not Game.auto else 10.0)
		if wave_buy <= 0:
			wave += 1; wave_queue = 1 + wave * 2; say("Волна %d" % wave, "%d противников" % wave_queue, Color(1,.5,.25), 3); Sfx.ui("round", -4)
			for a in actors:
				if a.team == 0 and wave_queue > 0: _spawn_wave(a)
		return
	if alive_n(1) == 0: say("Отряд уничтожен", "Волна %d" % wave, Color(1,.3,.2), 5); finish(false); return
	if alive_n(0) == 0 and wave_queue == 0 and respawns.is_empty():
		if wave >= 10: say("Рубеж удержан!", "Все 10 волн отбиты", Color(.5,1,.6), 5); finish(true); return
		wave_buy = 14.0; say("Волна %d отбита" % wave, "Закупка. Павшие союзники вернулись", Color(.5,1,.6), 4); Sfx.ui("win", -8)
		for a in actors:
			if a.team == 1:
				a.money = mini(a.money + 1500 + wave * 250, 16000)
				if not a.alive:
					a.strip(); a.give("sokol", false); a.armor = 100; _place(a)
				a.hp = 100
				if a is Bot: a.buy_logic()

func _spawn_wave(a: Actor) -> void:
	wave_queue -= 1; a.strip(); a.give("iskra", false)
	var pool := ["iskra","sokol","osa","ritm"] if wave < 3 else (["osa","ritm","molot","bars"] if wave < 6 else ["varan","bars","grom","varan","arktika"])
	a.give(pool[randi() % pool.size()], false); a.armor = minf(wave * 15, 100); a.helmet = wave > 4
	if wave > 2 and randf() < .4: a.give(["he","flash","fire"][randi() % 3], false)
	a.team = 0; _place(a)
	if a is Bot: a.round_start(); a.skill_boost = -1.0 + wave * .12
	a.hp = minf(55 + wave * 9, 100)

# ---------- бой ----------
func noise(a: Actor, r: float) -> void: noises.append({"p": a.global_position, "r": r, "team": a.team, "t": now, "a": a})

func shot_fx(a: Actor, d: Dictionary, mz: Vector3) -> void:
	rayn = 0
	if not puppet or a != player: ev("shot", [a.i_])
	noise(a, 45.0)
	if train and a == player: train.shot()
	if a == player and a.alive: Sfx.ui(d.snd, -5, randf_range(.97, 1.03))
	else: Sfx.at(d.snd, mz, 3, randf_range(.95, 1.05))
	if a != player or not player.scoped(): fx.muzzle(mz, a == player)
	if d.cls != "sniper" and d.cls != "shotgun": eject(a)

## Гильза вылетает вправо от затвора
func eject(a: Actor) -> void:
	if a == me or a.global_position.distance_to(me.global_position) < 14: var r := a.look_dir().cross(Vector3.UP).normalized(); var o: Vector3 = (a as Player).port() if a == player else a.chest() + a.look_dir() * .35 + r * .12 + Vector3(0, .25, 0); fx.shell(o, r * randf_range(1.6, 2.6) + Vector3(0, randf_range(1.2, 2.0), 0) + a.velocity - a.look_dir() * .4, a.wdef().cls != "pistol")

func _circle(o: Vector3, dir: Vector3, c: Vector3, r: float, y0: float, y1: float) -> float:
	var dx := Vector2(dir.x, dir.z); var ox := Vector2(o.x - c.x, o.z - c.z); var A := dx.length_squared()
	if A < 1e-6: return INF
	var B := ox.dot(dx); var disc := B * B - A * (ox.length_squared() - r * r)
	if disc < 0: return INF
	var t := (-B - sqrt(disc)) / A
	if t < 0: return INF
	var y := o.y + dir.y * t - c.y
	return t if y >= y0 and y <= y1 else INF

## [расстояние, зона]
func hit_actor(a: Actor, o: Vector3, dir: Vector3) -> Array:
	var h := a.head(); var L := h - o; var tc := L.dot(dir); var best := INF; var zone := ""
	if tc > 0:
		var d2 := L.length_squared() - tc * tc
		if d2 < .16 * .16: best = tc - sqrt(.16 * .16 - d2); zone = "head"
	var k := lerpf(1.0, .72, a.crouch); var p := a.global_position
	var t := _circle(o, dir, p, .27, .85 * k, 1.5 * k)
	if t < best: best = t; zone = "body"
	t = _circle(o, dir, p, .21, .02, .85 * k)
	if t < best: best = t; zone = "leg"
	return [best, zone]

func trace(shooter: Actor, o: Vector3, dir: Vector3, rng: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(o, o + dir * rng, 1); var w := get_world_3d().direct_space_state.intersect_ray(q)
	var wd: float = o.distance_to(w.position) if not w.is_empty() else rng
	var ba: Actor = null; var bd := wd; var bz := ""
	for a in actors:
		if a == shooter or not a.alive or (shooter and not shooter.enemy_of(a)): continue
		var r := hit_actor(a, o, dir)
		if r[0] < bd: bd = r[0]; ba = a; bz = r[1]
	return {"actor": ba, "zone": bz, "dist": bd, "wall": w, "wd": wd}

func fire_ray(s: Actor, o: Vector3, dir: Vector3, d: Dictionary, id: String, mz: Vector3) -> void:
	if puppet and s == me: Net.c_fire.rpc_id(1, o, dir, id, rayn == 0); rayn += 1
	var dmg: float = d.dmg; var start := o; var gone := 0.0; var pen = d.cls in ["rifle", "sniper"] or id == "kobalt"; var wall := false
	for step in 2:
		var r := trace(s, start, dir, d.range - gone); var end: Vector3 = start + dir * r.dist
		if step == 0 and (d.pel == 1 or randi() % 3 == 0): ev("ray", [s.i_, end, r.wall.get("normal", Vector3.ZERO) if r.actor == null else Vector3.ZERO])
		if step == 0 and s != player: fx.tracer(mz, end)
		elif step == 0 and randf() < .6 and not player.scoped(): fx.tracer(mz, end)
		gone += r.dist
		if r.actor:
			if train and s == player: train.hit(r.zone == "head"); if train.head_only and r.zone != "head": return
			var k := pow(d.fall, gone / 12.7); var mult: float = {"head": 4.5, "body": 1.0, "leg": .75}[r.zone]
			if Game.cfg.blood:
				fx.puff(end, -dir, Color(.6,.04,.03)); fx.burst(end - dir * .1, Color(.62,.03,.02,.85), .42 if r.zone == "head" else .3, 7, .5, 1.3, false, -1.5); r.actor.body.wound(end + dir * .05, r.zone)
				var bw := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(end, end + (dir + Vector3(0,-.12,0)) * 3.5, 1))
				if not bw.is_empty(): fx.blood(bw.position, bw.normal, randf_range(.25,.6) * (1.6 if r.zone == "head" else 1.0))
			else: fx.puff(end, -dir, Color(.9,.85,.6))
			damage(s, r.actor, dmg * k * mult, id, r.zone == "head", d.ap, s.global_position, r.zone, wall); return
		if r.wall.is_empty(): return
		var n: Vector3 = r.wall.normal; var hp_: Vector3 = r.wall.position
		if train and s == player and r.wall.collider.has_meta("hit"): r.wall.collider.get_meta("hit").call(); return
		var c := map.cell_at(hp_ - n * .1)
		fx.impact(hp_, n, Color(.55,.38,.22) if c in ["o","O","s","P"] else Color(.78,.7,.58))
		if randf() < .3: Sfx.at("ric%d" % (randi() % 2), hp_, -10, randf_range(.9,1.2))
		if not pen or step == 1 or not c in GameMap.SOFT: return
		# сквозь дерево: ищем выход с другой стороны
		var far := hp_ + dir * 2.6; var ex := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(far, hp_, 1))
		if ex.is_empty() or ex.position.distance_to(hp_) > 2.5 or ex.position.distance_to(hp_) < .02: return
		start = ex.position + dir * .02; gone += ex.position.distance_to(hp_); dmg *= .5; wall = true

func strike(s: Actor) -> void:
	if puppet and s == me: Net.c_melee.rpc_id(1, s.yaw, s.pitch); Sfx.ui("knife", -6)
	else: melee(s)

func toss(a: Actor, id: String, p: Vector3, v: Vector3) -> void:
	if puppet and a == me: Net.c_throw.rpc_id(1, id, p, v)
	else: throw(a, id, p, v)

func melee(s: Actor) -> void:
	Sfx.at("knife", s.eye(), -4); var best: Actor = null; var bd := 2.1
	for a in actors:
		if a == s or not a.alive or not s.enemy_of(a): continue
		var v := a.chest() - s.eye(); var l := v.length()
		if l < bd and s.look_dir().dot(v / l) > .72 and los(s.eye(), a.chest()): bd = l; best = a
	if best:
		var back := best.look_dir().dot((best.global_position - s.global_position).normalized()) > .55
		fx.puff(best.chest(), (s.eye() - best.chest()).normalized(), Color(.6,.04,.03) if Game.cfg.blood else Color(.9,.85,.6)); damage(s, best, 180.0 if back else 40.0, "knife", false, .85, s.global_position)

func damage(s, a: Actor, amt: float, id: String, hs: bool, ap: float, from: Vector3, zone := "body", wall := false) -> void:
	if puppet or not a.alive or a.guard > 0 or (over and id != "bomb"): return
	if s and s is Bot and a.is_human: amt *= [.55, .8, 1.0, 1.1][diff]
	if a.armor > 0 and zone != "leg" and (not hs or a.helmet) and id != "fall" and id != "fire":
		var red := amt * ap; a.armor = maxf(0, a.armor - (amt - red) * .5); amt = red
	amt = minf(amt, 500); a.hp -= amt; a.flinch = 1.0; a.hit_from = from; a.hit_hs = hs; a.body.hit_anim(hs)
	if s and s != a: a.hurt_by[s] = a.hurt_by.get(s, 0) + amt
	a.on_hurt(from, amt, s)
	if Net.on and a.peer > 1: Net.s_ev.rpc_id(a.peer, "hurt", [from, amt])
	if Net.on and s and s != a and s.peer > 1: Net.s_ev.rpc_id(s.peer, "hit", [hs, a.hp <= 0])
	if s == player and player and s != a: hud.hitmarker(hs, a.hp <= 0); Sfx.ui("head" if hs else "hit", -7)
	elif hs: Sfx.at("head", a.head(), -4)
	if a.hp <= 0: _kill(s, a, id, hs, wall)

func _kill(s, a: Actor, id: String, hs: bool, wall := false) -> void:
	ev("kill", [s.i_ if s else -1, a.i_, id, hs, wall])
	feed.append({"k": s.nick if s and s != a else "", "ks": s.side if s else 0, "v": a.nick, "vs": a.side, "id": id, "hs": hs, "wall": wall, "t": now, "me": s == me or a == me})
	if feed.size() > 5: feed.pop_front()
	if Game.cfg.blood and id != "fall" and a.global_position.y > -5: fx.pool(a.global_position)
	var had_bomb := a.bomb
	a.die(s)
	if had_bomb: drop_bomb(a)
	for h in a.hurt_by:
		if h != s and a.hurt_by[h] > 40: h.assists += 1
	if s and s != a:
		s.kills += 1; s.score += 1 + int(hs)
		if mode in ["bomb", "waves"]: s.money = mini(s.money + Weapons.D[id].get("reward", 300) if Weapons.D.has(id) else s.money, 16000)
		if s == player:
			Sfx.ui("kill", -6)
			if mode != "range": Game.stats.kills += 1; Game.stats.hs += int(hs)
	if a == player and mode != "range": Game.stats.deaths += 1
	if over: return
	match mode:
		"tdm":
			if s and s != a: scores[s.team] += 1
			respawns[a] = 3.0
			if s and scores[s.team] >= limit: finish(s.team == me.team)
		"ffa":
			respawns[a] = 2.5
			if s and s.kills >= limit: say("Победил: " + s.nick, "", Color(1,.8,.3), 6); finish(s == me, s)
		"race":
			respawns[a] = 2.5
			if s and s != a and (id == Weapons.RACE[s.race_i]):
				s.race_i += 1
				if s.race_i >= Weapons.RACE.size(): s.race_i -= 1; say("Победил: " + s.nick, "", Color(1,.8,.3), 6); finish(s == me, s); return
				if s.alive:
					Net.send_inv.call_deferred(s)
					var nid: String = Weapons.RACE[s.race_i]; s.strip(); s.armor = 100; s.helmet = true
					if nid != "knife": s.give(nid, false)
					s.best()
				if s == me and not Game.auto: Sfx.ui("pick", -4)
		"range":
			if a != me: respawns[a] = 2.0
			else: respawns[a] = 1.0
		"waves":
			if a.team == 0 and wave_queue > 0: get_tree().create_timer(2.0, false).timeout.connect(func(): if not over and wave_queue > 0 and not a.alive: _spawn_wave(a))

func los(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

func smoked(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		var d := b - a; var t := clampf((s.p - a).dot(d) / maxf(d.length_squared(), .001), 0, 1)
		if (a + d * t).distance_to(s.p) < s.r * .85: return true
	return false

# ---------- гранаты ----------
func throw(a: Actor, id: String, p: Vector3, v: Vector3) -> void:
	ev("throw", [a.i_, id, p, v]); a.body.rig.toss = 1.0
	var n := Weapons.make_model(id); add_child(n); n.global_position = p; Sfx.at("pin", p, -4)
	nades.append({"id": id, "node": n, "p": p, "v": v, "t": now, "by": a, "still": false})

static func nade_step(space: PhysicsDirectSpaceState3D, p: Vector3, v: Vector3, dt: float) -> Array:
	v.y -= 14.0 * dt; var to := p + v * dt; var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, to + v.normalized() * .06, 1))
	if hit.is_empty(): return [to, v, null]
	var n: Vector3 = hit.normal; v = v.bounce(n) * .45
	return [hit.position + n * .07, v, n]

func _nades(dt: float) -> void:
	var keep := []
	for g in nades:
		var r := nade_step(get_world_3d().direct_space_state, g.p, g.v, dt); g.p = r[0]; g.v = r[1]
		if r[2] != null and g.v.length() > 1: Sfx.at("bounce", g.p, -8)
		g.node.global_position = g.p; g.node.rotation += Vector3(9,5,0) * dt * minf(1, g.v.length() * .2)
		var age: float = now - g.t; var boom := false
		match g.id:
			"he": boom = age > 1.7
			"flash": boom = age > 1.5
			"smoke": boom = (age > 1.2 and g.v.length() < 1.2) or age > 3.5
			"fire": boom = (r[2] != null and r[2].y > .7) or age > 2.2
		if boom: _boom(g); g.node.queue_free()
		else: keep.append(g)
	nades = keep

func _boom(g: Dictionary) -> void:
	var p: Vector3 = g.p; var by: Actor = g.by if is_instance_valid(g.by) else null
	match g.id:
		"he":
			fx.explosion(p + Vector3(0,.3,0)); Sfx.at("explode", p, 6)
			if player: player.shake(clampf(1.6 - player.global_position.distance_to(p) / 14.0, 0, 1.4))
			for a in actors:
				var dd := a.chest().distance_to(p)
				if a.alive and dd < 8.5 and (by == null or by.enemy_of(a) or a == by) and los(p + Vector3(0,.4,0), a.chest()): damage(by, a, 98.0 * exp(-dd * dd / 18.0), "he", false, .6, p)
		"flash":
			fx.burst(p, Color(1,1,1,1), 3.0, 6, .25, 2, true); fx.flash.global_position = p; fx.flash.light_energy = 14; Sfx.at("flash", p, 5)
			for a in actors:
				if not a.alive: continue
				var v := p - a.eye(); var dd := v.length()
				if dd > 32 or not los(a.eye(), p + Vector3(0,.25,0)): continue
				var dot := a.look_dir().dot(v / maxf(dd, .01)); var k := (1.0 if dot > .55 else (.45 if dot > 0 else .14)) * clampf(1.25 - dd / 32.0, 0, 1)
				a.blind = maxf(a.blind, 3.4 * k)
				if a == player and k > .3: Sfx.ui("flash", -8)
		"smoke": smokes.append({"p": p + Vector3(0,1.3,0), "r": 3.5, "until": now + 15.0}); fx.smoke(p, 3.5, 16.0); Sfx.at("smoke", p, 2)
		"fire": fires.append({"p": p, "r": 3.1, "until": now + 6.5, "by": by, "acc": 0.0}); fx.fire(p + Vector3(0,.15,0), 3.1, 6.5); Sfx.at("fire", p, 4); Sfx.at("explode", p, -8, 1.5)

func _fires(dt: float) -> void:
	for f in fires:
		f.acc += dt
		if f.acc < .2: continue
		f.acc = 0.0
		for a in actors:
			if a.alive and (f.by == null or f.by.enemy_of(a) or a == f.by) and Vector2(a.global_position.x - f.p.x, a.global_position.z - f.p.z).length() < f.r and absf(a.global_position.y - f.p.y) < 1.5: damage(f.by if f.by != a else null, a, 8.0, "fire", false, 1, f.p)
		if smoked(f.p + Vector3(0,.5,0), f.p + Vector3(0,.6,0)): f.until = 0
	fires = fires.filter(func(f): return f.until > now)

# ---------- снимки и события: сеть и повторы ----------
func ev(n: String, a: Array) -> void:
	if replay: return
	if rec: rec.ev(n, a)
	if Net.on and Net.host and live_: Net.s_ev.rpc(n, a)

func snap_fast() -> Array:
	var o := []
	for a in actors: o.append([a.global_position, snappedf(a.yaw, .001), snappedf(a.pitch, .001), snappedf(a.crouch, .01), a.velocity, ceili(a.hp), a.alive, a.wid(), snappedf(a.use_t if a.use_t > 0 else -a.body.rel, .01), a.guard > 0])
	return o

func snap_slow() -> Array:
	var o := []
	for a in actors: o.append([a.money, a.kills, a.deaths, a.assists, a.armor, a.helmet, a.bomb, a.race_i, a.team, respawns.get(a, -1.0)])
	return [o, phase, phase_t, time_left, scores, round_n, bomb_state, bomb_pos, bomb_t, wave, wave_queue, wave_buy, limit]

func apply_fast(f: Array) -> void:
	for i in mini(f.size(), actors.size()):
		var a := actors[i]; var q: Array = f[i]
		if a == me and not replay:
			a.hp = q[5] if a.alive else 0; a.use_t = maxf(0, q[8]); continue
		if a.alive != q[6] and not replay:       # событие потерялось: выравниваем
			if q[6]: a.spawn(q[0], q[1])
			else: a.die(null)
		if a is Puppet:
			a.put(q[0], q[1], q[2], q[3], q[4]); a.hp = q[5]; a.use_t = maxf(0, q[8]); a.body.rel = maxf(0, -q[8]); a.guard = .2 if q[9] else 0.0
			if a.alive: a.set_wid(q[7])

func apply_slow(f: Array) -> void:
	for i in mini(f[0].size(), actors.size()):
		var a := actors[i]; var q: Array = f[0][i]; a.money = q[0]; a.kills = q[1]; a.deaths = q[2]; a.assists = q[3]; a.armor = q[4]; a.helmet = q[5]; a.bomb = q[6]; a.race_i = q[7]; a.frozen = f[1] == "freeze"
		if q[9] >= 0: respawns[a] = q[9]
		else: respawns.erase(a)
	phase = f[1]; phase_t = f[2]; time_left = f[3]; scores = f[4]; round_n = f[5]
	if bomb_state != f[6] and f[6] == "exploded": fx.explosion(f[7] + Vector3(0,.6,0), 3.4); Sfx.ui("bomb"); if player: player.shake(2.5)
	bomb_state = f[6]; bomb_pos = f[7]; bomb_t = f[8]; bomb_node.visible = bomb_state in ["dropped", "planted", "defused"]; bomb_node.global_position = bomb_pos; wave = f[9]; wave_queue = f[10]; wave_buy = f[11]; limit = f[12]

func apply_ev(n: String, a: Array) -> void:
	if rec: rec.ev(n, a)
	match n:
		"say": _say(a[0], a[1], a[2], a[3])
		"spawn": actors[a[0]].visible = true; actors[a[0]].spawn(a[1], a[2])
		"round":
			nades.map(func(g): g.node.queue_free()); nades.clear(); smokes.clear(); fires.clear(); fx.clear(); hud.on_round(); Sfx.ui("round", -8)
		"swap": _swap()
		"finish":
			if a[1] >= 0: finish(actors[a[1]] == me)
			else: finish(a[0] == me.team)
		"hurt": me.on_hurt(a[0], a[1], null)
		"hit": hud.hitmarker(a[0], a[1]); Sfx.ui("head" if a[0] else "hit", -7); if a[1]: Sfx.ui("kill", -6)
		"shot":
			var s := actors[a[0]]
			if s != me or replay: noise(s, 45.0); Sfx.at(s.wdef().get("snd", "shot_rifle"), s.muzzle_pos(), 3); fx.muzzle(s.muzzle_pos(), false); s.body.rig.kick = 1.0; eject(s)
		"ray":
			var s := actors[a[0]]
			if s != me or replay:
				fx.tracer(s.muzzle_pos(), a[1])
				if a[2] != Vector3.ZERO: fx.impact(a[1], a[2])
				elif Game.cfg.blood: fx.puff(a[1], Vector3.UP, Color(.6,.04,.03))
		"throw":
			var g := actors[a[0]]; g.body.rig.toss = 1.0; var nd := Weapons.make_model(a[1]); add_child(nd); nd.global_position = a[2]; Sfx.at("pin", a[2], -4); nades.append({"id": a[1], "node": nd, "p": a[2], "v": a[3], "t": now, "by": g, "still": false})
		"kill":
			var s: Actor = actors[a[0]] if a[0] >= 0 else null; var v := actors[a[1]]
			feed.append({"k": s.nick if s and s != v else "", "ks": s.side if s else 0, "v": v.nick, "vs": v.side, "id": a[2], "hs": a[3], "wall": a[4], "t": now, "me": s == me or v == me})
			if feed.size() > 5: feed.pop_front()
			if Game.cfg.blood and a[2] != "fall": v.body.wound(v.head() if a[3] else v.chest() - v.look_dir() * -.18, "head" if a[3] else "body"); fx.pool(v.global_position)
			if a[3]: Sfx.at("head", v.head(), -4)
			v.hit_hs = a[3]
			if v.alive: v.die(s)
			if s == me and not replay: Game.stats.kills += 1; Game.stats.hs += int(a[3])
			if v == me and not replay: Game.stats.deaths += 1

## Игрок вышел: его место занимает бот
func peer_left(id: int) -> void:
	for i in actors.size():
		var o := actors[i]
		if o.peer != id: continue
		var b := Bot.new(); b.match_ = self; b.nick = o.nick
		for k in ["team","side","idx","i_","money","kills","deaths","assists","race_i","bomb"]: b.set(k, o.get(k))
		add_child(b); actors[i] = b; b.base_setup(); b.setup(); b.slots = o.slots; b.nades = o.nades; b.armor = o.armor; b.helmet = o.helmet
		if o.alive: b.spawn(o.global_position, o.yaw); b.round_start(); b.frozen = phase == "freeze" and mode == "bomb"
		else: b.alive = false; b.body.die(); b.cs.disabled = true; b.visible = false; if respawns.has(o): respawns[b] = respawns[o]
		respawns.erase(o); if plan.def.has(o): plan.def[b] = plan.def[o]
		o.queue_free(); _say(o.nick + " вышел", "Его заменил бот", Color(.8,.85,.9), 3)
