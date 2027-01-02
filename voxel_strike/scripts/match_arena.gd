class_name MatchArena extends Arena
## Матч «Перехват» 5×5 на «Волнорезе»: связывает правила, персонажей, ботов и интерфейс.
signal rematch_requested
const NICKS: Array[String] = ["Бриз", "Киль", "Румб", "Шкот", "Трап", "Гафель", "Леер", "Буй", "Склянка", "Бак"]
const SCREEN_TIME := 5.0
const SCREEN_IN := 0.35
const SCREEN_OUT := 0.6
const SCREEN_HALF := Vector2(2.0, 2.7)        ## полуширина и высота
const PHASE_LABEL: Array[String] = ["Подготовка", "Активная фаза", "Передача", "Итог раунда", "Матч окончен"]
var mode := MatchRules.Mode.SHORT
var rules := MatchRules.new()
var _respawn: Dictionary = {}      ## стычка: боец -> секунд до возвращения
var _shield: Dictionary = {}       ## защита после возвращения
var loadouts: Dictionary = {}
var stats: Dictionary = {}
var book: Dictionary = {}          ## боец -> MatchStats
var _hurt: Dictionary = {}         ## жертва -> {кто: урон} в этом раунде
var _deaths: Array[Dictionary] = []
var _duel: Dictionary = {}         ## жертва -> {кто: [урон, попаданий]} в этом раунде
var _first := false
var _hero: Fighter                 ## кто запустил или прервал передачу
var _saved := false
var _clock := 0.0                  ## секунд с начала матча
var bots: Dictionary = {}
var spectator_only := false        ## проверка: два состава ботов
var difficulty := 1
var match_seed := 1
var carrier: Fighter
var module_pos := Vector3.ZERO
var module_term := ""
var plan := "A"
var use_t: Dictionary = {}
var screens: Array[Dictionary] = []
var _contacts: Array[Dictionary] = [{}, {}]
var _module := Node3D.new()
var _beacon := Node3D.new()
var _beep := 0.0
var _rng := RandomNumberGenerator.new()
var _buy: BuyMenu
var _menu: PauseMenu
var _board: ScoreBoard
var _minimap: Minimap
var _holder := -1

func _ready() -> void:
	_rng.seed = match_seed
	rules.setup(mode)
	_saved = mode == MatchRules.Mode.SKIRMISH      # стычка в профиль не идёт: там нет раундов
	map = null
	var m: Node3D = (load("res://scenes/maps/breakwater.scn") as PackedScene).instantiate()
	add_child(m)
	Stage.light(self)
	Stage.water(self, Vector3(32, -1.5, -100), Vector2(360, 206))
	super()
	Sfx.ambient(true)
	_make_module()
	_make_beacon()
	_make_pads()
	for i in 10:
		var team := i / 5
		var is_player := i == 0 and not spectator_only
		var nick := Settings.nick if is_player else tr(NICKS[i]) + tr(" [бот]")
		var f := add_fighter(team, nick, not is_player, 100 + i * 31 + match_seed)
		f.is_bot = not is_player
		loadouts[f] = Loadout.new()
		if mode != MatchRules.Mode.SHORT: loadouts[f].cap = MatchRules.LONG_MONEY
		book[f] = MatchStats.new()
		stats[f] = book[f].d
		f.fired.connect(func(_s: Dictionary, h: Dictionary) -> void: book[f].shot(f.weapon().data.id, h.kind == "fighter"))
		if not is_player:
			var b := Bot.new()
			add_child(b)
			b.setup(self, f, i, difficulty)
			bots[f] = b
	if spectator_only: player = fighters[0]
	else: set_player(fighters[0])
	refresh_allies()
	rules.phase_changed.connect(_on_phase)
	rules.round_ended.connect(_on_round_end)
	rules.match_ended.connect(_on_match_end)
	if not spectator_only: _build_ui()
	_begin_round()

