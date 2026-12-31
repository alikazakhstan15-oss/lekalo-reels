extends Node3D
## Главное меню: верхняя панель, боец на фоне карты, инвентарь, осмотр оружия, ящики, матч, сеть.
var ui: Control
var page: Control
var env: Environment
var cam: Camera3D
var hero: Body
var gun_id := "varan"
var t := 0.0
var cur := ""
var preview := -1
var turn := 0.0
const TOP := 66.0
const DK := Color(.05, .058, .07, .80)
const LN := Color(1, 1, 1, .08)
const GR := Color(.66, .71, .77)
var X0 := 60.0      # поле слева и справа
var W := 1280.0

func _ready() -> void:
	_stage(); _pic(); cam = Camera3D.new(); add_child(cam); cam.fov = 26; cam.current = true
	_hero(); _gun_work()
	var cl := CanvasLayer.new(); add_child(cl); ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.theme = UI.theme(); cl.add_child(ui)
	Sfx.loop("music", -14); home()

## Боец стоит на площади карты: снимок карты сзади, солнце и отражённый свет спереди
func _stage() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_CANVAS; env.background_canvas_max_layer = -5; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.72, .80, .95); env.ambient_light_energy = .55; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 1.3
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var bl := CanvasLayer.new(); bl.layer = -10; add_child(bl); var tr := TextureRect.new(); tr.texture = load("res://assets/bg/home.jpg"); tr.set_anchors_preset(Control.PRESET_FULL_RECT); tr.expand_mode = 1; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tr.modulate = Color(.78,.80,.84); bl.add_child(tr)
	var sh := TextureRect.new(); var gt := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(0,0,0,0)); g.set_color(1, Color(.01,.02,.03,.72)); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5,.45); gt.fill_to = Vector2(1.08,.45); sh.texture = gt; sh.set_anchors_preset(Control.PRESET_FULL_RECT); sh.expand_mode = 1; bl.add_child(sh)
	for q in [[Vector3(-.75, -.65, 0), Color(1, .93, .80), 1.5, true], [Vector3(-.35, 2.5, 0), Color(1, .85, .6), 1.3, false], [Vector3(-.1, 1.3, 0), Color(.5, .7, 1), .5, false]]:
		var s := DirectionalLight3D.new(); s.rotation = q[0]; s.light_color = q[1]; s.light_energy = q[2]; s.shadow_enabled = q[3]; s.directional_shadow_max_distance = 9; add_child(s)

func _hero() -> void:
	hero = Body.new(); add_child(hero); hero.setup(1, 0); hero.rotation.y = PI; hero.rig.ready_ = 1.0; hero.set_process(false); hero.set_gun(gun_id, Game.skins.get(gun_id, 0)); hero.vis.queue_free(); hero.vis = null

func _pic() -> void:
	env.adjustment_enabled = true; env.adjustment_brightness = Game.cfg.gamma; env.adjustment_contrast = Game.cfg.contrast; env.adjustment_saturation = Game.cfg.sat

func _process(dt: float) -> void:
	t += dt; hero.visible = cur == "home"
	if hero.visible: hero.rotation.y = PI + .18 + turn + sin(t * .4) * .06; hero.update(Vector2.ZERO, sin(t * .5) * .03, 0, dt); hero.rig.active = true
	cam.h_offset = -.14; cam.position = Vector3(sin(t * .23) * .04, 1.38 + sin(t * .31) * .015, 3.75); cam.look_at(Vector3(0, 1.20, 0))

func _page(n: String) -> void:
	if cur == "net" and n != "net": Net.leave(); Net.stop_search()
	cur = n; W = ui.size.x - SB; X0 = maxf(28, (W - 1400) / 2)
	if page: page.queue_free()
	page = Control.new(); page.position = Vector2(SB, 0); page.size = Vector2(W, ui.size.y); page.mouse_filter = 2; ui.add_child(page)
	if n != "home":      # размытая карта за страницей
		var bl := TextureRect.new(); bl.texture = _blur(); bl.stretch_mode = TextureRect.STRETCH_SCALE; bl.expand_mode = 1; bl.mouse_filter = 2; _put(bl, Vector2(-SB, 0), ui.size); var sh := ColorRect.new(); sh.color = Color(.035,.037,.04,.74); sh.mouse_filter = 2; _put(sh, Vector2(-SB, 0), ui.size)
	_top()

static var blur_t: Texture2D
func _blur() -> Texture2D:
	if blur_t == null: var im: Image = _img("bg/dune.jpg").get_image(); im.decompress(); im.convert(Image.FORMAT_RGB8); im.adjust_bcs(.9, 1.0, .35); im.resize(22, 12, Image.INTERPOLATE_LANCZOS); im.resize(640, 360, Image.INTERPOLATE_CUBIC); blur_t = ImageTexture.create_from_image(im)
	return blur_t
func _put(n: Control, p: Vector2, z := Vector2.ZERO) -> Control:
	page.add_child(n); n.position = p; if z != Vector2.ZERO: n.size = z
	return n
func _box(p: Vector2, sz: Vector2, panel := true) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	if panel: var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UI.sb(DK, 0, 1, LN, 20)); pc.custom_minimum_size = sz; _put(pc, p, sz); pc.add_child(v)
	else: v.custom_minimum_size.x = sz.x; _put(v, p, sz)
	return v
func _tile(p: Vector2, sz: Vector2, cb: Callable, paint: Callable, on := false) -> Button:
	var b := UI.btn("", cb, 18, sz); _put(b, p, sz); _tstyle(b, on); b.draw.connect(func(): paint.call(b)); return b
func _tstyle(b: Button, on := false) -> void:
	b.add_theme_stylebox_override("normal", UI.sb(DK, 0, 2 if on else 1, UI.BLUE if on else LN)); b.add_theme_stylebox_override("hover", UI.sb(Color(.13,.15,.18,.9), 0, 1, Color(1,1,1,.25))); b.add_theme_stylebox_override("pressed", UI.sb(Color(.22,.26,.31,.95), 0, 2, UI.BLUE))
func _txt(c: CanvasItem, p: Vector2, s: String, fs: int, col := Color.WHITE, al := 0, w := -1.0, head := true) -> void: c.draw_string(UI.head if head else UI.body, p, s, al, w, fs + (0 if fs > 16 else 2), col)
func _title(s: String, sub := "", back := Callable()) -> void:
	var x := X0
	if back.is_valid(): _tile(Vector2(x, 82), Vector2(48, 48), back, func(b: Button): b.draw_polyline([Vector2(28,14), Vector2(18,24), Vector2(28,34)], Color.WHITE, 3, true)); x += 62
	var l := UI.lbl(s, 34); l.add_theme_font_override("font", UI.head); _put(l, Vector2(x, 80)); var z := UI.head.get_string_size(s, 0, -1, 34).x
	if sub != "": _put(UI.lbl(sub, 16, GR), Vector2(x + z + 20, 97))

