extends Node3D
## Главное меню: живая сцена на карте, матч, арсенал, настройки, статистика.
var ui: Control
var page: Control
var env: Environment
var key: SpotLight3D
var fill: OmniLight3D
var squad := []
var cam: Camera3D
var hero: Body
var gun: Node3D
var gun_id := "varan"
var t := 0.0
var cur := "home"
var preview := -1

func _ready() -> void:
	_stage(); _pic()
	cam = Camera3D.new(); add_child(cam); cam.fov = 26; cam.current = true
	_hero(); _gun_work()
	var cl := CanvasLayer.new(); add_child(cl); ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.theme = UI.theme(); cl.add_child(ui)
	Sfx.loop("music", -14); home()

## Тёмная сцена: стена со световыми штрихами, дождь, контровой свет
func _stage() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.008, .012, .02); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.45, .6, .85); env.ambient_light_energy = .16
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 1.4
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sh: Shader = load("res://assets/menu_bg.gdshader")
	for q in [[-2.6, Vector2(16, 7), 0.0], [2.0, Vector2(5, 3.4), 1.0]]:       # дальняя стена и дождь перед бойцами
		var mi := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = q[1]; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("rain", q[2]); m.render_priority = int(q[2]); qm.material = m; mi.mesh = qm; mi.position = Vector3(0, 1.5, q[0]); mi.cast_shadow = 0; add_child(mi)
	key = SpotLight3D.new(); _spot(key, Vector3(1.6, 2.6, 3.0), Vector3(.45, 1.45, 0), Color(1, .9, .78), 5.0, 32); key.shadow_enabled = true; key.shadow_blur = 1.5
	_spot(SpotLight3D.new(), Vector3(-1.9, 2.6, -1.9), Vector3(.1, 1.4, .1), Color(.45, .72, 1), 13, 46); _spot(SpotLight3D.new(), Vector3(2.7, 2.3, -1.7), Vector3(.7, 1.4, .1), Color(1, .72, .42), 13, 46)
	fill = OmniLight3D.new(); fill.position = Vector3(-1.2, 1.2, 2.6); fill.light_color = Color(.4, .6, .9); fill.light_energy = .55; fill.omni_range = 7; add_child(fill)
func _spot(l: SpotLight3D, p: Vector3, to: Vector3, c: Color, e: float, ang: float) -> void:
	add_child(l); l.look_at_from_position(p, to); l.light_color = c; l.light_energy = e; l.spot_range = 9; l.spot_angle = ang; l.spot_attenuation = .8

## Три бойца: впереди — в твоей экипировке, двое позади
func _hero() -> void:
	for q in [[0, 1, Vector3(.32, 0, .45), .06, ""], [1, 0, Vector3(-.13, 0, -.45), .45, "bars"], [0, 0, Vector3(.98, 0, -.35), -.42, "grifon"]]:
		var b := Body.new(); add_child(b); b.setup(q[0], q[1]); b.position = q[2]; b.rotation.y = PI + q[3]; squad.append([b, PI + q[3]]); b.rig.ready_ = 1.0; b.set_process(false)
		b.set_gun(q[4] if q[4] != "" else gun_id, Game.skins.get(q[4] if q[4] != "" else gun_id, 0)); b.vis.queue_free(); b.vis = null
	hero = squad[0][0]

func _pic() -> void:
	env.adjustment_enabled = true; env.adjustment_brightness = Game.cfg.gamma; env.adjustment_contrast = Game.cfg.contrast; env.adjustment_saturation = Game.cfg.sat

func _process(dt: float) -> void:
	t += dt; var ars := cur == "arsenal"
	for i in squad.size():
		var b: Body = squad[i][0]; b.visible = cur == "home"; if not b.visible: continue
		b.rotation.y = squad[i][1] + sin(t * .35 + i * 2.1) * .05; b.update(Vector2.ZERO, sin(t * .5 + i) * .03, 0, dt); b.rig.active = true
	var sway := Vector3(sin(t * .23) * .05, sin(t * .31) * .025, 0)
	cam.position = Vector3(0, 1.50, 3.3) + sway if not ars else Vector3(0, 1.5, 4.0); cam.look_at(Vector3(0, 1.44, 0) if not ars else Vector3(0, 1.36, 0))
	if gun: gun.position = Vector3(.32, 1.62, .9); gun.rotation = Vector3(.12, -PI/2 + sin(t * .7) * .5, 0)

func _page(n: String) -> void:
	cur = n
	if page: page.queue_free()
	if gun and n != "arsenal": gun.queue_free(); gun = null
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); page.mouse_filter = 2; ui.add_child(page)

func _box(p: Vector2, sz: Vector2, panel := false) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	if panel: var pc := PanelContainer.new(); pc.position = p; pc.size = sz; pc.custom_minimum_size = sz; page.add_child(pc); pc.add_child(v)
	else: v.position = p; v.size = sz; v.custom_minimum_size.x = sz.x; page.add_child(v)
	return v

const DK := Color(.035, .05, .07, .86)
const LN := Color(.55, .7, .82, .22)
func _tile(p: Vector2, sz: Vector2, cb: Callable, paint: Callable) -> Button:
	var b := UI.btn("", cb, 18, sz); page.add_child(b); b.position = p; b.size = sz
	b.add_theme_stylebox_override("normal", UI.sb(DK, 0, 1, LN)); b.add_theme_stylebox_override("hover", UI.sb(Color(.08, .12, .16, .92), 0, 1, UI.BLUE)); b.add_theme_stylebox_override("pressed", UI.sb(Color(.12, .2, .26, .95), 0, 2, UI.BLUE)); b.draw.connect(func(): paint.call(b)); return b
func _txt(c: CanvasItem, p: Vector2, s: String, fs: int, col := Color.WHITE, al := 0, w := -1.0, head := true) -> void: c.draw_string(UI.head if head else ui.get_theme_default_font(), p, s, al, w, fs, col)

