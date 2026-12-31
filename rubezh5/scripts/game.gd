extends Node
## Глобальные настройки, прогресс, параметры матча.

const MODES := {
	"bomb": {"name":"Закладка","desc":"5 на 5, раунды и экономика. Рейдеры ставят заряд, Щит обороняет точки A и B."},
	"tdm": {"name":"Командный бой","desc":"5 на 5 с возрождениями. Победа за 50 убийств."},
	"ffa": {"name":"Каждый за себя","desc":"Восемь бойцов, союзников нет. Первый до 25 убийств."},
	"race": {"name":"Гонка стволов","desc":"Каждое убийство даёт новый ствол. Последнее убийство — ножом."},
	"waves": {"name":"Оборона","desc":"Ты и два союзника против десяти нарастающих волн."},
	"range": {"name":"Полигон","desc":"Неподвижные мишени и всё оружие бесплатно. Тренируй отдачу."},
}
const MAPS := {
	"dune": {"name":"Дюна","desc":"Длинная с дверями и туннели"},
	"bazar": {"name":"Базар","desc":"Дворец, центр и туннели"},
	"port": {"name":"Порт 17","desc":"Контейнеры и склад"},
	"train": {"name":"Полигон 01","desc":"Стена с оружием и живые мишени"},
	"hangar": {"name":"Ангар","desc":"Малая арена для быстрых боёв"},
}
const DIFFS := ["Новичок","Боец","Ветеран","Элита"]
const TEAM_NAME := ["Рейдеры","Щит"]
const TEAM_COL := [Color(0.96,0.62,0.22), Color(0.36,0.66,1.0)]
const SAVE := "user://save.json"

var cfg := {"sens":1.0,"ads_sens":0.7,"assist":true,"autofire":false,"btn_scale":1.0,"btn_alpha":0.55,"vol":0.8,"shadows":true,"scale3d":1.0,"gfx":2,"auto_gfx":true,"shq":2,"fps":false,"left_fire":true,"cross":0,"cr_gap":4.0,"cr_len":9.0,"cr_thick":2.0,"cr_alpha":1.0,"cr_dot":true,"cr_out":true,"cr_dyn":true,"cr_t":false,"sens_y":1.0,"accel":0.0,"gyro":0,"gyro_sens":1.0,"gyro_y":1.0,"gyro_ix":false,"gyro_iy":false,"blood":true,"nick":"Игрок","knife":"knife","fov":62.0,"gamma":1.0,"contrast":1.0,"sat":1.0,"shake":1.0,"recoil_view":0.5,"swap":false,"layout":{}}
var stats := {"xp":0,"kills":0,"deaths":0,"hs":0,"wins":0,"games":0,"best_wave":0,"coins":500,"mmr":1000,"case0":1,"case1":0,"case2":0,"claimed":1}
var skins := {}          # надето: оружие -> номер раскраски
var owned := {}          # "varan:5" -> true
const RANKS := [[0,"Рекрут"],[950,"Боец"],[1100,"Сержант"],[1250,"Старшина"],[1400,"Лейтенант"],[1550,"Капитан"],[1750,"Майор"],[2000,"Полковник"],[2300,"Легенда"]]
var last := {"mode":"bomb","map":"bazar","diff":1,"side":2,"rounds":7}
var match_opts := {}
var auto := false     # игру ведёт бот (автотест)
var touch := false
var persist := true
var notice := ""
var open_page := ""

var DEF := {}
func _ready() -> void:
	DEF = cfg.duplicate(true)
	touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "--touch": touch = true
		if a == "--nosave": persist = false
	load_save()
	apply()

