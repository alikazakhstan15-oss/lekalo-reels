class_name Fighter extends CharacterBody3D
## Игровой персонаж: движение, зоны попадания, снаряжение. Управляется командами игрока или бота.
signal fired(shot: Dictionary, hit: Dictionary)
signal weapon_event(ev: Dictionary)
signal weapon_changed
signal damaged(info: Dictionary)
signal died(info: Dictionary)
signal stepped(loud: bool)
signal landed(speed: float)

const U := 0.0254                  ## один юнит в метрах
const RUN := 250.0 * U
const WALK_K := 0.52
const CROUCH_K := 0.34
const ACCEL := 5.5
const FRICTION := 5.2
const STOP_SPEED := 80.0 * U       ## ниже этой скорости трение постоянное
const AIR_ACCEL := 12.0
const AIR_WISH := 30.0 * U
const GRAVITY := 800.0 * U
const JUMP := 301.99 * U
const STEP_UP := 0.55
const H_STAND := 1.8
const H_CROUCH := 1.25
const EYE_STAND := 1.62
const EYE_CROUCH := 1.08
const NO_ARMOR := 1.3
const SCOPE_TIME := 0.05
const ZONES := {"legs": [0.0, 0.78, Vector3(0.5, 0, 0.38)], "torso": [0.78, 1.43, Vector3(0.62, 0, 0.4)], "head": [1.43, 1.86, Vector3(0.42, 0, 0.42)]}
const ZONES_CROUCH := {"legs": [0.0, 0.42], "torso": [0.42, 0.95], "head": [0.95, 1.36]}

var team := 0
var display_name := ""
var is_bot := false
var health := 100
var armor := 100                   ## числа урона в таблице — по бойцу в броне; без неё больше
var alive := true
var invulnerable := false
var frozen := false                ## подготовка: можно смотреть, но не ходить и не стрелять
# команды
var cmd_move := Vector2.ZERO       ## x вправо, y вперёд, длина до 1
var cmd_yaw := 0.0
var cmd_pitch := 0.0
var cmd_walk := false
var cmd_crouch := false
var cmd_jump := false
var cmd_scope := false
var cmd_zoom2 := false             ## вторая ступень оптики
var auto_rezoom := true
var cmd_events: Array[Dictionary] = []   ## упорядоченные press/release/reload/switch/inspect
# состояние
var crouch_t := 0.0
var scope_t := 0.0
var step_smooth := 0.0             ## остаток подъёма на ступень для камеры
var prev_pos := Vector3.ZERO
var weapons: Array[WeaponSim] = [null, null]   ## 0 — основной, 1 — пистолет
var slot := 1
var last_attacker: Fighter
var hit_rids: Array[RID] = []
var ally_rids: Array[RID] = []     ## зоны союзников: урон по своим отключён, пули проходят
var _hull := CylinderShape3D.new()
var _shape := CollisionShape3D.new()
var _hitroot := Node3D.new()
var _zones: Dictionary = {}
var _step_dist := 0.0
var _air := false
var _fall_speed := 0.0
var _seed := 1

func _init() -> void:
	collision_layer = 2
	collision_mask = Ballistics.MASK_WORLD
	floor_snap_length = 0.55
	floor_max_angle = deg_to_rad(50)
	_hull.radius = 0.3
	_hull.height = H_STAND
	_shape.shape = _hull
	_shape.position.y = H_STAND * 0.5
	add_child(_shape)
	add_child(_hitroot)
	for z: String in ZONES:
		var a := Area3D.new()
		a.collision_layer = Ballistics.MASK_HIT
		a.collision_mask = 0
		a.monitoring = false
		a.set_meta("zone", z)
		a.set_meta("fighter", self)
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		a.add_child(s)
		_hitroot.add_child(a)
		_zones[z] = a
		hit_rids.append(a.get_rid())
	hit_rids.append(get_rid())
	_apply_height()

## Полигон: урон проходит только в голову.
var head_only := false

func setup(rng_seed: int) -> void:
	_seed = rng_seed
	give("shtrih")

func give(id: String) -> WeaponSim:
	var d := WeaponData.get_by_id(id)
	_seed += 7919
	var w := WeaponSim.new(d, _seed)
	var i := 1 if d.is_pistol() else 0
	weapons[i] = w
	slot = i
	for o in weapons:
		if o and o != w and o.active: o.holster()
	w.deploy()
	weapon_changed.emit()
	return w

func weapon() -> WeaponSim:
	return weapons[slot]

