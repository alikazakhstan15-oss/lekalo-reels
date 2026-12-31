"""Скульптор: превращает каркас монстра в цельные органические модели (SDF -> marching cubes -> атлас -> glb).
  python3 tools/sculpt.py rigs.json Orderly
Каждая кость — отдельная закрытая деталь с нахлёстом, поэтому анимация из Rigs.luau работает без изменений."""
import sys, json, os, re, numpy as np, trimesh, xatlas, fast_simplification
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates, distance_transform_edt
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
NAME = sys.argv[2]; D = json.load(open(sys.argv[1]))[NAME]
R = np.random.default_rng(5); VOL = R.standard_normal((48, 48, 48))
from scipy.ndimage import gaussian_filter
VOL = gaussian_filter(VOL, 1.0, mode="wrap"); VOL /= np.abs(VOL).max()
def n3(p, f): return map_coordinates(VOL, (p * f % 48).T, order=1, mode="grid-wrap")
def fbm(p, f, o=3): return sum(n3(p + 17.3 * i, f * 2 ** i) / 2 ** i for i in range(o)) / 1.6
def ridge(p, f): return 1 - np.abs(n3(p, f)) * 3
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
class Prim:
    def __init__(s, q):
        c = np.array(q["cf"]); s.p = c[:3]; s.m = c[3:].reshape(3, 3); s.h = np.array(q["size"]) / 2; s.shape = q["shape"]; s.bone = q["bone"]; s.col = np.array(q["col"]); s.mat = q["mat"]
        mx = s.col.max(); smooth = s.mat == "SmoothPlastic"
        s.kind = "glow" if s.mat == "Neon" else "carve" if smooth and .001 < mx < .18 and np.prod(s.h * 2) > .0012 and re.match(r"head|jaw|sp$|f\d", s.bone) else "hard" if smooth and s.h.max() < .4 or s.mat == "Metal" else "body"
    def sdf(s, P, grow=1.0):
        q = (P - s.p) @ s.m; h = s.h * grow
        if s.shape == "ball":
            if s.kind == "carve": h = h * [1, 1, 1.7]
            k0 = np.sqrt(((q / h) ** 2).sum(1)) + 1e-9; k1 = np.sqrt(((q / h ** 2) ** 2).sum(1)) + 1e-9
            return k0 * (k0 - 1) / k1
        if s.shape == "cyl":
            d = np.stack([np.hypot(q[:, 1], q[:, 2]) - h[1], np.abs(q[:, 0]) - h[0]], 1)
        else: d = np.abs(q) - h
        r = min(.03, h.min() * .5); d = d + r
        return np.minimum(d.max(1), 0) + np.sqrt((np.maximum(d, 0) ** 2).sum(1)) - r
P = [Prim(q) for q in D["prims"]]
bones = {k: np.array(v["cf"]) for k, v in D["bones"].items()}
def group(b):
    m = re.match(r"([al]\d*[LR]?)(\d)$", b)
    if m and NAME != "Zero": return m.group(1)
    if m: return m.group(1)
    if re.match(r"[shf]\d", b) and NAME in ("Draught", "Weeper") and b != "sp": return b
    if b in ("back", "keys"): return b
    if b in ("head", "jaw"): return "face"
    return "torso"
SK = {"Fabric": .22, "Plaster": .16, "SmoothPlastic": .1, "Wood": .035, "Metal": .02, "Leather": .1}
def disp(X, mat, hair=False):
    """мелкий рельеф материала: >0 — наружу"""
    if hair: return .05 * ridge(X * [1, .07, 1], 14) - .02
    if mat == "Fabric":
        w = X + .35 * np.stack([n3(X, 1.3), n3(X + 9, 1.3), n3(X + 5, 1.3)], 1)
        return .075 * ridge(w * [1, .22, 1], 2.6) + .03 * ridge(w * [1, .5, 1] + 3, 6) - .06 + .012 * n3(X, 22)
    if mat in ("Plaster", "SmoothPlastic"):
        return .035 * ridge(X * [.6, 1.5, .6], 4.5) + .02 * ridge(X + 4, 9) - .035 + .014 * n3(X, 20)
    if mat == "Wood": return -.03 * (ridge(X * [1, .12, 1], 7) > .93) + .006 * n3(X * [1, .1, 1], 24)
    return .004 * n3(X, 20)
