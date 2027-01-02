class_name CrosshairData
## Профиль прицела и обмен короткой строкой VS1.
const MODES: Array[String] = ["Статичный", "Динамический", "По отдаче"]
## имя: [мин, макс]
const RANGES := {"alpha": [20, 100], "len": [0, 24], "thick": [1, 8], "gap": [0, 24], "dot": [0, 1], "dot_size": [1, 8], "top": [0, 1], "outline": [0, 1], "othick": [1, 3], "mode": [0, 2]}
const ORDER: Array[String] = ["color", "alpha", "len", "thick", "gap", "dot", "dot_size", "top", "outline", "ocolor", "othick", "mode"]

static func presets() -> Array[Dictionary]:
	return [
		{"color": "f5f0e5", "alpha": 100, "len": 8, "thick": 2, "gap": 5, "dot": 0, "dot_size": 2, "top": 1, "outline": 1, "ocolor": "131d25", "othick": 1, "mode": 0},
		{"color": "60d0c2", "alpha": 100, "len": 6, "thick": 3, "gap": 4, "dot": 1, "dot_size": 2, "top": 1, "outline": 1, "ocolor": "0e2a2c", "othick": 1, "mode": 1},
		{"color": "f4b551", "alpha": 90, "len": 10, "thick": 2, "gap": 7, "dot": 1, "dot_size": 3, "top": 0, "outline": 1, "ocolor": "131d25", "othick": 2, "mode": 2}]

static func encode(c: Dictionary) -> String:
	var p: PackedStringArray = ["VS1"]
	for k in ORDER: p.append(str(c[k]))
	return ";".join(p)

## Пустой словарь, если строка неверна.
static func decode(s: String) -> Dictionary:
	s = s.strip_edges()
	if s.length() > 80: return {}
	var p := s.split(";")
	if p.size() != ORDER.size() + 1 or p[0] != "VS1": return {}
	var r := {}
	for i in ORDER.size():
		var k := ORDER[i]
		var x := p[i + 1]
		if k == "color" or k == "ocolor":
			if x.length() != 6 or not x.is_valid_hex_number(): return {}
			r[k] = x.to_lower()
		else:
			if not x.is_valid_int() or int(x) < RANGES[k][0] or int(x) > RANGES[k][1]: return {}
			r[k] = int(x)
	return r
