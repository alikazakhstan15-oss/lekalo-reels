"""Builds the balaclava fighter in Blender from scratch.
Run: python3 build.py [outdir]   (needs `pip install bpy`), or  blender -b -P build.py
Shapes are laid out in reference-picture pixels (6x crop, body axis at px=540) and
un-projected through a camera fitted to that picture, so the front silhouette matches."""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 and not sys.argv[1].startswith('-') else os.getcwd()
os.makedirs(OUT, exist_ok=True)
TS = float(os.environ.get('TEXSCALE', 1))      # <1 = quick preview textures
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = bpy.data.collections.new('Fighter'); scene.collection.children.link(col)

# ------------------------------------------------------------------ camera fit
D, H = 5.0, 2.0
a_toe, a_top = math.atan2(H, D-.2), math.atan2(H-1.82, D)
def _solve():
    lo, hi = a_top, a_toe
    for _ in range(60):
        p = (lo+hi)/2
        r = math.tan(a_toe-p)/math.tan(p-a_top)      # want 690/730
        if r > 690/730: lo = p
        else: hi = p
    return p, 690/math.tan(a_toe-p)
PITCH, F = _solve()
CAM = np.array([0, -D, H])
FW = np.array([0, math.cos(PITCH), -math.sin(PITCH)]); UP = np.array([0, math.sin(PITCH), math.cos(PITCH)])
def ray(px, py): return FW + np.array([1, 0, 0])*(px-540)/F + UP*(780-py)/F
def un(px, py, y=0.):
    d = ray(px, py); return CAM + d*((y+D)/d[1])
def proj(P):
    r = P-CAM; w = r@FW
    return 540+F*r[..., 0]/w, 780-F*(r@UP)/w
def m(px): return px*D/F          # pixels -> metres near the body

# ------------------------------------------------------------------ noise
_rng = np.random.default_rng(7); _L = _rng.random((64, 64, 64))
def vn(P, s=1., o=0):
    q = P*np.asarray(s, float)+o*7.31+100; i = np.floor(q).astype(int); f = q-i; f = f*f*(3-2*f); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1-f[..., 0])*(f[..., 1] if b else 1-f[..., 1])*(f[..., 2] if c else 1-f[..., 2])
                r = r+w*_L[(i[..., 0]+a) % 64, (i[..., 1]+b) % 64, (i[..., 2]+c) % 64]
    return r*2-1
def fbm(P, s, n=4, o=0): return sum(vn(P, np.asarray(s, float)*2**k, o+k)/2**k for k in range(n))/1.6
def ridge(P, s, o=0): return 1-np.abs(vn(P, s, o))*2
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def bump(x, c, w): return np.exp(-((x-c)/w)**2)
def lerp(a, b, t): return np.asarray(a, float)+(np.asarray(b, float)-np.asarray(a, float))*np.asarray(t)[..., None]

# ------------------------------------------------------------------ interpolation
def resample(K, n):
    """monotone-ish Hermite interpolation through key rows, spaced by first-3-column distance"""
    K = np.asarray(K, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(K[:, :3], axis=0), axis=1)+1e-6)]
    h = np.diff(s); dl = np.diff(K, axis=0)/h[:, None]; M = np.zeros_like(K); M[0] = dl[0]; M[-1] = dl[-1]
    for i in range(1, len(K)-1):
        a, b = dl[i-1], dl[i]; ok = a*b > 0; w1 = 2*h[i]+h[i-1]; w2 = h[i]+2*h[i-1]
        with np.errstate(all='ignore'): v = (w1+w2)/(w1/a+w2/b)
        M[i] = np.where(ok, v, 0)
    t = np.linspace(0, s[-1], n); i = np.clip(np.searchsorted(s, t, 'right')-1, 0, len(h)-1)
    u = ((t-s[i])/h[i])[:, None]; hh = h[i][:, None]
    return (2*u**3-3*u**2+1)*K[i]+(u**3-2*u**2+u)*hh*M[i]+(3*u**2-2*u**3)*K[i+1]+(u**3-u**2)*hh*M[i+1]
def spow(v, e): return np.sign(v)*np.abs(v)**e

def loft(keys, n=60, c=64, horizontal=False):
    """keys: centre xyz, half width, half depth, superellipse exponent. Returns grid (n,c,3); col 0 faces back"""
    R = resample(keys, n); th = np.linspace(0, 2*np.pi, c, endpoint=False)
    C = R[:, :3]; T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    if horizontal: T = np.tile([0, 0, -1.], (n, 1))
    Yd = np.array([0, 1., 0])-T*T[:, 1:2]; Yd /= np.linalg.norm(Yd, axis=1)[:, None]; W = np.cross(Yd, T)
    e = 2/R[:, 5:6]
    return C[:, None]+W[:, None]*(R[:, 3:4]*spow(np.sin(th), e))[..., None]+Yd[:, None]*(R[:, 4:5]*spow(np.cos(th), e))[..., None]

def gnormal(G, closed=True):
    du = (np.roll(G, -1, 1)-np.roll(G, 1, 1)) if closed else np.gradient(G, axis=1)
    N = np.cross(np.gradient(G, axis=0), du); N /= np.linalg.norm(N, axis=-1)[..., None]+1e-12
    return N
def outward(G, closed=True):
    N = gnormal(G, closed); c = G.mean(1, keepdims=True) if closed else np.array([0, .03, 0])*[1, 1, 0]+G*[0, 0, 1]
    return N if (N*(G-c)).sum() > 0 else -N

# ------------------------------------------------------------------ mesh + textures
def mkimage(name, rgb, data=False):
    h, w = rgb.shape[:2]; im = bpy.data.images.new(name, w, h, alpha=False)
    if data: im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(np.dstack([np.clip(rgb, 0, 1), np.ones((h, w))]).astype(np.float32).ravel())
    im.file_format = 'PNG'; im.pack(); return im
def material(name, colr, hgt=None, texel=(1, 1), rough=.85, sheen=0., metal=0., sss=0.):
    if not sss: g_ = colr.mean(-1, keepdims=True); colr = (g_+(colr-g_)*.86)*.86      # overall faded, dusty grade
    mt = bpy.data.materials.new(name); mt.use_nodes = True; nt = mt.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Metallic'].default_value = metal; b.inputs['Roughness'].default_value = rough
    b.inputs['Specular IOR Level'].default_value = .3
    if sheen: b.inputs['Sheen Weight'].default_value = sheen; b.inputs['Sheen Roughness'].default_value = .6
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (.01, .004, .002); b.inputs['Subsurface Scale'].default_value = 1
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = mkimage(name+'_color', colr); t.location = (-600, 300)
    nt.links.new(t.outputs[0], b.inputs['Base Color'])
    if hgt is not None:
        gx = np.gradient(hgt, axis=1)/texel[0]; gy = np.gradient(hgt, axis=0)/texel[1]
        N = np.dstack([-gx, -gy, np.ones_like(gx)]); N /= np.linalg.norm(N, axis=2)[..., None]
        t2 = nt.nodes.new('ShaderNodeTexImage'); t2.image = mkimage(name+'_normal', N*.5+.5, True); t2.location = (-600, -50)
        nm = nt.nodes.new('ShaderNodeNormalMap'); nm.location = (-280, -50)
        nt.links.new(t2.outputs[0], nm.inputs['Color']); nt.links.new(nm.outputs[0], b.inputs['Normal'])
    return mt
def addobj(name, V, faces, uvs=None, mats=()):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(V).reshape(-1, 3).tolist(), [], faces)
    if uvs is not None: me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uvs, np.float32).ravel())
    for x in mats: me.materials.append(x)
    me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.update()
    ob = bpy.data.objects.new(name, me); col.objects.link(ob); return ob
def activate(ob):
    for o in bpy.context.selected_objects: o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
def apply(ob):
    activate(ob)
    for x in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=x.name)
def orient(ob):
    activate(ob); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')

def posmap(G, w, h, closed):
    R, C = G.shape[:2]; Q = np.concatenate([G, G[:, :1]], 1) if closed else G; cc = Q.shape[1]-1
    v = (np.arange(h)+.5)/h*(R-1); u = (np.arange(w)+.5)/w*cc
    i = np.minimum(v.astype(int), R-2); j = np.minimum(u.astype(int), cc-1); fv = (v-i)[:, None, None]; fu = (u-j)[None, :, None]
    return (Q[i][:, j]*(1-fu)+Q[i][:, j+1]*fu)*(1-fv)+(Q[i+1][:, j]*(1-fu)+Q[i+1][:, j+1]*fu)*fv

