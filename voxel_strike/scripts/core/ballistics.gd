class_name Ballistics
## Единая проверка попадания для полигона, игрока и ботов.
const MASK_WORLD := 1
const MASK_HIT := 4
const RANGE := 160.0

## aim — (yaw, pitch) в радианах, offset — смещение вправо/вверх в градусах.
static func direction(aim: Vector2, offset: Vector2) -> Vector3:
	var b := Basis(Vector3.UP, aim.x) * Basis(Vector3.RIGHT, aim.y)
	return (b * Vector3(tan(deg_to_rad(offset.x)), tan(deg_to_rad(offset.y)), -1.0)).normalized()

static func ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask: int, exclude: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	q.collide_with_areas = (mask & MASK_HIT) != 0
	q.hit_from_inside = false
	return space.intersect_ray(q)

## Возвращает {kind, pos, normal, collider}. Сначала камера, затем препятствие от точки выпуска.
static func trace(space: PhysicsDirectSpaceState3D, eye: Vector3, dir: Vector3, muzzle: Vector3, exclude: Array[RID]) -> Dictionary:
	var far := eye + dir * RANGE
	var hit := ray(space, eye, far, MASK_WORLD | MASK_HIT, exclude)
	var target: Vector3 = hit.position if hit else far
	var block := ray(space, eye, muzzle, MASK_WORLD, exclude)
	if block.is_empty():
		var v := target - muzzle
		if v.length() > 0.05 and v.dot(dir) > 0.0:
			block = ray(space, muzzle, target - v.normalized() * 0.03, MASK_WORLD | MASK_HIT, exclude)
	if block: hit = block
	if hit.is_empty(): return {"kind": "none", "pos": far, "normal": -dir, "collider": null}
	var c: Object = hit.collider
	return {"kind": "fighter" if c is Area3D and c.has_meta("zone") else "world", "pos": hit.position, "normal": hit.normal, "collider": c}
