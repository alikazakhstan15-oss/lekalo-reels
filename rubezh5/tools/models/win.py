import numpy as np
from scipy import ndimage as nd
from PIL import Image
S=1024; rng=np.random.default_rng(21); O='/home/user/lekalo-reels/rubezh5/assets/tex/'
def nz(s): a=nd.gaussian_filter(rng.random((S,S)),s,mode='wrap'); return np.clip((a-a.mean())/(a.std()*4)+.5,0,1)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
v,u=np.mgrid[0:S,0:S]/S; V3=lambda *a:np.array(a,float)
def mix(a,b,t): t=t[...,None] if t.ndim==2 else t; return a*(1-t)+b*t
def grain(vert): a=nd.gaussian_filter(rng.random((S,S)),(60,1.6) if vert else (1.6,60),mode='wrap'); return np.clip((a-a.mean())/(a.std()*4)+.5,0,1)
gv,gh=grain(1),grain(0)
def window(paint,cur,light,mx,my,steel=False,blind=False):
    ed=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); fw=.030 if steel else .058; o=.035
    xs=np.linspace(o+fw/2,1-o-fw/2,mx+1); ys=np.linspace(o+fw/2,1-o-fw/2,my+1) if steel else np.array([o+fw/2,.36,1-o-fw/2]); w=fw*(.42 if steel else .5)
    dx=np.min([np.abs(u-x) for x in xs],0); dy=np.min([np.abs(v-y) for y in ys],0); bar=np.minimum(dx,dy); fr=(bar<w)&(ed>o); h=np.where(ed<o,.15,np.where(fr,.62+.10*ss(0,w*.8,w-bar),.30)).astype(float)
    # комната за стеклом
    room=V3(.030,.032,.036)*(1+.8*nz(60))[...,None]*(1.5-v)[...,None]; room=mix(room,V3(.10,.085,.065)*np.ones((S,S,3)),((u>.55)&(v>.60)&(u<.86)).astype(float)*.45*nd.gaussian_filter(((u>.55)&(v>.6)).astype(float),6))
    if light: room=V3(.92,.60,.28)*(.34+.5*np.exp(-((u-.45)**2+(v-.30)**2)*7))[...,None]*(1-.25*nz(30))[...,None]
    if cur:
        wd=.24+.05*np.sin(v*5+1)+.03*v; side=np.minimum(u,1-u); fold=.55+.45*np.sin(side*170+2.5*np.sin(v*4)); m=ss(wd,wd-.012,side); room=mix(room,V3(*cur)*(.35+.55*fold)[...,None]*(1.15-.5*v)[...,None]*(1 if not light else 1.5),m*.93)
    if blind: sl=(v*34)%1; room=mix(room,V3(.40,.37,.31)*(.35+.6*ss(0,.7,sl))[...,None],((sl<.86)&(v<.72)).astype(float)*.95)
    dirt=np.clip(ss(.030,.004,bar-w)*.55+.42*ss(.5,.85,nz(45))+.30*ss(.55,.9,nz(6))*v,0,.8); refl=ss(.46,.60,nz(110)*.55+.45*(u*.55+(1-v)*.6))*.30
    gl=mix(room,V3(.40,.46,.52)*np.ones((S,S,3)),refl); gl=mix(gl,V3(.36,.32,.25)*np.ones((S,S,3)),dirt*.62); gl*=(1-.55*np.exp(-np.maximum(bar-w,0)*70))[...,None]
    g=np.where(dx<dy,gv,gh); base=V3(*paint)*(.68+.55*g)[...,None]
    worn=ss(.60,.70,nz(9)*.6+g*.45); under=V3(.24,.16,.10)*(.6+.8*g)[...,None] if not steel else V3(.22,.11,.06)*(.6+.8*nz(3))[...,None]; base=mix(base,under,worn); base*=(1-.30*ss(.5,.9,nz(40)))[...,None]
    bev=np.where(fr,.72+.28*ss(0,w*.35,w-bar),1); base*=bev[...,None]; c=np.where(fr[...,None],base,gl); c=np.where((ed<o)[...,None],V3(.10,.085,.07)*(.5+ed/o)[...,None]*(1+.3*nz(4))[...,None],c)
    r=np.where(fr,.72,np.clip(.07+dirt*.75,0,1)); r=np.where(ed<o,.95,r); h=h+np.where(fr,.05*(g-.5)-.05*worn,.008*(nz(70)-.5)); return c,h,r
