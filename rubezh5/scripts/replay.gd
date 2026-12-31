class_name Replay extends Node
## Запись моментов: кольцо снимков, выделение серий, сохранение на диск.
const DIR := "user://clips"
const KEEP := 24
var m: Match
var frames := []        # [t, fast]
var evs := []           # [t, имя, аргументы]
var ft := 0.0
var streak := {}        # индекс -> [[t, жертва, id, hs, wall], ...]
var clips := []
var pend := []

func tick(dt: float) -> void:
	ft -= dt
	if ft <= 0:
		ft += .05; frames.append([m.now, m.snap_fast()])
		while frames.size() and m.now - frames[0][0] > 22: frames.pop_front()
		while evs.size() and m.now - evs[0][0] > 22: evs.pop_front()
	for p in pend.duplicate():
		if m.now > p.end + 1.4: pend.erase(p); _cut(p)

func ev(n: String, a: Array) -> void:
	evs.append([m.now, n, a.duplicate()])
	if n == "kill" and a[0] >= 0 and a[0] != a[1]: _kill(a)

func _kill(a: Array) -> void:
	var s: int = a[0]; var ac := m.actors[s]
	if not (ac == m.me or ac.peer > 0): return
	for p in pend:
		if p.who == s and m.now - p.end < 7.0: p.end = m.now; p.n += 1; p.hs += int(a[3]); p.wall = p.wall or a[4]; p.knife = p.knife or a[2] == "knife"; p.clutch = p.clutch or _clutch(ac); return
	pend.append({"who": s, "start": m.now, "end": m.now, "n": 1, "hs": int(a[3]), "wall": a[4], "knife": a[2] == "knife", "clutch": _clutch(ac), "far": m.actors[a[1]].global_position.distance_to(ac.global_position)})

func _clutch(a: Actor) -> bool: return m.mode == "bomb" and m.alive_n(a.team) == 1 and m.alive_n(1 - a.team) == 0
static func title(p: Dictionary) -> String:
	var t: String = ["", "Точный выстрел", "Двойное убийство", "Тройное убийство", "Четыре подряд", "Вся команда"][mini(p.n, 5)]
	if p.n == 1: t = "Убийство ножом" if p.knife else ("Сквозь укрытие" if p.wall else ("Один в поле" if p.clutch else "Дальний хедшот"))
	elif p.clutch: t += ", последний выживший"
	return t

func flush() -> void:
	for p in pend.duplicate(): pend.erase(p); _cut(p)
func _cut(p: Dictionary) -> void:
	if p.n < 2 and not p.knife and not p.wall and not p.clutch and not (p.hs and p.far > 32): return
	var a: float = p.start - 3.0; var b: float = p.end + 1.4
	var fr := frames.filter(func(f): return f[0] >= a and f[0] <= b)
	if fr.size() < 10: return
	var ros := m.actors.map(func(x): return [x.team, x.side, x.nick, 0, x.idx])
	var c := {"v": 1, "title": title(p), "nick": m.actors[p.who].nick, "who": p.who, "n": p.n, "hs": p.hs, "map": m.map.id, "mode": m.mode, "time": Time.get_datetime_string_from_system(false, true).left(16), "roster": ros, "frames": fr, "evs": evs.filter(func(e): return e[0] >= a and e[0] <= b and e[1] in ["shot", "ray", "kill", "throw", "spawn"]), "score": p.n * 10 + p.hs * 3 + (8 if p.clutch else 0) + (6 if p.knife else 0)}
	clips.append(c)
	if Game.persist or OS.get_environment("CLIPS") != "": save(c)

static func save(c: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR); var f := FileAccess.open_compressed("%s/%d.clip" % [DIR, int(Time.get_unix_time_from_system() * 1000)], FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f: f.store_var(c); f.close()
	var l := files()
	while l.size() > KEEP: DirAccess.remove_absolute(DIR + "/" + l.pop_back())
static func files() -> Array:
	if not DirAccess.dir_exists_absolute(DIR): return []
	var l := Array(DirAccess.get_files_at(DIR)).filter(func(x): return x.ends_with(".clip")); l.sort(); l.reverse(); return l
static func read(n: String) -> Dictionary:
	var f := FileAccess.open_compressed(DIR + "/" + n, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return {}
	var v = f.get_var(); return v if v is Dictionary and v.get("v") == 1 and Game.MAPS.has(v.get("map")) else {}
