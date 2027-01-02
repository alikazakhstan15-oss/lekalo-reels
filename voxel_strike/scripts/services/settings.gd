extends Node
## Настройки и локальный профиль. ConfigFile с версией и проверкой диапазонов.
signal changed(key: String)
const PATH := "user://settings.cfg"
const VERSION := 1
## ключ: [значение, мин, макс, шаг] для чисел, [значение] для флагов, [значение, варианты] для списков
const DEF := {
	"sens": [240.0, 60.0, 720.0, 5.0], "sens_v": [0.8, 0.3, 1.5, 0.05], "sens_scope": [0.5, 0.1, 1.5, 0.05],
	"invert_y": [false], "invert_x": [false], "accel": [0.0, 0.0, 1.0, 0.05],
	"layout": [0, ["Два пальца", "Три пальца", "Четыре пальца", "Левша"]],
	"joy_type": [0, ["Плавающий", "Закреплённый"]], "joy_dead": [0.12, 0.02, 0.4, 0.01],
	"crouch_toggle": [true], "walk_toggle": [true], "scope_toggle": [true], "auto_reload": [true],
	"gyro": [0, ["Выкл.", "Всегда", "Только с оптикой"]], "gyro_x": [1.0, -3.0, 3.0, 0.1], "gyro_y": [1.0, -3.0, 3.0, 0.1],
	"gyro_bias_x": [0.0, -1.0, 1.0, 0.0001], "gyro_bias_y": [0.0, -1.0, 1.0, 0.0001], "gyro_bias_z": [0.0, -1.0, 1.0, 0.0001],
	"fov": [68.0, 55.0, 90.0, 1.0], "hand": [0, ["Правая", "Левая"]], "vm_scale": [1.0, 0.7, 1.2, 0.05],
	"minimap": [true], "text_scale": [1.0, 0.85, 1.3, 0.05], "bob": [true], "less_flash": [false], "less_motion": [false],
	"team_color": [0, ["Синий и охра", "Бирюза и янтарь", "Белый и красный"]], "hitmarker": [true],
	"quality": [1, ["Экономный", "Баланс", "Высокий"]], "res_scale": [0.85, 0.5, 1.0, 0.05], "auto_quality": [true],
	"fps": [0, ["60", "30", "90", "120"]], "show_fps": [false],
	"vol_master": [0.9, 0.0, 1.0, 0.05], "vol_sfx": [1.0, 0.0, 1.0, 0.05], "vol_ambient": [0.5, 0.0, 1.0, 0.05], "vol_ui": [0.6, 0.0, 1.0, 0.05],
	"vibration": [true], "lang": [0, ["Русский", "English"]], "difficulty": [1, ["Спокойно", "Ровно", "Остро"]]}
var v: Dictionary = {}
var crosshairs: Array[Dictionary] = []
var crosshair_id := 0
var layouts: Dictionary = {}      ## ключ раскладки -> {кнопка: [x, y, масштаб, прозрачность]}
var matches: Array = []           ## последние локальные матчи
var _timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k: String in DEF: v[k] = DEF[k][0]
	I18n.install()
	load_file()
	apply_all()

func num(k: String) -> float: return float(v[k])
func flag(k: String) -> bool: return bool(v[k])
func idx(k: String) -> int: return int(v[k])

func put(k: String, value: Variant) -> void:
	v[k] = _safe(k, value)
	_apply(k)
	changed.emit(k)
	_timer = 0.8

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
	c.save(PATH)
	_timer = 0.0

func load_file() -> void:
	crosshairs.assign(CrosshairData.presets())
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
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
	var m: Variant = c.get_value("profile", "matches", [])
	if m is Array: matches = m

func add_match(m: Dictionary) -> void:
	matches.push_front(m)
	if matches.size() > 12: matches.resize(12)
	save()

func apply_all() -> void:
	for k: String in ["fps", "lang", "vol_master", "res_scale", "quality"]: _apply(k)

func _apply(k: String) -> void:
	match k:
		"fps": Engine.max_fps = [60, 30, 90, 120][idx("fps")]
		"lang": TranslationServer.set_locale("ru" if idx("lang") == 0 else "en")
		"vol_master", "vol_sfx", "vol_ambient", "vol_ui":
			for p: Array in [["vol_master", "Master"], ["vol_sfx", "SFX"], ["vol_ambient", "Ambient"], ["vol_ui", "UI"]]:
				var b := AudioServer.get_bus_index(p[1])
				if b >= 0:
					AudioServer.set_bus_volume_db(b, linear_to_db(maxf(num(p[0]), 0.0001)))
					AudioServer.set_bus_mute(b, num(p[0]) < 0.01)
		"res_scale": get_viewport().scaling_3d_scale = num("res_scale")
		"quality":
			var q := idx("quality")
			get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]
			for s: DirectionalLight3D in get_tree().get_nodes_in_group("sun"): apply_sun(s)

func apply_sun(s: DirectionalLight3D) -> void:
	var q := idx("quality")
	s.shadow_enabled = q > 0
	s.directional_shadow_max_distance = [20.0, 36.0, 52.0][q]

func vibrate(ms: int) -> void:
	if flag("vibration"): Input.vibrate_handheld(ms, 0.35)
