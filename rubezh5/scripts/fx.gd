class_name Fx extends Node3D
var soft: GradientTexture2D
var tr_mat: StandardMaterial3D
var tracers := []
var holes := []
var hole_i := 0
var bloods := []
var bl_i := 0
var puffs := []
var puff_i := 0
var flash: OmniLight3D
var flash_t := 0.0
var mflash := []
var mf_i := 0
var shells := []
var sh_i := 0

static func bb(tex: Texture2D, col: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.albedo_texture = tex; m.albedo_color = col; m.disable_receive_shadows = true
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

func _ready() -> void:
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1,1,1,1), Color(1,1,1,.55), Color(1,1,1,0)]); g.offsets = PackedFloat32Array([0, .45, 1])
	soft = GradientTexture2D.new(); soft.gradient = g; soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(.5,.5); soft.fill_to = Vector2(.5,0); soft.width = 64; soft.height = 64
	tr_mat = StandardMaterial3D.new(); tr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tr_mat.albedo_color = Color(1,.86,.5,.8); tr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tr_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var bm := BoxMesh.new(); bm.size = Vector3(.018,.018,1); bm.material = tr_mat
	for i in 24:
		var m := MeshInstance3D.new(); m.mesh = bm; m.visible = false; m.cast_shadow = 0; add_child(m); tracers.append({"n":m,"t":0.0})
	var hm := QuadMesh.new(); hm.size = Vector2(.11,.11); var hmt := StandardMaterial3D.new(); hmt.albedo_texture = soft; hmt.albedo_color = Color(.05,.04,.03,.95); hmt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hm.material = hmt
	for i in 60:
		var m := MeshInstance3D.new(); m.mesh = hm; m.visible = false; m.cast_shadow = 0; add_child(m); holes.append(m)
	# кляксы: одна текстура, случайный поворот
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8); var rr := RandomNumberGenerator.new(); rr.seed = 4; var drops := [[32.0,32.0,13.0]]
	for i in 26: var a := rr.randf() * TAU; var q := rr.randf_range(6, 27); drops.append([32 + cos(a) * q, 32 + sin(a) * q, rr.randf_range(1.2, 5.5) * (1.2 - q / 32)])
	for y in 64:
		for x in 64:
			var v := 0.0
			for q in drops: v += clampf(q[2] - Vector2(x - q[0], y - q[1]).length() + .5, 0, 1)
			im.set_pixel(x, y, Color(1, 1, 1, minf(v, 1)))
	var bmt := StandardMaterial3D.new(); bmt.albedo_texture = ImageTexture.create_from_image(im); bmt.albedo_color = Color(.33,.015,.012,.92); bmt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bmt.roughness = .3; bmt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bq := QuadMesh.new(); bq.material = bmt
	for i in 36: var m := MeshInstance3D.new(); m.mesh = bq; m.visible = false; m.cast_shadow = 0; add_child(m); bloods.append(m)
	for i in 14:
		var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.amount = 9; p.lifetime = .5; p.explosiveness = 1.0; p.spread = 45; p.initial_velocity_min = 1.0; p.initial_velocity_max = 3.6; p.gravity = Vector3(0,-7,0); p.scale_amount_min = .4; p.scale_amount_max = 1.1
		var q := QuadMesh.new(); q.size = Vector2(.13,.13); p.mesh = q; var bm2 := bb(soft, Color.WHITE); bm2.vertex_color_use_as_albedo = true; bm2.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = bm2; p.cast_shadow = 0
		add_child(p); puffs.append(p)
	for i in 8:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.55,.55); q.material = bb(soft, Color(1,.75,.35,.95), true); m.mesh = q; m.visible = false; m.cast_shadow = 0; add_child(m); mflash.append({"n":m,"t":0.0})
	var cm := CylinderMesh.new(); cm.top_radius = .0045; cm.bottom_radius = .0055; cm.height = .034; cm.radial_segments = 8; cm.rings = 1; var brass := StandardMaterial3D.new(); brass.albedo_color = Color(.85,.58,.2); brass.metallic = .7; brass.roughness = .3; brass.emission_enabled = true; brass.emission = Color(.25,.15,.03); cm.material = brass
	for i in 26: var m := MeshInstance3D.new(); m.mesh = cm; m.visible = false; m.cast_shadow = 0; add_child(m); shells.append({"n":m,"v":Vector3.ZERO,"w":Vector3.ZERO,"t":0.0,"y":0.0,"b":0})
	flash = OmniLight3D.new(); flash.light_color = Color(1,.75,.4); flash.omni_range = 7; flash.light_energy = 0; flash.shadow_enabled = false; add_child(flash)