## Верхняя полоса: название, вкладки, отряд, ранг, уровень, валюта, настройки
func _top() -> void:
	var W := ui.size.x; var tb := HBoxContainer.new(); tb.position = Vector2(56, 26); tb.add_theme_constant_override("separation", 26); page.add_child(tb)
	var logo := Control.new(); logo.custom_minimum_size = Vector2(184, 46); tb.add_child(logo); logo.draw.connect(func():
		_txt(logo, Vector2(0, 34), "VANTA", 31); var x := UI.head.get_string_size("VANTA", 0, -1, 31).x + 7; logo.draw_rect(Rect2(x, 6, 2, 32), UI.BLUE); _txt(logo, Vector2(x + 9, 34), "STRIKE", 31, UI.BLUE); logo.draw_rect(Rect2(0, 47, 184, 2), Color.WHITE))
	var un: int = Game.level() - Game.stats.claimed
	for q in [["ИГРАТЬ", play], ["АРСЕНАЛ", arsenal], ["МАГАЗИН", shop], ["НАГРАДЫ", path]]:
		var b := UI.btn(q[0], q[1], 24, Vector2(0, 46)); b.add_theme_font_override("font", UI.head); for st in ["normal","hover","pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(0,0,0,0), 0, 0, Color(), 2))
		b.add_theme_color_override("font_color", Color(.72,.78,.84)); b.add_theme_color_override("font_pressed_color", UI.BLUE); tb.add_child(b)
		if q[0] == "НАГРАДЫ" and un > 0: b.draw.connect(func(): b.draw_circle(Vector2(b.size.x + 6, 12), 10, UI.ACC); _txt(b, Vector2(b.size.x - 4, 18), str(un), 15, Color(.1,.07,.02), 1, 20))
	_tile(Vector2(W - 548, 24), Vector2(248, 50), net, func(b: Button):
		for i in 4: var r := Rect2(8 + i * 41, 8, 34, 34); b.draw_rect(r, Color(.6,.7,.8,.35), false, 1); var c := r.get_center(); b.draw_line(c - Vector2(6,0), c + Vector2(6,0), Color(.8,.86,.92), 1.5); b.draw_line(c - Vector2(0,6), c + Vector2(0,6), Color(.8,.86,.92), 1.5)
		b.draw_line(Vector2(173, 8), Vector2(173, 42), LN, 1); badge(b, Vector2(210, 25), 19, Game.rank_i()))
	var lv := Control.new(); lv.position = Vector2(W - 286, 22); lv.mouse_filter = 2; page.add_child(lv); lv.draw.connect(func():
		var p := PackedVector2Array(); for i in 7: p.append(Vector2(27, 25) + Vector2(sin(TAU * i / 6), cos(TAU * i / 6)) * 24)
		lv.draw_colored_polygon(p.slice(0, 6), Color(.07,.1,.13,.9)); lv.draw_polyline(p, Color(.7,.8,.88,.7), 1.5, true); _txt(lv, Vector2(0, 33), str(Game.level()), 21, Color.WHITE, 1, 54)
		var a := float(Game.stats.xp - Game.xp_for(Game.level())) / maxf(1, Game.xp_for(Game.level() + 1) - Game.xp_for(Game.level())); lv.draw_rect(Rect2(3, 53, 48, 3), Color(1,1,1,.18)); lv.draw_rect(Rect2(3, 53, 48 * a, 3), Color.WHITE))
	var cn := Control.new(); cn.position = Vector2(W - 218, 22); cn.mouse_filter = 2; page.add_child(cn); cn.draw.connect(func():
		cn.draw_circle(Vector2(9, 15), 8, UI.ACC); cn.draw_circle(Vector2(9, 15), 4, Color(.45,.25,.04)); _txt(cn, Vector2(26, 22), str(Game.stats.coins), 20, UI.ACC)
		cn.draw_rect(Rect2(2, 32, 15, 12), Color(.55,.72,.85)); cn.draw_rect(Rect2(2, 36, 15, 2), DK); _txt(cn, Vector2(26, 45), "%d ящ." % (Game.stats.case0 + Game.stats.case1 + Game.stats.case2), 18, Color(.72,.8,.88)))
	_tile(Vector2(W - 106, 24), Vector2(50, 50), settings, func(b: Button):
		var c := Vector2(25, 25); b.draw_arc(c, 8, 0, TAU, 24, Color.WHITE, 4, true)
		for i in 8: var o := Vector2(cos(TAU * i / 8), sin(TAU * i / 8)); b.draw_line(c + o * 9, c + o * 14, Color.WHITE, 4))

func home() -> void:
	if not hero.gun_id == gun_id: hero.set_gun(gun_id, Game.skins.get(gun_id, 0))
	_page("home"); _top(); var X := 56.0; var s := Game.stats; var L := Game.last
	var tt := UI.lbl("ГЛАВНАЯ", 44, Color.WHITE); tt.add_theme_font_override("font", UI.head); tt.position = Vector2(X, 116); page.add_child(tt); var gr := UI.lbl("С возвращением, " + Game.cfg.nick, 18, Color(.72,.79,.86)); gr.position = Vector2(X + 2, 176); page.add_child(gr)
	var main := _tile(Vector2(X, 226), Vector2(290, 82), func(): Game.start(L.duplicate()), func(b: Button): _txt(b, Vector2(0, 42), "В БОЙ", 31, Color.WHITE, 1, 290); _txt(b, Vector2(0, 66), "%s, %s" % [Game.MODES[L.mode].name, Game.MAPS[L.map].name], 16, Color(.9,.97,1), 1, 290, false))
	main.add_theme_stylebox_override("normal", UI.sb(UI.BLUE.darkened(.12), 0, 2, Color(.82,.95,1))); main.add_theme_stylebox_override("hover", UI.sb(UI.BLUE, 0, 2, Color.WHITE)); main.add_theme_stylebox_override("pressed", UI.sb(UI.BLUE.lightened(.2), 0, 2, Color.WHITE))
	_tile(Vector2(X + 296, 226), Vector2(84, 82), play, func(b: Button): b.draw_rect(Rect2(0, 0, 5, 82), UI.BLUE); b.draw_line(Vector2(26, 41), Vector2(58, 41), Color.WHITE, 2.5); b.draw_polyline([Vector2(47, 30), Vector2(59, 41), Vector2(47, 52)], Color.WHITE, 2.5, true))
	var a := float(s.xp - Game.xp_for(Game.level())) / maxf(1, Game.xp_for(Game.level() + 1) - Game.xp_for(Game.level())); var cs: int = s.case0 + s.case1 + s.case2
	_tile(Vector2(X, 316), Vector2(187, 76), path, func(b: Button): b.draw_arc(Vector2(40, 38), 24, 0, TAU, 40, Color(1,1,1,.16), 3, true); b.draw_arc(Vector2(40, 38), 24, -PI/2, -PI/2 + TAU * a, 40, Color.WHITE, 3, true); badge(b, Vector2(40, 38), 13, 5); b.draw_line(Vector2(78, 18), Vector2(78, 58), LN, 1); _txt(b, Vector2(92, 37), "%d%%" % (a * 100), 25); _txt(b, Vector2(92, 57), "до уровня %d" % (Game.level() + 1), 13, Color(.7,.77,.84), 0, -1, false))
	_tile(Vector2(X + 193, 316), Vector2(187, 76), shop, func(b: Button): b.draw_rect(Rect2(18, 20, 36, 36), UI.ACC, false, 2); b.draw_rect(Rect2(18, 32, 36, 2), UI.ACC); b.draw_rect(Rect2(32, 28, 8, 10), UI.ACC); b.draw_colored_polygon([Vector2(72,38),Vector2(88,20),Vector2(168,20),Vector2(168,56),Vector2(88,56)], UI.ACC); _txt(b, Vector2(84, 46), "×%d ящ." % cs, 21, Color(.1,.07,.02), 1, 80))
	_tile(Vector2(X, 398), Vector2(187, 76), stats, func(b: Button):
		var c := UI.ACC; b.draw_polyline([Vector2(28,22),Vector2(30,40),Vector2(40,48),Vector2(50,40),Vector2(52,22),Vector2(28,22)], c, 2.5, true); b.draw_line(Vector2(40,48), Vector2(40,56), c, 2.5); b.draw_line(Vector2(30,57), Vector2(50,57), c, 2.5); b.draw_arc(Vector2(27,30), 6, PI/2, PI*1.5, 10, c, 2); b.draw_arc(Vector2(53,30), 6, -PI/2, PI/2, 10, c, 2)
		b.draw_line(Vector2(78, 18), Vector2(78, 58), LN, 1); _txt(b, Vector2(92, 37), Game.RANKS[Game.rank_i()][1], 19, Color.WHITE, 0, 90); _txt(b, Vector2(92, 57), "рейтинг %d" % s.mmr, 13, Color(.7,.77,.84), 0, -1, false))
	_tile(Vector2(X + 193, 398), Vector2(187, 76), clips, func(b: Button): b.draw_circle(Vector2(36, 38), 18, Color(1,1,1,.12)); b.draw_colored_polygon([Vector2(31,28),Vector2(31,48),Vector2(47,38)], Color.WHITE); _txt(b, Vector2(66, 45), "ХАЙЛАЙТЫ", 21))
	var nt := _tile(Vector2(X, 480), Vector2(380, 118), net, func(b: Button):
		for i in 9: b.draw_line(Vector2(i * 46 - 20, 118), Vector2(i * 46 + 50, 0), Color(.5,.7,.85,.06), 10)
		b.draw_rect(Rect2(24, 27, 64, 64), Color.WHITE, false, 2); b.draw_line(Vector2(44, 59), Vector2(68, 59), Color.WHITE, 3); b.draw_line(Vector2(56, 47), Vector2(56, 71), Color.WHITE, 3); _txt(b, Vector2(108, 56), "ИГРАТЬ С ДРУЗЬЯМИ", 24); _txt(b, Vector2(108, 82), "Вместе или друг против друга, по Wi-Fi", 13, Color(.7,.77,.84), 0, -1, false))
	nt.clip_contents = true
	_tile(Vector2(X, 604), Vector2(187, 54), func(): Game.start({"mode":"range","map":"hangar","diff":1}), func(b: Button): _txt(b, Vector2(0, 35), "ТРЕНИРОВКА", 20, Color.WHITE, 1, 187))
	_tile(Vector2(X + 193, 604), Vector2(187, 54), credits, func(b: Button): _txt(b, Vector2(0, 35), "ОБ ИГРЕ", 20, Color.WHITE, 1, 187))
	if Game.notice != "": toast(Game.notice); Game.notice = ""
	if Game.open_page != "": var p := Game.open_page; Game.open_page = ""; call(p)

func credits() -> void:
	_page("credits"); var v := _box(Vector2(40, 26), Vector2(860, 0), true); _back(v, "Об игре")
	for q in ["VANTA STRIKE. Самостоятельная игра, не связана с Valve и Ubisoft.", "Бойцы: Ravok, mshaheerz, CC BY 4.0. Перекрашены, анимации заменены.", "Оружие: Sint 3D Arsenal, Sint.fyi, CC BY 4.0. Добавлены раскраски.", "Анимации бойцов: Mixamo (Adobe).", "Предметы и текстуры: Poly Haven, CC0.", "Шрифт: Oswald, SIL Open Font License 1.1.", "Лицензия CC BY 4.0: creativecommons.org/licenses/by/4.0", "Движок: Godot Engine, лицензия MIT."]: var l := UI.lbl(q, 19); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)