def door(metal,col):
    ed=np.minimum(np.minimum(u,1-u),1-v if False else v)
    if metal:
        px=np.minimum(np.abs(u-.5)-.34,0)*0+np.maximum(np.abs(u-.5)-.33,np.maximum(np.minimum(np.abs(v-.27)-.17,np.abs(v-.72)-.18),-1)); pan=ss(-.012,.004,px); h=.5+.10*pan+.02*(nz(3)-.5); rust=ss(.56,.70,nz(28)*.5+nz(5)*.35+.22*v); c=V3(*col)*(.75+.4*nz(20))[...,None]; c=mix(c,V3(.23,.11,.055)*(.5+nz(2))[...,None],rust*.9); c*=(.70+.30*ss(0,.02,np.abs(px)))[...,None]; h-=.05*rust; r=.45+.45*rust
        for yy in(.05,.95):
            for i in range(9): d=np.hypot(u-(.08+i*.105),(v-yy)*2.0); h+=.18*ss(.012,.004,d); c*=(1-.35*np.exp(-(d/.014)**2))[...,None]
    else:
        n=6; x=(u*n)%1; k=(u*n).astype(int)%n; gap=np.minimum(x,1-x); t=rng.random(n)[k]; h=.5+.10*ss(.01,.06,gap)+.06*(gv-.5); crk=ss(.72,.80,gv)*ss(.5,.7,nz(50)); c=V3(*col)*(.55+.55*gv+.35*(t-.5))[...,None]; paint=ss(.44,.52,nz(30)*.7+gv*.35); c=mix(c,V3(.24,.17,.115)*(.45+.9*gv)[...,None],1-paint); c*=(1-.8*np.exp(-(gap/.018)**2)-.35*crk)[...,None]; r=np.full((S,S),.82)
        for yy in(.14,.52,.88):
            b=(np.abs(v-yy)<.022)&(u<.94); c=np.where(b[...,None],V3(.085,.08,.078)*(.6+.8*nz(4))[...,None],c); h=np.where(b,.72,h); r=np.where(b,.5,r)
            for i in range(6): d=np.hypot(u-(.07+i*.155),(v-yy)*2); h+=.12*ss(.010,.004,d)
    d=np.hypot(u-.90,(v-.55)*2); h+=.35*ss(.030,.022,d); c=np.where((d<.028)[...,None],V3(.33,.27,.16),c); c*=(1-.5*np.exp(-np.maximum(d-.028,0)*50)*(d>.028))[...,None]; c*=(1-.55*ss(.80,1,v)*nz(12)-.6*np.exp(-np.minimum(u,1-u)*60)-.6*np.exp(-v*60))[...,None]; return c,h,r
def atlas(name,cs):
    C=np.zeros((2*S,2*S,3)); H=np.zeros((2*S,2*S)); R=np.zeros((2*S,2*S))
    for i,(c,h,r) in enumerate(cs): a,b=(i//2)*S,(i%2)*S; C[a:a+S,b:b+S]=c; H[a:a+S,b:b+S]=h; R[a:a+S,b:b+S]=r
    x=-nd.sobel(H,1)*4; y=nd.sobel(H,0)*4; n=np.stack([x,y,np.ones_like(H)],-1); n/=np.linalg.norm(n,axis=2,keepdims=True); sv=lambda a,s:Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(O+name+s,quality=93); sv(C,'_d.jpg'); sv(n*.5+.5,'_n.jpg'); sv(np.stack([R]*3,-1),'_r.jpg')
atlas('win',[window((.42,.39,.33),(.42,.36,.27),0,2,2),window((.20,.24,.23),None,0,2,2,blind=True),window((.36,.29,.21),(.45,.33,.20),1,2,2),window((.20,.215,.22),None,0,4,3,steel=True)])
atlas('door',[door(0,(.30,.31,.27)),door(1,(.24,.27,.26)),door(0,(.36,.25,.16)),door(1,(.33,.29,.22))])
