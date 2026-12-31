extends Node
## Облегчённые меши частых предметов: godot --headless --path . res://tools/low.tscn → assets/low/*.res
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/low"))
	_bag()
	for k in GameMap.LOW:
		var sc: Node = load("res://assets/real/" + GameMap.PROP[k]).instantiate(); var j := 0
		for q: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
			var out := ArrayMesh.new()
			for s in q.mesh.get_surface_count():
				var arr: Array = q.mesh.surface_get_arrays(s)
				var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr); im.generate_lods(60, 25, []); var best: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var a := []
				for i in im.get_surface_lod_count(0):
					var ix := im.get_surface_lod_indices(0, i); a.append(ix.size() / 3)
					if absf(ix.size() / 3.0 - GameMap.LOW[k]) < absf(best.size() / 3.0 - GameMap.LOW[k]): best = ix
				# только нужные вершины
				var map := {}; var idx := PackedInt32Array(); var keep := PackedInt32Array()
				for v in best:
					if not map.has(v): map[v] = keep.size(); keep.append(v)
					idx.append(map[v])
				var na := []; na.resize(Mesh.ARRAY_MAX)
				for c in Mesh.ARRAY_MAX:
					if arr[c] == null or c == Mesh.ARRAY_INDEX: continue
					var st: int = arr[c].size() / arr[Mesh.ARRAY_VERTEX].size(); var o = arr[c].duplicate(); o.resize(keep.size() * st)
					for i in keep.size(): for w in st: o[i * st + w] = arr[c][keep[i] * st + w]
					na[c] = o
				na[Mesh.ARRAY_INDEX] = idx; var fin := ImporterMesh.new(); fin.add_surface(Mesh.PRIMITIVE_TRIANGLES, na, [], {}); fin.generate_lods(60, 25, []); var gm := fin.get_mesh()
				if q.mesh.get_surface_count() == 1: out = gm
				print("print ", k, " ", arr[Mesh.ARRAY_INDEX].size() / 3, " -> ", idx.size() / 3, " варианты ", a)
			print("print save ", ResourceSaver.save(out, "res://assets/low/%s_%d.res" % [k, j], ResourceSaver.FLAG_COMPRESS)); j += 1
	get_tree().quit()

## Мешок с песком 1,04 × 0,34 × 0,48 м: провисшая подушка, края стянуты, шов сбоку
func _bag() -> void:
	var U := 22; var V := 14; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var ns := FastNoiseLite.new(); ns.seed = 7; ns.frequency = 3.2
	var pt := func(i: int, j: int) -> Vector3:
		var a := lerpf(-1.0, 1.0, float(i) / U); var b := TAU * float(j % V) / V; var e := pow(maxf(0.0, 1.0 - pow(absf(a), 3.0)), .46); var ear := smoothstep(.86, 1.0, absf(a))
		var cs := signf(cos(b)) * pow(absf(cos(b)), .72); var sn := signf(sin(b)) * pow(absf(sin(b)), .80)
		var p := Vector3(a * .505, .17 + sn * .17 * lerpf(e, .10, ear), cs * .24 * lerpf(lerpf(.55, 1.0, e), .50, ear))
		if sn > 0: p.y -= .022 * (1 - a * a) * absf(cs)      # провис сверху
		var w := ns.get_noise_3d(p.x * 1.4, p.y * 2.0, p.z * 2.0) * .022 * e; return p + Vector3(0, w * (1.0 if sn > -.5 else .2), w)
	for i in U:
		for j in V:
			for q in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				st.set_uv(Vector2(float(i + q[0]) / U * 1.5, float(j + q[1]) / V * 1.5)); st.add_vertex(pt.call(i + q[0], j + q[1]))
	for i in [0, U]:      # торцы
		var c := Vector3.ZERO
		for j in V: c += pt.call(i, j) / V
		for j in V:
			for v in ([[c, .5], [pt.call(i, j + 1), 1.0], [pt.call(i, j), 1.0]] if i == 0 else [[c, .5], [pt.call(i, j), 1.0], [pt.call(i, j + 1), 1.0]]): st.set_uv(Vector2(v[1], v[0].z)); st.add_vertex(v[0])
	st.generate_normals(); st.index(); st.generate_tangents(); var fin := ImporterMesh.new(); fin.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}); fin.generate_lods(60, 25, []); var ms := fin.get_mesh()
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/tex/burlap_d.jpg"); m.normal_enabled = true; m.normal_texture = load("res://assets/tex/burlap_n.jpg"); m.normal_scale = 1.2; m.roughness = .95; m.metallic_specular = .25; ms.surface_set_material(0, m)
	print("print мешок ", U * V * 2, " ", ms.get_aabb(), " save ", ResourceSaver.save(ms, "res://assets/low/bag.res", ResourceSaver.FLAG_COMPRESS))
