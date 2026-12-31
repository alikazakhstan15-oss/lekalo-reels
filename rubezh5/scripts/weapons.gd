extends Node
## Каталог оружия. Все названия вымышленные. Модели: авторы в licenses/README.md (CC BY 4.0).

# pat: [подъём за выстрел, предел подъёма, боковой увод]; spr: [стоя, прибавка в беге, в прыжке, прирост в очереди]
# grip: [доля длины от приклада, доля высоты], fore: то же для левой руки
const D := {
	"knife": {"name":"Клык","slot":3,"cls":"knife","price":0,"dmg":40.0,"rpm":110,"mag":1,"res":0,"rel":0.0,"range":2.1,"ap":0.85,"speed":1.0,"reward":1500,"len":0.3,"grip":[0.2, 0.75],"fore":[],"mz":0.1,"snd":"knife","auto":true,"pel":1,"spr":[0,0,0,0],"pat":[0,0,0],"fall":1.0,"draw":0.5},
	"shtyk": {"name":"Штык","slot":3,"cls":"knife","price":0,"dmg":40.0,"rpm":110,"mag":1,"res":0,"rel":0.0,"range":2.1,"ap":0.85,"speed":1.0,"reward":1500,"len":0.36,"grip":[0.16, 0.5],"fore":[],"mz":0.1,"snd":"knife","auto":true,"pel":1,"spr":[0,0,0,0],"pat":[0,0,0],"fall":1.0,"draw":0.5},
	"kogot": {"name":"Керамбит","slot":3,"cls":"knife","price":0,"dmg":40.0,"rpm":110,"mag":1,"res":0,"rel":0.0,"range":2.1,"ap":0.85,"speed":1.0,"reward":1500,"len":0.26,"grip":[0.42, 0.5],"fore":[],"mz":0.1,"snd":"knife","auto":true,"pel":1,"spr":[0,0,0,0],"pat":[0,0,0],"fall":1.0,"draw":0.5},
	"ohotnik": {"name":"Охотник","slot":3,"cls":"knife","price":0,"dmg":40.0,"rpm":110,"mag":1,"res":0,"rel":0.0,"range":2.1,"ap":0.85,"speed":1.0,"reward":1500,"len":0.31,"grip":[0.22, 0.5],"fore":[],"mz":0.1,"snd":"knife","auto":true,"pel":1,"spr":[0,0,0,0],"pat":[0,0,0],"fall":1.0,"draw":0.5},
	"tesak": {"name":"Тесак","slot":3,"cls":"knife","price":0,"dmg":40.0,"rpm":110,"mag":1,"res":0,"rel":0.0,"range":2.1,"ap":0.85,"speed":1.0,"reward":1500,"len":0.41,"grip":[0.13, 0.5],"fore":[],"mz":0.1,"snd":"knife","auto":true,"pel":1,"spr":[0,0,0,0],"pat":[0,0,0],"fall":1.0,"draw":0.5},
	"iskra": {"name":"Искра-9","slot":2,"cls":"pistol","price":200,"dmg":27.0,"rpm":400,"mag":20,"res":120,"rel":0.95,"range":80.0,"ap":0.5,"speed":0.97,"reward":300,"len":0.2,"grip":[0.21, 0.5],"fore":[0.3, 0.36],"mz":0.86,"snd":"shot_pistol","auto":false,"pel":1,"spr":[0.45,1.0,5.0,0.25],"pat":[0.5,2.0,0.2],"fall":0.72,"draw":0.6},
	"sokol": {"name":"Сокол-45","slot":2,"cls":"pistol","price":200,"dmg":35.0,"rpm":352,"mag":12,"res":48,"rel":0.95,"range":80.0,"ap":0.52,"speed":0.97,"reward":300,"len":0.2,"grip":[0.2, 0.5],"fore":[0.29, 0.36],"mz":0.86,"snd":"shot_pistol2","auto":false,"pel":1,"spr":[0.3,0.9,5.0,0.35],"pat":[0.7,2.4,0.2],"fall":0.82,"draw":0.6},
	"kobalt": {"name":"Кобальт .50","slot":2,"cls":"pistol","price":700,"dmg":58.0,"rpm":240,"mag":7,"res":35,"rel":0.99,"range":100.0,"ap":0.93,"speed":0.95,"reward":300,"len":0.3,"grip":[0.17, 0.5],"fore":[0.24, 0.38],"mz":0.84,"snd":"shot_deagle","auto":false,"pel":1,"spr":[0.35,2.6,8.0,1.4],"pat":[2.2,5.0,0.5],"fall":0.85,"draw":0.8},
	"osa": {"name":"Оса-9","slot":1,"cls":"smg","price":1250,"dmg":26.0,"rpm":857,"mag":30,"res":120,"rel":0.95,"range":70.0,"ap":0.6,"speed":0.97,"reward":600,"len":0.62,"grip":[0.42, 0.34],"fore":[0.76, 0.6],"mz":0.72,"mag_p":[0.66, 0.25],"snd":"shot_smg","auto":true,"pel":1,"spr":[0.65,0.7,3.0,0.14],"pat":[0.42,4.2,0.7],"fall":0.72,"draw":0.9},
	"ritm": {"name":"Ритм-45","slot":1,"cls":"smg","price":1200,"dmg":35.0,"rpm":666,"mag":25,"res":100,"rel":1.44,"range":70.0,"ap":0.65,"speed":0.93,"reward":600,"len":0.44,"grip":[0.33, 0.62],"fore":[0.78, 0.74],"mz":0.86,"mag_p":[0.34, 0.22],"snd":"shot_smg2","auto":true,"pel":1,"spr":[0.6,0.8,3.5,0.15],"pat":[0.5,4.0,0.6],"fall":0.75,"draw":0.9},
	"molot": {"name":"Молот-12","slot":1,"cls":"shotgun","price":1050,"dmg":26.0,"rpm":68,"mag":8,"res":32,"rel":1.44,"range":32.0,"ap":0.5,"speed":0.9,"reward":900,"len":1.0,"grip":[0.27, 0.62],"fore":[0.7, 0.72],"mz":0.92,"mag_p":[0.5, 0.6],"snd":"shot_shotgun","auto":false,"pel":9,"spr":[2.6,0.6,2.0,0.0],"pat":[3.0,4.0,0.5],"fall":0.45,"draw":0.9},
	"grom": {"name":"Гром-12А","slot":1,"cls":"shotgun","price":2000,"dmg":20.0,"rpm":171,"mag":7,"res":32,"rel":1.53,"range":32.0,"ap":0.8,"speed":0.88,"reward":900,"len":0.95,"grip":[0.3, 0.32],"fore":[0.66, 0.6],"mz":0.88,"mag_p":[0.5, 0.6],"snd":"shot_shotgun","auto":true,"pel":6,"spr":[2.8,0.6,2.0,0.2],"pat":[1.8,4.5,0.7],"fall":0.45,"draw":0.9},
	"bars": {"name":"Барс-74","slot":1,"cls":"rifle","price":1800,"dmg":30.0,"rpm":666,"mag":35,"res":90,"rel":1.35,"range":110.0,"ap":0.77,"speed":0.86,"reward":300,"len":0.93,"grip":[0.31, 0.44],"fore":[0.62, 0.74],"mz":0.8,"mag_p":[0.49, 0.3],"snd":"shot_rifle2","auto":true,"pel":1,"spr":[0.3,3.2,7.0,0.1],"pat":[0.62,6.2,1.3],"fall":0.96,"draw":1.0},
	"varan": {"name":"Варан-47","slot":1,"cls":"rifle","price":2700,"dmg":36.0,"rpm":600,"mag":30,"res":90,"rel":1.12,"range":120.0,"ap":0.775,"speed":0.86,"reward":300,"len":0.88,"grip":[0.3, 0.47],"fore":[0.66, 0.78],"mz":0.72,"mag_p":[0.5, 0.35],"snd":"shot_rifle","auto":true,"pel":1,"spr":[0.27,3.6,8.0,0.12],"pat":[0.8,7.5,1.9],"fall":0.98,"draw":1.0},
	"grifon": {"name":"Грифон М5","slot":1,"cls":"rifle","price":3000,"dmg":33.0,"rpm":666,"mag":30,"res":90,"rel":1.4,"range":120.0,"ap":0.7,"speed":0.9,"reward":300,"len":0.9,"grip":[0.33, 0.35],"fore":[0.66, 0.64],"mz":0.63,"mag_p":[0.49, 0.3],"snd":"shot_rifle3","auto":true,"pel":1,"spr":[0.24,3.2,7.5,0.1],"pat":[0.62,5.8,1.4],"fall":0.97,"draw":1.0},
	"strizh": {"name":"Стриж-7","slot":1,"cls":"sniper","price":1700,"dmg":88.0,"rpm":48,"mag":10,"res":60,"rel":1.67,"range":200.0,"ap":0.85,"speed":0.92,"reward":300,"len":1.12,"grip":[0.27, 0.38],"fore":[0.6, 0.55],"mz":0.76,"mag_p":[0.42, 0.3],"snd":"shot_sniper2","auto":false,"pel":1,"spr":[2.6,1.8,2.0,0.0],"pat":[2.0,2.0,0.2],"fall":0.98,"draw":1.0,"scope":0.05,"zoom":28.0},
	"arktika": {"name":"Арктика .338","slot":1,"cls":"sniper","price":4750,"dmg":115.0,"rpm":41,"mag":5,"res":30,"rel":1.67,"range":200.0,"ap":0.975,"speed":0.8,"reward":100,"len":1.2,"grip":[0.25, 0.33],"fore":[0.57, 0.48],"mz":0.66,"mag_p":[0.4, 0.25],"snd":"shot_sniper","auto":false,"pel":1,"spr":[4.5,4.5,8.0,0.0],"pat":[3.0,3.0,0.3],"fall":0.99,"draw":1.25,"scope":0.03,"zoom":20.0},
	"he": {"name":"Осколочная","slot":4,"cls":"nade","price":300,"speed":0.98,"color":Color(0.25,0.36,0.2)},
	"flash": {"name":"Световая","slot":4,"cls":"nade","price":200,"speed":0.98,"color":Color(0.75,0.78,0.8)},
	"smoke": {"name":"Дымовая","slot":4,"cls":"nade","price":300,"speed":0.98,"color":Color(0.35,0.42,0.5)},
	"fire": {"name":"Зажигательная","slot":4,"cls":"nade","price":500,"speed":0.98,"color":Color(0.75,0.3,0.1)},
}
const ORDER := ["iskra","sokol","kobalt","osa","ritm","molot","grom","bars","varan","grifon","strizh","arktika"]
const KNIVES := ["knife","shtyk","kogot","ohotnik","tesak"]
const NADES := ["he","flash","smoke","fire"]
const RACE := ["osa","ritm","varan","grifon","bars","grom","molot","arktika","strizh","kobalt","sokol","iskra","knife"]
## Кому продаётся: 0 — рейдеры, 1 — щит, нет ключа — всем
const SIDE := {"varan":0,"bars":0,"grifon":1,"osa":1}