# ---------- интерфейс ----------
func _build_ui() -> void:
	var root := ui_root()
	_minimap = Minimap.new()
	_minimap.arena = self
	root.add_child(_minimap)
	root.move_child(_minimap, 0)
	var tags := TeamTags.new()
	tags.arena = self
	root.add_child(Ui.full(tags))
	root.move_child(tags, 0)
	var s := Ui.safe(root)
	var h := Ui.hbox(6)
	root.add_child(h)
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -s.z
	h.offset_left = -s.z
	h.offset_top = s.y
	h.add_child(Ui.button("Купить", open_buy, false, 17, 44))
	h.get_child(0).name = "Buy"
	h.add_child(Ui.button("Меню", open_menu, false, 17, 44))
	var score := Control.new()           # удержание счёта — таблица
	root.add_child(score)
	score.set_anchors_preset(Control.PRESET_CENTER_TOP)
	score.offset_left = -170
	score.offset_right = 170
	score.offset_bottom = 66
	_board = ScoreBoard.new()
	_board.arena = self
	_board.visible = false
	root.add_child(_board)
	score.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton: _board.visible = e.pressed)
	controls.spectate_tap.connect(func() -> void: if not player.alive: _next_spectate())
	rig.screen_pressed.connect(func() -> void: place_screen(player))

func open_buy() -> void:
	if _buy or not can_shop(): return
	rig.set_active(false)
	_buy = BuyMenu.new()
	_buy.arena = self
	ui_root().add_child(_buy)
	_buy.closed.connect(func() -> void:
		_buy = null
		if _menu == null: rig.set_active(true))

func open_menu() -> void:
	if _menu or rules.phase == MatchRules.Phase.OVER: return
	rig.set_active(false)
	_menu = PauseMenu.new()
	ui_root().add_child(_menu)
	_menu.closed.connect(func() -> void:
		_menu = null
		if _buy == null: rig.set_active(true))
	_menu.exit.connect(func() -> void: exit_requested.emit())

# ---------- раунд ----------
func skirmish() -> bool: return mode == MatchRules.Mode.SKIRMISH
func can_shop() -> bool: return rules.phase == MatchRules.Phase.BUY or skirmish() and player.alive and rules.phase == MatchRules.Phase.ACTIVE
func role_side(team: int) -> int: return team if skirmish() else 0 if team == rules.attackers else 1

func _begin_round() -> void:
	plan = "A" if _rng.randf() < 0.5 else "B"
	module_term = ""
	use_t.clear()
	for f in fighters: book[f].begin_round()
	_hurt.clear()
	_duel.clear()
	hud.win = {}
	hud.killer = {}
	_deaths.clear()
	_first = false
	_hero = null
	_contacts = [{}, {}]
	_holder = -1
	for s in screens: (s.node as Node).queue_free()
	screens.clear()
	rig.release_all()
	nades.clear()
	for f in fighters:
		var l: Loadout = loadouts[f]
		if f.alive: l.armor = mini(l.armor, f.armor)
		if skirmish(): l.reset(MatchRules.LONG_MONEY)
		elif rules.final_round: l.reset(MatchRules.FINAL_MONEY)
		elif rules.is_reset_round(): l.reset(MatchRules.START_MONEY)
		elif not f.alive: l.lose_items()
		l.begin_round()
		var side := role_side(f.team)
		var base: Array = Breakwater.FINAL_SPAWNS[side] if rules.final_round else Breakwater.SPAWNS[side]
		var i := fighters.find(f) % 5
		f.spawn((base[0] as Vector3) + Vector3((i % 2) * 1.6 - 0.8, 0, (i - 2) * 1.7), base[1])
		f.frozen = true
		equip(f)
		if bots.has(f):
			(bots[f] as Bot).begin_round()
			(bots[f] as Bot).buy(l)
			equip(f)
	carrier = null
	if not rules.final_round and not skirmish():
		var att := fighters.filter(func(f: Fighter) -> bool: return f.team == rules.attackers)
		carrier = att[_rng.randi() % att.size()]
	_beacon.visible = rules.final_round
	if player and not spectator_only:
		rig.spectate = null
		controls.queue_redraw()
		var att_side := player.team == rules.attackers
		if skirmish(): hud.show_banner("СТЫЧКА", "Пять минут, возвращение через три секунды, до 50 убийств", 4.0)
		else: hud.show_banner(tr("Раунд %d") % rules.round_no if not rules.final_round else "РЕШАЮЩИЙ РАУНД", "Удержи маяк 8 секунд" if rules.final_round else ("Запусти передачу у терминала А или Б" if att_side else "Не дай запустить передачу"), 4.0)
		if _menu == null: open_buy()

func equip(f: Fighter) -> void:
	var l: Loadout = loadouts[f]
	f.weapons[0] = null
	f.give(l.pistol)
	if l.primary != "": f.give(l.primary)
	f.armor = l.armor

