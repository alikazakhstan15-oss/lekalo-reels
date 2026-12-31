extends Node
## Виды своих карт для меню: без людей, с высоты глаз
func _ready() -> void:
	var id := OS.get_environment("MAP"); var m := GameMap.new(); add_child(m); m.setup(id); var cam := Camera3D.new(); add_child(cam); cam.current = true
	var v = {"train":[[[18,17],[15,3],62]], "dune":[[[46,39],[46,20],50],[[26,33],[25,18],50],[[44,10],[35,6],50],[[31,31],[33,16],50],[[14,16],[7,6],50],[[8,30],[8,20],50],[[23,11],[25,20],50],[[37,45],[38,38],50],[[21,45],[25,38],50],[[21,27],[12,27],50]], "bazar":[[[45,30],[43,8],50],[[25,31],[25,10],46],[[46,4],[36,9],50],[[33,11],[42,6],50],[[37,17],[42,8],50]], "port":[[[22,33],[22,20],50],[[3,30],[6,14],50],[[33,28],[36,15],50]], "hangar":[[[3,16],[18,8],56]]}[id]
	for i in v.size():
		cam.fov = v[i][2]; cam.position = m.pos_of(v[i][0]) + Vector3(0,1.5,0); cam.look_at(m.pos_of(v[i][1]) + Vector3(0,1.5,0))
		for k in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/bg_%s%d.png" % [OS.get_environment("OUT"), id, i])
	get_tree().quit()