def grid(name, G, paint=None, tex=(512, 512), closed=True, mat=None, cap=(False, False), skip=None, mirror=False, **kw):
    """grid -> object; paint(P,u,v) returns (rgb, height_metres|None)"""
    R, C = G.shape[:2]; cc = C if closed else C-1; Fs, uv = [], []
    for i in range(R-1):
        for j in range(cc):
            if skip and skip(i, j): continue
            k = (j+1) % C
            Fs.append((i*C+j, i*C+k, (i+1)*C+k, (i+1)*C+j))
            uv += [(j/cc, i/(R-1)), ((j+1)/cc, i/(R-1)), ((j+1)/cc, (i+1)/(R-1)), (j/cc, (i+1)/(R-1))]
    for on, i in ((cap[0], 0), (cap[1], R-1)):
        if on: Fs.append(tuple(i*C+j for j in range(C))); uv += [(j/C, i/(R-1)) for j in range(C)]
    if paint:
        w, h = (max(int(k*TS), 16) for k in tex); P = posmap(G, w, h, closed); U, V = np.meshgrid((np.arange(w)+.5)/w, (np.arange(h)+.5)/h)
        rgb, ht = paint(P, U, V)
        tx = (np.linalg.norm(np.diff(P, axis=1), axis=2).mean(1, keepdims=True)+1e-5, np.linalg.norm(np.diff(P, axis=0), axis=2).mean()+1e-5)
        mat = material(name, rgb, ht, tx, **kw)
    ob = addobj(name, G, Fs, uv, [mat] if mat else []); orient(ob)
    if mirror: return ob, mirrored(ob)
    return ob
def mirrored(ob):
    me = ob.data.copy(); me.transform(__import__('mathutils').Matrix.Scale(-1, 4, (1, 0, 0))); me.flip_normals()
    n = ob.name.replace('_R', '_L'); me.name = n; o = bpy.data.objects.new(n, me); col.objects.link(o); return o

# ------------------------------------------------------------------ palettes (sRGB)
c8 = lambda *a: np.array(a)/255.
PANT, PANT2 = c8(98, 100, 82), c8(92, 98, 89)
MASK = c8(84, 92, 58); VEST = c8(184, 190, 166); VDARK = c8(98, 108, 80); PIPE = c8(214, 214, 176); STRAP = c8(172, 174, 122); SBUCK = c8(138, 148, 136)
SKIN = c8(216, 174, 136); GLOVE = c8(74, 80, 84); TAN = c8(200, 176, 132); OLIVE = c8(92, 90, 46); BELT = c8(66, 76, 62)
def weave(U, V, nu, nv, a=.00012): return a*(np.sin(U*nu*2*np.pi)*np.sin(V*nv*2*np.pi))
def worn(P, base, amp=.10, o=0):
    n = fbm(P, 9, 4, o); f = fbm(P, 70, 3, o+5)
    return base*(1+amp*n+amp*.45*f)[..., None]

# ================================================================== TORSO / SHIRT
def tk(py, hw, hd, n, y=.03, dy=None):
    c = un(540, py, y); return [0, y, c[2], m(hw), hd, n]
torso = loft([tk(255, 50, .062, 2, .045), tk(278, 62, .07, 2, .045), tk(290, 88, .078, 2.1, .042), tk(302, 122, .092, 2.3, .038), tk(325, 143, .108, 2.6, .032), tk(370, 146, .122, 2.7, .025),
              tk(450, 143, .13, 2.7, .02), tk(560, 139, .127, 2.6, .02), tk(650, 137, .122, 2.5, .02), tk(700, 139, .122, 2.5, .022), tk(735, 141, .123, 2.5, .024)], 90, 128, True)
hull = BVHTree.FromPolygons(torso.reshape(-1, 3).tolist(), [(i*128+j, i*128+(j+1) % 128, (i+1)*128+(j+1) % 128, (i+1)*128+j) for i in range(89) for j in range(128)])
def plaid(P, a, b, s=.021):
    """a,b: metric cloth coordinates"""
    ca = c8(206, 188, 174); cb = c8(134, 104, 98); cl = c8(228, 214, 200)
    wob = .004*vn(P, 14); a = a+wob; b = b+wob
    sa = ss(-.15, .15, np.sin(a*2*np.pi/s/2)); sb = ss(-.15, .15, np.sin(b*2*np.pi/s/2))
    r = lerp(ca, cb, np.clip(.27*sa+.27*sb+.42*np.clip(fbm(P, 17, 3, 77)+.12, 0, 1), 0, 1))
    la = bump((a/s+.25) % 1, .5, .07); lb = bump((b/s+.25) % 1, .5, .07)
    r = lerp(r, cl, np.clip(.4*la+.4*lb, 0, .6))
    return worn(P, r*1.07, .11)
def p_torso(P, U, V):
    th = (U*2*np.pi); r = plaid(P, th*.14, P[..., 2]); px, py = proj(P)
    front = P[..., 1] < 0
    r = np.where((front & (abs(px-540) < 1.6))[..., None], r*.6, r)
    d = .0025*np.clip(ridge(P, (9, 9, 38), 2), 0, 1)*ss(640, 660, py)
    return r*(1-.18*np.clip(ridge(P, (9, 9, 38), 2), 0, 1)*ss(640, 660, py))[..., None], d+weave(U, V, 300, 200)
N = outward(torso); px, py = proj(torso)
torso_g = torso+N*(.005*fbm(torso, (12, 12, 34), 3)*ss(640, 665, py)+.006*bump(py, 664, 9))[..., None]
grid('Shirt_Body', torso_g, p_torso, (1024, 1024), sheen=.2)

