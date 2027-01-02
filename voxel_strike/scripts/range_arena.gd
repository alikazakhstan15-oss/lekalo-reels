class_name RangeArena extends Arena
## Полигон по образцу тренировочных карт CS2: боты вокруг игрока, как на Aim Botz, и стена спрея, как на Recoil Master.
## Оружие и режимы переключаются выстрелом по кнопкам на стене или в панели «Полигон».
signal match_requested
const SERIES_GAP := 0.45
var start_weapon := "rif"
var analysis := true
const BOTS := 10
const PEEKS := [Vector3(-9, 0, -9.5), Vector3(-3.2, 0, -12.5), Vector3(3.2, 0, -9), Vector3(9, 0, -12)]
const OPTIONS := [["bots", "Боты"], ["move", "Боты ходят"], ["heads", "Только в голову"], ["peek", "Стенки"], ["ammo", "Без перезарядки"], ["ghost", "Подсказка спрея"], ["analysis", "Разбор очереди"], ["slow", "Замедление"]]
var opt := {"bots": true, "move": true, "heads": false, "peek": false, "ammo": false, "ghost": true, "analysis": true, "slow": false}
var kills := 0
var heads := 0
var shots_n := 0
var hits_n := 0
var _targets: Array[Fighter] = []
var _dead: Dictionary = {}              ## выбывший бот -> секунд до возвращения
var _goal: Dictionary = {}
var _walls: Array[StaticBody3D] = []
var _pads: Array[Dictionary] = []       ## кнопки на стене: {box, act, mesh, label}
var _stat: Label3D
var _board: Label3D
var _pattern: Array[Vector2] = []
var _path := MultiMesh.new()            ## рисунок отдачи на щите
var _hand := MultiMesh.new()            ## куда вести палец
var _ghost := MeshInstance3D.new()
var _ghost_i := 0
var _ghost_t := 0.0
var _rng := RandomNumberGenerator.new()
var _room: Control
var _chips: Dictionary = {}
var _dots: Array[Label3D] = []
var _old: MultiMesh
var _line := MeshInstance3D.new()
var _series: Array[Dictionary] = []
var _closed := true
var _panel_text: Label
var _plot: SeriesPlot
var _side: Control
var _info_box: Control
var _menu: Control
var _t := 0.0
var _last := -10.0
var _numbers: Array[Label3D] = []
var _wi := 0

func _ready() -> void:
	map = Stage.make_range()
	add_child(map)
	super()
	Sfx.ambient(true)
	player = add_fighter(0, Settings.nick, false, 11)
	player.spawn(Vector3(0, 0, 0), 0.0)
	player.give("shtrih")
	if start_weapon != "shtrih": player.give(start_weapon)
	set_player(player)
	player.weapon_changed.connect(_on_gun)
	player.fired.connect(_on_shot)
	player.weapon_event.connect(func(e: Dictionary) -> void: if e.type == "reload_start": _close_series())
	_rng.seed = 7
	for i in BOTS: _add_target(_place())
	refresh_allies()
	_build_board()
	_build_pads()
	for p: Vector3 in PEEKS: _walls.append(_peek_wall(p))
	for i in 30:
		var l := Label3D.new()
		l.font = Ui.font("head")
		l.font_size = 40
		l.pixel_size = 0.0036
		l.outline_size = 12
		l.outline_modulate = Ui.GRAPHITE
		l.visible = false
		l.no_depth_test = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		add_child(l)
		_dots.append(l)
	_old = MultiMesh.new()
	_old.transform_format = MultiMesh.TRANSFORM_3D
	var q := BoxMesh.new()
	q.size = Vector3(0.05, 0.05, 0.01)
	q.material = Mats.flat(Color("7f97a3"))
	_old.mesh = q
	_old.instance_count = 30
	_old.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _old
	mi.custom_aabb = AABB(Vector3(-20, -5, -25), Vector3(40, 20, 40))
	add_child(mi)
	_line.mesh = ImmediateMesh.new()
	add_child(_line)
	for i in 8:
		var l := Label3D.new()
		l.font = Ui.font("head")
		l.font_size = 56
		l.outline_size = 14
		l.outline_modulate = Ui.GRAPHITE
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.006
		l.visible = false
		add_child(l)
		_numbers.append(l)
	_build_ui()
	for o: Array in OPTIONS: _apply(o[0])
	_on_gun()

