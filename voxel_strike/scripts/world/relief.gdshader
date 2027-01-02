shader_type spatial;
// Объёмный блок: взгляд идёт по карте высот, поэтому швы утоплены, кубики выступают и отбрасывают тень.
render_mode specular_disabled;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D relief : hint_default_black, filter_nearest_mipmap, repeat_enable;   // RG — наклон, B — высота
uniform float depth = 0.06;        // глубина рельефа, м
uniform float per_m = 0.25;        // повторов текстуры на метр
global uniform int relief_quality; // 0 — плоско, 1 — только свет, 2 и 3 — глубина
global uniform vec3 relief_sun;    // направление на солнце
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV;
	vec3 n = normalize(wn);
	// те же оси, что у VoxelMap._uv
	vec3 t = abs(n.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = abs(n.y) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	vec2 gx = dFdx(UV), gy = dFdy(UV);
	float shade = 1.0;
	vec3 to_eye = CAMERA_POSITION_WORLD - wp;
	float dist = length(to_eye);
	float reach = relief_quality > 2 ? 20.0 : 12.0;
	float k = clamp((reach - dist) / (reach * 0.35), 0.0, 1.0);
	if (relief_quality > 1 && k > 0.0) {
		vec3 v = to_eye / dist;
		float nv = max(dot(v, n), 0.22);
		vec2 slide = -vec2(dot(v, t), dot(v, b)) / nv * depth * per_m * k;
		int steps = relief_quality > 2 ? 20 : 12;
		float st = 1.0 / float(steps);
		float h = textureGrad(relief, uv, gx, gy).b;
		float z = 1.0;
		vec2 du = slide * st;
		for (int i = 0; i < steps && h < z; i++) {
			z -= st;
			uv += du;
			h = textureGrad(relief, uv, gx, gy).b;
		}
		// тень выступов от солнца
		float nl = dot(relief_sun, n);
		if (nl > 0.05) {
			vec2 ls = vec2(dot(relief_sun, t), dot(relief_sun, b)) / max(nl, 0.3) * depth * per_m * k;
			float occ = 0.0;
			for (int i = 1; i <= 3; i++) {
				float f = float(i) * 0.2;
				occ = max(occ, textureGrad(relief, uv + ls * f, gx, gy).b - h - f);
			}
			shade = 1.0 - clamp(occ * 5.0, 0.0, 0.5) * k;
		}
	}
	vec4 r = textureGrad(relief, uv, gx, gy);
	vec3 c = textureGrad(tex, uv, gx, gy).rgb;
	if (relief_quality > 0) {
		vec2 s = r.rg * 2.0 - 1.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(n + (t * s.x + b * s.y) * 0.9, 0.0)).xyz);
		c *= mix(0.62, 1.14, r.b) * shade;
	}
	ALBEDO = c * pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