static func badge(c: CanvasItem, o: Vector2, r: float, i: int) -> void:
	var col: Color = [Color(.5,.53,.57), Color(.72,.47,.3), Color(.72,.47,.3), Color(.75,.8,.86), Color(.75,.8,.86), Color(.95,.75,.3), Color(.95,.75,.3), Color(.45,.8,1), Color(1,.4,.6)][i]; var p := PackedVector2Array()
	for q in [Vector2(0,-1),Vector2(.85,-.6),Vector2(.8,.3),Vector2(0,1),Vector2(-.8,.3),Vector2(-.85,-.6)]: p.append(o + q * r)
	c.draw_colored_polygon(p, col.darkened(.55)); p.append(p[0]); c.draw_polyline(p, col, 3, true)
	for k in 1 + i % 3: var y := o.y + 7 - k * 9; c.draw_polyline([Vector2(o.x - 11, y + 6), Vector2(o.x, y - 2), Vector2(o.x + 11, y + 6)], col, 3.5, true)

func _wallet() -> void:
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UI.sb(UI.BG, 24, 0, Color(), 16)); page.add_child(pc); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); pc.add_child(h); var c := Control.new(); c.custom_minimum_size = Vector2(26, 26)
	c.draw.connect(func(): c.draw_circle(Vector2(13,14), 12, Color(.7,.42,.08)); c.draw_circle(Vector2(13,13), 11, UI.ACC); c.draw_arc(Vector2(13,13), 7.5, 0, TAU, 24, Color(.6,.35,.05), 2, true); c.draw_rect(Rect2(11.5,8,3,10), Color(.6,.35,.05))); h.add_child(c); h.add_child(UI.lbl("%d" % Game.stats.coins, 22)); pc.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24); pc.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func toast(t: String) -> void:
	var l := PanelContainer.new(); l.add_child(UI.lbl(t, 20)); ui.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.grow_vertical = Control.GROW_DIRECTION_BEGIN; l.mouse_filter = 2
	var tw := l.create_tween(); tw.tween_interval(2.6); tw.tween_property(l, "modulate:a", 0.0, .4); tw.tween_callback(l.queue_free)

