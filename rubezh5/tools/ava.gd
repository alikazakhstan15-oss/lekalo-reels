extends Node
## Портреты бойцов для счёта
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(96, 96); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = 2; vp.render_target_update_mode = 4; add_child(vp)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 0; e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.8,.88,1); e.environment.ambient_light_energy = .8; vp.add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-.5,.6,0); s.light_energy = 1.8; vp.add_child(s); var c := Camera3D.new(); vp.add_child(c); c.fov = 24; c.look_at_from_position(Vector3(.35, 1.66, 1.35), Vector3(0, 1.60, 0)); c.current = true
	for q in [[0,0],[0,1],[1,0]]:
		var b := Body.new(); vp.add_child(b); b.setup(q[0], q[1]); b.rotation.y = PI; b.rig.ready_ = 1.0; b.set_gun("varan")
		for k in 12: b.update(Vector2.ZERO, 0, 0, .016); await get_tree().process_frame
		vp.get_texture().get_image().save_png("res://assets/icons/av_%s.png" % b.ch_name); b.queue_free(); await get_tree().process_frame
	get_tree().quit()
