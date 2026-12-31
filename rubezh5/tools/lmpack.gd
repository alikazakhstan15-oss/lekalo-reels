extends Node
## Упаковка просчитанного света (build/lm/*.raw) в nav/*_lm.res и *_pc.res
func _ready() -> void:
	for id in GameMap.DATA:
		var p := "res://build/lm/%s" % id
		if not FileAccess.file_exists(p + ".raw"): continue
		var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p + ".json")); var im := Image.create_from_data(h.size[0], h.size[1], false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(p + ".raw")); im.convert(Image.FORMAT_RGBE9995)
		print(id, " ", ResourceSaver.save(im, "res://nav/%s_lm.res" % id, ResourceSaver.FLAG_COMPRESS))
		var f := FileAccess.get_file_as_bytes(p + ".pc").to_float32_array(); var c := PackedColorArray()
		for i in f.size() / 3: c.append(Color(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
		var r := Resource.new(); r.set_meta("c", c); ResourceSaver.save(r, "res://nav/%s_pc.res" % id, ResourceSaver.FLAG_COMPRESS)
	get_tree().quit()
