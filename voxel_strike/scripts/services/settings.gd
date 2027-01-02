extends Node
## Настройки и локальный профиль. ConfigFile с версией и проверкой диапазонов.
signal changed(key: String)
const PATH := "user://settings.cfg"
const VERSION := 2                 ## 2 — шкалы как в CS: старые числа не переносятся
## ключ: [значение, мин, макс, шаг] для чисел, [значение] для флагов, [значение, варианты] для списков
const DEF := {
	# управление
	"sens": [2.5, 0.1, 8.0, 0.05], "sens_scope": [1.0, 0.01, 3.0, 0.01], "sens_v": [1.0, 0.0, 2.0, 0.05], "invert_y": [false],
	"crouch_toggle": [1, ["Удержание", "Переключение"]], "walk_toggle": [1, ["Удержание", "Переключение"]], "auto_reload": [true],
	"layout": [0, ["Два пальца", "Три пальца", "Четыре пальца", "Левша"]],
	"joy_type": [0, ["Плавающий", "Закреплённый"]], "joy_dead": [0.16, 0.02, 0.4, 0.01], "vibration": [true],
	"gyro": [0, ["Выкл.", "Всегда", "Только с оптикой"]], "gyro_x": [1.0, -3.0, 3.0, 0.1], "gyro_y": [1.0, -3.0, 3.0, 0.1],
	"gyro_bias_x": [0.0, -1.0, 1.0, 0.0001], "gyro_bias_y": [0.0, -1.0, 1.0, 0.0001], "gyro_bias_z": [0.0, -1.0, 1.0, 0.0001],
	# игра
	"lang": [0, ["Русский", "English"]], "difficulty": [1, ["Спокойно", "Ровно", "Остро"]],
	"hud_scale": [1.0, 0.9, 1.1, 0.01], "hud_color": [0, ["Цвет команды", "Белый", "Ярко-белый", "Голубой", "Синий", "Фиолетовый", "Красный", "Оранжевый", "Жёлтый", "Зелёный", "Аквамарин", "Розовый"]],
	"text_scale": [1.0, 0.85, 1.3, 0.05], "hitmarker": [false], "less_flash": [false], "less_motion": [false],
	"team_color": [0, ["Синий и охра", "Бирюза и янтарь", "Белый и красный"]], "teamid": [0, ["Метка, имя и здоровье", "Метка и имя", "Метка", "Выкл."]],
	"vm_preset": [0, ["Рабочий стол", "Классика", "Своё"]], "vm_fov": [60.0, 60.0, 68.0, 1.0], "vm_x": [1.0, -2.0, 2.5, 0.1], "vm_y": [1.0, -2.0, 2.0, 0.1], "vm_z": [-1.0, -2.0, 2.0, 0.1],
	"hand": [0, ["Правая", "Левая"]], "tracers": [true], "inventory": [false], "bob": [true],
	"minimap": [true], "radar_center": [true], "radar_rotate": [true], "radar_alpha": [0.63, 0.0, 1.0, 0.01], "radar_size": [1.0, 0.8, 1.3, 0.05], "radar_zoom": [0.7, 0.25, 1.0, 0.05], "radar_square": [false],
	"rezoom": [true], "scope_inacc": [true], "scope_width": [1.0, 1.0, 6.0, 1.0],
	"show_fps": [0, ["Никогда", "При плохих условиях", "Всегда"]], "fps_poor": [25.0, 1.0, 100.0, 1.0],
	# видео
	"brightness": [2.2, 1.0, 4.0, 0.05], "boost": [true], "preset": [1, ["Низкое", "Среднее", "Высокое", "Очень высокое", "Своё"]],
	"res_scale": [0.85, 0.5, 1.0, 0.05], "shadows": [1, ["Выкл.", "Низкое", "Среднее", "Высокое"]], "msaa": [0, ["Нет", "2X MSAA", "4X MSAA", "8X MSAA"]], "particles": [1, ["Низкое", "Среднее", "Высокое"]], "relief": [2, ["Выкл.", "Только свет", "Объём", "Объём, высокое"]],
	"fps": [1, ["30", "60", "90", "120", "Без предела"]], "vsync": [false], "auto_quality": [true],
	# звук
	"vol_master": [0.9, 0.0, 1.0, 0.01], "vol_sfx": [1.0, 0.0, 1.0, 0.01], "vol_ambient": [0.5, 0.0, 1.0, 0.01], "vol_ui": [0.6, 0.0, 1.0, 0.01],
	"vol_start": [1.0, 0.0, 1.0, 0.01], "vol_end": [1.0, 0.0, 1.0, 0.01], "vol_uplink": [1.0, 0.0, 1.0, 0.01], "vol_ten": [1.0, 0.0, 1.0, 0.01]}
