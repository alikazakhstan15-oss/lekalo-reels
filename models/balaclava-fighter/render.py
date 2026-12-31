"""python3 render.py fighter.blend out.png [width samples view]   view: ref|face|34|back|side"""
import bpy, sys, math
from mathutils import Vector
f, out = sys.argv[1:3]; W = int((sys.argv+['']*9)[3] or 1920); S = int((sys.argv+['']*9)[4] or 96); v = (sys.argv+['']*9)[5] or 'ref'
bpy.ops.wm.open_mainfile(filepath=f); s = bpy.context.scene; s.cycles.samples = S; s.render.threads_mode = 'FIXED'; s.render.threads = int((sys.argv+['']*9)[6] or 4)
s.render.resolution_x = W; s.render.resolution_y = W*9//16; c = s.camera
V = {'face': ((.25, -2.2, 1.68), (0, .0, 1.62), 105), '34': ((2.9, -3.6, 1.6), (0, 0, .92), 44), 'back': ((-1.4, 4.4, 1.7), (0, 0, .92), 44), 'side': ((4.6, -.3, 1.3), (0, 0, .92), 44),
     'torso': ((.0, -2.6, 1.35), (0, 0, 1.15), 75), 'hand': ((-.75, -1.6, 1.0), (-.5, 0, .95), 75), 'boot': ((.5, -1.6, .8), (0, 0, .2), 60)}
if v in V:
    p, t, l = V[v]; c.location = p; c.rotation_euler = (Vector(t)-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = l
s.render.filepath = out; bpy.ops.render.render(write_still=True)
