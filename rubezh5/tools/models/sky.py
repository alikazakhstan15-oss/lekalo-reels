import numpy as np
from scipy import ndimage as nd
from PIL import Image
O='/home/user/lekalo-reels/rubezh5/assets/'; rng=np.random.default_rng(12)
def fbm(S,o0,octs,g=.55):
    a=np.zeros((S,S)); amp=1
    for k in range(octs):
        n=2**(o0+k)
        if n>S: break
        q=rng.random((n,n)); z=nd.zoom(np.pad(q,3,mode='wrap'),S/n,order=3,mode='grid-wrap',grid_mode=True); c=3*S//n; a+=amp*z[c:c+S,c:c+S]; amp*=g
    a-=a.min(); return a/a.max()
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
W,H=4096,2048; v,u=np.mgrid[0:H,0:W].astype(np.float32); th=(u+.5)/W*2*np.pi-np.pi; ph=np.pi/2-(v+.5)/H*np.pi; D=np.stack([np.sin(th)*np.cos(ph),np.sin(ph),-np.cos(th)*np.cos(ph)],-1)
def euler(x,y): cx,sx,cy,sy=np.cos(x),np.sin(x),np.cos(y),np.sin(y); return np.array([sy*cx,-sx,cy*cx])      # куда смотрит +Z после Basis.from_euler(x,y,0)
def make(name,sun,top,hor,cum,cir,sunc,seed,shade):
    global rng; rng=np.random.default_rng(seed); S=2048; n1=fbm(S,2,9,.56); n2=fbm(S,3,8,.6); wx=fbm(S,2,5)*90; stretch=nd.gaussian_filter(rng.random((S,S)),(1.2,26),mode='wrap'); stretch=(stretch-stretch.min())/np.ptp(stretch)
    s=euler(*sun); s/=np.linalg.norm(s); y=np.clip(D[...,1],0,1); h=np.sqrt(y*y+.012)+.06; px,pz=D[...,0]/h,D[...,2]/h
    smp=lambda n,k,ox=0,oy=0:nd.map_coordinates(n,[(pz*k+oy)%S,(px*k+ox)%S],order=1,mode='grid-wrap')
    mu=np.clip(D@s,-1,1); T,Ho=np.array(top)**2.2,np.array(hor)**2.2; g=(1-y)**3.2; c=T*(1-g[...,None])+Ho*g[...,None]; c=c*(1+.10*mu[...,None]); c+=np.array(sunc)*((ss(.99962,.99985,mu)*9+np.exp((mu-1)*900)*1.4+np.exp((mu-1)*28)*.16)[...,None])
    ci=ss(.52,.80,smp(n1,95,700,300)*.6+smp(n2,60)*.4)*cir*.55; c=c*(1-ci[...,None]*.7)+np.array([.86,.88,.90])*(ci*.7)[...,None]
    k=250; d0=smp(n1,k)*.72+smp(n2,k*2.3)*.28; q=.030; sx,sz=s[0]/max(s[1],.25),s[2]/max(s[1],.25); d1=smp(n1,k,sx*k*q*6,sz*k*q*6)*.72+smp(n2,k*2.3,sx*k*2.3*q*3,sz*k*2.3*q*3)*.28
    de=ss(cum,cum+.16,d0); lit=np.clip(.5+(d0-d1)*3.4,0,1); thick=ss(cum+.05,cum+.34,d0); base=np.array(shade)*(1-lit[...,None]*.75)+np.array([1.0,.975,.94])*(lit[...,None]*.75+.12); base*=(1-.42*thick*(1-lit))[...,None]; base+=np.array(sunc)*(np.exp((mu-1)*9)*(1-thick)*.5)[...,None]
    fade=ss(.01,.12,y); a=de*fade*.95; hz=ss(.30,.02,y)*.55; base=base*(1-hz[...,None])+Ho*hz[...,None]; c=c*(1-a[...,None])+base*a[...,None]; lo=ss(.0,-.04,D[...,1]); c=c*(1-lo[...,None])+Ho*.62*lo[...,None]
    c=c/(1+np.maximum(c-.9,0)*.6); im=(np.clip(c,0,1)**(1/2.2)*255+rng.random((H,W,1))-.5).clip(0,255).astype(np.uint8); Image.fromarray(im).save(O+'sky/%s.jpg'%name,quality=93)
import os; os.makedirs(O+'sky',exist_ok=True)
make('desert',(-.90,.68),(.235,.40,.60),(.80,.775,.70),.60,.55,(1,.86,.62),3,(.55,.58,.64))
make('port',(-.72,-2.3),(.33,.43,.54),(.76,.76,.75),.44,.4,(1,.86,.70),8,(.44,.48,.54))
make('dusk',(-.8,.5),(.22,.31,.49),(.90,.71,.55),.55,.7,(1,.70,.42),21,(.50,.42,.46))
# брезент
S=1024; rng=np.random.default_rng(5); yy,xx=np.mgrid[0:S,0:S]; wv=np.maximum(np.sin(xx*2*np.pi/8)*np.sign(np.sin(yy*np.pi/8+.01)),np.sin(yy*2*np.pi/8)*np.sign(np.sin(xx*np.pi/8+.01)))
w=fbm(S,2,6); f=fbm(S,5,5); fold=np.sin((xx*3+w*700)*2*np.pi/S)*.5+np.sin((yy*2+w*900)*2*np.pi/S)*.5; h=fold*9+wv*.35+w*8; c=.62+.05*wv+.16*(w-.5)+.10*(f-.5)-.10*ss(.62,.8,fbm(S,3,6)); C=np.stack([c*1.0,c*.95,c*.84],-1); C[(xx%512)<5]*=.62; C[((xx%512)>9)&((xx%512)<12)]*=.8
Image.fromarray((np.clip(C,0,1)*255).astype(np.uint8)).save(O+'tex/canvas_d.jpg',quality=93); n=np.stack([-nd.sobel(h,1,mode='wrap')*.12,nd.sobel(h,0,mode='wrap')*.12,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=2,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save(O+'tex/canvas_n.jpg',quality=93)
w=Image.new('RGB',(1600,1200))
for i,q in enumerate(('desert','port','dusk')): w.paste(Image.open(O+'sky/%s.jpg'%q).resize((1600,800)).crop((0,0,1600,400)),(0,i*400))
w.save('shots/sky.jpg')
