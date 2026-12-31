class_name Body extends Node3D
## Модель бойца от третьего лица: скелет и анимации Mixamo, сверху Rig.
const CH := [["fighter_t"],["fighter_ct"]]
const UPPER := ["Spine","Neck","Head","Shoulder","Arm","Hand"]
const TINT := [Color(1,1,1), Color(.90,.88,.84), Color(.86,.90,.92), Color(1.06,1.02,.96), Color(.80,.80,.78)]
var ap: AnimationPlayer
var tree: AnimationTree
var sk: Skeleton3D
var rig: Rig
var holder: Node3D
var gun_id := ""
var loco := Vector2.ZERO
var dead := false
var vis: VisibleOnScreenNotifier3D
var ch_name := ""
var air := 0.0
var in_air := false
var was_air := false
var rel := 0.0
var work := false
var cr := 0.0

static func load_char(n: String) -> Node3D: return load("res://assets/hum/%s.glb" % n).instantiate()
static var mats := {}
static func char_mat(n: String, i: int) -> StandardMaterial3D:
	var k := "%s%d" % [n, i]
	if mats.has(k): return mats[k]
	var m := StandardMaterial3D.new(); var p := "res://assets/hum/" + n; m.albedo_texture = load(p + "_c.webp"); m.albedo_color = TINT[i]; m.normal_enabled = true; m.normal_texture = load(p + "_n.webp"); m.normal_scale = 1.2
	var o: Texture2D = load(p + "_orm.webp"); m.roughness = 1.0; m.roughness_texture = o; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.metallic = 1.0; m.metallic_texture = o; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.ao_enabled = true; m.ao_texture = o; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = .35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.rim_enabled = true; m.rim = .18; m.rim_tint = .7; mats[k] = m; return m

func setup(team: int, idx: int) -> void:
	var arr: Array = CH[team % 2]; ch_name = arr[idx % arr.size()]
	var m := load_char(ch_name); add_child(m); m.rotation.y = PI     # бойцы смотрят в -Z
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	ap = AnimationPlayer.new(); m.add_child(ap); ap.add_animation_library("", load("res://assets/hum/anims.res"))
	for q in m.find_children("*", "MeshInstance3D", true, false): q.lod_bias = 1.0 if not OS.has_feature("mobile") else .6; q.set_surface_override_material(0, char_mat(ch_name, idx % TINT.size()))
	_make_tree()
	rig = Rig.new(); sk.add_child(rig); rig.setup()
	holder = Node3D.new(); sk.add_child(holder); rig.gun = holder
	vis = VisibleOnScreenNotifier3D.new(); vis.aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2.2, 2)); add_child(vis)

var wounds := []
static var wmesh: SphereMesh
var atts := {}

func _att(bone: String) -> BoneAttachment3D:
	if not atts.has(bone): var a := BoneAttachment3D.new(); a.bone_name = bone; sk.add_child(a); atts[bone] = a
	return atts[bone]

## Рана на теле в точке попадания: крепится к ближайшей кости
func wound(p: Vector3, zone: String) -> void:
	if wmesh == null:
		wmesh = SphereMesh.new(); wmesh.radius = .5; wmesh.height = 1.0; wmesh.radial_segments = 8; wmesh.rings = 4
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.26,.008,.006); mt.roughness = .75; wmesh.material = mt
	var best := ""; var bd := INF; var lp := sk.global_transform.affine_inverse() * p
	for b in (["Head"] if zone == "head" else (["Spine2","Spine","LeftArm","RightArm"] if zone == "body" else ["LeftUpLeg","RightUpLeg","LeftLeg","RightLeg"])):
		b = Rig.PRE + b; var i := sk.find_bone(b)
		if i < 0: continue
		var d := (sk.get_bone_global_pose(i) * Vector3(0, .1 if zone == "head" else .16, 0)).distance_to(lp)
		if d < bd: bd = d; best = b
	if best == "": return
	var g := Node3D.new(); _att(best).add_child(g); var bg := sk.get_bone_global_pose(sk.find_bone(best)); var rr: float = .118 if zone == "head" else (.15 if best.contains("Spine") else .075)
	var ax := lp - bg.origin; var along := bg.basis.y * clampf(ax.dot(bg.basis.y), 0.0, .3); var rad := ax - along; if rad.length() > .001: lp = bg.origin + along + rad.normalized() * minf(rad.length(), rr)      # на поверхность тела
	g.position = bg.affine_inverse() * lp; var s := randf_range(.034, .055)
	var out := lp - bg.origin; out.y = 0; g.basis = sk.get_bone_global_pose(sk.find_bone(best)).basis.inverse() * Basis.looking_at(out.normalized() if out.length() > .01 else Vector3.BACK)
	for i in 6:
		var m := MeshInstance3D.new(); m.mesh = wmesh; m.cast_shadow = 0; g.add_child(m); var k := s * (1.0 if i == 0 else randf_range(.18, .5))
		m.scale = Vector3(k, k * (1.0 if i < 3 else 2.4), .03); m.position = Vector3.ZERO if i == 0 else Vector3(randf_range(-.05,.05), randf_range(-.03,.05) if i < 3 else -randf_range(.03,.13), 0)
	wounds.append(g)
	if wounds.size() > 9: wounds.pop_front().queue_free()