## Портреты оружия в раскраске: рисуются по одному за кадр и запоминаются
static var gun_tx := {}
var gun_q := []
var wait_cards := []
var gv: SubViewport
func _gun_tex(id: String, i: int):
	var k := "%s:%d" % [id, i]
	if gun_tx.has(k): return gun_tx[k]
	if not k in gun_q: gun_q.append(k)
	return null
func _gun_work() -> void:
	gv = Case3D.stage(Vector2i(400, 180)); gv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(gv); var cm: Camera3D = gv.get_node("Cam"); cm.projection = Camera3D.PROJECTION_ORTHOGONAL; cm.rotation = Vector3.ZERO
	while is_inside_tree():
		if gun_q.is_empty(): await get_tree().process_frame; continue
		var k: String = gun_q[0]; var a := k.split(":"); var g := Weapons.make_model(a[0], int(a[1])); gv.add_child(g); g.rotation = Vector3(0, -PI/2 - .28, 0); var ac := []; Weapons._bounds(g, Transform3D(), ac); var b: AABB = ac[0]
		for q in ac: b = b.merge(q)
		cm.position = Vector3(b.get_center().x, b.get_center().y, 5); cm.size = maxf(b.size.y * 1.12, b.size.x * 1.06 * .45); gv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
		var im := gv.get_texture().get_image(); gun_tx[k] = ImageTexture.create_from_image(im); g.free(); gun_q.erase(k)
		for c in wait_cards:
			if is_instance_valid(c): c.queue_redraw()
		wait_cards.clear()

## Карточка раскраски: цвет узора, силуэт, редкость
func card(id: String, i: int, sz: Vector2, sub := "") -> Control:
	var s: Dictionary = Weapons.SKINS[i]; var c := Control.new(); c.custom_minimum_size = sz; c.mouse_filter = 2; var f := ui.get_theme_default_font(); var rc: Color = Weapons.RCOL[s.r]
	c.draw.connect(func():
		c.draw_style_box(UI.sb(Color(.1,.12,.155).lerp(rc, .13), 8, 0, Color(), 0), Rect2(Vector2.ZERO, sz)); c.draw_rect(Rect2(0, sz.y - 4, sz.x, 4), rc)
		var tx = _gun_tex(id, i)
		if tx: c.draw_texture_rect(tx, _fit(Rect2(6, 6, sz.x - 12, sz.y - 54)), false)
		else: c.draw_texture_rect(Weapons.icon(id), _fit(Rect2(12, 10, sz.x - 24, sz.y - 66)), false, Color(1,1,1,.25)); wait_cards.append(c)
		c.draw_string(f, Vector2(10, sz.y - 34), Weapons.D[id].name, 0, sz.x - 20, 15, Color(.75,.8,.87)); c.draw_string(f, Vector2(10, sz.y - 14), s.name if sub == "" else sub, 0, sz.x - 20, 16, Color.WHITE)); return c
func _fit(r: Rect2) -> Rect2: var h := minf(r.size.y, r.size.x * .45); var w := h / .45; return Rect2(r.get_center() - Vector2(w, h) / 2, Vector2(w, h))
var case_tx := {}
## Кадр 3D-кейса для карточек: рисуется один раз
func _case_tex(i: int) -> Texture2D:
	if not case_tx.has(i):
		var vp = Case3D.stage(Vector2i(460, 288)); add_child(vp); var cs = Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.5; vp.get_node("Cam").position = Vector3(0, 1.15, 3.05); vp.get_node("Cam").rotation.x = -.29; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; case_tx[i] = vp.get_texture()
	return case_tx[i]
func _case_draw(c: Control, sz: Vector2, i: int) -> void:
	var h := minf(100, sz.y - 6); c.draw_texture_rect(_case_tex(i), Rect2(sz.x/2 - h * .8, 0, h * 1.6, h), false)
## Живой кейс, который крутится в магазине
func _case_live(i: int, sz: Vector2) -> Control:
	var b := SubViewportContainer.new(); b.custom_minimum_size = sz; b.stretch = true; b.mouse_filter = 2; b.size_flags_horizontal = 3; var vp = Case3D.stage(Vector2i(sz)); b.add_child(vp); var cs = Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.5
	vp.get_node("Cam").position = Vector3(0, 1.0, 2.75); vp.get_node("Cam").rotation.x = -.26; var tw = cs.create_tween().set_loops(); tw.tween_property(cs, "rotation:y", .5, 3.2).set_trans(Tween.TRANS_SINE); tw.tween_property(cs, "rotation:y", -.5, 3.2).set_trans(Tween.TRANS_SINE); return b

func shop() -> void:
	_page("shop"); var W := ui.size.x; var v := _box(Vector2(40, 26), Vector2(W - 80, 668), true); _back(v, "Магазин"); _wallet()
	v.add_child(UI.lbl("Ящики. Жетоны дают только за матчи и уровни, купить их за деньги нельзя", 16, Color(.7,.75,.82))); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	for i in 3:
		var c: Dictionary = Weapons.CASES[i]; var x := VBoxContainer.new(); x.size_flags_horizontal = 3; h.add_child(x); x.add_child(_case_live(i, Vector2(260, 128)))
		var n: int = Game.stats["case%d" % i]; var t := UI.lbl("%s, у тебя: %d" % [c.name, n], 18); t.horizontal_alignment = 1; x.add_child(t); var od := []
		for q in 5:
			if c.odds[q] > 0: od.append("%s %s%%" % [Weapons.RARITY[q].to_lower(), str(snappedf(c.odds[q] * 100, .1)).trim_suffix(".0")])
		var ol := UI.lbl(", ".join(od), 13, Color(.7,.75,.82)); ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ol.horizontal_alignment = 1; ol.custom_minimum_size.y = 40; x.add_child(ol)
		var b := UI.primary("Открыть", func(): open_case(i), 18, Vector2(0, 46)) if n > 0 else UI.btn("Купить за %d" % c.price, func(): Game.stats.coins -= c.price; Game.stats["case%d" % i] += 1; Game.save(); Sfx.ui("buy"); shop(), 18, Vector2(0, 46)); b.disabled = n == 0 and Game.stats.coins < c.price; x.add_child(b)
	v.add_child(UI.lbl("Витрина дня", 20, UI.ACC)); var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 10); v.add_child(g); var r := RandomNumberGenerator.new(); r.seed = hash(Time.get_date_string_from_system()); var ids: Array = Weapons.ORDER + ["knife"]
	for k in 6:
		var id: String = ids[r.randi() % ids.size()]; var sk := r.randi_range(1, Weapons.SKINS.size() - 1); var pr: int = Weapons.RPRICE[Weapons.SKINS[sk].r]; var x := VBoxContainer.new(); g.add_child(x); x.add_child(card(id, sk, Vector2((W - 180) / 6, 150))); var own: bool = Game.has(id, sk)
		x.add_child(UI.btn("Посмотреть", func(): gun_id = id; preview = sk; arsenal(), 15, Vector2(0, 38)))
		var b := UI.btn("Куплено" if own else str(pr), func(): Game.stats.coins -= pr; Game.grant(id, sk); Game.skins[id] = sk; Game.save(); Sfx.ui("buy"); shop(); toast("%s «%s» надето" % [Weapons.D[id].name, Weapons.SKINS[sk].name]), 17, Vector2(0, 42)); b.disabled = own or Game.stats.coins < pr; x.add_child(b)