hairy = lambda q: NAME == "Weeper" and q.col.max() < .1 and q.mat == "Fabric"
def field(G, X, detail=True, want=False):
    body = [q for q in G if q.kind == "body"]; d = np.full(len(X), 9.); col = np.zeros((len(X), 3)); W = np.full(len(X), 1e-9); dd = np.zeros(len(X))
    for q in body:
        s = q.sdf(X); k = SK.get(q.mat, .05) * (.35 if hairy(q) else 1) * min(1, max(q.h.min() * 3, .15)); d = smin(d, s, k)
        w = np.exp(-np.clip(s, -.2, 4) * 26); W += w; col += w[:, None] * q.col
        if detail: dd += w * (disp(X, q.mat, hairy(q)))
    rel = dd / W; col /= W[:, None]
    if body and detail: d = d - rel * np.clip(min(1.0, np.median([q.h.min() for q in body]) * 2.2), .25, 1)
    shade = np.clip(.62 + rel * 7, .16, 1.12)
    for q in G:
        if q.kind == "carve":
            s = q.sdf(X); k = .1 if q.h.min() > .06 else .02; d = -smin(-d, s, k)
            t = np.clip(1 - s / (.28 if q.h.min() > .06 else .05), 0, 1) ** 1.5; col = col * (1 - t[:, None]) + q.col * .35 * t[:, None]
            veins = np.clip(1 - s / .5, 0, 1) * (ridge(X, 7) > .86); col = col * (1 - .6 * veins[:, None])
    for q in G:
        if q.kind == "hard":
            s = q.sdf(X); t = np.clip(1 - s / .025, 0, 1)
            col = col * (1 - t[:, None]) + (q.col * (.75 + .35 * n3(X, 14))[:, None]) * t[:, None]; shade = shade * (1 - t) + .9 * t
            d = smin(d, s, .015)
    if not want: return d
    g = fbm(X, 1.6) * .5 + .5; spots = np.clip(fbm(X + 31, 3.2) * 2.4 - .35, 0, 1)
    c = col * shade[:, None] * (.62 + .5 * g)[:, None]
    c = c * (1 - .55 * spots[:, None]) + np.array([.13, .085, .055]) * .55 * spots[:, None]
    return d, np.clip(c, 0, 1)
G = {}
for q in P: G.setdefault(group(q.bone), []).append(q)
BUDGET = {"Orderly": 20000, "Weeper": 18000, "Manikin": 16000, "Draught": 26000, "Zero": 24000}[NAME]
meshes, area = {}, {}
for b in bones:
    own = [q for q in P if q.bone == b and q.kind in ("body", "hard")]
    if not own: continue
    grp = G[group(b)]
    lo = np.min([q.p - (np.abs(q.m) @ q.h) for q in own], 0) - .22; hi = np.max([q.p + (np.abs(q.m) @ q.h) for q in own], 0) + .22
    face = b in ("head", "jaw"); n = 96 if face else 74 if b[0] in "ch" or b.startswith("sp") else 50
    step = (hi - lo).max() / n; shp = np.ceil((hi - lo) / step).astype(int) + 1
    X = lo + np.stack(np.meshgrid(*[np.arange(k) for k in shp], indexing="ij"), -1).reshape(-1, 3) * step
    near = np.full(len(X), 9.)
    for q in own: near = np.minimum(near, q.sdf(X))
    d = np.full(len(X), .5); m = near < .5; d[m] = np.maximum(field(grp, X[m]), near[m] - .11)
    v, f, _, _ = marching_cubes(d.reshape(shp), 0, spacing=(step,) * 3); v = v + lo
    if len(f) < 8: continue
    f = f[:, ::-1]; t = trimesh.Trimesh(v, f, process=True)
    parts = [c for c in t.split(only_watertight=False) if len(c.faces) > 12]; t = trimesh.util.concatenate(parts) if parts else t
    if t.volume < 0: t.invert()
    meshes[b] = t; area[b] = t.area * (3 if face else 1)
tot = sum(area.values())
at = xatlas.Atlas(); keys = list(meshes)
for b in keys:
    t = meshes[b]; goal = int(np.clip(BUDGET * area[b] / tot, 60, 9000))
    if len(t.faces) > goal:
        v, f = fast_simplification.simplify(t.vertices.astype(np.float32), t.faces.astype(np.int32), target_count=goal); t = trimesh.Trimesh(v, f, process=True); meshes[b] = t
    at.add_mesh(t.vertices.astype(np.float32), t.faces.astype(np.uint32), t.vertex_normals.astype(np.float32))