func try_buy(item: String) -> bool:
	var l: Loadout = loadouts[player]
	if not can_shop() or not l.buy(item): return false
	if skirmish(): l.money = MatchRules.LONG_MONEY           # в стычке всё бесплатно
	if item in Gear.NADES: nade_i = nade_kinds(player).find(item)
	else: equip(player)
	return true

func refund() -> bool:
	if not can_shop() or not loadouts[player].refund(): return false
	equip(player)
	return true

func _on_phase(p: int) -> void:
	match p:
		MatchRules.Phase.BUY: _begin_round()
		MatchRules.Phase.ACTIVE:
			for f in fighters: f.frozen = false
			if _buy: _buy.close()
			if not spectator_only: Sfx.play("beep", -6.0 + Settings.db("vol_start"))
		MatchRules.Phase.UPLINK:
			_beep = 0.0
			if not spectator_only:
				hud.show_banner("Передача запущена", "Терминал А" if module_term == "A" else "Терминал Б", 2.4)
				Sfx.play("planted", -4.0 + Settings.db("vol_uplink"))

func _on_round_end(team: int, reason: String) -> void:
	_tally_round(team, reason)
	use_t.clear()
	for f in fighters: loadouts[f].earn(rules.award(f.team))
	if spectator_only: return
	hud.banner_t = 0.0
	if team < 0: hud.show_banner("Ничья", reason, 4.2)
	Sfx.play("win" if team == player.team else "lose", -6.0 + Settings.db("vol_end"))

func _on_match_end(team: int) -> void:
	for f in fighters:
		f.frozen = true
		f.clear_input()
	if spectator_only: return
	if _buy: _buy.close()
	if _menu: _menu.close()
	rig.set_active(false)
	hud.visible = false
	_minimap.visible = false
	crosshair.process_mode = Node.PROCESS_MODE_DISABLED
	crosshair.visible = false
	_report(2 if team < 0 else (1 if team == player.team else 0))
	var r := ResultsPanel.new()
	r.arena = self
	ui_root().add_child(r)
	r.again.connect(func() -> void: rematch_requested.emit())
	r.leave.connect(func() -> void: exit_requested.emit())

func alive_counts() -> Array[int]:
	var n: Array[int] = [0, 0]
	for f in fighters: if f.alive: n[f.team] += 1
	return n

func _on_died(info: Dictionary) -> void:
	super(info)
	var v: Fighter = info.victim
	var helper := _count_death(v, info)
	if info.from: hud.add_feed(info.from.display_name, info.from.team, info.weapon, v.display_name, v.team, info.zone == "head", helper.display_name if helper else "")
	if v == player and info.from and info.from != v and not spectator_only:
		hud.killer = {"f": info.from, "w": info.weapon, "hp": (info.from as Fighter).health, "given": _duel.get(info.from, {}).get(v, [0, 0]), "taken": _duel.get(v, {}).get(info.from, [0, 0]), "head": info.zone == "head", "t": 6.0}
	if v == carrier: _drop_module()
	use_t.erase(v)
	if skirmish() and rules.phase == MatchRules.Phase.ACTIVE:
		if info.from and info.from.team != v.team: rules.score[info.from.team] += 1
		_respawn[v] = 3.0
	if v == player and _buy: _buy.close()
	if v == player or v == rig.spectate: _next_spectate()

func _on_damaged(info: Dictionary) -> void:
	super(info)
	if info.from == null or info.from == info.victim: return
	book[info.from].dealt(info.weapon, info.real)
	var h: Dictionary = _hurt.get_or_add(info.victim, {})
	h[info.from] = h.get(info.from, 0) + info.real
	var q: Array = (_duel.get_or_add(info.victim, {}) as Dictionary).get_or_add(info.from, [0, 0])
	q[0] += info.real
	q[1] += 1

## Возвращает помощника с наибольшим уроном.
func _count_death(v: Fighter, info: Dictionary) -> Fighter:
	stats[v].deaths += 1
	book[v].r_dead = true
	var who: Fighter = info.from
	var helper: Fighter
	for f: Fighter in _hurt.get(v, {}):
		if f != who and _hurt[v][f] >= MatchStats.ASSIST_DAMAGE:
			stats[f].assists += 1
			book[f].r_good = true
			if helper == null or _hurt[v][f] > _hurt[v][helper]: helper = f
	var now := int(_clock * 1000.0)
	if who and who != v:
		book[who].killed(info.weapon, info.zone == "head")
		if not _first: stats[who].first += 1
		_first = true
		for x in _deaths:          # размен: выбитый только что успел кого-то убить
			if x.by == v and now - x.t <= MatchStats.TRADE_TIME * 1000.0: book[x.who].r_good = true
	_deaths.append({"who": v, "by": who, "t": now})
	return helper