# ---- arm axis (image-left arm), then mirrored
def ak(px, py, y, hw, hd, n=2): return [*un(px, py, y), m(hw), hd, n]
sleeve = loft([ak(452, 338, .032, 30, .055), ak(425, 346, .03, 47, .072), ak(395, 366, .03, 57, .08), ak(366, 398, .03, 58, .079), ak(340, 440, .03, 56, .074), ak(315, 482, .028, 52, .068), ak(299, 509, .026, 49, .065)], 110, 96)
T = np.gradient(sleeve.mean(1), axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
N = outward(sleeve); t = np.linspace(0, 1, 110)[:, None]
arm_s = np.cumsum(np.r_[0, np.linalg.norm(np.diff(sleeve.mean(1), axis=0), axis=1)])
def sleeve_fold(P): return ridge(P, (17, 12, 17), 3)*.6+ridge(P+.3, (30, 20, 24), 5)*.4
sleeve = sleeve+N*((.0085*sleeve_fold(sleeve)*ss(.12, .5, t)+.004*np.sin(t*46+3*vn(sleeve, 9))*ss(.5, .9, t)))[..., None]
def p_sleeve(P, U, V):
    f = sleeve_fold(P); r = plaid(P, U*.46, V*.3); r = r*(1+.24*np.clip(f, -1, 1)*ss(.1, .4, V)-.05)[..., None]
    r = np.where((abs(V-.27) < .004)[..., None], r*.75, r)
    return r, weave(U, V, 220, 150)+.0012*vn(P, 60)
grid('Shirt_Sleeve_R', sleeve, p_sleeve, (1024, 768), mirror=True, sheen=.2)
# rolled cuff: thick doughnut-like layered roll
cu = loft([ak(306, 498, .027, 47, .063), ak(306.5, 497, .027, 53, .07), ak(303, 503, .027, 57, .074), ak(297, 512, .026, 57, .074), ak(291, 522, .025, 56, .072), ak(285, 532, .024, 53, .069), ak(281, 538, .024, 48, .063), ak(284, 533, .024, 40, .05), ak(290, 522, .025, 36, .046)], 64, 96)
N = outward(cu[4:50]); tt = np.linspace(0, 1, 64)[:, None]; full = np.zeros_like(cu); full[4:50] = N
ang = np.linspace(0, 2*np.pi, 96, endpoint=False)[None]
w = ss(.08, .25, tt)*(1-ss(.66, .8, tt))
cu = cu+full*(w*(.006*ridge(cu, (26, 22, 26), 9)-.0065*(bump(tt, .36+.03*np.sin(ang*2+1), .03)+bump(tt, .56+.03*np.sin(ang*3), .03))))[..., None]
def p_cuff(P, U, V):
    f = ridge(P, (26, 22, 26), 9); r = plaid(P, U*.5, V*.16+.01, .022)*1.04
    return r*(1+.15*f-.35*(bump(V, .36+.03*np.sin(U*4*np.pi+1), .02)+bump(V, .56+.03*np.sin(U*6*np.pi), .02)))[..., None], weave(U, V, 220, 60)+.001*vn(P, 70)
grid('Shirt_RolledCuff_R', cu, p_cuff, (1024, 384), mirror=True, sheen=.2)
# forearm
fore = loft([ak(306, 496, .026, 40, .05), ak(286, 527, .024, 42, .052), ak(270, 553, .02, 43, .052), ak(248, 584, .012, 40.5, .049), ak(222, 618, .002, 34, .041), ak(196, 651, -.008, 27.5, .032), ak(181, 671, -.014, 24, .027), ak(177, 678, -.015, 21, .024)], 70, 64)
N = outward(fore); fore = fore+N*(.0022*fbm(fore, (14, 14, 14), 2))[..., None]
def p_fore(P, U, V):
    n = fbm(P, 16, 4); r = lerp(SKIN, c8(196, 136, 104), np.clip(.35+.5*n, 0, 1)*.5)
    vein = np.clip(ridge(P, (26, 26, 12), 4)-.82, 0, 1)*5; r = lerp(r, c8(170, 140, 120), np.clip(vein, 0, 1)*.18)
    return r*(1+.03*vn(P, 400))[..., None], .0001*vn(P, 700)+.0004*np.clip(vein, 0, 1)
grid('Forearm_R', fore, p_fore, (512, 768), mirror=True, rough=.55, sss=.06)

# ================================================================== GLOVES
A0 = un(181, 671, -.014); A1 = un(121, 846, -.045); a = A1-A0; a /= np.linalg.norm(a)
wd = np.array([1., 0, 0])-a*a[0]; wd /= np.linalg.norm(wd); dp = np.cross(a, wd)      # dp ~ depth axis
if dp[1] > 0: dp = -dp                                                                 # dp towards camera
r_ = math.radians(44); wv = wd*math.cos(r_)+dp*math.sin(r_); nv = dp*math.cos(r_)-wd*math.sin(r_)  # thumb side, back of hand
def tube(pts, c=20, n=24, flat=1.):
    K = resample([[*p, r] for p, r in pts], n); C = K[:, :3]; T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    B = np.cross(T, nv); B /= np.linalg.norm(B, axis=1)[:, None]; Q = np.cross(B, T); th = np.linspace(0, 2*np.pi, c, endpoint=False)
    return C[:, None]+B[:, None]*(K[:, 3:]*np.cos(th))[..., None]+Q[:, None]*(K[:, 3:]*flat*np.sin(th))[..., None]
def hp(l, w, n=0): return A0+a*l+wv*w+nv*n
Vs, Fc = [], []
def addtube(G):
    b = sum(len(v) for v in Vs); R, C = G.shape[:2]; Vs.append(G.reshape(-1, 3))
    Fc.extend((b+i*C+j, b+i*C+(j+1) % C, b+(i+1)*C+(j+1) % C, b+(i+1)*C+j) for i in range(R-1) for j in range(C))
    Fc.append(tuple(b+j for j in range(C))); Fc.append(tuple(b+(R-1)*C+j for j in range(C)))
pk = resample([[*hp(-.016, 0), .031, .031], [*hp(.02, .0), .034, .027], [*hp(.05, .001), .040, .020], [*hp(.085, 0), .044, .017], [*hp(.108, -.002), .041, .013], [*hp(.116, -.003), .034, .008]], 24)
th = np.linspace(0, 2*np.pi, 32, endpoint=False)
addtube(pk[:, None, :3]+wv*(pk[:, 3:4]*np.cos(th))[..., None]+nv*(pk[:, 4:5]*np.sin(th))[..., None])
for w0, L, r, curl in ((.031, .088, .0104, .55), (.0105, .097, .0108, .62), (-.0105, .091, .0103, .72), (-.030, .072, .0092, .85)):
    P0, ang, pts = hp(.088, w0*.9, .001), .12, []
    pts.append((P0, r*1.05)); P_ = hp(.108, w0, .002); pts.append((P_, r*1.12)); spread = w0*2.2
    for frac, dc in ((.46, .32), (.30, .42), (.24, .3)):
        d = a*math.cos(ang)-nv*math.sin(ang)+wv*spread*.9; Pm = P_+d*L*frac*.5; P_ = P_+d*L*frac
        pts += [(Pm, r*.95), (P_, r*(1.0 if frac > .25 else .72))]; ang += dc*curl
    pts.append((P_+d*.004, r*.35)); addtube(tube(pts, n=40))
addtube(tube([(hp(.018, .014, -.004), .017), (hp(.045, .030, -.014), .0175), (hp(.072, .043, -.028), .0145), (hp(.098, .048, -.040), .0125), (hp(.122, .046, -.047), .0112), (hp(.136, .044, -.050), .0078), (hp(.141, .043, -.051), .003)], n=40))
glove = addobj('Glove_R', np.concatenate(Vs), Fc); orient(glove)
q = glove.modifiers.new('r', 'REMESH'); q.mode = 'VOXEL'; q.voxel_size = .0024; q.use_smooth_shade = True
q = glove.modifiers.new('s', 'SMOOTH'); q.iterations = 5; q.factor = .5; apply(glove)

def uvtexture(ob, paint, size=1024, **kw):
    """smart-UV an arbitrary mesh and paint it by rasterised position"""
    size = int(size*TS)
    activate(ob); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.008); bpy.ops.object.mode_set(mode='OBJECT')
    me = ob.data; me.calc_loop_triangles(); nt = len(me.loop_triangles); L = np.zeros(nt*3, int); me.loop_triangles.foreach_get('loops', L)
    uv = np.zeros(len(me.loops)*2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)[L].reshape(-1, 3, 2)*size-.5
    vi = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); co = np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co', co)
    W = co.reshape(-1, 3)[vi[L]].reshape(-1, 3, 3); P = np.zeros((size, size, 3)); M = np.zeros((size, size), bool)
    for t_, w_ in zip(uv, W):
        lo = np.maximum(np.floor(t_.min(0)).astype(int), 0); hi = np.minimum(np.ceil(t_.max(0)).astype(int)+1, size)
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1])); (ax, ay), (bx, by), (cx, cy) = t_
        dn = (by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
        if abs(dn) < 1e-9: continue
        l1 = ((by-cy)*(x-cx)+(cx-bx)*(y-cy))/dn; l2 = ((cy-ay)*(x-cx)+(ax-cx)*(y-cy))/dn; l3 = 1-l1-l2
        k = (l1 > -.05) & (l2 > -.05) & (l3 > -.05)
        P[y[k], x[k]] = l1[k][:, None]*w_[0]+l2[k][:, None]*w_[1]+l3[k][:, None]*w_[2]; M[y[k], x[k]] = True
    for _ in range(6):
        for sh, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            Q, Mq = np.roll(P, sh, ax), np.roll(M, sh, ax); k = Mq & ~M; P[k] = Q[k]; M |= k
    area = np.linalg.norm(np.cross(W[:, 1]-W[:, 0], W[:, 2]-W[:, 0]), axis=1).sum(); e1, e2 = uv[:, 1]-uv[:, 0], uv[:, 2]-uv[:, 0]
    tx = math.sqrt(area/np.abs(e1[:, 0]*e2[:, 1]-e1[:, 1]*e2[:, 0]).sum())
    rgb, ht = paint(P); me.materials.append(material(ob.name, rgb, ht, (tx, tx), **kw))
def p_glove(P):
    l = (P-A0)@a; w = (P-A0)@wv; n = (P-A0)@nv
    c = worn(P, GLOVE, .14); s = 0
    for w0 in (-.02, 0, .021): s = s+bump(w, w0, .0014)*ss(.035, .05, l)*(1-ss(.095, .105, l))*(n > 0)
    k = bump(l, .108, .007)*(n > 0)
    c = c*(1-.35*np.clip(s, 0, 1)+.22*k)[..., None]
    return c, .0008*vn(P, 90)-.0008*np.clip(s, 0, 1)+.0002*vn(P, 600)
uvtexture(glove, p_glove, 1024, rough=.6); mirrored(glove)
cuffg = loft([[*hp(-.010, 0), .029, .031, 2], [*hp(-.009, 0), .0335, .035, 2], [*hp(.0, 0), .0345, .036, 2], [*hp(.012, 0), .035, .0355, 2], [*hp(.022, 0), .033, .031, 2]], 24, 48)
grid('GloveCuff_R', cuffg, lambda P, U, V: (worn(P, GLOVE*.86, .1)*(1-.3*bump(V, .75, .03)-.3*bump(V, .25, .03))[..., None], .0006*np.sin(U*2*np.pi*60)), (512, 128), mirror=True, rough=.65)

# ================================================================== TROUSERS
NA, NB = 72, 40       # outer arc, inner wall columns
def zf(py, y): return un(540, py, y)[2]
# py, outer px, inner px, depth centre, half depth, exponent
LK = [(712, 391, 540, .024, .124, 2.5), (760, 388, 540, .026, .129, 2.5), (830, 384, 540, .03, .133, 2.5), (900, 383, 540, .034, .128, 2.4), (935, 384, 536, .035, .118, 2.3), (965, 385, 535, .034, .110, 2.2), (1010, 387, 533, .03, .102, 2.2),
      (1080, 391, 519, .022, .088, 2.2), (1130, 398, 509, .02, .082, 2.2), (1190, 402, 508, .026, .081, 2.2), (1240, 405, 508, .034, .079, 2.2), (1295, 411, 503, .04, .072, 2.2), (1330, 418, 497, .042, .066, 2.2), (1344, 423, 495, .042, .062, 2.2)]
rows = []
for py_, o, i, y, hd, n in LK:
    P1, P2 = un(o, py_, y), un(i, py_, y); rows.append([0, 0, P1[2], P1[0], P2[0], y, hd, n])
NR = 170; K = resample(rows, NR); pants = np.zeros((NR, NA+NB, 3)); zc = zf(925, .035)
for r, (_, _, z, xo, xi, y, hd, n) in enumerate(K):
    t_ = np.linspace(0, np.pi, NA); s = np.linspace(np.pi, 2*np.pi, NB+2)[1:-1]; cx, hw = (xo+xi)/2, (xi-xo)/2; e = 2/n
    leg = lambda q: np.stack([cx-hw*spow(np.sin(q), e), y-hd*spow(np.cos(q), e), np.full_like(q, z)], -1)
    half = np.stack([xo*spow(np.sin(t_), e), y-hd*spow(np.cos(t_), e), np.full_like(t_, z)], -1)
    wall = np.stack([np.zeros(NB), y+hd*np.linspace(1, -1, NB+2)[1:-1], np.full(NB, z)], -1)
    k = ss(0, .16, zc-z); arc = half*(1-k)+leg(t_)*k; inn = wall*(1-k)+leg(s)*k
    pants[r] = np.concatenate([arc, inn])
rc = int(np.argmin(abs(K[:, 2]-zc)))
N = outward(pants)
# the pelvis half-section has no ring centre of its own; force outward from the body axis
px, py = proj(pants)
def pfold(P, py):
    knee = ss(1000, 1070, py)*(1-ss(1150, 1200, py)); shin = ss(1210, 1290, py)
    f = .007*fbm(P, (9, 9, 7), 3, 11)+.0085*knee*ridge(P, (7, 7, 27), 13)*.8+.0085*shin*ridge(P, (6, 6, 34), 15)
    return f+.0055*(1-ss(800, 900, py))*ridge(P, (24, 14, 9), 17)*ss(765, 790, py)
free = np.ones((NR, NA+NB)); free[:rc+1, NA:] = 0; free[:rc+14, 0] = 0; free[:rc+14, NA-1] = 0
edge = np.minimum(ss(0, .03, abs(pants[..., 0]))+ss(rc, rc+30, np.arange(NR))[:, None], 1)
d = pfold(pants, py)*free*edge; pants = pants+N*d[..., None]*[1, 1, .4]
pants[:, :, 0] = np.where(np.arange(NR)[:, None] <= rc, np.minimum(pants[:, :, 0], 0), np.minimum(pants[:, :, 0], -.002))
def p_pants(P, U, V):
    px, py = proj(P); base = lerp(PANT, PANT2, ss(1130, 1200, py)); r = worn(P, base, .13, 21)
    f = pfold(P, py)/.008; r = r*(1+.22*np.clip(f, -1, 1))[..., None]
    fr = P[..., 1] < .03; xm = abs(P[..., 0])
    arc = 1190-9*np.sin(np.clip((px-400)/108, 0, 1)*np.pi)*-1
    kn = bump(py, arc, 3)*fr; r = lerp(r, c8(150, 156, 142), .6*kn); kn2 = bump(py, arc+7, 4)*fr; r = r*(1-.22*kn2)[..., None]
    side = bump(U, (NA/2)/(NA+NB), .0035); r = r*(1-.3*side)[..., None]
    fly = bump(xm, 0, .002)*(py < 925)+bump(xm, .022, .0014)*fr*(py < 850)*.7; r = r*(1-.35*np.clip(fly, 0, 1))[..., None]
    pk = bump((px-405)-(py-770)*-.35, 28, 2.5)*fr*ss(765, 775, py)*(1-ss(840, 850, py)); r = r*(1-.35*pk)[..., None]
    wear = np.clip(fbm(P, 12, 3, 31), 0, 1)*bump(py, 1090, 60)*fr; r = lerp(r, c8(136, 138, 116), .4*wear)
    hem = bump(V, .975, .004); r = r*(1-.3*hem)[..., None]
    return r, weave(U, V, 260, 520, .00016)-.0012*(kn2+side+np.clip(fly, 0, 1)+pk+hem)+.0008*vn(P, 45)
grid('Trousers_R', pants, p_pants, (1024, 2048), skip=lambda i, j: i < rc and (j >= NA-1), mirror=True, sheen=.15)
tR, tL = bpy.data.objects['Trousers_R'], bpy.data.objects['Trousers_L']
activate(tR); tL.select_set(True); bpy.ops.object.join(); tR.name = 'Trousers'
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004)
bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
tb = BVHTree.FromObject(tR, bpy.context.evaluated_depsgraph_get())