## ---------- верхняя панель ----------
const SB := 104.0      # ширина боковой панели
const TABS := [["ГЛАВНАЯ","home"],["ИГРАТЬ","play"],["ИНВЕНТАРЬ","inventory"],["АРСЕНАЛ","arsenal"],["ЯЩИКИ","shop"],["НАГРАДЫ","path"],["ДРУЗЬЯ","net"],["НАСТРОЙКИ","settings"]]
const PARENT := {"case":"shop","inspect":"inventory","stats":"home","credits":"home"}
func _top() -> void:
	var me: String = PARENT.get(cur, cur); var un: int = Game.level() - Game.stats.claimed
	# слева: значок и подпись, выбранное голубым
	var side := ColorRect.new(); side.color = Color(.03,.036,.046,.88); _put(side, Vector2(-SB, 0), Vector2(SB, ui.size.y)); var h := (ui.size.y - 70) / TABS.size()
	var lg := Control.new(); lg.mouse_filter = 2; _put(lg, Vector2(-SB, 0)); lg.draw.connect(func(): lg.draw_polyline([Vector2(33, 20), Vector2(52, 50), Vector2(71, 20)], UI.LB, 7, true); lg.draw_line(Vector2(43, 20), Vector2(61, 20), Color.WHITE, 5))
	for i in TABS.size():
		var q: Array = TABS[i]; var on: bool = me == q[1]; var b := UI.btn("", func(): call(q[1]), 16, Vector2(SB, h)); _put(b, Vector2(-SB, 70 + i * h), Vector2(SB, h))
		for st in ["normal","hover","pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(UI.LB, .13) if on else Color(1,1,1, 0.0 if st == "normal" else .10), 0, 0))
		b.draw.connect(func():
			var col := UI.LB if on else Color(.74,.79,.86); _icon(b, q[1], Vector2(SB / 2, h / 2 - 11), col); _txt(b, Vector2(0, h / 2 + 28), q[0], 15, col, 1, SB)
			if on: b.draw_rect(Rect2(0, 0, 4, h), UI.LB)
			if q[1] == "path" and un > 0: b.draw_circle(Vector2(SB / 2 + 24, h / 2 - 26), 10, UI.ACC); _txt(b, Vector2(SB / 2 + 14, h / 2 - 20), str(un), 15, Color(.1,.07,.02), 1, 20))
	# сверху справа: жетоны, уровень, звание
	var rt := Control.new(); rt.mouse_filter = 2; _put(rt, Vector2(W - X0 - 330, 14)); rt.draw.connect(func():
		rt.draw_rect(Rect2(0, 0, 150, 40), Color(.03,.036,.046,.78)); rt.draw_circle(Vector2(22, 20), 10, UI.ACC); rt.draw_circle(Vector2(22, 20), 5, Color(.45,.25,.04)); _txt(rt, Vector2(40, 28), str(Game.stats.coins), 24)
		rt.draw_rect(Rect2(196, 0, 134, 40), Color(.03,.036,.046,.78)); badge(rt, Vector2(218, 20), 14, Game.rank_i()); _txt(rt, Vector2(242, 23), "УРОВЕНЬ %d" % Game.level(), 18); rt.draw_rect(Rect2(242, 29, 78, 4), Color(1,1,1,.18)); rt.draw_rect(Rect2(242, 29, 78 * _xp(), 4), UI.LB))
	var pl := UI.btn("+", shop, 28, Vector2(40, 40)); _put(pl, Vector2(W - X0 - 180, 14), Vector2(40, 40)); for st in ["normal","hover","pressed"]: pl.add_theme_stylebox_override(st, UI.sb(UI.GRN if st == "normal" else UI.GRN.lightened(.15), 0, 0, Color(), 0))
func _icon(c: CanvasItem, n: String, o: Vector2, k: Color) -> void:
	match n:
		"home": c.draw_colored_polygon([o + Vector2(-17,0), o + Vector2(0,-16), o + Vector2(17,0)], k); c.draw_rect(Rect2(o + Vector2(-11,1), Vector2(8,14)), k); c.draw_rect(Rect2(o + Vector2(3,1), Vector2(8,14)), k); c.draw_rect(Rect2(o + Vector2(-11,1), Vector2(22,5)), k)
		"inventory": c.draw_rect(Rect2(o + Vector2(-14,-7), Vector2(28,22)), k); c.draw_rect(Rect2(o + Vector2(-7,-14), Vector2(14,9)), k, false, 3); c.draw_rect(Rect2(o + Vector2(-14,1), Vector2(28,2)), Color(.03,.04,.05))
		"arsenal": c.draw_rect(Rect2(o + Vector2(-19,-8), Vector2(38,6)), k); c.draw_colored_polygon([o + Vector2(-17,-2), o + Vector2(-6,-2), o + Vector2(-10,12), o + Vector2(-18,12)], k); c.draw_colored_polygon([o + Vector2(0,-2), o + Vector2(7,-2), o + Vector2(10,11), o + Vector2(4,11)], k)
		"play": c.draw_colored_polygon([o + Vector2(-11,-16), o + Vector2(16,0), o + Vector2(-11,16)], k)
		"shop": c.draw_rect(Rect2(o + Vector2(-16,-12), Vector2(32,9)), k); c.draw_rect(Rect2(o + Vector2(-16,-1), Vector2(32,15)), k); c.draw_rect(Rect2(o + Vector2(-4,-6), Vector2(8,10)), Color(.03,.04,.05)); c.draw_rect(Rect2(o + Vector2(-2,-4), Vector2(4,6)), k)
		"path": c.draw_colored_polygon([o + Vector2(-11,-15), o + Vector2(11,-15), o + Vector2(8,1), o + Vector2(0,6), o + Vector2(-8,1)], k); c.draw_rect(Rect2(o + Vector2(-2,4), Vector2(4,7)), k); c.draw_rect(Rect2(o + Vector2(-9,11), Vector2(18,4)), k)
		"net":
			for x in [-10, 10]: c.draw_circle(o + Vector2(x, -7), 6, k); c.draw_colored_polygon([o + Vector2(x - 10, 13), o + Vector2(x - 7, 2), o + Vector2(x + 7, 2), o + Vector2(x + 10, 13)], k)
		"settings":
			c.draw_arc(o, 8, 0, TAU, 24, k, 5, true)
			for i in 8: var d := Vector2.from_angle(TAU * i / 8); c.draw_line(o + d * 9, o + d * 15, k, 5)
func _xp() -> float: return clampf(float(Game.stats.xp - Game.xp_for(Game.level())) / maxf(1, Game.xp_for(Game.level() + 1) - Game.xp_for(Game.level())), 0, 1)

## ---------- главная ----------
func home() -> void:
	if hero.gun_id != gun_id: hero.set_gun(gun_id, Game.skins.get(gun_id, 0))
	_page("home"); var s := Game.stats; var L := Game.last; var cw := 300.0; var rx := W - X0 - cw
	var dr := Control.new(); _put(dr, Vector2(X0 + cw + 20, TOP), Vector2(rx - X0 - cw - 40, 560)); dr.gui_input.connect(func(e):      # бойца можно крутить пальцем
		if e is InputEventMouseMotion and e.button_mask or e is InputEventScreenDrag: turn += e.relative.x * .008)
	_tile(Vector2(X0, 90), Vector2(cw, 104), stats, func(b: Button):
		badge(b, Vector2(44, 48), 26, Game.rank_i()); _txt(b, Vector2(88, 38), Game.cfg.nick, 24, Color.WHITE, 0, 200); _txt(b, Vector2(88, 62), "%s, рейтинг %d" % [Game.rank(), s.mmr], 15, GR, 0, 204, false); _txt(b, Vector2(88, 84), "Уровень %d" % Game.level(), 15, UI.BLUE, 0, 200, false); b.draw_rect(Rect2(0, 100, cw, 4), Color(1,1,1,.12)); b.draw_rect(Rect2(0, 100, cw * _xp(), 4), UI.BLUE))
	var ci := 2 if s.case2 else (1 if s.case1 else (0 if s.case0 else 2)); var n: int = s["case%d" % ci]
	_tile(Vector2(X0, 204), Vector2(cw, 232), func(): case(ci), func(b: Button):
		b.draw_texture_rect(_grad(Color(Weapons.CASES[ci].c)), Rect2(1, 1, cw - 2, 230), false); b.draw_texture_rect(_case_tex(ci), Rect2(14, 6, 272, 170), false); b.draw_rect(Rect2(0, 180, cw, 52), Color(.02,.025,.03,.7))
		_txt(b, Vector2(14, 203), Weapons.CASES[ci].name.to_upper(), 19); _txt(b, Vector2(14, 223), "Можно открыть: %d" % n if n else "%d жетонов" % Weapons.CASES[ci].price, 14, Color(.6,.95,.5) if n else UI.ACC, 0, -1, false))
	_row(Vector2(X0, 446), cw, "ТРЕНИРОВКА", "Стена с оружием, мишени, реакция", func(): Game.start({"mode":"range","map":"train","diff":1})); _row(Vector2(X0, 514), cw, "ОБ ИГРЕ", "Авторы моделей и звуков", credits)
	_tile(Vector2(rx, 90), Vector2(cw, 262), play, func(b: Button):
		b.draw_texture_rect(_img("bg/%s.jpg" % L.map), Rect2(1, 1, cw - 2, 168), false); b.draw_rect(Rect2(1, 1, cw - 2, 30), Color(.02,.025,.03,.6)); _txt(b, Vector2(14, 23), "БЫСТРЫЙ МАТЧ", 17); _txt(b, Vector2(14, 160), Game.MAPS[L.map].name.to_upper(), 28))
	var go := UI.primary("В БОЙ", func(): Game.start(L.duplicate()), 26, Vector2(cw - 24, 50)); go.add_theme_font_override("font", UI.head); _put(go, Vector2(rx + 12, 292), Vector2(cw - 24, 50)); var ml := UI.lbl("%s, боты: %s" % [Game.MODES[L.mode].name, Game.DIFFS[L.diff].to_lower()], 15, GR); _put(ml, Vector2(rx + 14, 264))
	_tile(Vector2(rx, 362), Vector2(cw, 150), net, func(b: Button):
		_txt(b, Vector2(14, 30), "ОТРЯД", 18); _txt(b, Vector2(14, 30), "Wi-Fi", 14, GR, 2, cw - 28, false)
		for i in 5:
			var r := Rect2(14 + i * 55, 44, 50, 50); b.draw_rect(r, Color(1,1,1,.06)); b.draw_rect(r, Color(1,1,1,.16), false, 1); var c := r.get_center()
			if i == 0: b.draw_texture_rect(_img("icons/av_fighter_ct.png"), r, false); b.draw_rect(Rect2(r.position + Vector2(0, 47), Vector2(50, 3)), UI.BLUE)
			else: b.draw_line(c - Vector2(8,0), c + Vector2(8,0), GR, 2); b.draw_line(c - Vector2(0,8), c + Vector2(0,8), GR, 2)
		_txt(b, Vector2(14, 128), "Позвать друзей: вместе или друг против друга", 13, GR, 0, cw - 20, false))
	_row(Vector2(rx, 522), cw, "СТАТИСТИКА", "Матчей %d, побед %d%%" % [s.games, 100 * s.wins / maxi(1, s.games)], stats); pass
	var np := Control.new(); np.mouse_filter = 2; _put(np, Vector2(W / 2 - 150, 626)); np.draw.connect(func(): var g = Weapons.D[gun_id].name + (" «%s»" % Weapons.SKINS[Game.skins.get(gun_id, 0)].name if Game.skins.get(gun_id, 0) else ""); np.draw_rect(Rect2(0, 0, 300, 58), DK); np.draw_rect(Rect2(0, 56, 300, 2), Weapons.RCOL[Weapons.SKINS[Game.skins.get(gun_id, 0)].r]); _txt(np, Vector2(0, 27), Game.cfg.nick, 22, Color.WHITE, 1, 300); _txt(np, Vector2(0, 47), g, 14, GR, 1, 300, false))
	if Game.notice != "": toast(Game.notice); Game.notice = ""
	if Game.open_page != "": var p := Game.open_page; Game.open_page = ""; call(p)
func _row(p: Vector2, w: float, a: String, sub: String, cb: Callable) -> void:
	_tile(p, Vector2(w, 60), cb, func(b: Button): _txt(b, Vector2(14, 27), a, 18); _txt(b, Vector2(14, 47), sub, 13, GR, 0, w - 40, false); b.draw_polyline([Vector2(w - 24, 22), Vector2(w - 16, 30), Vector2(w - 24, 38)], Color(1,1,1,.5), 2, true))

static func badge(c: CanvasItem, o: Vector2, r: float, i: int) -> void:
	var col: Color = [Color(.5,.53,.57), Color(.72,.47,.3), Color(.72,.47,.3), Color(.75,.8,.86), Color(.75,.8,.86), Color(.95,.75,.3), Color(.95,.75,.3), Color(.45,.8,1), Color(1,.4,.6)][i]; var p := PackedVector2Array(); var k := r / 24
	for q in [Vector2(0,-1),Vector2(.85,-.6),Vector2(.8,.3),Vector2(0,1),Vector2(-.8,.3),Vector2(-.85,-.6)]: p.append(o + q * r)
	c.draw_colored_polygon(p, col.darkened(.55)); p.append(p[0]); c.draw_polyline(p, col, 3 * k, true)
	for q in 1 + i % 3: var y := o.y + (7 - q * 9) * k; c.draw_polyline([Vector2(o.x - 11*k, y + 6*k), Vector2(o.x, y - 2*k), Vector2(o.x + 11*k, y + 6*k)], col, 3.5 * k, true)

func toast(s: String) -> void:
	var l := PanelContainer.new(); l.add_child(UI.lbl(s, 20)); ui.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.grow_vertical = Control.GROW_DIRECTION_BEGIN; l.mouse_filter = 2
	var tw := l.create_tween(); tw.tween_interval(2.6); tw.tween_property(l, "modulate:a", 0.0, .4); tw.tween_callback(l.queue_free)

## ---------- карточки предметов ----------
static var gun_tx := {}
var gun_q := []
var wait_cards := []
var gv: SubViewport
func _gun_tex(id: String, i: int):
	var k := "%s:%d" % [id, i]
	if gun_tx.has(k): return gun_tx[k]
	if not k in gun_q: gun_q.append(k)
	return null
## Портреты оружия рисуются по одному за кадр и запоминаются
func _gun_work() -> void:
	gv = Case3D.stage(Vector2i(400, 200)); gv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(gv); var cm: Camera3D = gv.get_node("Cam"); cm.projection = Camera3D.PROJECTION_ORTHOGONAL; cm.rotation = Vector3.ZERO
	while is_inside_tree():
		if gun_q.is_empty(): await get_tree().process_frame; continue
		var k: String = gun_q[0]; var a := k.split(":"); var g := Weapons.make_model(a[0], int(a[1])); gv.add_child(g); g.rotation = Vector3(0, PI/2 + .22, .30) if Weapons.D[a[0]].cls != "knife" else Vector3(0, PI/2, .5); var b := _bb(g)
		cm.position = Vector3(b.get_center().x, b.get_center().y, 5); cm.size = maxf(b.size.y * 1.06, b.size.x * 1.03 * .5); gv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
		gun_tx[k] = ImageTexture.create_from_image(gv.get_texture().get_image()); g.free(); gun_q.erase(k)
		for c in wait_cards:
			if is_instance_valid(c): c.queue_redraw()
		wait_cards.clear()
func _bb(g: Node3D) -> AABB:
	var ac := []; Weapons._bounds(g, Transform3D(), ac); var b: AABB = ac[0]
	for q in ac: b = b.merge(q)
	return b
static var _im := {}
static func _img(p: String) -> Texture2D:
	if not _im.has(p): _im[p] = load("res://assets/" + p)
	return _im[p]
static var _gr := {}
## Фон карточки: серый градиент с отсветом редкости снизу
static func _grad(c: Color) -> GradientTexture2D:
	if not _gr.has(c): var g := Gradient.new(); g.set_color(0, Color(.20,.215,.235)); g.set_color(1, Color(.37,.39,.42).lerp(c, .34)); var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_to = Vector2(0, 1); gt.width = 8; gt.height = 128; _gr[c] = gt
	return _gr[c]
## Картинка, цветная черта редкости, под ней две строки: оружие и раскраска
func item(id: String, i: int, sz: Vector2, cb := Callable(), worn := false) -> Control:
	var s: Dictionary = Weapons.SKINS[i]; var rc: Color = Weapons.RCOL[s.r]; var c: Control = UI.btn("", cb, 14, sz) if cb.is_valid() else Control.new(); c.custom_minimum_size = sz; c.size = sz
	if c is Button: for st in ["normal","hover","pressed"]: c.add_theme_stylebox_override(st, UI.sb(Color(0,0,0,0) if st == "normal" else Color(1,1,1,.14), 0, 0))
	else: c.mouse_filter = 2
	var f := ui.get_theme_default_font(); var h := sz.y - (44 if sz.y > 100 else 24)
	c.draw.connect(func():
		c.draw_texture_rect(_grad(rc), Rect2(0, 0, sz.x, h), false); var tx = _gun_tex(id, i); var w := minf(sz.x - 8, (h - 8) * 2)
		if tx: c.draw_texture_rect(tx, Rect2((sz.x - w) / 2, (h - w / 2) / 2, w, w / 2), false)
		else: wait_cards.append(c)
		c.draw_rect(Rect2(0, h - 4, sz.x, 4), rc)
		if sz.y > 100: c.draw_string(f, Vector2(1, h + 18), Weapons.D[id].name, 0, sz.x, 14, Color(.93,.95,.98)); c.draw_string(f, Vector2(1, h + 36), s.name if i else "Заводская", 0, sz.x, 13, rc.lightened(.25))
		else: c.draw_string(f, Vector2(1, h + 17), s.name, 0, sz.x, 13, Color(.86,.89,.93))
		if worn: c.draw_rect(Rect2(0, 0, sz.x, h), UI.BLUE, false, 2); c.draw_rect(Rect2(0, 0, 58, 18), UI.BLUE); c.draw_string(f, Vector2(0, 13), "НАДЕТО", 1, 58, 11, Color(.02,.06,.09)))
	return c
var case_tx := {}
func _case_tex(i: int) -> Texture2D:
	if not case_tx.has(i):
		var vp := Case3D.stage(Vector2i(640, 400)); add_child(vp); var cs := Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.5; vp.get_node("Cam").position = Vector3(0, 1.05, 2.85); vp.get_node("Cam").rotation.x = -.27; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; case_tx[i] = vp.get_texture()
	return case_tx[i]
func case_card(i: int, sz: Vector2, n: int, cb: Callable) -> Button:
	var b := UI.btn("", cb, 14, sz); b.size = sz; var h := sz.y - 44; for st in ["normal","hover","pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(0,0,0,0) if st == "normal" else Color(1,1,1,.14), 0, 0))
	b.draw.connect(func(): var w := minf(sz.x, h * 1.6); b.draw_texture_rect(_grad(Color(Weapons.CASES[i].c)), Rect2(0, 0, sz.x, h), false); b.draw_texture_rect(_case_tex(i), Rect2((sz.x - w) / 2, (h - w / 1.6) / 2, w, w / 1.6), false); b.draw_rect(Rect2(0, h - 4, sz.x, 4), GR); _txt(b, Vector2(1, h + 18), Weapons.CASES[i].name, 14, Color.WHITE, 0, sz.x, false); _txt(b, Vector2(1, h + 36), "Ящик", 13, GR, 0, -1, false); if n > 1: b.draw_rect(Rect2(sz.x - 34, 4, 30, 20), Color(0,0,0,.6)); _txt(b, Vector2(sz.x - 34, 19), "×%d" % n, 14, Color.WHITE, 1, 30))
	return b
func _scroll(p: Vector2, z: Vector2, cols: int, gap := 12) -> GridContainer:
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _put(sc, p, z); var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", gap); g.add_theme_constant_override("v_separation", gap); sc.add_child(g); return g
func _chips(p: Vector2, names: Array, sel: int, cb: Callable) -> void:
	var x := p.x
	for i in names.size():
		var w := UI.head.get_string_size(names[i], 0, -1, 17).x + 34; var on := i == sel
		var b := UI.btn("", func(): cb.call(i), 16, Vector2(w, 40)); _put(b, Vector2(x, p.y), Vector2(w, 40)); for st in ["normal","hover","pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(1,1,1,.16) if on else Color(1,1,1,.04 if st == "normal" else .1), 0, 0))
		b.draw.connect(func(): _txt(b, Vector2(0, 27), names[i], 17, Color.WHITE if on else GR, 1, w); b.draw_rect(Rect2(0, 38, w, 2), Color(1,1,1, 1.0 if on else 0.0))); x += w + 4

## ---------- инвентарь ----------
var inv := 0
func inventory() -> void:
	_page("inventory"); var F := [[], ["pistol"], ["smg","shotgun"], ["rifle"], ["sniper"], ["knife"], []]; var it := []
	for id in Weapons.ORDER + Weapons.KNIVES:
		if inv == 6 or F[inv].size() and not Weapons.D[id].cls in F[inv]: continue
		for i in range(1, Weapons.SKINS.size()):
			if Game.has(id, i): it.append([id, i])
	it.sort_custom(func(a, b): return Weapons.SKINS[a[1]].r > Weapons.SKINS[b[1]].r); var cs := range(3).filter(func(i): return inv in [0, 6] and Game.stats["case%d" % i] > 0)
	_title("ИНВЕНТАРЬ", "Предметов: %d" % (it.size() + cs.size())); _chips(Vector2(X0, 138), ["ВСЁ","ПИСТОЛЕТЫ","ПП И ДРОБОВИКИ","ВИНТОВКИ","СНАЙПЕРСКИЕ","НОЖИ","ЯЩИКИ"], inv, func(i): inv = i; inventory())
	var n := 6; var cw := (W - X0 * 2 - 12 * (n - 1) - 14) / n; var g := _scroll(Vector2(X0, 192), Vector2(W - X0 * 2, 516), n); var z := Vector2(cw, cw * .62 + 44)
	for i in cs: g.add_child(case_card(i, z, Game.stats["case%d" % i], func(): case(i)))
	for q in it: g.add_child(item(q[0], q[1], z, func(): inspect(q[0], q[1], inventory), Game.skins.get(q[0], 0) == q[1] and (not q[0] in Weapons.KNIVES or Game.cfg.knife == q[0])))
	if it.is_empty() and cs.is_empty(): _put(UI.lbl("Здесь пусто. Раскраски выпадают из ящиков и даются за уровни", 19, GR), Vector2(X0, 220)); _put(UI.primary("К ящикам", shop, 20, Vector2(200, 52)), Vector2(X0, 264))

## Снаряжение: колонки по видам, на каждой карточке надетая раскраска
func arsenal() -> void:
	if preview >= 0: var q := preview; preview = -1; inspect(gun_id, q, shop); return
	_page("arsenal"); _title("АРСЕНАЛ", "Нажми на оружие, чтобы осмотреть его и сменить раскраску"); var gp := 14.0; var cw := (W - X0 * 2 - gp * 4) / 5
	var C := [["ПИСТОЛЕТЫ", ["iskra","sokol","kobalt"]], ["ПП И ДРОБОВИКИ", ["osa","ritm","molot","grom"]], ["ВИНТОВКИ", ["bars","varan","grifon"]], ["СНАЙПЕРСКИЕ", ["strizh","arktika"]], ["НОЖИ", Weapons.KNIVES]]
	for c in 5:
		var l := UI.lbl(C[c][0], 17, GR); l.add_theme_font_override("font", UI.head); _put(l, Vector2(X0 + c * (cw + gp), 138))
		for r in C[c][1].size(): var id: String = C[c][1][r]; var i: int = Game.skins.get(id, 0); _put(item(id, i, Vector2(cw, 126 if c < 4 else 100), func(): inspect(id, i, arsenal), c == 4 and Game.cfg.knife == id), Vector2(X0 + c * (cw + gp), 170 + r * (134 if c < 4 else 107)))

## Живая модель на весь экран: крутится сама и пальцем
func _viewer(par: Control, r: Rect2, id: String, i: int) -> Node3D:
	var vc := SubViewportContainer.new(); vc.stretch = true; par.add_child(vc); vc.position = r.position; vc.size = r.size; var vp := Case3D.stage(Vector2i(r.size)); vc.add_child(vp)
	var cm: Camera3D = vp.get_node("Cam"); cm.fov = 24; cm.rotation = Vector3.ZERO; cm.position = Vector3(0, 0, 3.4); var h := Node3D.new(); vp.add_child(h); var g := Weapons.make_model(id, i); h.add_child(g); var b := _bb(g); var k := minf(1.75 / maxf(b.size.z, .01), .78 / maxf(b.size.y, .01)); g.scale = Vector3.ONE * k; g.position = -b.get_center() * k; h.rotation = Vector3(.12, PI/2 + .3, 0)
	var st := {"v": 1.0, "t": 0.0}; vc.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask or e is InputEventScreenDrag: h.rotate_y(e.relative.x * .008); h.rotation.x = clampf(h.rotation.x + e.relative.y * .005, -.9, .9); st.v = 0.0)
	var tm := Timer.new(); tm.wait_time = .016; tm.autostart = true; vc.add_child(tm); tm.timeout.connect(func(): st.t += .016; if st.v > 0: h.rotation.y = PI/2 + .25 + sin(st.t * .6) * .6); return h

func _equip(id: String, i: int, back: Callable) -> void:
	Game.skins[id] = i
	if id in Weapons.KNIVES: Game.cfg.knife = id
	Game.save(); inspect(id, i, back)
func inspect(id: String, i: int, back: Callable) -> void:
	_page("inspect"); gun_id = id; var d: Dictionary = Weapons.D[id]; var s: Dictionary = Weapons.SKINS[i]; var rc: Color = Weapons.RCOL[s.r]; var ok: bool = Game.has(id, i)
	var gl := TextureRect.new(); var gt := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(rc.lerp(Color(.6,.68,.78), .5), .30)); g.set_color(1, Color(0,0,0,0)); gt.gradient = g; gt.fill = 1; gt.fill_from = Vector2(.5,.5); gt.fill_to = Vector2(1,.5); gl.texture = gt; gl.expand_mode = 1; gl.mouse_filter = 2; _put(gl, Vector2(W/2 - 560, 60), Vector2(1120, 520))
	_viewer(page, Rect2(W/2 - 480, 130, 960, 400), id, i)
	_tile(Vector2(X0, 82), Vector2(48, 48), back, func(b: Button): b.draw_polyline([Vector2(28,14), Vector2(18,24), Vector2(28,34)], Color.WHITE, 3, true))
	var h := Control.new(); h.mouse_filter = 2; _put(h, Vector2(W/2 - 300, 76)); h.draw.connect(func(): _txt(h, Vector2(0, 32), d.name + (" | " + s.name if i else ""), 30, Color.WHITE, 1, 600); h.draw_rect(Rect2(200, 44, 200, 3), rc); _txt(h, Vector2(0, 66), Weapons.RARITY[s.r] if i else "Базовая", 15, rc.lightened(.2), 1, 600, false))
	var x := X0
	for q in [["УРОН", "%d" % (d.dmg * d.pel)], ["ТЕМП", "%d в/мин" % d.rpm], ["МАГАЗИН", str(d.mag)], ["ПРОБИТИЕ", "%d%%" % (d.ap * 100)], ["ОТДАЧА", "%.1f°" % d.pat[1]]]:
		if d.cls == "knife" and q[0] in ["МАГАЗИН","ОТДАЧА"]: continue
		var c := Control.new(); c.mouse_filter = 2; _put(c, Vector2(x, 512)); c.draw.connect(func(): _txt(c, Vector2(0, 12), q[0], 13, GR); _txt(c, Vector2(0, 38), q[1], 22)); x += 118
	var on: bool = Game.skins.get(id, 0) == i and (d.cls != "knife" or Game.cfg.knife == id); var b2: Button
	if ok: b2 = UI.primary("НАДЕТО" if on else "НАДЕТЬ", _equip.bind(id, i, back), 22, Vector2(220, 52)); b2.disabled = on
	else: b2 = UI.btn("ЕСТЬ В ЯЩИКАХ", shop, 20, Vector2(220, 52))
	b2.add_theme_font_override("font", UI.head); _put(b2, Vector2(W - X0 - 220, 506), Vector2(220, 52))
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = 0; _put(sc, Vector2(X0, 574), Vector2(W - X0 * 2, 138)); var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); sc.add_child(hb); var o := range(Weapons.SKINS.size()); o.sort_custom(func(a, b): return int(Game.has(id, a)) * 100 - a > int(Game.has(id, b)) * 100 - b)
	for k in o: var c := item(id, k, Vector2(150, 122), func(): inspect(id, k, back), Game.skins.get(id, 0) == k); c.modulate.a = 1.0 if Game.has(id, k) else .5; hb.add_child(c)