## Лучший боец раунда: запустивший или прервавший передачу, иначе больше всех убийств и урона у победителей.
func _tally_round(team: int, reason: String) -> void:
	for f in fighters: book[f].end_round()
	if team < 0: return
	var best: Fighter = _hero if _hero and _hero.team == team and reason in ["Передача завершена", "Передача прервана"] else null
	if best == null:
		for f in fighters:
			if f.team == team and (best == null or book[f].r_kills * 1000 + book[f].r_damage > book[best].r_kills * 1000 + book[best].r_damage): best = f
	stats[best].mvp += 1
	var n: int = book[best].r_kills
	hud.win = {"team": team, "reason": reason, "mvp": best, "why": ("Запуск передачи" if reason == "Передача завершена" else "Отключение передачи") if best == _hero else "Больше всех убийств", "fact": tr("%s: убийств за раунд %d, урон %d") % [best.display_name, n, book[best].r_damage], "t": 4.6}
	if not spectator_only: _report(3)

## Итог для профиля. won: 0 поражение, 1 победа, 2 ничья, 3 матч прерван.
func _report(won: int) -> void:
	if spectator_only or _saved: return
	var t := Time.get_datetime_dict_from_system()
	var m: Dictionary = stats[player].duplicate()
	m.merge({"date": "%02d.%02d" % [t.day, t.month], "won": won, "score": "%d:%d" % [rules.score[player.team], rules.score[1 - player.team]], "guns": book[player].guns.duplicate(true), "map": "Волнорез", "full": true}, true)
	m.time = roundi(_clock)
	if won == 3: Settings.hold_match(m)       # черновик: если игру закроют, матч не пропадёт
	else:
		_saved = true
		Settings.add_match(m)

## Выход посреди матча: сыгранное засчитывается, исход — «Прерван».
func _exit_tree() -> void:
	if spectator_only or _saved or player == null: return
	if stats[player].rounds + stats[player].kills + stats[player].deaths == 0: return
	_report(3)
	Settings.flush_match()
	_saved = true

# ---------- стычка ----------
func _spawn_points() -> Array: return [Breakwater.SPAWNS[0][0], Breakwater.SPAWNS[1][0]] + Breakwater.HOLD_A + Breakwater.HOLD_B + Breakwater.HOLD_MID

## Возвращает туда, где рядом нет соперника: случайно из четырёх самых дальних точек.
func _return(f: Fighter) -> void:
	var pts := _spawn_points().filter(func(p: Vector3) -> bool: return not fighters.any(func(o: Fighter) -> bool: return o.alive and o.global_position.distance_to(p) < 1.5))
	var far := func(p: Vector3) -> float:
		var d := 1e9
		for o in fighters: if o.alive and o.team != f.team: d = minf(d, o.global_position.distance_to(p))
		return d
	pts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return far.call(a) > far.call(b))
	var p: Vector3 = pts[_rng.randi() % mini(4, pts.size())]
	var v := Vector3(32, 0, 24) - p
	f.spawn(p + Vector3.UP * 0.05, atan2(-v.x, -v.z))
	for d: Dictionary in [_hurt, _duel]: d.erase(f)
	book[f].begin_round()
	var l: Loadout = loadouts[f]
	if bots.has(f):
		l.reset(MatchRules.LONG_MONEY)
		(bots[f] as Bot).begin_round()
		(bots[f] as Bot).buy(l)
	else:
		l.armor = 100
		l.nades.assign(["frag", "flash"])
		rig.spectate = null
		rig.release_all()
		controls.queue_redraw()
	equip(f)
	f.invulnerable = true
	_shield[f] = 1.5

func _step_skirmish(dt: float) -> void:
	for f: Fighter in _shield.keys():
		_shield[f] -= dt
		if _shield[f] <= 0.0:
			_shield.erase(f)
			f.invulnerable = false
	for f: Fighter in _respawn.keys():
		_respawn[f] -= dt
		if _respawn[f] <= 0.0:
			_respawn.erase(f)
			_return(f)