func _add_target(pos: Vector3) -> void:
	var f := add_fighter(1, "", true, 5)
	f.give(["rif", "galil", "mp9", "m4a4"][_targets.size() % 4])
	f.spawn(pos, 0.0)
	_face(f)
	_targets.append(f)
	_goal[f] = pos

## Случайное место в дуге перед игроком, не вплотную к другим.
func _place() -> Vector3:
	var p := Vector3.ZERO
	for t in 24:
		var a := _rng.randf_range(-1.25, 1.25)
		var r := _rng.randf_range(7.5, 18.0)
		p = Vector3(clampf(sin(a) * r, -12.5, 12.5), 0, clampf(-cos(a) * r, -21.5, -4.0))
		if _targets.all(func(f: Fighter) -> bool: return not f.alive or f.global_position.distance_to(p) > 2.2): break
	return p

func _face(f: Fighter) -> void:
	var d := player.global_position - f.global_position
	f.cmd_yaw = atan2(-d.x, -d.z)

func _label(text: String, size_px: int, at: Vector3, px := 0.005, col := Ui.MILK) -> Label3D:
	var l := Label3D.new()
	l.font = Ui.font("head")
	l.font_size = size_px
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = col
	l.text = text
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.rotation.y = PI if at.z > 0 else 0.0
	l.position = at
	add_child(l)
	return l

