class_name Player extends Actor
const K := 0.35              # модель оружия уменьшена и придвинута к камере: не проходит сквозь стены
var cam: Camera3D
var vm: Node3D
var vm_gun: Node3D
var bob := 0.0
var kick := 0.0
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
var arms_n: Node3D
var asks: Skeleton3D
var ab := {}
var fing := []
var work_t := 0.0

func setup() -> void:
	cam = Camera3D.new(); cam.near = 0.015; cam.far = 260; cam.fov = Game.cfg.fov; cam.top_level = true; add_child(cam); cam.current = true
	vm = Node3D.new(); cam.add_child(vm); vm.scale = Vector3.ONE * K
	on_body(); _make_arms(); _make_dots()
	if not Game.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func on_body() -> void:
	for g in body.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if arms_n: _make_arms()

func _make_arms() -> void:
	if arms_n: arms_n.queue_free()
	arms_n = Body.load_char(body.ch_name); vm.add_child(arms_n); arms_n.rotation.y = PI; arms_n.position = Vector3(0, -1.70, .02)
	asks = arms_n.find_children("*", "Skeleton3D", true, false)[0]; ab = Rig.bones(asks)
	for q in arms_n.find_children("*", "MeshInstance3D", true, false):
		if q.name != body.ch_name: q.visible = false; continue
		var mt: Material = q.mesh.surface_get_material(0); q.mesh = load("res://assets/hum/arms_%s.res" % body.ch_name); q.set_surface_override_material(0, mt); q.cast_shadow = 0; q.custom_aabb = AABB(Vector3(-3,-3,-3), Vector3(6,6,6))
	var an: Animation = load("res://assets/hum/anims.res").get_animation("idle"); fing.clear()      # пальцы в хвате
	for t in an.get_track_count():
		var bn := String(an.track_get_path(t).get_concatenated_subnames())
		if bn.contains("Hand") and an.track_get_type(t) == Animation.TYPE_ROTATION_3D: asks.set_bone_pose_rotation(asks.find_bone(bn), an.rotation_track_interpolate(t, 0))

func _make_dots() -> void:
	dots = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var s := SphereMesh.new(); s.radius = .035; s.height = .07; s.radial_segments = 6; s.rings = 3
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1,.8,.3); s.material = m; mm.mesh = s; mm.instance_count = 40; dots.multimesh = mm; dots.top_level = true; dots.cast_shadow = 0; dots.visible = false; add_child(dots); dots.custom_aabb = AABB(Vector3(-500,-50,-500), Vector3(1000,200,1000))

func on_select() -> void:
	if vm == null: return
	if vm_gun: vm_gun.queue_free()
	var w = wst(); vm_gun = Weapons.make_model(wid(), w.skin if w else 0); Weapons.no_shadow(vm_gun); vm.add_child(vm_gun)
	for g in body.holder.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	Sfx.ui("draw", -10)

func scoped() -> bool: return ads and alive and wdef().has("scope") and draw_t <= 0
func on_fire() -> void:
	look_t = 0
	if wdef().cls == "knife": swing = 1.0; cut_b = not cut_b
	else:
		kick = 1.0; var h := {"sniper":2.0,"shotgun":1.9,"rifle":1.0,"smg":.7,"pistol":1.0}.get(wdef().cls, 1.0) as float; sp[1] += Vector3(randf_range(-.15,.15), .12, 1.15) * h; sp[3] += Vector3(3.4 if wdef().slot == 2 else 1.5, randf_range(-1.1,1.1), randf_range(-2.4,2.4)) * h
		if wdef().cls in ["sniper"] or wid() == "molot": cyc = 1.0
	if wdef().cls == "sniper": ads = false
