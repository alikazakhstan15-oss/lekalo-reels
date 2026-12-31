class_name Rig extends SkeletonModifier3D
## Доводка поверх анимаций: наклон прицела, оружие в руках (IK), перезарядка, закладка, бросок, удар ножом, попадания.
var pitch := 0.0
var kick := 0.0
var two_hand := false
var long_gun := false
var knife := false
var nade := false
var fore := Vector3.ZERO
var mag := Vector3(0, -.12, -.12)
var gun: Node3D
var rel := 0.0          # ход перезарядки 0..1
var work := 0.0         # закладка или разминирование 0..1
var swing := 0.0
var toss := 0.0
var hit := 0.0
var hit_dir := 1.0
var draw := 0.0
var ready_ := 0.0       # оружие опущено (меню)
var t := 0.0
var b := {}
const PRE := "mixamorig_"

func setup() -> void: b = bones(get_skeleton())
static func bones(sk: Skeleton3D) -> Dictionary:
	var o := {}
	for n in ["Hips","Spine","Spine1","Spine2","Neck","Head","RightArm","RightForeArm","RightHand","LeftArm","LeftForeArm","LeftHand"]: o[n] = sk.find_bone(PRE + n)
	return o

static func _arc(a: Vector3, c: Vector3) -> Basis:
	var x := a.cross(c)
	if x.length_squared() < 1e-9: return Basis.IDENTITY
	return Basis(x.normalized(), a.angle_to(c))

## Рука до точки target; f — куда смотрят пальцы, p — куда смотрит ладонь
static func arm(sk: Skeleton3D, bb: Dictionary, side: String, target: Vector3, f: Vector3, p: Vector3, pole: Vector3, slide := false) -> void:
	var up: int = bb[side + "Arm"]; var lo: int = bb[side + "ForeArm"]; var ha: int = bb[side + "Hand"]
	var A := sk.get_bone_global_pose(up); var B := sk.get_bone_global_pose(lo); var end := sk.get_bone_global_pose(ha).origin
	var l1 := A.origin.distance_to(B.origin); var l2 := B.origin.distance_to(end)
	var v := target - A.origin
	if slide and v.length() > (l1 + l2) * .94: var sh := v.normalized() * (v.length() - (l1 + l2) * .94); A.origin += sh; B.origin += sh; end += sh; v = target - A.origin
	var dist := clampf(v.length(), .06, (l1 + l2) * .998); var dir := v.normalized()
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1); var pp := (pole - dir * pole.dot(dir)).normalized(); var mid := A.origin + dir * l1 * ca + pp * l1 * sqrt(1 - ca * ca)
	var r1 := _arc(B.origin - A.origin, mid - A.origin); var tip := A.origin + dir * dist; var r2 := _arc(end - B.origin, tip - mid)
	sk.set_bone_global_pose(up, Transform3D((r1 * A.basis).orthonormalized(), A.origin)); sk.set_bone_global_pose(lo, Transform3D((r2 * B.basis).orthonormalized(), mid))
	var y := f.normalized(); var z := (p - y * p.dot(y)).normalized(); sk.set_bone_global_pose(ha, Transform3D(Basis(y.cross(z), y, z), tip))

## Левая рука во время перезарядки: цевьё → магазин → подсумок → магазин → затвор → цевьё. Возвращает смещение от цевья
static func rel_path(r: float, fo: Vector3, mg: Vector3) -> Vector3:
	var belt := Vector3(-.10, -.34, .10); var bolt := Vector3(-.02, .05, .02)
	var k := [[0.0, fo], [.14, mg], [.24, mg + Vector3(0, -.10, 0)], [.40, belt], [.52, belt], [.66, mg + Vector3(0, -.08, 0)], [.72, mg], [.82, bolt], [.88, bolt + Vector3(0, 0, .09)], [1.0, fo]]
	for i in range(1, k.size()):
		if r <= k[i][0]: return (k[i-1][1] as Vector3).lerp(k[i][1], smoothstep(0, 1, (r - k[i-1][0]) / (k[i][0] - k[i-1][0])))
	return fo