const RARITY := ["Обычная","Необычная","Редкая","Эпическая","Легендарная"]
const RCOL := [Color(.62,.72,.82), Color(.3,.62,1.0), Color(.66,.38,1.0), Color(1.0,.32,.62), Color(1.0,.74,.2)]
const RPRICE := [300, 700, 1500, 3200, 7000]
## r — редкость, p — узор, c — три цвета
const SKINS := [
	{"name":"Заводская","r":0},
	{"name":"Дюна","r":0,"p":1,"c":["b89058","8a6438","d8b982"],"m":.1},
	{"name":"Лесник","r":0,"p":1,"c":["4c5c30","26331c","7d7444"],"m":.1},
	{"name":"Асфальт","r":0,"p":7,"c":["4a4f55","9aa1a8","2c3035"],"m":.2},
	{"name":"Стройка","r":0,"p":2,"c":["e0a51c","1c1d20","1c1d20"],"m":.15},
	{"name":"Ледник","r":1,"p":4,"c":["dff4ff","5fb4e6","1c4f8f"],"m":.4},
	{"name":"Кирпич","r":1,"p":3,"c":["a8452c","c9674a","5e2417"],"m":.1},
	{"name":"Топограф","r":1,"p":6,"c":["23463f","9fe3c4","2f6457"],"m":.25},
	{"name":"Карбон","r":1,"p":5,"c":["26282c","d83a2b","15161a"],"m":.5},
	{"name":"Гранат","r":2,"p":7,"c":["7c0d1c","ff5a4d","4a0712"],"m":.6},
	{"name":"Соты","r":2,"p":3,"c":["f0b429","ffd86b","3a2a08"],"m":.35},
	{"name":"Тигр","r":2,"p":2,"c":["e8761e","181310","f7c98a"],"m":.2},
	{"name":"Аметист","r":3,"p":4,"c":["2c1158","8b3ff0","f2a8ff"],"m":.6},
	{"name":"Кислота","r":3,"p":6,"c":["11230f","a6ff2b","1f4a18"],"m":.3,"e":.7},
	{"name":"Неоновый город","r":3,"p":5,"c":["15162e","ff3fa4","1b3a78"],"m":.4,"e":.6},
	{"name":"Золотой запас","r":4,"p":7,"c":["e8b23a","fff0b0","a8740f"],"m":.95},
	{"name":"Северное сияние","r":4,"p":4,"c":["0fe0a0","3a62ff","d23cff"],"m":.55,"e":.45},
]
const CASES := [
	{"name":"Ящик «Базар»","price":250,"odds":[.60,.27,.10,.026,.004],"c":"b0702c"},
	{"name":"Ящик «Прилив»","price":600,"odds":[.30,.42,.20,.065,.015],"c":"2c78b0"},
	{"name":"Ящик «Vanta»","price":1400,"odds":[0.0,.40,.40,.16,.04],"c":"a02ccc"},
]

