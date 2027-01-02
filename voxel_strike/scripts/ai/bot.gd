class_name Bot extends Node
## Бот: те же команды, стрельба, видимость и экономика, что у игрока. Сложность — реакция и ошибка наведения.
const SKILL := [   ## реакция, ошибка начальная/остаточная (°), скорость поворота (°/с), компенсация отдачи, доля в голову
	{"react": 0.75, "err0": 8.0, "err": 2.4, "turn": 210.0, "comp": 0.3, "head": 0.08},
	{"react": 0.5, "err0": 5.2, "err": 1.3, "turn": 300.0, "comp": 0.55, "head": 0.2},
	{"react": 0.28, "err0": 3.0, "err": 0.6, "turn": 420.0, "comp": 0.8, "head": 0.34}]
const VIEW_COS := 0.42
var f: Fighter
var arena: MatchArena
var agent := NavigationAgent3D.new()
var index := 0
var skill: Dictionary
var rng := RandomNumberGenerator.new()
var goal := Vector3.ZERO
var goal_face := Vector3.ZERO
var want_use := false
var route: Array = []
var target: Fighter
var target_visible := false
var using := false
var _seen_since := 0.0
var _last_seen := Vector3.ZERO
var _last_seen_t := -100.0
var _noise := Vector3.ZERO
var _noise_t := -100.0
var _err := Vector2.ZERO
var _err_goal := Vector2.ZERO
var _err_t := 0.0
var _err_size := 5.0
var _headshot := false
var _burst := 0
var _next_shot := 0.0
var _pressed := false
var _strafe := 1.0
var _strafe_t := 0.0
var _t := 0.0
var _path_t := 0.0
var _stuck_pos := Vector3.ZERO
var _stuck_t := 0.0
var _unstick := 0.0
var _look_noise := 0.0
var wait_until := 0.0
var blind_until := -1.0
var nade_t := 4.0

func setup(a: MatchArena, fighter: Fighter, i: int, level: int) -> void:
	arena = a
	f = fighter
	index = i
	skill = SKILL[level]
	rng.seed = 1000 + i * 77 + a.match_seed
	f.add_child(agent)
	agent.radius = 0.4
	agent.height = 1.8
	agent.path_desired_distance = 0.55
	agent.target_desired_distance = 0.5
	agent.path_max_distance = 1.6
	agent.avoidance_enabled = false
	a.noise.connect(_on_noise)
	f.damaged.connect(_on_hurt)

func begin_round() -> void:
	target = null
	target_visible = false
	_last_seen_t = -100.0
	_noise_t = -100.0
	route = []
	want_use = false
	using = false
	_pressed = false
	_burst = 0
	_stuck_t = 0.0
	wait_until = rng.randf_range(0.0, 7.0)
	goal = f.global_position

func _on_noise(pos: Vector3, team: int, loud: float) -> void:
	if not f.alive or team == f.team or pos.distance_to(f.global_position) > loud: return
	var d := pos.distance_to(f.global_position)
	_noise = pos + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * d * 0.12     # слух неточен
	_noise_t = _t

func _on_hurt(info: Dictionary) -> void:
	if info.from and not target_visible:
		var p: Vector3 = (info.from as Fighter).global_position
		_noise = p + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
		_noise_t = _t

func _physics_process(dt: float) -> void:
	_t += dt
	if not f.alive or f.frozen: return
	var tick := Engine.get_physics_frames()
	if (tick + index) % 6 == 0: _look_around()
	if (tick + index * 3) % 15 == 0: arena.direct(self)
	_aim(dt)
	_move(dt)
	_shoot()

func _can_see(e: Fighter, cone: bool) -> bool:
	var eye := f.eye()
	var to := e.eye() - Vector3.UP * 0.12
	var v := to - eye
	if v.length() > 60.0: return false
	if cone and v.normalized().dot(Ballistics.direction(f.aim(), Vector2.ZERO)) < VIEW_COS: return false
	if arena.screen_blocks(eye, to): return false
	var space := f.get_world_3d().direct_space_state
	if Ballistics.ray(space, eye, to, Ballistics.MASK_WORLD).is_empty(): return true
	return Ballistics.ray(space, eye, e.global_position + Vector3.UP * lerpf(1.05, 0.65, e.crouch_t), Ballistics.MASK_WORLD).is_empty()

func _look_around() -> void:
	if _t < blind_until:
		target_visible = false
		_burst = 0
		return
	var best: Fighter = null
	var bd := 1e9
	for e in arena.fighters:
		if e.team == f.team or not e.alive: continue
		if _can_see(e, e != target or not target_visible):
			var d := e.global_position.distance_to(f.global_position) * (0.7 if e == target else 1.0)
			if d < bd:
				bd = d
				best = e
	if best:
		if best != target or not target_visible:
			_seen_since = _t + float(skill.react) * rng.randf_range(0.8, 1.35) * _ready_factor(best)
			_err_size = float(skill.err0) * rng.randf_range(0.7, 1.2)
			_err_t = 0.0
			_headshot = rng.randf() < float(skill.head)
		target = best
		target_visible = true
		_last_seen = best.global_position
		_last_seen_t = _t
		arena.report(f.team, best.global_position, _t)
	elif target_visible:
		target_visible = false
		_burst = 0

