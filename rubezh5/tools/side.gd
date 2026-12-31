extends Node3D
## Все стволы сбоку с сеткой долей (точки хвата): 0 — приклад слева, 1 — дуло; снизу вверх 0..1
func _ready() -> void:
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.6,.63,.68); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 1.4; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-.5,.4,0); s.light_energy = 2.0; add_child(s); var i := 0
	for id in Weapons.ORDER + ["knife"]:
		var m: Node3D = load("res://assets/w2/%s.glb" % id).instantiate(); var h := Node3D.new(); add_child(h); h.add_child(m); m.rotation.y = -PI/2; var ac := []; Weapons._bounds(m, Transform3D(), ac); var b: AABB = ac[0]
		for q in ac: b = b.merge(q)
		var k := minf(1.0 / b.size.x, .55 / b.size.y); h.scale = Vector3.ONE * k; var o := Vector3((i % 4) * 1.1, -(i / 4) * .66, 0); h.position = o - b.position * k; var sz := b.size * k
		for g in 11: _line(o + Vector3(sz.x * g / 10.0, sz.y / 2, 2), Vector3(.0025, sz.y + .02, .001), Color(1,0,0) if g % 5 == 0 else Color(1,.8,0))
		for g in 6: _line(o + Vector3(sz.x / 2, sz.y * g / 5.0, 2), Vector3(sz.x, .002, .001), Color(0,.9,1))
		i += 1
	var c := Camera3D.new(); add_child(c); c.projection = 1; c.size = 2.62; c.position = Vector3(2.15, -.72, 5); c.current = true
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/side.png"); get_tree().quit()
func _line(p: Vector3, sz: Vector3, col: Color) -> void:
	var q := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; q.mesh = bm; var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.albedo_color = col; bm.material = mt; add_child(q); q.position = p
