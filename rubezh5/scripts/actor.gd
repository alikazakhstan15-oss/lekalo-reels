class_name Actor extends CharacterBody3D
## Общий боец: игрок и боты. Здоровье, движение, оружие, отдача.
const SPEED := 5.7
const JUMP := 6.95
const GRAV := 18.0

var match_: Match
var nick := ""
var team := 0
var side := 0            # 0 рейдеры, 1 щит (внешний вид/магазин)
var idx := 0
var hp := 100.0
var armor := 0.0
var helmet := false
var kit := false
var bomb := false
var alive := true
var money := 800
var kills := 0
var deaths := 0
var assists := 0
var score := 0
var hurt_by := {}
var guard := 0.0         # защита после возрождения
var yaw := 0.0
var pitch := 0.0
var punch := Vector2.ZERO        # отдача: x — вверх, y — вбок (градусы)
var heat := 0.0
var shots := 0
var crouch := 0.0
var want_crouch := false
var want_walk := false
var want_jump := false
var ads := false
var wish := Vector2.ZERO         # x вправо, y вперёд
var blind := 0.0
var flinch := 0.0
var slots := {1: null, 2: null, 3: null}     # {id, mag, res, skin}
var nades: Array = []
var nade_i := 0
var cur := 3
var prev := 2
var next_fire := 0.0
var reload_t := 0.0
var draw_t := 0.0
var trig := false
var trig_was := false
var step_acc := 0.0
var was_floor := true
var fall_v := 0.0
var body: Body
var shape: CapsuleShape3D
var cs: CollisionShape3D
var is_human := false
var peer := 0            # сетевой игрок (1 — хост)
var i_ := 0              # номер в списке бойцов
var race_i := 0
var frozen := false
var use_hold := false
var use_t := 0.0

func base_setup() -> void:
	collision_layer = 2; collision_mask = 1
	shape = CapsuleShape3D.new(); shape.radius = 0.36; shape.height = 1.78
	cs = CollisionShape3D.new(); cs.shape = shape; cs.position.y = 0.89; add_child(cs)
	floor_snap_length = 0.35; floor_max_angle = deg_to_rad(50)
	body = Body.new(); add_child(body); body.setup(side, idx)

func eye_h() -> float: return lerpf(1.62, 1.12, crouch)
func eye() -> Vector3: return global_position + Vector3(0, eye_h(), 0)
func head() -> Vector3:
	return global_position + Vector3(0, lerpf(1.64, 1.2, crouch), 0) - Vector3(sin(yaw), 0, cos(yaw)) * 0.06
func chest() -> Vector3: return global_position + Vector3(0, lerpf(1.22, 0.85, crouch), 0)
func look_dir(p := Vector2.ZERO) -> Vector3:
	return Basis.from_euler(Vector3(pitch + deg_to_rad(p.x), yaw + deg_to_rad(p.y), 0)) * Vector3(0, 0, -1)
func enemy_of(o: Actor) -> bool: return o.team != team

# ---------- оружие ----------
func wid() -> String:
	if cur == 4: return nades[nade_i] if nade_i < nades.size() else "knife"
	return slots[cur].id if slots[cur] else "knife"
func my_knife() -> Dictionary: var k: String = Game.cfg.knife if self is Player else ("knife" if is_human else Weapons.KNIVES[idx % 5]); return {"id": k, "mag": 1, "res": 0, "skin": Game.skins.get(k, 0) if self is Player else 0}
func wdef() -> Dictionary: return Weapons.D[wid()]
func wst(): return slots[cur] if cur != 4 else null

func give(id: String, sw := true) -> void:
	var d: Dictionary = Weapons.D[id]
	if d.slot == 4:
		if nades.size() < 4 and nades.count(id) < (2 if id == "flash" else 1): nades.append(id)
		return
	slots[d.slot] = {"id": id, "mag": d.mag, "res": d.res, "skin": Game.skins.get(id, 0) if is_human else 0}
	if sw: select(d.slot, true)

func select(s: int, force := false) -> void:
	if not alive: return
	if s == 4 and nades.is_empty(): return
	if s != 4 and slots[s] == null: return
	if s == cur and not force and s != 4: inspect(); return
	if s == 4 and cur == 4 and not force: nade_i = (nade_i + 1) % nades.size()
	if cur != s: prev = cur
	cur = s; reload_t = 0; ads = false; shots = 0
	nade_i = clampi(nade_i, 0, maxi(0, nades.size() - 1))
	draw_t = wdef().get("draw", 0.45)
	body.set_gun(wid(), slots[cur].skin if cur != 4 and slots[cur] else 0)
	on_select()