## ---------- ящики ----------
func shop() -> void:
	_page("shop"); _title("ЯЩИКИ", "Жетоны дают только за матчи и уровни, за деньги их не купить"); var cw := (W - X0 * 2 - 32) / 3
	for i in 3:
		var c: Dictionary = Weapons.CASES[i]; var n: int = Game.stats["case%d" % i]
		_tile(Vector2(X0 + i * (cw + 16), 140), Vector2(cw, 270), func(): case(i), func(b: Button):
			b.draw_texture_rect(_grad(Color(c.c)), Rect2(1, 1, cw - 2, 212), false); var w := minf(cw - 20, 330); b.draw_texture_rect(_case_tex(i), Rect2((cw - w) / 2, 106 - w / 3.2, w, w / 1.6), false); b.draw_rect(Rect2(1, 211, cw - 2, 3), Color(c.c).lightened(.3))
			_txt(b, Vector2(16, 243), c.name.to_upper(), 21); _txt(b, Vector2(16, 262), "У тебя: %d" % n, 14, Color(.6,.95,.5) if n else GR, 0, -1, false); b.draw_circle(Vector2(cw - 78, 241), 8, UI.ACC); b.draw_circle(Vector2(cw - 78, 241), 4, Color(.45,.25,.04)); _txt(b, Vector2(cw - 64, 249), str(c.price), 21, UI.ACC))
	var l := UI.lbl("ВИТРИНА ДНЯ", 20); l.add_theme_font_override("font", UI.head); _put(l, Vector2(X0, 424)); _put(UI.lbl("Обновится завтра", 14, GR), Vector2(X0 + 130, 430))
	var r := RandomNumberGenerator.new(); r.seed = hash(Time.get_date_string_from_system()); var ids: Array = Weapons.ORDER + Weapons.KNIVES; var iw := (W - X0 * 2 - 60) / 6
	for k in 6:
		var id: String = ids[r.randi() % ids.size()]; var sk := r.randi_range(1, Weapons.SKINS.size() - 1); var pr: int = Weapons.RPRICE[Weapons.SKINS[sk].r]; var own: bool = Game.has(id, sk); var x := X0 + k * (iw + 12)
		_put(item(id, sk, Vector2(iw, 166), func(): inspect(id, sk, shop)), Vector2(x, 460)); var b := UI.btn("Куплено" if own else str(pr), func(): Game.stats.coins -= pr; Game.grant(id, sk); Game.skins[id] = sk; Game.save(); Sfx.ui("buy"); shop(); toast("%s «%s» надето" % [Weapons.D[id].name, Weapons.SKINS[sk].name]), 18, Vector2(iw, 44)); b.disabled = own or Game.stats.coins < pr
		if not own: b.add_theme_color_override("font_color", UI.ACC)
		_put(b, Vector2(x, 634), Vector2(iw, 44))

