extends Node
## Собирает библиотеку анимаций (assets/hum/anims.res)
const M := {"idle":"aim_idle","walk":"walk_forward","wback":"walk_backward","relax":"idle","run":"run_forward","back":"pistol_run_backward","left":"pistol_strafe_left","right":"pistol_strafe_right","c_idle":"crouch_idle","c_run":"crouch_walk_forward","c_left":"crouch_strafe_left","c_right":"crouch_strafe_right","jump":"rifle_jump_in_place","death":"death","fire":"firing_rifle"}
const M2M := {"kneel":["fixing-kneeling", 0.0, 9.0, true], "hitc":["hit-chest", 0.0, 9.0, false], "hith":["hit-head", 0.0, 9.0, false], "land":["jump-land", 0.0, .75, false]}
const MAP := {"pelvis":"Hips","spine_01":"Spine","spine_02":"Spine1","spine_03":"Spine2","neck_01":"Neck","head":"Head","clavicle_":"Shoulder","upperarm_":"Arm","lowerarm_":"ForeArm","hand_":"Hand","thigh_":"UpLeg","calf_":"Leg","foot_":"Foot","ball_":"ToeBase","index_01_":"HandIndex1","index_02_":"HandIndex2","index_03_":"HandIndex3","middle_01_":"HandMiddle1","middle_02_":"HandMiddle2","middle_03_":"HandMiddle3","ring_01_":"HandRing1","ring_02_":"HandRing2","ring_03_":"HandRing3","pinky_01_":"HandPinky1","pinky_02_":"HandPinky2","pinky_03_":"HandPinky3","thumb_01_":"HandThumb1","thumb_02_":"HandThumb2","thumb_03_":"HandThumb3"}
## Перенос движения со скелета Mesh2Motion (CC0) на скелет Mixamo: совпадают направления костей, а не их оси
func _bs(a: Array) -> Basis: return Basis(Vector3(a[0], a[3], a[6]), Vector3(a[1], a[4], a[7]), Vector3(a[2], a[5], a[8])).orthonormalized()
func retarget(path: String, t0: float, t1: float, loop: bool) -> Animation:
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)); var dst := load("res://assets/hum/fighter_t.glb").instantiate() as Node3D; var ds: Skeleton3D = dst.find_children("*", "Skeleton3D", true, false)[0]
	var pr := []      # [кость источника, кость цели] по порядку от таза
	for i in ds.get_bone_count():
		var n := ds.get_bone_name(i).trim_prefix(Rig.PRE); var side := "l" if n.begins_with("Left") else ("r" if n.begins_with("Right") else ""); var core := n.trim_prefix("Left").trim_prefix("Right")
		for k in MAP:
			if MAP[k] == core and (k.ends_with("_") == (side != "")) and js.rest.has(k + side): pr.append([k + side, i])
	var al := {}; var so := func(k: String) -> Vector3: var q: Array = js.rest[k]; return Vector3(q[9], q[10], q[11])
	for p in pr:      # поправка на разные позы покоя
		var c1 := ""; var c2 := -1; var dc := ds.get_bone_children(p[1]); var me := ds.get_bone_name(p[1])
		for q in pr:
			var nm := ds.get_bone_name(q[1])
			if q[1] in dc and q[0] in js.kids[p[0]] and not nm.contains("UpLeg") and not nm.contains("Shoulder") and (c1 == "" or nm.contains("Middle1")): c1 = q[0]; c2 = q[1]
		var A := Basis.IDENTITY
		if c1 != "" and not me.ends_with("Foot") and not me.contains("Spine") and not me.ends_with("Hips"): A = Basis(Quaternion((ds.get_bone_global_rest(c2).origin - ds.get_bone_global_rest(p[1]).origin).normalized(), (so.call(c1) - so.call(p[0])).normalized()))
		al[p[1]] = A * ds.get_bone_global_rest(p[1]).basis.orthonormalized()
	var fr: Array = js.frames; var f0 := int(t0 * 30); var f1 := mini(int(t1 * 30), fr.size() - 1); var out := Animation.new(); out.length = (f1 - f0) / 30.0; out.loop_mode = 1 if loop else 0; var tr := {}
	for p in pr: var t := out.add_track(Animation.TYPE_ROTATION_3D); out.track_set_path(t, NodePath("rig/Skeleton3D:" + ds.get_bone_name(p[1]))); tr[p[1]] = t
	var hip: int = pr[0][1]; var pt := out.add_track(Animation.TYPE_POSITION_3D); out.track_set_path(pt, NodePath("rig/Skeleton3D:" + ds.get_bone_name(hip))); var kh: float = ds.get_bone_global_rest(hip).origin.y / js.rest["pelvis"][10]
	for f in range(f0, f1 + 1):
		var gl := {}; var tm := (f - f0) / 30.0
		for p in pr:
			var g: Basis = _bs(fr[f][p[0]]) * _bs(js.rest[p[0]]).inverse() * al[p[1]]; gl[p[1]] = g; var par := ds.get_bone_parent(p[1]); var pb: Basis = gl[par] if gl.has(par) else (ds.get_bone_global_rest(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY)
			out.rotation_track_insert_key(tr[p[1]], tm, (pb.inverse() * g).get_rotation_quaternion())
		var h: Array = js.hip[f]; var hp := Vector3(h[0], h[1], h[2]) * kh; var pp := ds.get_bone_parent(hip); out.position_track_insert_key(pt, tm, hp if pp < 0 else ds.get_bone_global_rest(pp).affine_inverse() * hp)
	dst.free(); print("retarget ", path.get_file(), " ", f1 - f0 + 1); return out

func _ready() -> void:
	var lib := AnimationLibrary.new()
	for k in M:
		var a = load("res://assets/src_anim/%s.glb" % M[k]).instantiate(); var ap: AnimationPlayer = a.find_children("*", "AnimationPlayer", true, false)[0]; var n: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		for t in n.get_track_count():
			n.track_set_path(t, NodePath("rig/Skeleton3D:" + String(n.track_get_path(t)).get_file()))
			if n.track_get_type(t) == Animation.TYPE_POSITION_3D and k != "death":
				var c := n.track_get_key_count(t); var p0: Vector3 = n.track_get_key_value(t, 0); var d: Vector3 = n.track_get_key_value(t, c - 1) - p0; var t1 := n.track_get_key_time(t, c - 1)
				for i in c: var p: Vector3 = n.track_get_key_value(t, i); var f := n.track_get_key_time(t, i) / t1; n.track_set_key_value(t, i, Vector3(p.x - d.x * f, p.y, p.z - d.z * f))
		n.loop_mode = 0 if k in ["death", "jump", "fire"] else 1
		lib.add_animation(k, n)
	var air := lib.get_animation("jump").duplicate(true) as Animation      # поза в воздухе: один кадр прыжка
	for t in air.get_track_count():
		var v = air.position_track_interpolate(t, .85) if air.track_get_type(t) == Animation.TYPE_POSITION_3D else air.rotation_track_interpolate(t, .85)
		while air.track_get_key_count(t): air.track_remove_key(t, 0)
		if air.track_get_type(t) == Animation.TYPE_POSITION_3D: air.position_track_insert_key(t, 0, Vector3(0, .98, 0))
		else: air.rotation_track_insert_key(t, 0, v)
	air.length = .5; air.loop_mode = 1; lib.add_animation("air", air)
	for k in M2M: lib.add_animation(k, retarget("res://assets/src_anim/m2m/%s.json" % M2M[k][0], M2M[k][1], M2M[k][2], M2M[k][3]))
	print("anims ", ResourceSaver.save(lib, "res://assets/hum/anims.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()
