class_name Skins
## Свои расцветки и уровень. Уровень считается из накопленной статистики, поэтому отдельно не хранится.
const LIST := [      ## ключ, название, уровень
	["", "ЗАВОДСКАЯ", 1], ["tide", "ПРИЛИВ", 2], ["rust", "СТАРЫЙ ДОК", 4], ["signal", "СИГНАЛ", 6],
	["frost", "ИНЕЙ", 9], ["mosaic", "МОЗАИКА", 13], ["night", "НОЧНАЯ ВАХТА", 18]]
const STEP := 250
static var _cache: Dictionary = {}

static func xp(a: Dictionary, wins: int) -> int:
	var g := func(k: String) -> int: return int(a.get(k, 0))
	return g.call("kills") * 10 + g.call("assists") * 5 + g.call("heads") * 3 + g.call("mvp") * 15 + (g.call("plants") + g.call("defuses")) * 15 + g.call("rounds") * 5 + wins * 50

## Каждый следующий уровень дороже на 25 очков.
static func level(points: int) -> Array:
	var l := 1
	var need := STEP
	while points >= need:
		points -= need
		l += 1
		need += 25
	return [l, points, need]

static func need_level(key: String) -> int:
	for s: Array in LIST: if s[0] == key: return s[2]
	return 999

static func overlay(key: String, view := false) -> Material:
	if key == "": return null
	var k := key + ("_v" if view else "")
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/skin_%s.png" % key)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 40.0
		m.uv1_scale = Vector3.ONE * 3.0
		if view: Mats._view(m)
		_cache[k] = m
	return _cache[k]
