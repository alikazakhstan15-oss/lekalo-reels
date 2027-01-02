# Модели VOXEL STRIKE в Blender: бойцы, руки первого лица, оружие.
# Запуск: blender -b -P tools/blender_models.py -- [имена]   (или python с модулем bpy)
# Координаты как в Godot: x вправо, y вверх, -z вперёд. Каждая часть (кость) стоит в своей ячейке по x с шагом 2 м:
# так тени одной части не пачкают другую, а tools/import_models.gd по x узнаёт номер части.
import bpy, math, os, sys, json
from mathutils import Vector as V
ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); OUT=ROOT+'/assets/models/'
SRC=os.environ.get('GLB_DIR','/tmp/voxel_glb'); os.makedirs(SRC,exist_ok=True)
CELL=2.0
def lin(h):
    h=h.strip('#'); c=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return [x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in c]+[1]
class Model:
    def __init__(s,name): s.name=name; s.v=[]; s.f=[]; s.m=[]; s.mats=[]; s.part=0
    def box(s,c,d,mat,rot=(1,0,0,0,1,0,0,0,1)):              # ровный брусок: центр, размер, материал
        b=len(s.v); R=[V(rot[i:i+3]) for i in(0,3,6)]
        for x in(-.5,.5):
            for y in(-.5,.5):
                for z in(-.5,.5):
                    p=V(c)+R[0]*x*d[0]+R[1]*y*d[1]+R[2]*z*d[2]; s.v.append((p.x+s.part*CELL,-p.z,p.y))
        if mat not in s.mats: s.mats.append(mat)
        for f in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)): s.f.append([b+i for i in f]); s.m.append(s.mats.index(mat))
    def finish(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f)
        for i,f in enumerate(me.polygons): f.material_index=s.m[i]
        o=bpy.data.objects.new(s.name,me); bpy.context.scene.collection.objects.link(o); return o
