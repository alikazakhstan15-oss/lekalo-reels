# Модели VOXEL STRIKE в Blender: бойцы, руки первого лица, оружие.
# Запуск: blender -b -P tools/blender_models.py -- [имена]   (или python с модулем bpy)
# Координаты как в Godot: x вправо, y вверх, -z вперёд. Каждая часть (кость) стоит в своей ячейке по x с шагом 2 м:
# так тени одной части не пачкают другую, а tools/import_models.gd по x узнаёт номер части.
import bpy, bmesh, math, os, sys, json
from mathutils import Vector as V, Euler, Matrix
ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); OUT=ROOT+'/assets/models/'
SRC=os.environ.get('GLB_DIR','/tmp/voxel_glb'); os.makedirs(SRC,exist_ok=True)
CELL=2.0
def lin(h):
    h=h.strip('#'); c=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return [x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in c]+[1]
class Model:
    def __init__(s,name): s.name=name; s.v=[]; s.l=[]; s.f=[]; s.m=[]; s.mats=[]; s.part=0; s.k=0; s.sx=1.; s.low=False
    def box(s,c,d,mat,w=.008,rot=(0,0,0),taper=1.0,basis=None):   # брусок со снятой фаской; l — свои координаты для ровной мозаики
        d=[d[0]*s.sx,d[1],d[2]]; c=(c[0]*s.sx,c[1],c[2]); w=0 if s.low else min(w,min(d)*.3); x,y,z=[i/2 for i in d]; t=taper; s.k+=1
        bm=bmesh.new(); bv=[bm.verts.new(p) for p in [(-x*t,-y,-z*t),(x*t,-y,-z*t),(x*t,-y,z*t),(-x*t,-y,z*t),(-x,y,-z),(x,y,-z),(x,y,z),(-x,y,z)]]
        for f in((0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)): bm.faces.new([bv[i] for i in f])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        if w>.0012: bmesh.ops.bevel(bm,geom=list(bm.edges),offset=w,segments=1,affect='EDGES',clamp_overlap=True)
        bm.verts.index_update(); M=Matrix([basis[0:3],basis[3:6],basis[6:9]]).transposed() if basis else Euler(rot).to_matrix(); b=len(s.v); o=V(((s.k*7%50)*.02*7,(s.k*13%50)*.02*5,(s.k*3%50)*.02*3)); h=V((x,y,z))
        for v in bm.verts: q=M@v.co+V(c); s.v.append((q.x+s.part*CELL,-q.z,q.y)); s.l.append(v.co+h+o)
        if mat not in s.mats: s.mats.append(mat)
        for f in bm.faces: s.f.append([b+v.index for v in f.verts]); s.m.append(s.mats.index(mat))
        bm.free()
    def finish(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f); at=me.attributes.new('loc','FLOAT_VECTOR','POINT'); at.data.foreach_set('vector',[x for q in s.l for x in q])
        for i,f in enumerate(me.polygons): f.material_index=s.m[i]
        bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(s.name,me); bpy.context.scene.collection.objects.link(o); return o
