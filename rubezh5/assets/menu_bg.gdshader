shader_type spatial;
// Фон меню: вертикальные штрихи света на мокрой стене и дождь
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float rain = 0.0;
float h(float n) { return fract(sin(n * 91.345) * 47453.545); }
void fragment() {
	vec2 u = UV; float s = 0.0;
	if (rain < 0.5) {
		for (int i = 0; i < 3; i++) {
			float k = 260.0 + float(i) * 240.0; float c = floor(u.x * k); float r = h(c + float(i) * 57.0);
			float y = fract(u.y * (0.6 + r) - TIME * (0.03 + r * 0.06) + r * 7.0); s += pow(r, 4.0) * smoothstep(0.0, 0.5, y) * smoothstep(1.0, 0.6, y);
		}
		float glow = exp(-pow((u.x - 0.47) * 6.0, 2.0)) * 0.5 + exp(-pow((u.x - 0.72) * 9.0, 2.0)) * 0.3; float v = smoothstep(1.0, 0.2, u.y);
		vec3 warm = mix(vec3(0.42, 0.6, 0.85), vec3(1.0, 0.75, 0.5), smoothstep(0.58, 0.72, u.x));
		ALBEDO = warm * (s * (0.10 + glow * 0.7) + glow * 0.13) * v; ALPHA = 1.0;
	} else {
		for (int i = 0; i < 2; i++) {
			float k = 70.0 + float(i) * 60.0; float x = u.x + u.y * 0.03; float c = floor(x * k); float r = h(c + float(i) * 31.0); float fx = abs(fract(x * k) - 0.5);
			float y = fract(u.y * 1.2 - TIME * (1.3 + r) + r * 13.0); s += step(0.72, r) * smoothstep(0.88, 0.99, y) * smoothstep(0.10, 0.0, fx);
		}
		ALBEDO = vec3(0.55, 0.7, 0.9) * s * 0.35; ALPHA = 1.0;
	}
}