# ================================================================== BOOTS
yaw = math.radians(5); B0 = np.array([un(446, 1340, .04)[0], .045, 0.])
fdir = np.array([-math.sin(yaw), -math.cos(yaw), 0]); fsd = np.array([math.cos(yaw), -math.sin(yaw), 0])
# along-foot s, half width, top z
fk = resample([[-.082, 0, 0, .004, .05], [-.079, 0, 0, .022, .075], [-.066, 0, 0, .035, .105], [-.03, 0, 0, .040, .125], [.03, 0, 0, .042, .118], [.075, 0, 0, .0455, .098], [.12, 0, 0, .051, .080], [.16, 0, 0, .0525, .070], [.19, 0, 0, .047, .060], [.208, 0, 0, .034, .048], [.2155, 0, 0, .014, .036], [.217, 0, 0, .003, .03]], 80)
th = np.linspace(0, 2*np.pi, 64, endpoint=False); boot = np.zeros((80, 64, 3)); ZS = .022
for r, (s, _, _, hw, zt) in enumerate(fk):
    zt = max(zt, ZS+.004); zz = ZS-.006+(zt-ZS+.006)*(.5+.5*spow(np.sin(th), .85)); lat = hw*spow(np.cos(th), .8)*(1-.18*ss(ZS, zt, zz))
    boot[r] = B0+fdir*s+fsd*lat[:, None]+np.array([0, 0, 1.])*zz[:, None]
def flocal(P): q = P-B0; return q@fdir, q@fsd, P[..., 2]
def p_boot(P, U, V):
    s, w, z = flocal(P); r = worn(P, c8(164, 140, 72), .16, 41); light = c8(196, 188, 152)
    toe = ss(.03, .018, z)*0+np.clip(ss(.040, .028, z)+ss(.028, .05, abs(w))*ss(.066, .045, z), 0, 1)
    r = lerp(r, light, .75*toe); cap = bump(s, .135+4*w*w, .0016)+bump(s, .139+4*w*w, .0009); r = r*(1-.35*np.clip(cap, 0, 1))[..., None]
    cr = np.clip(ridge(P, (12, 40, 12), 43)-.5, 0, 1)*bump(s, .1, .03); r = r*(1-.35*cr)[..., None]
    ton = bump(abs(w), .017, .0016)*(z > .06)*ss(-.02, 0, s)*(1-ss(.095, .1, s)); r = r*(1-.45*ton)[..., None]
    return r, .0009*vn(P, 60)-.001*(np.clip(cap, 0, 1)+ton)-.002*cr+.0001*vn(P, 500)
grid('Boot_R', boot, p_boot, (768, 768), cap=(True, True), mirror=True, rough=.6)
sh = loft([[*(B0+[0, -.003, .165]), .036, .043, 2], [*(B0+[0, -.003, .13]), .038, .046, 2], [*(B0+fdir*-.004+[0, 0, .085]), .040, .056, 2.1], [*(B0+fdir*-.005+[0, 0, .05]), .038, .064, 2.1]], 30, 48, True)
grid('BootShaft_R', sh, p_boot, (512, 512), mirror=True, rough=.6)
# laces
lace = material('Laces', np.tile(c8(104, 88, 54), (8, 8, 1)))
for k in range(6):
    s = .012+k*.0155; i = int(np.argmin(abs(fk[:, 0]-s))); hw, zt = fk[i, 3], fk[i, 4]; x = np.linspace(-.019, .019, 14)
    C = np.stack([B0+fdir*(s+.006*xx/.019*(1 if k % 2 else -1))+fsd*xx+np.array([0, 0, zt+.0015-3.2*xx*xx]) for xx in x])
    q = np.linspace(0, 2*np.pi, 8, endpoint=False); G = C[:, None]+(fdir[None]*np.cos(q)[:, None]+np.array([0, 0, 1])*np.sin(q)[:, None])*.0024
    grid(f'BootLace{k}_R', G, mat=lace, cap=(True, True), mirror=True)
# sole
q = np.linspace(0, 2*np.pi, 96, endpoint=False); ks = resample([[f[0], 0, 0, f[3]] for f in fk], 200)
sc = .0675+.156*-np.cos(q); hwq = np.interp(sc, ks[:, 0], ks[:, 3])+.0045; hwq = np.where(np.sin(q) >= 0, 1, -1)*np.minimum(hwq, .40*np.sqrt(np.clip(1-((sc-.0675)/.1565)**2, 0, 1)))
sole = np.stack([B0*[1, 1, 0]+fdir*sc[:, None]+fsd*(hwq*k)[:, None]+np.array([0, 0, z]) for k, z in ((.0, .024), (.5, .025), (.93, .026), (.985, .0245), (1, .021), (1, .012), (1, .005), (.985, .0015), (.95, 0), (.5, 0), (0, 0))])
def p_sole(P, U, V): r = worn(P, c8(150, 146, 122), .12, 51); g = (np.sin(U*2*np.pi*46) > .35)*(P[..., 2] < .010); return r*(1-.45*g-.3*bump(P[..., 2], .0165, .0012))[..., None], None
grid('BootSole_R', sole, p_sole, (1024, 128), mirror=True, rough=.8)

