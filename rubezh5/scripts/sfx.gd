extends Node
## Пул звуков. Файлы синтезированы tools/make_sfx.py.
var lib := {}
var p2: Array[AudioStreamPlayer] = []
var p3: Array[AudioStreamPlayer3D] = []
var i2 := 0
var i3 := 0
var music: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["shot_pistol","shot_pistol2","shot_deagle","shot_smg","shot_smg2","shot_shotgun","shot_rifle","shot_rifle2","shot_rifle3","shot_sniper","shot_sniper2","knife","hit","head","kill","reload_out","reload_in","draw","step0","step1","step2","step3","land","beep","plant","defuse","explode","bomb","flash","smoke","fire","pin","ui","buy","win","lose","round","empty","hurt","pick","ric0","ric1","bounce","music","amb"]:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p): lib[n] = load(p)
	for k in 14:
		var a := AudioStreamPlayer.new(); add_child(a); p2.append(a)
	for k in 28:
		var a := AudioStreamPlayer3D.new(); a.unit_size = 9.0; a.max_distance = 110.0
		a.attenuation_filter_cutoff_hz = 7000.0; add_child(a); p3.append(a)
	music = AudioStreamPlayer.new(); add_child(music)

func ui(n: String, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	var a := p2[i2]; i2 = (i2 + 1) % p2.size()
	a.stream = lib[n]; a.volume_db = db; a.pitch_scale = pitch; a.play()

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	var a := p3[i3]; i3 = (i3 + 1) % p3.size()
	a.global_position = pos; a.stream = lib[n]; a.volume_db = db; a.pitch_scale = pitch; a.play()

func loop(n: String, db: float) -> void:
	if not lib.has(n): return
	var s: AudioStreamWAV = lib[n]
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
	music.stream = s; music.volume_db = db; music.play()