func _dots_mesh(mm: MultiMesh, c: Color, d: float) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := BoxMesh.new()
	q.size = Vector3(d, d, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = c
	q.material = mat
	mm.mesh = q
	mm.instance_count = 64
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.custom_aabb = AABB(Vector3(-10, 0, 7), Vector3(20, 8, 4))
	add_child(i)

func _slab(c: Vector3, d: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = d
	m.mesh = b
	m.material_override = Mats.flat(col)
	m.position = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

const WALL := 9.0                        ## лицевая плоскость щита
## Щит: цель по центру, слева рисунок ствола, справа — движение пальца.
func _build_board() -> void:
	for x: float in [-4.6, 0.0, 4.6]:
		_slab(Vector3(x, 3.55, WALL - 0.01), Vector3(4.3, 6.1, 0.02), Color("1a1d24"))
		for k in 5: _slab(Vector3(x, 1.5 + k * 1.05, WALL - 0.022), Vector3(4.3, 0.012, 0.01), Color("2c313b"))
		_slab(Vector3(x, 3.55, WALL - 0.022), Vector3(0.012, 6.1, 0.01), Color("2c313b"))
	for q: Array in [[0.9, Color("c9ccd2")], [0.66, Color("1a1d24")], [0.42, Color("c9ccd2")], [0.18, Color("c2453a")]]: _slab(Vector3(0, 1.62, WALL - 0.03 - (0.9 - q[0]) * 0.02), Vector3(q[0], q[0], 0.01), q[1])
	_label("ЦЕЛЬ", 64, Vector3(0, 6.2, WALL - 0.04), 0.008)
	_label("РИСУНОК СТВОЛА", 64, Vector3(4.6, 6.2, WALL - 0.04), 0.008)
	_label("ВЕДИ ПАЛЕЦ ТАК", 64, Vector3(-4.6, 6.2, WALL - 0.04), 0.008)
	_board = _label("", 60, Vector3(0, 5.6, WALL - 0.04), 0.008, Ui.GREY)
	_dots_mesh(_path, Color.WHITE, 0.07)
	_dots_mesh(_hand, Color.WHITE, 0.07)
	var b := BoxMesh.new()
	b.size = Vector3(0.16, 0.16, 0.05)
	_ghost.mesh = b
	_ghost.material_override = Mats.flat(Color("ff5a4a"))
	add_child(_ghost)
	_stat = _label("", 96, Vector3(0, 5.3, -21.9), 0.008)
	for z: int in [5, 10, 15, 20]: _label(tr("%d м") % z, 90, Vector3(-16.4, 0.03, -z + 0.55), 0.007, Ui.AMBER).rotation = Vector3(-PI / 2, 0, 0)

## Рисунок отдачи считается той же симуляцией, что и стрельба, поэтому не расходится с ней.
func _trace_pattern(id: String) -> Array[Vector2]:
	var r: Array[Vector2] = []
	var w := WeaponSim.new(WeaponData.get_by_id(id), 1)
	w.active = true
	var c := {"aim": Vector2.ZERO, "speed": 0.0, "airborne": false, "crouch": 0.0, "scoped": false, "walk": false, "vy": 0.0, "top": 5.461}
	if w.data.automatic: w.press(Vector2.ZERO)
	for i in 1200:
		for s: Dictionary in w.step(1.0 / 60.0, c): r.append(s.recoil)
		if w.mag <= 0 or r.size() >= 30 or not w.data.automatic: break
	return r

func _on_gun() -> void:
	var d := player.weapon().data
	for w in player.weapons:
		if w: w.infinite_reserve = true
	if _board == null: return
	_pattern = _trace_pattern(d.id)
	_ghost_i = 0
	_board.text = d.title
	var k := 0.177                                   # метров на градус с отметки в десяти метрах: масштаб один к одному
	for i in _pattern.size():
		var v := _pattern[i] * k
		_path.set_instance_transform(i, Transform3D(Basis(), Vector3(4.6 - v.x, 1.62 + v.y, WALL - 0.04)))
		_hand.set_instance_transform(i, Transform3D(Basis(), Vector3(-4.6 + v.x, 4.9 - v.y, WALL - 0.04)))
		var c := Color("ffffff").lerp(Color("4a8fbd"), i / 29.0)
		_path.set_instance_color(i, c)
		_hand.set_instance_color(i, c)
	_apply("ghost")
	for p in _pads:
		if p.act.begins_with("gun:"): _light_pad(p, p.act == "gun:" + d.id)
	_mark_room()

func _pad(c: Vector3, d: Vector2, act: String, text: String, tex: Texture2D = null) -> void:
	var m := _slab(c, Vector3(d.x, d.y, 0.1), Color("2a2f3a"))
	m.material_override = (m.material_override as StandardMaterial3D).duplicate()
	var l := _label(text, 50, c + Vector3(0, -0.3 if tex else 0.0, -0.06), 0.006)
	if tex:
		var s := Sprite3D.new()
		s.texture = tex
		s.pixel_size = minf(d.x * 0.8 / tex.get_width(), d.y * 0.45 / tex.get_height())
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		s.shaded = false
		s.position = c + Vector3(0, 0.12, -0.06)
		s.rotation.y = PI
		add_child(s)
	_pads.append({"box": AABB(c - Vector3(d.x * 0.5, d.y * 0.5, 0.35), Vector3(d.x, d.y, 0.7)), "act": act, "mesh": m, "label": l})

func _light_pad(p: Dictionary, on: bool, off := Color("2a2f3a"), lit := Ui.BLUE) -> void:
	(p.mesh.material_override as StandardMaterial3D).albedo_color = lit if on else off

func _build_pads() -> void:
	var z := 9.95
	for i in WeaponData.ORDER.size():                 # оружейная стена слева от щита (если смотреть на него)
		var id := WeaponData.ORDER[i]
		_pad(Vector3(17.1 - (i % 7) * 1.5, 4.45 - (i / 7) * 1.1, z), Vector2(1.4, 1.0), "gun:" + id, WeaponData.get_by_id(id).title, WeaponModels.icon(id))
	_label("ОРУЖИЕ — ВЫСТРЕЛИ В КНОПКУ", 60, Vector3(12.6, 5.3, 9.96), 0.007)
	for i in OPTIONS.size(): _pad(Vector3(-9.6 - (i % 2) * 3.7, 4.3 - (i / 2) * 0.95, z), Vector2(3.5, 0.8), "opt:" + OPTIONS[i][0], OPTIONS[i][1])
	_pad(Vector3(-11.45, 0.5, z), Vector2(7.2, 0.7), "clear", "СБРОСИТЬ СЧЁТ И СЛЕДЫ")
	_label("РЕЖИМЫ", 60, Vector3(-11.45, 5.3, 9.96), 0.007)

func _peek_wall(p: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 0
	b.set_meta("surface", "wood")
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.4, 0.4)
	s.shape = box
	b.add_child(s)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/planks.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.5
	m.material_override = mat
	b.add_child(m)
	b.position = p + Vector3.UP * 1.2
	add_child(b)
	return b

func set_option(k: String, on: bool) -> void:
	opt[k] = on
	_apply(k)
	_mark_room()

func _apply(k: String) -> void:
	var on: bool = opt[k]
	match k:
		"bots":
			for f in _targets:
				if on and not f.alive: _revive(f)
				elif not on and f.alive:
					f.alive = false
					f._set_solid(false)
					models[f].visible = false
				_dead.erase(f)
		"heads": for f in _targets: f.head_only = on
		"peek": for w in _walls:
			w.visible = on
			w.collision_layer = Ballistics.MASK_WORLD if on else 0
		"ghost":
			var n := _pattern.size() if on else 0
			_path.visible_instance_count = n
			_hand.visible_instance_count = n
			_ghost.visible = on and n > 1
		"analysis":
			analysis = on
			if not on: clear_series()
		"slow": Engine.time_scale = 0.5 if on else 1.0
	for p in _pads:
		if p.act == "opt:" + k: _light_pad(p, on, Color("6b2f2c"), Color("2f6b45"))

func _exit_tree() -> void: Engine.time_scale = 1.0

func act(a: String) -> void:
	if a == "clear": clear_all()
	elif a.begins_with("gun:"): take(a.substr(4))
	elif a.begins_with("opt:"): set_option(a.substr(4), not opt[a.substr(4)])
	Sfx.ui("ui_ok")

func take(id: String) -> void:
	rig.release_all()
	player.give(id)
	clear_series()

func _revive(f: Fighter) -> void:
	f.spawn(_place(), 0.0)
	_face(f)
	_goal[f] = f.global_position

func nade_list(_f: Fighter) -> Array[String]: return Gear.NADES      # на полигоне без счёта

func _on_died(info: Dictionary) -> void:
	super(info)
	if info.victim in _targets:
		_dead[info.victim] = 0.55
		kills += 1
		if info.zone == "head": heads += 1
		_show_stat()

func _show_stat() -> void:
	_stat.text = tr("ВЫБИТО %d     В ГОЛОВУ %d%%     ТОЧНОСТЬ %d%%") % [kills, roundi(100.0 * heads / maxi(1, kills)), roundi(100.0 * hits_n / maxi(1, shots_n))]

## Повернуть игрока к ботам или к стене спрея, вернув на отметку.
func look_at_zone(spray: bool) -> void:
	rig.release_all()
	player.spawn(Vector3(0, 0, WALL - 10.0) if spray else Vector3.ZERO, PI if spray else 0.0)

func _build_ui() -> void:
	var root := ui_root()
	var bar := Ui.hbox(8)
	root.add_child(bar)
	bar.position = Vector2(Ui.safe(root).x, 10)
	bar.add_child(Ui.button("Меню", _open_menu, false, 18, 46))
	bar.add_child(Ui.button("К ботам", func() -> void: look_at_zone(false), false, 18, 46))
	bar.add_child(Ui.button("К стене спрея", func() -> void: look_at_zone(true), false, 18, 46))
	bar.add_child(Ui.button("Оружие и режимы", open_room, true, 20, 46))
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Color(Ui.GRAPHITE, 0.6), 10))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pc)
	pc.position = Vector2(Ui.safe(root).x + 160, 66)
	_info_box = pc
	var pv := Ui.vbox(4)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(pv)
	_plot = SeriesPlot.new()
	_plot.custom_minimum_size = Vector2(170, 150)
	pv.add_child(_plot)
	_panel_text = Ui.label("", 14)
	pv.add_child(_panel_text)
	_show_stat()
	_update_panel()