## Страница ящика: сам ящик, что внутри, шансы, открыть или купить
func case(i: int) -> void:
	_page("case"); var c: Dictionary = Weapons.CASES[i]; var n: int = Game.stats["case%d" % i]; _title(c.name.to_upper(), "У тебя: %d" % n, shop)
	var vc := SubViewportContainer.new(); vc.stretch = true; vc.mouse_filter = 2; _put(vc, Vector2(W/2 - 320, 78), Vector2(640, 290)); var vp := Case3D.stage(Vector2i(640, 290)); vc.add_child(vp); var cs := Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.5; vp.get_node("Cam").position = Vector3(0, 1.0, 2.9); vp.get_node("Cam").rotation.x = -.25
	var tw := cs.create_tween().set_loops(); tw.tween_property(cs, "rotation:y", .5, 3.2).set_trans(Tween.TRANS_SINE); tw.tween_property(cs, "rotation:y", -.5, 3.2).set_trans(Tween.TRANS_SINE)
	var l := UI.lbl("ВНУТРИ МОЖЕТ БЫТЬ", 17, GR); l.add_theme_font_override("font", UI.head); _put(l, Vector2(X0, 366)); var all := range(1, Weapons.SKINS.size()).filter(func(q): return c.odds[Weapons.SKINS[q].r] > 0); var ids := ["varan","grifon","arktika","kobalt","osa","bars","strizh","knife","ritm","grom","sokol","iskra"]; var cw := (W - X0 * 2 - 70) / 8
	for k in all.size(): _put(item(ids[k % ids.size()], all[k], Vector2(cw, 98)), Vector2(X0 + (k % 8) * (cw + 10), 396 + (k / 8) * 106))
	var bar := Control.new(); bar.mouse_filter = 2; _put(bar, Vector2(0, 616)); bar.draw.connect(func():
		bar.draw_rect(Rect2(0, 0, W, 104), Color(.02,.025,.032,.86)); var x := X0
		for q in 5:
			if c.odds[q] <= 0: continue
			bar.draw_rect(Rect2(x, 30, 4, 40), Weapons.RCOL[q]); _txt(bar, Vector2(x + 12, 46), Weapons.RARITY[q], 14, GR, 0, -1, false); _txt(bar, Vector2(x + 12, 68), str(snappedf(c.odds[q] * 100, .1)).trim_suffix(".0") + "%", 19); x += 132)
	var b := UI.primary("ОТКРЫТЬ", func(): open_case(i), 26, Vector2(260, 60)) if n > 0 else UI.primary("КУПИТЬ ЗА %d" % c.price, func(): Game.stats.coins -= c.price; Game.stats["case%d" % i] += 1; Game.save(); Sfx.ui("buy"); case(i), 22, Vector2(260, 60)); b.disabled = n == 0 and Game.stats.coins < c.price; b.add_theme_font_override("font", UI.head); _put(b, Vector2(W - X0 - 260, 638), Vector2(260, 60))

