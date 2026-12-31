extends Node
## Запекание карт: godot --headless --path . res://tools/bake.tscn
func _ready() -> void:
	var fail := false
	for id in GameMap.DATA:
		var m := GameMap.new(); add_child(m); m.load_grid(id); m.make_collision()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var t0 := Time.get_ticks_msec()
		for z in m.H: print(m.g[z].get_string_from_ascii())
		var nm := m.make_nav(); ResourceSaver.save(nm, "res://nav/%s_nav.res" % id, ResourceSaver.FLAG_COMPRESS)
		for f in ["lm", "pc"]: if FileAccess.file_exists("res://nav/%s_%s.res" % [id, f]): DirAccess.remove_absolute(ProjectSettings.globalize_path("res://nav/%s_%s.res" % [id, f]))
		m._props(); var mesh := m.build_mesh(true); m.export_light("res://build/lm/" + id); print("свет ", m.lm_size, " развёрток ", m.charts.size()); ResourceSaver.save(mesh, "res://nav/%s_mesh.res" % id, ResourceSaver.FLAG_COMPRESS)
		var v := 0
		for i in mesh.get_surface_count(): v += mesh.surface_get_array_index_len(i) / 3
		print("%s: polys %d, tris %d, surfaces %d, %d ms" % [id, nm.get_polygon_count(), v, mesh.get_surface_count(), Time.get_ticks_msec() - t0])
		# достижимость всех точек
		var reg := NavigationRegion3D.new(); reg.navigation_mesh = nm; m.add_child(reg)
		for k in 90:
			await get_tree().physics_frame
			if k > 2 and NavigationServer3D.map_get_path(get_viewport().world_3d.navigation_map, m.pos_of(m.d.dm[1]), m.pos_of(m.d.dm[2]), true).size() > 1: break
		var pts := []
		for s in m.d.spawns: pts += s
		for s in m.d.holds: pts += s
		for a in m.d.routes:
			for r in a: pts += r
		pts += m.d.mids; pts += m.d.dm
		var map := get_viewport().world_3d.navigation_map; var from: Vector3 = m.pos_of(m.d.spawns[0][0])
		for s in m.sites: pts.append([int(s.pos.x / 2), int(s.pos.z / 2)])
		for p in pts:
			var to := m.pos_of(p); var path := NavigationServer3D.map_get_path(map, from, to, true)
			if m.ch(p[0], p[1]) in m.SOLID or path.is_empty() or path[-1].distance_to(to) > 1.2:
				fail = true; print("  НЕДОСТИЖИМО ", id, " ", p, " '", m.ch(p[0], p[1]), "' ", path[-1] if path.size() else null)
		remove_child(m); m.free()
		await get_tree().physics_frame
	print("BAKE FAIL" if fail else "BAKE OK"); get_tree().quit(1 if fail else 0)
