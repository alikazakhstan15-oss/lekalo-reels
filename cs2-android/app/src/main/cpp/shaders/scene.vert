#version 450
// Куб строится из gl_VertexIndex, вершинного буфера нет - только данные экземпляров.
layout(location=0) in vec4 iCenterSpin;   // xyz центр, w скорость вращения (0 = статичный)
layout(location=1) in vec4 iHalfPhase;    // xyz полуразмеры, w фаза
layout(location=2) in vec4 iColor;        // rgb цвет, a = 1: рисовать сетку
layout(push_constant) uniform PC { mat4 viewProj; vec4 camTime; } pc;
layout(location=0) out vec3 vWorld;
layout(location=1) out vec3 vNormal;
layout(location=2) out flat vec4 vColor;

const vec2 C[6] = vec2[](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
void main() {
    int face = gl_VertexIndex / 6;
    vec2 c = C[gl_VertexIndex % 6];
    float s = (face & 1) == 0 ? 1.0 : -1.0;
    vec3 n, p;
    if (face < 2)      { n = vec3(s,0,0); p = vec3(s, c.x, c.y * s); }
    else if (face < 4) { n = vec3(0,s,0); p = vec3(c.y * s, s, c.x); }
    else               { n = vec3(0,0,s); p = vec3(c.x, c.y * s, s); }
    p *= iHalfPhase.xyz;
    if (iCenterSpin.w != 0.0) {
        float a = iCenterSpin.w * pc.camTime.w + iHalfPhase.w;
        mat2 r = mat2(cos(a), sin(a), -sin(a), cos(a));
        p.xz = r * p.xz; n.xz = r * n.xz;
    }
    vWorld = p + iCenterSpin.xyz;
    vNormal = n;
    vColor = iColor;
    gl_Position = pc.viewProj * vec4(vWorld, 1.0);
}