func open_case(i: int) -> void:
	if Game.stats["case%d" % i] < 1: return
	Game.stats["case%d" % i] -= 1; var win := Weapons.roll(i); var back := Game.grant(win[0], win[1])      # результат сохранён до анимации
	var ov := ColorRect.new(); ov.color = Color(.03,.04,.06,.95); ov.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(ov); var S := ui.size
	var t := UI.lbl(Weapons.CASES[i].name, 30); t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); t.offset_top = 90; t.horizontal_alignment = 1; ov.add_child(t)
	# кейс падает, защёлки отщёлкиваются, крышка открывается
	var rc: Color = Weapons.RCOL[Weapons.SKINS[win[1]].r]; var vc := SubViewportContainer.new(); vc.stretch = true; vc.mouse_filter = 2; vc.position = Vector2(S.x/2 - 480, 20); vc.size = Vector2(960, 540); ov.add_child(vc); var vp = Case3D.stage(Vector2i(960, 540)); vc.add_child(vp); var cs = Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.35; cs.position.y = 2.2; vp.get_node("Cam").position = Vector3(0, 1.45, 4.3); vp.get_node("Cam").rotation.x = -.21
	var c1 = cs.create_tween(); c1.tween_property(cs, "position:y", 0.0, .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); c1.tween_callback(func(): Sfx.ui("land", -2)); c1.tween_interval(.35); c1.tween_callback(func(): Sfx.ui("reload_in", -2); cs.open(Weapons.RCOL[0].lerp(Color(1,.9,.6), .5))); c1.tween_interval(.9); await c1.finished
	if not is_instance_valid(ov): return
	var up := vc.create_tween().set_parallel(); up.tween_property(vc, "position:y", -90.0, .35); up.tween_property(vc, "scale", Vector2.ONE * .8, .35); up.tween_property(vc, "position:x", S.x/2 - 384, .35)
	var clip := Control.new(); clip.clip_contents = true; clip.position = Vector2(60, S.y/2 + 10); clip.size = Vector2(S.x - 120, 190); ov.add_child(clip); var strip := Control.new(); clip.add_child(strip); var cw := 206.0
	for k in 40: var q: Array = win if k == 34 else Weapons.roll(i); var c := card(q[0], q[1], Vector2(196, 180)); c.position = Vector2(k * cw, 5); strip.add_child(c)
	var mk := ColorRect.new(); mk.color = UI.ACC; mk.size = Vector2(4, 210); mk.position = Vector2(S.x/2 - 2, S.y/2); ov.add_child(mk)
	var end := -(34 * cw + 98 - clip.size.x / 2) + randf_range(-70, 70); var last := [0]
	var tw := ov.create_tween(); tw.tween_method(func(x: float): strip.position.x = x; var n := int((clip.size.x/2 - x) / cw); if n != last[0]: last[0] = n; Sfx.ui("ui", -8, 1.2), 0.0, end, 5.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_instance_valid(ov): return
	var s: Dictionary = Weapons.SKINS[win[1]]; Sfx.ui("win" if s.r >= 2 else "round", -4)
	clip.queue_free(); mk.queue_free(); cs.glow.light_color = rc; (cs.core.mesh.material as StandardMaterial3D).emission = rc; vc.position = Vector2(S.x/2 - 480, 20); vc.scale = Vector2.ONE
	var gm := Weapons.make_model(win[0], win[1]); vp.add_child(gm); gm.position = Vector3(0, .35, 0); gm.scale = Vector3.ONE * .4; var gs := minf(1.35 / Weapons.D[win[0]].len, 3.2); gm.rotation.y = -PI/2; var gt := gm.create_tween().set_parallel(); gm.position.z = .55; gt.tween_property(gm, "position:y", .82, .8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); gt.tween_property(gm, "scale", Vector3.ONE * gs, .8); gt.tween_property(gm, "rotation:y", -PI/2 + TAU, 7.0)
	var x := VBoxContainer.new(); x.add_theme_constant_override("separation", 10); ov.add_child(x); x.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30); x.grow_horizontal = Control.GROW_DIRECTION_BOTH; x.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var l := UI.lbl("%s «%s»" % [Weapons.D[win[0]].name, s.name], 32, Weapons.RCOL[s.r]); l.horizontal_alignment = 1; x.add_child(l); var l2 := UI.lbl(Weapons.RARITY[s.r] + (". Уже есть, возвращено %d жетонов" % back if back else ""), 18); l2.horizontal_alignment = 1; x.add_child(l2)
	var h := HBoxContainer.new(); h.alignment = 1; h.add_theme_constant_override("separation", 12); x.add_child(h); h.add_child(UI.btn("Надеть", func(): Game.skins[win[0]] = win[1]; Game.save(); gun_id = win[0]; ov.queue_free(); arsenal(), 20, Vector2(180, 54))); h.add_child(UI.primary("Дальше", func(): ov.queue_free(); shop(), 20, Vector2(180, 54)))