co = xatlas.ChartOptions(); co.max_iterations = 1; po = xatlas.PackOptions(); po.resolution = 1024; po.padding = 3; po.bilinear = True
at.generate(co, po); N = 1024
img = np.zeros((N, N, 3)); hit = np.zeros((N, N), bool); scene = trimesh.Scene(); out = []
from collections import defaultdict
uvs = {}
for i, b in enumerate(keys):
    vm, idx, uv = at[i]
    if at.atlas_count > 1: print("ВНИМАНИЕ: атласов", at.atlas_count)
    v = np.asarray(meshes[b].vertices)[vm]; uvs[b] = (vm, idx, uv)
    px = uv * N - .5; T = px[idx]; lo = np.floor(T.min(1)).astype(int) - 1; sz = (np.ceil(T.max(1)).astype(int) + 2 - lo)
    S = sz.max(1); pts, pix = [], []
    for s in np.unique(np.minimum(S, 400)):  # растеризация пачками по размеру треугольника
        sel = np.where(np.minimum(S, 400) == s)[0]; gx, gy = np.meshgrid(np.arange(s), np.arange(s)); g = np.stack([gx.ravel(), gy.ravel()], 1)
        A, B, C = T[sel, 0], T[sel, 1], T[sel, 2]; q = lo[sel][:, None] + g[None]
        den = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1]); den = np.where(np.abs(den) < 1e-9, 1e-9, den)[:, None]
        w0 = ((B[:, 1] - C[:, 1])[:, None] * (q[..., 0] - C[:, :1]) + (C[:, 0] - B[:, 0])[:, None] * (q[..., 1] - C[:, 1:])) / den
        w1 = ((C[:, 1] - A[:, 1])[:, None] * (q[..., 0] - C[:, :1]) + (A[:, 0] - C[:, 0])[:, None] * (q[..., 1] - C[:, 1:])) / den; w2 = 1 - w0 - w1
        ok = (np.minimum(np.minimum(w0, w1), w2) > -.02) & (q >= 0).all(-1) & (q < N).all(-1); a, k = np.where(ok)
        V = v[idx[sel]]; pts.append(w0[a, k][:, None] * V[a, 0] + w1[a, k][:, None] * V[a, 1] + w2[a, k][:, None] * V[a, 2]); pix.append(q[a, k])
    pts, pix = np.concatenate(pts), np.concatenate(pix); _, c = field(G[group(b)], pts, True, True)
    img[pix[:, 1], pix[:, 0]] = c; hit[pix[:, 1], pix[:, 0]] = True
ij = distance_transform_edt(~hit, return_distances=False, return_indices=True); img = img[ij[0], ij[1]]
tex = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)[::-1])
mat = trimesh.visual.material.PBRMaterial(name=NAME, baseColorTexture=tex, metallicFactor=0., roughnessFactor=.62)
tri = 0
for b in keys:
    vm, idx, uv = uvs[b]; c = bones[b]; m = c[3:].reshape(3, 3); v = (np.asarray(meshes[b].vertices)[vm] - c[:3]) @ m; lo, hi = v.min(0), v.max(0); mid = (lo + hi) / 2
    nrm = np.asarray(meshes[b].vertex_normals)[vm] @ m
    t = trimesh.Trimesh(v - mid, idx, vertex_normals=nrm, process=False, visual=trimesh.visual.TextureVisuals(uv=uv, material=mat)); tri += len(idx)
    scene.add_geometry(t, node_name=b, geom_name=b, transform=trimesh.transformations.translation_matrix(mid + c[:3]))
    out.append(f"\t\t{b} = {{ " + ", ".join(f"{x:.4f}" for x in (*mid, *(hi - lo))) + " },")
os.makedirs(f"{ROOT}/models", exist_ok=True); scene.export(f"{ROOT}/models/{NAME}.glb")
open(f"{ROOT}/models/{NAME}.txt", "w").write(f"\t{NAME} = {{\n" + "\n".join(out) + "\n\t},\n")
print(NAME, "деталей", len(keys), "треугольников", tri, os.path.getsize(f"{ROOT}/models/{NAME}.glb") // 1024, "КБ")
