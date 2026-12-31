extends Node
## Автотест: одни боты доигрывают матч. MODE=bomb MAP=bazar DIFF=1 ROUNDS=4 godot --headless --fixed-fps 60 --path . res://tools/auto.tscn -- --nosave
var m: Match
var st := {"plant":0,"defuse":0,"boom":0,"rounds":[0,0]}
var lastb := ""
var lastr := 0
var t0 := 0
func _ready() -> void:
	t0 = Time.get_ticks_msec(); seed(int(OS.get_environment("SEED"))); Game.auto = true
	Game.match_opts = {"mode":OS.get_environment("MODE"),"map":OS.get_environment("MAP"),"diff":int(OS.get_environment("DIFF")),"side":0,"rounds":int(OS.get_environment("ROUNDS"))}
	m = load("res://match.tscn").instantiate(); add_child(m)
func _physics_process(_d: float) -> void:
	if m.bomb_state != lastb:
		if m.bomb_state == "planted": st.plant += 1
		if m.bomb_state == "defused": st.defuse += 1
		if m.bomb_state == "exploded": st.boom += 1
		lastb = m.bomb_state
	if m.round_n != lastr:
		lastr = m.round_n
		if OS.get_environment("V") != "": print("r", lastr, " ", m.scores, " деньги ", m.actors.map(func(a): return a.money))
	for a in m.actors:
		if a.alive and (a.global_position.y < -1 or not a.global_position.is_finite()): print("ОШИБКА: боец вне карты ", a.global_position); get_tree().quit(1); return
	if m.over or m.now > 1500:
		var k := 0; var hs := 0
		for a in m.actors: k += a.kills
		print("%s/%s d%d: %s за %d с игры (%.0f с), счёт %s, раундов %d, убийств %d, плантов %d, дефьюзов %d, взрывов %d, волна %d | %s" % [m.mode, m.map.id, m.diff, m.result if m.over else "НЕ ЗАКОНЧЕН", m.now, (Time.get_ticks_msec()-t0)/1000.0, m.scores, m.round_n, k, st.plant, st.defuse, st.boom, m.wave, m.actors.map(func(a): return "%d-%d" % [a.kills, a.deaths])])
		get_tree().quit(0 if m.over else 1); set_physics_process(false)