var _scenes := {}
var _icons := {}

func _ready() -> void:
	for id in D:
		_scenes[id] = load("res://assets/w2/%s.glb" % id)
		var p := "res://assets/icons/%s.png" % id
		if ResourceLoader.exists(p): _icons[id] = load(p)

func icon(id: String) -> Texture2D:
	return _icons.get(id)

static func _bounds(n: Node, x: Transform3D, acc: Array) -> void:
	if n is Node3D: x = x * (n as Node3D).transform
	if n is MeshInstance3D: acc.append(x * (n as MeshInstance3D).mesh.get_aabb())
	for c in n.get_children(): _bounds(c, x, acc)

## Модель в метрах: ствол смотрит в -Z, рукоять в начале координат.
## meta: muzzle, fore (Vector3)
func make_model(id: String, skin := 0) -> Node3D:
	var root := Node3D.new()
	var d: Dictionary = D[id]
	if d.cls == "nade":
		var n: Node3D = _scenes[id].instantiate(); var h := .125 if id != "fire" else .26; n.scale = Vector3.ONE * h; root.add_child(n)
		if id == "fire": n.rotation.x = -PI / 2; n.position.y = .02
		else: n.position.y = -h * .45
		root.set_meta("muzzle", Vector3.ZERO)
		return root
	var inner: Node3D = _scenes[id].instantiate(); inner.rotation.y = PI / 2 if d.cls == "nade" else -PI / 2
	var acc := []
	_bounds(inner, Transform3D(), acc)
	var b: AABB = acc[0]
	for q in acc: b = b.merge(q)
	var k: float = d.len / b.size.x
	var pt := func(fx: float, fy: float) -> Vector3:
		return Vector3(b.position.x + b.size.x * fx, b.position.y + b.size.y * fy, b.get_center().z)
	var g: Vector3 = pt.call(d.grip[0], d.grip[1])
	var rot := Basis(Vector3.UP, PI / 2)
	var h := Node3D.new()
	h.transform = Transform3D(rot.scaled(Vector3.ONE * k), rot * (-g * k))
	h.add_child(inner)
	root.add_child(h)
	var conv := func(p: Vector3) -> Vector3: return rot * ((p - g) * k)
	root.set_meta("muzzle", conv.call(pt.call(1.0, d.mz)))
	if d.has("mag_p"): root.set_meta("mag", conv.call(pt.call(d.mag_p[0], d.mag_p[1])))
	root.set_meta("top", conv.call(pt.call(.5, 1.0)).y)
	if d.fore.size() > 0: root.set_meta("fore", conv.call(pt.call(d.fore[0], d.fore[1])))
	var mn := inner.find_child("mag", true, false)
	if mn: root.set_meta("magn", mn); mn.set_meta("p0", mn.position)
	if skin > 0: _apply_skin(inner, skin, k)
	return root