## Где магазин при перезарядке: сдвиг от штатного места и виден ли он
static func mag_at(r: float, fo: Vector3, mg: Vector3) -> Array:
	if r <= .14 or r >= .72: return [Vector3.ZERO, true]
	return [rel_path(r, fo, mg) - mg, r < .38 or r > .5]

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or b.is_empty(): return
	# стрелковая стойка: корпус почти прямой, голова смотрит вдоль ствола, что бы ни делали ноги
	var lv := sk.get_bone_global_pose(b.Head).origin - sk.get_bone_global_pose(b.Spine1).origin; var st := 1.0 - ready_ * .7 if gun and work < .5 else 0.0
	var fix := maxf(0.0, atan2(lv.z, lv.y) - .16) * .85 * st
	var ch := sk.get_bone_global_pose(b.Spine1); ch.basis = Basis(Vector3.RIGHT, -pitch * .5 + hit * .22 - fix) * Basis(Vector3.UP, hit * .3 * hit_dir) * ch.basis
	sk.set_bone_global_pose(b.Spine1, ch)
	var hd := sk.get_bone_global_pose(b.Head); var hf := hd.basis.z.normalized(); var down := atan2(-hf.y, Vector2(hf.x, hf.z).length())
	hd.basis = Basis(Vector3.RIGHT, lerpf(-pitch * .45, -pitch + .10 - down, .8 * st) - hit * .2) * hd.basis; sk.set_bone_global_pose(b.Head, hd)
	if gun == null: return
	var c := sk.get_bone_global_pose(b.Spine2).origin
	gun.visible = work < .5
	if work > .5: return      # на коленях у заряда: руки ведёт сама анимация
	var rs := sin(clampf(rel, 0, 1) * PI) if rel > 0 else 0.0; var rq := smoothstep(0, .35, rs)
	var aim := Basis(Vector3.RIGHT, -pitch - kick * (.05 if long_gun else .16) + draw * .7 - rq * .28) * Basis(Vector3(0, 0, 1), rq * .45)
	var off := Vector3(-.115, .115, .285 - kick * .03) if long_gun else Vector3(-.05, .155, .47 - kick * .03)
	if knife or nade: off = Vector3(-.20, .02, .33)
	if swing > 0: off += Vector3(.22 * sin(swing * PI), .10 * sin(swing * PI), .22 * sin(swing * PI)); aim = aim * Basis(Vector3.UP, sin(swing * PI) * .9)
	if toss > 0: off += Vector3(-.05, .36, -.30).lerp(Vector3(.05, .22, .32), 1.0 - toss) * sin(minf(1, toss * 1.6) * PI * .5)
	if ready_ > 0: off = off.lerp(Vector3(-.13, -.17, .27), ready_); aim = Basis(Vector3.UP, .95 * ready_) * Basis(Vector3.RIGHT, .62 * ready_)
	off.y -= draw * .18; var gp := c + Basis(Vector3.RIGHT, -pitch) * off; var gb := aim * Basis(Vector3.UP, PI)
	gun.transform = Transform3D(gb, gp)
	var dn := Vector3(0, -.22, 1).normalized()
	arm(sk, b, "Right", gp - aim * Vector3(.0, .0, .085) + aim * Vector3(-.022, -.005, 0), aim * dn, aim * Vector3(1, -.1, .15), Vector3(-.75, -1, -.25))
	if two_hand:
		var fo := fore if rel <= 0 else rel_path(rel, fore, mag); var fp := gp + gb * fo
		if gun.get_child_count(): var mo := mag_at(rel, fore, mag); Weapons.move_mag(gun.get_child(-1), mo[0], mo[1])
		if long_gun: var f := aim * Vector3(-.55, .12, .8).normalized(); arm(sk, b, "Left", fp - f * .085 - aim * Vector3(-.01, .035, 0), f, aim * Vector3(-.15, 1, 0), Vector3(.45, -1, -.1))
		else: var f := aim * Vector3(-.45, -.15, .85).normalized(); arm(sk, b, "Left", fp - f * .085 + aim * Vector3(.035, -.02, 0), f, aim * Vector3(-1, .1, -.3), Vector3(.7, -1, -.1))
	else: arm(sk, b, "Left", c + Vector3(.20, -.14, .26), Vector3(-.5, .3, .8), Vector3(-1, -.2, 0), Vector3(.7, -1, -.2))
