class_name Player extends Actor
const VF := 60.0             # угол объектива, которым рисуются руки
const K := 0.35              # модель оружия уменьшена и придвинута к камере: не проходит сквозь стены
var cam: Camera3D
var vm: Node3D
var vm_gun: VModel
var vm_hands: VModel
var rel_on := false
var bob := 0.0
var kick := 0.0
var kick_h := 1.0
var kick_s := 0.0
var glow: OmniLight3D
var land_dip := 0.0
var shake_t := 0.0
var swing := 0.0
var spec: Actor
var spec_t := 0.0
var look_in := Vector2.ZERO
var fire_in := false
var assist_target: Actor
var aimed: Actor
var dots: MultiMeshInstance3D
var key_ads := false
var work_t := 0.0

func setup() -> void:
	cam = Camera3D.new(); cam.near = 0.015; cam.far = 260; cam.fov = Game.cfg.fov; cam.top_level = true; add_child(cam); cam.current = true
	vm = Node3D.new(); cam.add_child(vm); vm.scale = Vector3.ONE * K
	on_body(); _make_dots(); for w in ["iskra", "sokol", "knife", "he", "hands"]: VModel.warm(w)
	if not Game.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func on_body() -> void:
	for g in body.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _make_dots() -> void:
	dots = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var s := SphereMesh.new(); s.radius = .035; s.height = .07; s.radial_segments = 6; s.rings = 3
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1,.8,.3); s.material = m; mm.mesh = s; mm.instance_count = 40; dots.multimesh = mm; dots.top_level = true; dots.cast_shadow = 0; dots.visible = false; add_child(dots); dots.custom_aabb = AABB(Vector3(-500,-50,-500), Vector3(1000,200,1000))

func on_select() -> void:
	if vm == null: return
	if vm_gun: vm_gun.queue_free()
	var w = wst(); vm_gun = VModel.new(); vm.add_child(vm_gun); vm_gun.build(wid(), w.skin if w else 0); vm_gun.play("draw", 0, clampf(wdef().get("draw", .55), .45, .9)); rel_on = false; look_t = 0; cyc = 0
	for g in body.holder.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	Sfx.ui("draw", -10)

func scoped() -> bool: return ads and alive and wdef().has("scope") and draw_t <= 0
func on_fire() -> void:
	look_t = 0; var c: String = wdef().cls
	if c == "knife": swing = 1.0; cut_b = not cut_b; vm_gun.play("slash" if cut_b or not vm_gun.has("stab") else "stab", .05, .5)
	else:
		kick_h = {"sniper":2.4,"shotgun":2.0,"rifle":.75,"smg":.6,"pistol":1.15}.get(c, 1.0); kick = 1.0; kick_s = randf_range(-1, 1); sp[1] += Vector3(randf_range(-.10,.10), .05, .45) * kick_h; sp[3] += Vector3(.6, randf_range(-.5,.5), randf_range(-1.2,1.2)) * kick_h; _flash()
		vm_gun.play("fire", .03, 60.0 / wdef().rpm if c in ["sniper", "shotgun"] else 0.0)
	if wdef().cls == "sniper": ads = false
func on_land(v: float) -> void: land_dip = clampf(-v * .008, 0, .09); sp[1].y += v * .05; sp[3].x += v * .12
func _flash() -> void:
	if glow == null: glow = OmniLight3D.new(); glow.light_color = Color(1,.62,.25); glow.omni_range = 1.1; glow.shadow_enabled = false; vm.add_child(glow)
	glow.position = vm_gun.muzzle + Vector3(0, .10, .16); glow.light_energy = 3.2
func shake(v: float) -> void: shake_t = maxf(shake_t, v * Game.cfg.shake)
func muzzle_pos() -> Vector3: return vm_gun.global_transform * vm_gun.muzzle if vm_gun else eye()
func on_hurt(from: Vector3, amt: float, _by) -> void:
	Sfx.ui("hurt", -4); shake(minf(amt / 60.0, .7)); match_.hud.hurt_from(from, amt)