func _space(pts: Array) -> AnimationNodeBlendSpace2D:
	var bs := AnimationNodeBlendSpace2D.new(); bs.min_space = Vector2(-1.2, -1.2); bs.max_space = Vector2(1.2, 1.2); bs.sync = true
	for p in pts:
		var an := AnimationNodeAnimation.new(); an.animation = p[0]
		if p.size() > 2: an.play_mode = AnimationNodeAnimation.PLAY_MODE_BACKWARD
		bs.add_blend_point(an, p[1])
	bs.auto_triangles = true; return bs

## Короткое движение поверх основного: приземление, попадание
func _shot(bt: AnimationNodeBlendTree, n: String, clip: String, only: Array, fi: float, fo: float) -> void:
	var o := AnimationNodeOneShot.new(); o.fadein_time = fi; o.fadeout_time = fo; var a := AnimationNodeAnimation.new(); a.animation = clip; bt.add_node(n + "_a", a)
	if only.size():
		o.filter_enabled = true; var an: Animation = ap.get_animation(clip)
		for t in an.get_track_count():
			var np := an.track_get_path(t); var bn := String(np.get_concatenated_subnames())
			if only.any(func(u): return bn.contains(u)): o.set_filter_path(np, true)
	bt.add_node(n, o); bt.connect_node(n, 1, n + "_a")
