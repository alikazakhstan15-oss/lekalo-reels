class_name Bot extends Actor
## ИИ: зрение → цель → маршрут → стрельба.
const REACT := [.80, .50, .32, .19]
const ERR := [6.0, 3.6, 2.1, 1.2]
const HEADP := [.06, .18, .34, .5]
const RC := [.15, .45, .7, .88]
const TURN := [4.0, 6.0, 8.5, 12.0]
const FOV := [.42, .3, .2, .12]

var target: Actor
var seen_t := 0.0          # сколько секунд непрерывно видим цель
var last_pos := Vector3.ZERO
var last_t := -99.0
var think_t := 0.0
var path := PackedVector3Array()
var pi_ := 0
var goal := Vector3.ZERO
var has_goal := false
var stage := 0
var route: Array = []
var err := Vector2.ZERO
var err_t := 0.0
var aim_head := false
var burst := 0
var pause := 0.0
var strafe := 0.0
var strafe_t := 0.0
var stuck_t := 0.0
var stuck_p := Vector3.ZERO
var look_t := 0.0
var look_yaw := 0.0
var skill_boost := 0.0
var nade_cd := 0.0
var nade_aim := 0.0
var nade_to := Vector3.ZERO
var wait_t := 0.0
var use_want := false
var act_a := 0.0

func setup() -> void: think_t = randf() * .15; nade_cd = randf_range(8, 25)
func dv(a: Array) -> float: return a[match_.diff] * (1.0 - skill_boost)
func on_spawn() -> void: target = null; has_goal = false; path = PackedVector3Array(); last_t = -99; use_want = false; use_hold = false; nade_aim = 0

func round_start() -> void:
	stage = 0; has_goal = false; route = []; wait_t = randf_range(0, 1.2)
	if match_.mode == "bomb":
		if team == 0:
			var rs: Array = match_.map.d.routes[match_.plan.site]
			route = rs[(match_.plan.route if randf() < .65 else randi()) % rs.size()]
		buy_logic()

func buy_logic() -> void:
	var m := match_
	if m.mode == "waves" and armor < 60: m.buy(self, "armor")
	var order: Array
	if slots[1] == null or m.mode == "waves":
		if money >= 5400 and randf() < .22: order = ["arktika"]
		elif money >= 3350: order = ["varan"] if side == 0 else ["grifon"]
		elif money >= 2450: order = ["bars" if side == 0 else "osa", "ritm"]
		elif money >= 1900 and m.loss[clampi(side, 0, 1)] < 2: order = [["ritm","osa","molot"][randi() % 3], "ritm"]
		elif money <= 900: order = ["armor"] if randf() < .6 else ["kobalt"]
		for id in order:
			if m.buy(self, id): break
	if money >= 1000 and randf() < .9: m.buy(self, "helmet")
	elif money >= 650 and slots[1]: m.buy(self, "armor")
	if side == 1 and money >= 500 and randf() < .6 and m.mode == "bomb": m.buy(self, "kit")
	for id in ["smoke","flash","he","fire"]:
		if money > 900 and randf() < .5: m.buy(self, id)
	best()

# ---------- восприятие ----------
func sees(o: Actor) -> bool:
	var e := eye(); var v := o.chest() - e; var dist := v.length()
	if dist > 95: return false
	if look_dir().dot(v / dist) < FOV[match_.diff] and dist > 2.5: return false
	if match_.smoked(e, o.chest()): return false
	return match_.los(e, o.head()) or match_.los(e, o.chest())

func perceive(dt: float) -> void:
	if blind > .6: target = null; seen_t = 0; return
	var bt: Actor = null; var bd := INF
	for o in match_.actors:
		if not o.alive or not enemy_of(o) or o.guard > 0: continue
		var dd := global_position.distance_to(o.global_position)
		if o == target: dd *= .7
		if dd < bd and sees(o): bd = dd; bt = o
	if bt:
		if bt != target:
			target = bt; seen_t = 0; aim_head = randf() < HEADP[match_.diff] + skill_boost; _new_err(1.0); burst = 0; pause = 0
			if now_() - last_t > 5: seen_t = 0
			else: seen_t = REACT[match_.diff] * .5
		last_pos = bt.global_position; last_t = now_(); seen_t += dt
	elif target:
		target = null; seen_t = 0; has_goal = false
	if target == null:
		for n in match_.noises:
			if n.team == team or not is_instance_valid(n.a): continue
			if n.p.distance_to(global_position) < n.r and now_() - last_t > 1.0 and randf() < .3:
				last_pos = n.p + Vector3(randf_range(-2,2), 0, randf_range(-2,2)); last_t = now_() - 1.5

