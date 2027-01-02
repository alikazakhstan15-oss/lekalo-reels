import numpy as np,sys
from PIL import Image
rng=np.random.default_rng(21);W,H=1400,2000;f=np.zeros((H,W));amp=1
# облака вытянуты по горизонтали
for a,b in((4,9),(8,18),(16,40),(34,86),(70,180),(150,380),(320,800)):
    f+=np.asarray(Image.fromarray(rng.random((b,a)).astype('f')).resize((W,H),3))*amp;amp*=.56
f=(f-f.mean())/f.std();y=np.linspace(0,1,H)[:,None];c=np.clip((f+.15+.5*y)/1.7,0,1)**1.25
g=(np.array([30,96,178])*(1-y[...,None])+np.array([128,196,240])*y[...,None])
sh=np.clip((np.roll(f,26,0)-f)*.5+.5,0,1)[...,None]
im=g*(1-c[...,None])+(np.array([214,228,242])*(1-sh)+np.array([255,255,255])*sh)*c[...,None]
Image.fromarray(im.clip(0,255).astype('uint8')).save(sys.argv[1],quality=93)
