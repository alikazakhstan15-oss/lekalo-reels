#version 450
layout(push_constant) uniform PC { mat4 viewProj; vec4 camTime; } pc;
layout(location=0) in vec3 vWorld;
layout(location=1) in vec3 vNormal;
layout(location=2) in flat vec4 vColor;
layout(location=0) out vec4 oColor;
void main() {
    vec3 n = normalize(vNormal);
    vec3 an = abs(n);
    vec2 uv = an.y > 0.5 ? vWorld.xz : (an.x > 0.5 ? vWorld.zy : vWorld.xy);
    vec3 col = vColor.rgb;
    if (vColor.a > 0.5) {                       // метровая сетка со сглаживанием
        vec2 w = max(fwidth(uv), vec2(1e-4));
        vec2 g = abs(fract(uv - 0.5) - 0.5) / w;
        float line = 1.0 - min(min(g.x, g.y), 1.0);
        line *= 1.0 - smoothstep(0.2, 0.7, max(w.x, w.y));
        col *= 1.0 - 0.35 * line;
    }
    float sun = max(dot(n, normalize(vec3(0.45, 0.8, 0.3))), 0.0);
    col *= mix(vec3(0.30,0.33,0.40), vec3(0.52,0.55,0.60), n.y * 0.5 + 0.5) + vec3(0.75,0.70,0.60) * sun;
    float d = distance(vWorld, pc.camTime.xyz);
    oColor = vec4(mix(col, vec3(0.55,0.65,0.75), 1.0 - exp(-d * 0.008)), 1.0);
}
