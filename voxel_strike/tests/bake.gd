extends Node
## Запекает карту «Волнорез» (сетка, коллизии, навигация) и схему мини-карты.
## Запуск после правки scripts/world/breakwater.gd: godot --headless res://tests/bake.tscn
func _ready() -> void:
	var t := Time.get_ticks_msec()
	var m := Breakwater.create()
	m.build()
	m.name = "Breakwater"
	print("построение, мс: ", Time.get_ticks_msec() - t)
	var src := NavigationMeshSourceGeometryData3D.new()
	var tris := 0
	for c in m.get_children():
		if c is StaticBody3D:
			for s: CollisionShape3D in c.get_children():
				var bm := BoxMesh.new()
				bm.size = (s.shape as BoxShape3D).size
				src.add_mesh(bm, Transform3D(Basis(), s.position))
		elif c is MeshInstance3D:
			for i in c.mesh.get_surface_count(): tris += c.mesh.surface_get_array_index_len(i) / 3
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.filter_baking_aabb = AABB(Vector3(0, -3, 0), Vector3(64, 6.5, 48))
	nm.region_min_size = 12.0
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var r := NavigationRegion3D.new()
	r.name = "Nav"
	r.navigation_mesh = nm
	m.add_child(r)
	print("треугольников: ", tris, ", полигонов навигации: ", nm.get_polygon_count(), ", узлов: ", m.get_child_count())
	var im := Image.create(Breakwater.W * 3, Breakwater.D * 3, false, Image.FORMAT_RGBA8)
	for z in Breakwater.D:
		for x in Breakwater.W:
			var c := Color("60d0c2", 0.0)
			if m.at(x, 4, z): c = Color("0d151b", 0.75)
			elif m.at(x, 0, z): c = Color("56707d", 0.95)
			elif m.at(x, -1, z): c = Color("b9b59f", 0.9) if m.at(x, -1, z) != Mats.TILE_STEP and m.at(x, -1, z) != Mats.TILE_RING else Color("7fc4b6", 0.95)
			elif m.at(x, -3, z): c = Color("8f8467", 0.9)
			im.fill_rect(Rect2i(x * 3, z * 3, 3, 3), c)
	for d in m.details:
		if d.solid and d.box.position.y >= 0.0: im.fill_rect(Rect2i(Vector2i((Vector2(d.box.position.x, d.box.position.z) * 3).round()), Vector2i(maxi(1, roundi(d.box.size.x * 3)), maxi(1, roundi(d.box.size.z * 3)))), Color("56707d", 0.95))
	im.save_png("res://assets/textures/minimap.png")
	m.cells = PackedByteArray()
	m.details.clear()
	m.set_script(null)
	for c in m.get_children():
		c.owner = m
		for k in c.get_children(): k.owner = m
	var p := PackedScene.new()
	p.pack(m)
	print("сохранение: ", ResourceSaver.save(p, "res://scenes/maps/breakwater.scn", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()
