class_name Case3D extends Node3D
## Объёмный оружейный кейс: корпус с рёбрами, стальные углы, защёлки, крышка на петлях, свет внутри.
var lid: Node3D
var latches := []
var glow: OmniLight3D
var core: MeshInstance3D
const S := Vector3(1.6, .56, .74)

static func mat(c: Color, metal := .55, rough := .45, tex := "", em := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metal; m.roughness = rough
	if tex != "": m.normal_enabled = true; m.normal_texture = load("res://assets/tex/%s_n.jpg" % tex); m.normal_scale = .7; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 1.4; m.roughness_texture = load("res://assets/tex/%s_d.jpg" % tex)
	if em > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = em
	return m
func _box(p: Node3D, c: Vector3, s: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = c; mi.rotation = rot; p.add_child(mi); return mi
func _cyl(p: Node3D, c: Vector3, r: float, h: float, m: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = r; b.bottom_radius = r; b.height = h; b.radial_segments = 14; b.material = m; mi.mesh = b; mi.position = c; mi.rotation = rot; p.add_child(mi)
func _ball(p: Node3D, c: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = r; b.height = r * 2; b.radial_segments = 14; b.rings = 7; b.material = m; mi.mesh = b; mi.position = c; p.add_child(mi)
## Коробка со скруглёнными кромками
func _round(p: Node3D, c: Vector3, s: Vector3, r: float, m: Material) -> void:
	var h := s / 2 - Vector3.ONE * r
	_box(p, c, Vector3(s.x, s.y - 2*r, s.z - 2*r), m); _box(p, c, Vector3(s.x - 2*r, s.y, s.z - 2*r), m); _box(p, c, Vector3(s.x - 2*r, s.y - 2*r, s.z), m)
	for a in [-1, 1]:
		for b in [-1, 1]:
			_cyl(p, c + Vector3(a*h.x, 0, b*h.z), r, h.y*2, m); _cyl(p, c + Vector3(0, a*h.y, b*h.z), r, h.x*2, m, Vector3(0,0,PI/2)); _cyl(p, c + Vector3(a*h.x, b*h.y, 0), r, h.z*2, m, Vector3(PI/2,0,0))
			for q in [-1, 1]: _ball(p, c + Vector3(a*h.x, q*h.y, b*h.z), r, m)

func build(i: int) -> Case3D:
	var col := Color(Weapons.CASES[i].c); var main := mat(col.darkened(.25), .35, .55, "dirty_concrete"); var dk := mat(Color(.05,.055,.065), .3, .6, "metal_plate"); var steel := mat(Color(.62,.64,.67), .75, .32, "metal_plate"); var acc := mat(col.lightened(.25), 0.0, .4, "", 1.6)
	var bh := .38; var lh := S.y - bh
	_round(self, Vector3(0, bh/2, 0), Vector3(S.x, bh, S.z), .035, main)
	lid = Node3D.new(); lid.position = Vector3(0, bh, -S.z/2 + .02); add_child(lid); var L := Vector3(0, lh/2, S.z/2 - .02)
	_round(lid, L, Vector3(S.x + .02, lh, S.z + .02), .04, main)
	for z in [-1, 1]:      # рёбра жёсткости
		for k in 5:
			if z == 1 and k == 2: continue
			_round(self, Vector3((k - 2) * .33, bh/2, z * S.z/2), Vector3(.07, bh - .06, .05), .012, dk)
		_box(self, Vector3(0, bh - .012, z * (S.z/2 + .004)), Vector3(S.x - .1, .03, .02), steel)
	_box(lid, Vector3(0, -.002, S.z/2 - .02), Vector3(S.x - .14, .02, S.z - .14), mat(Color(.035,.035,.04), 0, .95)); for k in 4: _box(lid, Vector3((k - 1.5) * .36, -.014, S.z/2 - .02), Vector3(.30, .02, S.z - .2), mat(Color(.055,.055,.065), 0, .95))
	for k in 3: _round(lid, L + Vector3((k - 1) * .5, lh/2, 0), Vector3(.30, .03, S.z - .14), .012, dk)
	for x in [-1, 1]:      # стальные углы и ручки
		for z in [-1, 1]:
			_round(self, Vector3(x * (S.x/2 - .04), .05, z * (S.z/2 - .04)), Vector3(.13, .13, .13), .02, steel); _round(lid, L + Vector3(x * (S.x/2 - .04), lh/2 - .045, z * (S.z/2 - .04)), Vector3(.14, .12, .14), .02, steel)
			for q in [0, 1]: _cyl(self, Vector3(x * (S.x/2 - .07 + q * .045), .085, z * (S.z/2 + .027)), .009, .012, dk, Vector3(PI/2,0,0))
		_box(self, Vector3(x * (S.x/2 + .02), bh * .62, 0), Vector3(.03, .05, .30), steel); _cyl(self, Vector3(x * (S.x/2 + .075), bh * .5, 0), .02, .22, dk, Vector3(PI/2,0,0))
		for z in [-1, 1]: _box(self, Vector3(x * (S.x/2 + .05), bh * .55, z * .115), Vector3(.07, .025, .02), steel)
		var la := Node3D.new(); la.position = Vector3(x * .5, bh + .05, S.z/2 + .035); add_child(la); latches.append(la)      # защёлки
		_round(la, Vector3(0, -.05, 0), Vector3(.13, .17, .035), .012, steel); _box(la, Vector3(0, -.03, .022), Vector3(.07, .05, .015), dk); _cyl(la, Vector3(0, .038, .0), .014, .15, steel, Vector3(0,0,PI/2)); _box(self, Vector3(x * .5, bh - .12, S.z/2 + .012), Vector3(.17, .06, .03), dk)
	_box(self, Vector3(0, .19, S.z/2 + .012), Vector3(.62, .27, .02), dk); _box(self, Vector3(0, .055, S.z/2 + .024), Vector3(.60, .012, .01), acc); _box(self, Vector3(0, .325, S.z/2 + .024), Vector3(.60, .012, .01), acc)
	var q := QuadMesh.new(); q.size = Vector2(.44, .2); var qm := StandardMaterial3D.new(); qm.albedo_texture = Weapons.icon(["varan","grifon","arktika"][i]); qm.albedo_color = col.lightened(.45); qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; qm.emission_enabled = true; qm.emission = col; qm.emission_energy_multiplier = .5; q.material = qm; var qi := MeshInstance3D.new(); qi.mesh = q; qi.position = Vector3(0, .19, S.z/2 + .03); add_child(qi)
	var t := Label3D.new(); t.text = "VANTA"; t.font = UI.head; t.font_size = 120; t.pixel_size = .0014; t.modulate = col.lightened(.55); t.outline_size = 0; t.shaded = true; t.rotation.x = -PI/2; t.position = L + Vector3(0, lh/2 + .021, 0); lid.add_child(t)
	_box(self, Vector3(0, bh - .035, 0), Vector3(S.x - .12, .03, S.z - .12), mat(Color(.03,.03,.035), 0, .9))      # поролон
	core = _box(self, Vector3(0, bh - .012, 0), Vector3(S.x - .22, .012, S.z - .22), mat(col.lightened(.5), 0, .5, "", 3.0)); core.visible = false
	glow = OmniLight3D.new(); glow.light_color = col.lightened(.4); glow.light_energy = 0; glow.omni_range = 3; glow.position.y = bh + .3; add_child(glow)
	return self

func open(col: Color) -> void:
	core.visible = true; glow.light_color = col; (core.mesh.material as StandardMaterial3D).emission = col
	var tw := create_tween(); tw.set_parallel()
	for l in latches: tw.tween_property(l, "rotation:x", -1.9, .22).set_trans(Tween.TRANS_BACK)
	tw.tween_property(lid, "rotation:x", -1.85, .75).set_delay(.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(glow, "light_energy", 5.0, .6).set_delay(.25)

## Готовая сцена для показа внутри интерфейса
static func stage(sz: Vector2i) -> SubViewport:
	var vp := SubViewport.new(); vp.size = sz; vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6,.7,.85); e.ambient_light_energy = .5; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(.5,.58,.7); pm.sky_horizon_color = Color(.95,.95,1); pm.ground_bottom_color = Color(.1,.1,.12); pm.ground_horizon_color = Color(.4,.4,.45); sky.sky_material = pm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	for q in [[Vector3(-.8,.6,0), Color(1,.93,.82), 1.6], [Vector3(-.35,-2.4,0), Color(.45,.65,1), 1.0]]: var s := DirectionalLight3D.new(); s.rotation = q[0]; s.light_color = q[1]; s.light_energy = q[2]; vp.add_child(s)
	var c := Camera3D.new(); c.fov = 30; c.position = Vector3(0, 1.05, 3.3); vp.add_child(c); c.rotation.x = -.235; c.current = true; c.name = "Cam"; return vp
