class_name Hud extends CanvasLayer
var m: Match
var c: Control            # холст
var stick := Vector2.ZERO
var stick_id := -1
var stick_o := Vector2.ZERO
var stick_p := Vector2.ZERO
var look_id := -1
var btns := {}            # id пальца -> имя
var jump := false
var hit_t := 0.0
var hit_kill := false
var hit_head := false
var hurts := []
var panel: Control
var panel_kind := ""
var final_xp := 0
var final_coins := 0
var final_mmr := 0
var level_up := false
var radar_tex: ImageTexture
var show_score := false
var font: Font
const HIDE_XY := Vector2(-999, -999)

func _ready() -> void:
	layer = 5; c = Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.theme = UI.theme(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(_paint); font = c.get_theme_default_font(); process_mode = Node.PROCESS_MODE_ALWAYS
	var im := Image.create(m.map.W, m.map.H, false, Image.FORMAT_RGBA8)
	for z in m.map.H:
		for x in m.map.W:
			var q := m.map.ch(x, z); im.set_pixel(x, z, Color(0,0,0,0) if q == "#" else (Color(.62,.67,.74,.95) if q in [".",","] else (Color(.46,.51,.58,.95) if q in ["r","d"] else (Color(.72,.72,.66,.95) if q in ["p","^","v","<",">"] else Color(.27,.3,.35,.95)))))
	for s in m.map.sites:
		for z in range(int(s.rect.position.y/2), int(s.rect.end.y/2)):
			for x in range(int(s.rect.position.x/2), int(s.rect.end.x/2)): im.set_pixel(x, z, im.get_pixel(x, z).lerp(Color(1,.55,.15,.95), .4))
	radar_tex = ImageTexture.create_from_image(im)

func blocked() -> bool: return panel != null or m.over and panel_kind == "final"
func held(n: String) -> bool: return n in btns.values()
func firing() -> bool: return held("fire") or held("fire2")
func take_jump() -> bool: var j := jump; jump = false; return j or held("jump")
func hitmarker(hs: bool, k: bool) -> void: hit_t = .28; hit_head = hs; hit_kill = k
func hurt_from(p: Vector3, a: float) -> void: hurts.append({"p": p, "t": 1.2, "a": a})
func on_round() -> void: close()

# ---------- касания ----------
func top_btns() -> Dictionary:
	var d := {"pause": Rect2(204, 12, 44, 44), "score": Rect2(254, 12, 44, 44)}
	if m.player and m.can_buy(m.player): d["buy"] = Rect2(204, 64, 118, 44)
	return d
## Оружие справа сверху: активное крупно, остальные под ним
func slot_rects() -> Array:
	var o := []; var W := c.size.x; var cur := (m.player if m.player else m.me).cur; var x := W - 14.0
	for i in 4: o.append(Rect2())
	o[cur - 1] = Rect2(W - 214, 10, 200, 58)
	for i in [3, 2, 1, 0]:
		if i != cur - 1: x -= 64; o[i] = Rect2(x, 74, 60, 34); x -= 4
	return o
func _vis(n: String) -> bool:
	if n == "fire2": return Game.cfg.left_fire
	if n == "use": return m.can_plant(m.player) or m.can_defuse(m.player)
	if n == "ads": return m.player.wdef().has("scope")
	if n == "look": return m.player.cur != 4
	if n == "reload": return m.player.wdef().cls != "knife" and m.player.cur != 4
	return true

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: _pause() if panel == null else close()
			KEY_B: buy_menu() if panel == null else close()
			KEY_TAB: show_score = true
	elif e is InputEventKey and not e.pressed and e.physical_keycode == KEY_TAB: show_score = false
	if m.player == null: return
	if e is InputEventScreenTouch:
		if not e.pressed: _release(e.index); return
		if panel: return
		var p: Vector2 = c.get_global_transform_with_canvas().affine_inverse() * e.position
		var tb := top_btns()
		for n in tb:
			if tb[n].grow(6).has_point(p):
				get_viewport().set_input_as_handled(); Sfx.ui("ui", -8)
				match n:
					"pause": _pause()
					"buy": buy_menu()
					"score": show_score = not show_score
				return
		if not m.player.alive:
			if p.y > c.size.y * .72 and absf(p.x - c.size.x / 2) < 150 and m.mode == "bomb" and not Net.on: Engine.time_scale = 2.0 if Engine.time_scale == 1.0 else 1.0
			else: m.player.next_spec()
			return
		var sr := slot_rects()
		for i in 4:
			if sr[i].has_point(p): m.player.select(i + 1); return
		for n in TouchPad.DEF:
			if _vis(n) and TouchPad.pos(n, c.size).distance_to(p) < TouchPad.rad(n) * 1.12:
				btns[e.index] = n
				match n:
					"ads": m.player.toggle_ads()
					"jump": jump = true; m.player.want_crouch = false
					"crouch": m.player.want_crouch = not m.player.want_crouch
					"reload": m.player.start_reload()
					"swapw": m.player.cycle(1)
					"look": m.player.inspect()
				return
		if (p.x < c.size.x * .42) != Game.cfg.swap and stick_id < 0: stick_id = e.index; stick_o = p; stick_p = p; stick = Vector2.ZERO
		elif look_id < 0: look_id = e.index
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick_p = c.get_global_transform_with_canvas().affine_inverse() * e.position; var v := (stick_p - stick_o) / 74.0
			if v.length() > 1.25: stick_o = stick_p - v.normalized() * 1.25 * 74.0
			v = v.limit_length(1.0); stick = Vector2(v.x, -v.y) if v.length() > .12 else Vector2.ZERO
		elif e.index == look_id or btns.get(e.index, "") in ["fire","fire2","ads","jump","use"]:
			if panel == null: m.player.look_in += e.relative * .17

func _release(i: int) -> void:
	btns.erase(i)
	if i == stick_id: stick_id = -1; stick = Vector2.ZERO
	if i == look_id: look_id = -1
func _drop_touches() -> void: btns.clear(); stick_id = -1; look_id = -1; stick = Vector2.ZERO

# ---------- панели ----------
func close() -> void:
	if panel: panel.queue_free(); panel = null
	panel_kind = ""; get_tree().paused = false
	if not Game.touch and m.player: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _open(k: String, sz: Vector2) -> VBoxContainer:
	close(); _drop_touches(); panel_kind = k; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = UI.theme(); add_child(root); panel = root
	var dim := ColorRect.new(); dim.color = Color(0,0,0,.45); dim.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(dim)
	var pc := PanelContainer.new(); pc.custom_minimum_size = sz; root.add_child(pc); pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pc.add_child(v); return v

func _pause() -> void:
	if m.over: return
	var v := _open("pause", Vector2(860, 610)); get_tree().paused = not Net.on
	var h := HBoxContainer.new(); var t := UI.lbl("Пауза", 30); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t); h.add_child(UI.btn("Выйти в меню", func(): Game.save(); Game.to_menu())); h.add_child(UI.primary("Продолжить", close, 20, Vector2(0,50))); v.add_child(h)
	var s := UI.settings(m.apply_picture, func():
		var l := LayoutEdit.new(); l.done = func(): pass; panel.add_child(l)); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)