func best() -> void: select(1 if slots[1] else (2 if slots[2] else 3), true)
func on_select() -> void: pass
func on_body() -> void: pass
func inspect() -> void: pass
func setup() -> void: pass
func on_fire() -> void: pass

func start_reload() -> void:
	var w = wst()
	if w == null or reload_t > 0 or draw_t > 0: return
	var d := wdef()
	if d.rel <= 0 or w.mag >= d.mag or w.res <= 0: return
	reload_t = d.rel; ads = false
	if is_human: Sfx.ui("reload_out", -6)
	else: Sfx.at("reload_out", eye(), -8)

func _finish_reload() -> void:
	var w = wst(); var d := wdef(); var n := mini(d.mag - w.mag, w.res)
	w.mag += n
	if not match_.free_ammo(self): w.res -= n
	if is_human: Sfx.ui("reload_in", -5)

func spread() -> float:
	var d := wdef()
	if not d.has("spr"): return 0.0
	var sp: Array = d.spr
	var v := Vector2(velocity.x, velocity.z).length() / SPEED
	var s: float = sp[0]
	if ads and d.has("scope"): s = d.scope
	elif ads: s *= 0.7
	s += sp[1] * clampf((v - 0.25) / 0.65, 0, 1)
	if not is_on_floor(): s += sp[2]
	s *= lerpf(1.0, 0.72, crouch)
	return s + heat * sp[3]

func tick_weapon(dt: float) -> void:
	var now := match_.now
	draw_t = maxf(0, draw_t - dt); flinch = maxf(0, flinch - dt * 3)
	if reload_t > 0:
		reload_t -= dt
		if reload_t <= 0: reload_t = 0; _finish_reload()
	if now > next_fire + 0.06:
		heat = move_toward(heat, 0, dt * 14); punch = punch.lerp(Vector2.ZERO, minf(1, dt * 6.5)); 
		if heat <= 0.05: shots = 0
	var d := wdef()
	if trig and alive and not frozen and draw_t <= 0 and now >= next_fire:
		if d.cls == "nade":
			pass
		elif d.auto or not trig_was: _fire(d)
	if cur == 4 and trig_was and not trig and draw_t <= 0 and alive and not frozen: throw_nade()
	trig_was = trig

func _fire(d: Dictionary) -> void:
	var w = wst()
	if d.cls == "knife":
		next_fire = match_.now + 60.0 / d.rpm; match_.strike(self); body.rig.swing = 1.0; on_fire(); return
	if reload_t > 0: return
	if w.mag <= 0:
		next_fire = match_.now + 0.25
		if is_human: Sfx.ui("empty", -6)
		start_reload(); return
	w.mag -= 1
	next_fire = maxf(next_fire, match_.now - 0.02) + 60.0 / d.rpm
	guard = 0
	var sp := spread(); var o := eye(); var base := look_dir(punch)
	var mz := muzzle_pos()
	for k in d.pel:
		var a := randf() * TAU; var r := deg_to_rad(sp) * sqrt(randf())
		var ref := Vector3.UP if absf(base.y) < 0.95 else Vector3.RIGHT
		var rt := base.cross(ref).normalized(); var up := rt.cross(base)
		match_.fire_ray(self, o, (base + (rt * cos(a) + up * sin(a)) * tan(r)).normalized(), d, wid(), mz)
	# рисунок отдачи: вверх до предела, затем волной вбок
	var p: Array = d.pat; shots += 1
	var cm := lerpf(1.0, 0.75, crouch) * (0.85 if ads else 1.0)
	punch.x += p[0] * cm * (1.0 if punch.x < p[1] * 0.8 else 0.12)
	punch.x = minf(punch.x, p[1])
	if shots > 4: punch.y += (sin((shots - 4) * 0.55) * p[2] * 0.42 + randf_range(-0.12, 0.12) * p[2]) * cm
	else: punch.y += randf_range(-0.1, 0.1) * p[2]
	heat = minf(heat + 1.0, 9.0)
	body.rig.kick = 1.0
	match_.shot_fx(self, d, mz)
	on_fire()

func muzzle_pos() -> Vector3: return body.muzzle()

func throw_nade(power := 1.0) -> void:
	if nades.is_empty(): return
	var id: String = nades[nade_i]; nades.remove_at(nade_i)
	match_.toss(self, id, eye() + look_dir() * 0.4, nade_vel(power))
	if nades.is_empty(): best()
	else: nade_i = 0; select(4, true)

func nade_vel(power := 1.0) -> Vector3:
	return (look_dir() + Vector3(0, 0.16, 0)).normalized() * 15.5 * power + velocity * 0.6

