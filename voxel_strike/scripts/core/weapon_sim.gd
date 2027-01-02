class_name WeaponSim extends RefCounted
## Состояние одного экземпляра оружия. Чистая логика с фиксированным шагом, без сцены.
enum State {DEPLOY, READY, FIRE, RECOVER, RELOAD, INSPECT, HOLSTERED}
const EPS := 0.00001
const TAP_BUFFER := 0.1       ## сколько живёт тап, сделанный чуть раньше готовности
const INSPECT_TIME := 2.3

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
var heat := 0.0               ## дробный номер серии
var bias := Vector2.ZERO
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

## Доля оставшейся отдачи: 1 во время серии, плавно к 0 после паузы.
func _recovery() -> float:
	var t := clock - last_shot - data.recoil_delay
	if t <= 0.0: return 1.0
	if t >= data.recoil_return: return 0.0
	return 1.0 - smoothstep(0.0, 1.0, t / data.recoil_return)

## Расчётное смещение следующего выстрела без случайного разброса, градусы.
func recoil_offset() -> Vector2:
	var k := _recovery()
	if k <= 0.0: return Vector2.ZERO
	return (data.recoil_at(heat + 1.0) + bias) * k

## Радиус случайного разброса, градусы.
func spread_radius(speed: float, airborne: bool, crouched: bool, scoped: bool) -> float:
	var h := heat * _recovery()
	var r := data.spread_burst * clampf(h / maxf(data.spread_burst_shots - 1.0, 1.0), 0.0, 1.0)
	if data.spread_hip > 0.0 and not scoped: r += data.spread_hip
	if speed > 0.1: r += data.spread_move * pow(clampf(speed / 5.2, 0.0, 1.0), 1.35)
	if airborne: r += data.spread_air
	elif crouched and speed < 0.1: r *= 0.8
	return r

## Один шаг симуляции. ctx: aim, speed, airborne, crouched, scoped. Возвращает принятые выстрелы.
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
		if mag <= 0:
			if not dry_clicked:
				dry_clicked = true
				events.append({"type": "dry"})
			pending = false
			break
		shots.append(_shoot(pending_aim if pending else ctx.aim as Vector2, due, ctx))
		pending = false
	clock += dt
	return shots

func _shoot(aim: Vector2, due: float, ctx: Dictionary) -> Dictionary:
	var k := _recovery()
	var off := recoil_offset()
	var radius := spread_radius(ctx.speed, ctx.airborne, ctx.crouched, ctx.scoped)
	if k < 1.0:                    # возобновление серии с оставшегося смещения, без скачка
		heat *= k
		bias = off - data.recoil_at(heat + 1.0)
		if k <= 0.0: bias = Vector2.ZERO
	var a := rng.randf() * TAU     # равномерно по площади диска, два числа на выстрел всегда
	var r := sqrt(rng.randf()) * radius
	var spread := Vector2(cos(a), sin(a)) * r if spread_enabled else Vector2.ZERO
	heat += 1.0
	bias *= 0.75
	mag -= 1
	last_shot = clock
	next_time = due + data.interval
	_next_shot_id += 1
	return {"id": _next_shot_id, "aim": aim, "recoil": off, "spread": spread, "radius": radius, "index": int(heat), "time": due, "speed": ctx.speed, "mag": mag}

func take_events() -> Array[Dictionary]:
	var e := events
	events = []
	return e