func on_land(v: float) -> void: land_dip = clampf(-v * .008, 0, .09); sp[1].y += v * .05; sp[3].x += v * .12
func shake(v: float) -> void: shake_t = maxf(shake_t, v * Game.cfg.shake)
func muzzle_pos() -> Vector3: return vm_gun.global_transform * (vm_gun.get_meta("muzzle") as Vector3) if vm_gun else eye()
func on_hurt(from: Vector3, amt: float, _by) -> void:
	Sfx.ui("hurt", -4); shake(minf(amt / 60.0, .7)); match_.hud.hurt_from(from, amt)
func on_death(by) -> void:
	vm.visible = false; dots.visible = false; spec = by; spec_t = 0; body_mode(true)
	if Game.touch: Input.vibrate_handheld(120)
func on_spawn() -> void: vm.visible = true; spec = null; body_mode(false); Engine.time_scale = 1.0
func body_mode(show: bool) -> void:
	for g in body.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = 1 if show else 3

func toggle_ads() -> void:
	if not alive or reload_t > 0 or draw_t > 0 or cur in [3, 4] or wdef().cls == "shotgun": return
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
	"draw_r": [[0, .06,-.36,.14, .95,.5,.6],[.28, -.07,-.02,.03, .34,.3,.55],[.36, -.07,-.02,.03, .32,.3,.5],[.5, -.06,-.03,.075, .36,.34,.56],[.58, -.05,-.02,-.015, .22,.24,.4],[.8, .004,-.012,.004, -.05,-.02,-.06],[1, 0,0,0, 0,0,0]],
	"draw_p": [[0, .03,-.3,.1, 1.1,-.2,-.5],[.3, -.04,.01,.03, .42,.2,.4],[.45, -.04,.01,.05, .45,.2,.42],[.56, -.03,.005,-.01, .25,.14,.25],[.8, 0,-.008,0, -.06,0,-.04],[1, 0,0,0, 0,0,0]],
	"draw_k": [[0, .1,-.3,.1, .9,-.6,.9],[.45, -.06,.03,-.03, -.2,.5,-.7],[.7, .01,-.01,0, .06,-.1,.2],[1, 0,0,0, 0,0,0]],
	"rel_r": [[0, 0,0,0, 0,0,0],[.09, -.03,.012,.02, .26,.14,.36],[.15, -.03,.016,.02, .27,.14,.4],[.21, -.03,-.012,.02, .13,.1,.52],[.34, -.035,.0,.015, .24,.16,.5],[.55, -.035,.004,.015, .28,.16,.52],[.68, -.03,.0,.015, .26,.14,.44],[.72, -.028,.032,.012, .33,.14,.38],[.78, -.04,.0,.02, .16,.12,-.1],[.83, -.04,-.004,.02, .15,.12,-.3],[.885, -.04,-.01,.06, .21,.12,-.36],[.915, -.035,-.006,-.012, .1,.08,-.22],[1, 0,0,0, 0,0,0]],
	"rel_p": [[0, 0,0,0, 0,0,0],[.1, -.03,.03,.03, .4,.12,.45],[.16, -.03,.02,.03, .3,.1,.6],[.45, -.04,.02,.03, .42,.16,.5],[.68, -.035,.015,.03, .4,.14,.45],[.72, -.03,.05,.025, .5,.14,.4],[.82, -.03,.01,.03, .25,.16,.2],[.88, -.03,.01,.06, .3,.16,.22],[.92, -.025,.005,-.01, .12,.1,.1],[1, 0,0,0, 0,0,0]],
	"rel_s": [[0, 0,0,0, 0,0,0],[.12, -.05,.03,.03, .22,.3,.75],[.85, -.05,.03,.03, .22,.3,.75],[1, 0,0,0, 0,0,0]],
	"look": [[0, 0,0,0, 0,0,0],[.14, -.07,.05,.0, .2,.42,.8],[.34, -.075,.06,.0, .24,.52,1.05],[.42, -.075,.06,.0, .24,.5,1.0],[.56, -.05,.07,.0, .42,-.12,-.75],[.8, -.05,.075,.0, .48,-.18,-.95],[1, 0,0,0, 0,0,0]],
	"cut_a": [[0, 0,0,0, 0,0,0],[.16, .10,.05,.06, .1,-.7,-.4],[.4, -.30,.04,-.20, -.1,1.1,-1.1],[.55, -.34,.0,-.12, -.2,1.3,-1.2],[1, 0,0,0, 0,0,0]],
	"cut_b": [[0, 0,0,0, 0,0,0],[.18, -.02,.12,.12, .7,.2,.3],[.4, -.13,.02,-.30, -.35,.5,-.2],[.55, -.13,-.05,-.22, -.5,.45,-.1],[1, 0,0,0, 0,0,0]],
	"bolt": [[0, 0,0,0, 0,0,0],[.2, -.02,-.01,.02, .08,.05,.32],[.42, -.02,-.01,.05, .13,.05,.36],[.62, -.02,-.008,.0, .06,.04,.3],[.8, 0,-.004,0, -.02,0,-.03],[1, 0,0,0, 0,0,0]],
	"pump": [[0, 0,0,0, 0,0,0],[.3, 0,.004,.035, .12,.04,.12],[.55, 0,-.01,-.03, -.05,.02,.06],[1, 0,0,0, 0,0,0]]}