func open_case(i: int) -> void:
	if Game.stats["case%d" % i] < 1: return
	Game.stats["case%d" % i] -= 1; var win := Weapons.roll(i); var back := Game.grant(win[0], win[1])      # результат сохранён до анимации
	var S := ui.size; var ov := ColorRect.new(); ov.color = Color(.035,.04,.05,.985); ov.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(ov); var rc: Color = Weapons.RCOL[Weapons.SKINS[win[1]].r]
	var tl := UI.lbl(Weapons.CASES[i].name.to_upper(), 34); tl.add_theme_font_override("font", UI.head); tl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); tl.offset_top = 34; tl.horizontal_alignment = 1; ov.add_child(tl)
	var roll := []; for k in 44: roll.append(win if k == 38 else Weapons.roll(i))
	for k in [36,37,38,39,40] + range(1, 36): _gun_tex(roll[k][0], roll[k][1])      # портреты готовятся, пока кейс падает
	# кейс падает, защёлки отщёлкиваются, крышка открывается
	var vc := SubViewportContainer.new(); vc.stretch = true; vc.mouse_filter = 2; vc.position = Vector2(S.x/2 - 480, 90); vc.size = Vector2(960, 540); ov.add_child(vc); var vp := Case3D.stage(Vector2i(960, 540)); vc.add_child(vp); var cs := Case3D.new(); vp.add_child(cs); cs.build(i); cs.rotation.y = -.35; cs.position.y = 2.2; vp.get_node("Cam").position = Vector3(0, 1.45, 4.3); vp.get_node("Cam").rotation.x = -.21
	var c1 := cs.create_tween(); c1.tween_property(cs, "position:y", 0.0, .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); c1.tween_callback(func(): Sfx.ui("land", -2)); c1.tween_interval(.3); c1.tween_callback(func(): Sfx.ui("reload_in", -2); cs.open(Weapons.RCOL[0].lerp(Color(1,.9,.6), .5))); c1.tween_interval(.8); await c1.finished
	if not is_instance_valid(ov): return
	vc.create_tween().tween_property(vc, "modulate:a", .22, .3)
	# лента: карточки едут под чертой, края гаснут
	var cw := 232.0; var hh := 196.0; var y := S.y / 2 - 98; var bg := ColorRect.new(); bg.color = Color(.01,.013,.017,.75); bg.position = Vector2(0, y - 14); bg.size = Vector2(S.x, hh + 28); ov.add_child(bg)
	var clip := Control.new(); clip.clip_contents = true; clip.position = Vector2(0, y); clip.size = Vector2(S.x, hh); ov.add_child(clip); var strip := Control.new(); clip.add_child(strip)
	for k in 44: var q: Array = roll[k]; var c := item(q[0], q[1], Vector2(cw - 10, hh)); c.position = Vector2(k * cw, 0); strip.add_child(c)
	for sd in 2: var fd := TextureRect.new(); var gt := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(.035,.04,.05,1)); g.set_color(1, Color(.035,.04,.05,0)); gt.gradient = g; fd.texture = gt; fd.flip_h = sd == 1; fd.expand_mode = 1; fd.position = Vector2(0 if sd == 0 else S.x - 300, y - 14); fd.size = Vector2(300, hh + 28); ov.add_child(fd)
	var mk := Control.new(); mk.position = Vector2(S.x/2, y - 14); ov.add_child(mk); mk.draw.connect(func(): mk.draw_rect(Rect2(-1.5, 0, 3, hh + 28), UI.ACC); mk.draw_colored_polygon([Vector2(-11,0),Vector2(11,0),Vector2(0,13)], UI.ACC); mk.draw_colored_polygon([Vector2(-11,hh+28),Vector2(11,hh+28),Vector2(0,hh+15)], UI.ACC))
	var end := -(38 * cw + cw / 2 - 5 - S.x / 2) + randf_range(-86, 86); var last := [0]
	var tw := ov.create_tween(); tw.tween_method(func(x: float): strip.position.x = x; var n := int((S.x/2 - x) / cw); if n != last[0]: last[0] = n; Sfx.ui("ui", -8, 1.2), S.x * .3, end, 5.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT); tw.tween_interval(.35)
	await tw.finished
	if not is_instance_valid(ov): return
	var s: Dictionary = Weapons.SKINS[win[1]]; Sfx.ui("win" if s.r >= 2 else "round", -4)
	for q in ov.get_children(): q.queue_free()
	# выпавшее: оружие крупно на отсвете своей редкости
	var gl := TextureRect.new(); var g2 := Gradient.new(); g2.set_color(0, Color(rc, .55)); g2.set_color(1, Color(rc, 0)); var t2 := GradientTexture2D.new(); t2.gradient = g2; t2.fill = 1; t2.fill_from = Vector2(.5,.5); t2.fill_to = Vector2(1,.5); gl.texture = t2; gl.expand_mode = 1; gl.mouse_filter = 2; gl.position = Vector2(S.x/2 - 620, 30); gl.size = Vector2(1240, 560); ov.add_child(gl)
	var hd := _viewer(ov, Rect2(S.x/2 - 520, 110, 1040, 420), win[0], win[1]); hd.scale = Vector3.ONE * .3; hd.create_tween().tween_property(hd, "scale", Vector3.ONE, .55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var h := Control.new(); h.mouse_filter = 2; h.position = Vector2(S.x/2 - 400, 48); ov.add_child(h); h.draw.connect(func(): _txt(h, Vector2(0, 18), "НОВЫЙ ПРЕДМЕТ" if not back else "УЖЕ ЕСТЬ, ВОЗВРАЩЕНО %d ЖЕТОНОВ" % back, 16, GR, 1, 800); _txt(h, Vector2(0, 58), "%s | %s" % [Weapons.D[win[0]].name, s.name], 38, Color.WHITE, 1, 800); h.draw_rect(Rect2(260, 70, 280, 4), rc); _txt(h, Vector2(0, 98), Weapons.RARITY[s.r], 17, rc.lightened(.2), 1, 800, false))
	var hb := HBoxContainer.new(); hb.alignment = 1; hb.add_theme_constant_override("separation", 12); ov.add_child(hb); hb.position = Vector2(S.x/2 - 300, S.y - 110); hb.size = Vector2(600, 56)
	hb.add_child(UI.btn("Дальше", func(): ov.queue_free(); case(i), 20, Vector2(190, 56))); hb.add_child(UI.primary("НАДЕТЬ", func(): Game.skins[win[0]] = win[1]; Game.save(); gun_id = win[0]; ov.queue_free(); inspect(win[0], win[1], inventory), 22, Vector2(190, 56)))
	if Game.stats["case%d" % i] > 0: hb.add_child(UI.btn("Ещё один", func(): ov.queue_free(); case(i); open_case(i), 20, Vector2(190, 56)))

## ---------- награды: лента уровней ----------
func path() -> void:
	_page("path"); _title("НАГРАДЫ", "Уровень %d, опыт %d из %d" % [Game.level(), Game.stats.xp, Game.xp_for(Game.level() + 1)]); var cw := 208.0; var L := Game.level()
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = 0; _put(sc, Vector2(X0, 150), Vector2(W - X0 * 2, 400)); var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 0); sc.add_child(hb)
	for l in range(2, 42):
		var r := Game.reward(l); var got: bool = l <= Game.stats.claimed; var can: bool = l == Game.stats.claimed + 1 and l <= L; var c := Control.new(); c.custom_minimum_size = Vector2(cw, 380); c.mouse_filter = 2; hb.add_child(c)
		c.draw.connect(func():
			c.draw_rect(Rect2(0, 34, cw, 6), Color(1,1,1,.13)); if l <= L: c.draw_rect(Rect2(0, 34, cw, 6), UI.BLUE)
			c.draw_circle(Vector2(cw/2, 37), 22, Color(.06,.07,.085)); c.draw_arc(Vector2(cw/2, 37), 21, 0, TAU, 40, UI.BLUE if l <= L else Color(1,1,1,.3), 2.5, true); _txt(c, Vector2(0, 45), str(l), 21, Color.WHITE if l <= L else GR, 1, cw))
		var z := Vector2(cw - 14, 176); var k: Control
		if r[0] == "skin": k = item(r[1], r[2], z)
		elif r[0] == "case": k = case_card(r[1], z, r[2], func(): case(r[1]))
		else:
			k = Control.new(); k.mouse_filter = 2; k.draw.connect(func():
				k.draw_texture_rect(_grad(UI.ACC), Rect2(0, 0, z.x, 132), false)
				for q in 3: var o := Vector2(z.x/2 + (q - 1) * 24, 66 - (q % 2) * 12); k.draw_circle(o, 26, Color(.62,.36,.06)); k.draw_circle(o - Vector2(0, 2), 25, UI.ACC); k.draw_arc(o - Vector2(0, 2), 17, 0, TAU, 30, Color(.6,.35,.05), 3, true)
				k.draw_rect(Rect2(0, 128, z.x, 4), UI.ACC); _txt(k, Vector2(1, 150), "%d жетонов" % r[1], 14, Color.WHITE, 0, -1, false))
		k.position = Vector2(7, 80); c.add_child(k); k.modulate.a = .4 if got else 1.0
		var fn := func(): var bk := Game.claim(l); Sfx.ui("win", -8); path(); toast("Уже есть: возвращено %d жетонов" % bk if bk > 0 else "Награда за уровень %d получена" % l)
		var b := UI.primary("ЗАБРАТЬ", fn, 18, Vector2(cw - 14, 46)) if can else UI.btn("Получено" if got else ("Сначала прошлая" if l <= L else "Закрыто"), func(): pass, 15, Vector2(cw - 14, 46)); b.disabled = not can; b.position = Vector2(7, 268); b.size = Vector2(cw - 14, 46); c.add_child(b)
	await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_horizontal = int(maxf(0, (Game.stats.claimed - 3) * cw))

