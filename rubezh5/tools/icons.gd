extends Node
## Силуэты оружия для интерфейса и иконка приложения
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons"))
	var vp := SubViewport.new(); vp.size = Vector2i(320, 144); vp.transparent_bg = true; vp.own_world_3d = true; vp.render_target_update_mode = 4; vp.msaa_3d = 2; add_child(vp)
	var cam := Camera3D.new(); cam.projection = 1; cam.position = Vector3(4,0,0); vp.add_child(cam); cam.look_at_from_position(Vector3(4,0,0), Vector3.ZERO); cam.current = true
	var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.albedo_color = Color.WHITE
	for id in Weapons.D:
		var g := Weapons.make_model(id); vp.add_child(g); var acc := []; Weapons._bounds(g, Transform3D(), acc); var b: AABB = acc[0]
		for q in acc: b = b.merge(q)
		for mi in g.find_children("*", "MeshInstance3D", true, false): mi.material_override = mt; mi.cast_shadow = 0
		g.position = -b.get_center(); cam.size = maxf(b.size.y * 1.08, b.size.z * 1.05 * 144.0 / 320.0)
		for k in 3: await get_tree().process_frame
		vp.get_texture().get_image().save_png("res://assets/icons/%s.png" % id); vp.remove_child(g); g.free()
	get_tree().quit()
