extends Node
## Звук: отдельные шины, ограниченный пул источников, без немедленных повторов шагов.
const N3 := 14
const N2 := 8
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _i3 := 0
var _i2 := 0
var _cache: Dictionary = {}
var _last_step: Dictionary = {}
var _amb: AudioStreamPlayer

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["SFX", "Ambient", "UI"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)

func _ready() -> void:
	for i in N3:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 7.0
		p.max_distance = 55.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_p3.append(p)
	for i in N2:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_p2.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Ambient"
	add_child(_amb)
	Settings._apply("vol_master")

func stream(n: String) -> AudioStream:
	if not _cache.has(n): _cache[n] = load("res://assets/sounds/%s.wav" % n)
	return _cache[n]

func play(n: String, db := 0.0, pitch := 1.0, bus := "SFX") -> void:
	var p := _p2[_i2]
	_i2 = (_i2 + 1) % N2
	p.stream = stream(n)
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

func ui(n := "ui_tap") -> void: play(n, 0.0, 1.0, "UI")

func play_at(n: String, pos: Vector3, db := 0.0, pitch := 1.0, far := 55.0) -> void:
	var p := _p3[_i3]
	_i3 = (_i3 + 1) % N3
	p.stream = stream(n)
	p.global_position = pos
	p.volume_db = db
	p.pitch_scale = pitch
	p.max_distance = far
	p.play()

## Голос ствола: запись, высота, громкость, слышимость в метрах.
const SHOTS := {"glock": ["shtrih", 1.14, 0.0, 75.0], "p250": ["shtrih", 0.94, 0.0, 75.0], "fiveseven": ["shtrih", 1.06, 0.0, 75.0], "tec9": ["roy", 1.05, 0.0, 75.0], "cz75": ["shtrih", 1.2, 0.0, 75.0], "deagle": ["linza", 1.55, -1.0, 90.0], "aug": ["rif", 1.1, 0.0, 90.0], "sg553": ["rif", 0.95, 0.0, 90.0], "ssg08": ["linza", 1.18, -1.0, 90.0], "mp9": ["roy", 1.12, 0.0, 80.0], "mp7": ["roy", 0.94, 0.0, 80.0], "mp5sd": ["sd", 1.1, -3.0, 32.0], "ump45": ["roy", 0.8, 1.0, 85.0], "p90": ["roy", 1.2, 0.0, 80.0], "bizon": ["roy", 0.88, 0.0, 80.0], "galil": ["rif", 1.07, 0.0, 90.0], "famas": ["rif", 1.14, 0.0, 90.0], "m4a4": ["rif", 1.2, 0.0, 90.0], "m4a1s": ["sd", 0.9, -1.0, 38.0]}
func shot(id: String) -> void:
	var v: Array = SHOTS.get(id, [id, 1.0, 0.0, 90.0])
	play("fire_" + v[0], -5.0 + v[2], v[1] * randf_range(0.98, 1.02))
func shot_at(id: String, pos: Vector3) -> void:
	var v: Array = SHOTS.get(id, [id, 1.0, 0.0, 90.0])
	play_at("fire_" + v[0], pos, 4.0 + v[2], v[1] * randf_range(0.97, 1.03), v[3])

func step(surface: String, pos: Vector3, own: bool, loud: bool) -> void:
	var k := randi() % 4
	if k == _last_step.get(surface, -1): k = (k + 1) % 4
	_last_step[surface] = k
	var n := "step_%s_%d" % [surface, k]
	if own: play(n, -9.0 if loud else -20.0)
	elif loud: play_at(n, pos, 2.0, 1.0, 22.0)

func ambient(on: bool) -> void:
	if on and not _amb.playing:
		var s: AudioStreamWAV = stream("ambient_sea")
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_amb.stream = s
		_amb.play()
	elif not on: _amb.stop()
