class_name VoxelMap extends Node3D
## Сетка блоков: удаляет невидимые грани, объединяет поверхности по материалам и кварталам.
const QUARTER := 32
const AO: Array[float] = [0.58, 0.74, 0.88, 1.0]
var size := Vector3i(8, 8, 8)
var origin := Vector3i.ZERO
var cells := PackedByteArray()
var details: Array[Dictionary] = []    ## {box: AABB, mat, solid}
var _sf: Dictionary = {}               ## Vector3i(quarter x, z, mat) -> массивы

func init_grid(o: Vector3i, s: Vector3i) -> void:
	origin = o
	size = s
	cells.resize(s.x * s.y * s.z)
	cells.fill(0)

func _i(x: int, y: int, z: int) -> int: return x + size.x * (z + size.z * y)

## Заполняет блоки от a до b включительно, мировые координаты.
func fill(a: Vector3i, b: Vector3i, m: int) -> void:
	for y in range(maxi(a.y - origin.y, 0), mini(b.y - origin.y, size.y - 1) + 1):
		for z in range(maxi(a.z - origin.z, 0), mini(b.z - origin.z, size.z - 1) + 1):
			for x in range(maxi(a.x - origin.x, 0), mini(b.x - origin.x, size.x - 1) + 1):
				cells[_i(x, y, z)] = m

## Заменяет материал уже стоящих блоков.
func paint(a: Vector3i, b: Vector3i, m: int) -> void:
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				if at(x, y, z): cells[_i(x - origin.x, y - origin.y, z - origin.z)] = m

func at(x: int, y: int, z: int) -> int:
	x -= origin.x; y -= origin.y; z -= origin.z
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z: return 0
	return cells[x + size.x * (z + size.z * y)]

func detail(pos: Vector3, s: Vector3, m: int, solid := false) -> void:
	details.append({"box": AABB(pos, s), "mat": m, "solid": solid})

func build() -> void:
	_sf.clear()
	for axis in 3:
		for dir: int in [1, -1]: _mesh_axis(axis, dir)
	for d in details: _add_box(d.box, d.mat)
	var groups: Dictionary = {}
	for k: Vector3i in _sf:
		var q := Vector2i(k.x, k.y)
		if not groups.has(q): groups[q] = ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _sf[k][0]
		a[Mesh.ARRAY_NORMAL] = _sf[k][1]
		a[Mesh.ARRAY_TEX_UV] = _sf[k][2]
		a[Mesh.ARRAY_COLOR] = _sf[k][3]
		a[Mesh.ARRAY_INDEX] = _sf[k][4]
		var am: ArrayMesh = groups[q]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, Mats.world(k.z))
	for q: Vector2i in groups:
		var mi := MeshInstance3D.new()
		mi.mesh = groups[q]
		mi.name = "Quarter_%d_%d" % [q.x, q.y]
		add_child(mi)
	_sf.clear()
	_build_collision()

func _mesh_axis(axis: int, dir: int) -> void:
	var ua := (axis + 1) % 3
	var va := (axis + 2) % 3
	if axis == 0: ua = 2; va = 1
	elif axis == 1: ua = 0; va = 2
	else: ua = 0; va = 1
	var nu := size[ua]
	var nv := size[va]
	var n := Vector3i.ZERO
	n[axis] = dir
	for layer in size[axis]:
		var mask := PackedInt32Array()
		mask.resize(nu * nv)
		var any := false
		for v in nv:
			for u in nu:
				var c := Vector3i.ZERO
				c[axis] = layer; c[ua] = u; c[va] = v
				var m := cells[c.x + size.x * (c.z + size.z * c.y)]
				if m == 0: continue
				var p := c + origin
				if at(p.x + n.x, p.y + n.y, p.z + n.z): continue
				if axis == 1 and dir == -1: continue       # низ блоков не виден
				var ao := _ao(p + n, ua, va)
				mask[u + v * nu] = m | (ao << 8)
				any = true
		if not any: continue
		for v in nv:
			var u := 0
			while u < nu:
				var k := mask[u + v * nu]
				if k == 0:
					u += 1
					continue
				var w := 1
				var h := 1
				var ao := k >> 8
				var flat := (ao & 3) == ((ao >> 2) & 3) and (ao & 3) == ((ao >> 4) & 3) and (ao & 3) == ((ao >> 6) & 3)
				if flat:
					while u + w < nu and mask[u + w + v * nu] == k and (u + w + origin[ua]) % QUARTER != 0: w += 1
					var ok := true
					while ok and v + h < nv and (va != 2 or (v + h + origin[va]) % QUARTER != 0):
						for i in w:
							if mask[u + i + (v + h) * nu] != k:
								ok = false
								break
						if ok: h += 1
				for j in h:
					for i in w: mask[u + i + (v + j) * nu] = 0
				var o := Vector3.ZERO
				o[axis] = layer + origin[axis] + (1 if dir > 0 else 0)
				o[ua] = u + origin[ua]
				o[va] = v + origin[va]
				_quad(o, ua, va, w, h, Vector3(n), k & 255, ao)
				u += w