# ================================================================== PATCH TOOLS
def hit(o, d, tree=None):
    d = Vector(d).normalized(); h = (tree or hull).ray_cast(Vector(o), d)
    if h[0] is None:
        o = Vector(o); p = o+d*max((Vector((0, .02, o.z))-o).dot(d), 0); h = (tree or hull).find_nearest(p)
    n = np.array(h[1]); 
    if n@np.array(d) > 0: n = -n
    return np.array(h[0]), n
def smooth(A, it=6):
    for _ in range(it):
        B = np.pad(A, ((1, 1), (1, 1), (0, 0)), 'edge'); A = (B[:-2, 1:-1]+B[2:, 1:-1]+B[1:-1, :-2]+B[1:-1, 2:]+A*4)/8
    return A
def cl(n, k=.75): u = np.linspace(-1, 1, n); u = np.sin(u*np.pi/2)*k+u*(1-k); return (u+1)/2
def patch(xs, top, bot, lo, hi, r=.008, nu=48, nv=48, back=False, tree=None, mod=None):
    """pixel-outline patch dropped on the body along the view ray, pillow thickness lo..hi"""
    u, v = cl(nu), cl(nv); H_ = np.zeros((nv, nu, 3)); Nn = H_.copy()
    for j, uu in enumerate(u):
        x = xs[0]+(xs[1]-xs[0])*uu; t0, b0 = top(x), bot(x)
        for i, vv in enumerate(v):
            y = t0+(b0-t0)*vv
            if back: p = un(x, y, 0.); H_[i, j], Nn[i, j] = hit((p[0], 2, p[2]), (0, -1, 0), tree)
            else: H_[i, j], Nn[i, j] = hit(CAM, ray(x, y), tree)
    Nn = smooth(Nn, 10); Nn /= np.linalg.norm(Nn, axis=2)[..., None]; H_ = smooth(H_, 2)
    du = np.linalg.norm(np.gradient(H_, axis=1), axis=2); dv = np.linalg.norm(np.gradient(H_, axis=0), axis=2); cu_, cv_ = np.cumsum(du, 1), np.cumsum(dv, 0)
    e = np.minimum(np.minimum(cu_-cu_[:, :1], cu_[:, -1:]-cu_), np.minimum(cv_-cv_[:1], cv_[-1:]-cv_)); q = np.clip(e/r, 0, 1)
    th_ = lo+(hi-lo)*np.sqrt(1-(1-q)**2)
    if mod is not None: th_ = th_+mod(H_)*q
    return H_+Nn*th_[..., None]
def pl(*pts): xs, ys = zip(*pts); return lambda x: float(np.interp(x, xs, ys))
def edge_d(U, V): return np.minimum(np.minimum(U, 1-U), np.minimum(V, 1-V))
def cloth(base, amp=.1, o=0, rim=None, rw=.03, nu=160, nv=160, grime=0., extra=None):
    def f(P, U, V):
        c = worn(P, base, amp, o); h = weave(U, V, nu, nv, .00016)+.0008*vn(P, 40, o)
        if rim is not None: k = 1-ss(rw*.75, rw, edge_d(U, V)); c = lerp(c, rim, k*.9)
        if grime: c = c*(1-grime*np.clip(fbm(P, 14, 3, o+3)+.25*(1-ss(0, .12, edge_d(U, V))), 0, 1))[..., None]
        if extra: c, h = extra(P, U, V, c, h)
        return c, h
    return f

# ================================================================== VEST
btop = pl((405, 330), (468, 330), (482, 352), (500, 372), (540, 383), (580, 372), (598, 352), (612, 330), (678, 330)); flat = lambda y: (lambda x: y)
def ex_base(P, U, V, c, h):
    px, py = proj(P); s = np.minimum(abs(px-409), abs(px-675))
    c = lerp(c, PIPE, .85*(1-ss(3, 5, s)))
    tp = np.interp(px, [482, 500, 540, 580, 598], [352, 372, 383, 372, 352]); k = (1-ss(4, 7, abs(py-tp-3)))*(abs(px-540) < 62)
    return lerp(c, PIPE, .9*k), h
grid('Vest_Front', patch((405, 678), btop, flat(622), .004, .02, nu=80, nv=70), cloth(VDARK, .12, 61, grime=.2, extra=ex_base), (1024, 1024), False, sheen=.1)
grid('Vest_Back', patch((405, 678), pl((405, 330), (468, 330), (500, 322), (580, 322), (612, 330), (678, 330)), flat(622), .004, .022, nu=80, nv=70, back=True), cloth(VEST*.88, .12, 62, PIPE*.9, .012, grime=.25), (1024, 1024), False, sheen=.1)
# main chest plate: light panel with chamfered shoulders and scooped neck
ptop = pl((413, 432), (420, 423), (482, 384), (492, 372), (503, 376), (520, 383), (540, 386), (560, 383), (578, 376), (590, 372), (600, 384), (663, 423), (670, 432))
def ex_plate(P, U, V, c, h):
    px, py = proj(P); t = np.interp(px, [413, 420, 482, 492, 540, 590, 600, 663, 670], [432, 423, 384, 372, 386, 372, 384, 423, 432])
    c = lerp(c, PIPE, .8*(1-ss(4, 7, py-t))); c = lerp(c, c8(176, 176, 122), .42*bump(py, 400, 32)*bump(px, 535, 60))
    dk = np.clip(bump(py, 530, 28)*.6+(1-ss(414, 442, px))*.55+ss(648, 674, px)*.55, 0, .8)*ss(400, 450, py); c = lerp(c, VDARK*1.05, dk)
    c = lerp(c, c8(206, 212, 196), .5*bump(px, 545, 62)*bump(py, 465, 45))
    st = bump(py-t, 13, 1.1); return c*(1-.2*st)[..., None], h-.0008*st
plate = patch((413, 670), ptop, flat(541), .018, .034, .012, 84, 64, mod=lambda P: .004*fbm(P, 11, 2, 63))
grid('Vest_ChestPlate', plate, cloth(VEST, .1, 64, grime=.16, extra=ex_plate), (1024, 1024), False, sheen=.1)
grid('Vest_BackPlate', patch((425, 658), pl((425, 420), (470, 372), (610, 372), (658, 420)), flat(541), .018, .034, .012, 60, 50, back=True), cloth(VEST, .1, 65, PIPE, .012, grime=.2), (768, 768), False, sheen=.1)
grid('Vest_NamePatch', patch((455, 500), flat(489), flat(529), .030, .0385, .003, 24, 20), cloth(c8(92, 100, 76), .12, 66, c8(70, 78, 58), .05, 60, 40), (256, 256), False)
# wrap-around bands on radial rays
def band(py0, py1, lo, hi, r, nz=30, nt=256, mod=None, yf=-.13):
    z0, z1 = zf(py0, yf), zf(py1, yf); th_ = np.linspace(0, 2*np.pi, nt, endpoint=False); v = cl(nz); H_ = np.zeros((nz, nt, 3)); Nn = H_.copy()
    for i, vv in enumerate(v):
        z = z0+(z1-z0)*vv
        for j, q in enumerate(th_):
            d = np.array([math.sin(q), math.cos(q), 0]); c = np.array([0, .02, z]); H_[i, j], Nn[i, j] = hit(c+d*1., -d); Nn[i, j][2] *= .2
    for A in (Nn, H_):
        for _ in range(8): A[:] = (np.roll(A, 1, 1)+2*A+np.roll(A, -1, 1))/4
    Nn /= np.linalg.norm(Nn, axis=2)[..., None]; e = np.minimum(v, 1-v)*(z0-z1); q = np.clip(e/r, 0, 1)[:, None]; t_ = lo+(hi-lo)*np.sqrt(1-(1-q)**2)
    if mod: t_ = t_+mod(H_, v[:, None])*q
    return H_+Nn*t_[..., None]
def cmod(P, v):
    px, py = proj(P); f = P[..., 1] < 0; g = bump(px, 500, 5)+bump(px, 597, 4)
    mid = (ss(500, 510, px)*(1-ss(588, 597, px)))
    pf = np.sqrt(np.clip(np.minimum(np.abs(px-500), np.abs(px-597))/55, 0, 1)*(1-mid))
    return np.where(f, -.007*g-.002*mid+.004*pf, .001)+.003*fbm(P, 13, 2, 71)
