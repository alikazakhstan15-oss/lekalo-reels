extends Node3D
## Осмотр рук от первого лица: OUT=папка, IDS=bars,osa CLIPS=idle:0.5,reload:0.4
func _ready() -> void:
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.55,.56,.55); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.75,.8,.9); e.environment.ambient_light_energy = .7; e.environment.tonemap_mode = 2; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-.8,.7,0); s.light_energy = 1.4; add_child(s); var c := Camera3D.new(); add_child(c); c.fov = float(OS.get_environment("FOV")) if OS.get_environment("FOV") != "" else 54.0; c.near = .01; c.current = true
	for id in OS.get_environment("IDS").split(","):
		var m: Node3D = load("res://assets/vm/%s.glb" % id).instantiate(); add_child(m); var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); var b := AABB(); var first := true
		var k := 0
		for cl in OS.get_environment("CLIPS").split(","):
			var a := cl.split(":"); if not ap.has_animation(a[0]): continue
			ap.play(a[0]); ap.seek(ap.get_animation(a[0]).length * float(a[1]), true); ap.pause()
			for i in 3: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/vm_%s_%d.png" % [OS.get_environment("OUT"), id, k]); k += 1
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; print("print ", id, " скелет ", sk.global_transform, " кости ", range(sk.get_bone_count()).map(func(i): return sk.get_bone_name(i)).slice(0, 90)); print("print ", m.find_children("*", "Node3D", true, false).map(func(n): return n.name + ":" + n.get_class()))
		m.queue_free()
	get_tree().quit()