## ---------- матч ----------
func play() -> void:
	_page("play"); var L := Game.last; if L.mode == "bomb" and L.map == "hangar": L.map = "bazar"
	if L.mode == "range": L.map = "train"
	elif L.map == "train": L.map = "dune"
	_title("ВЫБОР МАТЧА", "Одиночный матч с ботами. С друзьями — вкладка «Друзья»"); var ks := Game.MODES.keys(); var n := ks.size(); var mw := (W - X0 * 2 - 10 * (n - 1)) / n
	for i in n:
		var k: String = ks[i]; var on: bool = L.mode == k; var b := _tile(Vector2(X0 + i * (mw + 10), 140), Vector2(mw, 128), func(): L.mode = k; play(), func(b: Button):
			_txt(b, Vector2(12, 30), Game.MODES[k].name.to_upper(), 18, Color.WHITE if on else Color(.8,.84,.89), 0, mw - 16)
			if on: b.draw_rect(Rect2(0, 0, mw, 4), UI.BLUE)
			, on)
		var d := UI.lbl(Game.MODES[k].desc, 13, GR); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.position = Vector2(12, 40); d.custom_minimum_size.x = mw - 22; d.size = Vector2(mw - 22, 84); d.mouse_filter = 2; b.add_child(d)
	var ms := Game.MAPS.keys().filter(func(k): return (k == "train") == (L.mode == "range")); var cw := (W - X0 * 2 - 42) / 4
	for i in ms.size():
		var k: String = ms[i]; var on: bool = L.map == k; var no: bool = k == "hangar" and L.mode == "bomb"
		var b := _tile(Vector2(X0 + i * (cw + 14), 278), Vector2(cw, 212), func(): L.map = k; play(), func(b: Button):
			var q := Color(.35,.35,.38) if no else (Color.WHITE if on else Color(.62,.64,.68)); b.draw_texture_rect_region(_img("bg/%s.jpg" % k), Rect2(2, 2, cw - 4, 208), Rect2(maxf(0, 320 - 180 * (cw - 4) / 208), 0, minf(640, 360 * (cw - 4) / 208), minf(360, 640 * 208 / (cw - 4))), q); b.draw_rect(Rect2(2, 152, cw - 4, 58), Color(.02,.025,.03,.72)); b.draw_texture_rect(_mini(k), Rect2(cw - 66, 10, 54, 54), false, Color(1,1,1,.85))
			_txt(b, Vector2(16, 180), Game.MAPS[k].name.to_upper(), 24, q); _txt(b, Vector2(16, 200), "Без точек для заряда" if no else Game.MAPS[k].desc, 13, GR, 0, cw - 26, false)
			if on: b.draw_rect(Rect2(1, 1, cw - 2, 210), Color(.55,.9,.4), false, 3); b.draw_circle(Vector2(26, 26), 13, Color(.35,.65,.25)); b.draw_polyline([Vector2(20,26), Vector2(25,31), Vector2(33,20)], Color.WHITE, 3, true)
			); b.disabled = no; b.add_theme_stylebox_override("disabled", UI.sb(DK, 0, 1, LN))
	var o := _box(Vector2(X0, 500), Vector2(W - X0 * 2 - 290, 0), false); o.add_child(UI.row("Сложность ботов", UI.opts(Game.DIFFS, L.diff, func(i): L.diff = i)))
	if L.mode in ["bomb", "tdm"]: o.add_child(UI.row("Сторона", UI.opts(["Рейдеры","Щит","Случайно"], L.side, func(i): L.side = i)))
	if L.mode == "bomb": o.add_child(UI.row("Раундов до победы", UI.opts(["4","7","13"], [4,7,13].find(L.rounds), func(i): L.rounds = [4,7,13][i])))
	var go := UI.primary("НАЧАТЬ", func(): Game.save(); Game.start(L.duplicate()), 34, Vector2(260, 84)); go.add_theme_font_override("font", UI.head); _put(go, Vector2(W - X0 - 260, 606), Vector2(260, 84))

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