func select(i: int) -> void:
	if i == slot or weapons[i] == null: return
	weapon().holster()
	_flush(weapon())
	slot = i
	weapon().deploy()
	scope_t = 0.0
	weapon_changed.emit()

## Руки после броска снова берут ствол.
func redraw() -> void:
	weapon().holster()
	_flush(weapon())
	weapon().deploy()
	scope_t = 0.0
	weapon_changed.emit()

func spawn(pos: Vector3, yaw: float) -> void:
	global_position = pos
	prev_pos = pos
	velocity = Vector3.ZERO
	cmd_yaw = yaw
	cmd_pitch = 0.0
	health = 100
	armor = 100
	alive = true
	last_attacker = null
	crouch_t = 0.0
	scope_t = 0.0
	step_smooth = 0.0
	_air = false
	clear_input()
	cmd_zoom2 = false
	for w in weapons: if w: w.reset_recoil()
	_set_solid(true)
	_apply_height()
	reset_physics_interpolation()

func clear_input() -> void:
	cmd_move = Vector2.ZERO
	cmd_jump = false
	cmd_crouch = false
	cmd_walk = false
	cmd_scope = false
	cmd_events.clear()
	for w in weapons:
		if w:
			w.clear_trigger()

func eye_height() -> float:
	return lerpf(EYE_STAND, EYE_CROUCH, crouch_t)

func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height()

func aim() -> Vector2:
	return Vector2(cmd_yaw, cmd_pitch)

func h_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

func is_airborne() -> bool:
	return _air

func context() -> Dictionary:
	return {"aim": aim(), "speed": h_speed(), "airborne": _air, "crouch": crouch_t, "scoped": scope_t >= 1.0, "walk": cmd_walk, "vy": velocity.y, "top": top_speed()}

## Предельная скорость бега с текущим оружием, м/с.
func top_speed() -> float:
	var w := weapon()
	return (w.data.max_speed[1 if scope_t > 0.5 else 0] if w else 250.0) * U

func current_spread() -> float:
	return weapon().spread_degrees(context())

func _physics_process(dt: float) -> void:
	prev_pos = global_position
	if not alive: return
	_run_events()
	_move(dt)
	_update_scope(dt)
	_hitroot.rotation.y = cmd_yaw
	for w in weapons:
		if w == null: continue
		var shots := w.step(dt, context())
		_flush(w)
		for s in shots: _resolve(s)

func _run_events() -> void:
	var w := weapon()
	for e in cmd_events:
		match e.type:
			"press": if not frozen: w.press(e.aim)
			"release": w.release()
			"reload": w.start_reload()
			"inspect": w.start_inspect()
			"switch":
				select(e.slot)
				w = weapon()
	cmd_events.clear()

func _flush(w: WeaponSim) -> void:
	for e in w.take_events(): weapon_event.emit(e)

func _update_scope(dt: float) -> void:
	var w := weapon()
	var want := cmd_scope and w.data.scope_fov > 0.0 and w.can_fire()
	if w.data.unzoom_after_shot and w.clock < w.next_time - 0.05:      # передёргивание затвора
		want = false
		if not auto_rezoom: cmd_scope = false
	scope_t = move_toward(scope_t, 1.0 if want else 0.0, dt / SCOPE_TIME)

func _move(dt: float) -> void:
	var want_crouch := cmd_crouch
	if crouch_t > 0.0 and not want_crouch and test_move(global_transform, Vector3.UP * (H_STAND - _hull.height)):
		want_crouch = true
	var ct := move_toward(crouch_t, 1.0 if want_crouch else 0.0, dt / 0.12)
	if ct != crouch_t:
		crouch_t = ct
		_apply_height()
	var mv := Vector2.ZERO if frozen else cmd_move.limit_length(1.0)
	var top := top_speed() * (CROUCH_K if crouch_t > 0.5 else (WALK_K if cmd_walk else 1.0))
	var dir := Vector3(mv.x, 0, -mv.y).rotated(Vector3.UP, cmd_yaw)
	var hv := Vector3(velocity.x, 0, velocity.z)
	var wish := dir.length() * top
	if wish > 0.01: dir = dir.normalized()
	if _air:
		var add := minf(wish, AIR_WISH) - hv.dot(dir)
		if wish > 0.01 and add > 0.0: hv += dir * minf(add, AIR_ACCEL * wish * dt)
	else:       # сначала трение, затем разгон: стрейф в обратную сторону останавливает быстрее
		var v := hv.length()
		if v > 0.0: hv *= maxf(0.0, v - maxf(v, STOP_SPEED) * FRICTION * dt) / v
		var add := wish - hv.dot(dir)
		if wish > 0.01 and add > 0.0: hv += dir * minf(add, ACCEL * top * dt)
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		if velocity.y < 0.0: velocity.y = 0.0
		if cmd_jump and not frozen: velocity.y = JUMP
	velocity.y -= GRAVITY * dt
	cmd_jump = false
	if velocity.y <= 0.0 and is_on_floor() and hv.length() > 0.05: _step_up(hv * dt)
	_fall_speed = -velocity.y
	move_and_slide()
	var was_air := _air
	_air = not is_on_floor()
	if was_air and not _air:
		if _fall_speed > 3.0: landed.emit(_fall_speed)
		if weapon(): weapon().land(_fall_speed)
	step_smooth = move_toward(step_smooth, 0.0, dt * maxf(3.5, absf(step_smooth) * 12.0))
	if not _air:
		_step_dist += Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
		if _step_dist > 2.1:
			_step_dist = 0.0
			stepped.emit(h_speed() > top_speed() * 0.6)

