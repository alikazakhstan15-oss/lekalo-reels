extends SceneTree
## Превращает glb из Blender в сетки игры (.res).
## Запуск: GLB_DIR=<папка> godot --headless -s tools/import_models.gd
const CELL := 2.0
func _init() -> void:
	var dir := OS.get_environment("GLB_DIR")
	for n: String in ["char_0", "char_1", "char_2", "hero_0", "hero_1", "hero_2", "arms"]:
		var a := _read(dir + "/" + n + ".glb")
		if n != "arms": _save(n, [_part(a, -1, true)])
		else:
			_save("arm_r", [_part(a, 0)])
			_save("arm_l", [_part(a, 1)])
	var points := {}
	for id: String in WeaponData.ORDER:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + id + ".json"))
		points[id] = d.points
		var mag := Vector3(d.points.mag[0], d.points.mag[1], d.points.mag[2])
		var whole := SurfaceTool.new()
		whole.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: String in ["body", "bolt", "mag"]:
			var m := _save(id + "_" + part, [_gun(d[part])])
			whole.append_from(m, 0, Transform3D(Basis(), mag if part == "mag" else Vector3.ZERO))
		ResourceSaver.save(whole.commit(), "res://assets/models/%s_whole.res" % id, ResourceSaver.FLAG_COMPRESS)
	var f := FileAccess.open("res://assets/models/points.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(points))
	f.close()
	quit()

func _gun(d: Dictionary) -> Array:
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array()
	for p: Array in d.v: v.append(Vector3(p[0], p[1], p[2]))
	for p: Array in d.n: n.append(Vector3(p[0], p[1], p[2]))
	for p: Array in d.uv: uv.append(Vector2(p[0], p[1]))
	r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_NORMAL] = n; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_INDEX] = PackedInt32Array(d.ix)
	return r

func _read(path: String) -> Array:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	assert(doc.append_from_file(path, st) == OK)
	return (st.meshes[0] as GLTFMesh).mesh.get_surface_arrays(0)

## part -1 — все части сразу: номер уходит в кость.
func _part(a: Array, part: int, skinned := false) -> Array:
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	var bones := PackedInt32Array(); var weights := PackedFloat32Array()
	var map := {}
	for i: int in a[Mesh.ARRAY_INDEX]:
		if not map.has(i):
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var c := roundi(p.x / CELL)
			if part >= 0 and c != part: continue
			map[i] = v.size()
			p.x -= c * CELL
			v.append(p)
			n.append(a[Mesh.ARRAY_NORMAL][i])
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
			if skinned:
				bones.append_array([c, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
		ix.append(map[i])
	r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_NORMAL] = n; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_INDEX] = ix
	if skinned:
		r[Mesh.ARRAY_BONES] = bones
		r[Mesh.ARRAY_WEIGHTS] = weights
	return r

func _save(name: String, surfaces: Array) -> ArrayMesh:
	var im := ImporterMesh.new()
	for s: Array in surfaces: im.add_surface(Mesh.PRIMITIVE_TRIANGLES, s)
	var m := im.get_mesh()
	print(name, " вершин ", surfaces[0][0].size(), " треугольников ", surfaces[0][Mesh.ARRAY_INDEX].size() / 3, " границы ", m.get_aabb(), " ", ResourceSaver.save(m, "res://assets/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS))
	return m