## Закупка: колонки-сетка поверх игры, цена в углу, силуэт в середине
func buy_menu() -> void:
	var a := m.player
	if a == null or not m.can_buy(a): return
	_open("buy", Vector2(10, 10)); panel.get_child(1).queue_free(); var S := c.size; var free := m.price(a, "varan") == 0; (panel.get_child(0) as ColorRect).color = Color(.02,.03,.04,.62)
	var P := func(n: Control, p: Vector2, z: Vector2): panel.add_child(n); n.position = p; n.size = z
	var groups := [["СНАРЯЖЕНИЕ",["armor","helmet","kit"]],["ПИСТОЛЕТЫ",["iskra","sokol","kobalt"]],["ПП И ДРОБОВИКИ",["osa","ritm","molot","grom"]],["ВИНТОВКИ",["bars","varan","grifon","strizh","arktika"]],["ГРАНАТЫ",["he","flash","smoke","fire"]]]
	var gap := 8.0; var W := minf(S.x - 120, 1180); var cw := (W - gap * 4) / 5; var x0 := (S.x - W) / 2; var hh := 104.0
	var top := Control.new(); top.mouse_filter = 2; P.call(top, Vector2(x0, 22), Vector2(W, 56)); top.draw.connect(func():
		top.draw_rect(Rect2(0, 0, W, 56), Color(.03,.035,.045,.82)); top.draw_rect(Rect2(0, 54, W, 2), UI.BLUE); top.draw_string(UI.head, Vector2(18, 38), "ЗАКУПКА", 0, -1, 28, Color.WHITE)
		top.draw_string(UI.head, Vector2(0, 39), "БЕСПЛАТНО" if free else "$%d" % a.money, 1, W, 30, Color(.55,.9,.45)))
	P.call(UI.primary("ГОТОВО", close, 20, Vector2(150, 44)), Vector2(x0 + W - 156, 28), Vector2(150, 44))
	for gi in groups.size():
		var g: Array = groups[gi]; var x := x0 + gi * (cw + gap); var y := 122.0; var t := UI.lbl(g[0], 18, Color(.78,.84,.9)); t.add_theme_font_override("font", UI.head); P.call(t, Vector2(x + 4, 88), Vector2(cw, 28))
		for id in g[1]:
			if m.mode == "bomb" and Weapons.SIDE.get(id, a.side) != a.side: continue
			if id == "kit" and (a.side != 1 or m.mode != "bomb"): continue
			var p := m.price(a, id); var nm: String = {"armor":"Бронежилет","helmet":"Броня и шлем","kit":"Набор сапёра"}.get(id, Weapons.D[id].name if Weapons.D.has(id) else "")
			var have: bool = (id == "armor" and a.armor >= 100) or (id == "helmet" and a.helmet and a.armor >= 100) or (id == "kit" and a.kit) or (id in Weapons.NADES and id in a.nades) or (Weapons.D.has(id) and Weapons.D[id].slot != 4 and a.slots[Weapons.D[id].slot] != null and a.slots[Weapons.D[id].slot].id == id)
			var ok: bool = a.money >= p or free; var b := UI.btn("", func():
				if m.buy(a, id): buy_menu(), 16, Vector2(cw, hh))
			b.disabled = not ok; P.call(b, Vector2(x, y), Vector2(cw, hh)); y += hh + gap
			var bc := Color(.45,.85,.4) if have else Color(1,1,1,.07)
			for q in [["normal", Color(.10,.115,.135,.86)], ["hover", Color(.2,.23,.27,.92)], ["pressed", Color(.3,.36,.42,.95)], ["disabled", Color(.06,.07,.08,.8)]]: b.add_theme_stylebox_override(q[0], UI.sb(q[1], 0, 2 if have else 1, bc))
			b.draw.connect(func():
				var al := 1.0 if ok else .32; var ic := Weapons.icon(id); var w := minf(cw - 30, 150)
				if ic: b.draw_texture_rect(ic, Rect2((cw - w) / 2, 18, w, w * .45), false, Color(1,1,1,al))
				elif id == "kit": b.draw_rect(Rect2(cw/2 - 26, 34, 52, 30), Color(.6,.8,1,al), false, 3); b.draw_line(Vector2(cw/2 - 10, 34), Vector2(cw/2 + 10, 34), Color(.6,.8,1,al), 7); b.draw_line(Vector2(cw/2, 40), Vector2(cw/2, 58), Color(.6,.8,1,al), 4); b.draw_line(Vector2(cw/2 - 9, 49), Vector2(cw/2 + 9, 49), Color(.6,.8,1,al), 4)
				else:
					var o := Vector2(cw / 2 - (18 if id == "helmet" else 0), 46); b.draw_colored_polygon([o + Vector2(-19,-22), o + Vector2(-8,-22), o + Vector2(0,-14), o + Vector2(8,-22), o + Vector2(19,-22), o + Vector2(16,22), o + Vector2(-16,22)], Color(.9,.94,.98,al))
					if id == "helmet": b.draw_arc(o + Vector2(44, 6), 15, PI, TAU, 20, Color(.9,.94,.98,al), 9); b.draw_rect(Rect2(o + Vector2(24, 6), Vector2(40, 6)), Color(.9,.94,.98,al))
				b.draw_string(font, Vector2(9, hh - 10), nm, 0, cw - 16, 15, Color(.95,.97,1,al))
				if not free: b.draw_string(UI.head, Vector2(0, 21), "$%d" % p, 2, cw - 9, 17, Color(.55,.9,.45) if ok else Color(.85,.35,.3)))