func path() -> void:
	_page("path"); var W := ui.size.x; var v := _box(Vector2(40, 26), Vector2(W - 80, 668), true); _back(v, "Путь бойца, уровень %d" % Game.level()); _wallet(); v.add_child(UI.lbl("Награда за каждый уровень. Опыт: %d из %d" % [Game.stats.xp, Game.xp_for(Game.level() + 1)], 17, Color(.7,.75,.82)))
	var sc := ScrollContainer.new(); sc.size_flags_vertical = 3; sc.horizontal_scroll_mode = 0; v.add_child(sc); var g := GridContainer.new(); g.columns = 5; g.size_flags_horizontal = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 14); sc.add_child(g); var cw := (W - 180) / 5.0
	for l in range(2, 42):
		var r := Game.reward(l); var x := VBoxContainer.new(); g.add_child(x); var got: bool = l <= Game.stats.claimed; var c: Control
		x.add_child(UI.lbl("Уровень %d" % l, 16, UI.ACC if l <= Game.level() else Color(.6,.65,.72)))
		if r[0] == "skin": c = card(r[1], r[2], Vector2(cw, 128))
		else:
			c = Control.new(); c.custom_minimum_size = Vector2(cw, 128); c.mouse_filter = 2; var f := ui.get_theme_default_font()
			c.draw.connect(_reward_draw.bind(c, r, cw, f))
		c.modulate.a = .45 if got else 1.0; x.add_child(c)
		var can: bool = l == Game.stats.claimed + 1 and l <= Game.level()
		var fn := func(): var bk := Game.claim(l); Sfx.ui("win", -8); path(); toast("Уже есть: возвращено %d жетонов" % bk if bk > 0 else "Награда за уровень %d получена" % l)
		var b := UI.primary("Забрать", fn, 16, Vector2(0, 40)) if can else UI.btn("Получено" if got else ("Сначала предыдущая" if l <= Game.level() else "Закрыто"), func(): pass, 15, Vector2(0, 40)); b.disabled = not can; x.add_child(b)

func _reward_draw(c: Control, r: Array, cw: float, f: Font) -> void:
	c.draw_style_box(UI.sb(Color(.12,.145,.185), 8, 0, Color(), 0), Rect2(0, 0, cw, 128))
	if r[0] == "case": _case_draw(c, Vector2(cw, 128), r[1])
	else: c.draw_circle(Vector2(cw/2, 50), 28, UI.ACC); c.draw_arc(Vector2(cw/2, 50), 20, 0, TAU, 30, Color(.6,.35,.05), 3, true)
	c.draw_string(f, Vector2(0, 114), "%d жетонов" % r[1] if r[0] == "coins" else "%s ×%d" % [Weapons.CASES[r[1]].name, r[2]], 1, cw, 15, Color.WHITE)

func clips() -> void:
	_page("clips"); var v := _box(Vector2(40, 26), Vector2(820, 668), true); _back(v, "Хайлайты"); v.add_child(UI.lbl("Игра сама сохраняет серии убийств, ножи, прострелы и победы в одиночку. Чтобы поделиться, включи запись экрана телефона", 15, Color(.7,.75,.82))); v.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sc := ScrollContainer.new(); sc.size_flags_vertical = 3; sc.horizontal_scroll_mode = 0; v.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = 3; l.add_theme_constant_override("separation", 8); sc.add_child(l); var any := false
	for f in Replay.files():
		var c := Replay.read(f)
		if c.is_empty(): continue
		any = true; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); l.add_child(h)
		var b := UI.btn("%s\n%s, %s, %s" % [c.title, c.nick, Game.MAPS[c.map].name, c.time], func(): Game.start({"mode": c.mode, "map": c.map, "clip": Replay.read(f)}), 18, Vector2(0, 66)); b.alignment = 0; b.size_flags_horizontal = 3; h.add_child(b); h.add_child(UI.btn("Удалить", func(): DirAccess.remove_absolute(Replay.DIR + "/" + f); clips(), 16, Vector2(100, 66)))
	if not any: l.add_child(UI.lbl("Пока пусто. Сделай двойное убийство, и клип появится здесь", 19))

var nmode := "bomb"
var nmap := "bazar"
func net() -> void:
	_page("net")
	if not Net.lobby_changed.is_connected(_net_upd): Net.lobby_changed.connect(_net_upd); Net.found_changed.connect(_net_upd); Net.failed.connect(func(w): toast(w); _net_upd())
	if not Net.on: Net.search()
	var W := ui.size.x; var v := _box(Vector2(40, 26), Vector2(W - 80, 668), true); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.add_child(UI.btn("Назад", func(): Net.leave(); Net.stop_search(); home(), 19, Vector2(110, 48))); h.add_child(UI.lbl("Игра с друзьями", 30)); v.add_child(h)
	if Net.on: _lobby(v); return
	v.add_child(UI.lbl("Все телефоны должны быть в одной сети Wi-Fi или подключены к точке доступа одного из вас. Можно играть вместе против ботов или друг против друга", 16, Color(.7,.75,.82))); v.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(UI.row("Режим", UI.opts(["Закладка","Командный","Каждый за себя","Гонка","Оборона"], ["bomb","tdm","ffa","race","waves"].find(nmode), func(i): nmode = ["bomb","tdm","ffa","race","waves"][i], 16))); v.add_child(UI.row("Карта", UI.opts(["Базар","Порт 17","Ангар"], ["bazar","port","hangar"].find(nmap), func(i): nmap = ["bazar","port","hangar"][i], 16))); v.add_child(UI.row("Сложность ботов", UI.opts(Game.DIFFS, Game.last.diff, func(i): Game.last.diff = i, 16)))
	v.add_child(UI.primary("Создать игру", func():
		if nmode == "bomb" and nmap == "hangar": nmap = "bazar"; toast("В Ангаре нет точек для заряда, выбран Базар")
		Net.stop_search(); Net.create({"mode": nmode, "map": nmap, "diff": Game.last.diff, "rounds": 7, "side": 0}); net(), 22, Vector2(0, 58)))
	v.add_child(UI.lbl("Найденные игры", 20, UI.ACC))
	if Net.found.is_empty(): v.add_child(UI.lbl("Ищу игры в сети…", 18, Color(.7,.75,.82)))
	for ip in Net.found: var f: Dictionary = Net.found[ip]; v.add_child(UI.btn("%s: %s, %s, игроков %d" % [f.name, Game.MODES[f.mode].name, Game.MAPS[f.map].name, f.n], func(): Net.join(ip); toast("Подключаюсь…"), 19, Vector2(0, 54)))
	var sp := Control.new(); sp.size_flags_vertical = 3; v.add_child(sp); var e := LineEdit.new(); e.placeholder_text = "Адрес друга, например 192.168.0.12"; e.text = ip_txt; e.custom_minimum_size.y = 48; e.size_flags_horizontal = 3; e.text_changed.connect(func(t): ip_txt = t); var q := HBoxContainer.new(); q.add_theme_constant_override("separation", 10); q.add_child(e); q.add_child(UI.btn("Подключиться", func(): Net.join(ip_txt.strip_edges()), 19, Vector2(190, 48))); v.add_child(q)
