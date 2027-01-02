class_name BoxBuilder extends RefCounted
## Собирает модель из цветных брусков в один ArrayMesh: поверхность на материал, опционально с костями.
const FACES := [[Vector3.RIGHT, 2, 1], [Vector3.LEFT, 2, 1], [Vector3.UP, 0, 2], [Vector3.DOWN, 0, 2], [Vector3.BACK, 0, 1], [Vector3.FORWARD, 0, 1]]
var density := 2.0            ## повторов текстуры 32px на блок: 2 = 64 px/блок
var skinned := false
var _s: Dictionary = {}

func box(c: Vector3, size: Vector3, color: Color, kind := "metal", bone := 0, rot := Vector3.ZERO) -> BoxBuilder:
	if not _s.has(kind): _s[kind] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), PackedInt32Array(), PackedFloat32Array()]
	var s: Array = _s[kind]
	var b := Basis.from_euler(rot)
	for f: Array in FACES:
		var n: Vector3 = f[0]
		var du := Vector3.ZERO
		var dv := Vector3.ZERO
		du[f[1]] = size[f[1]]
		dv[f[2]] = size[f[2]]
		var o := n * size * 0.5 - (du + dv) * 0.5
		var base: int = s[0].size()
		var pts := [o, o + du, o + du + dv, o + dv]
		for p: Vector3 in pts:
			s[0].append(c + b * p)
			s[1].append(b * n)
			var q := c + p
			s[2].append(Vector2(q[f[1]], -q[f[2]]) * density)
			var l := 1.05 if n.y > 0.5 else (0.78 if n.y < -0.5 else lerpf(0.88, 1.0, p.y / size.y + 0.5))
			s[3].append(Color(color.r * l, color.g * l, color.b * l).clamp())
			if skinned:
				for i in 4:
					s[5].append(bone)
					s[6].append(1.0 if i == 0 else 0.0)
		var flip := du.cross(dv).dot(n) > 0.0
		for t: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]): s[4].append(base + t)
	return self

func commit(view := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	for k: String in _s:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _s[k][0]
		a[Mesh.ARRAY_NORMAL] = _s[k][1]
		a[Mesh.ARRAY_TEX_UV] = _s[k][2]
		a[Mesh.ARRAY_COLOR] = _s[k][3]
		a[Mesh.ARRAY_INDEX] = _s[k][4]
		if skinned:
			a[Mesh.ARRAY_BONES] = _s[k][5]
			a[Mesh.ARRAY_WEIGHTS] = _s[k][6]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, Mats.detail(k, view))
	return m
