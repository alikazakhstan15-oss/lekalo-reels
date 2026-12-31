"""Mesh2Motion (CC0) .glb -> .json: мировые повороты костей по кадрам. python3 tools/m2m.py папка_glb assets/src_anim/m2m клипы..."""
import json, struct, sys, numpy as np
CT = {5126: '<f4', 5121: 'u1', 5123: '<u2', 5122: '<i2', 5120: 'i1'}; NC = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}
def qm(q): x, y, z, w = q; return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
def load(f):
    b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); B = b[28+n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = NC[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); x = np.frombuffer(B, CT[a['componentType']], a['count'] * c, o).reshape(-1, c).astype(float)
        return x / {5120: 127, 5122: 32767, 5121: 255, 5123: 65535}[a['componentType']] if a.get('normalized') else x
    an = j['animations'][0]; ch = {}
    for c in an['channels']: s = an['samplers'][c['sampler']]; ch[(c['target']['node'], c['target']['path'])] = (acc(s['input'])[:, 0], acc(s['output']), s.get('interpolation', 'LINEAR'))
    return j['nodes'], ch
def pose(N, ch, t):
    def val(i, p, d):
        k = (i, p)
        if k not in ch: return np.array(N[i].get(p, d), float)
        T, V, m = ch[k]
        if m == 'CUBICSPLINE': V = V[1::3]
        a = np.clip(np.searchsorted(T, t, 'right') - 1, 0, len(T) - 1); b = min(a + 1, len(T) - 1); u = 0 if a == b or m == 'STEP' else np.clip((t - T[a]) / (T[b] - T[a]), 0, 1); x, y = V[a], V[b]
        if p == 'rotation' and x @ y < 0: y = -y
        r = x * (1 - u) + y * u; return r / np.linalg.norm(r) if p == 'rotation' else r
    ks = {c for q in N for c in q.get('children', [])}; G = {}
    def go(i, R, o):
        r = R @ qm(val(i, 'rotation', [0, 0, 0, 1])); p = o + R @ val(i, 'translation', [0, 0, 0]); G[N[i]['name']] = (r, p)
        for c in N[i].get('children', []): go(c, r, p)
    for i in range(len(N)):
        if i not in ks: go(i, np.eye(3), np.zeros(3))
    return G
if __name__ == '__main__':
    src, dst = sys.argv[1:3]; N, ch = load(src + '/rest-pose.glb'); R = pose(N, ch, 0); fl = lambda m: [round(float(x), 5) for x in np.ravel(m)]
    for a in sys.argv[3:]:
        N, ch = load('%s/%s.glb' % (src, a)); end = max(c[0][-1] for c in ch.values()); fr = [pose(N, ch, i / 30) for i in range(int(end * 30) + 1)]
        json.dump({'rest': {k: fl(v[0]) + fl(v[1]) for k, v in R.items()}, 'frames': [{k: fl(v[0]) for k, v in f.items() if 'leaf' not in k} for f in fr], 'hip': [fl(f['pelvis'][1]) for f in fr], 'kids': {q['name']: [N[c]['name'] for c in q.get('children', [])] for q in N}}, open('%s/%s.json' % (dst, a), 'w')); print(a, len(fr), R['pelvis'][1].round(3), R['hand_l'][1].round(3))