func now_() -> float: return match_.now
func _new_err(k: float) -> void:
	var a := randf() * TAU; err = Vector2(cos(a), sin(a) * .7) * dv(ERR) * k * randf_range(.4, 1.0)

func on_hurt(from: Vector3, _amt: float, by) -> void:
	if by and target == null: last_pos = from; last_t = now_(); has_goal = false

# ---------- решения ----------
func set_goal(p: Vector3) -> void:
	goal = p; has_goal = true; pi_ = 0
	path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, p, true)
	if path.size() < 2: has_goal = path.size() == 1 and false

func rand_near(p: Vector3, r: float) -> Vector3:
	var q := p + Vector3(randf_range(-r, r), 0, randf_range(-r, r)); return match_.nav_near(q)

func arrived(r := 1.2) -> bool: return Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < r

func decide() -> void:
	var m := match_; use_want = false; want_crouch = false; want_walk = false
	if m.mode == "range": return
	if now_() - last_t < 4.0 and target == null and not (bomb and m.map.in_site(global_position) >= 0):
		# преследуем там, где видели или слышали
		if m.mode != "bomb" or global_position.distance_to(last_pos) < 22 and (team == 0 or m.bomb_state != "planted"):
			if not has_goal or goal.distance_to(last_pos) > 5: set_goal(rand_near(last_pos, 1.0))
			return
	if m.mode == "bomb": _decide_bomb(); return
	if m.mode == "waves":
		if team == 0:
			var b: Actor = null; var bd := INF
			for o in m.actors:
				if o.alive and enemy_of(o) and o.global_position.distance_to(global_position) < bd: bd = o.global_position.distance_to(global_position); b = o
			if b and (not has_goal or arrived(2) or goal.distance_to(b.global_position) > 14): set_goal(rand_near(b.global_position, 5))
		else:
			if not has_goal or arrived(): 
				wait_t -= .12
				if wait_t <= 0: set_goal(rand_near(m.me.global_position if m.me.alive and m.me != self else m.map.pos_of(m.map.d.mids[idx % m.map.d.mids.size()]), 6)); wait_t = randf_range(1.5, 4)
		return
	if not has_goal or arrived(1.5):
		var near := m.actors.filter(func(o): return o.alive and enemy_of(o))
		if near.size() and randf() < .55: set_goal(rand_near(near[randi() % near.size()].global_position, 6))
		else: set_goal(m.map.pos_of(m.map.d.dm[randi() % m.map.d.dm.size()]))

func _decide_bomb() -> void:
	var m := match_; var site: Dictionary = m.map.sites[m.plan.site]
	if team == 0:
		if m.bomb_state == "dropped" and (_closest_to(m.bomb_pos) or global_position.distance_to(m.bomb_pos) < 6):
			if not has_goal or goal.distance_to(m.bomb_pos) > 1.0: set_goal(m.bomb_pos)
			return
		if m.bomb_state == "planted":
			if not has_goal or goal.distance_to(m.bomb_pos) > 13: set_goal(_cover(m.bomb_pos, 5, 11))
			elif arrived(): want_crouch = idx % 2 == 0; look_around(m.bomb_pos)
			return
		if bomb and m.map.in_site(global_position) >= 0:
			if m.map.in_site(global_position + Vector3(.5,0,.5)) >= 0 and target == null: use_want = true; path = PackedVector3Array(); want_crouch = true; return
		if stage < route.size():
			var p := m.map.pos_of(route[stage])
			if not has_goal: set_goal(rand_near(p, 1.2))
			elif arrived(2.4): stage += 1; has_goal = false
			return
		if bomb:
			if not has_goal or arrived(.8): set_goal(rand_near(Vector3(site.pos.x + randf_range(-3,3), 0, site.pos.z + randf_range(-2,2)), .6))
		elif not has_goal: set_goal(_cover(site.pos, 2, 9))
		elif arrived():
			want_crouch = randf() < .3; look_around(site.pos); wait_t -= .12
			if wait_t < 0: wait_t = randf_range(2, 5); has_goal = false
	else:
		if m.bomb_state == "planted":
			if _closest_to(m.bomb_pos) or m.alive_n(0) == 0 or m.bomb_t < 14:
				if global_position.distance_to(m.bomb_pos) < 1.3:
					path = PackedVector3Array()
					if target == null or m.bomb_t < 11: use_want = true; want_crouch = true
				elif not has_goal or goal.distance_to(m.bomb_pos) > 1.0: set_goal(m.bomb_pos)
			elif not has_goal or goal.distance_to(m.bomb_pos) > 12: set_goal(_cover(m.bomb_pos, 3, 8))
			elif arrived(): look_around(m.bomb_pos)
			return
		var h: int = m.plan.def.get(self, 0)
		var spots: Array = m.map.d.mids if h == 2 else m.map.d.holds[h]
		if not has_goal:
			set_goal(m.map.pos_of(spots[(randi() if stage > 0 else idx) % spots.size()])); stage += 1; wait_t = randf_range(9, 24)
		elif arrived():
			want_crouch = fmod(match_.now + idx * 1.7, 5.0) < 3.2; wait_t -= .12   # сидит за укрытием и выглядывает
			look_around(m.map.pos_of(m.map.d.routes[h][randi() % 3][-1]) if h < 2 else m.map.pos_of(m.map.d.spawns[0][0]))
			if wait_t < 0: has_goal = false

