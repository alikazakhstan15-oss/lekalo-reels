class_name WeaponSim extends RefCounted
## Состояние одного экземпляра оружия. Чистая логика с фиксированным шагом, без сцены.
enum State {DEPLOY, READY, FIRE, RECOVER, RELOAD, INSPECT, HOLSTERED}
const EPS := 0.00001
const TAP_BUFFER := 0.1       ## сколько живёт тап, сделанный чуть раньше готовности
const INSPECT_TIME := 2.3
const RECOIL_SCALE := 2.0     ## пуля уходит на два отклонения ствола
const PATTERN_STEP := 0.1    ## шаг, на котором рассчитан рисунок: темп «Рифа»
const PUNCH_EXP := 8.0
const PUNCH_LIN := 18.0
const PUNCH_VEL := 4.5
const LN10 := 2.302585

static var _next_shot_id := 0

var data: WeaponData
var mag := 0
var reserve := 0
var clock := 0.0
var next_time := 0.0          ## плановое время следующего выстрела, с остатком
var ready_time := 0.0
var active := false
var reloading := false
var reload_start := 0.0
var reload_done := false
var reload_empty := false
var inspect_until := -1.0
var held := false
var press_time := 0.0
var pending := false
var pending_aim := Vector2.ZERO
var dry_clicked := false
var heat := 0.0               ## дробный номер выстрела в рисунке отдачи
var burst := 0                ## выстрелов подряд с последнего нажатия
var punch := Vector2.ZERO     ## отклонение ствола, градусы: вправо и вверх
var punch_vel := Vector2.ZERO
var prev_punch := Vector2.ZERO
var penalty := 0.0            ## неточность от стрельбы и приземления, радианы
var last_shot := -100.0
var spread_enabled := true
var infinite_reserve := false
var rng := RandomNumberGenerator.new()
var events: Array[Dictionary] = []

func _init(d: WeaponData, rng_seed := 1) -> void:
	data = d
	rng.seed = rng_seed
	refill()

func refill() -> void:
	mag = data.magazine
	reserve = data.reserve

func state() -> State:
	if not active: return State.HOLSTERED
	if clock < ready_time - EPS: return State.DEPLOY
	if reloading: return State.RELOAD
	if clock - last_shot < data.kick_in: return State.FIRE
	if clock < next_time - EPS: return State.RECOVER
	if clock < inspect_until: return State.INSPECT
	return State.READY

func can_fire() -> bool:
	return active and not reloading and clock >= ready_time - EPS

func deploy() -> void:
	active = true
	ready_time = clock + data.deploy_time
	clear_trigger()

func holster() -> void:
	active = false
	cancel_reload()
	inspect_until = -1.0
	clear_trigger()

func clear_trigger() -> void:
	held = false
	pending = false

func press(aim: Vector2) -> void:
	if held: return                # два источника огня не удваивают темп
	held = true
	burst = 0
	pending = true
	dry_clicked = false
	pending_aim = aim
	press_time = clock
	inspect_until = -1.0

func release() -> void:
	held = false

func start_reload() -> bool:
	if not active or reloading or mag >= data.magazine or (reserve <= 0 and not infinite_reserve) or clock < ready_time - EPS:
		return false
	reloading = true
	reload_done = false
	reload_empty = mag == 0
	reload_start = clock
	inspect_until = -1.0
	pending = false
	events.append({"type": "reload_start", "empty": reload_empty})
	return true

func cancel_reload() -> void:
	if reloading:
		reloading = false
		events.append({"type": "reload_cancel", "done": reload_done})

func start_inspect() -> bool:
	if state() != State.READY or held: return false
	inspect_until = clock + INSPECT_TIME
	events.append({"type": "inspect"})
	return true

## Куда уйдёт следующая пуля относительно прицела без случайного разброса, градусы.
func recoil_offset() -> Vector2: return punch * RECOIL_SCALE

## Камера уходит ровно туда же, куда ствол: пуля летит в центр экрана, прицел с него не сдвигается.
func camera_offset(f := 1.0) -> Vector2: return prev_punch.lerp(punch, f) * RECOIL_SCALE

func scoped_index(ctx: Dictionary) -> int: return 1 if ctx.scoped else 0

## Неточность в радианах без собственного разброса ствола. ctx: speed, top (м/с), walk, vy (м/с).
func inaccuracy(ctx: Dictionary) -> float:
	var m := scoped_index(ctx)
	var r := penalty + lerpf(data.inacc_stand[m], data.inacc_crouch[m], ctx.crouch)
	if ctx.airborne:          # в верхней точке прыжка точнее, чем на взлёте
		var j := 7.67
		r += data.inacc_jump * clampf((sqrt(absf(ctx.vy)) - sqrt(j * 0.25)) / (sqrt(j) - sqrt(j * 0.25)), 0.0, 2.0)
	var k := clampf((ctx.speed / maxf(ctx.top, 0.1) - 0.34) / (0.95 - 0.34), 0.0, 1.0)
	if k > 0.0: r += data.inacc_move * (k if ctx.walk else pow(k, 0.25))
	return minf(r, 1.0)

