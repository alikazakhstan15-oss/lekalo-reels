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
	m.fill(Vector3i(5, 0, -16), Vector3i(12, 2, -16), Mats.CORRUGATED)
	m.detail(Vector3(5, 0, -11.2), Vector3(8, 0.4, 0.2), Mats.DARK)
	m.detail(Vector3(-9, 0, -3), Vector3(2, 1.25, 1), Mats.CRATE, true)
	m.detail(Vector3(6, 0, -4), Vector3(1, 1.25, 1), Mats.CRATE, true)
	m.detail(Vector3(7, 0, -4), Vector3(1, 2.0, 1), Mats.CRATE, true)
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
