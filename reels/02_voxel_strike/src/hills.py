import bpy,math,sys
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
from mathutils import noise,Vector
def h(x,y):
    return 3.2*math.exp(-((x-9)**2/60+(y-16)**2/70))+2.0*math.exp(-((x+8)**2/50+(y-10)**2/40))+1.3*math.exp(-((x+1)**2/120+(y-34)**2/60))*2+.35*noise.noise(Vector((x*.16,y*.16,1)))
V=[];F=[];nx,ny=420,520
for j in range(ny):
    y=-5+j/ny*60
    for i in range(nx):
        x=(i/(nx-1)-.5)*(16+y*1.15+6);V.append((x,y,h(x,y)+.02*noise.noise(Vector((x*3,y*3,0)))))
for j in range(ny-1):
    for i in range(nx-1):a=j*nx+i;F.append((a,a+1,a+nx+1,a+nx))
me=bpy.data.meshes.new('g');me.from_pydata(V,[],F)
for p in me.polygons:p.use_smooth=True
o=bpy.data.objects.new('g',me);sc.collection.objects.link(o)
m=bpy.data.materials.new('m');m.use_nodes=True;n=m.node_tree;L=n.links.new;b=n.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=1;b.inputs['Specular IOR Level'].default_value=.1
tc=n.nodes.new('ShaderNodeTexCoord')
def nz(sc_,st=(1,1,1),det=8):
    mp=n.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=st;L(tc.outputs['Object'],mp.inputs[0])
    t=n.nodes.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=sc_;t.inputs['Detail'].default_value=det;t.inputs['Roughness'].default_value=.7;L(mp.outputs[0],t.inputs['Vector']);return t
a=nz(.35);f=nz(14,(1,.45,1));r=n.nodes.new('ShaderNodeValToRGB');r.color_ramp.elements[0].position=.34;r.color_ramp.elements[1].position=.68
r.color_ramp.elements[0].color=(.045,.15,.004,1);r.color_ramp.elements[1].color=(.27,.47,.018,1)
mx=n.nodes.new('ShaderNodeMath');mx.operation='MULTIPLY_ADD';mx.inputs[1].default_value=.55;L(f.outputs[0],mx.inputs[0])
m2=n.nodes.new('ShaderNodeMath');m2.operation='MULTIPLY';m2.inputs[1].default_value=.45;L(a.outputs[0],m2.inputs[0]);L(m2.outputs[0],mx.inputs[2]);L(mx.outputs[0],r.inputs[0]);L(r.outputs[0],b.inputs['Base Color'])
bp=n.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.7;bp.inputs['Distance'].default_value=.06;L(f.outputs[0],bp.inputs['Height']);L(bp.outputs[0],b.inputs['Normal']);me.materials.append(m)
l=bpy.data.lights.new('s','SUN');l.energy=4.6;l.angle=.03;l.color=(1,.94,.8);q=bpy.data.objects.new('s',l);q.rotation_euler=(math.radians(66),0,math.radians(-62));sc.collection.objects.link(q)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.6,1,1);w.node_tree.nodes['Background'].inputs[1].default_value=.6
c=bpy.data.cameras.new('c');c.sensor_fit='HORIZONTAL';c.angle=math.radians(42);co=bpy.data.objects.new('c',c);co.location=(0,-6,3.4);co.rotation_euler=(math.radians(92),0,0);sc.collection.objects.link(co);sc.camera=co
sc.render.engine='CYCLES';sc.cycles.samples=40;sc.cycles.use_denoising=True;sc.render.film_transparent=True;sc.view_settings.view_transform='Standard'
sc.render.resolution_x=1300;sc.render.resolution_y=1400;sc.render.filepath=sys.argv[-1];bpy.ops.render.render(write_still=True)