func _fire(n: String) -> void: if tree: tree.set("parameters/%s/request" % n, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func _make_tree() -> void:
	var bt := AnimationNodeBlendTree.new()
	bt.add_node("st", _space([["idle", Vector2.ZERO], ["walk", Vector2(0, .5)], ["wback", Vector2(0, -.5)], ["run", Vector2(0, 1)], ["back", Vector2(0, -1)], ["left", Vector2(-1, 0)], ["right", Vector2(1, 0)]]))
	bt.add_node("cs", _space([["c_idle", Vector2.ZERO], ["c_run", Vector2(0, 1)], ["c_run", Vector2(0, -1), 1], ["c_left", Vector2(-1, 0)], ["c_right", Vector2(1, 0)]]))
	bt.add_node("ts", AnimationNodeTimeScale.new()); bt.connect_node("ts", 0, "st"); bt.add_node("tc", AnimationNodeTimeScale.new()); bt.connect_node("tc", 0, "cs")
	bt.add_node("cr", AnimationNodeBlend2.new()); bt.connect_node("cr", 0, "ts"); bt.connect_node("cr", 1, "tc")
	var aa := AnimationNodeAnimation.new(); aa.animation = "air"; bt.add_node("aa", aa); bt.add_node("air", AnimationNodeBlend2.new()); bt.connect_node("air", 0, "cr"); bt.connect_node("air", 1, "aa")
	var up := AnimationNodeAnimation.new(); up.animation = "idle"; bt.add_node("up", up); var bl := AnimationNodeBlend2.new(); bl.filter_enabled = true; var an: Animation = ap.get_animation("idle")
	for t in an.get_track_count():
		var np := an.track_get_path(t); var bn := String(np.get_concatenated_subnames())
		for u in UPPER:
			if bn.contains(u): bl.set_filter_path(np, true)
	bt.add_node("bl", bl); 
	_shot(bt, "land", "land", [], .05, .22); bt.connect_node("land", 0, "air"); bt.connect_node("bl", 0, "land"); bt.connect_node("bl", 1, "up")
	_shot(bt, "hitc", "hitc", ["Spine","Neck","Head"], .04, .18); bt.connect_node("hitc", 0, "bl"); _shot(bt, "hith", "hith", ["Spine","Neck","Head"], .03, .22); bt.connect_node("hith", 0, "hitc")
	var kn := AnimationNodeAnimation.new(); kn.animation = "kneel"; bt.add_node("kn", kn); bt.add_node("work", AnimationNodeBlend2.new()); bt.connect_node("work", 0, "hith"); bt.connect_node("work", 1, "kn"); bt.connect_node("output", 0, "work")
	tree = AnimationTree.new(); tree.tree_root = bt; ap.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(ap)
	tree.set("parameters/bl/blend_amount", 1.0); tree.active = true

func set_gun(id: String, skin := 0) -> void:
	if id == gun_id: return
	gun_id = id
	for c in holder.get_children(): c.queue_free()
	if id == "": return
	var g := Weapons.make_model(id, skin); holder.add_child(g)
	rig.two_hand = g.has_meta("fore"); rig.long_gun = Weapons.D[id].slot == 1; rig.knife = Weapons.D[id].cls == "knife"; rig.nade = Weapons.D[id].cls == "nade"; rig.draw = 1.0; rig.toss = 0; rig.swing = 0
	if g.has_meta("fore"): rig.fore = g.get_meta("fore")
	rig.mag = g.get_meta("mag", Vector3(0, -.12, -.1)) if g.has_meta("mag") else Vector3(0, -.12, -.02)

func update(vel_local: Vector2, pitch: float, crouch: float, dt: float) -> void:
	if dead: return
	loco = loco.lerp(vel_local, minf(1, dt * 12)); var l := loco.length(); if not in_air and was_air and air > .6: _fire("land")
	was_air = in_air; air = move_toward(air, 1.0 if in_air else 0.0, dt * (6 if in_air else 9)); rig.work = move_toward(rig.work, 1.0 if work else 0.0, dt * 4); cr = crouch; tree.set("parameters/work/blend_amount", smoothstep(0, 1, rig.work))
	var side := absf(loco.x) / maxf(l, .01); var v := l * Actor.SPEED; var d := loco / maxf(l, .001) * clampf(l * 1.02, 0, 1)
	tree.set("parameters/st/blend_position", d); tree.set("parameters/cs/blend_position", d); tree.set("parameters/cr/blend_amount", cr); tree.set("parameters/air/blend_amount", smoothstep(0, 1, air))
	tree.set("parameters/ts/scale", clampf(v / lerpf(lerpf(1.5, 4.3 if loco.y > 0 else 3.4, clampf(l * 2 - 1, 0, 1)), 2.4 * clampf(l, .5, 1), side), .7, 1.9) if l > .1 else 1.0); tree.set("parameters/tc/scale", clampf(v / lerpf(1.3, 2.05, side), .6, 1.8) if l > .1 else 1.0)
	rig.pitch = pitch; rig.kick = move_toward(rig.kick, 0, dt * 9); rig.rel = rel; rig.swing = move_toward(rig.swing, 0, dt * 2.6); rig.toss = move_toward(rig.toss, 0, dt * 3); rig.hit = move_toward(rig.hit, 0, dt * 5); rig.draw = move_toward(rig.draw, 0, dt * 3); rig.t += dt
	rig.active = vis == null or vis.is_on_screen() or not OS.has_feature("mobile")

func hit_anim(head := false) -> void: _fire("hith" if head else "hitc"); rig.hit = .45; rig.hit_dir = 1.0 if randf() < .5 else -1.0
func muzzle() -> Vector3:
	if holder.get_child_count() == 0: return global_position + Vector3(0, 1.4, 0)
	var g := holder.get_child(-1)
	return g.global_transform * (g.get_meta("muzzle") as Vector3)

func die(vel := Vector3.ZERO, push := Vector3.ZERO, hs := false) -> void:
	if dead: return
	dead = true; tree.active = false; work = false; rel = 0; _drop_gun(vel); holder.visible = false; rig.active = false
	if DisplayServer.get_name() == "headless" or not is_inside_tree(): ap.play("death", .12, 1.7); return
	_ragdoll(vel, push, hs)

## Тело падает по физике: 11 костей на шарнирах, толчок в место попадания
const RB := {"Hips":[.15,.24,12.0],"Spine1":[.16,.34,16.0],"Head":[.115,.26,5.0],"LeftArm":[.055,.28,2.4],"RightArm":[.055,.28,2.4],"LeftForeArm":[.045,.32,1.8],"RightForeArm":[.045,.32,1.8],"LeftUpLeg":[.085,.42,7.0],"RightUpLeg":[.085,.42,7.0],"LeftLeg":[.06,.46,4.5],"RightLeg":[.06,.46,4.5]}
var sim: PhysicalBoneSimulator3D
func _ragdoll(vel: Vector3, push: Vector3, hs: bool) -> void:
	sim = PhysicalBoneSimulator3D.new(); sk.add_child(sim); var pb := {}
	for n in RB:
		var q: Array = RB[n]; var b := PhysicalBone3D.new(); b.bone_name = Rig.PRE + n; var cs := CollisionShape3D.new(); var sh := CapsuleShape3D.new(); sh.radius = q[0]; sh.height = maxf(q[1], q[0] * 2.05); cs.shape = sh; b.add_child(cs); if n == "Hips": cs.rotation.z = PI / 2
		var L: float = q[1] / 2 if n != "Hips" else 0.04; b.body_offset = Transform3D(Basis(), Vector3(0, L, 0)); b.mass = q[2]; b.friction = .9; b.linear_damp = .25; b.angular_damp = 2.2; b.collision_layer = 8; b.collision_mask = 1
		if n == "Hips": b.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
		elif n in ["LeftLeg", "RightLeg", "LeftForeArm", "RightForeArm"]:
			b.joint_offset = Transform3D(Basis(Vector3.UP, PI / 2) if n.contains("Leg") else Basis(), Vector3(0, -L, 0)); b.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			b.set("joint_constraints/angular_limit_enabled", true); b.set("joint_constraints/angular_limit_upper", 4.0 if n.contains("Leg") else 70.0); b.set("joint_constraints/angular_limit_lower", -115.0 if n.contains("Leg") else -70.0)
		else: b.joint_offset = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(0, -L, 0)); b.joint_type = PhysicalBone3D.JOINT_TYPE_CONE; b.set("joint_constraints/swing_span", 28.0 if n in ["Spine1", "Head"] else 62.0); b.set("joint_constraints/twist_span", 18.0)
		sim.add_child(b); pb[n] = b
	sim.physical_bones_start_simulation()
	for n in pb: pb[n].linear_velocity = vel * .8 + push * (.5 if n != ("Head" if hs else "Spine1") else 1.6) + Vector3(randf_range(-.3,.3), .3, randf_range(-.3,.3)); pb[n].angular_velocity = Vector3(randf_range(-1.5,1.5), randf_range(-1,1), randf_range(-1.5,1.5))