# ---------- материал: мозаика кубиков, переплёт ткани, тени в стыках, светлые потёртые рёбра ----------
def material(name,spec,scale,img):
    hexc,kind=spec[:2]; m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; L=t.links.new
    def mul(a,b,mode='MULTIPLY',f=1.0):
        x=N('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode
        if isinstance(f,float): x.inputs[0].default_value=f
        else: L(f,x.inputs[0])
        L(a,x.inputs[6]); L(b,x.inputs[7]); return x.outputs[2]
    def val(c): r=N('ShaderNodeRGB'); r.outputs[0].default_value=c; return r.outputs[0]
    def ramp(src,stops,const=True):
        r=N('ShaderNodeValToRGB'); e=r.color_ramp; e.interpolation='CONSTANT' if const else 'LINEAR'
        while len(e.elements)<len(stops): e.elements.new(.5)
        for el,(p,g) in zip(e.elements,stops): el.position=p; el.color=(g,g,g,1)
        L(src,r.inputs[0]); return r.outputs[0]
    def vm(op,a,b): x=N('ShaderNodeVectorMath'); x.operation=op; L(a,x.inputs[0]); x.inputs[1].default_value=(b,b,b); return x.outputs[0]
    at=N('ShaderNodeAttribute'); at.attribute_name='loc'; co=at.outputs['Vector']; cell=.02*scale
    def snap(c): return vm('SNAP',vm('ADD',co,.0001),c)
    def white(c): w=N('ShaderNodeTexWhiteNoise'); L(snap(c),w.inputs['Vector']); return w.outputs[0]
    def noise(sc,c): n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=sc; n.inputs['Detail'].default_value=1; L(snap(c),n.inputs['Vector']); return n.outputs[0]
    c=val(lin(hexc))
    if len(spec)>2: c=mul(c,val(lin(spec[2])),'MIX',ramp(noise(8/scale,cell),[(0,0),(.52,1)]))
    if len(spec)>3: c=mul(c,val(lin(spec[3])),'MIX',ramp(noise(11/scale,cell),[(0,0),(.60,1)]))
    if kind!='glow':
        c=mul(c,ramp(white(cell),[(0,.80),(.22,.92),(.5,1.0),(.75,1.10),(.92,1.24)]))
        if kind in('cloth','skin'): c=mul(c,ramp(white(cell*.25),[(0,.93 if kind=='cloth' else .98),(.5,1.0),(.8,1.07 if kind=='cloth' else 1.02)]))
        if kind=='metal': c=mul(c,ramp(noise(16/scale,cell*.5),[(0,.9),(.55,1.0),(.66,1.25)]))
        ao=N('ShaderNodeAmbientOcclusion'); ao.samples=10; ao.inputs['Distance'].default_value=.09*scale
        c=mul(c,ramp(ao.outputs['AO'],[(0,.22),(.45,.58),(.92,1.0)],False))
        bv=N('ShaderNodeBevel'); bv.samples=6; bv.inputs['Radius'].default_value=.006*scale; g=N('ShaderNodeNewGeometry')
        d=N('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L(bv.outputs[0],d.inputs[0]); L(g.outputs['True Normal'],d.inputs[1])
        k={'metal':1.9,'cloth':1.5,'skin':1.12}.get(kind,1.3); c=mul(c,ramp(d.outputs['Value'],[(0,k),(.965,1.0+(k-1)*.4),(.992,1.0)]))
        z=N('ShaderNodeSeparateXYZ'); L(g.outputs['True Normal'],z.inputs[0]); mr=N('ShaderNodeMapRange'); mr.inputs[1].default_value=-1; L(z.outputs[2],mr.inputs[0]); c=mul(c,ramp(mr.outputs[0],[(0,.72),(.5,.97),(1,1.12)],False))
    em=N('ShaderNodeEmission'); L(c,em.inputs[0]); o=N('ShaderNodeOutputMaterial'); L(em.outputs[0],o.inputs[0])
    ti=N('ShaderNodeTexImage'); ti.image=img; t.nodes.active=ti
    return m
def bake(model,obj,pal,tex,size,scale):
    img=bpy.data.images.new(tex,size,size); obj.data.materials.clear()
    for n in model.mats: obj.data.materials.append(material(n,pal[n],scale,img))
    obj.data.polygons.foreach_set('material_index',model.idx); bpy.ops.object.bake(type='EMIT',margin=3,use_clear=True)
    img.filepath_raw=OUT+tex+'.png'; img.file_format='PNG'; img.save()
def export(model,variants,size,scale):
    o=model.finish(); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50),island_margin=.0015,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    model.idx=[p.material_index for p in o.data.polygons]
    for tex,pal in variants: bake(model,o,pal,tex,size,scale)
    tri=sum(len(p.vertices)-2 for p in o.data.polygons); o.data.materials.clear()
    bpy.ops.export_scene.gltf(filepath=SRC+'/'+model.name+'.glb',use_selection=True,export_apply=True,export_materials='NONE')
    print('МОДЕЛЬ',model.name,'треугольников',tri,flush=True); bpy.data.objects.remove(o)
# ---------- бойцы по листу «02 / ПЕРСОНАЖИ»: 0 — капюшон, 1 — каска, 2 — девушка ----------
BASE=dict(vest=('2b2c31','cloth'),pouch=('313238','cloth'),pouch2=('36373d','cloth'),strap=('1f2127','cloth'),steel=('84817a','metal'),hole=('15161a','plain'),glove=('2a2b32','cloth'),pad=('7d7f86','metal'),patch=('83868d','cloth'),boot=('4b4e56','cloth'),sole=('63656c','plain'),skin=('d8a077','skin'),white=('f2efe8','plain'),pupil=('1d1a1c','plain'),iris=('39506e','plain'),brow=('2b211d','plain'),hair=('2b2527','cloth'),beard=('4a3223','cloth'),lips=('a5604f','plain'),mask=('20242e','cloth'),lens=('2b3138','metal'),glare=('8d979e','plain'),helm=('69683f','cloth','585733'),helm2=('535230','cloth'),cup=('61613a','cloth'))
def pal(ch,sch):
    p=dict(BASE)
    navy=[('2e3546','262c3a','252a36'),('1f6b6b','195757','1b4848'),('a9b1ba','8b949f','5d6672')][sch]; tan=[('b99660','8a6c43','6c5f3b'),('d79a35','ae7a26','6b5a35'),('a8483c','86372e','4f3632')][sch]
    c=navy if ch!=1 else tan; p.update(cloth=(c[0],'cloth',c[1]),pants=(c[2],'cloth',c[1]),hood=(c[0],'cloth',c[1]))
    if ch==1: p.update(pants=(c[2],'cloth',c[1],'4b4a31') if sch==0 else (c[2],'cloth',c[1]),pouch2=('67643a','cloth','565331'),patch=('6a683c','cloth','535230'),boot=('57584f','cloth'),sole=('6e6d63','plain'))
    if ch==2: p.update(patch=('a39f92','cloth'))
    return p
PEL,TOR,HEAD,UL,FL,UR,FR,TL,SL,TR,SR=range(11)
def logo(m,x,y,z,u):
    for i in range(3): m.box((x-(i-1)*u,y+(i-1)*u,z),(u,u,.006),'white',0)
def pocket(m,c,d,mat,flap,out=-1):                            # подсумок: корпус, клапан, застёжка
    x,y,z=c; m.box(c,d,mat,.01,taper=.95); m.box((x,y+d[1]*.34,z+out*.006),(d[0]*1.06,d[1]*.36,d[2]*1.04),flap,.009); m.box((x,y+d[1]*.1,z+out*(d[2]*.5+.004)),(d[0]*.32,d[1]*.26,.014),'steel',.004)
def body(m,ch):
    k=ch==1; m.sx=.92 if ch==2 else 1.
    m.part=PEL
    m.box((0,0,0),(.35,.17,.215),'pants',.018); m.box((0,.045,0),(.375,.07,.235),'cloth',.014); m.box((0,.1,0),(.365,.066,.245),'strap',.01)
    m.box((0,.1,-.128),(.095,.07,.018),'steel',.006); m.box((0,.1,-.137),(.055,.034,.006),'hole',.002); m.box((.06,.1,-.126),(.02,.05,.014),'pad',.003)
    pocket(m,(-.135,.065,-.13),(.085,.12,.06),'pouch2','pouch2'); pocket(m,(.16,.07,-.11),(.06,.1,.07),'pouch2','pouch2')
    for i in range(3): pocket(m,((i-1)*.11,.07,.14),(.09,.1,.05),'pouch','pouch',1)
    m.part=TOR
    m.box((0,.05,0),(.335,.16,.21),'cloth',.02); m.box((0,.19,0),(.385,.18,.235),'cloth',.02); m.box((0,.33,0),(.43,.17,.245),'cloth',.028); m.box((0,.425,.01),(.3,.05,.2),'cloth',.018)
    m.box((0,.2,-.13),(.315,.3,.05),'vest',.014); m.box((0,.205,0),(.405,.19,.2),'vest',.014); m.box((0,.1,0),(.38,.04,.225),'strap',.006)
    m.box((0,.318,-.168),(.215,.105,.032),'pouch',.01); m.box((0,.362,-.172),(.225,.025,.034),'vest',.006); logo(m,.055,.318,-.187,.0135) if ch!=0 else m.box((0,.3,-.187),(.15,.012,.006),'strap',.002)
    for i in range(3): pocket(m,((i-1)*.112,.13,-.186),(.1,.155,.07),'pouch','vest')
    for s in(-1,1):
        m.box((s*.135,.365,-.142),(.062,.15,.032),'strap',.007,(-.22,0,s*.12)); m.box((s*.13,.438,-.02),(.07,.034,.22),'vest',.01,(0,0,s*-.12)); m.box((s*.135,.37,-.166),(.066,.062,.016),'steel',.005,(-.22,0,s*.12)); m.box((s*.135,.37,-.174),(.034,.032,.006),'hole',.002,(-.22,0,s*.12))
        for i in range(3): m.box((s*.172,.27-i*.04,-.15),(.05,.018,.02),'strap',.004)
        m.box((s*.12,.36,.14),(.06,.16,.03),'strap',.008)
    pocket(m,(-.205,.13,-.07),(.07,.14,.12),'pouch2','pouch2')
    m.box((0,.235,.14),(.33,.29,.05),'vest',.014); m.box((0,.325,.175),(.2,.1,.035),'pouch',.01); m.box((0,.3,.195),(.1,.016,.01),'steel',.003)
    for i in range(3): pocket(m,((i-1)*.108,.155,.18),(.095,.12,.055),'pouch2' if k else 'pouch','pouch2' if k else 'pouch',1)
    if k:    # высокий распахнутый ворот
        m.box((0,.485,.095),(.27,.13,.055),'cloth',.014,(.12,0,0)); m.box((0,.425,-.02),(.2,.05,.18),'strap',.012)
        for s in(-1,1): m.box((s*.142,.48,.0),(.055,.125,.22),'cloth',.014,(0,0,s*-.16)); m.box((s*.112,.463,-.118),(.145,.15,.045),'cloth',.012,(-.16,s*-.35,s*.42)); m.box((s*.108,.515,-.117),(.1,.018,.05),'helm2',.005,(-.16,s*-.35,s*.42)) if 0 else None
    elif ch==2:
        m.box((0,.47,.07),(.2,.09,.05),'cloth',.012); m.box((0,.455,-.085),(.17,.06,.045),'cloth',.012)
        for s in(-1,1): m.box((s*.095,.465,-.01),(.045,.085,.18),'cloth',.012,(0,0,s*-.1))
    else:
        m.box((0,.44,0),(.33,.055,.27),'hood',.018); m.box((0,.48,0),(.29,.06,.25),'hood',.018,(0,.06,0)); m.box((0,.415,-.11),(.24,.06,.07),'hood',.016)
    for s in(-1,1):
        m.part=UL if s<0 else UR
        q=1.16 if k else 1.; m.box((0,.015,0),(.165*q,.13,.185*q),'cloth',.026); m.box((s*.004,-.085,0),(.158*q,.12,.172*q),'cloth',.018); m.box((0,-.16,0),(.176*q,.06,.19*q),'cloth',.018,(0,0,s*.08)); m.box((0,-.215,0),(.152,.07,.165),'cloth',.016)
        m.box((s*(.084*q),-.03,0),(.02,.125,.13),'patch',.006); m.box((s*(.084*q+.008),-.005,0),(.012,.05,.1),'patch',.004)
        m.part=FL if s<0 else FR
        m.box((0,.005,0),(.185,.085,.2),'cloth',.02,(0,0,s*-.05)); m.box((0,-.06,0),(.165,.06,.18),'cloth',.018); m.box((0,-.1,0),(.15,.045,.165),'cloth',.014)
        m.box((0,-.145,0),(.118,.07,.13),'glove',.012); m.box((0,-.182,0),(.13,.032,.142),'strap',.007); m.box((s*.06,-.15,0),(.018,.05,.09),'pad',.005)
        m.box((0,-.245,0),(.076,.1,.118),'glove',.013); m.box((s*.042,-.235,0),(.018,.07,.085),'strap',.006)
        for i in range(4): z=-.045+i*.03; m.box((-s*.004,-.305,z),(.055,.045,.027),'glove',.006); m.box((-s*.022,-.332,z),(.044,.03,.024),'skin',.006)
        m.box((-s*.026,-.245,-.066),(.036,.07,.036),'glove',.007,(.25,0,0)); m.box((-s*.032,-.285,-.072),(.03,.034,.03),'skin',.006,(.25,0,0))
        m.part=TL if s<0 else TR
        m.box((0,-.015,0),(.176,.15,.2),'pants',.02); m.box((0,-.145,0),(.17,.14,.19),'pants',.018,(0,0,s*.03)); m.box((0,-.25,.0),(.156,.1,.172),'pants',.016); m.box((0,-.315,0),(.168,.055,.182),'pants',.016)
        m.box((0,-.115,0),(.182,.036,.205),'strap',.007)
        if s>0: pocket(m,(.1,-.13,-.02),(.05,.17,.11),'strap','vest'); m.box((.1,-.03,-.01),(.03,.07,.05),'strap',.008)
        else: m.box((-.098,-.15,0),(.046,.16,.13),'pouch2',.012); m.box((-.102,-.095,0),(.048,.06,.138),'pouch2',.01); m.box((-.128,-.12,0),(.01,.035,.035),'steel',.003)
        m.box((s*.055,-.115,-.104),(.05,.055,.014),'steel',.005)
        m.part=SL if s<0 else SR
        m.box((0,.0,0),(.152,.1,.165),'pants',.016); m.box((0,-.005,-.088),(.135,.145,.034),'pad',.012); m.box((0,-.005,-.108),(.098,.098,.022),'pad',.01); m.box((0,-.045,0),(.162,.026,.175),'strap',.006); m.box((0,.035,0),(.158,.022,.17),'strap',.005)
        m.box((0,-.115,.004),(.156,.11,.172),'pants',.02); m.box((0,-.185,.004),(.178,.07,.192),'pants',.02); m.box((0,-.225,.0),(.16,.035,.172),'pants',.012)
        m.box((0,-.3,.0),(.128,.13,.142),'boot',.014); m.box((0,-.262,0),(.14,.034,.156),'boot',.008); m.box((0,-.32,0),(.136,.028,.15),'sole',.006)
        for i in range(3): m.box((0,-.3-i*.03,-.078-i*.014),(.07,.016,.022),'sole',.004)
        m.box((0,-.395,-.03),(.132,.075,.2),'boot',.018); m.box((0,-.41,-.135),(.138,.062,.085),'boot',.018); m.box((0,-.45,-.045),(.15,.036,.285),'sole',.006)
        for i in range(4): m.box((0,-.463,-.155+i*.075),(.154,.014,.03),'strap',.002)
    m.sx=1.
def eyes(m,y,z,w,lash):
    for s in(-1,1): m.box((s*.05,y,z),(w,.026,.008),'white',0); m.box((s*.046,y,z-.003),(.021,.026,.006),'iris',0); m.box((s*.046,y,z-.0045),(.011,.014,.005),'pupil',0); m.box((s*.051,y+.0235,z-.003),(w+.014,.012,.012),lash,.002,(0,0,s*-.1))
def head(m,ch):
    m.part=HEAD; m.box((0,.02,.01),(.125,.12,.13),'skin' if ch else 'mask',.014)
    if ch==0:
        m.box((0,.14,0),(.225,.25,.225),'mask',.02); m.box((0,.185,-.11),(.185,.062,.012),'skin',.004); eyes(m,.183,-.117,.046,'brow'); m.box((0,.135,-.116),(.2,.06,.02),'mask',.008); m.box((0,.16,-.118),(.05,.03,.026),'mask',.008)
        for s in(-1,1):
            m.box((s*.142,.16,.005),(.05,.25,.25),'hood',.016); m.box((s*.165,.15,.03),(.03,.17,.18),'hood',.012); m.box((s*.128,.17,-.14),(.046,.19,.06),'hood',.012); m.box((s*.108,.27,-.145),(.06,.06,.06),'hood',.012); m.box((s*.108,.062,-.135),(.07,.06,.07),'hood',.014); m.box((s*.13,.28,.0),(.06,.06,.24),'hood',.014)
        m.box((0,.3,0),(.25,.055,.28),'hood',.016); m.box((0,.335,.01),(.2,.035,.22),'hood',.012); m.box((0,.36,.015),(.13,.025,.15),'hood',.009); m.box((0,.295,-.15),(.2,.05,.055),'hood',.012); m.box((0,.262,-.158),(.15,.022,.035),'hood',.007)
        m.box((0,.17,.14),(.27,.25,.06),'hood',.016); m.box((0,.18,.178),(.21,.19,.035),'hood',.012); m.box((0,.04,.0),(.28,.07,.28),'hood',.018); m.box((0,.035,-.14),(.19,.055,.05),'hood',.012)
    elif ch==1:
        m.box((0,.15,0),(.225,.23,.225),'skin',.016); m.box((0,.145,-.125),(.036,.05,.034),'skin',.008); m.box((0,.128,-.13),(.05,.02,.032),'skin',.006)
        m.box((0,.05,-.112),(.17,.045,.024),'beard',.006); m.box((0,.112,-.117),(.115,.02,.016),'beard',.003); m.box((0,.066,-.118),(.05,.03,.014),'beard',.003); m.box((0,.09,-.114),(.055,.012,.008),'lips',.002)
        for s in(-1,1): m.box((s*.065,.085,-.115),(.03,.07,.014),'beard',.003); m.box((s*.105,.085,-.08),(.024,.11,.06),'beard',.004); m.box((s*.1135,.075,.0),(.008,.08,.1),'beard',.002)
        m.box((0,.19,-.12),(.25,.085,.05),'strap',.01); m.box((0,.225,-.135),(.24,.016,.05),'glove',.004); m.box((0,.155,-.13),(.06,.02,.03),'strap',.004)
        for s in(-1,1):
            m.box((s*.057,.19,-.148),(.114,.058,.012),'lens',.002); m.box((s*.128,.19,-.01),(.014,.046,.24),'strap',.004)
            for i in range(3): m.box((s*.06+.014-i*.015,.176+i*.0145,-.155),(.016,.0145,.003),'glare',0)
        m.box((0,.232,-.005),(.315,.046,.335),'helm2',.012); m.box((0,.285,.0),(.3,.085,.315),'helm',.02); m.box((0,.335,.005),(.25,.035,.262),'helm',.012); m.box((0,.358,.008),(.17,.022,.18),'helm',.008); m.box((0,.24,-.172),(.26,.03,.03),'helm',.008)
        m.box((0,.292,-.163),(.115,.075,.02),'helm2',.006); logo(m,0,.292,-.175,.017); m.box((0,.2,.125),(.27,.12,.08),'helm',.016); m.box((0,.3,.16),(.13,.06,.03),'helm2',.008); m.box((0,.15,.15),(.2,.04,.045),'helm2',.008)
        for s in(-1,1):
            m.box((s*.158,.275,.01),(.032,.07,.2),'helm2',.01); m.box((s*.1,.345,.0),(.05,.03,.2),'helm2',.008); m.box((s*.15,.135,.01),(.055,.125,.11),'cup',.014); m.box((s*.18,.135,.01),(.018,.08,.07),'helm2',.006); m.box((s*.14,.21,.01),(.03,.05,.05),'strap',.006); m.box((s*.122,.07,-.02),(.014,.1,.03),'strap',.004)
        m.box((-.135,.075,-.07),(.016,.016,.12),'strap',.004); m.box((-.1,.075,-.135),(.08,.016,.016),'strap',.004); m.box((-.07,.075,-.142),(.045,.03,.026),'glove',.006)
    else:
        m.box((0,.158,0),(.205,.215,.205),'skin',.02); m.box((0,.045,-.035),(.13,.022,.12),'skin',.008); m.box((0,.13,-.107),(.022,.034,.02),'skin',.005); m.box((0,.085,-.0985),(.046,.013,.008),'lips',.002); eyes(m,.166,-.1045,.034,'brow')
        for s in(-1,1): m.box((s*.11,.15,.005),(.018,.05,.035),'skin',.005)
        import random; r=random.Random(5); u=.046 if m.low else .036; q_=4 if m.low else 5
        for ix in range(-q_,q_+1):
            for iy in range(-q_,q_+1):
                for iz in range(-q_,q_+1):
                    x,y,z=ix*u,iy*u,iz*u; q=(x/.155)**2+(y/.165)**2+(z/.16)**2
                    if not (.62 if m.low else .74)<q<1.22: continue
                    Yh=y+.205; Zh=z+.02
                    if Zh<-.045 and Yh<(.19 if x>.03 else .235): continue                  # лицо открыто, чёлка набок
                    if Yh<.08 and Zh<.03: continue
                    m.box((x+r.uniform(-.006,.006),Yh+r.uniform(-.008,.008),Zh+r.uniform(-.006,.006)),(u*1.22,u*r.uniform(1.15,1.5),u*1.22),'hair',.0035,(0,0,r.uniform(-.12,.12)))
        m.box((.075,.205,-.118),(.07,.05,.03),'hair',.006,(0,0,-.35)); m.box((.105,.17,-.1),(.035,.1,.04),'hair',.006); m.box((.02,.225,-.122),(.08,.035,.03),'hair',.006,(0,0,-.25)); m.box((-.1,.16,-.09),(.03,.09,.04),'hair',.006); m.box((0,.205,.01),(.25,.16,.22),'hair',.02)
def character(ch,low):                                        # подробный — для меню, лёгкий — для боя, в трёх цветах команд
    m=Model(('char_%d' if low else 'hero_%d')%ch); m.low=low; body(m,ch); head(m,ch)
    export(m,[('char_%d_%d'%(ch,i),pal(ch,i)) for i in range(3)] if low else [('hero_%d'%ch,pal(ch,0))],512 if low else 1024,1.0)
# ---------- руки первого лица: бруски из tools/model_boxes.json ----------
DATA=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/model_boxes.json'))
def arms():
    m=Model('arms'); CL={'66757b':'glove','9fb0b6':'tip','33444f':'cloth','25323a':'strap','f4b551':'steel','dfe3df':'patch','60d0c2':'pad'}
    for i,p in enumerate(('arm_r','arm_l')):
        m.part=i
        for c,d,h,k,bone,rot in DATA[p]: m.box(c,d,CL[h],.004,basis=rot)
    q=pal(0,0); q['tip']=('454a56','cloth'); export(m,[('arms',q)],512,.5)
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); c=bpy.context.scene; c.render.engine='CYCLES'; c.cycles.samples=int(os.environ.get('SPP','6')); c.cycles.device='CPU'
    w=bpy.data.worlds.new('w'); c.world=w
want=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
jobs={'arms':arms,**{('char_%d' if l else 'hero_%d')%c:(lambda c=c,l=l:character(c,l)) for c in range(3) for l in(True,False)}}
for n,f in jobs.items():
    if not want or n in want: scene(); f()