func show_final() -> void:
	if Game.auto: return
	var v := _open("final", Vector2(760, 0)); var win := m.result == "ПОБЕДА"
	var t := UI.lbl(m.result if m.mode != "range" else "Тренировка окончена", 46, UI.ACC if win else Color(.95,.4,.35)); t.horizontal_alignment = 1; v.add_child(t)
	var s := UI.lbl("%s   ·   %s" % [Game.MODES[m.mode].name, Game.MAPS[m.map.id].name], 20, Color(.7,.75,.82)); s.horizontal_alignment = 1; v.add_child(s)
	var g := HBoxContainer.new(); g.alignment = 1; g.add_theme_constant_override("separation", 46); v.add_child(g)
	for q in [["Убийства", m.me.kills], ["Смерти", m.me.deaths], ["Помощь", m.me.assists], ["Опыт", "+%d" % final_xp], ["Жетоны", "+%d" % final_coins], ["Рейтинг", "%+d" % final_mmr]]:
		var b := VBoxContainer.new(); var x := UI.lbl(str(q[1]), 38); x.horizontal_alignment = 1; b.add_child(x); var y := UI.lbl(q[0], 17, Color(.65,.7,.78)); y.horizontal_alignment = 1; b.add_child(y); g.add_child(b)
	if level_up: var l := UI.lbl("Новый уровень: %d. Бонус: 200 жетонов" % Game.level(), 20, Color(.6,1,.6)); l.horizontal_alignment = 1; v.add_child(l)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	h.add_child(UI.btn("В меню", Game.to_menu, 22, Vector2(0,60)))
	if not Net.on: h.add_child(UI.primary("Ещё раз", func(): Game.start(Game.match_opts), 22, Vector2(0,60)))
	for q in h.get_children(): q.size_flags_horizontal = 3

# ---------- отрисовка ----------
func _process(dt: float) -> void:
	hit_t = maxf(0, hit_t - dt)
	for h in hurts: h.t -= dt
	hurts = hurts.filter(func(h): return h.t > 0)
	if panel_kind == "buy" and m.player and not m.can_buy(m.player): close()
	c.queue_redraw()