## Оружие выпадает из рук и падает отдельно
func _drop_gun(vel: Vector3) -> void:
	if gun_id == "" or Weapons.D[gun_id].cls in ["nade", "knife"] or DisplayServer.get_name() == "headless" or holder.get_child_count() == 0 or not is_inside_tree(): return
	var g: Node3D = holder.get_child(-1); var r := RigidBody3D.new(); r.collision_layer = 0; r.collision_mask = 1; r.mass = 3; r.add_to_group("debris"); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); var L: float = Weapons.D[gun_id].len; bx.size = Vector3(.06, .14, L); cs.shape = bx; cs.position.z = -L * .22; r.add_child(cs)
	var tr := g.global_transform.orthonormalized(); get_tree().current_scene.add_child(r); r.global_transform = tr; g.reparent(r); for q in g.find_children("*", "GeometryInstance3D", true, false): q.cast_shadow = 1
	r.linear_velocity = vel * .7 + Vector3(randf_range(-1,1), 1.4, randf_range(-1,1)); r.angular_velocity = Vector3(randf_range(-4,4), randf_range(-4,4), randf_range(-4,4)); gun_id = ""
	r.get_tree().create_timer(14.0, false).timeout.connect(func(): if is_instance_valid(r): r.queue_free())

func revive() -> void:
	if sim: sim.physical_bones_stop_simulation(); sim.queue_free(); sim = null
	for w in wounds: w.queue_free()
	wounds.clear(); dead = false; ap.stop(); sk.reset_bone_poses(); tree.active = true; rig.active = true; rig.work = 0; holder.visible = true