def ex_cum(P, U, V, c, h):
    px, py = proj(P); f = P[..., 1] < 0; mid = ss(499, 502, px)*(1-ss(595, 598, px))*f
    c = lerp(c, worn(P, c8(136, 148, 134), .08, 72), mid); g = (bump(px, 499, 2.2)*.55+bump(px, 598, 2.6)*.8)*f
    c = c*(1-g)[..., None]; st = bump(np.minimum(V, 1-V), .07, .007); c = c*(1-.2*st-.42*(ss(.80, 1, V)))[..., None]
    return lerp(c, PIPE*.92, .5*(1-ss(.02, .05, V))), h-.001*st
grid('Vest_Cummerbund', band(539, 648, .010, .026, .018, 40, mod=cmod), cloth(c8(168, 176, 154), .11, 73, nu=500, nv=60, grime=.22, extra=ex_cum), (2048, 512), sheen=.1)
grid('Vest_Hem', band(632, 660, .004, .016, .006, 16), cloth(VDARK*.9, .1, 74, nu=500, nv=20), (1024, 128))
# shoulder straps: strip swept over the shoulder in y-z
def strap(x0, x1, a0, a1, lo, hi, r, nu=24, nv=60, dx=.13):
    zc_ = zf(372, 0); yc = .035; H_ = np.zeros((nv, nu, 3)); Nn = H_.copy(); u, v = cl(nu), cl(nv)
    for i, vv in enumerate(v):
        q = math.radians(a0+(a1-a0)*vv); d = np.array([0, -math.cos(q), math.sin(q)])
        for j, uu in enumerate(u):
            px_ = x0+(x1-x0)*uu+16*(1-math.sin(max(q, 0) if q < math.pi/2 else math.pi-q)); o = np.array([m(px_-540), yc, zc_]); H_[i, j], Nn[i, j] = hit(o+d*.8, -d)
    Nn = smooth(Nn, 14); Nn[..., 0] *= .4; Nn /= np.linalg.norm(Nn, axis=2)[..., None]; H_ = smooth(H_, 5)
    W_ = np.cumsum(np.linalg.norm(np.gradient(H_, axis=1), axis=2), 1); L_ = np.cumsum(np.linalg.norm(np.gradient(H_, axis=0), axis=2), 0)
    e = np.minimum(np.minimum(W_-W_[:, :1], W_[:, -1:]-W_), np.minimum(L_-L_[:1], L_[-1:]-L_)); q = np.clip(e/r, 0, 1)
    return H_+Nn*(lo+(hi-lo)*np.sqrt(1-(1-q)**2))[..., None]
def ex_sb(P, U, V, c, h): return lerp(c, PIPE, .9*(1-ss(.055, .085, np.minimum(U, 1-U)))), h
grid('Vest_StrapBase_R', strap(393, 466, -14, 200, .004, .020, .006, 28, 80), cloth(VDARK, .1, 81, extra=ex_sb), (256, 1024), False, mirror=True)
grid('Vest_StrapPad_R', strap(402, 456, 33, 158, .018, .031, .008), cloth(STRAP, .13, 82, STRAP*1.15, .03, 60, 120, grime=.2), (384, 768), False, mirror=True, sheen=.1)
grid('Vest_StrapClip_R', strap(403, 455, 3, 32, .018, .034, .007, 24, 24), cloth(SBUCK, .08, 83, SBUCK*.72, .06, 60, 60), (256, 256), False, mirror=True, rough=.6)

# ================================================================== COLLAR
Cc = un(540, 290, .02); nA = 120; aa = np.linspace(-1, 1, nA)*np.pi; prof = []
for q in aa:                               # q=0 back, +-pi front centre
    f = abs(q)/np.pi; s = math.sin(q); c = math.cos(q); fr = ss(.62, 1, np.array(f)).item()
    base = np.array([.074*s*(1-.05*fr), .046+.074*c-.030*fr, zf(306, -.05)+.022-.066*fr**1.25])
    base[0] = math.copysign(max(abs(base[0]), .003), s if s else 1)
    out = np.array([s*.9, c, 0]); hgt = .046*(1-.62*fr); fall = .038+.022*bump(f, .86, .13)
    tp = base+out*.008+np.array([0, 0, hgt])
    pts = [base-out*.002, base+out*.003+np.array([0, 0, hgt*.55]), tp-np.array([0, 0, .003]), tp+out*.004, tp+out*.010-np.array([0, 0, .004]), tp+out*(.018+.01*fr)-np.array([0, 0, fall*.55]), tp+out*(.027+.012*fr)-np.array([0, 0, fall])]
    prof.append(resample(np.array(pts), 28))
collar = np.array(prof).transpose(1, 0, 2)
def p_collar(P, U, V):
    r = plaid(P, U*.5, V*.09, .022)*1.05; e = np.maximum(ss(.87, .90, V), 1-ss(.006, .012, np.minimum(U, 1-U))); r = lerp(r, c8(232, 222, 200), .8*e)
    return r*(1-.25*bump(V, .82, .008))[..., None], weave(U, V, 240, 50)
co_ = grid('Shirt_Collar', collar, p_collar, (1024, 256), False, sheen=.2)
q = co_.modifiers.new('thick', 'SOLIDIFY'); q.thickness = .002; q.offset = 0

# ================================================================== BELT, BUCKLE, POUCHES
def ex_belt(P, U, V, c, h):
    st = bump(np.minimum(V, 1-V), .12, .012); return c*(1-.25*st)[..., None], h-.0008*st
grid('Belt', band(690, 758, .003, .013, .004, 20), cloth(BELT, .13, 91, nu=600, nv=40, extra=ex_belt), (2048, 256), rough=.7)
loopc = cloth(c8(94, 108, 100), .1, 92, c8(70, 80, 72), .06, 30, 60)
for k, (x0, x1) in enumerate(((410, 434), (442, 464), (468, 488), (596, 616), (621, 641), (649, 671))):
    grid(f'Belt_MagPouch{k}', patch((x0, x1), flat(686), flat(760), .012, .027 if k % 3 != 2 else .02, .006, 18, 26), loopc, (128, 256), False)
def ex_tan(P, U, V, c, h): return lerp(c, c8(150, 118, 78), np.clip(fbm(P, 40, 3, 95), 0, 1)*.6), h
bl, br = lambda x: 0, None
# Y-shaped tan holster plate: rows by columns
btp = pl((490, 690), (505, 688), (525, 694), (540, 703), (555, 694), (576, 688), (591, 690)); bbt = pl((490, 704), (499, 722), (509, 727), (513, 748), (521, 768), (540, 774), (559, 768), (567, 748), (571, 727), (582, 722), (591, 704))
grid('Buckle_Plate', patch((490, 591), btp, bbt, .014, .026, .004, 48, 30), cloth(TAN, .12, 94, c8(222, 202, 158), .035, 80, 60, extra=ex_tan), (512, 384), False, rough=.55)
grid('Buckle_Knot', patch((526, 554), flat(686), flat(708), .018, .031, .009, 20, 16), cloth(c8(128, 74, 58), .1, 96), (128, 128), False)
bc, bn = hit(CAM, ray(540, 766)); bc = bc+bn*.030; bpy.ops.mesh.primitive_torus_add(major_segments=6, minor_segments=14, major_radius=.0265, minor_radius=.0068, location=bc, rotation=Vector((0, 0, 1)).rotation_difference(Vector(bn)).to_euler())
bk = bpy.context.object; bk.name = 'Buckle_Ring'; [cc.objects.unlink(bk) for cc in list(bk.users_collection)]; col.objects.link(bk)
q = bk.modifiers.new('b', 'BEVEL'); q.width = .003; q.segments = 3; q.angle_limit = .9
bk.data.materials.append(material('Buckle_Ring', np.tile(c8(206, 178, 124), (8, 8, 1)), rough=.4, metal=.25)); bpy.ops.object.shade_smooth()
grid('Buckle_Core', patch((522, 558), flat(750), flat(783), .012, .024, .004, 14, 14), cloth(c8(40, 36, 24), .1, 97), (64, 64), False)
# hip pouch (image right) : rounded box, tilted
def box(name, c, half, R, paint, n=4.5, tex=(512, 512), **k):
    a1 = np.linspace(-np.pi/2, np.pi/2, 40); a2 = np.linspace(0, 2*np.pi, 64, endpoint=False); e = 2/n
    S = np.stack([half[0]*spow(np.cos(a1), e)[:, None]*spow(np.sin(a2), e)[None], half[1]*spow(np.cos(a1), e)[:, None]*spow(np.cos(a2), e)[None], half[2]*np.repeat(spow(np.sin(a1), e)[:, None], 64, 1)], -1)
    return grid(name, S@np.asarray(R).T+c, paint, tex, **k)
