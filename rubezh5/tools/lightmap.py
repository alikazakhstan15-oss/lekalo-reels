"""Просчёт мягкого света карты: небо, два отражения солнца, лампы. python3 tools/lightmap.py dune  (нужны numpy, pillow, embreex)"""
import sys, json, numpy as np, time
from multiprocessing import Pool
from PIL import Image
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
id = sys.argv[1]; ND = int(sys.argv[2]) if len(sys.argv) > 2 else 192; B = 'build/lm/' + id; J = json.load(open(B + '.json')); raw = np.fromfile(B + '.bin', '<f4'); F = raw[:J['nf']].reshape(-1, 23); G = raw[J['nf']:]
P = F[:, :12].reshape(-1, 4, 3); N = np.nan_to_num(F[:, 12:15]); N[np.linalg.norm(N, axis=1) < .5] = [0, 1, 0]; XY = F[:, 19:23].astype(int); W, H = J['size']; sun = -np.array(J['sun']); sunc = np.array(J['sunc']); amb = np.array(J['amb'])
def mean(t):
    if not t: return np.array([1., 1, 1])
    a = np.asarray(Image.open('assets/tex/%s_d.jpg' % t).convert('RGB').resize((64, 64))) / 255.; return (a ** 2.2).mean((0, 1))
TM = np.array([mean(t) for t in J['tex']]); ALB = np.clip(F[:, 15:18] * TM[F[:, 18].astype(int)], .02, .75)
# сетка: 2 треугольника на развёртку, дальше предметы
T = [P[:, [0, 1, 2]], P[:, [0, 2, 3]]]; tri = np.stack(T, 1).reshape(-1, 3, 3); no = len(tri); o = 0; pt = []; pc = []
for off, nv, ni, hy in J['props']:
    v = G[off:off + nv * 3].reshape(-1, 3); m = G[off + nv * 3:off + nv * 3 + ni * 12].reshape(-1, 3, 4)
    for q in m: x = v @ q[:, :3].T + q[:, 3]; pt.append(x.reshape(-1, 3, 3)); lo, hi = x.min(0), x.max(0); c0, my = (lo + hi) / 2, (lo[1] + hi[1]) / 2; pc += [[c0[0], hi[1] + .12, c0[2]], [lo[0] - .15, my, c0[2]], [hi[0] + .15, my, c0[2]], [c0[0], my, lo[2] - .15], [c0[0], my, hi[2] + .15]]
alltri = np.concatenate([tri] + pt).astype(np.float32); pc = np.array(pc).reshape(-1, 3); S = None
def scene():
    global S
    if S is None: S = rs.EmbreeScene(); TriangleMesh(S, alltri.astype(np.float32))
    return S
# точки карты света
cx = []
for i, (x, y, w, h) in enumerate(XY):
    v, u = np.mgrid[0:h, 0:w]; cx.append(np.stack([np.full(w * h, i), x + u.ravel(), y + v.ravel(), u.ravel() / max(w - 1, 1), v.ravel() / max(h - 1, 1)], 1))