func on_death(by) -> void:
	vm.visible = false; dots.visible = false; spec = by; spec_t = 0; body_mode(true)
	if Game.touch: Input.vibrate_handheld(120)
func on_spawn() -> void: vm.visible = true; spec = null; body_mode(false); Engine.time_scale = 1.0
func body_mode(show: bool) -> void:
	for g in body.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = 1 if show else 3

func toggle_ads() -> void:
	if not alive or reload_t > 0 or draw_t > 0 or not wdef().has("scope"): return
	ads = not ads

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look_in += e.relative * .09
	if match_.hud.blocked() or Game.touch: return
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; return
		match e.button_index:
			MOUSE_BUTTON_RIGHT: toggle_ads()
			MOUSE_BUTTON_WHEEL_UP: cycle(-1)
			MOUSE_BUTTON_WHEEL_DOWN: cycle(1)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1: select(1)
			KEY_2: select(2)
			KEY_3: select(3)
			KEY_4: select(4)
			KEY_Q: select(prev)
			KEY_R: start_reload()
			KEY_F: inspect()

func cycle(k: int) -> void:
	for i in 4:
		var s := wrapi(cur - 1 + k * (i + 1), 0, 4) + 1
		if (s == 4 and nades.size()) or (s != 4 and slots[s]): select(s, s != cur); return

func _process(dt: float) -> void:
	if cam == null: return
	var h := match_.hud
	if h == null: return
	# --- ввод ---
	var li := look_in; look_in = Vector2.ZERO
	if alive and not h.blocked():
		var s: float = Game.cfg.sens * (Game.cfg.ads_sens * cam.fov / Game.cfg.fov if ads else 1.0)
		if Game.touch and Game.cfg.assist and assist_target: s *= .62
		s *= 1.0 + Game.cfg.accel * clampf(li.length() / maxf(dt, .004) / 220.0 - .25, 0, 1.5)
		var gy := Vector2.ZERO
		if Game.cfg.gyro == 2 or (Game.cfg.gyro == 1 and ads):
			var q := Input.get_gyroscope(); var gk: float = Game.cfg.gyro_sens * dt * (cam.fov / Game.cfg.fov if ads else 1.0)
			gy = Vector2(q.y * (-1.0 if Game.cfg.gyro_ix else 1.0), q.x * Game.cfg.gyro_y * (-1.0 if Game.cfg.gyro_iy else 1.0)) * gk
		yaw = wrapf(yaw - deg_to_rad(li.x) * s + gy.x, -PI, PI); pitch = clampf(pitch - deg_to_rad(li.y) * s * Game.cfg.sens_y + gy.y, -1.5, 1.5)
	if alive: _camera(dt)
	else: _spectate(dt)

# ---------- живое оружие в руках ----------
## Ключи: время 0..1, сдвиг x y z, поворот (вверх, влево, крен)
const CLIP := {
	"draw_p": [[0, .02,-.26,.08, -.9,-.15,.35],[.35, .0,-.09,.02, -.32,-.05,.22],[.68, 0,.008,-.006, .05,0,-.05],[1, 0,0,0, 0,0,0]],
	"look": [[0, 0,0,0, 0,0,0],[.12, -.05,.03,-.05, .10,.62,.10],[.22, -.10,.055,-.09, .16,1.08,.16],[.50, -.105,.06,-.09, .19,1.13,.20],[.60, -.10,.06,-.09, .15,1.06,.10],[.80, -.10,.058,-.09, .17,1.10,.15],[.90, -.04,.02,-.04, .06,.45,-.06],[1, 0,0,0, 0,0,0]],
	"look_p": [[0, 0,0,0, 0,0,0],[.14, -.04,.05,-.03, .16,.75,.18],[.42, -.045,.055,-.03, .20,.90,.26],[.56, -.02,.05,-.02, .16,-.15,-.55],[.80, -.02,.05,-.02, .20,-.22,-.66],[1, 0,0,0, 0,0,0]],
	"look_k": [[0, 0,0,0, 0,0,0],[.12, -.02,.04,-.02, .55,.10,.10],[.30, -.03,.05,-.02, .70,.25,.20],[.48, -.03,.05,-.02, .70,-.55,-.10],[.66, -.03,.05,-.02, .62,.60,.35],[.84, -.02,.04,-.02, .50,.15,.10],[1, 0,0,0, 0,0,0]]}