func txt(p: Vector2, s: String, fs: int, col := Color.WHITE, al := 0, w := -1.0) -> void:
	c.draw_string_outline(font, p, s, al, w, fs, 5, Color(0,0,0,col.a * .55)); c.draw_string(font, p, s, al, w, fs, col)
func _disc(r: Rect2) -> void: TouchPad.plate(c, r, 9, Color(.035,.05,.07,.66), Color(.62,.74,.84,.45), 1.3)
func plate(r: Rect2, col := Color(.03,.04,.05,.62)) -> void: c.draw_style_box(UI.sb(col, 0, 0, Color(), 0), r)

func _paint() -> void:
	var S := c.size; var a: Actor = m.player if m.player else m.me
	if a == null: return
	if m.player and a.alive and m.player.scoped(): _scope(S)
	if a.blind > 0 and m.player: c.draw_rect(Rect2(Vector2.ZERO, S), Color(1,1,1, clampf(a.blind / 1.6, 0, 1)))
	for h in hurts:
		var ang := 0.0; var v: Vector3 = h.p - a.global_position; ang = atan2(v.x, -v.z) + a.yaw; var q := S/2 + Vector2(sin(ang), -cos(ang)) * 150; var tn := Vector2(cos(ang), sin(ang)); var nn := Vector2(sin(ang), -cos(ang))
		c.draw_colored_polygon([q - tn*46, q + nn*18, q + tn*46, q + nn*4], Color(1,.16,.1, minf(1, h.t)))
	if a.alive and a.hp < 35 and m.player:
		var k := (1 - a.hp / 35.0) * (.3 + .1 * sin(m.now * 5))
		for i in 6: c.draw_rect(Rect2(i*9, i*9, S.x - i*18, S.y - i*18), Color(.8,.05,.03, k * (1 - i/6.0)), false, 9)
	if a.alive: _cross(S, a)
	if hit_t > 0:
		var col := Color(1,.25,.2) if hit_kill else (Color(1,.8,.2) if hit_head else Color.WHITE); col.a = minf(1, hit_t * 6); var r := 9.0 + (6 if hit_kill else 0) + (.28 - hit_t) * 18
		for q in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]: c.draw_line(S/2 + q*r, S/2 + q*(r+9), col, 2.5, true)
	_top(S); _radar(a); _feed(S)
	if a.alive: _stats(S, a)
	elif m.player: _dead(S)
	_objective(S, a)
	if m.banner_t > 0 and panel == null:
		var k := clampf(m.banner_t * 2, 0, 1); var y := S.y * .2; c.draw_rect(Rect2(S.x*.5-330, y-44, 660, 84), Color(.04,.05,.07,.6*k)); c.draw_rect(Rect2(S.x*.5-330, y+38, 660, 3), Color(m.banner_col, k))
		txt(Vector2(0, y), m.banner, 32, Color(m.banner_col, k), 1, S.x); txt(Vector2(0, y+27), m.banner_sub, 18, Color(.9,.92,.96,k), 1, S.x)
	if m.player and panel == null: _touch(S)
	if show_score: _score(S)
	if Game.cfg.fps: txt(Vector2(196, 26), "%d к/с" % Engine.get_frames_per_second(), 15, Color(.7,1,.7))

func _cross(S: Vector2, a: Actor) -> void:
	if m.player == null or m.player.scoped() or a.wdef().cls == "sniper" and not a.ads or a.cur == 4 and a.trig: 
		if m.player and a.wdef().cls == "sniper" and not a.ads: c.draw_circle(S/2, 2, Color(1,1,1,.5))
		return
	var f := S.y / 2 / tan(deg_to_rad(m.player.cam.fov / 2)); var rv: float = 1 - Game.cfg.recoil_view; var o := S/2 + Vector2(-tan(deg_to_rad(a.punch.y * rv)), -tan(deg_to_rad(a.punch.x * rv))) * f
	Cross.draw(c, o, tan(deg_to_rad(a.spread())) * f * .8 if Game.cfg.cr_dyn else 0.0, m.player.aimed != null)

func _scope(S: Vector2) -> void:
	var r := S.y * .46; var o := S/2; var k := Color(0,0,0,1); c.draw_rect(Rect2(0,0,o.x-r,S.y), k); c.draw_rect(Rect2(o.x+r,0,S.x-o.x-r,S.y), k); c.draw_rect(Rect2(o.x-r-1,0,2*r+2,o.y-r), k); c.draw_rect(Rect2(o.x-r-1,o.y+r,2*r+2,S.y), k)
	c.draw_arc(o, r*1.21, 0, TAU, 96, k, r*.42, true); c.draw_arc(o, r, 0, TAU, 96, Color(.15,.17,.2), 3, true); c.draw_line(o-Vector2(r,0), o+Vector2(r,0), k, 1.5); c.draw_line(o-Vector2(0,r), o+Vector2(0,r), k, 1.5)
	for i in range(1,5): c.draw_line(o+Vector2(-7,i*r*.13), o+Vector2(7,i*r*.13), k, 1.5)
	c.draw_circle(o, 2, Color(1,.2,.15))