## Левая рука при доставании: из-за кадра к затвору, назад, на цевьё
var sp := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      # пружины: сдвиг, скорость, поворот, скорость
var cyc := 0.0
var look_t := 0.0
var cut_b := false
var thr := 0.0
var last_y := 0.0
var last_p := 0.0
func inspect() -> void:
	if draw_t <= 0 and reload_t <= 0 and look_t <= 0 and not ads: look_t = 1.0
func throw_nade(power := 1.0) -> void: thr = 1.0; super(power)
func port() -> Vector3: return cam.global_position + cam.global_basis * Vector3(.05, -.028, -.17)

static func clip(n: String, t: float) -> Array:
	var k: Array = CLIP[n]; var i := 1
	while i < k.size() - 1 and t > k[i][0]: i += 1
	var a: Array = k[i-1]; var b: Array = k[i]; var f := smoothstep(0, 1, clampf((t - a[0]) / (b[0] - a[0]), 0, 1))
	return [Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]), f), Vector3(a[4],a[5],a[6]).lerp(Vector3(b[4],b[5],b[6]), f)]

func _camera(dt: float) -> void:
	dt = minf(dt, .05); var v := Vector2(velocity.x, velocity.z).length(); var fl := is_on_floor()
	bob += dt * v * 1.62; kick = move_toward(kick, 0, dt * 8); land_dip = move_toward(land_dip, 0, dt * .35); shake_t = move_toward(shake_t, 0, dt * 2); thr = move_toward(thr, 0, dt * 3.4); work_t += dt
	var g := v / SPEED if fl else 0.0; var lv := Basis(Vector3.UP, -yaw) * velocity / SPEED
	cam.global_position = eye() + Vector3(0, absf(sin(bob)) * .022 * g - land_dip, 0)
	var pv: float = Game.cfg.recoil_view; var sh := Vector2(randf_range(-1,1), randf_range(-1,1)) * shake_t * .035
	cam.global_rotation = Vector3(pitch + deg_to_rad(punch.x * pv) + sh.x, yaw + deg_to_rad(punch.y * pv) + sh.y, -lv.x * .008)
	var f: float = Game.cfg.fov
	if ads: f = wdef().get("zoom", f * .74)
	cam.fov = lerpf(cam.fov, f, minf(1, dt * 16)); vm.visible = not scoped()
	if vm_gun == null: return
	# оружие рисуется более длинным объективом, чем мир: крупнее и без искажений
	var z := tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(29)); vm.scale = Vector3(z, z, 1) * K
	var d := wdef(); var long: bool = d.slot == 1; var kn: bool = d.cls == "knife"
	# пружины: инерция поворота камеры, шаги, прыжок, приземление, отдача
	var dy := wrapf(yaw - last_y, -PI, PI) / dt; var dp := (pitch - last_p) / dt; last_y = yaw; last_p = pitch
	var tp := Vector3(clampf(dy * .006, -.03, .03) - lv.x * .010, clampf(-dp * .005, -.025, .025) - clampf(velocity.y * .006, -.03, .03) * (0.0 if fl else 1.0) - land_dip * .5, absf(lv.z) * .008)
	var tr := Vector3(clampf(-dp * .02, -.09, .09), clampf(-dy * .022, -.11, .11), clampf(dy * .02, -.12, .12) - lv.x * .07)
	for i in [0, 2]: sp[i+1] += (((tp if i == 0 else tr) - sp[i]) * 210.0 - sp[i+1] * 19.0) * dt; sp[i] += sp[i+1] * dt
	var q := .28 if ads else 1.0; var base := Vector3(.185, -.178, -.35) if long else Vector3(.135, -.150, -.37)
	if d.cls == "nade": base = Vector3(.17, -.15, -.36)
	if kn: base = Vector3(.17, -.155, -.34)
	if ads: base = Vector3(0, -.012 - (vm_gun.get_meta("top") if vm_gun.has_meta("top") else .06), -.36)
	var br := Vector3(sin(work_t * 1.3) * .0012, sin(work_t * 1.9) * .0022, 0)
	var p: Vector3 = base + sp[0] * q + br * q + Vector3(sin(bob) * .010, -absf(cos(bob)) * .009, sin(bob * 2) * .003) * g * q
	var r: Vector3 = sp[2] * q + Vector3(cos(bob * 2) * .008, sin(bob) * .010, sin(bob) * .018) * g * q + Vector3(.015, .02, 0) * (0.0 if ads else 1.0) + (Vector3(-.15, .75, -.55) if kn else Vector3.ZERO)
	var cl := []
	if draw_t > 0: cl.append(clip("draw_r" if long else ("draw_k" if kn or d.cls == "nade" else "draw_p"), 1.0 - clampf(draw_t / maxf(d.get("draw", .45), .1), 0, 1))); look_t = 0
	if reload_t > 0: cl.append(clip(("rel_s" if not Weapons.CUT.has(wid()) else "rel_r") if long else "rel_p", 1.0 - reload_t / d.rel)); look_t = 0
	if look_t > 0:
		look_t = maxf(0, look_t - dt / 3.6); if trig or ads: look_t = 0
		cl.append(clip("look", 1.0 - look_t))
	if swing > 0: swing = maxf(0, swing - dt * 2.0); cl.append(clip("cut_b" if cut_b else "cut_a", 1.0 - swing))
	if cyc > 0: cyc = maxf(0, cyc - dt / (1.05 if d.cls == "sniper" else .7)); cl.append(clip("bolt" if d.cls == "sniper" else "pump", 1.0 - cyc))
	for q2 in cl: p += q2[0]; r += q2[1]
	if cur == 4 and trig: p += Vector3(.02, .06, .10); r += Vector3(.4, .1, .2)
	if thr > 0: p += Vector3(-.12, .10, -.25) * sin(thr * PI)
	vm_gun.transform = Transform3D(Basis.from_euler(r), p)
	_hands(d, long)