## Та же стена кнопок, но в удобной для пальца панели.
func open_room() -> void:
	if _room: return
	rig.set_active(false)
	_room = Control.new()
	_room.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root().add_child(Ui.full(_room))
	var p := PanelContainer.new()
	_room.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := Ui.vbox(10)
	p.add_child(v)
	var h := Ui.hbox(12)
	v.add_child(h)
	var t := Ui.label("ПОЛИГОН", 40, Ui.MILK, "head")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(Ui.button("Прицел", func() -> void:
		close_room()
		toggle_side(), false, 18, 50))
	h.add_child(Ui.button("Матч с ботами", func() -> void: match_requested.emit(), false, 18, 50))
	h.add_child(Ui.button("Готово", close_room, true, 24, 50))
	_chips.clear()
	var g := GridContainer.new()
	g.columns = 7
	v.add_child(g)
	for id in WeaponData.ORDER:
		var b := Ui.button("", func() -> void:
			take(id)
			_mark_room(), false, 18, 82)
		b.custom_minimum_size.x = 142
		b.draw.connect(func() -> void:
			var tx := WeaponModels.icon(id)
			var k := minf(108.0 / tx.get_width(), 38.0 / tx.get_height())
			b.draw_texture_rect(tx, Rect2(Vector2(b.size.x * 0.5, 30) - tx.get_size() * k * 0.5, tx.get_size() * k), false)
			Ui.text(b, Vector2(b.size.x * 0.5, 73), tr(WeaponData.get_by_id(id).title), 21, Ui.MILK, HORIZONTAL_ALIGNMENT_CENTER, -1, "head"))
		g.add_child(b)
		_chips["gun:" + id] = b
	var g2 := GridContainer.new()
	g2.columns = 4
	v.add_child(g2)
	for o: Array in OPTIONS:
		var b := Ui.button(o[1], func() -> void: set_option(o[0], not opt[o[0]]), false, 19, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g2.add_child(b)
		_chips["opt:" + o[0]] = b
	v.add_child(Ui.button("Сбросить счёт и следы", clear_all, false, 19, 50))
	_mark_room()

func _mark_room() -> void:
	if _room == null: return
	for k: String in _chips: Ui.mark_selected(_chips[k], k == "gun:" + player.weapon().data.id or k.begins_with("opt:") and opt[k.substr(4)])

func close_room() -> void:
	if _room == null: return
	_room.queue_free()
	_room = null
	_chips.clear()
	rig.set_active(true)

func _open_menu() -> void:
	if _menu: return
	rig.set_active(false)
	_menu = PauseMenu.new()
	ui_root().add_child(_menu)
	_menu.closed.connect(func() -> void:
		_menu = null
		rig.set_active(true))
	_menu.exit.connect(func() -> void: exit_requested.emit())

func toggle_side() -> void:
	if _side: return
	rig.release_all()
	var t := TuningPanel.new()
	_side = t
	ui_root().add_child(t)
	_info_box.position.x += 440
	t.closed.connect(func() -> void:
		_side = null
		_info_box.position.x -= 440)

func next_weapon() -> void:
	_wi = (WeaponData.ORDER.find(player.weapon().data.id) + 1) % WeaponData.ORDER.size()
	take(WeaponData.ORDER[_wi])

func clear_all() -> void:
	_plot.clear()
	fx.clear_marks()
	clear_series()
	_old.visible_instance_count = 0
	kills = 0
	heads = 0
	shots_n = 0
	hits_n = 0
	_show_stat()

func clear_series() -> void:
	_series.clear()
	_closed = true
	if _plot: _plot.reset_current()
	for d in _dots: d.visible = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	_update_panel()

func _on_shot(shot: Dictionary, hit: Dictionary) -> void:
	if opt.ammo: player.weapon().mag = player.weapon().data.magazine
	if hit.kind == "world":
		for p in _pads:
			if (p.box as AABB).has_point(hit.pos):
				act.call_deferred(p.act)
				return
	if hit.pos.z < 0.0:
		shots_n += 1
		if hit.kind == "fighter": hits_n += 1
	_show_stat()
	if hit.kind == "fighter":
		var l: Label3D = _numbers.pop_front()
		_numbers.append(l)
		l.text = str(hit.damage)
		l.modulate = Ui.AMBER if hit.zone == "head" else Ui.MILK
		l.global_position = hit.pos + Vector3(0, 0.35, 0.1)
		l.visible = true
		l.set_meta("t", 0.7)
	if not analysis: return
	if _closed:
		var n := 0                # прошлая серия остаётся серыми метками
		for s in _series:
			if n < 30:
				_old.set_instance_transform(n, Transform3D(Basis.looking_at(-s.normal, Vector3.UP if absf(s.normal.y) < 0.9 else Vector3.FORWARD), s.pos + s.normal * 0.02))
				n += 1
		_old.visible_instance_count = n
		_plot.push_old()
		clear_series()
		_closed = false
	_last = _t
	var ex := player.hit_rids
	var ideal := Ballistics.trace(get_world_3d().direct_space_state, player.eye(), Ballistics.direction(shot.aim, shot.recoil), player.eye(), ex)
	_plot.add(shot.recoil, shot.spread)
	_series.append({"pos": hit.pos, "normal": hit.normal, "ideal": ideal.pos + ideal.normal * 0.03, "time": shot.time, "speed": shot.speed, "hit": hit.kind == "fighter"})

func _close_series() -> void:
	if _closed or _series.is_empty(): return
	_closed = true
	for i in mini(_series.size(), 30):
		var s := _series[i]
		var l := _dots[i]
		l.text = str(i + 1)
		l.modulate = Ui.AMBER if i == 0 else Ui.MILK
		var n: Vector3 = s.normal
		l.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD), s.pos + n * 0.03 + Vector3(0.07, 0.05, 0))
		l.visible = i == 0 or (i + 1) % 4 == 0
	_plot.show_numbers()
	var im: ImmediateMesh = _line.mesh
	im.clear_surfaces()
	if _series.size() > 1:
		im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, Mats.flat(Ui.TEAL))
		for s in _series: im.surface_add_vertex(s.ideal)
		im.surface_end()
	_update_panel()

