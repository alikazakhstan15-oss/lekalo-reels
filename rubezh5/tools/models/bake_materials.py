import bpy,sys,numpy as np,math,time
from mathutils import Matrix,Vector
f,P,out,SZ=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4]); t0=time.time()
bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False); sc=bpy.context.scene
arm=bpy.data.objects[P+' • Pose']; arm.hide_set(False); arm.hide_viewport=False
def pose(deg):
    for b in arm.pose.bones: b.matrix_basis=Matrix()
    bpy.context.view_layer.update()
    for s,k in (('L',-1),('R',1)):
        if deg: b=arm.pose.bones['upper_arm.'+s]; h=b.head.copy(); b.matrix=Matrix.Translation(h)@Matrix.Rotation(math.radians(deg)*k,4,'Y')@Matrix.Translation(-h)@b.matrix
    bpy.context.view_layer.update()
obs=[o for o in bpy.data.objects if o.type=='MESH' and o.parent==arm]
for o in list(bpy.data.objects):
    if o.name=='Backdrop': bpy.data.objects.remove(o)
for o in obs: 
    o.hide_set(False); o.hide_render=False; o.hide_viewport=False
    if o.data.users>1: o.data=o.data.copy()
    n=o.data.uv_layers[0]; n.active_render=True; a=o.data.uv_layers.new(name='atlas'); o.data.uv_layers.active=a; n.active_render=True
bpy.ops.object.select_all(action='DESELECT')
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active=obs[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(70),island_margin=0.0,area_weight=.2); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale()
# голова и грудь крупнее
bpy.ops.object.mode_set(mode='OBJECT')
for o in obs:
    k=1.5 if any(w in o.name for w in ('Face','Respirator','Balaclava','Hood')) else 1.0
    if k!=1:
        u=o.data.uv_layers['atlas'].data; a=np.empty(len(u)*2); u.foreach_get('uv',a); u.foreach_set('uv',a*k)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=.0012,shape_method='CONVEX'); bpy.ops.object.mode_set(mode='OBJECT'); print('uv',time.time()-t0,flush=True)
pose(0); res={}
seg=[];V=[];N=[];UV=[];T=[];OB=[];names=[]; base=0
for i,o in enumerate(obs):
    me=o.data; me.calc_loop_triangles(); M=np.array(o.matrix_world); nl=len(me.loops); v=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',v); v=v.reshape(-1,3)@M[:3,:3].T+M[:3,3]; vi=np.empty(nl,int); me.loops.foreach_get('vertex_index',vi)
    n=np.empty(nl*3); me.corner_normals.foreach_get('vector',n); n=n.reshape(-1,3)@np.linalg.inv(M[:3,:3]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; u=np.empty(nl*2); me.uv_layers['atlas'].data.foreach_get('uv',u); t=np.empty(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('loops',t)
    V.append(v[vi]);N.append(n);UV.append(u.reshape(-1,2));T.append(t.reshape(-1,3)+base);OB.append(np.full(nl,i)); base+=nl; names.append(o.name+'|'+o.parent_bone)
b=arm.data.bones; np.savez(out+'.npz',V=np.concatenate(V),N=np.concatenate(N),UV=np.concatenate(UV),T=np.concatenate(T),OB=np.concatenate(OB),names=names,bn=[x.name for x in b],bh=[list(x.head_local) for x in b],bt=[list(x.tail_local) for x in b])
pose(50)
mats={m for o in obs for m in o.data.materials if m}; st={}
for m in mats:
    nt=m.node_tree; p=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; ot=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]; em=nt.nodes.new('ShaderNodeEmission'); im=nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active=im; st[m]=(nt,p,ot,em,im)
    if P=='CT' or 1: print('MAT',m.name,'metal',round(p.inputs['Metallic'].default_value,2),'rough',round(p.inputs['Roughness'].default_value,2),'em',round(p.inputs['Emission Strength'].default_value,2))
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.use_denoising=False; sc.render.bake.margin=10; sc.render.bake.use_selected_to_active=False; sc.render.bake.target='IMAGE_TEXTURES'
def bk(name,kind,smp,inp=None,srgb=False,SZ=SZ):
    im=bpy.data.images.new(name,SZ,SZ,float_buffer=False); im.colorspace_settings.name='sRGB' if srgb else 'Non-Color'
    for m,(nt,p,ot,em,ti) in st.items():
        ti.image=im; nt.nodes.active=ti
        for l in list(em.inputs['Color'].links): nt.links.remove(l)
        if inp:
            s=p.inputs[inp]
            if s.links: nt.links.new(s.links[0].from_socket,em.inputs['Color'])
            else: d=s.default_value; em.inputs['Color'].default_value=tuple(d) if hasattr(d,'__len__') else (d,d,d,1)
            nt.links.new(em.outputs[0],ot.inputs['Surface'])
        else: nt.links.new(p.outputs[0],ot.inputs['Surface'])
    sc.cycles.samples=smp; bpy.ops.object.bake(type=kind,use_clear=True); im.filepath_raw=out+'_'+name+'.png'; im.file_format='PNG'; im.save(); print(name,time.time()-t0,flush=True)
bk('color','EMIT',2,'Base Color',True); bk('rough','EMIT',1,'Roughness',SZ=2048); bk('metal','EMIT',1,'Metallic',SZ=2048); bk('normal','NORMAL',4)
