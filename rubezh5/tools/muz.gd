extends Node3D
## Точка дула каждой модели от первого лица (для VModel.MZ)
func _ready() -> void:
	var out := {}
	for id in Weapons.ORDER:
		var n: Node3D = load("res://assets/vm/%s.glb" % id).instantiate(); add_child(n); var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false); ap.play("idle"); ap.seek(0, true); ap.pause(); await get_tree().process_frame; await get_tree().process_frame
		var pts := []
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var nm := (String(m.name) + (m.mesh.surface_get_material(0).resource_name if m.mesh.surface_get_material(0) else "")).to_lower()
			if nm.contains("arm") or nm.contains("mesh_mat_0"): continue
			var sk: Skeleton3D = m.get_node_or_null(m.skeleton) if m.skin else null; var X := []
			for b in (m.skin.get_bind_count() if sk else 0):
				var bi := m.skin.get_bind_bone(b)
				if bi < 0: bi = sk.find_bone(m.skin.get_bind_name(b))
				X.append(sk.global_transform * sk.get_bone_global_pose(bi) * m.skin.get_bind_pose(b))
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s); var V: PackedVector3Array = a[0]; var W = a[Mesh.ARRAY_WEIGHTS]; var B = a[Mesh.ARRAY_BONES]
				for i in V.size():
					if sk and B:
						var st: int = B.size() / V.size(); var p := Vector3.ZERO
						for q in st: p += X[B[i*st+q]] * V[i] * W[i*st+q]
						pts.append(p)
					else: pts.append(m.global_transform * V[i])
		pts.sort_custom(func(a, b): return a.z < b.z); var c := Vector3.ZERO; var k := 0
		for p in pts:
			if p.z < pts[0].z + .012: c += p; k += 1
		c /= maxi(k, 1); print('print "%s":Vector3(%.3f,%.3f,%.3f),' % [id, c.x, c.y, c.z]); n.free()
	get_tree().quit()
