class_name WeaponModels
## Четыре оригинальные модели из Blender (tools/blender_models.py). Рукоять в начале координат, ствол по −Z.
## Точки: дуло, хват правой, хват левой, магазин, экстракция
const POINTS := {
	"rif": {"muzzle": Vector3(0, 0.075, -0.62), "l": Vector3(-0.012, 0.005, -0.34), "mag": Vector3(0, 0.01, -0.12), "eject": Vector3(0.05, 0.09, -0.06), "off": Vector3(0.0, 0, 0)},
	"shtrih": {"muzzle": Vector3(0, 0.085, -0.27), "l": Vector3(-0.045, -0.03, 0.01), "mag": Vector3(0, -0.03, 0.01), "eject": Vector3(0.04, 0.1, -0.04), "off": Vector3(-0.03, 0.0, -0.1)},
	"roy": {"muzzle": Vector3(0, 0.07, -0.42), "l": Vector3(-0.01, -0.005, -0.24), "mag": Vector3(0, 0.0, -0.1), "eject": Vector3(0.05, 0.09, -0.04), "off": Vector3(0, 0, -0.03)},
	"linza": {"muzzle": Vector3(0, 0.07, -0.86), "l": Vector3(-0.012, 0.0, -0.36), "mag": Vector3(0, 0.0, -0.13), "eject": Vector3(0.05, 0.08, -0.04), "off": Vector3(0, -0.02, 0.02)}}
static var _cache: Dictionary = {}

## Части: body, bolt, mag — отдельные меши; whole — слитая модель третьего лица.
static func parts(id: String) -> Dictionary:
	if not _cache.has(id):
		var r := {}
		for p: String in ["body", "bolt", "mag", "whole"]: r[p] = load("res://assets/models/%s_%s.res" % [id, p])
		_cache[id] = r
	return _cache[id]
