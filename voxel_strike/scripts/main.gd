extends Node
## Переключение экранов. Одновременно загружена только одна сцена мира.
var _world: Node
var _ui: Control
var _layer := CanvasLayer.new()

func _ready() -> void:
	Input.use_accumulated_input = false
	get_tree().auto_accept_quit = true
	_layer.layer = 5
	add_child(_layer)
	show_menu.call_deferred()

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

func start_match() -> void:
	start_range("rif")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _world is Arena: show_menu.call_deferred()
		else: get_tree().quit()