## Сдвиг магазина во время перезарядки: off — в осях оружия
func move_mag(g: Node3D, off: Vector3, vis_: bool) -> void:
	if not g.has_meta("magn"): return
	var m: Node3D = g.get_meta("magn"); m.visible = vis_; var b := g.global_basis.inverse() * m.get_parent_node_3d().global_basis; m.position = m.get_meta("p0") + b.inverse() * off

var _sh: Shader
func skin_mat(i: int, k: float, src: BaseMaterial3D) -> ShaderMaterial:
	if _sh == null: _sh = load("res://assets/skin.gdshader")
	var s: Dictionary = SKINS[i]; var m := ShaderMaterial.new(); m.shader = _sh
	m.set_shader_parameter("ca", Color(s.c[0])); m.set_shader_parameter("cb", Color(s.c[1])); m.set_shader_parameter("cc", Color(s.c[2]))
	if src: m.set_shader_parameter("tx", src.albedo_texture); m.set_shader_parameter("tn", src.normal_texture); m.set_shader_parameter("tr", src.roughness_texture)
	m.set_shader_parameter("pat", s.p); m.set_shader_parameter("k", k); m.set_shader_parameter("metal", s.m); m.set_shader_parameter("glow", s.get("e", 0.0)); return m

const PLAIN := ["glass", "lens", "scope", "sight", "bullet", "12ge", "bipod"]
func _apply_skin(n: Node, i: int, k: float) -> void:
	if n is MeshInstance3D:
		for q in n.mesh.get_surface_count():
			var src: BaseMaterial3D = n.mesh.surface_get_material(q)
			if src and PLAIN.any(func(w): return src.resource_name.to_lower().contains(w)): continue
			var sm := skin_mat(i, k, src); sm.set_shader_parameter("by_uv", true); n.set_surface_override_material(q, sm)
	for ch in n.get_children(): _apply_skin(ch, i, k)

func roll(c: int) -> Array:       # [оружие, раскраска]
	var r := randf(); var rar := 0; var acc := 0.0
	for i in 5:
		acc += CASES[c].odds[i]; rar = i
		if r < acc: break
	var pool := []
	for i in range(1, SKINS.size()):
		if SKINS[i].r == rar: pool.append(i)
	var ids: Array = ORDER + KNIVES
	return [ids[randi() % ids.size()], pool[randi() % pool.size()]]

static func no_shadow(n: Node) -> void:
	if n is GeometryInstance3D: (n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children(): no_shadow(c)
