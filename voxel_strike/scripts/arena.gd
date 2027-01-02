class_name Arena extends Node3D
## Общая площадка: персонажи, эффекты, звук и связь событий выстрела с картинкой.
signal noise(pos: Vector3, team: int, loud: float)
signal exit_requested
var map: VoxelMap
var fx := Fx.new()
var nades := Grenades.new()
var nade_i := 0                     ## какой вид выбран
var nade_aim := false
var _blind := ColorRect.new()
var _blind_t := 0.0
var _blind_all := 1.0
var rig := PlayerRig.new()
var player: Fighter
var fighters: Array[Fighter] = []
var models: Dictionary = {}          ## Fighter -> CharacterModel
var layer := CanvasLayer.new()
var hud := Hud.new()
var crosshair := CrosshairView.new()
var controls := TouchControls.new()

func _ready() -> void:
	add_child(fx)
	nades.arena = self
	add_child(nades)
	add_child(rig)
	add_child(layer)
	var root := Control.new()
	root.theme = Ui.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(Ui.full(root))
	root.add_child(Ui.full(crosshair))
	_blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind.visible = false
	root.add_child(Ui.full(_blind))
	nades.flashed.connect(_on_flashed)
	rig.nade_input.connect(_nade_input)
	hud.arena = self
	root.add_child(Ui.full(hud))
	controls.rig = rig
	rig.controls = controls
	root.add_child(controls)
	for s: DirectionalLight3D in get_tree().get_nodes_in_group("sun"): Settings.apply_sun(s)

func ui_root() -> Control: return layer.get_child(0)

func add_fighter(team: int, nick: String, with_model: bool, rng_seed: int) -> Fighter:
	var f := Fighter.new()
	f.team = team
	f.display_name = nick
	add_child(f)
	f.setup(rng_seed)
	fighters.append(f)
	if with_model:
		var m := CharacterModel.new(1 if team == 1 else (2 if fighters.size() % 2 == 0 else 0))
		add_child(m)
		models[f] = m
		m.set_gun(f.weapon().data.id)
		f.weapon_changed.connect(func() -> void: m.set_gun(f.weapon().data.id))
	f.fired.connect(_on_fired.bind(f))
	f.weapon_event.connect(_on_weapon_event.bind(f))
	f.stepped.connect(_on_step.bind(f))
	f.landed.connect(func(s: float) -> void:
		if models.has(f): (models[f] as CharacterModel).land()
		if f == player: Sfx.play("land", -8.0 if s > 5.0 else -16.0)
		elif s > 5.0: Sfx.play_at("land", f.global_position, 0.0, 1.0, 25.0)
		if s > 5.0: noise.emit(f.global_position, f.team, 14.0))
	f.damaged.connect(_on_damaged)
	f.died.connect(_on_died)
	return f

# ---------- метательное ----------
## Что есть у бойца. Матч берёт из покупок, полигон выдаёт без счёта.
func nade_list(_f: Fighter) -> Array[String]: return []
func spend_nade(_f: Fighter, _kind: String) -> void: pass

func nade_kinds(f: Fighter) -> Array[String]:
	var l := nade_list(f)
	return Gear.NADES.filter(func(k: String) -> bool: return k in l)

func throw_nade(f: Fighter, kind: String, aim: Vector2) -> bool:
	if not f.alive or f.frozen or not kind in nade_list(f): return false
	nades.throw(f, kind, aim)
	spend_nade(f, kind)
	f.redraw()
	return true

func _nade_input(what: String, on: bool) -> void:
	var k := nade_kinds(player)
	if what == "next":
		if on: nade_i += 1
	elif on: nade_aim = player.alive and not player.frozen and not k.is_empty()
	elif nade_aim:
		nade_aim = false
		if not k.is_empty(): throw_nade(player, k[nade_i % k.size()], player.aim())

func _nade_process() -> void:
	if player == null: return
	var k := nade_kinds(player) if player.alive else ([] as Array[String])
	var kind: String = k[nade_i % k.size()] if not k.is_empty() else ""
	controls.set_nade(kind, nade_list(player).count(kind), k.size())
	if nade_aim and (kind == "" or player.frozen): nade_aim = false
	if nade_aim: nades.show_path(nades.predict(player, player.aim(), kind))
	else: nades.hide_path()

func _on_flashed(f: Fighter, t: float) -> void:
	if f != player: return
	_blind_t = maxf(_blind_t, t)
	_blind_all = _blind_t
	Sfx.play("ring", -12.0)

func set_player(f: Fighter) -> void:
	player = f
	rig.bind(f)
	crosshair.fighter = f
	crosshair.camera = rig.camera
	hud.queue_redraw()

func refresh_allies() -> void:
	for f in fighters:
		f.ally_rids.clear()
		for o in fighters:
			if o != f and o.team == f.team: f.ally_rids.append_array(o.hit_rids)