var ip_txt := ""
func _net_upd() -> void:
	if cur == "net" and (ui.get_viewport().gui_get_focus_owner() == null or Net.on): net()
func _lobby(v: VBoxContainer) -> void:
	if Net.lobby.is_empty(): v.add_child(UI.lbl("Подключаюсь…", 20)); return
	var o := Net.opts; v.add_child(UI.lbl("%s, %s, боты: %s" % [Game.MODES[o.mode].name, Game.MAPS[o.map].name, Game.DIFFS[o.diff]], 19, UI.ACC))
	if Net.host: v.add_child(UI.lbl("Адрес для подключения: " + Net.ips(), 17, Color(.7,.75,.82)))
	var teams: bool = o.mode in ["bomb","tdm"]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.size_flags_vertical = 3; v.add_child(h)
	for t in (2 if teams else 1):
		var c := VBoxContainer.new(); c.size_flags_horizontal = 3; h.add_child(c); c.add_child(UI.lbl(Game.TEAM_NAME[t] if teams else "Игроки", 21, Game.TEAM_COL[t] if teams else Color.WHITE)); var l := Net.lobby.keys().filter(func(id): return not teams or Net.lobby[id].team == t); l.sort_custom(func(a, b): return Net.lobby[a].mmr > Net.lobby[b].mmr)
		for id in l: var p: Dictionary = Net.lobby[id]; var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UI.sb(Color(.13,.155,.195), 8)); var r := HBoxContainer.new(); pc.add_child(r); var n := UI.lbl(p.nick + ("  (хост)" if id == 1 else ""), 19); n.size_flags_horizontal = 3; r.add_child(n); r.add_child(UI.lbl("%s, %d" % [p.rank, p.mmr], 17, UI.ACC)); c.add_child(pc)
		if teams and l.size() < 5: c.add_child(UI.lbl("Ботов: %d" % (5 - l.size()), 16, Color(.6,.65,.72)))
	if teams: v.add_child(UI.btn("Сменить команду", Net.swap_team, 20, Vector2(0, 54)))
	if Net.host: v.add_child(UI.primary("НАЧАТЬ", Net.launch, 26, Vector2(0, 64)))
	else: v.add_child(UI.lbl("Ждём, пока хост начнёт игру", 19))

func _back(v: VBoxContainer, title: String) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.add_child(UI.btn("Назад", func(): Game.save(); home(), 19, Vector2(110, 48))); h.add_child(UI.lbl(title, 30)); v.add_child(h); return h

func play() -> void:
	_page("play"); var W := ui.size.x; var L := Game.last; var v := _box(Vector2(40, 26), Vector2(W - 80, 668), true); _back(v, "Новый матч")
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g); var bg := ButtonGroup.new()
	for k in Game.MODES:
		var b := UI.btn("", func(): L.mode = k; play(), 18, Vector2(0, 104)); b.toggle_mode = true; b.button_group = bg; b.button_pressed = L.mode == k; b.size_flags_horizontal = 3; g.add_child(b); b.clip_contents = true
		var on: bool = L.mode == k; var x := VBoxContainer.new(); x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.offset_left = 14; x.offset_right = -14; x.offset_top = 8; x.mouse_filter = 2; b.add_child(x); x.add_child(UI.lbl(Game.MODES[k].name, 21, Color(.08,.07,.05) if on else Color.WHITE)); var d := UI.lbl(Game.MODES[k].desc, 14, Color(.2,.14,.06) if on else Color(.7,.75,.82)); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 200; x.add_child(d)
	if L.mode == "bomb" and L.map == "hangar": L.map = "bazar"
	var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 10); v.add_child(mh); var mg := ButtonGroup.new()
	for k in Game.MAPS:
		var b := UI.btn("", func(): L.map = k; play(), 18, Vector2(0, 132)); b.toggle_mode = true; b.button_group = mg; b.button_pressed = L.map == k; b.size_flags_horizontal = 3; b.disabled = k == "hangar" and L.mode == "bomb"; mh.add_child(b)
		var on: bool = L.map == k; var x := HBoxContainer.new(); x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.offset_left = 12; x.offset_top = 10; x.offset_bottom = -10; x.offset_right = -12; x.add_theme_constant_override("separation", 12); x.mouse_filter = 2; b.add_child(x)
		var tr := TextureRect.new(); tr.texture = _mini(k); tr.custom_minimum_size = Vector2(128, 100); tr.expand_mode = 1; tr.stretch_mode = 5; tr.texture_filter = 1; tr.mouse_filter = 2; x.add_child(tr)
		var z := VBoxContainer.new(); z.alignment = 1; z.size_flags_horizontal = 3; z.mouse_filter = 2; x.add_child(z); z.add_child(UI.lbl(Game.MAPS[k].name, 21, Color(.08,.07,.05) if on else Color.WHITE)); var d := UI.lbl(Game.MAPS[k].desc if not b.disabled else "Без точек для заряда", 14, Color(.2,.14,.06) if on else Color(.7,.75,.82)); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; z.add_child(d)
	v.add_child(UI.row("Сложность ботов", UI.opts(Game.DIFFS, L.diff, func(i): L.diff = i)))
	if L.mode in ["bomb", "tdm"]: v.add_child(UI.row("Сторона", UI.opts(["Рейдеры","Щит","Случайно"], L.side, func(i): L.side = i)))
	if L.mode == "bomb": v.add_child(UI.row("Раундов до победы", UI.opts(["4","7","13"], [4,7,13].find(L.rounds), func(i): L.rounds = [4,7,13][i])))
	var sp := Control.new(); sp.size_flags_vertical = 3; v.add_child(sp)
	v.add_child(UI.primary("В БОЙ", func(): Game.save(); Game.start(L.duplicate()), 28, Vector2(0, 66)))