cx = np.concatenate(cx); CI = cx[:, 0].astype(int); u, v = cx[:, 3:4], cx[:, 4:5]; p = P[CI]
X = (p[:, 0] * (1 - u) + p[:, 1] * u) * (1 - v) + (p[:, 3] * (1 - u) + p[:, 2] * u) * v; NN = N[CI]
cen = P[CI].mean(1); X = X + (cen - X) / (np.linalg.norm(cen - X, axis=1, keepdims=True) + 1e-6) * .045      # чуть внутрь грани, чтобы угол не попадал в соседнюю стену
k = (np.arange(ND) + .5) / ND; a = np.arange(ND) * 2.399963; r = np.sqrt(k); LOC = np.stack([r * np.cos(a), r * np.sin(a), np.sqrt(1 - k)], 1)
def basis(n): h = np.where(np.abs(n[:, 1:2]) < .9, [[0, 1., 0]], [[1., 0, 0]]); t = np.cross(n, h); t /= np.linalg.norm(t, axis=1, keepdims=True); return t, np.cross(n, t)
def sky(d): h = np.clip(d[:, 1:2], 0, 1); return amb * 1.75 * np.where(d[:, 1:2] < -.02, .35, 1) * (np.array([1.12, 1.03, .92]) * (1 - h) + np.array([.90, 1.0, 1.16]) * h)
E1 = None
def shade(o, d, q):
    """свет, приходящий по лучам: небо или освещённая солнцем поверхность"""
    out = sky(d); hit = q['primID'] >= 0; ix = np.nonzero(hit)[0]
    if len(ix) == 0: return out
    pr = q['primID'][ix]; hp = o[ix] + d[ix] * q['tfar'][ix, None]; w = pr < no; ch = np.where(w, pr // 2, 0); e = alltri[pr]; n = np.where(w[:, None], N[ch], np.cross(e[:, 1] - e[:, 0], e[:, 2] - e[:, 0])); n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); back = (n * d[ix]).sum(1) > 0; n[back] *= -1
    al = np.where(w[:, None], ALB[ch], [[.28, .23, .17]]); nl = np.clip(n @ sun, 0, 1); L = np.zeros((len(ix), 3)); s = np.nonzero(nl > .01)[0]
    if len(s): vis = scene().run((hp[s] + n[s] * .02).astype(np.float32), np.broadcast_to(sun, (len(s), 3)).astype(np.float32).copy(), query='OCCLUDED') < 0; L[s] = sunc * (nl[s] * vis)[:, None]
    if E1 is not None:
        x, y, cw, chh = XY[ch].T; q0 = P[ch]; ab = q0[:, 1] - q0[:, 0]; ae = q0[:, 3] - q0[:, 0]; z = hp - q0[:, 0]; uu = np.clip((z * ab).sum(1) / ((ab * ab).sum(1) + 1e-9), 0, 1); vv = np.clip((z * ae).sum(1) / ((ae * ae).sum(1) + 1e-9), 0, 1); L += np.where(w[:, None], E1[(y + (vv * (chh - 1)).round()).astype(int), (x + (uu * (cw - 1)).round()).astype(int)], amb * .6)
    out[ix] = al * L; out[ix[back & w]] = 0; return out
LA = np.array(J['lamps']).reshape(-1, 3); LC = np.array([1.0, .80, .55]) * 2.6
def lamps(x, n):
    out = np.zeros((len(x), 3))
    for l in LA:
        dv = l - x; d2 = (dv * dv).sum(1); m = np.nonzero((d2 < 81) & ((dv * n).sum(1) > 0))[0]
        if len(m) == 0: continue
        dd = np.sqrt(d2[m]); dr = dv[m] / dd[:, None]; oc = scene().run((x[m] + n[m] * .02).astype(np.float32), dr.astype(np.float32), dists=(dd - .12).clip(.01).astype(np.float32), query='OCCLUDED') >= 0; out[m] += LC * ((dr * n[m]).sum(1) * (~oc) * np.clip(1 - d2[m] / 81, 0, 1) / (.9 + d2[m] * .55))[:, None]
    return out
def work(rg):
    x, n = X[rg[0]:rg[1]], NN[rg[0]:rg[1]]; t, b = basis(n); acc = np.zeros((len(x), 3)); o = (x + n * .02).astype(np.float32)
    for l in LOC: d = (t * l[0] + b * l[1] + n * l[2]).astype(np.float32); acc += shade(o, d, scene().run(o, d, output=1))
    return acc / len(LOC) + (lamps(x, n) if len(LA) else 0)
def probe(_):
    if len(pc) == 0: return np.zeros((0, 3))
    acc = np.zeros((len(pc), 3)); o = pc.astype(np.float32)
    for l in LOC: d = np.broadcast_to([l[0], l[2], l[1]], o.shape).astype(np.float32).copy(); acc += shade(o, d, scene().run(o, d, output=1))
    return acc / len(LOC) + (lamps(pc, np.broadcast_to([0, 1., 0], pc.shape)) if len(LA) else 0)
if __name__ == '__main__':
    t0 = time.time(); cs = 40000; jobs = [(i, min(i + cs, len(X))) for i in range(0, len(X), cs)]; print(id, 'точек', len(X), 'треугольников', len(alltri), (W, H), flush=True); full = LOC
    for ps in range(2):
        LOC = full if ps else full[::3]
        with Pool(int(sys.argv[3]) if len(sys.argv) > 3 else 4) as po: E = np.concatenate(po.map(work, jobs, 1)); pv = po.apply(probe, (0,)) if ps else None
        im = np.zeros((H, W, 3)); im[cx[:, 2].astype(int), cx[:, 1].astype(int)] = E; E1 = im; print('проход', ps + 1, round(time.time() - t0), 'с', E.mean(0).round(3), flush=True)
    for (x, y, w, h) in XY:      # кайма в один пиксель, чтобы не было швов
        im[y - 1, x:x + w] = im[y, x:x + w]; im[y + h, x:x + w] = im[y + h - 1, x:x + w]; im[y - 1:y + h + 1, x - 1] = im[y - 1:y + h + 1, x]; im[y - 1:y + h + 1, x + w] = im[y - 1:y + h + 1, x + w - 1]
    # чуть светлее, чтобы в тени было видно противника
    out = np.ones((H, W, 4), np.float16); out[..., :3] = np.clip(im * 1.22 + amb * .10, 0, 60); out.tofile(B + '.raw'); pv = pv.reshape(-1, 5, 3); pv = np.take_along_axis(pv, np.argsort(-pv.sum(2), 1)[:, :3, None], 1).mean(1); np.clip(pv / (amb * .95) * 1.12 + .05, .5, 1.25).astype('<f4').tofile(B + '.pc')
    Image.fromarray((np.clip(im / 1.2, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(B + '.png'); print('готово', round(time.time() - t0), 'с')