const PRESETS := [{"res_scale": 0.7, "shadows": 0, "msaa": 0, "particles": 0, "relief": 1}, {"res_scale": 0.85, "shadows": 1, "msaa": 0, "particles": 1, "relief": 2}, {"res_scale": 1.0, "shadows": 2, "msaa": 1, "particles": 2, "relief": 3}, {"res_scale": 1.0, "shadows": 3, "msaa": 2, "particles": 2, "relief": 3}]
const VM_PRESETS := [{"vm_fov": 60.0, "vm_x": 1.0, "vm_y": 1.0, "vm_z": -1.0}, {"vm_fov": 68.0, "vm_x": 2.5, "vm_y": 0.0, "vm_z": -1.5}]
var v: Dictionary = {}
var crosshairs: Array[Dictionary] = []
var crosshair_id := 0
var layouts: Dictionary = {}      ## ключ раскладки -> {кнопка: [x, y, масштаб, прозрачность]}
var matches: Array = []           ## последние локальные матчи
var skins := {}                    ## ствол -> расцветка
var pid := ""                     ## личный ID: создаётся один раз на этом телефоне
var career := empty_career()
var pending := {}                 ## незаконченный матч
var nick := "KEDR"                ## позывной на этом телефоне, никуда не отправляется
var relief_now := 2               ## действующий уровень: автоснижение может его уменьшить
var _timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k: String in DEF: v[k] = DEF[k][0]
	I18n.install()
	load_file()
	if not _good_id(pid):
		pid = make_id()
		save()
	flush_match()
	apply_all()

func num(k: String) -> float: return float(v[k])
func flag(k: String) -> bool: return bool(v[k])
func idx(k: String) -> int: return int(v[k])

func put(k: String, value: Variant) -> void:
	v[k] = _safe(k, value)
	_apply(k)
	changed.emit(k)
	_group(k, "preset", PRESETS)
	_group(k, "vm_preset", VM_PRESETS)
	_timer = 0.8

## Готовый набор меняет связанные строки, ручная правка строки переключает набор на «Своё».
func _group(k: String, head: String, sets: Array) -> void:
	if k == head and idx(head) < sets.size():
		for x: String in sets[idx(head)]:
			v[x] = sets[idx(head)][x]
			_apply(x)
			changed.emit(x)
	elif (sets[0] as Dictionary).has(k):
		v[head] = sets.size()
		for i in sets.size(): if sets[i].keys().all(func(x: String) -> bool: return is_equal_approx(float(sets[i][x]), float(v[x]))): v[head] = i
		changed.emit(head)

## Сброс перечисленных строк к исходным значениям.
func reset_keys(keys: Array) -> void:
	for k: String in keys:
		v[k] = DEF[k][0]
		_apply(k)
		changed.emit(k)
	_timer = 0.8

func db(k: String) -> float: return linear_to_db(maxf(num(k), 0.0001))

func _process(dt: float) -> void:
	if _timer > 0.0:
		_timer -= dt
		if _timer <= 0.0: save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _timer > 0.0: save()

static func _safe(k: String, value: Variant) -> Variant:
	var d: Array = DEF[k]
	if d[0] is bool: return value if value is bool else d[0]
	if d[0] is float:
		if not (value is float or value is int) or not is_finite(float(value)): return d[0]
		return clampf(float(value), d[1], d[2])
	if not (value is int or value is float): return d[0]
	return clampi(int(value), 0, (d[1] as Array).size() - 1)

func snapshot() -> Dictionary:
	return {"v": v.duplicate(), "c": crosshairs.duplicate(true), "ci": crosshair_id, "l": layouts.duplicate(true)}