func _process(dt: float) -> void:
	for t in tracers:
		if t.t > 0:
			t.t -= dt
			if t.t <= 0: t.n.visible = false
	for t in mflash:
		if t.t > 0:
			t.t -= dt
			if t.t <= 0: t.n.visible = false
	flash.light_energy = move_toward(flash.light_energy, 0, dt * 30)

	for s in shells:
		if s.t <= 0: continue
		s.t -= dt
		if s.t <= 0: s.n.visible = false; continue
		if s.b > 2: continue
		s.v.y -= 12 * dt; s.n.global_position += s.v * dt; s.n.rotation += s.w * dt
		if s.n.global_position.y < s.y and s.v.y < 0:
			s.n.global_position.y = s.y; s.b += 1; s.v = Vector3(s.v.x * .5, -s.v.y * .38, s.v.z * .5); s.w *= .6
			if s.b == 1: Sfx.at("bounce", s.n.global_position, -26, 2.6)
			if s.b > 2: s.n.rotation = Vector3(PI / 2, s.n.rotation.y, 0)

func shell(p: Vector3, v: Vector3, big: bool) -> void:
	var s: Dictionary = shells[sh_i]; sh_i = (sh_i + 1) % shells.size(); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 4, 0), 1))
	s.n.global_position = p; s.n.scale = Vector3.ONE * (1.5 if big else 1.1); s.n.rotation = Vector3(randf() * 6, randf() * 6, 0); s.v = v; s.w = Vector3(randf_range(-25,25), randf_range(-20,20), randf_range(-25,25)); s.t = 6.0; s.b = 0; s.y = (h.position.y if h else p.y - 1.4) + .008; s.n.visible = true

func tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 3: return
	for t in tracers:
		if t.t <= 0:
			var seg := minf(l * .6, 9.0); var s := randf_range(1.0, maxf(1.0, l - seg)); var d := (b - a) / l; var c := a + d * (s + seg / 2)
			t.n.global_position = c
			t.n.look_at(c + d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT); t.n.scale = Vector3(1, 1, seg); t.n.visible = true; t.t = .045; return

func muzzle(p: Vector3, own: bool) -> void:
	flash.global_position = p + Vector3(0,.1,0); flash.light_energy = 2.2
	var m = mflash[mf_i]; mf_i = (mf_i + 1) % mflash.size()
	m.n.global_position = p; m.n.scale = Vector3.ONE * ((randf_range(.42,.6) if randf() < .3 else randf_range(.2,.3)) if own else randf_range(.7,1.2)); m.n.visible = true; m.t = .045

func impact(p: Vector3, n: Vector3, col := Color(.78,.7,.58)) -> void:
	var h: MeshInstance3D = holes[hole_i]; hole_i = (hole_i + 1) % holes.size()
	h.global_position = p + n * .008; h.look_at(p - n, Vector3.UP if absf(n.y) < .95 else Vector3.RIGHT); h.visible = true
	puff(p, n, col)

func blood(p: Vector3, n: Vector3, size: float) -> MeshInstance3D:
	var h: MeshInstance3D = bloods[bl_i]; bl_i = (bl_i + 1) % bloods.size(); h.global_position = p + n * randf_range(.01, .016)
	h.look_at(p - n, Vector3.UP if absf(n.y) < .95 else Vector3.RIGHT); h.rotate_object_local(Vector3(0,0,1), randf() * TAU); h.scale = Vector3.ONE * size; h.visible = true; return h
func pool(p: Vector3) -> void:
	var w := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0,.5,0), p - Vector3(0,3,0), 1))
	if w.is_empty(): return
	var h := blood(w.position, w.normal, .3); var t := create_tween(); t.tween_property(h, "scale", Vector3.ONE * 1.5, 2.5).set_ease(Tween.EASE_OUT)

func puff(p: Vector3, n: Vector3, col: Color) -> void:
	var q: CPUParticles3D = puffs[puff_i]; puff_i = (puff_i + 1) % puffs.size()
	q.global_position = p + n * .03; q.direction = n; q.color = col; q.restart(); q.emitting = true