func _update_panel() -> void:
	if _panel_text == null: return
	(_panel_text.get_parent().get_parent() as Control).visible = analysis and not _series.is_empty()
	if _series.is_empty():
		return
	var hits := _series.filter(func(s: Dictionary) -> bool: return s.hit).size()
	_panel_text.text = tr("Серия: %.2f с\nПо мишени: %d из %d\nСкорость в начале: %.1f") % [_series.back().time - _series[0].time, hits, _series.size(), _series[0].speed]

func _physics_process(dt: float) -> void:
	_t += dt
	if not _closed and not player.weapon().held and _t - _last > 0.12 and not player.weapon().pending: _close_series()
	elif not _closed and _t - _last > SERIES_GAP: _close_series()
	_bots(dt)
	if _ghost.visible:
		_ghost_t += dt
		var iv := maxf(player.weapon().data.interval, 0.07)
		if _ghost_t > (iv if _ghost_i < _pattern.size() - 1 else 0.9):
			_ghost_t = 0.0
			_ghost_i = (_ghost_i + 1) % _pattern.size()
			_ghost.position = _hand.get_instance_transform(_ghost_i).origin + Vector3(0, 0, -0.02)
	for l in _numbers:
		if l.visible:
			var t: float = l.get_meta("t", 0.0) - dt
			l.set_meta("t", t)
			l.global_position.y += dt * 0.6
			if t <= 0.0: l.visible = false