func load_save() -> void:
	if not persist or not FileAccess.file_exists(SAVE): return
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(j) != TYPE_DICTIONARY: return
	for pair in [["cfg",cfg],["stats",stats],["last",last]]:
		var src = j.get(pair[0], {})
		if typeof(src) != TYPE_DICTIONARY: continue
		for k in pair[1]:
			if src.has(k) and (typeof(src[k]) == typeof(pair[1][k]) or typeof(src[k]) == TYPE_FLOAT):
				pair[1][k] = int(src[k]) if typeof(pair[1][k]) == TYPE_INT else src[k]
	if typeof(j.get("skins")) == TYPE_DICTIONARY:
		for k in j.skins:
			if Weapons.D.has(k): skins[k] = clampi(int(j.skins[k]), 0, Weapons.SKINS.size() - 1)
	if typeof(j.get("owned")) == TYPE_DICTIONARY: owned = j.owned
	for k in skins:
		if skins[k] > 0 and not owned.has("%s:%d" % [k, skins[k]]): skins[k] = 0
	cfg.gfx = clampi(cfg.gfx, 0, 3); cfg.shq = clampi(cfg.shq, 0, 3)
	if not cfg.knife in Weapons.KNIVES: cfg.knife = "knife"
	if not MODES.has(last.mode): last.mode = "bomb"
	if not MAPS.has(last.map): last.map = "bazar"
	last.diff = clampi(last.diff, 0, 3)

func save() -> void:
	if not persist: return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"cfg":cfg,"stats":stats,"skins":skins,"owned":owned,"last":last}))

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(cfg.vol, 0.0001)))
	var v := get_viewport(); v.scaling_3d_scale = clampf(cfg.scale3d * minf(1.0, 1080.0 / maxf(DisplayServer.window_get_size().y, 1)), 0.4, 1.0)      # на экранах 2K трёхмерная картинка не выше 1080 строк
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][cfg.gfx]; v.mesh_lod_threshold = [5.0, 3.0, 1.6, .7][cfg.gfx]
	RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096][cfg.shq], cfg.shq < 3); RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 3, 4][cfg.shq])
	var m = get_tree().current_scene
	if m and "map" in m and m.map is GameMap and m.map.sun: m.map.light_quality()
## Готовые наборы: низко, нормально, высоко, максимум
func preset(i: int) -> void: cfg.auto_gfx = false; _preset(i)
var _slow := 0.0
var _seen := 0.0
## Телефон не справляется (меньше 38 кадров почти всё время 12 секунд) — графика на ступень ниже, пока игрок не выбрал её сам
func watch_fps(dt: float) -> void:
	if not cfg.auto_gfx or not OS.has_feature("mobile") or cfg.gfx == 0: return
	_seen += dt
	if _seen < 6.0: return      # первые секунды идёт подгрузка
	if Engine.get_frames_per_second() < 38: _slow += dt
	if _seen > 18.0:
		if _slow > 8.0: _preset(cfg.gfx - 1); save(); var m = get_tree().current_scene; if m and m.has_method("_say"): m._say("Графика: " + ["низко", "нормально", "высоко"][cfg.gfx], "Снижена, чтобы игра шла плавно. Изменить: Настройки, Изображение", Color(1, .85, .5), 4)
		_seen = 3.0; _slow = 0.0
func _preset(i: int) -> void: cfg.gfx = i; cfg.shq = i; cfg.scale3d = [.6, .8, 1.0, 1.0][i]; apply()

func level() -> int: return level_of(stats.xp)
static func level_of(xp: int) -> int: return 1 + int(sqrt(xp / 250.0))
static func xp_for(l: int) -> int: return (l - 1) * (l - 1) * 250

func has(id: String, i: int) -> bool: return i == 0 or owned.has("%s:%d" % [id, i])
## Возвращает доллары за дубликат (0, если раскраска новая)
func grant(id: String, i: int) -> int:
	if has(id, i):
		var back := int(Weapons.RPRICE[Weapons.SKINS[i].r] * .35); stats.coins += back; save(); return back
	owned["%s:%d" % [id, i]] = true; save(); return 0
