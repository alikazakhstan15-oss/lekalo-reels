class_name VModel extends Node3D
## Руки и оружие от первого лица: готовые анимированные модели (CC BY 4.0, см. licenses), кадр камеры в начале координат.
const ONE := ["draw", "fire", "reload", "reload_empty", "slash", "stab", "pin", "throw"]
const SKIP := ["arm", "hand", "glove", "glass", "lens", "scope", "sight", "bullet", "12ge", "bipod", "maglow"]
var id := ""
var ap: AnimationPlayer
var now := ""
var hold := false
var muzzle := Vector3(.06, -.06, -.75)

static func file(w: String) -> String: return "res://assets/vm/%s.glb" % ("nade" if w in ["he", "flash", "smoke", "fire"] else ("karambit" if w == "kogot" else ("knife" if w in Weapons.KNIVES else w)))
## Подгрузка заранее, чтобы игра не замирала при смене оружия
static func warm(w: String) -> void:
	var f := file(w)
	if ResourceLoader.exists(f) and not ResourceLoader.has_cached(f): ResourceLoader.load_threaded_request(f)
static var keep := {}
static var _arms: StandardMaterial3D
## Перчатки, кожа и ткань: общий материал рук для всего оружия
static func arms() -> StandardMaterial3D:
	if _arms: return _arms
	var a := StandardMaterial3D.new(); a.albedo_texture = load("res://assets/vm/arms_color.jpg"); a.normal_enabled = true; a.normal_texture = load("res://assets/vm/arms_nrm.jpg"); a.normal_scale = 1.1; a.roughness_texture = load("res://assets/vm/arms_orm.jpg"); a.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	a.metallic_specular = .45; a.cull_mode = BaseMaterial3D.CULL_DISABLED; a.rim_enabled = true; a.rim = .18; a.rim_tint = .6; _arms = a; return a

func build(w: String, skin: int) -> VModel:
	id = w; var f := file(w)
	if not keep.has(f):
		var r = ResourceLoader.load_threaded_get(f) if ResourceLoader.load_threaded_get_status(f) in [1, 3] else load(f)
		keep[f] = r
	var n: Node3D = keep[f].instantiate(); add_child(n); ap = n.find_child("AnimationPlayer", true, false)
	for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk"] else Animation.LOOP_NONE
	n.position = OFF.get(w, Vector3.ZERO)
	if w == "kogot": n.scale = Vector3.ONE * .0105; n.rotation.y = PI; n.position = Vector3(.05, -.20, -.32)
	elif w == "shtyk": n.find_children("knife_knife_0", "MeshInstance3D", true, false)[0].scale.y *= .72
	elif w in ["knife", "ohotnik", "tesak"]: _blade(n, w)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = 0; m.custom_aabb = AABB(Vector3(-4,-4,-4), Vector3(8,8,8))
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null: continue
			var nm := (src.resource_name + " " + m.name).to_lower(); var arm: bool = SKIP.slice(0, 3).any(func(k): return nm.contains(k)) or m.name == "arms_mesh"
			if not arm and skin > 0 and not SKIP.any(func(k): return src.resource_name.to_lower().contains(k)):
				var sm: ShaderMaterial = Weapons.skin_mat(skin, 1.0, src); sm.set_shader_parameter("by_uv", true); m.set_surface_override_material(s, sm)
			elif arm: m.set_surface_override_material(s, arms())
			else:
				var c: BaseMaterial3D = src.duplicate(); c.metallic = minf(c.metallic, .0 if arm else .55); c.metallic_specular = .35 if arm else .6; c.emission_enabled = false
				if not arm: c.albedo_color = Color(1.12, 1.12, 1.14) if w != "nade" else c.albedo_color
				if nm.contains("frag"): c.albedo_color = {"he": Color(1,1,1), "flash": Color(2.2,2.3,2.6), "smoke": Color(1.1,1.5,2.2), "fire": Color(3.0,1.1,.7)}.get(w, Color.WHITE)
				m.set_surface_override_material(s, c)
	muzzle = MZ.get(w, muzzle) + OFF.get(w, Vector3.ZERO); play("idle", 0); return self

## Другой клинок в той же руке: лезвие вдоль +Y кости ножа, размеры в сантиметрах
func _blade(n: Node3D, w: String) -> void:
	var old: MeshInstance3D = n.find_children("knife_knife_0", "MeshInstance3D", true, false)[0]; var b: Node3D = load("res://assets/w2/%s.glb" % w).instantiate(); var ac := []; Weapons._bounds(b, Transform3D(), ac)
	var o := Vector3.ZERO if w != "knife" else Vector3(-ac[0].get_center().x, .008, .005)
	var em := ArrayMesh.new(); old.mesh = em; var h := Node3D.new(); h.transform = Transform3D(Basis(Vector3(0,0,-1), Vector3(1,0,0), Vector3(0,-1,0)) * 100.0, Vector3(0, -3, 0)); old.add_child(h); h.add_child(b); b.position = o
func has(n: String) -> bool: return ap.has_animation(n)
## Клип; dur > 0 — уложить в это время
func play(n: String, blend := .12, dur := 0.0, at := 0.0) -> void:
	if not ap.has_animation(n): return
	var L := ap.get_animation(n).length; ap.speed_scale = 1.0
	if now == n and n in ONE: ap.stop(true)
	ap.play(n, blend, L * (1.0 - at) / dur if dur > 0 else 1.0)
	if at > 0: ap.seek(L * at, true)
	now = n; hold = n == "pin"
func busy() -> bool: return now in ONE and (ap.is_playing() or hold)
func base(v: float) -> void:
	if busy(): return
	var n := "walk" if v > .35 and has("walk") else "idle"
	if now != n: play(n, .22)
	if n == "walk": ap.speed_scale = clampf(v, .6, 1.15)

## Сдвиг модели от камеры: крупные стволы не закрывают обзор
const OFF := {"grifon":Vector3(.022,-.035,-.13),"varan":Vector3(.012,-.018,-.10),"bars":Vector3(.012,-.018,-.10),"osa":Vector3(.008,-.012,-.07),"ritm":Vector3(.008,-.012,-.06),"molot":Vector3(.01,-.012,-.06),"grom":Vector3(.01,-.02,-.08),"strizh":Vector3(.01,-.02,-.08),"arktika":Vector3(.01,-.03,-.10)}
const MZ := {"iskra":Vector3(.024,-.098,-.525),"sokol":Vector3(.027,-.105,-.517),"kobalt":Vector3(.012,-.081,-.610),"osa":Vector3(.079,-.077,-.726),"ritm":Vector3(.065,-.097,-.678),"molot":Vector3(.079,-.077,-.853),
	"grom":Vector3(.092,-.048,-.766),"bars":Vector3(.078,-.085,-.726),"varan":Vector3(.080,-.103,-.674),"grifon":Vector3(.082,-.068,-.673),"strizh":Vector3(.087,-.091,-.925),"arktika":Vector3(.082,-.056,-1.128)}