func restore(s: Dictionary) -> void:
	v = s.v.duplicate()
	crosshairs.assign(s.c.duplicate(true))
	crosshair_id = s.ci
	layouts = s.l.duplicate(true)
	apply_all()
	for k: String in v: changed.emit(k)
	changed.emit("crosshair")
	changed.emit("hud_layout")
	save()

func crosshair() -> Dictionary: return crosshairs[crosshair_id]

func touch_crosshair() -> void:
	changed.emit("crosshair")
	_timer = 0.8

func save() -> void:
	var c := ConfigFile.new()
	c.set_value("meta", "version", VERSION)
	for k: String in v: c.set_value("settings", k, v[k])
	c.set_value("crosshair", "active", crosshair_id)
	var l: Array = []
	for x in crosshairs: l.append(CrosshairData.encode(x))
	c.set_value("crosshair", "profiles", l)
	c.set_value("hud", "layouts", layouts)
	c.set_value("profile", "matches", matches)
	c.set_value("profile", "nick", nick)
	c.set_value("profile", "career", career)
	c.set_value("profile", "id", pid)
	c.set_value("profile", "skins", skins)
	c.set_value("profile", "pending", pending)
	c.save(PATH)
	_timer = 0.0

func load_file() -> void:
	crosshairs.assign(CrosshairData.presets())
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	var m: Variant = c.get_value("profile", "matches", [])
	if m is Array: matches = m.filter(func(x: Variant) -> bool: return x is Dictionary)
	var cr: Variant = c.get_value("profile", "career", null)
	if cr is Dictionary and cr.get("all") is Dictionary and cr.get("full") is Dictionary and cr.get("guns") is Dictionary:
		career = empty_career()
		career.all.merge(cr.all, true)
		career.full = cr.full
		career.guns = cr.guns
	else:                                # матчи до 0.7.0 входят в общий счёт
		for i in range(matches.size() - 1, -1, -1): _add_career(matches[i])
	var pd: Variant = c.get_value("profile", "pending", {})
	if pd is Dictionary: pending = pd
	set_nick(str(c.get_value("profile", "nick", nick)))
	pid = str(c.get_value("profile", "id", ""))
	var sk: Variant = c.get_value("profile", "skins", {})
	if sk is Dictionary: skins = sk
	_timer = 0.0
	if int(c.get_value("meta", "version", 1)) < VERSION:
		v["lang"] = _safe("lang", c.get_value("settings", "lang", 0))
		return
	for k: String in DEF: v[k] = _safe(k, c.get_value("settings", k, DEF[k][0]))
	var l: Variant = c.get_value("crosshair", "profiles", [])
	var got: Array[Dictionary] = []
	if l is Array:
		for s: Variant in l:
			var x := CrosshairData.decode(str(s))
			if not x.is_empty(): got.append(x)
	if not got.is_empty(): crosshairs = got
	crosshair_id = clampi(int(c.get_value("crosshair", "active", 0)), 0, crosshairs.size() - 1)
	var h: Variant = c.get_value("hud", "layouts", {})
	if h is Dictionary: layouts = h

## Статистика за всё время: all — счёт по всем матчам, full — матчи с подробным учётом, guns — по стволам.
static func empty_career() -> Dictionary:
	return {"all": {"matches": 0, "wins": 0, "losses": 0, "draws": 0, "left": 0, "kills": 0, "deaths": 0, "shots": 0, "hits": 0, "best": 0, "streak": 0, "top_streak": 0}, "full": {}, "guns": {}}

func level() -> Array: return Skins.level(Skins.xp(career.full, career.all.wins))

## Расцветка ствола; после сброса статистики закрытая не показывается.
func skin(gun: String) -> String:
	var s: String = str(skins.get(gun, ""))
	return s if Skins.need_level(s) <= level()[0] else ""

func add_match(m: Dictionary) -> void:
	pending = {}
	matches.push_front(m)
	if matches.size() > 30: matches.resize(30)
	_add_career(m)
	save()

