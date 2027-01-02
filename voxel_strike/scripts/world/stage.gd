class_name Stage
## Свет, небо, вода и сцены полигона и меню.
const SKY := """shader_type sky;
uniform vec3 top = vec3(0.20,0.44,0.74);
uniform vec3 low = vec3(0.70,0.82,0.90);
uniform vec3 cloud = vec3(0.97,0.97,0.96);
float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*4375.5); }
void sky(){
	float y = clamp(EYEDIR.y,0.0,1.0);
	float q = floor(pow(y,0.6)*18.0)/18.0;
	vec3 c = mix(low,top,q);
	if (EYEDIR.y>0.06){
		vec2 p = EYEDIR.xz/(EYEDIR.y+0.18)*5.0;
		vec2 g = floor(p*vec2(1.0,2.2));
		vec2 b = floor(g/vec2(5.0,2.0));
		if (h(b)>0.66 && h(g+3.0)>0.22) c = mix(c,cloud,0.72*smoothstep(0.06,0.25,EYEDIR.y));
	}
	if (EYEDIR.y<0.0) c = mix(low,vec3(0.20,0.40,0.52),clamp(-EYEDIR.y*6.0,0.0,1.0));
	COLOR = c;
}"""
const WATER := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 s = floor(vec2(TIME*1.6,sin(TIME*0.5)*2.0))/16.0;
	float far = clamp(length(w.xz-CAMERA_POSITION_WORLD.xz)/140.0,0.0,1.0);
	ALBEDO = mix(texture(tex,w.xz*0.125+s*0.5).rgb,vec3(0.55,0.70,0.79),far*far);
}"""

static func light(parent: Node3D) -> DirectionalLight3D:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sh := Shader.new()
	sh.code = SKY
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccad2")
	env.ambient_light_energy = 0.47
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	we.add_to_group("env")
	parent.add_child(we)
	Settings.apply_env(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe9cc")
	sun.light_energy = 0.5
	sun.rotation_degrees = Vector3(-50, 28, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.add_to_group("sun")
	parent.add_child(sun)
	return sun

static func water(parent: Node3D, center: Vector3, size: Vector2) -> void:
	var p := PlaneMesh.new()
	p.size = size
	var sh := Shader.new()
	sh.code = WATER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://assets/textures/water.png"))
	p.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

## Полигон: зал под балками. Игрок в центре на разметке; на севере боты, на юге стена спрея с кнопками.
const SPRAY_Z := 10.0
static func make_range() -> VoxelMap:
	var m := VoxelMap.new()
	m.init_grid(Vector3i(-20, -2, -24), Vector3i(40, 12, 38))
	m.fill(Vector3i(-20, -2, -24), Vector3i(19, -1, 13), Mats.CONCRETE)
	for w: Array in [[-20, -24, -19, 13], [18, -24, 19, 13], [-20, -24, 19, -23], [-20, 10, 19, 13]]:
		m.fill(Vector3i(w[0], 0, w[1]), Vector3i(w[2], 6, w[3]), Mats.CONCRETE)
		m.paint(Vector3i(w[0], 0, w[1]), Vector3i(w[2], 0, w[3]), Mats.DARK)
		m.paint(Vector3i(w[0], 6, w[1]), Vector3i(w[2], 6, w[3]), Mats.DARK)
	for x: int in [-18, 14]:                                 # гофра по бокам
		m.fill(Vector3i(x, 0, -18), Vector3i(x + 3, 2, -17), Mats.METAL if x < 0 else Mats.CORRUGATED)
		m.fill(Vector3i(x, 3, -18), Vector3i(x + 3, 4, -17), Mats.AMBER if x < 0 else Mats.METAL)
	m.fill(Vector3i(-7, 0, 9), Vector3i(6, 6, 9), Mats.DARK)                       # щит спрея
	m.fill(Vector3i(-2, -1, -2), Vector3i(1, -1, 1), Mats.DARK)
	for d: Array in [[-2.1, -2.1, 4.2, 0.1], [-2.1, 2.0, 4.2, 0.1], [-2.1, -2.0, 0.1, 4.0], [2.0, -2.0, 0.1, 4.0]]: m.detail(Vector3(d[0], 0.0, d[1]), Vector3(d[2], 0.02, d[3]), Mats.AMBER)
	for z: float in [-5.0, -10.0, -15.0, -20.0]: m.detail(Vector3(-17.9, 0.0, z), Vector3(35.8, 0.015, 0.08), Mats.AMBER)
	for z: float in [-20.0, -13.0, -6.0, 1.0, 8.0]:           # фермы и колонны
		m.detail(Vector3(-20, 6.9, z), Vector3(40, 0.5, 0.5), Mats.DARK)
		m.detail(Vector3(-20, 8.2, z + 0.1), Vector3(40, 0.3, 0.3), Mats.DARK)
		for i in 13: m.detail(Vector3(-18.6 + i * 3.0, 7.4, z + 0.15), Vector3(0.2, 0.9, 0.2), Mats.DARK)
		for x: float in [-18.05, 17.65]: m.detail(Vector3(x, 0, z), Vector3(0.4, 7, 0.5), Mats.DARK)
	for x: float in [-12.0, -4.0, 4.0, 12.0]: m.detail(Vector3(x - 0.2, 8.5, -24), Vector3(0.4, 0.3, 38), Mats.DARK)
	for x: float in [-20.0, 9.0]: m.detail(Vector3(x, 8.8, -24), Vector3(11, 0.15, 38), Mats.CORRUGATED)
	for c: Array in [[-17.6, 4.5, 1.2], [-17.6, 6.0, 1.0], [16.3, 4.0, 1.3], [16.4, 5.6, 1.1], [-15.9, -16.0, 1.2], [13.0, -18.0, 1.2]]: m.detail(Vector3(c[0], 0, c[1]), Vector3(c[2], c[2], c[2]), Mats.CRATE, true)
	m.build()
	light(m)
	return m
