class_name Mats
## Общие материалы мира и моделей. Один материал — одна поверхность.
enum {AIR, PLASTER, SANDSTONE, TILE_STEP, TILE_RING, CONCRETE, PAVING, PLANKS, METAL, AMBER, DARK, COPPER, ROOF, RUBBER, ROPE, CLOTH, CORRUGATED, MOSS, SAND, CRATE, SHUTTER}
const NAMES: Array[String] = ["", "plaster", "sandstone", "tile_step", "tile_ring", "concrete", "paving", "planks", "metal", "metal_amber", "metal_dark", "copper", "roof", "rubber", "rope", "cloth", "corrugated", "moss", "sand", "crate", "shutter"]
const SURFACE: Array[String] = ["", "stone", "stone", "stone", "stone", "stone", "stone", "wood", "metal", "metal", "metal", "metal", "stone", "wood", "wood", "wood", "metal", "stone", "stone", "wood", "wood"]
static var _cache: Dictionary = {}

const DEPTH := {PLASTER: 0.07, SANDSTONE: 0.14, TILE_STEP: 0.09, TILE_RING: 0.09, CONCRETE: 0.09, PAVING: 0.1, PLANKS: 0.09, METAL: 0.13, CORRUGATED: 0.13, MOSS: 0.14, ROOF: 0.16, SAND: 0.07, CRATE: 0.035, SHUTTER: 0.04, AMBER: 0.07, DARK: 0.07, COPPER: 0.07}

static func world(m: int) -> Material:
	var key := "w%d" % m
	if not _cache.has(key):
		var tex: Texture2D = load("res://assets/textures/%s.png" % NAMES[m])
		if m in [CLOTH, ROPE]:
			var s := _base(tex)
			if m == CLOTH: s.cull_mode = BaseMaterial3D.CULL_DISABLED
			_cache[key] = s
		else:
			var r := ShaderMaterial.new()
			r.shader = load("res://scripts/world/relief.gdshader")
			r.set_shader_parameter("tex", tex)
			r.set_shader_parameter("relief", load("res://assets/textures/%s_r.png" % NAMES[m]))
			r.set_shader_parameter("depth", DEPTH.get(m, 0.04))
			r.set_shader_parameter("per_m", 0.8 if m in [CRATE, SHUTTER] else 0.25)
			_cache[key] = r
	return _cache[key]

## kind: metal, rubber, cloth. view — модель первого лица с собственным диапазоном глубины.
static func detail(kind: String, view := false) -> StandardMaterial3D:
	var key := kind + ("_v" if view else "")
	if not _cache.has(key):
		var s := _base(load("res://assets/textures/d_%s.png" % kind))
		if view: _view(s)
		_cache[key] = s
	return _cache[key]

## Модель из Blender: одна запечённая текстура на всю сетку.
static func model(tex: String, view := false) -> StandardMaterial3D:
	var key := "m" + tex + ("_v" if view else "")
	if not _cache.has(key):
		var s := _base(load("res://assets/models/%s.png" % tex))
		s.vertex_color_use_as_albedo = false
		if view: _view(s)
		_cache[key] = s
	return _cache[key]

static func _view(s: StandardMaterial3D) -> void:
	s.use_z_clip_scale = true
	s.z_clip_scale = 0.12
	s.use_fov_override = true
	s.fov_override = 58.0

static func flat(c: Color, unshaded := true) -> StandardMaterial3D:
	var key := "f%s%s" % [c.to_html(), unshaded]
	if not _cache.has(key):
		var s := StandardMaterial3D.new()
		s.albedo_color = c
		if unshaded: s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 1.0: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_cache[key] = s
	return _cache[key]

static func _base(t: Texture2D) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_texture = t
	s.vertex_color_use_as_albedo = true
	s.vertex_color_is_srgb = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	s.roughness = 1.0
	s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return s
