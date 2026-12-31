extends Node
## Проверка компиляции всех скриптов
func _ready() -> void:
	var bad := 0
	for d in ["res://scripts/", "res://tools/"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s = load(d + f)
				if s == null or not s.can_instantiate(): print("BAD ", f); bad += 1
	print("CHECK ", "FAIL" if bad else "OK"); get_tree().quit(bad)
