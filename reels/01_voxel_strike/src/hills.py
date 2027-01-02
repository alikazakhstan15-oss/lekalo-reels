import bpy,math,random,sys
random.seed(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def h(x,y): return 2.3*math.exp(-((x+7)**2/50+(y-15)**2/60))+3.4*math.exp(-((x-9)**2/70+(y-24)**2/90))+.72*math.sin(x*.22+y*.13)+.5*math.sin(y*.4-x*.15)
V=[];F=[];C=[]
s=.36
for i in range(-62,63):
  for j in range(-8,115):
    x=i*s;y=j*s
    if abs(x)>5+y*.55: continue
    z=round(h(x,y)/.18)*.18; a=s/2
    b=len(V)
    V+=[(x+p*a,y+q*a,r) for r in(z-1.4,z) for p,q in((-1,-1),(1,-1),(1,1),(-1,1))]
    F+=[(b+4,b+5,b+6,b+7),(b,b+1,b+5,b+4),(b+1,b+2,b+6,b+5),(b+2,b+3,b+7,b+6),(b+3,b,b+4,b+7)]
    C+=[random.uniform(.78,1.2)]*5
me=bpy.data.meshes.new('g');me.from_pydata(V,[],F)
at=me.attributes.new('k','FLOAT','FACE');at.data.foreach_set('value',C)
o=bpy.data.objects.new('g',me);sc.collection.objects.link(o)
m=bpy.data.materials.new('m');m.use_nodes=True;n=m.node_tree;b=n.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=.9
A=n.nodes.new('ShaderNodeAttribute');A.attribute_name='k'
mx=n.nodes.new('ShaderNodeMix');mx.data_type='RGBA'
mx.inputs[6].default_value=(.06,.2,.006,1);mx.inputs[7].default_value=(.3,.58,.02,1)
mr=n.nodes.new('ShaderNodeMapRange');mr.inputs[1].default_value=.78;mr.inputs[2].default_value=1.2
n.links.new(A.outputs['Fac'],mr.inputs[0]);n.links.new(mr.outputs[0],mx.inputs[0]);n.links.new(mx.outputs[2],b.inputs['Base Color'])
me.materials.append(m)
l=bpy.data.lights.new('s','SUN');l.energy=4.2;l.angle=.02;l.color=(1,.95,.82);L=bpy.data.objects.new('s',l);L.rotation_euler=(math.radians(52),0,math.radians(-58));sc.collection.objects.link(L)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.6,1,1);w.node_tree.nodes['Background'].inputs[1].default_value=.7
c=bpy.data.cameras.new('c');c.sensor_fit='HORIZONTAL';c.angle=math.radians(40);co=bpy.data.objects.new('c',c);co.location=(0,-6,3.9);co.rotation_euler=(math.radians(86),0,0);sc.collection.objects.link(co);sc.camera=co
sc.render.engine='CYCLES';sc.cycles.samples=48;sc.cycles.use_denoising=True;sc.render.film_transparent=True
sc.view_settings.view_transform='Standard'
sc.render.resolution_x=1300;sc.render.resolution_y=2100
sc.render.filepath=sys.argv[-1];bpy.ops.render.render(write_still=True)