var sp := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      # пружины: сдвиг, скорость, поворот, скорость
var cyc := 0.0
var look_t := 0.0
var cut_b := false
var thr := 0.0
var last_y := 0.0
var last_p := 0.0
func inspect() -> void:
	if draw_t <= 0 and reload_t <= 0 and look_t <= 0 and not ads: look_t = 1.0
func throw_nade(power := 1.0) -> void: thr = 1.0; vm_gun.play("throw", .05); super(power)
func port() -> Vector3: return cam.global_position + cam.global_basis * Vector3(.05, -.028, -.17)

static func clip(n: String, t: float) -> Array:
	var k: Array = CLIP[n]; var i := 1
	while i < k.size() - 1 and t > k[i][0]: i += 1
	var a: Array = k[i-1]; var b: Array = k[i]; var f := smoothstep(0, 1, clampf((t - a[0]) / (b[0] - a[0]), 0, 1))
	return [Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]), f), Vector3(a[4],a[5],a[6]).lerp(Vector3(b[4],b[5],b[6]), f)]

func _camera(dt: float) -> void:
	dt = minf(dt, .05); var v := Vector2(velocity.x, velocity.z).length(); var fl := is_on_floor()
	bob += dt * v * 1.62; kick *= exp(-dt * 15.0); land_dip = move_toward(land_dip, 0, dt * .35); shake_t = move_toward(shake_t, 0, dt * 2); thr = move_toward(thr, 0, dt * 3.4); work_t += dt
	var g := v / SPEED if fl else 0.0; var lv := Basis(Vector3.UP, -yaw) * velocity / SPEED
	cam.global_position = eye() + Vector3(0, absf(sin(bob)) * .022 * g - land_dip, 0)
	var pv: float = Game.cfg.recoil_view; var sh := Vector2(randf_range(-1,1), randf_range(-1,1)) * shake_t * .035
	cam.global_rotation = Vector3(pitch + deg_to_rad(punch.x * pv) + sh.x, yaw + deg_to_rad(punch.y * pv) + sh.y, -lv.x * .008)
	var f: float = Game.cfg.fov
	if ads: f = wdef().get("zoom", f * .74)
	cam.fov = lerpf(cam.fov, f, minf(1, dt * 16)); vm.visible = not scoped()
	if vm_gun == null: return
	# руки рисуются более длинным объективом, чем мир: крупнее и без искажений
	var z := tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(VF / 2)); vm.scale = Vector3(z, z, 1) * K
	var d := wdef()
	# пружины: инерция поворота камеры, шаги, прыжок, приземление, отдача
	var dy := wrapf(yaw - last_y, -PI, PI) / dt; var dp := (pitch - last_p) / dt; last_y = yaw; last_p = pitch
	var tp := Vector3(clampf(dy * .005, -.022, .022) - lv.x * .008, clampf(-dp * .004, -.018, .018) - clampf(velocity.y * .005, -.025, .025) * (0.0 if fl else 1.0) - land_dip * .45 - crouch * .008, absf(lv.z) * .012)
	var tr := Vector3(clampf(-dp * .016, -.07, .07), clampf(-dy * .018, -.09, .09), clampf(dy * .016, -.1, .1) - lv.x * .055)
	for i in [0, 2]: sp[i+1] += (((tp if i == 0 else tr) - sp[i]) * 190.0 - sp[i+1] * 18.0) * dt; sp[i] += sp[i+1] * dt
	if glow: glow.light_energy = maxf(0, glow.light_energy - dt * 60)
	var has_walk := vm_gun.has("walk"); var bk := g * (.45 if has_walk else 1.0)
	var p: Vector3 = sp[0] + Vector3(sin(work_t * 1.3) * .001, sin(work_t * 1.9) * .0016, 0) + Vector3(sin(bob) * .009, -absf(cos(bob)) * .008, 0) * bk
	var r: Vector3 = sp[2] + Vector3(cos(bob * 2) * .006, sin(bob) * .008, sin(bob) * .016) * bk
	p += Vector3(kick_s * .004, .016, .046) * kick * kick_h; r += Vector3(.075, kick_s * .018, kick_s * .05) * kick * kick_h      # рывок назад и вверх, возврат за 0,13 с
	# клипы модели
	if reload_t > 0:
		look_t = 0
		if not rel_on: rel_on = true; var e: bool = wst() and wst().mag == 0 and vm_gun.has("reload_empty"); vm_gun.play("reload_empty" if e else "reload", .1, d.rel)
	elif rel_on:
		rel_on = false
		if vm_gun.now.begins_with("reload") and vm_gun.ap.is_playing() and vm_gun.ap.current_animation_length - vm_gun.ap.current_animation_position > .15: vm_gun.now = ""
	if d.cls == "nade" and draw_t <= 0 and thr <= 0:
		if trig and vm_gun.now != "pin": vm_gun.play("pin", .08)
		elif not trig and vm_gun.now == "pin": vm_gun.hold = false; vm_gun.now = ""
	vm_gun.base(g)
	# добавка всей рукой: для стволов без своего «достал» и для осмотра
	var cl := []
	if draw_t > 0 and not vm_gun.has("draw"): cl.append(clip("draw_p", 1.0 - clampf(draw_t / maxf(d.get("draw", .45), .1), 0, 1))); look_t = 0
	if look_t > 0:
		look_t = maxf(0, look_t - dt / 3.6)
		if trig or ads: look_t = 0
		cl.append(clip("look_k" if d.cls == "knife" else ("look_p" if d.cls == "pistol" else "look"), 1.0 - look_t))
	if swing > 0: swing = maxf(0, swing - dt * 2.0)
	for q2 in cl: p += q2[0]; r += q2[1]
	var pv0 := Vector3(.10, -.16, -.30); vm_gun.transform = Transform3D(Basis.from_euler(r), pv0 + p) * Transform3D(Basis(), -pv0)
	_plant()