## Кто стоит и уже смотрит в нужную сторону, реагирует быстрее бегущего.
func _ready_factor(e: Fighter) -> float:
	var ang := (e.eye() - f.eye()).normalized().angle_to(Ballistics.direction(f.aim(), Vector2.ZERO))
	return lerpf(0.55, 1.15, clampf(ang / 0.7, 0.0, 1.0)) * (1.0 if f.h_speed() < 1.0 else 1.35)

func _aim(dt: float) -> void:
	var look := Vector3.ZERO
	var fast := false
	if target_visible and target.alive and _t >= _seen_since - 0.12:
		look = target.global_position + target.velocity * 0.04
		look.y += lerpf(1.62, 1.14, target.crouch_t) if _headshot else lerpf(1.18, 0.75, target.crouch_t)
		fast = true
		_err_t -= dt
		_err_size = lerpf(_err_size, float(skill.err), 1.0 - exp(-dt * 2.6))
		if _err_t <= 0.0:
			_err_t = rng.randf_range(0.18, 0.4)
			_err_goal = Vector2.from_angle(rng.randf() * TAU) * _err_size * sqrt(rng.randf())
		_err = _err.lerp(_err_goal, 1.0 - exp(-dt * 9.0))
	elif _t - _last_seen_t < 2.5: look = _last_seen + Vector3.UP * 1.3
	elif _t - _noise_t < 1.8 and _noise.distance_to(f.global_position) < 22.0: look = _noise + Vector3.UP * 1.3
	elif agent.is_navigation_finished() or using:
		_look_noise += dt
		look = goal_face + Vector3.UP * 1.4
		if not using: look += Vector3(sin(_look_noise * 0.7 + index), 0, cos(_look_noise * 0.5 + index)) * f.global_position.distance_to(goal_face) * 0.25
	else:
		var p := agent.get_next_path_position()
		look = f.global_position + (p - f.global_position).normalized() * 6.0
		look.y = f.global_position.y + 1.45
	var v := look - f.eye()
	if v.length() < 0.3: return
	var want := Vector2(atan2(-v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length()))
	if fast:
		want += Vector2(-deg_to_rad(_err.x), deg_to_rad(_err.y))
		var r := f.weapon().recoil_offset() * float(skill.comp)
		want += Vector2(deg_to_rad(r.x), -deg_to_rad(r.y))
	var mx := deg_to_rad(float(skill.turn) * (1.0 if fast else 0.7)) * dt
	var dy := wrapf(want.x - f.cmd_yaw, -PI, PI)
	f.cmd_yaw = wrapf(f.cmd_yaw + clampf(dy * minf(1.0, dt * 14.0), -mx, mx), -PI, PI)
	f.cmd_pitch = clampf(f.cmd_pitch + clampf((want.y - f.cmd_pitch) * minf(1.0, dt * 14.0), -mx, mx), -1.4, 1.4)

func go(p: Vector3) -> void:
	if p.distance_to(goal) > 0.3 or _t - _path_t > 3.0:
		goal = p
		agent.target_position = p
		_path_t = _t

func _move(dt: float) -> void:
	f.cmd_walk = false
	f.cmd_crouch = false
	var dir := Vector3.ZERO
	if not agent.is_navigation_finished() and not using:
		dir = agent.get_next_path_position() - f.global_position
		dir.y = 0
		if dir.length() > 0.02: dir = dir.normalized()
	var fighting := target_visible and _t >= _seen_since - 0.1
	if using: f.cmd_crouch = not fighting
	elif fighting and not want_use:
		var d := target.global_position.distance_to(f.global_position)
		_strafe_t -= dt
		if _strafe_t <= 0.0:
			_strafe_t = rng.randf_range(0.35, 0.8)
			_strafe = [-1.0, 1.0, 0.0][rng.randi() % 3]
		# останавливается перед точным выстрелом, вблизи смещается
		var side := Basis(Vector3.UP, f.cmd_yaw) * Vector3.RIGHT * _strafe
		dir = side * (1.0 if d < 7.0 or (_burst <= 0 and _t < _next_shot - 0.13) else 0.0)
		f.cmd_crouch = d > 16.0 and index % 2 == 0 and _burst > 0
	# не толпиться с союзником
	for a in arena.fighters:
		if a != f and a.alive and a.team == f.team:
			var v := f.global_position - a.global_position
			if v.length() < 0.8 and v.length() > 0.01: dir += Vector3(v.x, 0, v.z).normalized() * 0.55
	var out := arena.nades.escape(f.global_position)      # из огня бежать сразу
	if out != Vector3.ZERO:
		dir = out
		f.cmd_crouch = false
	_stuck_t += dt
	if _stuck_t > 0.8:
		if dir.length() > 0.5 and not fighting and f.global_position.distance_to(_stuck_pos) < 0.35:
			_unstick = 0.45
			_strafe = 1.0 if rng.randf() < 0.5 else -1.0
			f.cmd_jump = true
			agent.target_position = goal
		_stuck_pos = f.global_position
		_stuck_t = 0.0
	if _unstick > 0.0:
		_unstick -= dt
		dir = (dir * 0.4 + dir.cross(Vector3.UP) * _strafe).normalized()
	var l := Basis(Vector3.UP, -f.cmd_yaw) * dir
	f.cmd_move = Vector2(l.x, -l.z).limit_length(1.0)
	if dir.length() < 0.05 and fighting and f.h_speed() > f.top_speed() * 0.3:     # контрстрейф перед выстрелом
		var b := Basis(Vector3.UP, -f.cmd_yaw) * -f.velocity
		f.cmd_move = Vector2(b.x, -b.z).normalized()