## Полный радиус разлёта, градусы. Его показывает динамический прицел.
func spread_degrees(ctx: Dictionary) -> float:
	return rad_to_deg(atan(inaccuracy(ctx) + data.spread[scoped_index(ctx)]))

func land(speed: float) -> void: penalty += data.inacc_land * speed / 0.0254

func reset_recoil() -> void:
	heat = 0.0
	penalty = 0.0
	punch = Vector2.ZERO
	punch_vel = Vector2.ZERO
	prev_punch = Vector2.ZERO

## Пока серия идёт, время растягивается под темп оружия, поэтому рисунок у всех одинаковый.
## После серии и у затворной «Линзы» отдача возвращается с обычной скоростью.
func _decay(dt: float, crouch: float) -> void:
	var paused := clock - last_shot > data.interval * 1.1
	if not paused and data.interval < 0.5: dt *= PATTERN_STEP / data.interval
	var a := punch * exp(-dt * PUNCH_EXP)
	a = a.move_toward(Vector2.ZERO, PUNCH_LIN * dt)
	a += punch_vel * dt * 0.5
	punch_vel *= exp(-dt * PUNCH_VEL)
	punch = a + punch_vel * dt * 0.5
	if punch.length_squared() < 1e-6 and punch_vel.length_squared() < 1e-4:
		punch = Vector2.ZERO
		punch_vel = Vector2.ZERO
	var k := clampf((heat - data.recovery_shots.x) / maxf(data.recovery_shots.y - data.recovery_shots.x, 1.0), 0.0, 1.0)
	var t := lerpf(lerpf(data.recovery.x, data.recovery_final.x, k), lerpf(data.recovery.y, data.recovery_final.y, k), crouch)
	penalty *= exp(-dt * LN10 / t)
	if paused: heat *= exp(-dt * LN10 * 2.0)

## Один шаг симуляции. ctx собирает Fighter.context(). Возвращает принятые выстрелы.
func step(dt: float, ctx: Dictionary) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	if reloading:
		if not reload_done and clock - reload_start >= data.reload_commit - EPS:
			reload_done = true
			var need := data.magazine - mag
			if not infinite_reserve:
				need = mini(need, reserve)
				reserve -= need
			mag += need
			events.append({"type": "reload_commit"})
		if clock - reload_start >= data.reload_time - EPS:
			reloading = false
			events.append({"type": "reload_end"})
	if pending and clock - press_time > TAP_BUFFER: pending = false
	while can_fire() and (pending or (held and data.automatic)):
		var due := maxf(next_time, maxf(press_time, ready_time))
		if due > clock + EPS: break
		if due < clock - dt: due = clock          # после перезарядки пропущенные выстрелы не догоняются
		if mag <= 0:
			if not dry_clicked:
				dry_clicked = true
				events.append({"type": "dry"})
			pending = false
			break
		shots.append(_shoot(pending_aim if pending else ctx.aim as Vector2, due, ctx))
		pending = false
	prev_punch = punch
	_decay(dt, ctx.crouch)
	clock += dt
	return shots

func _shoot(aim: Vector2, due: float, ctx: Dictionary) -> Dictionary:
	var off := recoil_offset()
	var ina := inaccuracy(ctx)
	var radius := spread_degrees(ctx)
	# два независимых круга: неточность и собственный разброс ствола; четыре числа на выстрел всегда
	var a := rng.randf() * TAU
	var ra := rng.randf() * ina
	var b := rng.randf() * TAU
	var rb := rng.randf() * data.spread[scoped_index(ctx)]
	var v := Vector2.from_angle(a) * ra + Vector2.from_angle(b) * rb
	var spread := Vector2(rad_to_deg(atan(v.x)), rad_to_deg(atan(v.y))) if spread_enabled else Vector2.ZERO
	var k := data.kick(int(heat), ctx.scoped)
	var force := k.y * lerpf(0.75, 1.0, minf(1.0, heat / 4.0))
	var impulse := Vector2(sin(deg_to_rad(k.x)), cos(deg_to_rad(k.x))) * force
	punch_vel += impulse
	penalty += data.inacc_fire
	heat += 1.0
	burst += 1
	mag -= 1
	last_shot = clock
	next_time = due + data.interval
	_next_shot_id += 1
	return {"id": _next_shot_id, "aim": aim, "recoil": off, "spread": spread, "radius": radius, "index": burst, "time": due, "speed": ctx.speed, "mag": mag}

func take_events() -> Array[Dictionary]:
	var e := events
	events = []
	return e
