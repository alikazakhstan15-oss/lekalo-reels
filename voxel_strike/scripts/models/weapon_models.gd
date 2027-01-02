class_name WeaponModels
## Оригинальные силуэты четырёх моделей. Рукоять в начале координат, ствол по −Z.
const DARK := Color("2e3a42")
const DEEP := Color("1f282e")
const MID := Color("4a5962")
const EDGE := Color("8496a0")
const SAND := Color("d5af7e")
const CREAM := Color("efe6d2")
const TEAL := Color("60d0c2")
const TEAL_D := Color("317c77")
const AMBER := Color("f4b551")
const COPPER := Color("c07a4d")
## Точки: дуло, хват правой, хват левой, магазин, экстракция
const POINTS := {
	"rif": {"muzzle": Vector3(0, 0.075, -0.62), "l": Vector3(-0.012, 0.005, -0.34), "mag": Vector3(0, 0.01, -0.12), "eject": Vector3(0.05, 0.09, -0.06), "off": Vector3(0.0, 0, 0)},
	"shtrih": {"muzzle": Vector3(0, 0.085, -0.27), "l": Vector3(-0.045, -0.03, 0.01), "mag": Vector3(0, -0.03, 0.01), "eject": Vector3(0.04, 0.1, -0.04), "off": Vector3(-0.03, 0.0, -0.1)},
	"roy": {"muzzle": Vector3(0, 0.07, -0.42), "l": Vector3(-0.01, -0.005, -0.24), "mag": Vector3(0, 0.0, -0.1), "eject": Vector3(0.05, 0.09, -0.04), "off": Vector3(0, 0, -0.03)},
	"linza": {"muzzle": Vector3(0, 0.07, -0.86), "l": Vector3(-0.012, 0.0, -0.36), "mag": Vector3(0, 0.0, -0.13), "eject": Vector3(0.05, 0.08, -0.04), "off": Vector3(0, -0.02, 0.02)}}
static var _cache: Dictionary = {}

## Части: body, bolt, mag — отдельные меши; whole — слитая модель третьего лица.
static func parts(id: String, view: bool) -> Dictionary:
	var key := id + str(view)
	if not _cache.has(key):
		var r := {}
		for p: String in ["body", "bolt", "mag"]:
			var b := BoxBuilder.new()
			_build(id, p, b)
			r[p] = b.commit(view)
		var w := BoxBuilder.new()
		for p: String in ["body", "bolt", "mag"]: _build(id, p, w, true)
		r["whole"] = w.commit(false)
		_cache[key] = r
	return _cache[key]