func _trigger(on: bool) -> void:
	if on == _pressed: return
	_pressed = on
	f.cmd_events.append({"type": "press", "aim": f.aim()} if on else {"type": "release"})

func _shoot() -> void:
	var w := f.weapon()
	f.cmd_scope = w.data.scope_fov > 0.0 and target_visible and _t > _seen_since - 0.25
	if using and not target_visible:
		_trigger(false)
		return
	if not target_visible:
		_trigger(false)
		if _t - _last_seen_t > 1.5 and _t - _noise_t > 1.5:
			if w.mag < w.data.magazine * 0.55 and w.reserve > 0 and not w.reloading: f.cmd_events.append({"type": "reload"})
			elif f.slot == 1 and f.weapons[0] and f.weapons[0].mag + f.weapons[0].reserve > 0 and not w.reloading: f.cmd_events.append({"type": "switch", "slot": 0})
		return
	if w.mag == 0:
		_trigger(false)
		if w.reloading: return
		if f.slot == 0 and f.weapons[1] and f.weapons[1].mag > 0: f.cmd_events.append({"type": "switch", "slot": 1})
		elif f.slot == 1 and f.weapons[0] and f.weapons[0].mag > 0: f.cmd_events.append({"type": "switch", "slot": 0})
		elif w.reserve > 0: f.cmd_events.append({"type": "reload"})
		return
	if _t < _seen_since: return
	var d := target.global_position.distance_to(f.global_position)
	var to := (target.global_position + Vector3.UP * lerpf(1.2, 0.8, target.crouch_t) - f.eye()).normalized()
	var off := rad_to_deg(acos(clampf(to.dot(Ballistics.direction(f.aim(), Vector2.ZERO)), -1, 1)))
	var ok := off < maxf(2.2, rad_to_deg(atan(0.55 / d))) + float(skill.err)
	if w.data.automatic:
		if _pressed:
			if w.burst >= _burst or not ok:
				_trigger(false)
				_burst = 0
				_next_shot = _t + (0.12 if d < 7.0 else rng.randf_range(0.3, 0.5))
		elif ok and _t >= _next_shot and (f.h_speed() < f.top_speed() * 0.34 or d < 5.0):
			_burst = rng.randi_range(8, 14) if d < 9.0 else (rng.randi_range(4, 7) if d < 18.0 else rng.randi_range(2, 4))
			_trigger(true)
	else:
		if _pressed: _trigger(false)
		elif ok and _t >= _next_shot and (f.h_speed() < f.top_speed() * 0.34 or d < 5.0) and (w.data.scope_fov <= 0.0 or f.scope_t >= 1.0 or d < 6.0):
			_trigger(true)
			_next_shot = _t + w.data.interval + rng.randf_range(0.03, 0.16)

func buy(l: Loadout) -> void:
	const RIFLES: Array[String] = ["rif", "m4a4", "galil", "famas", "m4a1s", "rif", "sg553", "aug"]
	const SMGS: Array[String] = ["roy", "mp9", "ump45", "mp7", "bizon", "mp5sd"]
	if l.primary == "" or l.primary in SMGS:
		if l.money >= 4000 and index % 5 == 4 and l.primary == "": l.buy("linza")
		elif l.money >= 1800:
			var can := RIFLES.filter(func(id: String) -> bool: return l.can_buy(id))
			if not can.is_empty(): l.buy(can[rng.randi() % can.size()])
		elif l.primary == "" and l.money >= 1050 and (l.money < 1700 or rng.randf() < 0.5):
			var can := SMGS.filter(func(id: String) -> bool: return l.can_buy(id))
			if not can.is_empty(): l.buy(can[rng.randi() % can.size()])
	if l.primary == "" and l.money >= 500 and l.pistol == "shtrih" and index % 2 == 0: l.buy(["glock", "p250", "fiveseven", "tec9", "cz75", "deagle"][rng.randi() % 6])
	if l.money >= 1000: l.buy("armor")
	if l.money >= 900 and index % 3 == 1: l.buy("screen")
	for i in 2: if l.money >= 300 and rng.randf() < 0.6: l.buy(Gear.NADES[rng.randi() % 4])