from mathutils import Euler
RR = np.array(Euler((0, math.radians(-7), math.radians(12))).to_matrix()); pc = un(706, 728, .02)
def p_pouch(P, U, V):
    q = (P-pc)@RR; r = worn(P, OLIVE, .16, 101); ln = np.interp(q[..., 1], [-.07, .07], [.018, .018])
    s = bump(q[..., 2], .012, .0022)+bump(abs(q[..., 1]), .052, .0014)*.6; r = r*(1-.45*np.clip(s, 0, 1))[..., None]
    return r*(1+.12*(q[..., 2] > .012))[..., None], weave(U, V, 160, 120, .0002)+.0015*vn(P, 35)-.0015*s
box('HipPouch', pc, (.032, .062, .092), RR, p_pouch, 3.6, sheen=.1)
fl = pc+RR@np.array([.001, 0, .048]); box('HipPouch_Flap', fl, (.0355, .066, .040), RR, lambda P, U, V: (worn(P, OLIVE*1.1, .15, 102), weave(U, V, 160, 60, .0002)+.001*vn(P, 40)), 4)
box('HipPouch_Snap', pc+RR@np.array([.0, -.0665, .022]), (.0055, .003, .0055), RR, lambda P, U, V: (np.tile(c8(60, 58, 40), (*U.shape, 1)), None), 2.2, (32, 32), rough=.35, metal=.8)
# strap ends on the other hip
for k, (x, y0, y1, yd) in enumerate(((393, 694, 768, .0), (390, 706, 776, .035))):
    P0, P1 = un(x, y0, yd), un(x-9, y1, yd); G = loft([[*P0, .003, .013, 5], [*(P0*.5+P1*.5+[-.003, 0, 0]), .003, .013, 5], [*P1, .003, .012, 5]], 16, 20)
    grid(f'Belt_StrapEnd{k}', G, cloth(VDARK*.9, .1, 103, None, .03, 12, 60), (64, 256), cap=(True, True))
# cargo pockets on the outer thighs
def sidepatch(y0, y1, py0, py1, lo, hi, r, nu=36, nv=36):
    u, v = cl(nu), cl(nv); H_ = np.zeros((nv, nu, 3)); Nn = H_.copy()
    for i, vv in enumerate(v):
        z = zf(py0+(py1-py0)*vv, .03)
        for j, uu in enumerate(u): H_[i, j], Nn[i, j] = hit((-1, y0+(y1-y0)*uu, z), (1, 0, 0), tb)
    Nn = smooth(Nn, 20); Nn /= np.linalg.norm(Nn, axis=2)[..., None]; H_ = smooth(H_, 8)
    a_ = np.cumsum(np.linalg.norm(np.gradient(H_, axis=1), axis=2), 1); b_ = np.cumsum(np.linalg.norm(np.gradient(H_, axis=0), axis=2), 0)
    q = np.clip(np.minimum(np.minimum(a_-a_[:, :1], a_[:, -1:]-a_), np.minimum(b_-b_[:1], b_[-1:]-b_))/r, 0, 1)
    return H_+Nn*(lo+(hi-lo)*np.sqrt(1-(1-q)**2)+.003*fbm(H_, 22, 2, 111)*q)[..., None]
grid('CargoPocket_R', sidepatch(-.035, .095, 1004, 1118, -.002, .012, .012), cloth(PANT, .13, 112, PANT*.75, .022, 160, 160), (512, 512), False, mirror=True)
grid('CargoFlap_R', sidepatch(-.039, .099, 996, 1036, .004, .018, .006), cloth(PANT*1.06, .13, 113, PANT*.78, .035, 160, 50), (512, 256), False, mirror=True)

# ================================================================== HEAD
def hk(py, hw, yf, yb, n): z = zf(py, -.03); return [0, (yf+yb)/2, z, m(hw), (yb-yf)/2, n]
headk = [hk(50, 4, .0, .03, 2), hk(53, 23, -.026, .055, 2), hk(62, 43, -.054, .084, 2), hk(80, 60, -.076, .107, 2.05), hk(105, 71, -.089, .121, 2.1), hk(135, 76, -.095, .124, 2.15), hk(165, 76, -.095, .120, 2.2), hk(195, 73, -.094, .111, 2.2), hk(222, 69, -.092, .101, 2.2), hk(245, 61, -.086, .096, 2.2), hk(262, 55.5, -.070, .095, 2.1), hk(276, 54, -.046, .096, 2), hk(295, 55, -.030, .098, 2), hk(330, 57, -.030, .103, 2)]
def face(G):
    N_ = outward(G); px, py = proj(G); f = ss(.02, -.05, G[..., 1]) if False else 1-ss(-.05, .02, G[..., 1]); dx = abs(px-540)
    d = .021*np.exp(-(dx/9.5)**2)*ss(138, 192, py)*(1-ss(192, 204, py))+.006*np.exp(-(dx/17)**2)*bump(py, 191, 8)        # nose
    d = d+.0075*bump(py, 131, 9)*np.exp(-(dx/42)**4)                                                                      # brow
    d = d-.012*np.exp(-((dx-29)/15)**2-((py-151)/11)**2)                                                                   # sockets
    d = d+.005*np.exp(-((dx-39)/15)**2-((py-180)/15)**2)                                                                   # cheekbones
    d = d+.005*np.exp(-(dx/24)**2)*bump(py, 222, 15)+.007*np.exp(-(dx/19)**2)*bump(py, 249, 10)                            # muzzle, chin
    return G+N_*(d*f)[..., None]
head = face(loft(headk, 200, 192, True))
skin = head-outward(head)*.0048; pxs, pys = proj(skin); ns = outward(skin); dx = abs(pxs-540); ff = skin[..., 1] < -.03
lipc = 224
lip = .0030*np.exp(-(dx/16)**4)*(bump(pys, lipc-6, 4.5)+1.15*bump(pys, lipc+6.5, 5))-.004*np.exp(-(dx/17)**4)*bump(pys, lipc, 1.8)-.0025*np.exp(-(dx/3)**2)*bump(pys, 212, 4)
skin = skin+ns*(lip*ff)[..., None]
def p_skin(P, U, V):
    px, py = proj(P); dx = abs(px-540); fr = P[..., 1] < -.03; r = worn(P, c8(204, 160, 130), .07, 121)
    lp = np.clip(np.exp(-(dx/17)**4)*(bump(py, lipc-5.5, 5)+bump(py, lipc+6, 5.5)), 0, 1)*fr; r = lerp(r, c8(178, 118, 104), .7*lp)
    r = lerp(r, c8(92, 44, 38), np.exp(-(dx/18)**4)*bump(py, lipc, 1.5)*fr*.9)
    st = fr*np.clip(vn(P, 900)*.5+.5, 0, 1)*(ss(196, 206, py))*(1-lp)*.25; r = lerp(r, c8(110, 86, 70), st)
    ey = np.exp(-((dx-29)/18)**2-((py-151)/11)**2)*fr; return lerp(r, c8(160, 100, 80), .4*ey), .00012*vn(P, 900)
grid('Head_Skin', skin, p_skin, (1024, 1024), cap=(True, True), rough=.5, sss=.08)
mask = head-outward(head)*.0012; mb = BVHTree.FromPolygons(skin.reshape(-1, 3).tolist(), [(i*192+j, i*192+(j+1) % 192, (i+1)*192+(j+1) % 192, (i+1)*192+j) for i in range(199) for j in range(192)])
EY = lambda dx: 150-.08*(dx-29)      # eye line tilt
def eyehole(px, py):   # <1 inside; almond, inner corner lower
    dx = abs(px-540); return (np.abs(dx-30)/18.5)**2.2+(np.abs(py-(153-.17*(dx-30)))/11.5)**2.1
def mouthhole(px, py): return (np.abs(px-540)/21)**2.4+(np.abs(py-224)/18)**2.2
def p_mask(P, U, V):
    px, py = proj(P); fr = P[..., 1] < -.02; r = worn(P, MASK, .1, 131); dx = abs(px-540)
    kn = np.sin(U*2*np.pi*170); r = r*(1+.045*kn)[..., None]
    r = r*(1-.30*ss(230, 285, py))[..., None]; seam = bump(px, 540, 1.3)*fr*(py < 140); r = r*(1-.3*seam)[..., None]
    for g in (eyehole(px, py), mouthhole(px, py)): r = lerp(r, MASK*.52, bump(g, 1.18, .28)*fr*.85)
    sr = bump(mouthhole(px, py), 1.25, .3)*fr; r = lerp(r, c8(92, 48, 34), .4*sr)
    return r, .00011*kn+.0001*np.sin(V*2*np.pi*420)-.0008*seam+.0009*vn(P, 45)