## ---------- сеть ----------
var nmode := "bomb"
var nmap := "bazar"
func net() -> void:
	_page("net")
	if not Net.lobby_changed.is_connected(_net_upd): Net.lobby_changed.connect(_net_upd); Net.found_changed.connect(_net_upd); Net.failed.connect(func(w): toast(w); _net_upd())
	if not Net.on: Net.search()
	_title("ИГРА С ДРУЗЬЯМИ", "", (func(): Net.leave(); net()) if Net.on else Callable()); var v := _box(Vector2(X0, 142), Vector2(W - X0 * 2, 558))
	if Net.on: _lobby(v); return
	v.add_child(UI.lbl("Все телефоны должны быть в одной сети Wi-Fi или подключены к точке доступа одного из вас. Можно играть вместе против ботов или друг против друга", 16, Color(.7,.75,.82))); v.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(UI.row("Режим", UI.opts(["Закладка","Командный","Каждый за себя","Гонка","Оборона"], ["bomb","tdm","ffa","race","waves"].find(nmode), func(i): nmode = ["bomb","tdm","ffa","race","waves"][i], 16))); v.add_child(UI.row("Карта", UI.opts(["Дюна","Базар","Порт 17","Ангар"], ["dune","bazar","port","hangar"].find(nmap), func(i): nmap = ["dune","bazar","port","hangar"][i], 16))); v.add_child(UI.row("Сложность ботов", UI.opts(Game.DIFFS, Game.last.diff, func(i): Game.last.diff = i, 16)))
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
		for id in l: var p: Dictionary = Net.lobby[id]; var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UI.sb(Color(.13,.155,.195), 0)); var r := HBoxContainer.new(); pc.add_child(r); var n := UI.lbl(p.nick + ("  (хост)" if id == 1 else ""), 19); n.size_flags_horizontal = 3; r.add_child(n); r.add_child(UI.lbl("%s, %d" % [p.rank, p.mmr], 17, UI.ACC)); c.add_child(pc)
		if teams and l.size() < 5: c.add_child(UI.lbl("Ботов: %d" % (5 - l.size()), 16, Color(.6,.65,.72)))
	if teams: v.add_child(UI.btn("Сменить команду", Net.swap_team, 20, Vector2(0, 54)))
	if Net.host: v.add_child(UI.primary("НАЧАТЬ", Net.launch, 26, Vector2(0, 64)))
	else: v.add_child(UI.lbl("Ждём, пока хост начнёт игру", 19))