## Награда за уровень: ["coins", n] | ["case", тип, n] | ["skin", оружие, раскраска]
func reward(l: int) -> Array:
	if l % 5 == 0:
		var rar := 4 if l % 20 == 0 else (3 if l % 10 == 0 else 2); var pool := []
		for i in range(1, Weapons.SKINS.size()):
			if Weapons.SKINS[i].r == rar: pool.append(i)
		var ids: Array = Weapons.ORDER + Weapons.KNIVES
		return ["skin", ids[(l * 7 + 4) % ids.size()], pool[(l / 5) % pool.size()]]
	if l % 5 == 3: return ["case", 2 if l > 25 else (1 if l > 10 else 0), 2]
	if l % 2 == 0: return ["case", 1 if l > 14 else 0, 1]
	return ["coins", 100 + l * 15]
func claim(l: int) -> int:
	if l != stats.claimed + 1 or l > level(): return -1
	stats.claimed = l; var r := reward(l); var back := 0
	match r[0]:
		"coins": stats.coins += r[1]
		"case": stats["case%d" % r[1]] += r[2]
		"skin": back = grant(r[1], r[2])
	save(); return back
func rank_i() -> int:
	var r := 0
	for i in RANKS.size():
		if stats.mmr >= RANKS[i][0]: r = i
	return r
func rank() -> String: return RANKS[rank_i()][1]
func rate(win: bool, k: int, d: int, diff: int) -> int:
	var hard: float = [.6, 1.0, 1.35, 1.7][diff]; var v := 25.0 * hard + clampf(k - d, -5, 12) if win else -25.0 / hard + clampf((k - d) * .6, -4, 9)
	var n := maxi(100, stats.mmr + roundi(v)); var dl: int = n - stats.mmr; stats.mmr = n; return dl

func start(o: Dictionary) -> void:
	match_opts = o
	Engine.time_scale = 1.0
	get_tree().paused = false
	if DisplayServer.get_name() == "headless": get_tree().change_scene_to_file("res://match.tscn"); return
	_loading(); _go()

func to_menu() -> void:
	if Net.on: Net.leave()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://main.tscn")

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED: save()

const TIPS := ["Стреляй короткими очередями: первые пули летят точнее", "Выстрел в голову наносит в 4,5 раза больше урона", "Шаг и присед почти не слышны", "Дым закрывает обзор ботам тоже", "Остановись перед выстрелом: на бегу разброс больше", "Молотов выгоняет противника из укрытия", "С ножом в руках ты бежишь быстрее"]
var load_ui: CanvasLayer
## Экран загрузки: картинка карты, режим и совет
func _loading() -> void:
	if load_ui: load_ui.queue_free()
	load_ui = CanvasLayer.new(); load_ui.layer = 90; add_child(load_ui); var id: String = match_opts.get("map", "dune")
	var r := TextureRect.new(); r.texture = load("res://assets/bg/%s.jpg" % id); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.modulate = Color(.62, .62, .62); load_ui.add_child(r)
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.theme = UI.theme(); load_ui.add_child(c); var tip: String = TIPS.pick_random()
	c.draw.connect(func():
		var h := c.size.y; c.draw_rect(Rect2(0, h - 170, c.size.x, 170), Color(.04, .045, .05, .82)); c.draw_rect(Rect2(0, h - 170, c.size.x, 3), UI.ACC)
		c.draw_string(UI.head, Vector2(60, h - 100), MAPS[id].name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color.WHITE); c.draw_string(UI.head, Vector2(60, h - 54), MODES[match_opts.get("mode", "bomb")].name.to_upper() + "   " + MAPS[id].desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.LB)
		c.draw_string(UI.head, Vector2(60, h - 20), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, .6)))
func _go() -> void:
	for i in 3: await get_tree().process_frame
	get_tree().change_scene_to_file("res://match.tscn"); await get_tree().process_frame; await get_tree().process_frame; var l := load_ui; load_ui = null
	if l == null: return
	for i in 4: await get_tree().process_frame
	var t := create_tween().set_parallel(); for q in l.get_children(): t.tween_property(q, "modulate:a", 0.0, .35)
	t.chain().tween_callback(l.queue_free)
