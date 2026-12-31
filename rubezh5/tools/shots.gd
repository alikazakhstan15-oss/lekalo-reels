extends Node
## Снимки карт с высоты глаз и сверху (проверка глазами)
func _ready() -> void:
	var out := OS.get_environment("OUT")
	var id := OS.get_environment("MAP")
	var m := GameMap.new(); add_child(m); m.setup(id)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 74
	var v = {"dune":[[[46,39],[46,20]],[[26,33],[25,18]],[[44,10],[35,6]],[[31,31],[33,16]],[[14,16],[7,6]],[[8,30],[8,20]],[[23,11],[25,20]],[[37,45],[38,38]],[[21,45],[25,38]],[[21,27],[12,27]]], "bazar":[[[45,30],[43,8]],[[25,31],[25,10]],[[46,4],[36,9]],[[33,11],[42,6]],[[13,14],[6,6]],[[3,4],[12,12]],[[37,17],[42,8]],[[25,38],[25,30]],[[7,31],[6,20]],[[20,14],[27,18]]],
		"port":[[[22,33],[22,20]],[[37,13],[36,5]],[[3,30],[6,14]],[[18,14],[24,22]],[[22,4],[10,8]],[[33,28],[36,15]]],
		"hangar":[[[3,16],[18,8]],[[13,17],[13,4]]]}[id]
	for i in v.size():
		cam.position = m.pos_of(v[i][0]) + Vector3(0,1.65,0); cam.look_at(m.pos_of(v[i][1]) + Vector3(0,1.6,0))
		for k in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s%d.png" % [out, id, i])
	cam.position = Vector3(m.W, 75 if id != "hangar" else 42, m.H * 2 + 14); cam.look_at(Vector3(m.W, 0, m.H + 4)); m.env.fog_enabled = false; m.sun.directional_shadow_max_distance = 200
	for k in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s_top.png" % [out, id])
	get_tree().quit()