var minis := {}
func _mini(id: String) -> Texture2D:
	if minis.has(id): return minis[id]
	var q := GameMap.new(); q.load_grid(id); var im := Image.create(q.W, q.H, false, Image.FORMAT_RGBA8); im.fill(Color(.1,.12,.15))
	for z in q.H:
		for x in q.W:
			var c := q.ch(x, z)
			if c != "#": im.set_pixel(x, z, Color(.78,.76,.7) if c in [".",","] else (Color(.55,.55,.55) if c in ["r","d"] else Color(.42,.36,.3)))
	for s in q.sites:
		for z in range(int(s.rect.position.y/2), int(s.rect.end.y/2)):
			for x in range(int(s.rect.position.x/2), int(s.rect.end.x/2)): im.set_pixel(x, z, im.get_pixel(x,z).lerp(UI.ACC, .6))
	q.free(); minis[id] = ImageTexture.create_from_image(im); return minis[id]

func arsenal() -> void:
	_page("arsenal"); var d: Dictionary = Weapons.D[gun_id]; var S := ui.size
	var v := _box(Vector2(40, 26), Vector2(330, 668), true); _back(v, "Арсенал"); var sc := ScrollContainer.new(); sc.size_flags_vertical = 3; sc.horizontal_scroll_mode = 0; v.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = 3; sc.add_child(l); var bg := ButtonGroup.new()
	for id in Weapons.ORDER + ["knife"]:
		var b := UI.btn(Weapons.D[id].name, func(): gun_id = id; arsenal(), 19, Vector2(0, 50)); b.toggle_mode = true; b.button_group = bg; b.button_pressed = id == gun_id; b.icon = Weapons.icon(id); b.expand_icon = true; b.alignment = 0; b.add_theme_constant_override("icon_max_width", 84); l.add_child(b)
	if gun: gun.queue_free()
	gun = Weapons.make_model(gun_id, preview if preview >= 0 else Game.skins.get(gun_id, 0)); gun.scale = Vector3.ONE * minf(1.15 / d.len, 2.6) * .9; add_child(gun)
	var r := _box(Vector2(S.x - 780, S.y - 356), Vector2(740, 330), true); r.add_child(UI.lbl("%s" % d.name, 26))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 30); r.add_child(g)
	for q in [["Урон", d.dmg * d.pel / 150.0, "%d" % (d.dmg * d.pel)], ["Темп", d.rpm / 900.0, "%d в/мин" % d.rpm], ["Пробитие брони", d.ap, "%d%%" % (d.ap * 100)], ["Магазин", d.mag / 35.0, str(d.mag)], ["Точность", 1.0 - (d.scope if d.has("scope") else d.spr[0]) / 3.2, "%.2f°" % (d.scope if d.has("scope") else d.spr[0])], ["Отдача", d.pat[1] / 8.0, "%.1f°" % d.pat[1]]]:
		var h := HBoxContainer.new(); h.custom_minimum_size.x = 320; var n := UI.lbl(q[0], 15, Color(.7,.75,.82)); n.custom_minimum_size.x = 130; h.add_child(n); var pb := ProgressBar.new(); pb.max_value = 1; pb.step = .01; pb.value = clampf(q[1], .03, 1); pb.show_percentage = false; pb.custom_minimum_size = Vector2(90, 7); pb.size_flags_horizontal = 3; pb.size_flags_vertical = 4; pb.add_theme_stylebox_override("background", UI.sb(Color(1,1,1,.12),3,0,Color(),0)); pb.add_theme_stylebox_override("fill", UI.sb(UI.ACC,3,0,Color(),0)); h.add_child(pb); var x := UI.lbl(q[2], 15); x.custom_minimum_size.x = 84; x.horizontal_alignment = 2; h.add_child(x); g.add_child(h)
	var pvw := preview; preview = -1; r.add_child(UI.lbl("Раскраски из ящиков, магазина и за уровни" if pvw < 0 else "Предпросмотр: " + Weapons.SKINS[pvw].name, 15, Color(.7,.75,.82))); var ss := ScrollContainer.new(); ss.custom_minimum_size.y = 96; ss.vertical_scroll_mode = 0; r.add_child(ss); var sg := HBoxContainer.new(); sg.add_theme_constant_override("separation", 6); ss.add_child(sg); var order := range(Weapons.SKINS.size()); order.sort_custom(func(a, b): return int(Game.has(gun_id, a)) * 100 - a > int(Game.has(gun_id, b)) * 100 - b)
	for i in order:
		var s: Dictionary = Weapons.SKINS[i]; var ok: bool = Game.has(gun_id, i); var b := UI.btn("%s\n%s" % [s.name, Weapons.RARITY[s.r] if i else "Базовая"], func():
			if ok: Game.skins[gun_id] = i; Game.save()
			else: preview = i
			arsenal(), 14, Vector2(150, 74)); b.toggle_mode = true; b.button_pressed = (Game.skins.get(gun_id, 0) == i) if pvw < 0 else pvw == i; b.modulate.a = 1.0 if ok else .55; sg.add_child(b); var cr := ColorRect.new(); cr.color = Weapons.RCOL[s.r]; cr.position = Vector2(0, 70); cr.size = Vector2(150, 4); cr.mouse_filter = 2; b.add_child(cr)

func settings() -> void:
	_page("settings"); var v := _box(Vector2(40, 26), Vector2(800, 668), true); _back(v, "Настройки")
	var s := UI.settings(_pic, func():
		var l := LayoutEdit.new(); l.done = func(): pass; ui.add_child(l)); s.size_flags_vertical = 3; v.add_child(s)

func stats() -> void:
	_page("stats"); var v := _box(Vector2(40, 26), Vector2(560, 0), true); _back(v, "Статистика"); var s := Game.stats
	for q in [["Уровень", Game.level()], ["Опыт", "%d из %d" % [s.xp, Game.xp_for(Game.level() + 1)]], ["Матчей", s.games], ["Побед", "%d (%d%%)" % [s.wins, 100 * s.wins / maxi(1, s.games)]], ["Убийств", s.kills], ["Смертей", s.deaths], ["Убийств на смерть", "%.2f" % (float(s.kills) / maxi(1, s.deaths))], ["Попаданий в голову", "%d%%" % (100 * s.hs / maxi(1, s.kills))], ["Лучшая волна", s.best_wave], ["Рейтинг", "%d, %s" % [s.mmr, Game.rank()]]]:
		var x := UI.lbl(str(q[1]), 21); x.horizontal_alignment = 2; v.add_child(UI.row(q[0], x))

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and cur != "home": home()