# ---------- метательное ----------
func nade_list(f: Fighter) -> Array[String]: return loadouts[f].nades if loadouts.has(f) else ([] as Array[String])
func spend_nade(f: Fighter, kind: String) -> void: loadouts[f].nades.erase(kind)

func _on_flashed(f: Fighter, t: float) -> void:
	super(f, t)
	if bots.has(f): (bots[f] as Bot).blind_until = (bots[f] as Bot)._t + t * 0.85

## Бот бросает туда, где соперника видел он или союзник, если долетает и рядом нет своих.
func _bot_nade(b: Bot) -> void:
	var f := b.f
	var c: Dictionary = _contacts[f.team]
	if loadouts[f].nades.is_empty() or b._t < b.nade_t or b.target_visible or b.using or c.is_empty() or b._t - c.t > 3.0: return
	var d: float = f.global_position.distance_to(c.pos)
	if d < 7.0 or d > 24.0: return
	b.nade_t = b._t + b.rng.randf_range(2.0, 5.0)
	var kind: String = loadouts[f].nades[0]
	if fighters.any(func(o: Fighter) -> bool: return o.alive and o.team == f.team and o.global_position.distance_to(c.pos) < 4.0): return
	var aim := nades.solve(f, c.pos, kind)
	if aim.is_empty(): return
	f.cmd_yaw = (aim[0] as Vector2).x
	throw_nade(f, kind, aim[0])

func _next_spectate() -> void:
	if spectator_only: return
	var al := fighters.filter(func(f: Fighter) -> bool: return f.alive and f.team == player.team)
	if al.is_empty(): al = fighters.filter(func(f: Fighter) -> bool: return f.alive)
	rig.spectate = al[(al.find(rig.spectate) + 1) % al.size()] if not al.is_empty() else null

# ---------- модуль и терминалы ----------
func _drop_module() -> void:
	module_pos = carrier.global_position
	carrier = null

func in_terminal(f: Fighter, name_filter := "") -> String:
	for k: String in Breakwater.TERMINALS:
		if name_filter != "" and k != name_filter: continue
		var v: Vector3 = f.global_position - Breakwater.TERMINALS[k]
		if Vector2(v.x, v.z).length() < Breakwater.ZONE_R and absf(v.y) < 1.5: return k
	return ""

func can_use(f: Fighter) -> String:
	if not f.alive or f.frozen: return ""
	if rules.phase == MatchRules.Phase.ACTIVE and f == carrier and in_terminal(f) != "": return "plant"
	if rules.phase == MatchRules.Phase.UPLINK and f.team == rules.defenders() and in_terminal(f, module_term) != "": return "defuse"
	return ""

func _interact(dt: float) -> void:
	for f in fighters:
		var on: bool = (bots[f] as Bot).want_use if bots.has(f) else rig.use_held
		var what := can_use(f) if on else ""
		if bots.has(f): (bots[f] as Bot).using = what != ""
		if models.has(f): (models[f] as CharacterModel).action_t = move_toward((models[f] as CharacterModel).action_t, 1.0 if what != "" else 0.0, dt * 6.0)
		if what == "":
			use_t.erase(f)
			continue
		var u: Dictionary = use_t.get(f, {"what": what, "t": 0.0})
		if u.what != what: u = {"what": what, "t": 0.0}
		u.t += dt
		use_t[f] = u
		if what == "plant" and u.t >= MatchRules.PLANT_TIME:
			module_term = in_terminal(f)
			if rules.activate_uplink():
				carrier = null
				stats[f].plants += 1
				_hero = f
			use_t.clear()
			return
		if what == "defuse" and u.t >= MatchRules.DEFUSE_TIME:
			_hero = f
			stats[f].defuses += 1
			rules.disable_uplink()
			use_t.clear()
			return

