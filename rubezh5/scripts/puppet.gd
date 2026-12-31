class_name Puppet extends Actor
## Боец, которым управляет другой телефон или запись повтора.
var tp := Vector3.ZERO
var ty := 0.0
var tpi := 0.0
var tc := 0.0
var tv := Vector3.ZERO
var shown := "knife"
var fresh := 0.0
var budget := {}
func setup() -> void: tp = global_position
func put(p: Vector3, y: float, pi_: float, c: float, v: Vector3) -> void: tp = p; ty = y; tpi = pi_; tc = c; tv = v
func set_wid(id: String) -> void:
	if id == shown and body.gun_id == id: return
	shown = id; body.set_gun(id, 0)
func wid() -> String: return shown
func owns(id: String) -> bool: return Weapons.D.has(id) and Weapons.D[id].cls != "nade" and ((slots[1] and slots[1].id == id) or (slots[2] and slots[2].id == id) or id == "knife")
## Защита от накрутки темпа стрельбы: «ведро» лучей
func rate_ok(id: String, _first: bool) -> bool:
	var d: Dictionary = Weapons.D[id]; var per: float = d.rpm / 60.0 * d.pel; var b: Array = budget.get(id, [match_.now, d.pel * 2.0])
	b[1] = minf(b[1] + (match_.now - b[0]) * per * 1.15, d.pel * 3.0); b[0] = match_.now; budget[id] = b
	if b[1] < 1: return false
	b[1] -= 1; return true
func select(s: int, force := false) -> void:
	if match_.live_ and Net.on: cur = s if s == 4 or slots[s] else cur; return
	super(s, force)
func best() -> void: pass
func on_spawn() -> void: tp = global_position; ty = yaw; tpi = 0; tc = 0; tv = Vector3.ZERO; fresh = 1.0; budget.clear(); set_wid(slots[1].id if slots[1] else (slots[2].id if slots[2] else "knife"))
func _physics_process(dt: float) -> void:
	guard = maxf(0, guard - dt); fresh = maxf(0, fresh - dt); blind = 0
	if not alive: return
	var k := minf(1, dt * 16); global_position = tp if global_position.distance_to(tp) > 4 else global_position.lerp(tp + tv * .03, k)
	yaw = lerp_angle(yaw, ty, minf(1, dt * 20)); pitch = lerpf(pitch, tpi, minf(1, dt * 20)); crouch = lerpf(crouch, tc, k); velocity = tv
	var v := Vector2(tv.x, tv.z).length()
	if v > 3.3 and absf(tv.y) < 2:
		step_acc += v * dt
		if step_acc > 2.15: step_acc = 0; Sfx.at("step%d" % (randi() % 4), global_position, -3, randf_range(.92, 1.08)); match_.noise(self, 16.0)
	anim(dt)
func is_on_floor_() -> bool: return absf(tv.y) < 1.5