func _closest_to(p: Vector3) -> bool:
	var d := global_position.distance_to(p)
	for o in match_.actors:
		if o != self and o is Bot and o.alive and o.team == team and o.global_position.distance_to(p) < d: return false
	return true

func _cover(p: Vector3, r0: float, r1: float) -> Vector3:
	var best := p; var bs := -INF
	for i in 8:
		var a := randf() * TAU; var q := match_.nav_near(p + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1))
		var s := randf() * 2 + (3.0 if match_.los(q + Vector3(0,1.4,0), p + Vector3(0,.6,0)) else 0.0) - maxf(0, r0 - q.distance_to(p)) * 2
		if s > bs: bs = s; best = q
	return best

func look_around(p: Vector3) -> void:
	look_t -= .12
	if look_t <= 0: look_t = randf_range(1.0, 2.6); look_yaw = match_.yaw_to(global_position, p) + randf_range(-.6, .6)

# ---------- каждый кадр ----------
func _physics_process(dt: float) -> void:
	blind = maxf(0, blind - dt); guard = maxf(0, guard - dt)
	if not alive: return
	var m := match_
	if m.puppet and m.live_ and phase_guard(): return
	if m.mode == "range" and not (m.train and m.train.kind == 2):
		wish = Vector2(sin(m.now * 1.2 + idx * 2) * .55, 0) if (m.train.kind == 1 if m.train else idx % 3 == 2) else Vector2.ZERO
		move(dt); anim(dt); return
	think_t -= dt
	if think_t <= 0 and not m.over:
		think_t += .12; perceive(.12)
		if not frozen: decide()
	use_hold = use_want and not frozen
	_steer(dt); _combat(dt)
	separate(dt); tick_weapon(dt); move(dt); anim(dt)

func _steer(dt: float) -> void:
	wish = Vector2.ZERO
	if frozen or use_hold: return
	var dir := Vector3.ZERO
	if has_goal and pi_ < path.size():
		var p := path[pi_]; var v := Vector3(p.x - global_position.x, 0, p.z - global_position.z)
		while v.length() < .45 and pi_ < path.size() - 1:
			pi_ += 1; p = path[pi_]; v = Vector3(p.x - global_position.x, 0, p.z - global_position.z)
		if v.length() < .3 and pi_ == path.size() - 1: pi_ += 1
		else: dir = v.normalized()
		stuck_t += dt
		if stuck_t > 1.0:
			if stuck_p.distance_to(global_position) < .5 and target == null:
				want_jump = true; var g := goal; set_goal(g if randf() < .6 else rand_near(global_position, 5))
			stuck_t = 0; stuck_p = global_position
	if target:
		var dd := global_position.distance_to(target.global_position); var d := wdef()
		strafe_t -= dt
		if strafe_t <= 0: strafe_t = randf_range(.35, .9); strafe = [-1.0, 1.0, 0.0][randi() % 3]
		var to := (target.global_position - global_position); to.y = 0; to = to.normalized(); var sd := Vector3(-to.z, 0, to.x)
		var close: bool = d.cls in ["shotgun","knife"] or (d.cls == "smg" and dd > 14)
		if close and dd > 3: dir = (to + sd * strafe * .5).normalized()
		elif reload_t > 0: dir = (-to * .7 + sd * (strafe if strafe != 0 else 1.0)).normalized()
		elif dd > 9 or d.cls == "sniper":
			dir = sd * strafe if pause > 0 or now_() < next_fire - .15 else Vector3.ZERO
		else: dir = sd * strafe
		if match_.diff >= 2 and dd > 22 and dir == Vector3.ZERO: want_crouch = burst > 2
	for f in match_.fires:
		var v: Vector3 = global_position - f.p
		if v.length() < f.r + 1.2: v.y = 0; dir = (dir + v.normalized() * 2).normalized()
	if dir.length() > .05:
		var l := Basis(Vector3.UP, -yaw) * dir; wish = Vector2(l.x, -l.z)