## ---------- прочее ----------
func settings() -> void:
	_page("settings"); _title("НАСТРОЙКИ"); var v := _box(Vector2(X0, 138), Vector2(W - X0 * 2, 566)); var s := UI.settings(_pic, func():
		var l := LayoutEdit.new(); l.done = func(): pass; ui.add_child(l)); s.size_flags_vertical = 3; v.add_child(s)

func stats() -> void:
	_page("stats"); _title("СТАТИСТИКА", "", home); var v := _box(Vector2(X0, 142), Vector2(620, 0)); var s := Game.stats
	for q in [["Уровень", Game.level()], ["Опыт", "%d из %d" % [s.xp, Game.xp_for(Game.level() + 1)]], ["Матчей", s.games], ["Побед", "%d (%d%%)" % [s.wins, 100 * s.wins / maxi(1, s.games)]], ["Убийств", s.kills], ["Смертей", s.deaths], ["Убийств на смерть", "%.2f" % (float(s.kills) / maxi(1, s.deaths))], ["Попаданий в голову", "%d%%" % (100 * s.hs / maxi(1, s.kills))], ["Лучшая волна", s.best_wave], ["Рейтинг", "%d, %s" % [s.mmr, Game.rank()]]]:
		var x := UI.lbl(str(q[1]), 21); x.horizontal_alignment = 2; v.add_child(UI.row(q[0], x))

func credits() -> void:
	_page("credits"); _title("ОБ ИГРЕ", "", home); var v := _box(Vector2(X0, 142), Vector2(W - X0 * 2, 0))
	for q in ["VANTA STRIKE. Самостоятельная игра, не связана с Valve и Ubisoft.", "Бойцы: Ravok, mshaheerz, CC BY 4.0. Перекрашены, анимации заменены.", "Руки, оружие и анимации от первого лица, CC BY 4.0: ccransh, DJMaesen (bumstrum), creationwasteland, Oleg Anufriev, tris09, eNse7en, Armored Wave, r4m, Oxenci, Rotuma, Aleksandr Goncharov, Langvey, HYQQM, drcrazzie, vitvitskyi, rileylewandowski. Собрано в birkmann/zugriff, добавлены раскраски.", "Гранаты и заряд: Sint 3D Arsenal, Sint.fyi, CC BY 4.0.", "Анимации бойцов: Mixamo (Adobe).", "Предметы и текстуры: Poly Haven, CC0.", "Шрифт: Oswald, SIL Open Font License 1.1.", "Лицензия CC BY 4.0: creativecommons.org/licenses/by/4.0", "Движок: Godot Engine, лицензия MIT."]: var l := UI.lbl(q, 19); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and cur != "home": home()
