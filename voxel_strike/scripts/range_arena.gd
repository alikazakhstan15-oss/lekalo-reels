class_name RangeArena extends Arena
## Полигон: мишени, разбор очереди, настройка без выхода из сцены, поединок с одним ботом.
signal match_requested
const SERIES_GAP := 0.45
var start_weapon := "rif"
var analysis := true
var _targets: Array[Fighter] = []
var _mover: Fighter
var _mdir := 1.0
var _regen: Dictionary = {}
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
	player = add_fighter(0, tr("Ты"), false, 11)
	player.spawn(Vector3(0, 0, 0), 0.0)
	player.give("shtrih")
	if start_weapon != "shtrih": player.give(start_weapon)
	for w in player.weapons:
		if w: w.infinite_reserve = true
	set_player(player)
	player.fired.connect(_on_shot)
	player.weapon_event.connect(func(e: Dictionary) -> void: if e.type == "reload_start": _close_series())
	for i in 3: _add_target(Vector3(-11.5 + i * 2.2, 0, -11.0 - (i % 2) * 1.5))
	_mover = _add_target(Vector3(9, 0, -13))
	refresh_allies()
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

func _add_target(pos: Vector3) -> Fighter:
	var f := add_fighter(1, "", true, 5)
	f.invulnerable = true
	f.spawn(pos, PI)
	f.cmd_yaw = PI
	_targets.append(f)
	return f

func _build_ui() -> void:
	var root := ui_root()
	var bar := Ui.hbox(8)
	root.add_child(bar)
	bar.position = Vector2(Ui.safe(root).x, 10)
	bar.add_child(Ui.button("Меню", _open_menu, false, 18, 46))
	bar.add_child(Ui.button("Сбросить следы", clear_all, false, 18, 46))
	bar.add_child(Ui.button("Сменить оружие", next_weapon, false, 18, 46))
	bar.add_child(Ui.button("Настроить прицел", toggle_side, false, 18, 46))
	var an: Button
	an = Ui.button("Разбор очереди", func() -> void:
		analysis = not analysis
		Ui.mark_selected(an, analysis)
		if not analysis: clear_series(), false, 18, 46)
	bar.add_child(an)
	Ui.mark_selected(an, true)
	bar.add_child(Ui.button("Матч с ботами", func() -> void: match_requested.emit(), true, 19, 46))
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Color(Ui.GRAPHITE, 0.72), 14))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pc)
	pc.position = Vector2(Ui.safe(root).x, 66)
	_info_box = pc
	var pv := Ui.vbox(4)
	pc.add_child(pv)
	_plot = SeriesPlot.new()
	pv.add_child(_plot)
	_panel_text = Ui.label("", 16)
	pv.add_child(_panel_text)
	_update_panel()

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
	var id := WeaponData.ORDER[_wi]
	rig.release_all()
	player.give(id)
	for w in player.weapons:
		if w: w.infinite_reserve = true
	clear_series()

func clear_all() -> void:
	_plot.clear()
	fx.clear_marks()
	clear_series()
	_old.visible_instance_count = 0

func clear_series() -> void:
	_series.clear()
	_closed = true
	if _plot: _plot.reset_current()
	for d in _dots: d.visible = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	_update_panel()

func _on_shot(shot: Dictionary, hit: Dictionary) -> void:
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
	(_panel_text.get_parent().get_parent() as Control).visible = analysis
	if _series.is_empty():
		_panel_text.text = tr("Разбор очереди\nСделай серию и отпусти огонь")
		return
	var hits := _series.filter(func(s: Dictionary) -> bool: return s.hit).size()
	_panel_text.text = tr("Серия: %.2f с\nПо мишени: %d из %d\nСкорость в начале: %.1f") % [_series.back().time - _series[0].time, hits, _series.size(), _series[0].speed]

func _physics_process(dt: float) -> void:
	_t += dt
	if not _closed and not player.weapon().held and _t - _last > 0.12 and not player.weapon().pending: _close_series()
	elif not _closed and _t - _last > SERIES_GAP: _close_series()
	# движущаяся цель ходит вдоль рельса теми же командами, что и персонажи
	if _mover.global_position.x > 11.5: _mdir = -1.0
	elif _mover.global_position.x < 5.8: _mdir = 1.0
	_mover.cmd_yaw = PI
	_mover.cmd_move = Vector2(-_mdir * 0.62, 0)
	for l in _numbers:
		if l.visible:
			var t: float = l.get_meta("t", 0.0) - dt
			l.set_meta("t", t)
			l.global_position.y += dt * 0.6
			if t <= 0.0: l.visible = false