func _on_fired(shot: Dictionary, hit: Dictionary, f: Fighter) -> void:
	var own := f == player
	var id := f.weapon().data.id
	var from: Vector3
	if own:
		rig.view.fire()
		from = rig.view.muzzle_world(rig.camera)
		Sfx.shot(id)
		Settings.vibrate(12)
	else:
		from = f.eye()
		if models.has(f):
			var m: CharacterModel = models[f]
			m.fire()
			from = m.muzzle()
		Sfx.shot_at(id, from)
	if not own or Settings.flag("tracers") and f.scope_t < 0.5: fx.tracer(from, hit.pos)
	noise.emit(f.global_position, f.team, 40.0)
	if hit.kind == "world":
		var s: String = hit.collider.get_meta("surface", "stone")
		fx.impact(hit.pos, hit.normal, s)
		Sfx.play_at({"stone": "hit_tile", "metal": "hit_metal", "wood": "hit_wood"}[s], hit.pos, -3.0, randf_range(0.93, 1.08), 30.0)
	elif hit.kind == "fighter":
		for i in 3: fx.chip(hit.pos, -hit.dir * 1.5 + Vector3(randf_range(-1, 1), randf_range(0.5, 2), randf_range(-1, 1)), 0.05, 0.3, CharacterModel.TEAMS[Settings.idx("team_color")][hit.victim.team][0])
		if own:
			Sfx.play("mark_out" if hit.killed else ("mark_head" if hit.zone == "head" else "mark_body"), -4.0)
			hud.hit_mark("out" if hit.killed else hit.zone)
			if hit.killed: Settings.vibrate(30)
	if own: hud.queue_redraw()

func _on_weapon_event(e: Dictionary, f: Fighter) -> void:
	var own := f == player
	var n := ""
	match e.type:
		"reload_start": n = "mag_out"
		"reload_commit": n = "mag_in"
		"reload_end": n = "bolt"
		"dry": n = "dry"
	if models.has(f):
		if e.type == "reload_start": (models[f] as CharacterModel).reload_t = 0.0
		elif e.type in ["reload_end", "reload_cancel"]: (models[f] as CharacterModel).reload_t = -1.0
	if own:
		if e.type == "reload_start":
			var t := f.weapon().data.reload_commit * 0.36
			get_tree().create_timer(t, false).timeout.connect(func() -> void: if is_instance_valid(f) and f.weapon().reloading: Sfx.play("mag_out", -8.0))
		elif n != "": Sfx.play(n, -6.0)
		hud.queue_redraw()
	elif n != "" and n != "dry": Sfx.play_at(n, f.global_position, -4.0, 1.0, 16.0)

func _on_step(loud: bool, f: Fighter) -> void:
	var s := "stone"
	var h := Ballistics.ray(get_world_3d().direct_space_state, f.global_position + Vector3.UP * 0.3, f.global_position - Vector3.UP * 0.5, Ballistics.MASK_WORLD)
	if h: s = h.collider.get_meta("surface", "stone")
	Sfx.step(s, f.global_position, f == player, loud)
	if loud: noise.emit(f.global_position, f.team, 15.0)

func _on_damaged(info: Dictionary) -> void:
	if info.from == player and info.victim != player and Gear.is_gear(info.weapon): hud.hit_mark("out" if info.victim.health <= 0 else "body")
	if info.victim == player:
		hud.hurt(info.from)
		Sfx.play("hurt", -6.0)
		Settings.vibrate(25)
		hud.queue_redraw()

func _on_died(info: Dictionary) -> void:
	var f: Fighter = info.victim
	var col: Array = CharacterModel.TEAMS[Settings.idx("team_color")][f.team]
	var d := Vector3.ZERO
	if info.from: d = (f.global_position - (info.from as Fighter).global_position).normalized()
	if f != player: fx.fragments(f.global_position, [col[0], col[1], col[2], col[3]], d)
	if models.has(f): (models[f] as CharacterModel).visible = false
	if f == player: rig.release_all()
	controls.queue_redraw()

func _process(dt: float) -> void:
	_nade_process()
	_blind_t = maxf(0.0, _blind_t - dt)
	var fog := player != null and player.alive and nades.smoked(rig.camera.global_position)
	_blind.visible = _blind_t > 0.0 or fog
	if _blind_t > 0.0: _blind.color = Color(Color("2a2d33") if Settings.flag("less_flash") else Color("fbfaf4"), minf(1.0, _blind_t / maxf(0.01, _blind_all * 0.6)))
	elif fog: _blind.color = Color(0.72, 0.75, 0.77, 0.9)
	var k := Engine.get_physics_interpolation_fraction()
	for f: Fighter in models:
		var m: CharacterModel = models[f]
		if not f.alive: continue
		m.visible = true
		m.global_position = f.prev_pos.lerp(f.global_position, k) + Vector3.UP * f.step_smooth
		var w := f.weapon()
		if w.reloading: m.reload_t = clampf((w.clock - w.reload_start) / w.data.reload_time, 0.0, 1.0)
		m.animate(dt, Vector3(f.velocity.x, 0, f.velocity.z), f.cmd_yaw, f.cmd_pitch, f.crouch_t, f.is_airborne())