func _physics_process(dt: float) -> void:
	if rules.phase == MatchRules.Phase.OVER: return
	_clock += dt
	if skirmish() and rules.phase == MatchRules.Phase.ACTIVE: _step_skirmish(dt)
	_interact(dt)
	if rules.phase == MatchRules.Phase.ACTIVE and carrier == null and not rules.final_round:
		for f in fighters:
			if f.alive and f.team == rules.attackers and f.global_position.distance_to(module_pos) < 1.1:
				carrier = f
				if f == player: Sfx.play("ui_ok", -4.0)
				break
	if rules.final_round and rules.phase == MatchRules.Phase.ACTIVE:
		var inside := [false, false]
		for f in fighters:
			if f.alive and Vector2(f.global_position.x - Breakwater.BEACON.x, f.global_position.z - Breakwater.BEACON.z).length() < Breakwater.BEACON_R: inside[f.team] = true
		_holder = -1 if inside[0] == inside[1] else (0 if inside[0] else 1)
	var was := rules.timer
	rules.step(dt, alive_counts(), _holder)
	if not spectator_only and rules.phase == MatchRules.Phase.ACTIVE and was > 10.0 and rules.timer <= 10.0: Sfx.play("beep", -4.0 + Settings.db("vol_ten"), 0.8)
	for s in screens.duplicate():
		s.t += dt
		(s.mat as ShaderMaterial).set_shader_parameter("t", s.t)
		if s.t > SCREEN_IN + SCREEN_TIME + SCREEN_OUT:
			(s.node as Node).queue_free()
			screens.erase(s)
	if rules.phase == MatchRules.Phase.UPLINK:
		_beep -= dt
		if _beep <= 0.0:
			_beep = clampf(rules.timer / 24.0, 0.16, 1.0)
			Sfx.play_at("beep", Breakwater.TERMINALS[module_term] + Vector3.UP, 2.0 + Settings.db("vol_uplink"), 1.0, 45.0)

# ---------- «Ширма» ----------
func nearest_pad(f: Fighter) -> int:
	for i in Breakwater.SCREENS.size():
		if f.global_position.distance_to(Breakwater.SCREENS[i][0]) < 3.0: return i
	return -1

func place_screen(f: Fighter) -> bool:
	var l: Loadout = loadouts[f]
	var i := nearest_pad(f)
	if not l.screen or i < 0 or not f.alive or f.frozen: return false
	for s in screens: if s.i == i: return false
	l.screen = false
	var b := BoxMesh.new()
	b.size = Vector3(SCREEN_HALF.x * 2, SCREEN_HALF.y, 0.12)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t = 0.0;