func _ao(p: Vector3i, ua: int, va: int) -> int:
	var du := Vector3i.ZERO
	var dv := Vector3i.ZERO
	du[ua] = 1
	dv[va] = 1
	var s := [_s(p - du), _s(p + du), _s(p - dv), _s(p + dv)]
	var c := [_s(p - du - dv), _s(p + du - dv), _s(p + du + dv), _s(p - du + dv)]
	return _lvl(s[0], s[2], c[0]) | (_lvl(s[1], s[2], c[1]) << 2) | (_lvl(s[1], s[3], c[2]) << 4) | (_lvl(s[0], s[3], c[3]) << 6)

func _s(p: Vector3i) -> int: return 1 if at(p.x, p.y, p.z) else 0
func _lvl(a: int, b: int, c: int) -> int: return 0 if a and b else 3 - a - b - c

func _surface(p: Vector3, m: int) -> Array:
	var k := Vector3i(floori(p.x / QUARTER), floori(p.z / QUARTER), m)
	if not _sf.has(k): _sf[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	return _sf[k]

static func _uv(p: Vector3, n: Vector3) -> Vector2:
	if absf(n.y) > 0.5: return Vector2(p.x, p.z) * 0.25
	return Vector2(p.z if absf(n.x) > 0.5 else p.x, -p.y) * 0.25

func _quad(o: Vector3, ua: int, va: int, w: float, h: float, n: Vector3, m: int, ao: int) -> void:
	var du := Vector3.ZERO
	var dv := Vector3.ZERO
	du[ua] = w
	dv[va] = h
	var s := _surface(o + (du + dv) * 0.5 - n * 0.01, m)
	var b: int = s[0].size()
	var pts := [o, o + du, o + du + dv, o + dv]
	var whole := m == Mats.CRATE or m == Mats.SHUTTER          # рисунок по грани целиком
	var rep := Vector2(maxf(1.0, roundf(w / maxf(h, 0.01))) if m == Mats.CRATE else 1.0, maxf(1.0, roundf(h / maxf(w, 0.01))) if m == Mats.CRATE else 1.0)
	for i in 4:
		s[0].append(pts[i])
		s[1].append(n)
		s[2].append(Vector2([0.0, 1.0, 1.0, 0.0][i], [1.0, 1.0, 0.0, 0.0][i]) * rep if whole else _uv(pts[i], n))
		var l := AO[(ao >> (i * 2)) & 3]
		s[3].append(Color(l, l, minf(1.0, l * 1.04)))
	var flip := du.cross(dv).dot(n) > 0.0
	var a := [0, 1, 2, 0, 2, 3]
	if ((ao & 3) + ((ao >> 4) & 3)) < (((ao >> 2) & 3) + ((ao >> 6) & 3)): a = [1, 2, 3, 1, 3, 0]
	for t in 2:
		s[4].append(b + a[t * 3])
		s[4].append(b + a[t * 3 + (2 if flip else 1)])
		s[4].append(b + a[t * 3 + (1 if flip else 2)])

func _add_box(box: AABB, m: int) -> void:
	for axis in 3:
		for dir: int in [1, -1]:
			var ua: int = [2, 0, 0][axis]
			var va: int = [1, 2, 1][axis]
			var n := Vector3.ZERO
			n[axis] = dir
			var o := box.position
			if dir > 0: o[axis] = box.end[axis]
			_quad(o, ua, va, box.size[ua], box.size[va], n, m, 0xFF if axis != 1 or dir > 0 else 0x55)

func _build_collision() -> void:
	var bodies: Dictionary = {}
	var used := PackedByteArray()
	used.resize(cells.size())
	for y in size.y:
		for z in size.z:
			var x := 0
			while x < size.x:
				var i := _i(x, y, z)
				if cells[i] == 0 or used[i]:
					x += 1
					continue
				var sf := Mats.SURFACE[cells[i]]
				var w := 1
				while x + w < size.x and _free(used, x + w, y, z, sf): w += 1
				var d := 1
				while z + d < size.z and _row(used, x, w, y, z + d, sf): d += 1
				var h := 1
				while y + h < size.y:
					var ok := true
					for j in d:
						if not _row(used, x, w, y + h, z + j, sf):
							ok = false
							break
					if not ok: break
					h += 1
				for yy in h:
					for zz in d:
						for xx in w: used[_i(x + xx, y + yy, z + zz)] = 1
				_shape(bodies, sf, AABB(Vector3(Vector3i(x, y, z) + origin), Vector3(w, h, d)))
				x += w
	for d in details:
		if d.solid: _shape(bodies, Mats.SURFACE[d.mat], d.box)

func _free(used: PackedByteArray, x: int, y: int, z: int, sf: String) -> bool:
	var i := _i(x, y, z)
	return cells[i] != 0 and used[i] == 0 and Mats.SURFACE[cells[i]] == sf

func _row(used: PackedByteArray, x: int, w: int, y: int, z: int, sf: String) -> bool:
	for k in w:
		if not _free(used, x + k, y, z, sf): return false
	return true

func _shape(bodies: Dictionary, sf: String, box: AABB) -> void:
	if not bodies.has(sf):
		var b := StaticBody3D.new()
		b.name = "Solid_" + sf
		b.collision_layer = Ballistics.MASK_WORLD
		b.collision_mask = 0
		b.set_meta("surface", sf)
		add_child(b)
		bodies[sf] = b
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = box.size
	c.shape = s
	c.position = box.get_center()
	(bodies[sf] as StaticBody3D).add_child(c)
