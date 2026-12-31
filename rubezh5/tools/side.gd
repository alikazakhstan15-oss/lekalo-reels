extends Node3D
## Все стволы сбоку с сеткой долей (для точек хвата). OUT=файл. +Z модели вправо
func _ready() -> void:
	var fs := OS.get_environment("FILES").split(",")
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.5,.53,.58); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 1.2; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-.5,.4,0); s.light_energy = 2.0; add_child(s)
	for i in fs.size():
		var m: Node3D = load("res://assets/w2/%s.glb" % fs[i]).instantiate(); add_child(m); m.rotation.y = PI/2; var o := Vector3((i % 4) * 1.1, -(i / 4) * .62, 0); m.position = o
		var bb: AABB = m.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
		for k in 11:
			var q := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.002, bb.size.y + .03, .001); q.mesh = bm; var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.no_depth_test = true; mt.albedo_color = Color(1,0,0) if k % 5 == 0 else Color(1,.8,0); bm.material = mt; add_child(q); q.position = o + Vector3(bb.position.z + bb.size.z * k / 10.0, bb.size.y / 2, 1)
		for k in 6:
			var q := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.0, .0015, .001); q.mesh = bm; var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.no_depth_test = true; mt.albedo_color = Color(0,.9,1); bm.material = mt; add_child(q); q.position = o + Vector3(0, bb.size.y * k / 5.0, 1)
	var c := Camera3D.new(); add_child(c); c.projection = 1; c.size = 2.55; c.position = Vector3(1.65, -.68, 5); c.current = true
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
