extends Node
## Переключение экранов. Одновременно загружена только одна сцена мира.
var _world: Node
var _ui: Control
var _layer := CanvasLayer.new()
var _slow := 0.0
var _cool := 6.0

func _ready() -> void:
	Input.use_accumulated_input = false
	get_tree().auto_accept_quit = true
	_layer.layer = 5
	add_child(_layer)
	show_menu.call_deferred()

## Автоснижение: если кадр стабильно не укладывается в бюджет, сначала убирает глубину блоков, потом уменьшает разрешение 3D.
## Обратно само не поднимает, поэтому качество не скачет. Сохранённая настройка не меняется.
func _process(dt: float) -> void:
	if not Settings.flag("auto_quality") or not (_world is Arena) or not OS.has_feature("mobile"): return
	_cool -= dt
	var budget := 1.0 / maxf(Engine.max_fps, 30.0)
	_slow = clampf(_slow + (dt if dt > budget * 1.25 else -dt * 0.7), 0.0, 4.0)
	if _slow > 2.5 and _cool <= 0.0:
		_slow = 0.0
		_cool = 8.0
		if Settings.relief_now > 1:
			Settings.relief_now -= 1
			RenderingServer.global_shader_parameter_set("relief_quality", Settings.relief_now)
			return
		get_viewport().scaling_3d_scale = maxf(0.55, get_viewport().scaling_3d_scale - 0.1)

func _clear() -> void:
	for n: Node in [_world, _ui]:
		if n: n.queue_free()
	_world = null
	_ui = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_menu() -> void:
	_clear()
	var s := MenuScene.new()
	_world = s
	add_child(s)
	var m := MainMenu.new()
	m.scene = s
	_ui = m
	_layer.add_child(m)
	m.play_range.connect(start_range)
	m.play_match.connect(start_match)

func start_range(weapon := "rif") -> void:
	_clear()
	var r := RangeArena.new()
	r.start_weapon = weapon
	_world = r
	add_child(r)
	r.exit_requested.connect(show_menu, CONNECT_DEFERRED)
	r.match_requested.connect(start_match, CONNECT_DEFERRED)

func start_match(mode := MatchRules.Mode.SHORT) -> void:
	_clear()
	var a := MatchArena.new()
	a.difficulty = Settings.idx("difficulty")
	a.mode = mode
	a.match_seed = randi() % 100000
	_world = a
	add_child(a)
	a.exit_requested.connect(show_menu, CONNECT_DEFERRED)
	a.rematch_requested.connect(start_match.bind(mode), CONNECT_DEFERRED)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _world is Arena: show_menu.call_deferred()
		else: get_tree().quit()
