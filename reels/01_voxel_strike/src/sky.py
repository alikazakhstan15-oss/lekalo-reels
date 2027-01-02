import numpy as np,sys
from PIL import Image,ImageFilter
rng=np.random.default_rng(8);W,H=1300,2100;B=10
w,h=W//B,H//B;f=np.zeros((h,w))
for o,(a,b) in enumerate([(5,9),(10,20),(22,42),(50,84)]):
    f+=np.asarray(Image.fromarray(rng.random((b,a)).astype('f')).resize((w,h),3))*.5**o
f=(f-f.min())/(f.max()-f.min());c=np.clip((f-.5)/.22,0,1);c=np.round(c*4)/4
y=np.linspace(0,1,h)[:,None,None]
s=np.array([28,98,190])*(1-y)+np.array([150,212,245])*y
s=s*(1-c[...,None]*.9)+np.array([250,253,255])*c[...,None]*.9
Image.fromarray(s.clip(0,255).astype('uint8')).resize((W,H),0).filter(ImageFilter.GaussianBlur(1.2)).save(sys.argv[1]+'/sky.png')