func fmt(t: float) -> String: t = maxf(0, ceilf(t)); return "%d:%02d" % [int(t)/60, int(t)%60]

func _top(S: Vector2) -> void:
	var x := S.x/2; var mid := ""; var col := Color.WHITE
	match m.mode:
		"bomb": mid = "ЗАРЯД" if m.bomb_state == "planted" else fmt(m.time_left); col = Color(1,.35,.25) if m.bomb_state == "planted" else (Color(1,.85,.4) if m.phase == "freeze" else Color.WHITE)
		"waves": mid = "Волна %d" % m.wave if m.wave_buy <= 0 else fmt(m.wave_buy)
		"range": mid = "Полигон"
		_: mid = fmt(m.time_left)
	var DK := Color(.03,.04,.05,.72); c.draw_rect(Rect2(x-46, 0, 92, 34), DK); hd(Vector2(x-60, 27), mid, 25 if mid.length() < 7 else 18, col, 1, 120)
	if m.mode in ["bomb","tdm"]:
		var my := m.me.team
		for i in 2:
			var t := my if i == 0 else 1 - my; var tc: Color = Game.TEAM_COL[t]; var bx := x - 46 if i == 0 else x + 1.0
			c.draw_rect(Rect2(bx, 35, 45, 28), DK); c.draw_rect(Rect2(bx, 61, 45, 2), tc); hd(Vector2(bx, 57), str(m.scores[t]), 22, tc.lightened(.25), 1, 45); var j := 0
			for q in m.actors:
				if q.team != t: continue
				var px := x - 50 - 44 * (j + 1) if i == 0 else x + 50 + 44 * j; var r := Rect2(px, 4, 40, 40); c.draw_rect(r, Color(tc.darkened(.55), .85) if q.alive else Color(.05,.055,.065,.6)); var av = _ava(q)
				if av: c.draw_texture_rect(av, r, false, Color.WHITE if q.alive else Color(.35,.35,.38,.55))
				c.draw_rect(Rect2(px, 44, 40, 4), Color(0,0,0,.6))
				if q.alive: c.draw_rect(Rect2(px, 44, 40 * (q.hp / 100.0 if q.team == my else 1.0), 4), tc)
				else: c.draw_line(r.position + Vector2(10,10), r.end - Vector2(10,10), Color(1,.3,.25,.8), 3, true); c.draw_line(r.position + Vector2(30,10), r.position + Vector2(10,30), Color(1,.3,.25,.8), 3, true)
				if q == m.me: c.draw_rect(r, Color(1,1,1,.8), false, 1.5)
				j += 1
	elif m.mode in ["ffa","race"]:
		var l := m.actors.duplicate(); l.sort_custom(func(a, b): return (a.race_i if m.mode == "race" else a.kills) > (b.race_i if m.mode == "race" else b.kills)); var ld: Actor = l[0]
		txt(Vector2(x-200, 70), ("%s: %d из %d" % [ld.nick, ld.race_i+1, Weapons.RACE.size()]) if m.mode == "race" else ("%s: %d    Ты: %d" % [ld.nick, ld.kills, m.me.kills]), 17, Color(.9,.93,.97), 1, 400)
	elif m.mode == "waves" and m.wave_buy <= 0: txt(Vector2(x-200, 70), "Осталось: %d" % (m.wave_queue + m.alive_n(0)), 17, Color(1,.8,.6), 1, 400)
	if m.player:
		var tb := top_btns(); _disc(tb.pause); var p: Vector2 = tb.pause.get_center(); c.draw_rect(Rect2(p.x-8,p.y-9,5,18), Color.WHITE); c.draw_rect(Rect2(p.x+3,p.y-9,5,18), Color.WHITE)
		_disc(tb.score); p = tb.score.get_center(); for i in 3: var bh: float = [9,18,13][i]; c.draw_rect(Rect2(p.x-10+i*8, p.y+9-bh, 5, bh), Color.WHITE)
		if tb.has("buy"): TouchPad.plate(c, tb.buy, 9, Color(.035,.05,.07,.72), UI.ACC, 1.6); c.draw_string(UI.head, tb.buy.position + Vector2(0,28), "МАГАЗИН", 1, tb.buy.size.x, 18, UI.ACC)

static var avs := {}
func _ava(q: Actor) -> Texture2D:
	var n: String = q.body.ch_name if q.body else "fighter_t"
	if not avs.has(n): var p := "res://assets/icons/av_%s.png" % n; avs[n] = load(p) if ResourceLoader.exists(p) else null
	return avs[n]
