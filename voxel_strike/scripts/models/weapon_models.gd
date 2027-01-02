class_name WeaponModels
## Воксельные модели оружия (tools/voxel_guns.py). Рукоять в начале координат, ствол по −Z.
## Точки: дуло, хват левой, магазин, экстракция.
static var POINTS: Dictionary = _points()
static var _cache: Dictionary = {}

static func _points() -> Dictionary:
	var r := {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/points.json"))
	for id: String in d:
		r[id] = {}
		for k: String in d[id]: r[id][k] = Vector3(d[id][k][0], d[id][k][1], d[id][k][2])
	return r

## Части: body, bolt, mag — отдельные меши; whole — слитая модель третьего лица.
static func parts(id: String) -> Dictionary:
	if not _cache.has(id):
		var r := {}
		for p: String in ["body", "bolt", "mag", "whole"]: r[p] = load("res://assets/models/%s_%s.res" % [id, p])
		_cache[id] = r
	return _cache[id]

static var _icons: Dictionary = {}
## Картинка держится в кеше: канва хранит только номер текстуры.
static func icon(id: String) -> Texture2D:
	if not _icons.has(id): _icons[id] = load("res://assets/icons/%s.png" % id)
	return _icons[id]
