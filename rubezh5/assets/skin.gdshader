shader_type spatial;
render_mode cull_disabled;
uniform vec3 ca : source_color; uniform vec3 cb : source_color; uniform vec3 cc : source_color;
uniform int pat = 0; uniform float k = 1.0; uniform float metal = 0.3; uniform float glow = 0.0; uniform bool by_uv = false; uniform sampler2D tx : source_color, filter_linear_mipmap; uniform sampler2D tn : hint_normal; uniform sampler2D tr;
varying vec3 p; varying vec3 nn;
float h(vec2 q){ return fract(sin(dot(q, vec2(127.1,311.7))) * 43758.5453); }
float n(vec2 q){ vec2 i=floor(q), f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
void vertex(){ p = VERTEX.zyx * k; nn = NORMAL.zyx; }
void fragment(){
	vec2 u = abs(nn.y) > 0.75 ? p.xz : p.xy; u *= 24.0; if (by_uv) u = UV * 26.0;
	vec3 c = ca;
	if (pat == 1) { float a = n(u*0.75)*0.65 + n(u*1.9+7.0)*0.35; c = a > 0.58 ? cb : (a < 0.4 ? cc : ca); }
	else if (pat == 2) { float s = fract((u.x + u.y*0.9)*0.42 + n(u*0.5)*0.25); c = s > 0.72 ? cb : (s > 0.62 ? cc : ca); }
	else if (pat == 3) { vec2 q = u*1.5; q.x += mod(floor(q.y), 2.0)*0.5; vec2 f = abs(fract(q)-0.5); float e = max(f.x*1.1, f.y); c = e > 0.42 ? cc : (h(floor(q)) > 0.7 ? cb : ca); }
	else if (pat == 4) { float t = clamp((u.x + n(u*1.2)*2.6 + 3.0)/10.0, 0.0, 1.0); if (by_uv) t = 0.5 + 0.5 * sin((u.x + u.y) * 0.45 + n(u * 0.6) * 3.0); c = t < 0.5 ? mix(ca, cb, t*2.0) : mix(cb, cc, t*2.0-1.0); }
	else if (pat == 5) { vec2 q = floor(u*3.2); float t = mod(q.x + q.y, 2.0); c = mix(ca, cc, t); if (abs(u.y - 0.7) < 0.22) c = cb; }
	else if (pat == 6) { float t = fract((n(u*0.55) + 0.5*n(u*1.1))*7.0); c = t > 0.82 ? cb : mix(ca, cc, step(0.5, n(u*0.55))*0.6); }
	else if (pat == 7) { float t = n(u*2.6)*n(u*0.8+3.0); c = t > 0.36 ? cb : (t > 0.31 ? cc : ca); }
	vec3 t0 = texture(tx, UV).rgb; float l = dot(t0, vec3(0.3, 0.6, 0.1)); vec4 o = texture(tr, UV);
	// рельеф и потёртости исходной модели видны сквозь краску; самые тёмные места остаются заводскими
	float g1 = n(UV * 180.0), g2 = n(UV * 420.0 + 9.0); c *= 0.86 + 0.20 * g1 + 0.10 * g2;      // зерно краски
	c = mix(c, vec3(0.62, 0.63, 0.66), smoothstep(0.80, 0.90, n(UV * vec2(34.0, 230.0))) * 0.35);      // царапины до металла
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.74) * 0.86;
	float fac = 1.0 - smoothstep(0.012, 0.045, l);      // чёрные детали остаются заводскими
	float worn = smoothstep(0.42, 0.7, l) * 0.25; ALBEDO = mix(mix(t0, c * clamp(l * 3.2 + 0.10, 0.0, 1.12), 0.94), t0, max(worn, fac));
	METALLIC = fac > 0.5 ? o.b * 0.5 : mix(o.b * 0.5, metal, 0.7); ROUGHNESS = clamp(o.g * 0.75, 0.22, 0.9); SPECULAR = 0.55; NORMAL_MAP = texture(tn, UV).rgb; EMISSION = c * glow * step(0.45, max(c.r, max(c.g, c.b)));
}