func _radar(a: Actor) -> void:
	var o := Vector2(98, 98); var R := 86.0; var k := 2.6     # пикселей на метр
	c.draw_circle(o, R + 3, Color(.05,.07,.10,.5)); var who: Actor = a if a.alive or m.player == null or m.player.spec == null else m.player.spec
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var p0 := Vector2(who.global_position.x, who.global_position.z)
	for i in 40: var d := Vector2.from_angle(TAU*i/40) * R; pts.append(o + d); var w := p0 + (d / k).rotated(-who.yaw); uv.append(Vector2(w.x / (m.map.W*2.0), w.y / (m.map.H*2.0)))
	c.draw_colored_polygon(pts, Color(1,1,1,.85), uv, radar_tex); c.draw_arc(o, R+2, 0, TAU, 64, Color(1,1,1,.3), 2, true)
	var pr := func(w: Vector3) -> Vector2: return o + ((Vector2(w.x, w.z) - p0) * k).rotated(who.yaw).limit_length(R - 6)
	for s in m.map.sites: var p: Vector2 = pr.call(s.pos); txt(p + Vector2(-20, 7), s.name, 19, Color(1,.75,.3), 1, 40)
	for q in m.actors:
		if not q.alive or q == who: continue
		var p: Vector2 = pr.call(q.global_position)
		if q.team == m.me.team:
			var d := Vector2(0,-1).rotated(who.yaw - q.yaw); c.draw_circle(p, 5, Color(.45,.75,1)); c.draw_line(p, p + d*9, Color(.45,.75,1), 2.5)
			if q.bomb: c.draw_circle(p, 2.5, Color(1,.4,.1))
		elif m.actors.any(func(f): return f is Bot and f.team == m.me.team and f.target == q) or (m.player and m.player.assist_target == q) or m.noises.any(func(n): return n.a == q and n.r > 40): c.draw_circle(p, 5, Color(1,.22,.18))
	if m.bomb_state in ["dropped","planted"] and (m.bomb_state == "planted" or m.me.team == 0): c.draw_circle(pr.call(m.bomb_pos), 5 + 2*sin(m.now*8), Color(1,.5,.1))
	c.draw_colored_polygon([o + Vector2(0,-9), o + Vector2(6,7), o + Vector2(-6,7)], Color.WHITE)

func _feed(S: Vector2) -> void:
	var y := 118.0
	for f in m.feed:
		var ag: float = m.now - f.t
		if ag > 6: continue
		var al := clampf(6 - ag, 0, 1); var fs := 16; var w1 := font.get_string_size(f.k, 0, -1, fs).x; var w2 := font.get_string_size(f.v, 0, -1, fs).x; var iw := 58.0; var hw := (20.0 if f.hs else 0.0) + (16.0 if f.wall else 0.0); var W := w1 + w2 + iw + hw + 36; var x := S.x - W - 14
		c.draw_rect(Rect2(x, y, W, 28), Color(.04,.05,.07,(.78 if f.me else .5)*al)); if f.me: c.draw_rect(Rect2(x, y, W, 28), Color(.86,.16,.16,.95*al), false, 2)
		c.draw_string(font, Vector2(x+10, y+20), f.k, 0, -1, fs, Color(Game.TEAM_COL[f.ks], al)); var ic := Weapons.icon(f.id); var cx := x + 16 + w1
		if ic: c.draw_texture_rect(ic, Rect2(cx, y+3, iw, 22), false, Color(1,1,1,al))
		else: c.draw_string(font, Vector2(cx, y+20), {"bomb":"взрыв","fall":"упал","he":"граната","fire":"огонь"}.get(f.id, ""), 1, iw, 14, Color(1,1,1,al))
		cx += iw + 4
		if f.wall: c.draw_rect(Rect2(cx+2, y+6, 5, 16), Color(1,1,1,.7*al)); c.draw_line(Vector2(cx-2,y+14), Vector2(cx+12,y+14), Color(1,1,1,al), 1.5); cx += 16
		if f.hs: c.draw_circle(Vector2(cx+8, y+12), 6, Color(1,.4,.3,al)); c.draw_rect(Rect2(cx+4, y+15, 8, 6), Color(1,.4,.3,al)); c.draw_circle(Vector2(cx+8,y+12), 2, Color(0,0,0,al)); cx += 20
		c.draw_string(font, Vector2(cx+6, y+20), f.v, 0, -1, fs, Color(Game.TEAM_COL[f.vs], al)); y += 32

const LB := Color(.93, .80, .54)      # янтарные цифры; после выстрела и убийства на миг белеют
var pk := 0
var pm := 0
var ks_t := -9.0
var am_t := -9.0
func hd(p: Vector2, s: String, fs: int, col := LB, al := 0, w := -1.0) -> void:
	c.draw_string_outline(UI.head, p, s, al, w, fs, 4, Color(0,0,0,col.a * .4)); c.draw_string(UI.head, p, s, al, w, fs, col)