# ---------- движение ----------
func move(dt: float) -> void:
	crouch = move_toward(crouch, 1.0 if want_crouch else 0.0, dt * 6)
	if not want_crouch and crouch > 0 and crouch < 1 and shape.height < 1.7:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.85, 0), 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty(): crouch = 1.0
	shape.height = lerpf(1.78, 1.25, crouch); cs.position.y = shape.height / 2
	var sp: float = SPEED * wdef().get("speed", 1.0)
	if want_walk: sp *= 0.52
	sp *= lerpf(1.0, 0.42, crouch)
	if ads: sp *= 0.6
	if flinch > 0: sp *= 0.75
	if frozen: sp = 0
	var w := wish.limit_length(1.0)
	var dir := Basis(Vector3.UP, yaw) * Vector3(w.x, 0, -w.y)
	var hv := Vector3(velocity.x, 0, velocity.z)
	var fl := is_on_floor()
	if fl:
		hv = hv.move_toward(dir * sp, dt * (42.0 if dir.length() > 0.05 else 34.0))
	else: hv = hv.move_toward(dir * maxf(sp, hv.length()), dt * 7.0) if dir.length() > 0.05 else hv
	velocity.x = hv.x; velocity.z = hv.z
	if fl:
		if not was_floor and fall_v < -4:
			Sfx.at("land", global_position, -10 if is_human else -6); on_land(fall_v)
			if fall_v < -11.5: match_.damage(null, self, (-fall_v - 11.5) * 9.0, "fall", false, 1.0, global_position)
		if want_jump and not frozen and crouch < 0.5: velocity.y = JUMP
	else: velocity.y -= GRAV * dt
	want_jump = false
	fall_v = velocity.y; was_floor = fl
	move_and_slide()
	if global_position.y < -8: global_position.y = 1.5
	var v := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and v > 0.6:
		step_acc += v * dt
		if step_acc > 2.15:
			step_acc = 0
			if v > 3.3:
				Sfx.at("step%d" % (randi() % 4), global_position, -14 if is_human else -3, randf_range(0.92, 1.08)); match_.noise(self, 16.0)

func on_land(_v: float) -> void: pass

func anim(dt: float) -> void:
	body.rotation.y = yaw
	var lv := Basis(Vector3.UP, -yaw) * Vector3(velocity.x, 0, velocity.z) / SPEED
	if not self is Puppet:
		body.rel = 1.0 - reload_t / wdef().rel if reload_t > 0 and wdef().rel > 0 else 0.0; body.in_air = not is_on_floor() and velocity.length() > 1.5
	else: body.in_air = absf(velocity.y) > 1.6
	body.work = use_t > 0
	body.update(Vector2(lv.x, -lv.z), pitch, crouch, dt)

func separate(dt: float) -> void:
	for o in match_.actors:
		if o == self or not o.alive: continue
		var v: Vector3 = global_position - o.global_position
		if absf(v.y) > 1.5: continue
		v.y = 0; var l := v.length()
		if l < 0.78 and l > 0.001: velocity += v / l * (0.78 - l) * 60 * dt * 3

# ---------- жизнь ----------
func spawn(p: Vector3, y: float) -> void:
	global_position = p + Vector3(0, 0.05, 0); yaw = y; pitch = 0; velocity = Vector3.ZERO
	if not alive: body.revive()
	alive = true; hp = 100; blind = 0; punch = Vector2.ZERO; heat = 0; shots = 0; reload_t = 0; hurt_by.clear()
	trig = false; trig_was = false; ads = false; want_crouch = false; want_walk = false; wish = Vector2.ZERO; crouch = 0
	cs.disabled = false; visible = true
	if slots[3] == null: slots[3] = my_knife()
	for s in [1, 2]:
		if slots[s]: slots[s].mag = Weapons.D[slots[s].id].mag; slots[s].res = Weapons.D[slots[s].id].res
	on_spawn(); best()
func on_spawn() -> void: pass

func strip() -> void:
	slots = {1: null, 2: null, 3: my_knife()}; nades.clear(); armor = 0; helmet = false; kit = false

func on_hurt(_from: Vector3, _amt: float, _by) -> void: pass
var hit_from := Vector3.ZERO
var hit_hs := false
func die(by) -> void:
	alive = false; hp = 0; deaths += 1; trig = false; ads = false; var vel0 := velocity; velocity = Vector3.ZERO
	cs.set_deferred("disabled", true); var from: Vector3 = hit_from if hit_from != Vector3.ZERO else (by.global_position if by and by != self else global_position)
	var pv := global_position - from; pv.y = 0; body.die(vel0, pv.normalized() * (3.4 if hit_hs else 2.6) if pv.length() > .05 else Vector3.ZERO, hit_hs); hit_from = Vector3.ZERO; on_death(by)
func on_death(_by) -> void: pass