## Боты не стреляют: ходят вбок, за стенками выглядывают, выбывшие встают в новом месте.
func _bots(dt: float) -> void:
	if not opt.bots: return
	for f: Fighter in _dead.keys():
		_dead[f] -= dt
		if _dead[f] <= 0.0:
			_dead.erase(f)
			_revive(f)
	for i in _targets.size():
		var f := _targets[i]
		if not f.alive: continue
		_face(f)
		if not opt.move:
			f.cmd_move = Vector2.ZERO
			continue
		var side := Basis(Vector3.UP, f.cmd_yaw) * Vector3.RIGHT
		var g: Vector3 = _goal[f]
		if Vector2(g.x - f.global_position.x, g.z - f.global_position.z).length() < 0.4 or _rng.randf() < dt * 0.25:
			if opt.peek and i % 2 == 0:
				var w: Vector3 = PEEKS[(i / 2) % PEEKS.size()]
				g = w + Vector3(_rng.randf_range(-2.4, 2.4), 0, -1.3)
			else: g = f.global_position + side * _rng.randf_range(-3.5, 3.5)
			_goal[f] = Vector3(clampf(g.x, -12.5, 12.5), 0, clampf(g.z, -21.5, -4.0))
		var d: Vector3 = Basis(Vector3.UP, -f.cmd_yaw) * (_goal[f] - f.global_position)
		f.cmd_move = Vector2(d.x, -d.z).limit_length(1.0) * (0.0 if Vector2(d.x, d.z).length() < 0.3 else 1.0)