## Набор кода: заряд перед собой, правая рука держит, левая нажимает
var vm_bomb: Node3D
func _plant() -> void:
	var on := use_t > 0; vm_gun.visible = not on
	if on and vm_hands == null:
		vm_hands = VModel.new(); vm.add_child(vm_hands); vm_hands.build("knife", 0); vm_hands.ap.play("idle")
		for q in vm_hands.find_children("*", "MeshInstance3D", true, false): if q.name.to_lower().contains("knife"): q.visible = false
		vm_bomb = load("res://assets/w2/bomb.glb").instantiate(); vm.add_child(vm_bomb); Weapons.no_shadow(vm_bomb); var ac := []; Weapons._bounds(vm_bomb, Transform3D(), ac); vm_bomb.scale = Vector3.ONE * .26 / ac[0].get_longest_axis_size()
	if vm_hands == null: return
	vm_hands.visible = on; vm_bomb.visible = on
	if on:
		var tap := maxf(0, sin(work_t * 15.0)) * maxf(0, sin(work_t * 4.1) + .6)
		vm_hands.transform = Transform3D(Basis.from_euler(Vector3(.05 - tap * .06, sin(work_t * 3.1) * .03, 0)), Vector3(sin(work_t * 3.1) * .012, .055 - tap * .012, -.05)); vm_bomb.position = Vector3(.0, -.20 - tap * .003, -.52); vm_bomb.rotation = Vector3(.75, sin(work_t * 1.7) * .02, 0)