static func _path(k: Array, t: float) -> Vector3:
	for i in range(1, k.size()):
		if t <= k[i][0]: return (k[i-1][1] as Vector3).lerp(k[i][1], smoothstep(0, 1, (t - k[i-1][0]) / (k[i][0] - k[i-1][0])))
	return k[-1][1]

## Руки от первого лица: те же кости и та же модель, что у бойца
func _hands(d: Dictionary, long: bool) -> void:
	var inv := arms_n.transform.affine_inverse(); var g := vm_gun.transform; var A := inv.basis; arms_n.visible = true
	if use_t > 0:      # набор кода на заряде
		vm_gun.visible = false; var j := Vector3(sin(work_t * 13) * .018, absf(sin(work_t * 17)) * .025, cos(work_t * 11) * .015); var q := Vector3(0, -.105, -.44)
		Rig.arm(asks, ab, "Right", inv * (q + Vector3(.07, 0, 0) + j), A * Vector3(-.25,-.35,-.9), A * Vector3(-.3,-1,0), A * Vector3(.8,-.6,.3), true); Rig.arm(asks, ab, "Left", inv * (q + Vector3(-.08, 0, 0) - j), A * Vector3(.25,-.35,-.9), A * Vector3(.3,-1,0), A * Vector3(-.8,-.6,.3), true); return
	vm_gun.visible = true; var gb := g.basis; var rh := g.origin + gb * Vector3(.022, -.005, .085); var c := 1.0 - cyc
	if cyc > 0 and d.cls == "sniper": rh = g * _path([[0, Vector3(.022,-.005,.085)], [.2, Vector3(.05,.06,.02)], [.42, Vector3(.05,.06,.11)], [.62, Vector3(.05,.06,.02)], [.85, Vector3(.022,-.005,.085)], [1, Vector3(.022,-.005,.085)]], c)
	Rig.arm(asks, ab, "Right", inv * rh, A * gb * Vector3(0, -.22, -1), A * gb * Vector3(-1, -.1, -.15), A * Vector3(.7, -1, .2), true)
	if vm_gun.has_meta("fore"):
		var fo: Vector3 = vm_gun.get_meta("fore"); var mg: Vector3 = vm_gun.get_meta("mag") if vm_gun.has_meta("mag") else Vector3(0, -.12, -.02); var bolt := Vector3(-.035, .07, -.02); var mo := [Vector3.ZERO, true]; var belt := Vector3(-.10, -.34, .10)
		if reload_t > 0:
			var q = 1.0 - reload_t / d.rel; var f0 := fo
			if long and not Weapons.CUT.has(wid()):      # патроны по одному
				var pt := mg + Vector3(0, -.05, 0); if q < .12 or q > .88: fo = f0
				else: var u := fmod((q - .12) / .76 * 4.0, 1.0); fo = _path([[0, belt], [.45, pt], [.6, pt + Vector3(0, .03, -.04)], [1, belt]], u)
			else: fo = Rig.rel_path(q, f0, mg); mo = Rig.mag_at(q, f0, mg)
		elif draw_t > 0: fo = _path([[0, belt], [.28, bolt], [.36, bolt], [.5, bolt + Vector3(0, 0, .085)], [.58, bolt + Vector3(.01, .03, .02)], [.8, fo], [1, fo]], 1.0 - clampf(draw_t / maxf(d.get("draw", .45), .1), 0, 1))
		elif cyc > 0 and d.cls == "shotgun": fo.z += sin(clampf(c / .55, 0, 1) * PI) * .09
		elif look_t > 0: fo = fo.lerp(belt, sin(clampf((1.0 - look_t) * 1.15, 0, 1) * PI) * .9)
		Weapons.move_mag(vm_gun, mo[0], mo[1])
		var f := (gb * (Vector3(.55, .12, -.8) if long else Vector3(.45, -.15, -.85))).normalized()
		Rig.arm(asks, ab, "Left", inv * (g * fo - f * .085 + gb * (Vector3(-.01, -.035, 0) if long else Vector3(-.035, -.02, 0))), A * f, A * gb * (Vector3(.15, 1, 0) if long else Vector3(1, .1, .3)), A * Vector3(-.5, -1, .1), true)
	else:
		var lp = Vector3(-.19, -.235, -.32) + sp[0] + Vector3(0, sin(work_t * 1.7) * .004, 0)
		if cur == 4: lp = g.origin + Vector3(-.05, -.02, .03) if trig else lp       # выдернуть чеку
		Rig.arm(asks, ab, "Left", inv * lp, A * Vector3(.45, .35, -.85), A * Vector3(.6, -.5, 0), A * Vector3(-.6, -1, .1), true)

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
