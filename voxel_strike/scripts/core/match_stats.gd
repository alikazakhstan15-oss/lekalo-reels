class_name MatchStats extends RefCounted
## Учёт одного участника за матч: те же показатели, что в таблице CS2. Без сцены.
const ASSIST_DAMAGE := 41          ## урона для помощи
const TRADE_TIME := 5.0            ## размен: убийцу выбили за столько секунд
const SUMS: Array[String] = ["kills", "deaths", "assists", "heads", "damage", "shots", "hits", "rounds", "kast", "mvp", "first", "plants", "defuses", "k2", "k3", "k4", "k5", "time"]
var d := {"kills": 0, "deaths": 0, "assists": 0, "heads": 0, "damage": 0, "shots": 0, "hits": 0, "rounds": 0, "kast": 0, "mvp": 0, "first": 0, "plants": 0, "defuses": 0, "k2": 0, "k3": 0, "k4": 0, "k5": 0, "time": 0}
var guns := {}                     ## ствол -> {kills, heads, shots, hits, damage}
var r_kills := 0
var r_damage := 0
var r_good := false                ## убил, помог или был разменян
var r_dead := false

func gun(id: String) -> Dictionary:
	if Gear.is_gear(id): return {"kills": 0, "heads": 0, "shots": 0, "hits": 0, "damage": 0}      # в списке стволов гранат нет
	if not guns.has(id): guns[id] = {"kills": 0, "heads": 0, "shots": 0, "hits": 0, "damage": 0}
	return guns[id]

func begin_round() -> void:
	r_kills = 0
	r_damage = 0
	r_good = false
	r_dead = false

func shot(id: String, hit: bool) -> void:
	d.shots += 1
	gun(id).shots += 1
	if hit:
		d.hits += 1
		gun(id).hits += 1

func dealt(id: String, n: int) -> void:
	d.damage += n
	r_damage += n
	gun(id).damage += n

func killed(id: String, head: bool) -> void:
	d.kills += 1
	r_kills += 1
	r_good = true
	gun(id).kills += 1
	if head:
		d.heads += 1
		gun(id).heads += 1

func end_round() -> void:
	d.rounds += 1
	if r_good or not r_dead: d.kast += 1
	if r_kills >= 2: d["k%d" % mini(r_kills, 5)] += 1

# ---------- производные ----------
static func kd(s: Dictionary) -> float: return float(s.get("kills", 0)) / maxf(1.0, s.get("deaths", 0))
static func per_round(s: Dictionary, k: String) -> float: return float(s.get(k, 0)) / maxf(1.0, s.get("rounds", 0))
static func share(a: int, b: int) -> int: return roundi(100.0 * a / maxi(1, b))

## Оценка по открытой приближённой формуле рейтинга 2.0: 1,00 — средний боец.
static func rating(s: Dictionary) -> float:
	if int(s.get("rounds", 0)) == 0: return 0.0
	var k := per_round(s, "kills")
	var impact := 2.13 * k + 0.42 * per_round(s, "assists") - 0.41
	return maxf(0.0, 0.0073 * 100.0 * per_round(s, "kast") + 0.3591 * k - 0.5329 * per_round(s, "deaths") + 0.2372 * impact + 0.0032 * per_round(s, "damage") + 0.1587)