func _step_up(motion: Vector3) -> void:
	var probe := motion.normalized() * maxf(motion.length(), 0.08)
	var t := global_transform
	if not test_move(t, probe): return
	if test_move(t, Vector3.UP * STEP_UP): return
	t.origin += Vector3.UP * STEP_UP
	if test_move(t, probe): return
	t.origin += probe
	var col := KinematicCollision3D.new()
	if not test_move(t, Vector3.DOWN * STEP_UP, col) or col.get_normal().y < 0.7: return
	var rise := STEP_UP + col.get_travel().y
	if rise < 0.04: return
	global_position.y += rise + 0.01
	step_smooth = clampf(step_smooth - rise, -0.6, 0.6)

func _apply_height() -> void:
	_hull.height = lerpf(H_STAND, H_CROUCH, crouch_t)
	_shape.position.y = _hull.height * 0.5
	for z: String in _zones:
		var lo := lerpf(ZONES[z][0], ZONES_CROUCH[z][0], crouch_t)
		var hi := lerpf(ZONES[z][1], ZONES_CROUCH[z][1], crouch_t)
		var s: CollisionShape3D = _zones[z].get_child(0)
		var size: Vector3 = ZONES[z][2]
		size.y = hi - lo
		(s.shape as BoxShape3D).size = size
		(_zones[z] as Area3D).position.y = (lo + hi) * 0.5

func _set_solid(on: bool) -> void:
	for z: String in _zones: (_zones[z] as Area3D).collision_layer = Ballistics.MASK_HIT if on else 0
	_shape.set_deferred("disabled", not on)

func _resolve(shot: Dictionary) -> void:
	var dir := Ballistics.direction(shot.aim, shot.recoil + shot.spread)
	var from := eye()
	var b := Basis(Vector3.UP, shot.aim.x) * Basis(Vector3.RIGHT, shot.aim.y)
	var ex := hit_rids + ally_rids
	var hit := Ballistics.trace(get_world_3d().direct_space_state, from, dir, from + b * Vector3(0, -0.12, -0.28), ex)
	hit["dir"] = dir
	if hit.kind == "fighter":
		var v: Fighter = hit.collider.get_meta("fighter")
		var zone: String = hit.collider.get_meta("zone")
		var d := weapon().data
		var mult := d.head_mult if zone == "head" else (d.leg_mult if zone == "legs" else 1.0)
		hit["victim"] = v
		hit["zone"] = zone
		var fall := pow(d.range_mod, from.distance_to(hit.pos) / (500.0 * U))
		hit["damage"] = v.take_damage(maxi(1, int(d.damage * mult * fall)), self, d.id, zone)
		hit["killed"] = not v.alive
	fired.emit(shot, hit)

func take_damage(amount: int, from: Fighter, weapon_id: String, zone: String) -> int:
	if not alive or frozen: return 0
	if head_only and zone != "head": amount = 0
	last_attacker = from
	if zone != "legs":
		if armor <= 0: amount = int(amount * NO_ARMOR)
		elif not invulnerable: armor = maxi(0, armor - maxi(1, amount / 2))
	var info := {"amount": amount, "from": from, "weapon": weapon_id, "zone": zone, "victim": self}
	info["real"] = mini(amount, health) if not invulnerable else 0      # сколько здоровья снято на деле
	if not invulnerable: health = maxi(0, health - amount)
	damaged.emit(info)
	if health <= 0: eliminate(info)
	return amount

func eliminate(info: Dictionary) -> void:
	if not alive: return
	alive = false
	health = 0
	clear_input()
	if weapon(): weapon().cancel_reload()
	_set_solid(false)
	died.emit(info)
