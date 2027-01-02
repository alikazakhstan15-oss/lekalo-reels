extends SceneTree
## Превращает glb из Blender в сетки игры (.res).
## Запуск: GLB_DIR=<папка> godot --headless -s tools/import_models.gd
const CELL := 2.0
func _init() -> void:
	var dir := OS.get_environment("GLB_DIR")
	for n: String in ["char_0", "char_1", "arms", "rif", "shtrih", "roy", "linza"]:
		var a := _read(dir + "/" + n + ".glb")
		if n.begins_with("char"): _save(n, [_part(a, -1, true)])
		elif n == "arms":
			_save("arm_r", [_part(a, 0)])
			_save("arm_l", [_part(a, 1)])
		else:
			for i in 3: _save(n + "_" + ["body", "bolt", "mag"][i], [_part(a, i)])
			_save(n + "_whole", [_part(a, -1, false, WeaponModels.POINTS[n].mag)])
	quit()

func _read(path: String) -> Array:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	assert(doc.append_from_file(path, st) == OK)
	return (st.meshes[0] as GLTFMesh).mesh.get_surface_arrays(0)

## part -1 — все части сразу: у бойца номер уходит в кость, у оружия магазин ставится на место.
func _part(a: Array, part: int, skinned := false, mag := Vector3.ZERO) -> Array:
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
			if part < 0 and not skinned and c == 2: p += mag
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

func _save(name: String, surfaces: Array) -> void:
	var im := ImporterMesh.new()
	for s: Array in surfaces: im.add_surface(Mesh.PRIMITIVE_TRIANGLES, s)
	var m := im.get_mesh()
	print(name, " вершин ", surfaces[0][0].size(), " треугольников ", surfaces[0][Mesh.ARRAY_INDEX].size() / 3, " границы ", m.get_aabb(), " ", ResourceSaver.save(m, "res://assets/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS))