func _spectate(dt: float) -> void:
	spec_t += dt; cam.fov = lerpf(cam.fov, Game.cfg.fov, dt * 6)
	if spec_t < 2.2 and spec != self or match_.mode in ["tdm","ffa","race","range"]:
		var p := global_position + Vector3(0, 2.4, 0) + Basis(Vector3.UP, yaw) * Vector3(0,0,2.0)
		cam.global_position = cam.global_position.lerp(p, dt * 3)
		var t: Vector3 = spec.chest() if is_instance_valid(spec) and spec and spec != self else global_position + Vector3(0,.5,0)
		if cam.global_position.distance_to(t) > .5: cam.global_basis = cam.global_basis.slerp(Basis.looking_at(t - cam.global_position), dt * 5).orthonormalized()
		return
	if spec == null or spec == self or not spec.alive or spec.team != team:
		spec = null
		for a in match_.actors:
			if a.alive and a.team == team: spec = a; break
	if spec:
		var back := spec.look_dir(); back.y = 0; var o := spec.eye() + Vector3(0,.35,0); var to := o - back.normalized() * 2.6 + Vector3(0,.35,0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, to, 1)); if not hit.is_empty(): to = o.lerp(hit.position, .85)
		cam.global_position = cam.global_position.lerp(to, minf(1, dt * 9)); cam.global_basis = cam.global_basis.slerp(Basis.looking_at(spec.look_dir()), minf(1, dt * 7)).orthonormalized()

func next_spec() -> void:
	var l := match_.actors.filter(func(a): return a.alive and a.team == team)
	if l.size(): spec = l[(l.find(spec) + 1) % l.size()]; spec_t = 9

func _physics_process(dt: float) -> void:
	blind = maxf(0, blind - dt); guard = maxf(0, guard - dt)
	if not alive: return
	var h := match_.hud
	if h == null: return
	var b := h.blocked()
	wish = Vector2.ZERO; trig = false; use_hold = false
	if not b:
		if Game.touch:
			wish = h.stick; want_walk = wish.length() < .5 and wish.length() > .05
			if want_walk: wish *= 2.0
		else:
			wish = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
			want_walk = Input.is_physical_key_pressed(KEY_SHIFT); want_crouch = Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C); want_jump = Input.is_physical_key_pressed(KEY_SPACE)
			use_hold = Input.is_physical_key_pressed(KEY_E); fire_in = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if Game.touch: use_hold = h.held("use"); want_jump = h.take_jump(); fire_in = h.firing()
		trig = fire_in
	_assist(dt)
	if Game.touch and Game.cfg.autofire and aimed and not b and cur != 4 and wdef().cls != "sniper": trig = trig or (match_.now - floorf(match_.now * 3) / 3.0 < .25 or wdef().auto)
	if use_hold and (match_.can_plant(self) or match_.can_defuse(self)): wish = Vector2.ZERO; trig = false
	separate(dt); tick_weapon(dt); move(dt); anim(dt)
	_trajectory()

func _assist(dt: float) -> void:
	assist_target = null; aimed = null
	var o := eye(); var f := look_dir(); var bd := .09
	for a in match_.actors:
		if not a.alive or not enemy_of(a): continue
		var v := a.chest() - o; var l := v.length()
		if l > 60: continue
		var ang := f.angle_to(v)
		if ang < maxf(bd, .5 / l) and match_.los(o, a.chest()) and not match_.smoked(o, a.chest()): bd = ang; assist_target = a
	if assist_target:
		var r := match_.hit_actor(assist_target, o, look_dir(punch))
		if r[0] < 100: aimed = assist_target
		# мягкое доведение: только когда игрок сам двигается или стреляет
		if Game.touch and Game.cfg.assist and (wish.length() > .1 or fire_in):
			var v := assist_target.chest() - o; var ty := atan2(-v.x, -v.z)
			yaw = lerp_angle(yaw, ty, dt * 1.5); pitch = lerpf(pitch, atan2(v.y, Vector2(v.x, v.z).length()), dt * .9)

func _trajectory() -> void:
	dots.visible = cur == 4 and trig and draw_t <= 0
	if not dots.visible: return
	var p := eye() + look_dir() * .4; var v := nade_vel(); var sp := get_world_3d().direct_space_state
	for i in 40:
		for k in 2: var r := Match.nade_step(sp, p, v, .02); p = r[0]; v = r[1]
		dots.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (1.0 - i * .012)), p))
