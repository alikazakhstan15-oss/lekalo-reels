class_name Stage
## Свет, небо, вода и сцены полигона и меню.
const SKY := """shader_type sky;
uniform vec3 top = vec3(0.32,0.52,0.66);
uniform vec3 low = vec3(0.90,0.84,0.72);
uniform vec3 cloud = vec3(0.97,0.94,0.87);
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
	if (EYEDIR.y<0.0) c = mix(low,vec3(0.25,0.44,0.52),clamp(-EYEDIR.y*6.0,0.0,1.0));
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
	ALBEDO = mix(texture(tex,w.xz*0.125+s*0.5).rgb,vec3(0.82,0.80,0.71),far*far);
}"""

static func light(parent: Node3D, early := false) -> DirectionalLight3D:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sh := Shader.new()
	sh.code = SKY
	var sm := ShaderMaterial.new()
	sm.shader = sh
	if early:
		sm.set_shader_parameter("top", Vector3(0.42, 0.60, 0.70))
		sm.set_shader_parameter("low", Vector3(0.97, 0.86, 0.70))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccad2")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	we.add_to_group("env")
	parent.add_child(we)
	Settings.apply_env(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe4b8")
	sun.light_energy = 0.62
	sun.rotation_degrees = Vector3(-38, -38, 0) if early else Vector3(-50, 28, 0)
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

## Полигон: игрок в (0,0,0) смотрит на север, плитка в 9 блоках.
static func make_range() -> VoxelMap:
	var m := VoxelMap.new()
	m.init_grid(Vector3i(-16, -2, -20), Vector3i(32, 10, 30))
	m.fill(Vector3i(-16, -2, -20), Vector3i(15, -1, 9), Mats.PAVING)
	m.paint(Vector3i(-3, -1, -2), Vector3i(2, -1, 2), Mats.TILE_STEP)
	m.fill(Vector3i(-16, 0, -20), Vector3i(-14, 4, 9), Mats.PLASTER)
	m.fill(Vector3i(13, 0, -20), Vector3i(15, 4, 9), Mats.PLASTER)
	m.fill(Vector3i(-16, 0, 7), Vector3i(15, 3, 9), Mats.PLASTER)
	m.paint(Vector3i(-16, 0, -20), Vector3i(15, 0, 9), Mats.SANDSTONE)
	m.fill(Vector3i(-16, 0, -20), Vector3i(15, 0, -19), Mats.CONCRETE)
	m.fill(Vector3i(-16, 5, 7), Vector3i(15, 5, 9), Mats.ROOF)
	m.fill(Vector3i(-4, 0, -10), Vector3i(3, 4, -10), Mats.TILE_STEP)           # размеченная стена
	m.fill(Vector3i(-5, 0, -10), Vector3i(-5, 5, -10), Mats.SANDSTONE)
	m.fill(Vector3i(4, 0, -10), Vector3i(4, 5, -10), Mats.SANDSTONE)
	m.fill(Vector3i(-5, 5, -10), Vector3i(4, 5, -10), Mats.SANDSTONE)
	m.fill(Vector3i(-13, 0, -14), Vector3i(-6, 3, -14), Mats.PLASTER)
	m.fill(Vector3i(5, 0, -16), Vector3i(12, 2, -16), Mats.PLANKS)
	m.detail(Vector3(5, 0, -11.2), Vector3(8, 0.4, 0.2), Mats.DARK)
	m.detail(Vector3(-9, 0, -3), Vector3(2, 1.25, 1), Mats.PLANKS, true)
	m.detail(Vector3(6, 0, -4), Vector3(1, 1.25, 1), Mats.PLANKS, true)
	m.detail(Vector3(7, 0, -4), Vector3(1, 2.0, 1), Mats.PLANKS, true)
	m.detail(Vector3(9, 0, 2), Vector3(2, 0.5, 3), Mats.SANDSTONE, true)          # ступени и низкая балка
	m.detail(Vector3(11, 0, 2), Vector3(2, 1.0, 3), Mats.SANDSTONE, true)
	m.detail(Vector3(-13, 1.45, 1), Vector3(4, 0.4, 2), Mats.PLANKS, true)
	m.detail(Vector3(-9.3, 0, 1), Vector3(0.3, 1.45, 0.3), Mats.PLANKS, true)
	m.detail(Vector3(-9.3, 0, 2.7), Vector3(0.3, 1.45, 0.3), Mats.PLANKS, true)
	m.detail(Vector3(-13.5, 3.1, -6), Vector3(5.5, 0.12, 5), Mats.CLOTH)
	m.detail(Vector3(-8.1, 0, -6), Vector3(0.12, 3.1, 0.12), Mats.PLANKS)
	m.detail(Vector3(-8.1, 0, -1.2), Vector3(0.12, 3.1, 0.12), Mats.PLANKS)
	m.build()
	light(m)
	water(m, Vector3(0, -1.4, -120), Vector2(300, 200))
	return m

## Живая сцена меню: угол двора, навес, кран и полоска моря.
static func make_menu() -> VoxelMap:
	var m := VoxelMap.new()
	m.init_grid(Vector3i(-14, -2, -16), Vector3i(30, 12, 24))
	m.fill(Vector3i(-14, -2, -10), Vector3i(15, -1, 7), Mats.PAVING)
	m.fill(Vector3i(-14, 0, -6), Vector3i(-1, 6, -4), Mats.PLASTER)
	m.paint(Vector3i(-14, 0, -6), Vector3i(-1, 0, -4), Mats.TILE_STEP)
	m.fill(Vector3i(-14, 7, -6), Vector3i(-1, 7, -3), Mats.ROOF)
	m.fill(Vector3i(0, 0, -10), Vector3i(15, 0, -10), Mats.CONCRETE)
	m.fill(Vector3i(9, 0, -9), Vector3i(12, 2, -8), Mats.METAL)
	m.fill(Vector3i(10, 3, -9), Vector3i(12, 4, -8), Mats.AMBER)
	for w: float in [-4.4, -9.6]:
		m.detail(Vector3(w, 2.0, -3.0), Vector3(0.8, 1.7, 0.1), Mats.METAL)
		m.detail(Vector3(w + 1.9, 2.0, -3.0), Vector3(0.8, 1.7, 0.1), Mats.METAL)
		m.detail(Vector3(w + 0.8, 2.0, -3.0), Vector3(1.1, 1.7, 0.04), Mats.DARK)
		m.detail(Vector3(w - 0.1, 1.84, -3.0), Vector3(2.9, 0.16, 0.25), Mats.SANDSTONE)
	m.detail(Vector3(-6, 4.3, -3.0), Vector3(7, 0.12, 2.6), Mats.CLOTH)
	m.detail(Vector3(-6, 4.0, -0.46), Vector3(7, 0.3, 0.06), Mats.CLOTH)
	m.detail(Vector3(-0.35, 0, -3.0), Vector3(0.3, 6.6, 0.3), Mats.COPPER)
	m.detail(Vector3(3.0, 0, -4), Vector3(1.2, 1.0, 1.2), Mats.PLANKS)
	m.detail(Vector3(3.3, 1.0, -3.8), Vector3(0.8, 0.7, 0.8), Mats.PLANKS)
	m.detail(Vector3(8, 0, -30), Vector3(1.6, 15, 1.6), Mats.AMBER)
	m.detail(Vector3(-3, 14, -29.8), Vector3(24, 1.0, 1.0), Mats.AMBER)
	m.detail(Vector3(18, 12.8, -30), Vector3(2.6, 1.6, 1.4), Mats.CONCRETE)
	m.detail(Vector3(0, 8, -29.4), Vector3(0.14, 6, 0.14), Mats.ROPE)
	m.detail(Vector3(-0.6, 7.2, -29.9), Vector3(1.3, 0.9, 1.1), Mats.DARK)
	m.detail(Vector3(3, -2, -34), Vector3(12, 2.4, 6), Mats.CONCRETE)
	m.build()
	light(m, true)
	water(m, Vector3(0, -1.2, -110), Vector2(360, 200))
	return m