func _add_career(m: Dictionary) -> void:
	var a: Dictionary = career.all
	var won := int(m.get("won", 0))
	a.matches += 1
	a[["losses", "wins", "draws", "left"][clampi(won, 0, 3)]] += 1
	for k: String in ["kills", "deaths", "shots", "hits"]: a[k] += int(m.get(k, 0))
	a.best = maxi(a.best, int(m.get("kills", 0)))
	a.streak = a.streak + 1 if won == 1 else 0
	a.top_streak = maxi(a.top_streak, a.streak)
	if not m.get("full", false): return
	for k in MatchStats.SUMS: career.full[k] = int(career.full.get(k, 0)) + int(m.get(k, 0))
	for g: String in m.get("guns", {}):
		var t: Dictionary = career.guns.get_or_add(g, {})
		for k: String in m.guns[g]: t[k] = int(t.get(k, 0)) + int(m.guns[g][k])

## Черновик идущего матча: сохраняется после каждого раунда.
func hold_match(m: Dictionary) -> void:
	pending = m
	save()

func flush_match() -> void:
	if not pending.is_empty(): add_match(pending)

func reset_stats() -> void:
	career = empty_career()
	matches.clear()
	pending = {}
	save()

## Десять случайных цифр вида VS-123-456-7890. Сервера нет, поэтому совпадение не исключено, но почти невероятно.
static func make_id() -> String:
	var b := Crypto.new().generate_random_bytes(8)
	var n := 1000000000 + (b.decode_u64(0) & 0x7fffffffffffffff) % 9000000000
	var t := str(n)
	return "VS-%s-%s-%s" % [t.left(3), t.substr(3, 3), t.right(4)]

static func _good_id(t: String) -> bool:
	var r := RegEx.create_from_string("^VS-[1-9]\\d{2}-\\d{3}-\\d{4}$")
	return r.search(t) != null

func set_nick(t: String) -> void:
	t = t.strip_edges().replace("\n", "").left(12)
	nick = t if t != "" else "KEDR"
	_timer = 0.8

func apply_all() -> void:
	for k: String in ["fps", "vsync", "lang", "vol_master", "res_scale", "msaa", "shadows", "relief", "brightness"]: _apply(k)

func _apply(k: String) -> void:
	match k:
		"fps": Engine.max_fps = [30, 60, 90, 120, 0][idx("fps")]
		"vsync": if DisplayServer.get_name() != "headless": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if flag("vsync") else DisplayServer.VSYNC_DISABLED)
		"lang": TranslationServer.set_locale("ru" if idx("lang") == 0 else "en")
		"vol_master", "vol_sfx", "vol_ambient", "vol_ui":
			for p: Array in [["vol_master", "Master"], ["vol_sfx", "SFX"], ["vol_ambient", "Ambient"], ["vol_ui", "UI"]]:
				var b := AudioServer.get_bus_index(p[1])
				if b >= 0:
					AudioServer.set_bus_volume_db(b, linear_to_db(maxf(num(p[0]), 0.0001)))
					AudioServer.set_bus_mute(b, num(p[0]) < 0.01)
		"res_scale": get_viewport().scaling_3d_scale = num("res_scale")
		"relief":
			relief_now = idx("relief")
			RenderingServer.global_shader_parameter_set("relief_quality", relief_now)
		"msaa": get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][idx("msaa")]
		"shadows": for s: DirectionalLight3D in get_tree().get_nodes_in_group("sun"): apply_sun(s)
		"brightness": for e: WorldEnvironment in get_tree().get_nodes_in_group("env"): apply_env(e)

func apply_env(e: WorldEnvironment) -> void:
	var b := num("brightness") / 2.2
	e.environment.adjustment_enabled = not is_equal_approx(b, 1.0)
	e.environment.adjustment_brightness = pow(b, 0.6)

func apply_sun(s: DirectionalLight3D) -> void:
	RenderingServer.global_shader_parameter_set("relief_sun", s.global_basis.z)
	var q := idx("shadows")
	s.shadow_enabled = q > 0
	s.directional_shadow_max_distance = [20.0, 30.0, 42.0, 56.0][q]

func vibrate(ms: int) -> void:
	if flag("vibration"): Input.vibrate_handheld(ms, 0.35)
