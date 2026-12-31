extends Node3D
func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps 60
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.3,.31,.33); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.7,.75,.85); e.environment.ambient_light_energy = .6; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.6,.5,0); l.light_energy = 1.6; l.shadow_enabled = true; add_child(l); var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 26
	var bs := []; var fx := PlaneMesh.new(); fx.size = Vector2(20, 20); var fl := MeshInstance3D.new(); fl.mesh = fx; add_child(fl)
	for i in 6: var b := Body.new(); add_child(b); b.setup(i % 2, 0); b.position.x = -2.6 + i * 1.05; b.rotation.y = PI + [.3, -.6, .5, .3, -.4, 2.6][i]; b.set_gun(["varan","grifon","osa","bars","varan","grifon"][i]); bs.append(b)
	for f in 80:
		for i in 6: var b: Body = bs[i]; b.work = i == 4; b.update([Vector2.ZERO, Vector2(0,.5), Vector2(0,1), Vector2.ZERO, Vector2.ZERO, Vector2(-1,0)][i], 0, 1.0 if i == 3 else 0.0, 1/60.0)
		await get_tree().process_frame
	await _shot("ch_all", cam, Vector3(0,1.1,7.0), Vector3(0,.9,0), 26); await _shot("ch_head", cam, Vector3(-1.95,1.55,2.1), Vector3(-1.95,1.25,0), 48); get_tree().quit()
func _shot(n: String, cam: Camera3D, p: Vector3, t: Vector3, fv: float) -> void:
	cam.position = p; cam.look_at(t); cam.fov = fv; RenderingServer.render_loop_enabled = true
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + n + ".png"); RenderingServer.render_loop_enabled = false
