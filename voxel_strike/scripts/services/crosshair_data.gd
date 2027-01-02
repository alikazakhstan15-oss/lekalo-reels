class_name CrosshairData
## Профиль прицела. Обмен строкой VS2; старые строки VS1 тоже читаются.
const STYLES: Array[String] = ["Динамический крест", "Динамический круг", "Динамический крест (разделяющийся)", "Статичный круг", "Статичный крест", "Крест с откликом на выстрел", "Только точка", "Динамические четверти", "Статичный квадрат", "Статичные четверти"]
const MENU_ORDER: Array[int] = [4, 3, 8, 6, 9, 0, 1, 2, 5, 7]
const RANGES := {"style": [0, 9], "alpha": [0, 255], "len": [0, 64], "thick": [0, 32], "gap": [-10, 64], "dot": [0, 1], "t": [0, 1], "outline": [0, 2], "oalpha": [0, 255], "recoil": [0, 1], "limit": [0, 255], "split": [0, 127], "inner": [0, 100], "outer": [30, 100], "ratio": [0, 100]}
const ORDER: Array[String] = ["style", "color", "alpha", "len", "thick", "gap", "dot", "t", "outline", "ocolor", "oalpha", "recoil", "limit", "split", "inner", "outer", "ratio"]
const BASE := {"style": 0, "color": "00ff00", "alpha": 255, "len": 8, "thick": 2, "gap": 4, "dot": 0, "t": 0, "outline": 1, "ocolor": "000000", "oalpha": 255, "recoil": 1, "limit": 255, "split": 3, "inner": 0, "outer": 100, "ratio": 100}

static func presets() -> Array[Dictionary]:
	return [_with({}), _with({"style": 4, "len": 6, "gap": 1, "recoil": 0}), _with({"style": 7, "color": "00ffff", "ratio": 50})]

static func _with(o: Dictionary) -> Dictionary:
	var r := BASE.duplicate()
	r.merge(o, true)
	return r

static func encode(c: Dictionary) -> String:
	var p: PackedStringArray = ["VS2"]
	for k in ORDER: p.append(str(c[k]))
	return ";".join(p)

static func _hex(x: String) -> bool: return x.length() == 6 and x.is_valid_hex_number()

## Пустой словарь, если строка неверна.
static func decode(s: String) -> Dictionary:
	s = s.strip_edges()
	if s.length() > 120: return {}
	var p := s.split(";")
	if p[0] == "VS1": return _old(p)
	if p.size() != ORDER.size() + 1 or p[0] != "VS2": return {}
	var r := {}
	for i in ORDER.size():
		var k := ORDER[i]
		var x := p[i + 1]
		if k == "color" or k == "ocolor":
			if not _hex(x): return {}
			r[k] = x.to_lower()
		else:
			if not x.is_valid_int() or int(x) < RANGES[k][0] or int(x) > RANGES[k][1]: return {}
			r[k] = int(x)
	return r

static func _old(p: PackedStringArray) -> Dictionary:
	if p.size() != 13 or not _hex(p[1]) or not _hex(p[10]): return {}
	var hi := {2: 100, 3: 24, 4: 8, 5: 24, 6: 1, 7: 8, 8: 1, 9: 1, 11: 3, 12: 2}
	for i: int in hi: if not p[i].is_valid_int() or int(p[i]) < 0 or int(p[i]) > hi[i]: return {}
	var a := roundi(int(p[2]) * 2.55)
	return _with({"style": 0 if int(p[12]) == 1 else 4, "color": p[1].to_lower(), "alpha": a, "len": int(p[3]), "thick": int(p[4]), "gap": int(p[5]), "dot": int(p[6]), "t": 1 - int(p[8]), "outline": int(p[9]), "ocolor": p[10].to_lower(), "oalpha": a, "recoil": 1 if int(p[12]) == 2 else 0})
