class_name VModel extends Node3D
## Руки и оружие от первого лица: готовые анимированные модели (CC BY 4.0, см. licenses), кадр камеры в начале координат.
const ONE := ["draw", "fire", "reload", "reload_empty", "slash", "stab", "pin", "throw"]
const SKIP := ["arm", "hand", "glove", "glass", "lens", "scope", "sight", "bullet", "12ge", "bipod", "maglow"]
var id := ""
var ap: AnimationPlayer
var now := ""
var hold := false
var muzzle := Vector3(.06, -.06, -.75)

static func file(w: String) -> String: return "res://assets/vm/%s.glb" % ("nade" if w in ["he", "flash", "smoke", "fire"] else w)
## Подгрузка заранее, чтобы игра не замирала при смене оружия
static func warm(w: String) -> void:
	var f := file(w)
	if ResourceLoader.exists(f) and not ResourceLoader.has_cached(f): ResourceLoader.load_threaded_request(f)
static var keep := {}

func build(w: String, skin: int) -> VModel:
	id = w; var f := file(w)
	if not keep.has(f):
		var r = ResourceLoader.load_threaded_get(f) if ResourceLoader.load_threaded_get_status(f) in [1, 3] else load(f)
		keep[f] = r
	var n: Node3D = keep[f].instantiate(); add_child(n); ap = n.find_child("AnimationPlayer", true, false)
	for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk"] else Animation.LOOP_NONE
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = 0; m.custom_aabb = AABB(Vector3(-4,-4,-4), Vector3(8,8,8))
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null: continue
			var nm := (src.resource_name + " " + m.name).to_lower(); var arm: bool = SKIP.slice(0, 3).any(func(k): return nm.contains(k)) or src.resource_name == "material" or (w == "knife" and not m.name.to_lower().contains("knife"))
			if not arm and skin > 0 and not SKIP.any(func(k): return src.resource_name.to_lower().contains(k)):
				var sm: ShaderMaterial = Weapons.skin_mat(skin, 1.0, src); sm.set_shader_parameter("by_uv", true); m.set_surface_override_material(s, sm)
			else:
				var c: BaseMaterial3D = src.duplicate(); c.metallic = minf(c.metallic, .0 if arm else .55); c.metallic_specular = .35 if arm else .6; c.emission_enabled = false
				if not arm: c.albedo_color = Color(1.12, 1.12, 1.14) if w != "nade" else c.albedo_color
				if nm.contains("frag"): c.albedo_color = {"he": Color(1,1,1), "flash": Color(2.2,2.3,2.6), "smoke": Color(1.1,1.5,2.2), "fire": Color(3.0,1.1,.7)}.get(w, Color.WHITE)
				m.set_surface_override_material(s, c)
	muzzle = MZ.get(w, muzzle); play("idle", 0); return self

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

const MZ := {"iskra":Vector3(.024,-.098,-.525),"sokol":Vector3(.027,-.105,-.517),"kobalt":Vector3(.012,-.081,-.610),"osa":Vector3(.079,-.077,-.726),"ritm":Vector3(.065,-.097,-.678),"molot":Vector3(.079,-.077,-.853),
	"grom":Vector3(.092,-.048,-.766),"bars":Vector3(.078,-.085,-.726),"varan":Vector3(.080,-.103,-.674),"grifon":Vector3(.082,-.068,-.673),"strizh":Vector3(.087,-.091,-.925),"arktika":Vector3(.082,-.056,-1.128)}