# denser shell with real openings: drop faces inside the holes, snap the border onto the outline
fine = face(loft(headk, 330, 320, True)); fine = fine-outward(fine)*.0012
fb = BVHTree.FromPolygons(fine.reshape(-1, 3).tolist(), [(i*320+j, i*320+(j+1) % 320, (i+1)*320+(j+1) % 320, (i+1)*320+j) for i in range(329) for j in range(320)])
fx, fy = proj(fine); inside = np.zeros(fine.shape[:2], bool); fr_ = fine[..., 1] < -.03; snap = fine.copy()
for g_, x0, y0 in ((eyehole, 510, 153), (eyehole, 570, 153), (mouthhole, 540, 224)):
    gg = g_(fx, fy); sel = fr_ & (gg < 1) & (abs(fx-x0) < 28); inside |= sel
    for i, j in zip(*np.where(sel)):
        k = max(gg[i, j], 1e-6)**-.47; snap[i, j], _ = hit(CAM, ray(x0+(fx[i, j]-x0)*k, y0+(fy[i, j]-y0)*k), fb)
bal = grid('Balaclava', snap, p_mask, (2048, 2048), cap=(True, False), sheen=.35, skip=lambda i, j: inside[i, j] and inside[i+1, j] and inside[i, (j+1) % 320] and inside[i+1, (j+1) % 320])
activate(bal); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.delete_loose(); bpy.ops.object.mode_set(mode='OBJECT')
q = bal.modifiers.new('thick', 'SOLIDIFY'); q.thickness = .0025; q.offset = 1
qs = np.linspace(0, 2*np.pi, 56, endpoint=False)
eR = [(540-(30+18.5*spow(math.cos(q), .91)), 153-.17*(18.5*spow(math.cos(q), .91))+11.5*spow(math.sin(q), .95)) for q in qs]
eL = [(1080-x, y) for x, y in eR]; mo = [(540+21*spow(math.cos(q), .83), 224+18*spow(math.sin(q), .91)) for q in qs]
# stitched rims round the openings
rimm = material('Balaclava_Rim', np.tile(MASK*.62, (8, 8, 1)), rough=.9, sheen=.3); bbv = BVHTree.FromPolygons(mask.reshape(-1, 3).tolist(), [(i*192+j, i*192+(j+1) % 192, (i+1)*192+(j+1) % 192, (i+1)*192+j) for i in range(199) for j in range(192)])
for nm, pts in (('EyeRim_R', eR), ('EyeRim_L', eL), ('MouthRim', mo)):
    C = np.array([(lambda h: h[0]+h[1]*.0025)(hit(CAM, ray(x, y), bbv)) for x, y in pts])
    for _ in range(3): C = (np.roll(C, 1, 0)+2*C+np.roll(C, -1, 0))/4
    T_ = np.roll(C, -1, 0)-np.roll(C, 1, 0); T_ /= np.linalg.norm(T_, axis=1)[:, None]; B_ = np.cross(T_, [0, 1., 0]); B_ /= np.linalg.norm(B_, axis=1)[:, None]; Q_ = np.cross(B_, T_)
    z = np.linspace(0, 2*np.pi, 10, endpoint=False); G = np.stack([C+(B_*math.cos(w)+Q_*math.sin(w))*.0026 for w in z]); G = np.concatenate([G, G[:1]])
    grid('Balaclava_'+nm, G, mat=rimm)
# eyes: textured ball + upper/lower lids
def p_eye(P, U, V):
    v = V*np.pi*.0125; r = lerp(c8(226, 216, 206), c8(200, 130, 116), np.clip(ss(.008, .022, v)+.3*vn(P, 300), 0, 1)*.5); ir = 1-ss(.0056, .0061, v)
    fib = .8+.35*vn(np.dstack([U*40, V*20, U*0]), 1); r = np.where((ir > .5)[..., None], c8(84, 66, 42)*fib[..., None]*(1-.5*ss(.0045, .006, v))[..., None], r); return np.where((v < .0026)[..., None], .012, r), None
def ball(c, r, v0, v1, u0=0, u1=2*np.pi, nv=30, nu=48, closed=True):
    v = np.linspace(v0, v1, nv)[:, None]; u = np.linspace(u0, u1, nu, endpoint=not closed)[None]
    return c+r*np.stack([np.sin(v)*np.cos(u), -np.cos(v)*np.ones_like(u), np.sin(v)*np.sin(u)], -1)
ER = 0.0125; s0, _ = hit(CAM, ray(540-28, 152), mb); ec = s0+np.array([0, ER-.0035, 0])
grid('Eye_R', ball(ec, ER, 1e-3, np.pi-1e-3), p_eye, (512, 512), mirror=True, rough=.08)
for nm, sg, op in (('LidUpper_R', 1, .24), ('LidLower_R', -1, -.36)):
    lat = np.linspace(-1.45, 1.45, 40)[None]; w = np.linspace(0, 1, 16)[:, None]; e0 = np.cos(lat)**.8*(op if sg > 0 else -op)
    el = sg*(e0+(1.45-e0)*w); rr = ER+.0011+.0008*bump(w, .08, .08)+.0012*w
    G = ec+rr[..., None]*np.stack([np.sin(lat)*np.cos(el), -np.cos(lat)*np.cos(el), np.sin(el)*np.ones_like(lat)], -1)
    def p_lid(P, U, V): r = worn(P, c8(202, 146, 116), .06, 141); return lerp(r, c8(70, 40, 32), .75*(1-ss(.03, .10, V))), None
    grid(nm, G, p_lid, (128, 64), False, mirror=True, rough=.5)

# ================================================================== STAGE
cd = bpy.data.cameras.new('Camera'); cam = bpy.data.objects.new('Camera', cd); scene.collection.objects.link(cam); scene.camera = cam
cam.location = CAM; cam.rotation_euler = (math.pi/2-PITCH, 0, 0); cd.sensor_fit = 'HORIZONTAL'; cd.sensor_width = 36; cd.lens = 36*(F/6)/480
gd = ray(172, 1045); sh_ = CAM+gd*(-CAM[2]/gd[2]); sd = sh_-np.array([0, .01, 1.80]); print('sun dir', sd)
def light(n, typ, e, d, colr=(1, 1, 1), **k):
    l = bpy.data.lights.new(n, typ); l.energy = e; l.color = colr; o = bpy.data.objects.new(n, l); scene.collection.objects.link(o)
    o.rotation_euler = Vector(d).to_track_quat('-Z', 'Y').to_euler(); [setattr(l, a_, b_) for a_, b_ in k.items()]; return o
light('Key_Sun', 'SUN', 2.9, sd, (1, .97, .92), angle=.012)
for nm, en, d_, cc in (('Fill_Front', .75, (.35, 1, -.25), (1, .99, .97)), ('Fill_Top', .35, (0, .25, -1), (1, 1, 1)), ('Rim_Left', .5, (1, -.5, -.3), (.92, .96, 1)), ('Rim_Right', .3, (-1, -.4, -.2), (.95, .97, 1)), ('Bounce', .15, (0, .2, 1), (1, .98, .95))):
    light(nm, 'SUN', en, d_, cc, angle=1.2).light_linking.receiver_collection = col      # does not wash out the floor shadow
bpy.ops.mesh.primitive_plane_add(size=30); fl_ = bpy.context.object; fl_.name = 'Floor_ShadowCatcher'; fl_.is_shadow_catcher = True
w = bpy.data.worlds.new('Studio'); scene.world = w; w.use_nodes = True; nt = w.node_tree; nd = nt.nodes; nd.clear(); L = nt.links.new
tc = nd.new('ShaderNodeTexCoord'); mp = nd.new('ShaderNodeMapping'); mp.inputs['Location'].default_value = (-.55, -.42, 0); vm = nd.new('ShaderNodeVectorMath'); vm.operation = 'LENGTH'
rp = nd.new('ShaderNodeValToRGB'); e = rp.color_ramp.elements; g = lambda v: ((v/255)**2.2,)*3+(1,)
e[0].position = 0; e[0].color = g(118); e[1].position = .75; e[1].color = g(68)
b1, b2, mx, lp, op = (nd.new(x) for x in ('ShaderNodeBackground', 'ShaderNodeBackground', 'ShaderNodeMixShader', 'ShaderNodeLightPath', 'ShaderNodeOutputWorld'))
b2.inputs[0].default_value = (.95, .97, 1, 1); b2.inputs[1].default_value = .06
L(tc.outputs['Window'], mp.inputs[0]); L(mp.outputs[0], vm.inputs[0]); L(vm.outputs['Value'], rp.inputs[0]); L(rp.outputs[0], b1.inputs[0]); L(lp.outputs['Is Camera Ray'], mx.inputs[0]); L(b2.outputs[0], mx.inputs[1]); L(b1.outputs[0], mx.inputs[2]); L(mx.outputs[0], op.inputs[0])
scene.render.engine = 'CYCLES'; scene.cycles.samples = 96; scene.cycles.use_denoising = True; scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080; scene.unit_settings.system = 'METRIC'
for img in list(bpy.data.images):
    if not img.users: bpy.data.images.remove(img)
print('objects', len(col.objects), 'faces', sum(len(o.data.polygons) for o in col.objects))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'fighter.blend'), compress=True)
for o in bpy.context.selected_objects: o.select_set(False)
for o in col.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'fighter.glb'), use_selection=True, export_apply=True, export_image_format='JPEG', export_jpeg_quality=88)