func _turn(ty: float, tp: float, sp: float, dt: float) -> void:
	yaw = lerp_angle(yaw, ty, minf(1, sp * dt)); pitch = lerpf(pitch, clampf(tp, -1.4, 1.4), minf(1, sp * dt))

func _combat(dt: float) -> void:
	var m := match_; trig = false; pause -= dt; nade_cd -= dt
	if frozen: return
	# бросок гранаты в место, где видели врага
	if nade_aim > 0:
		nade_aim -= dt
		var v := nade_to - eye(); var h := Vector2(v.x, v.z).length()
		_turn(atan2(-v.x, -v.z), clampf(.1 + h * .018 + v.y * .03, -.2, .75), 9, dt)
		if nade_aim <= .15 and cur == 4: throw_nade(clampf(h / 17.0, .5, 1.0)); nade_aim = 0; best()
		return
	if target and is_instance_valid(target) and target.alive:
		var d := wdef(); var dist := eye().distance_to(target.chest())
		if d.cls == "nade": best()
		if d.cls == "knife" and (slots[1] or slots[2]): best()
		var ap: Vector3 = target.head() if aim_head else target.chest() + Vector3(0,.12,0)
		if d.cls == "sniper": ap = target.chest()
		err_t -= dt
		if err_t <= 0: err_t = randf_range(.25, .5); _new_err(clampf(1.0 / (1.0 + seen_t * 1.6), .16, 1.0) * (1.0 + Vector2(target.velocity.x, target.velocity.z).length() * .08))
		var v := ap - eye(); var ty := atan2(-v.x, -v.z); var tp := atan2(v.y, Vector2(v.x, v.z).length())
		var rc: float = RC[m.diff]; var close := clampf(14.0 / maxf(dist, 1.0), .5, 2.2)
		tp += deg_to_rad(err.y - punch.x * rc); ty += deg_to_rad(err.x * minf(close, 1.5) - punch.y * rc)
		_turn(ty, tp, TURN[m.diff] * 1.9, dt)
		ads = d.has("scope") and draw_t <= 0 and reload_t <= 0 and now_() >= next_fire - .4
		if use_hold: return
		var off := absf(angle_difference(yaw, ty)) + absf(pitch - tp)
		var w = wst()
		if w and w.mag == 0:
			if cur == 1 and slots[2] and slots[2].mag > 0 and dist < 14: select(2)
			else: start_reload()
			return
		if seen_t > dv(REACT) and off < clampf(.5 / dist, .012, .25) + .02 and pause <= 0:
			if d.cls == "knife" and dist > 2: return
			if d.auto:
				trig = true
				if now_() >= next_fire - dt: burst += 1
				var mx := 30 if dist < 9 else (7 if dist < 20 else 4)
				if burst > mx: burst = 0; pause = randf_range(.22, .5); trig = false
			else:
				trig = not trig_was
				if trig and d.cls != "sniper": pause = randf_range(.02, .12) + dist * .006 + [.25,.12,.05,0][m.diff]
		return
	ads = false; burst = 0
	var w2 = wst()
	if w2 and w2.mag < wdef().get("mag", 1) * .55 and now_() - last_t > 1.2: start_reload()
	elif cur != 1 and slots[1] and reload_t <= 0 and cur != 4: best()
	# обзор по ходу движения
	if now_() - last_t < 2.2:
		var v := last_pos + Vector3(0,1.3,0) - eye(); _turn(atan2(-v.x, -v.z), atan2(v.y, maxf(1, Vector2(v.x, v.z).length())), TURN[m.diff] * .8, dt)
		if nade_cd <= 0 and nades.size() and v.length() > 8 and v.length() < 22 and now_() - last_t > .5:
			nade_cd = randf_range(12, 30); nade_to = last_pos; nade_aim = .8; select(4, true)
	elif Vector2(velocity.x, velocity.z).length() > 1: 
		var k := mini(pi_ + 1, path.size() - 1); var ty := atan2(-velocity.x, -velocity.z)
		if k >= 0 and k < path.size() and path[k].distance_to(global_position) > 2: ty = match_.yaw_to(global_position, path[k])
		_turn(ty + sin(now_() * 1.3 + idx) * .25, 0, TURN[m.diff] * .6, dt)
	else: _turn(look_yaw, 0, TURN[m.diff] * .35, dt)

func on_death(_by) -> void: target = null; use_hold = false

func phase_guard() -> bool: return false