func _stats(S: Vector2, a: Actor) -> void:
	var cx := S.x / 2; var y := S.y - 22; var wm: int = a.wst().mag if a.wst() else 0
	if a.kills > pk: ks_t = m.now
	if wm < pm: am_t = m.now
	pk = a.kills; pm = wm; var kg := clampf(1.0 - (m.now - ks_t) / .9, 0, 1); var ag := clampf(1.0 - (m.now - am_t) / .18, 0, 1)
	if kg > 0:      # луч над эмблемой за убийство
		for i in 6: var bw := (46.0 - i * 7) * (.5 + kg * .5); c.draw_polygon([Vector2(cx - bw * .35, y - 10), Vector2(cx + bw * .35, y - 10), Vector2(cx + bw, y - 10 - 150 * kg), Vector2(cx - bw, y - 10 - 150 * kg)], [Color(1,.82,.4,.17*kg), Color(1,.82,.4,.17*kg), Color(1,.75,.3,0), Color(1,.75,.3,0)])
		c.draw_arc(Vector2(cx, y - 9), 21 + (1 - kg) * 34, 0, TAU, 48, Color(1,.85,.5,kg), 3, true)
	for i in 9: c.draw_rect(Rect2(cx - 330 + i * 12, S.y - 76 + i * 3, 660 - i * 24, 76 - i * 3), Color(0,0,0,.045))
	var hc := LB if a.hp > 35 else Color(1,.36,.3); hd(Vector2(cx - 232, y), str(ceili(a.hp)), 36, hc); var hw := UI.head.get_string_size(str(ceili(a.hp)), 0, -1, 36).x
	c.draw_rect(Rect2(cx - 232, y + 7, 72, 3), Color(1,1,1,.16)); c.draw_rect(Rect2(cx - 232, y + 7, 72 * a.hp / 100, 3), hc)
	if a.armor > 0:
		var x := cx - 222 + maxf(hw, 50) + 8; c.draw_colored_polygon([Vector2(x,y-20), Vector2(x+16,y-20), Vector2(x+16,y-9), Vector2(x+8,y-1), Vector2(x,y-9)], LB); hd(Vector2(x+22, y), str(ceili(a.armor)) + ("+" if a.helmet else ""), 22)
	# эмблема отряда и убийства за матч
	c.draw_line(Vector2(cx - 118, y - 10), Vector2(cx - 34, y - 10), Color(LB, .3), 2); c.draw_line(Vector2(cx + 34, y - 10), Vector2(cx + 118, y - 10), Color(LB, .3), 2)
	c.draw_arc(Vector2(cx, y - 9), 21, 0, TAU, 40, LB, 2.5, true); c.draw_polyline([Vector2(cx - 11, y - 18), Vector2(cx, y + 3), Vector2(cx + 11, y - 18)], LB, 4, true); c.draw_line(Vector2(cx - 5, y - 18), Vector2(cx + 5, y - 18), LB, 3)
	c.draw_rect(Rect2(cx - 13, y - 55, 26, 22), Color(.05,.08,.12,.8)); hd(Vector2(cx - 13, y - 38), str(a.kills), 17, LB.lerp(Color.WHITE, kg), 1, 26)
	var w = a.wst(); var d := a.wdef()
	if w and d.cls != "knife":
		var ms := str(w.mag); var mw := UI.head.get_string_size(ms, 0, -1, 36).x; var low: bool = w.mag <= d.mag * .25; hd(Vector2(cx + 140, y), ms, 36, (Color(1,.42,.32) if low else LB).lerp(Color.WHITE, ag)); hd(Vector2(cx + 150 + mw, y), "∞" if m.free_ammo(a) else str(w.res), 22, Color(LB, .8))
		c.draw_rect(Rect2(cx + 140, y + 7, 72, 3), Color(1,1,1,.16)); c.draw_rect(Rect2(cx + 140, y + 7, 72.0 * w.mag / d.mag, 3), LB); var rx := cx + 190 + mw
		for i in 3: c.draw_rect(Rect2(rx, y - 16 + i * 6, 11, 3), Color(LB, .7))
	else: hd(Vector2(cx + 140, y - 3), d.name, 22)
	var sr := slot_rects()
	for i in 4:
		var r: Rect2 = sr[i]; var on := a.cur == i+1; var id := ""
		if i < 3: id = a.slots[i+1].id if a.slots[i+1] else ""
		elif a.nades.size(): id = a.nades[a.nade_i if on else 0]
		if on: c.draw_rect(r, Color(.05,.08,.12,.42)); c.draw_rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), LB)
		else: c.draw_rect(r, Color(.05,.08,.12,.34 if id != "" else .16))
		var ic: Texture2D = Weapons.icon(id) if id != "" else null
		if ic: var ih := (r.size.y - 10); c.draw_texture_rect(ic, Rect2(r.get_center() - Vector2(ih * 2.22, ih) / 2, Vector2(ih * 2.22, ih)) if on else Rect2(r.position + Vector2(3, 5), Vector2(54, 24)), false, Color(1,1,1,1.0 if on else .62))
		if i == 3 and a.nades.size() > 1: txt(r.end + Vector2(-14, -3), str(a.nades.size()), 13)
	if m.mode in ["bomb","waves"]: hd(Vector2(16, 214), "$%d" % a.money, 23, Color(.6,.95,.55))
	if a.bomb: plate(Rect2(12, 224, 150, 30), Color(.8,.3,.05,.75)); txt(Vector2(12, 245), "Заряд у тебя", 16, Color.WHITE, 1, 150)
	if a.kit: txt(Vector2(14, 246), "Набор сапёра", 16, Color(.6,.8,1))