varying vec3 p;
float h(vec2 v){ return fract(sin(dot(v,vec2(12.9,78.2)))*43758.5); }
void vertex(){ p = VERTEX; }
void fragment(){
	vec2 g = floor(vec2(p.x+p.z,p.y)*8.0);
	float n = h(g);
	float up = (p.y+1.35)/2.7;
	if (n > clamp(t/0.35,0.0,1.0)) discard;
	float o = clamp((t-5.35)/0.6,0.0,1.0);
	if (o > 0.0 && up + n*0.35 > 1.36 - o*1.4) discard;
	ALBEDO = mix(vec3(0.05,0.33,0.34),vec3(0.18,0.62,0.56),step(0.5,h(g+7.0))*0.6+up*0.3);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	b.material = m
	var n := MeshInstance3D.new()
	n.mesh = b
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var pad: Array = Breakwater.SCREENS[i]
	n.position = pad[0] + Vector3.UP * SCREEN_HALF.y * 0.5
	n.rotation.y = PI / 2 if pad[1] == 1 else 0.0
	screens.append({"i": i, "t": 0.0, "node": n, "mat": m})
	Sfx.play_at("screen", n.position, 3.0)
	return true

## Непрозрачная «Ширма» перекрывает видимость на том же интервале, что и на экране.
func screen_blocks(a: Vector3, b: Vector3) -> bool:
	if nades.blocks(a, b): return true
	for s in screens:
		if s.t < SCREEN_IN or s.t > SCREEN_IN + SCREEN_TIME: continue
		var pad: Array = Breakwater.SCREENS[s.i]
		var ax := 0 if pad[1] == 1 else 2
		var c: Vector3 = pad[0]
		var d := b[ax] - a[ax]
		if absf(d) < 0.001: continue
		var k := (c[ax] - a[ax]) / d
		if k <= 0.0 or k >= 1.0: continue
		var p := a.lerp(b, k)
		if absf(p[2 - ax] - c[2 - ax]) < SCREEN_HALF.x and p.y > c.y and p.y < c.y + SCREEN_HALF.y: return true
	return false

# ---------- задачи ботов ----------
func report(team: int, pos: Vector3, t: float) -> void:
	_contacts[team] = {"pos": pos, "t": t}

func _pick(a: Array, i: int) -> Vector3: return a[i % a.size()]

func direct(b: Bot) -> void:
	var f := b.f
	b.want_use = false
	if rules.phase == MatchRules.Phase.ROUND_END: return
	_bot_nade(b)
	if skirmish():
		var s: Dictionary = _contacts[f.team]
		if not s.is_empty() and b._t - s.t < 5.0 and f.global_position.distance_to(s.pos) < 30.0:
			b.goal_face = s.pos
			b.go(s.pos)
		elif b.agent.is_navigation_finished() or b.route.is_empty():
			b.route = [_pick(_spawn_points(), _rng.randi())]
			b.goal_face = Vector3(32, 0, 24)
			b.go(b.route[0])
		return
	var i := b.index % 5
	if rules.final_round:
		var a := b.index * 1.3
		b.goal_face = Breakwater.BEACON + Vector3(cos(a), 0, sin(a)) * 9.0
		b.go(Breakwater.BEACON + Vector3(cos(a) * 1.5, 0, sin(a) * 1.0))
		return
	if loadouts[f].screen and nearest_pad(f) >= 0 and (b.target_visible or rules.phase == MatchRules.Phase.UPLINK): place_screen(f)
	if rules.phase == MatchRules.Phase.UPLINK:
		var tp: Vector3 = Breakwater.TERMINALS[module_term]
		if f.team == rules.defenders():
			b.goal_face = tp
			if _nearest_to(tp, f.team) == f:
				b.go(tp + Vector3(0, 0, 1.0 if module_term == "A" else -1.0))
				if in_terminal(f, module_term) != "" and (not b.target_visible or rules.timer < 5.0): b.want_use = true
			else: b.go(tp + Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * 3.6)
		else:
			var hold: Array = Breakwater.HOLD_A if module_term == "A" else Breakwater.HOLD_B
			b.goal_face = tp
			b.go(_pick(hold, i))
		return
	var c: Dictionary = _contacts[f.team]
	if f.team == rules.attackers:
		if carrier == null and _nearest_to(module_pos, f.team) == f:
			b.route = [Vector3.INF]
			b.go(module_pos)
			b.goal_face = module_pos
			return
		var late := rules.timer < 32.0
		if MatchRules.ACTIVE_TIME - rules.timer < b.wait_until and not b.target_visible:
			b.goal_face = Vector3(20, 0, 20.5)
			b.go(Breakwater.SPAWNS[0][0] + Vector3(2.5, 0, (i - 2) * 1.6))
			return
		if b.route.is_empty():
			var r: Array = Breakwater.ROUTES[plan][i % 3]
			b.route = r.duplicate()
		while b.route.size() > 0 and (b.route[0] == Vector3.INF or f.global_position.distance_to(b.route[0]) < 2.6 or late): b.route.pop_front()
		if b.route.size() > 0:
			b.goal_face = Breakwater.TERMINALS[plan]
			b.go(b.route[0])
			return
		b.route = [Vector3.INF]
		var t: Vector3 = Breakwater.TERMINALS[plan]
		if f == carrier:
			b.go(t + Vector3(0, 0, 1.0 if plan == "A" else -1.0))
			b.goal_face = t
			if in_terminal(f) != "" and not b.target_visible: b.want_use = true
		else:
			b.go(_pick(Breakwater.HOLD_A if plan == "A" else Breakwater.HOLD_B, i))
			b.goal_face = Vector3(56, 0, 24)
	else:
		var spot: Vector3
		var face: Vector3
		i = (i + rules.round_no * 2 + match_seed) % 5
		if i == 4 and rules.timer < MatchRules.ACTIVE_TIME - 9.0: i = (rules.round_no + match_seed) % 4       # середина отходит к терминалу
		if i < 2:
			spot = Breakwater.HOLD_A[(i + rules.round_no) % 4]
			face = Vector3(30, 0, 9)
		elif i < 4:
			spot = Breakwater.HOLD_B[(i + rules.round_no) % 4]
			face = Vector3(33, 0, 38)
		else:
			spot = Breakwater.HOLD_MID[rules.round_no % 3]
			face = Vector3(18, 0, 20.5)
		# перегруппировка по сообщению союзника
		if not c.is_empty() and b._t - c.t < 6.0:
			if i == 4 or (i % 2 == 1 and spot.distance_to(c.pos) > 22.0):      # помощь соседнему терминалу
				var near: Array = Breakwater.HOLD_A if c.pos.z < 24.0 else Breakwater.HOLD_B
				spot = near[(i + 2) % 4]
			face = c.pos
		b.goal_face = face
		b.go(spot)

func _nearest_to(p: Vector3, team: int) -> Fighter:
	var best: Fighter = null
	var d := 1e9
	for f in fighters:
		if f.alive and f.team == team and f.is_bot:
			var x := f.global_position.distance_to(p) - (1.5 if use_t.has(f) else 0.0)
			if x < d:
				d = x
				best = f
	return best

# ---------- картинка ----------
func _make_module() -> void:
	var b := BoxBuilder.new()
	b.box(Vector3(0, 0.14, 0), Vector3(0.46, 0.28, 0.3), Color("2e3a42"))
	b.box(Vector3(0, 0.15, 0), Vector3(0.48, 0.07, 0.32), Color("f4b551"))
	b.box(Vector3(0.14, 0.36, 0), Vector3(0.03, 0.2, 0.03), Color("8496a0"))
	b.box(Vector3(-0.1, 0.3, 0), Vector3(0.14, 0.05, 0.12), Color("60d0c2"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit()
	_module.add_child(mi)
	add_child(_module)

func _make_beacon() -> void:
	var b := BoxBuilder.new()
	b.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 1.0), Color("2e3a42"))
	b.box(Vector3(0, 0.7, 0), Vector3(0.24, 1.3, 0.24), Color("efe6d2"))
	b.box(Vector3(0, 0.7, 0), Vector3(0.26, 0.2, 0.26), Color("317c77"))
	b.box(Vector3(0, 1.45, 0), Vector3(0.4, 0.3, 0.4), Color("f4b551"))
	for i in 24:
		var a := i * TAU / 24
		b.box(Vector3(cos(a), 0.01, sin(a)) * Vector3(Breakwater.BEACON_R, 1, Breakwater.BEACON_R), Vector3(0.3, 0.03, 0.3), Color("f4b551"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit()
	_beacon.add_child(mi)
	_beacon.position = Breakwater.BEACON
	add_child(_beacon)

func _make_pads() -> void:
	var b := BoxBuilder.new()
	for p: Array in Breakwater.SCREENS:
		for i in 8:
			var o := Vector3((i - 3.5) * 0.5, 0.012, 0)
			b.box((p[0] as Vector3) + (Vector3(0, 0.012, o.x) if p[1] == 1 else o), Vector3(0.25, 0.02, 0.25), Color("60d0c2"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _process(dt: float) -> void:
	super(dt)
	_module.visible = not skirmish() and not rules.final_round and (carrier == null or carrier != player)
	if module_term != "": _module.position = Breakwater.TERMINALS[module_term] + Vector3(0, 1.0, 0.1)
	elif carrier:
		_module.position = carrier.prev_pos.lerp(carrier.global_position, Engine.get_physics_interpolation_fraction()) + Basis(Vector3.UP, carrier.cmd_yaw) * Vector3(0, 0.95, 0.34)
		_module.rotation.y = carrier.cmd_yaw
	else: _module.position = module_pos
	if spectator_only: return
	hud.info = {"score": rules.score, "time": rules.timer, "alive": alive_counts(), "phase": rules.phase, "label": "Стычка" if skirmish() and rules.phase == MatchRules.Phase.ACTIVE else PHASE_LABEL[rules.phase] if not (rules.final_round and rules.phase == 1) else "Удержание маяка", "money": loadouts[player].money, "carrier": carrier == player, "spectate": rig.spectate if not player.alive else null, "holder": carrier if carrier and carrier.team == player.team else null, "kills": book[player].r_kills}
	if rig.spectate and not rig.spectate.alive: _next_spectate()
	var what := can_use(player)
	controls.set_hidden("use", what == "")
	controls.set_hidden("screen", not (loadouts[player].screen and nearest_pad(player) >= 0))
	var u: Dictionary = use_t.get(player, {})
	var pr: float = 0.0 if u.is_empty() else u.t / (MatchRules.PLANT_TIME if u.what == "plant" else MatchRules.DEFUSE_TIME)
	if pr != controls.use_progress:
		controls.use_progress = pr
		controls.queue_redraw()
	hud.hint = {"plant": "Удерживай действие: запуск передачи", "defuse": "Удерживай действие: отключение", "": ""}[what]
	if rules.final_round and rules.phase == MatchRules.Phase.ACTIVE: hud.hint = tr("Маяк: мы %.1f с   соперник %.1f с") % [rules.hold_time[player.team], rules.hold_time[1 - player.team]]
	var bb: Node = ui_root().find_child("Buy", true, false)
	if bb: (bb as Control).visible = can_shop()