static func _build(id: String, part: String, b: BoxBuilder, whole := false) -> void:
	var o: Vector3 = POINTS[id].mag if whole and part == "mag" else Vector3.ZERO
	match id + "/" + part:
		"rif/body":
			b.box(Vector3(0, 0.07, -0.06), Vector3(0.066, 0.075, 0.30), DARK)
			b.box(Vector3(0, 0.112, -0.03), Vector3(0.05, 0.018, 0.22), MID)
			b.box(Vector3(0, 0.03, -0.10), Vector3(0.058, 0.03, 0.14), DEEP)
			b.box(Vector3(0, 0.075, -0.32), Vector3(0.074, 0.066, 0.22), SAND)       # песочная накладка
			b.box(Vector3(0, 0.113, -0.32), Vector3(0.046, 0.014, 0.20), Color("b68c63"))
			b.box(Vector3(0, 0.037, -0.30), Vector3(0.05, 0.016, 0.16), Color("b68c63"))
			for i in 3:
				b.box(Vector3(0, 0.076, -0.265 - i * 0.045), Vector3(0.079, 0.034, 0.016), TEAL)   # три деления
			b.box(Vector3(0, 0.075, -0.50), Vector3(0.028, 0.028, 0.15), MID)
			b.box(Vector3(0, 0.075, -0.585), Vector3(0.044, 0.044, 0.06), DEEP)
			b.box(Vector3(0, 0.075, -0.583), Vector3(0.048, 0.014, 0.03), EDGE)
			b.box(Vector3(0, 0.125, -0.43), Vector3(0.012, 0.045, 0.02), DEEP)        # мушка
			b.box(Vector3(0, 0.148, -0.43), Vector3(0.012, 0.01, 0.02), TEAL)
			b.box(Vector3(-0.017, 0.137, 0.06), Vector3(0.012, 0.03, 0.025), DEEP)
			b.box(Vector3(0.017, 0.137, 0.06), Vector3(0.012, 0.03, 0.025), DEEP)
			b.box(Vector3(0, 0.06, 0.13), Vector3(0.05, 0.05, 0.1), DEEP)             # ступенчатый приклад
			b.box(Vector3(0, 0.05, 0.21), Vector3(0.056, 0.085, 0.09), DARK)
			b.box(Vector3(0, 0.035, 0.265), Vector3(0.056, 0.125, 0.03), DEEP, "rubber")
			b.box(Vector3(0, -0.02, 0.02), Vector3(0.042, 0.07, 0.055), DEEP, "rubber", 0, Vector3(0.25, 0, 0))
			b.box(Vector3(0, -0.07, 0.035), Vector3(0.044, 0.05, 0.055), DEEP, "rubber", 0, Vector3(0.25, 0, 0))
			_guard(b, -0.035, 0.0)
			b.box(Vector3(0.0345, 0.085, -0.05), Vector3(0.003, 0.03, 0.09), DEEP)
			b.box(Vector3(-0.0345, 0.06, 0.02), Vector3(0.004, 0.012, 0.03), AMBER)
		"rif/bolt":
			b.box(Vector3(0, 0.126, -0.10), Vector3(0.036, 0.02, 0.13), EDGE)
			b.box(Vector3(0, 0.137, -0.13), Vector3(0.05, 0.012, 0.03), MID)
			b.box(Vector3(0.036, 0.09, -0.06), Vector3(0.008, 0.022, 0.06), EDGE)
		"rif/mag":
			b.box(o + Vector3(0, -0.055, 0), Vector3(0.04, 0.12, 0.072), MID)
			b.box(o + Vector3(0, -0.125, -0.008), Vector3(0.04, 0.05, 0.072), MID)
			b.box(o + Vector3(0, -0.155, -0.01), Vector3(0.048, 0.016, 0.082), DEEP)
			b.box(o + Vector3(0, -0.09, -0.005), Vector3(0.043, 0.02, 0.05), SAND)
			b.box(o + Vector3(0, 0.008, 0), Vector3(0.022, 0.012, 0.05), AMBER)
		"shtrih/body":
			b.box(Vector3(0, 0.05, -0.09), Vector3(0.046, 0.032, 0.25), DARK)
			b.box(Vector3(0, -0.02, 0.0), Vector3(0.044, 0.11, 0.062), DEEP, "rubber", 0, Vector3(0.2, 0, 0))
			b.box(Vector3(0, -0.02, 0.0), Vector3(0.047, 0.05, 0.03), TEAL_D, "metal", 0, Vector3(0.2, 0, 0))
			b.box(Vector3(0, 0.03, -0.16), Vector3(0.036, 0.018, 0.1), MID)
			_guard(b, -0.055, 0.012)
		"shtrih/bolt":
			b.box(Vector3(0, 0.09, -0.095), Vector3(0.058, 0.046, 0.29), CREAM)        # широкая светлая планка
			b.box(Vector3(0, 0.116, -0.095), Vector3(0.034, 0.01, 0.27), Color("c9bfa8"))
			for i in 4: b.box(Vector3(0, 0.088, 0.03 - i * 0.014), Vector3(0.061, 0.034, 0.006), DARK)
			b.box(Vector3(0, 0.085, -0.242), Vector3(0.028, 0.026, 0.012), DEEP)
			b.box(Vector3(0, 0.126, -0.225), Vector3(0.01, 0.014, 0.014), TEAL)
			b.box(Vector3(-0.013, 0.126, 0.035), Vector3(0.01, 0.014, 0.014), DEEP)
			b.box(Vector3(0.013, 0.126, 0.035), Vector3(0.01, 0.014, 0.014), DEEP)
		"shtrih/mag":
			b.box(o + Vector3(0, -0.03, 0.005), Vector3(0.032, 0.1, 0.044), MID, "metal", 0, Vector3(0.2, 0, 0))
			b.box(o + Vector3(0, -0.085, 0.018), Vector3(0.05, 0.018, 0.07), CREAM, "metal", 0, Vector3(0.2, 0, 0))
		"roy/body":
			b.box(Vector3(0, 0.07, -0.08), Vector3(0.078, 0.085, 0.30), Color("3b4a50"))
			b.box(Vector3(0, 0.118, -0.06), Vector3(0.052, 0.014, 0.2), DEEP)
			for i in 5: b.box(Vector3(0, 0.038 + i * 0.016, -0.06 - i * 0.022), Vector3(0.082, 0.017, 0.035), AMBER)   # диагональная полоса
			b.box(Vector3(0, 0.07, -0.30), Vector3(0.05, 0.05, 0.16), DEEP)
			b.box(Vector3(0, 0.07, -0.395), Vector3(0.06, 0.06, 0.04), MID)
			b.box(Vector3(0, -0.005, -0.25), Vector3(0.056, 0.07, 0.03), DARK)          # широкая скоба
			b.box(Vector3(0, -0.045, -0.20), Vector3(0.05, 0.016, 0.12), DARK)
			b.box(Vector3(0, -0.03, 0.02), Vector3(0.042, 0.1, 0.056), DEEP, "rubber", 0, Vector3(0.2, 0, 0))
			b.box(Vector3(0, 0.085, 0.10), Vector3(0.02, 0.02, 0.1), MID)
			b.box(Vector3(0, 0.04, 0.155), Vector3(0.03, 0.11, 0.02), DEEP, "rubber")
			b.box(Vector3(0, 0.135, -0.16), Vector3(0.012, 0.022, 0.016), TEAL)
			b.box(Vector3(-0.016, 0.135, 0.02), Vector3(0.01, 0.022, 0.016), DEEP)
			b.box(Vector3(0.016, 0.135, 0.02), Vector3(0.01, 0.022, 0.016), DEEP)
			_guard(b, -0.04, 0.0)
		"roy/bolt":
			b.box(Vector3(0.044, 0.085, -0.08), Vector3(0.02, 0.018, 0.05), EDGE)
			b.box(Vector3(0, 0.127, -0.07), Vector3(0.03, 0.012, 0.09), EDGE)
		"roy/mag":
			b.box(o + Vector3(0, -0.08, 0), Vector3(0.038, 0.19, 0.05), MID)
			b.box(o + Vector3(0, -0.18, 0), Vector3(0.046, 0.016, 0.06), AMBER)
			for i in 3: b.box(o + Vector3(0, -0.06 - i * 0.035, 0), Vector3(0.041, 0.01, 0.036), DEEP)
		"linza/body":
			b.box(Vector3(0, 0.06, -0.06), Vector3(0.06, 0.07, 0.34), TEAL_D)
			b.box(Vector3(0, 0.05, -0.33), Vector3(0.056, 0.05, 0.24), Color("22595b"))
			b.box(Vector3(0, 0.07, -0.60), Vector3(0.026, 0.026, 0.42), MID)
			b.box(Vector3(0, 0.07, -0.82), Vector3(0.04, 0.036, 0.07), DEEP)
			b.box(Vector3(0, 0.07, -0.47), Vector3(0.036, 0.036, 0.03), COPPER)
			b.box(Vector3(0, 0.045, 0.17), Vector3(0.046, 0.06, 0.16), Color("22595b"))
			b.box(Vector3(0, 0.03, 0.265), Vector3(0.05, 0.13, 0.05), TEAL_D)
			b.box(Vector3(0, 0.03, 0.298), Vector3(0.05, 0.13, 0.018), DEEP, "rubber")
			b.box(Vector3(0, 0.09, 0.19), Vector3(0.036, 0.03, 0.1), COPPER)
			b.box(Vector3(0, -0.03, 0.03), Vector3(0.04, 0.1, 0.055), DEEP, "rubber", 0, Vector3(0.28, 0, 0))
			b.box(Vector3(0, 0.155, -0.08), Vector3(0.066, 0.046, 0.2), DARK)           # квадратная оптика со срезами
			b.box(Vector3(0, 0.155, -0.08), Vector3(0.046, 0.066, 0.2), DARK)
			b.box(Vector3(0, 0.155, -0.20), Vector3(0.078, 0.052, 0.045), DEEP)
			b.box(Vector3(0, 0.155, -0.20), Vector3(0.052, 0.078, 0.045), DEEP)
			b.box(Vector3(0, 0.155, -0.222), Vector3(0.05, 0.05, 0.006), TEAL)
			b.box(Vector3(0, 0.155, 0.022), Vector3(0.044, 0.044, 0.006), TEAL)
			b.box(Vector3(0, 0.11, -0.14), Vector3(0.03, 0.04, 0.025), MID)
			b.box(Vector3(0, 0.11, -0.01), Vector3(0.03, 0.04, 0.025), MID)
			b.box(Vector3(0.045, 0.155, -0.08), Vector3(0.024, 0.024, 0.03), COPPER)
			_guard(b, -0.035, 0.0)
		"linza/bolt":
			b.box(Vector3(0.036, 0.08, -0.02), Vector3(0.014, 0.022, 0.1), EDGE)
			b.box(Vector3(0.058, 0.07, 0.01), Vector3(0.05, 0.014, 0.014), EDGE)
			b.box(Vector3(0.088, 0.066, 0.01), Vector3(0.024, 0.026, 0.026), COPPER)
		"linza/mag":
			b.box(o + Vector3(0, -0.03, 0), Vector3(0.036, 0.09, 0.09), DEEP)
			b.box(o + Vector3(0, -0.08, 0), Vector3(0.044, 0.016, 0.1), COPPER)

static func _guard(b: BoxBuilder, z: float, y: float) -> void:
	b.box(Vector3(0, y + 0.018, z - 0.028), Vector3(0.016, 0.034, 0.008), DEEP)
	b.box(Vector3(0, y - 0.002, z), Vector3(0.016, 0.008, 0.06), DEEP)
	b.box(Vector3(0, y + 0.02, z + 0.005), Vector3(0.01, 0.026, 0.01), EDGE)