func _objective(S: Vector2, a: Actor) -> void:
	if not a.alive or m.mode != "bomb": return
	var s := ""; var need := 3.0
	if a.use_t > 0: need = 3.0 if a.team == 0 else (5.0 if a.kit else 10.0); s = "Установка заряда" if a.team == 0 else "Обезвреживание"
	elif m.can_plant(a): s = "Удерживай «Действие», чтобы поставить заряд" if Game.touch else "Удерживай E, чтобы поставить заряд"
	elif m.can_defuse(a): s = "Удерживай «Действие», чтобы обезвредить" if Game.touch else "Удерживай E, чтобы обезвредить"
	if s == "": return
	txt(Vector2(0, S.y*.68), s, 20, Color(1,.9,.6), 1, S.x)
	if a.use_t > 0: c.draw_rect(Rect2(S.x/2-150, S.y*.7, 300, 10), Color(0,0,0,.6)); c.draw_rect(Rect2(S.x/2-148, S.y*.7+2, 296*clampf(a.use_t/need,0,1), 6), UI.ACC)

func _dead(S: Vector2) -> void:
	var t := ""
	if m.respawns.has(m.player): t = "Возрождение через %d" % ceili(m.respawns[m.player])
	elif m.player.spec and m.player.spec != m.player and m.player.spec.team == m.player.team: t = "Наблюдение: " + m.player.spec.nick + ("  (касание — следующий)" if Game.touch else "")
	else: t = "Ты выбыл"
	txt(Vector2(0, S.y - 34), t, 21, Color.WHITE, 1, S.x)
	if m.mode == "bomb" and Game.touch and not Net.on: plate(Rect2(S.x/2-110, S.y-120, 220, 46), Color(UI.ACC,.85)); c.draw_string(font, Vector2(S.x/2-110, S.y-90), "Ускорить ×2" if Engine.time_scale < 1.5 else "Обычная скорость", 1, 220, 19, Color(.1,.07,.03))

func _touch(S: Vector2) -> void:
	if not Game.touch or not m.player.alive: return
	var al: float = Game.cfg.btn_alpha
	if stick_id >= 0: c.draw_circle(stick_o, 74, Color(.05,.06,.08,al*.5)); c.draw_arc(stick_o, 74, 0, TAU, 48, Color(1,1,1,al*.6), 2, true); c.draw_circle(stick_o + (stick_p-stick_o).limit_length(74), 32, Color(1,1,1,al*.75))
	else: var h := Vector2(S.x*(.83 if Game.cfg.swap else .17), S.y*.72); c.draw_arc(h, 74, 0, TAU, 48, Color(1,1,1,al*.4), 2, true); c.draw_circle(h, 28, Color(1,1,1,al*.25))
	for n in TouchPad.DEF:
		if _vis(n): TouchPad.draw(c, ("knife" if n.begins_with("fire") and m.player.wdef().cls == "knife" else n), TouchPad.pos(n, S), TouchPad.rad(n), held(n) or (n == "crouch" and m.player.want_crouch) or (n == "ads" and m.player.ads), maxf(al, .9) if n == "use" else al, UI.ACC if n == "use" else Color.WHITE)

func _score(S: Vector2) -> void:
	var W := 860.0; var x := S.x/2 - W/2; var y := 96.0; plate(Rect2(x, y, W, 500), Color(.05,.06,.08,.93)); var l := m.actors.duplicate(); if m.mode == "waves": l = l.filter(func(a): return a.team == 1)
	l.sort_custom(func(a, b): return (a.team < b.team) if a.team != b.team and a.team < 10 else a.kills > b.kills)
	txt(Vector2(x+24, y+34), "%s, %s" % [Game.MODES[m.mode].name, Game.MAPS[m.map.id].name], 20)
	for h in [["Убийства",430],["Смерти",540],["Помощь",640],["Деньги" if m.mode == "bomb" else "Оружие",740]]: txt(Vector2(x+h[1], y+34), h[0], 15, Color(.65,.7,.78), 1, 100)
	y += 48; var lt := -1
	for a in l:
		if a.team < 10 and a.team != lt: lt = a.team; c.draw_rect(Rect2(x+12, y, W-24, 26), Color(Game.TEAM_COL[lt], .25)); txt(Vector2(x+24, y+20), Game.TEAM_NAME[lt], 16, Game.TEAM_COL[lt]); y += 28
		if a == m.me: c.draw_rect(Rect2(x+12, y, W-24, 32), Color(1,1,1,.09))
		var col := Color.WHITE if a.alive else Color(.5,.53,.58); txt(Vector2(x+28, y+23), a.nick + ("" if a.alive else "  (выбыл)"), 18, col)
		for q in [[a.kills,430],[a.deaths,540],[a.assists,640]]: txt(Vector2(x+q[1], y+23), str(q[0]), 18, col, 1, 100)
		txt(Vector2(x+740, y+23), (str(a.money) if a.team == m.me.team else "?") if m.mode == "bomb" else a.wdef().name, 16, col, 1, 110); y += 34