func burst(p: Vector3, col: Color, size: float, n: int, life: float, sp: float, add: bool, up := 0.0) -> void:
	var q := CPUParticles3D.new(); q.one_shot = true; q.amount = n; q.lifetime = life; q.explosiveness = .95; q.direction = Vector3.UP; q.spread = 180; q.initial_velocity_min = sp * .3; q.initial_velocity_max = sp; q.gravity = Vector3(0,up,0); q.damping_min = sp; q.damping_max = sp * 1.5
	var m := QuadMesh.new(); m.size = Vector2.ONE * size; var mt := bb(soft, Color.WHITE, add); mt.vertex_color_use_as_albedo = true; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.material = mt; q.mesh = m; q.cast_shadow = 0
	var gr := Gradient.new(); gr.colors = PackedColorArray([col, Color(col, col.a * .6), Color(col, 0)]); gr.offsets = PackedFloat32Array([0,.4,1]); q.color_ramp = gr
	q.position = p; add_child(q); q.emitting = true
	get_tree().create_timer(life + .3, false).timeout.connect(q.queue_free)

func explosion(p: Vector3, k := 1.0) -> void:
	burst(p, Color(1,.62,.2,1), 1.7*k, 16, .45, 9*k, true); burst(p + Vector3(0,.3,0), Color(.2,.18,.16,.8), 2.1*k, 18, 1.7, 5*k, false, 1.2); burst(p, Color(1,.9,.6,1), .16*k, 26, .7, 17*k, true, -9)
	flash.global_position = p + Vector3(0,1,0); flash.light_energy = 9

func smoke(p: Vector3, r: float, life: float) -> void:
	var root := Node3D.new(); add_child(root); root.global_position = p
	var mt := bb(soft, Color(.74,.76,.78,0)); mt.proximity_fade_enabled = false
	var q := QuadMesh.new(); q.size = Vector2(r * 1.5, r * 1.5); q.material = mt
	for i in 20:
		var m := MeshInstance3D.new(); m.mesh = q; m.cast_shadow = 0
		var a := i * 2.4; var rr := r * .68 * sqrt((i + .5) / 20.0); m.position = Vector3(cos(a) * rr, .5 + (i % 4) * r * .27, sin(a) * rr); m.scale = Vector3.ONE * randf_range(.8, 1.1); root.add_child(m)
	root.scale = Vector3.ONE * .15
	var t := create_tween(); t.set_parallel(); t.tween_property(root, "scale", Vector3.ONE, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(mt, "albedo_color:a", .93, .5)
	t.chain().tween_interval(life - 3.0); t.chain().tween_property(mt, "albedo_color:a", 0.0, 2.0); t.chain().tween_callback(root.queue_free)

func fire(p: Vector3, r: float, life: float) -> void:
	var q := CPUParticles3D.new(); q.amount = 46; q.lifetime = .8; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = Vector3(r*.72,.05,r*.72); q.direction = Vector3.UP; q.spread = 12; q.initial_velocity_min = 1; q.initial_velocity_max = 2.4; q.gravity = Vector3.ZERO; q.scale_amount_min = .5; q.scale_amount_max = 1.3
	var m := QuadMesh.new(); m.size = Vector2.ONE * 1.05; var mt := bb(soft, Color.WHITE, true); mt.vertex_color_use_as_albedo = true; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.material = mt; q.mesh = m; q.cast_shadow = 0
	var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1,.75,.25,.9), Color(1,.32,.06,.6), Color(.3,.05,0,0)]); gr.offsets = PackedFloat32Array([0,.45,1]); q.color_ramp = gr
	var cv := Curve.new(); cv.add_point(Vector2(0,1)); cv.add_point(Vector2(1,.25)); q.scale_amount_curve = cv
	q.position = p; add_child(q)
	var l := OmniLight3D.new(); l.light_color = Color(1,.5,.15); l.light_energy = 2; l.omni_range = 7; l.position.y = 1; q.add_child(l)
	get_tree().create_timer(life, false).timeout.connect(func(): q.emitting = false; l.visible = false)
	get_tree().create_timer(life + 1, false).timeout.connect(q.queue_free)

func clear() -> void:
	for h in holes + bloods: h.visible = false
	for s in shells: s.t = 0; s.n.visible = false
	for q in get_tree().get_nodes_in_group("debris"): q.queue_free()