# ---------- материалы: цвет, рисунок, складки теней и светлые рёбра ----------
def material(name,hexc,kind,scale,img):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; L=t.links.new
    def mul(a,b,f=1.0,mode='MULTIPLY'):
        x=N('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode; x.inputs[0].default_value=f; L(a,x.inputs[6]); L(b,x.inputs[7]); return x.outputs[2]
    def val(c): r=N('ShaderNodeRGB'); r.outputs[0].default_value=c; return r.outputs[0]
    def ramp(src,stops,const=True):
        r=N('ShaderNodeValToRGB'); e=r.color_ramp; e.interpolation='CONSTANT' if const else 'LINEAR'
        while len(e.elements)<len(stops): e.elements.new(.5)
        for el,(p,g) in zip(e.elements,stops): el.position=p; el.color=(g,g,g,1)
        L(src,r.inputs[0]); return r.outputs[0]
    co=N('ShaderNodeTexCoord').outputs['Object']
    def noise(sc,detail=2,vec=None):
        n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=sc; n.inputs['Detail'].default_value=detail; L(vec or co,n.inputs['Vector']); return n.outputs[0]
    def squash(v):
        q=N('ShaderNodeMapping'); q.inputs['Scale'].default_value=v; L(co,q.inputs[0]); return q.outputs[0]
    c=val(lin(hexc))
    if kind=='camo':
        c=mul(c,ramp(noise(9/scale,1),[(0,.55),(.43,1.0),(.58,1.45)])); c=mul(c,ramp(noise(90/scale,0),[(0,.86),(.5,1.0),(.62,1.1)]))
    elif kind=='cloth': c=mul(c,ramp(noise(14/scale,2),[(0,.82),(.45,1.0),(.58,1.14)])); c=mul(c,ramp(noise(110/scale,0),[(0,.88),(.5,1.0),(.62,1.1)]))
    elif kind=='wood': c=mul(c,ramp(noise(26/scale,3,squash((1,.12,1))),[(0,.62),(.42,.88),(.52,1.05),(.62,1.25)]))
    elif kind=='metal': c=mul(c,ramp(noise(30/scale,3),[(0,.86),(.47,1.0),(.6,1.12)])); c=mul(c,ramp(noise(60/scale,0,squash((1,.15,1))),[(0,1.0),(.68,1.3)]))
    elif kind=='skin': c=mul(c,ramp(noise(16/scale,1),[(0,.9),(.45,1.0),(.6,1.07)]))
    if kind!='glow':
        ao=N('ShaderNodeAmbientOcclusion'); ao.samples=8; ao.inputs['Distance'].default_value=.11*scale
        c=mul(c,ramp(ao.outputs['AO'],[(0,.3),(.45,.62),(.9,1.0)],False))
        bv=N('ShaderNodeBevel'); bv.samples=6; bv.inputs['Radius'].default_value=.009*scale; g=N('ShaderNodeNewGeometry')
        d=N('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L(bv.outputs[0],d.inputs[0]); L(g.outputs['True Normal'],d.inputs[1])
        k={'metal':2.0,'wood':1.45,'camo':1.3,'cloth':1.3}.get(kind,1.15)
        c=mul(c,ramp(d.outputs['Value'],[(0,k),(.93,k*.85 if k>1.5 else k*.95),(.985,1.0)]))
        z=N('ShaderNodeSeparateXYZ'); L(g.outputs['True Normal'],z.inputs[0]); mr=N('ShaderNodeMapRange'); mr.inputs[1].default_value=-1; L(z.outputs[2],mr.inputs[0])
        c=mul(c,ramp(mr.outputs[0],[(0,.72),(.5,.96),(1,1.1)],False))
    em=N('ShaderNodeEmission'); L(c,em.inputs[0]); o=N('ShaderNodeOutputMaterial'); L(em.outputs[0],o.inputs[0])
    ti=N('ShaderNodeTexImage'); ti.image=img; t.nodes.active=ti
    return m
def bake(model,obj,pal,tex,size,scale):
    img=bpy.data.images.new(tex,size,size); obj.data.materials.clear()
    for n in model.mats: obj.data.materials.append(material(n,pal[n][0],pal[n][1],scale,img))
    obj.data.polygons.foreach_set('material_index',model.idx)
    bpy.ops.object.bake(type='EMIT',margin=4,use_clear=True)
    img.filepath_raw=OUT+tex+'.png'; img.file_format='PNG'; img.save()
def export(model,variants,size,scale):
    o=model.finish(); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.004,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    model.idx=[p.material_index for p in o.data.polygons]
    for tex,pal in variants: bake(model,o,pal,tex,size,scale)
    tri=sum(len(p.vertices)-2 for p in o.data.polygons)
    o.data.materials.clear()
    bpy.ops.export_scene.gltf(filepath=SRC+'/'+model.name+'.glb',use_selection=True,export_apply=True,export_materials='NONE')
    print('МОДЕЛЬ',model.name,'треугольников',tri,flush=True); bpy.data.objects.remove(o)
# ---------- формы: прежние квадратные бруски из tools/model_boxes.json, меняется только раскраска ----------
DATA=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/model_boxes.json')); WOOD=('d5af7e','b68c63')
def paint(h,kind,name):                                      # чем красить брусок этого цвета
    if name in('rif',) and h in WOOD: return ({'d5af7e':'b0783f','b68c63':'7c4f2a'}[h],'wood')
    if h=='60d0c2' and name in GUNS: return (h,'glow')
    return (h,'cloth' if kind in('cloth','rubber') else 'metal')
GUNS=('rif','shtrih','roy','linza')
def load(name,parts):
    m=Model(name); pal={}
    for i,p in enumerate(parts):
        m.part=i
        for c,d,h,k,bone,rot in DATA[p]: n=h+k; pal[n]=paint(h,k,name); m.box(c,d,n,rot)
    return m,pal
def gun(n): m,p=load(n,[n+'/body',n+'/bolt',n+'/mag']); export(m,[(n,p)],512,.35)
def arms():
    m,p=load('arms',['arm_r','arm_l']); p['33444fcloth']=('3d5670','camo'); export(m,[('arms',p)],512,.35)
def character(t):
    m=Model('char_%d'%t); pal=[{},{},{}]; var=[DATA['char_%d_%d'%(t,i)] for i in range(3)]
    for i,(c,d,h,k,bone,rot) in enumerate(var[0]):
        cols=[v[i][2] for v in var]; n='_'.join(cols)+k; m.part=bone
        kind='metal' if k=='metal' else 'cloth'
        if cols in(JK[t],PN[t]): kind='camo'
        if h=='d9a77c': kind='skin'
        if t==1 and bone==2:                                 # налётчик: балаклава с прорезью вместо визора
            if h=='9cd0b7': continue
            if h=='d9a77c' or abs(c[1]-.04)<.001: n,cols,kind='mask',['2c2724']*3,'cloth'
            elif h=='3d5560': n,cols,kind='slit',['cf9a6e']*3,'skin'
        for s_ in range(3): pal[s_][n]=(cols[s_],kind)
        m.box(c,d,n,rot)
    for s_ in range(3): pal[s_].update(pouch=('36424a' if t==0 else '6e6044','cloth'),flap=('2a343b' if t==0 else '54482f','cloth'),steel=('8b979e','metal'),eye=('f6f2ea','plain'),pupil=('191512','plain'),pad=('262c31','metal'))
    m.part=1                                                 # нашитые подсумки, такие же квадратные
    for i in range(3): x=(i-1)*.1; m.box((x,.11,-.155),(.084,.13,.05),'pouch'); m.box((x,.16,-.158),(.09,.045,.056),'flap'); m.box((x,.14,-.188),(.018,.02,.006),'steel')
    if t==1:
        m.part=2
        for s_ in(-1,1): m.box((s_*.062,.172,-.164),(.05,.026,.006),'eye'); m.box((s_*.055,.172,-.168),(.02,.026,.004),'pupil'); m.box((s_*.062,.196,-.168),(.066,.013,.012),'pupil')
    for p in(8,10): m.part=p; m.box((0,-.02,-.095),(.125,.13,.03),'pad')
    export(m,[('char_%d_%d'%(t,i),pal[i]) for i in range(3)],512,1.0)
JK=[[DATA['char_%d_%d'%(t,i)][4][2] for i in range(3)] for t in(0,1)]
PN=[[DATA['char_%d_%d'%(t,i)][0][2] for i in range(3)] for t in(0,1)]
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); c=bpy.context.scene; c.render.engine='CYCLES'; c.cycles.samples=8; c.cycles.device='CPU'
    w=bpy.data.worlds.new('w'); c.world=w
want=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
jobs={'char_0':lambda:character(0),'char_1':lambda:character(1),'arms':arms,**{g:(lambda g=g:gun(g)) for g in GUNS}}
for n,f in jobs.items():
    if not want or n in want: scene(); f()
