extends Node
## Собирает библиотеку анимаций (assets/hum/anims.res) и руки от первого лица (assets/hum/arms_*.res)
const M := {"idle":"aim_idle","relax":"idle","run":"run_forward","back":"pistol_run_backward","left":"pistol_strafe_left","right":"pistol_strafe_right","c_idle":"crouch_idle","c_run":"crouch_walk_forward","c_left":"crouch_strafe_left","c_right":"crouch_strafe_right","jump":"rifle_jump_in_place","death":"death","fire":"firing_rifle"}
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
	print("anims ", ResourceSaver.save(lib, "res://assets/hum/anims.res", ResourceSaver.FLAG_COMPRESS))
	for ch in ["breacher", "ranger", "scout"]:
		var m = load("res://assets/hum/%s.glb" % ch).instantiate(); var out := ArrayMesh.new()
		for q in m.find_children("*", "MeshInstance3D", true, false):
			if q.name != ch: continue
			var names := []; var sk: Skin = q.skin
			for i in sk.get_bind_count(): names.append(String(sk.get_bind_name(i)) if sk.get_bind_name(i) != "" else String(m.find_children("*", "Skeleton3D", true, false)[0].get_bone_name(sk.get_bind_bone(i))))
			var ok := {}
			for i in names.size():
				var b: String = names[i]
				if b.contains("Arm") or b.contains("Hand"): ok[i] = true
			var arr: Array = q.mesh.surface_get_arrays(0); var B = arr[Mesh.ARRAY_BONES]; var Wt = arr[Mesh.ARRAY_WEIGHTS]; var nb: int = B.size() / arr[Mesh.ARRAY_VERTEX].size(); var good := PackedByteArray(); good.resize(arr[Mesh.ARRAY_VERTEX].size())
			for v in good.size():
				var w := 0.0
				for j in nb:
					if ok.has(B[v * nb + j]): w += Wt[v * nb + j]
				good[v] = 1 if w > .6 else 0
			var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var O := PackedInt32Array()
			for t in range(0, I.size(), 3):
				if good[I[t]] and good[I[t+1]] and good[I[t+2]]: O.append(I[t]); O.append(I[t+1]); O.append(I[t+2])
			# выбрасываем неиспользуемые вершины
			var mp := {}; var keep := PackedInt32Array(); var O2 := PackedInt32Array()
			for v in O:
				if not mp.has(v): mp[v] = keep.size(); keep.append(v)
				O2.append(mp[v])
			var na := []; na.resize(Mesh.ARRAY_MAX)
			for k in [0, 1, 2, 4, 10, 11]:
				if arr[k] == null: continue
				var s = arr[k]; var st: int = s.size() / good.size(); var dst = s.duplicate(); dst.resize(keep.size() * st)
				for v in keep.size():
					for j in st: dst[v * st + j] = s[keep[v] * st + j]
				na[k] = dst
			na[Mesh.ARRAY_INDEX] = O2
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if nb == 8 else 0); print(ch, " arms tris ", O2.size() / 3)
		print(ResourceSaver.save(out, "res://assets/hum/arms_%s.res" % ch, ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()
