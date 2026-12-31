extends Node3D
## Осмотр моделей: FILES=путь,путь OUT=файл SP=шаг H=высота камеры D=дальность
func _ready() -> void:
	var fs := OS.get_environment("FILES").split(","); var sp := float(OS.get_environment("SP")); var h := float(OS.get_environment("H")); var d := float(OS.get_environment("D"))
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.25,.28,.32); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.7,.75,.85); e.environment.ambient_light_energy = .6; e.environment.tonemap_mode = 3; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-.7,.6,0); s.light_energy = 1.6; add_child(s)
	for i in fs.size():
		var m: Node3D = load("res://" + fs[i]).instantiate(); add_child(m); m.position.x = (i - (fs.size()-1)/2.0) * sp; m.rotation.y = float(OS.get_environment("RY"))
		var b := AABB(); var first := true
		for q in m.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = m.global_transform.affine_inverse() * q.global_transform * q.get_aabb(); b = bb if first else b.merge(bb); first = false
		print("print ", fs[i], " ", b)
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, h, d); c.fov = 40; c.current = true
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
