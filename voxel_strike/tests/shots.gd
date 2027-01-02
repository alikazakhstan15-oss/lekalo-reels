extends Node
## Снимки экранов для визуальной проверки: godot res://tests/shots.tscn -- <папка> <сцены через запятую>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await wait(20)
	for s in a[1].split(","):
		print("shot ", s)
		await call("_" + s, main)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir + "/" + s + ".png")
	get_tree().quit()

func wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func secs(t: float) -> void:   # отрисовка выключена, пока ждём; нужен --fixed-fps 60
	RenderingServer.render_loop_enabled = false
	await wait(int(t * 60))
	RenderingServer.render_loop_enabled = true
	await wait(5)
func _menu(_m: Node) -> void: await secs(1.0)
func _arsenal(m: Node) -> void:
	m._ui.show_page("Арсенал")
	await secs(0.8)
func _settings(m: Node) -> void:
	m._ui.add_child(SettingsPanel.new())
	await secs(0.3)
func _range(m: Node) -> void:
	m.start_range("rif")
	await secs(1.0)
func _spray(m: Node) -> void:
	m._world.rig.action("fire", true)
	await secs(1.3)
func _spray_end(m: Node) -> void:
	m._world.rig.action("fire", false)
	await secs(0.6)
func _reload(m: Node) -> void:
	m._world.rig.action("reload", true)
	await secs(0.75)
func _tuning(m: Node) -> void:
	m._world.toggle_side()
	await secs(1.5)
func _inspect(m: Node) -> void:
	await secs(2.0)
	m._world.rig.action("inspect", true)
	await secs(0.7)
func _next(m: Node) -> void:
	m._world.next_weapon()
	await secs(0.8)
func _next2(m: Node) -> void: await _next(m)
func _next3(m: Node) -> void: await _next(m)
