import numpy as np
from scipy import ndimage as nd
from PIL import Image
S=2048; rng=np.random.default_rng(11); O='/home/user/lekalo-reels/rubezh5/assets/tex/'
def g(a,s): return nd.gaussian_filter(a,s,mode='wrap')
def nz(s,aniso=None): a=g(rng.random((S,S)),aniso or s); return (a-a.min())/(a.max()-a.min())
def fbm(s,n=5): 
    t=0; w=0
    for i in range(n): k=.55**i; t=t+k*(nz(max(s/2**i,.6))-.5); w+=k
    t=t/w; return np.clip(t/(2.6*t.std())+.5,0,1)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def save(n,c,h,k):
    ao=np.clip(1+ (h-g(h,14))*1.6,.45,1.12); c=np.clip(c*ao[...,None],0,1); Image.fromarray((c*255).astype(np.uint8)).save(O+n+'_d.jpg',quality=92)
    x=-nd.sobel(h,1,mode='wrap')*k; y=nd.sobel(h,0,mode='wrap')*k; v=np.stack([x,y,np.ones_like(h)],-1); v/=np.linalg.norm(v,axis=2,keepdims=True); Image.fromarray(((v*.5+.5)*255).astype(np.uint8)).save(O+n+'_n.jpg',quality=92)
yy,xx=np.mgrid[0:S,0:S].astype(float)
wx=(fbm(90)-.5)*26; wy=(fbm(90)-.5)*22; big=fbm(260); mid=fbm(60); fine=fbm(7); gr=fbm(1.6,2)
streak=nz(0,(150,5)); streak=ss(.45,.85,(streak+big)/2)
def blocks(rows,cols,gap,seed):
    r=np.random.default_rng(seed); H=S/rows; Y=(yy+wy)%S; ro=(Y//H).astype(int)%rows; fy=Y%H; W=S/cols; off=r.random(rows)*.35+np.arange(rows)%2*.5
    X=(xx+wx+off[ro]*W)%S; co=(X//W).astype(int)%cols; fx=X%W; d=np.minimum(np.minimum(fx,W-fx),np.minimum(fy,H-fy)); d=d+(fbm(24)-.5)*16; val=r.random((rows,cols))[ro,co]; hue=r.random((rows,cols))[ro,co]
    return ss(gap,gap+17,d),val,hue
def pal(t,a,b): return np.array(a)*(1-t[...,None])+np.array(b)*t[...,None]
# тёсаный песчаник
m,v,hu=blocks(8,4,5,3); pits=ss(.82,1.0,fbm(9))*.6; face=.55+.10*(fine-.5)+.16*(mid-.5)-.16*pits+.12*(v-.5)
h=face*m+.16*(1-m)*(.7+.6*gr); c=pal(np.clip(.5+.55*(v-.5)+.5*(mid-.5)+.14*(fine-.5),0,1),[.40,.29,.21],[.66,.56,.43]); c=c*(1+.10*(hu-.5)[...,None]*np.array([1,.2,-1])); mort=pal(gr,[.30,.26,.21],[.44,.39,.32]); c=c*m[...,None]+mort*(1-m)[...,None]
c*=(1-.18*pits-.24*streak+.14*(gr-.5))[...,None]; save('sblk',c,h,5.0)
# штукатурка, отвалившаяся до кладки
m2,v2,_=blocks(18,8,5,8); wall=.36+.12*m2*(.6+.8*v2)+.08*(fine-.5); e=fbm(170)+.22*(fbm(28)-.5)+.07*(fbm(6)-.5); on=ss(.215,.23,e); edge=ss(.21,.30,e)
a=fbm(120); cr=np.exp(-(np.abs(a-.5)/.0035)**2)*ss(.5,.62,fbm(200))+np.exp(-(np.abs(fbm(70)-.52)/.004)**2)*ss(.56,.66,big)*.7
pl=.72+.05*(mid-.5)+.05*(fine-.5)-.16*np.clip(cr,0,1); h=wall*(1-on)+pl*on
bc=pal(np.clip(v2*.7+.3*fine,0,1),[.27,.19,.14],[.50,.36,.26])*(.62+.38*m2)[...,None]; pc=pal(np.clip(.5+.7*(big-.5)+.45*(mid-.5)+.2*(fine-.5),0,1),[.46,.39,.30],[.74,.66,.54])
pc*=(1-.30*streak-.5*np.clip(cr,0,1)+.10*(gr-.5))[...,None]; pc=pc*(edge*.32+.68)[...,None]; c=bc*(1-on)[...,None]+pc*on[...,None]; save('wplas',c,h,4.2)
# грязный бетон с опалубкой
px=np.minimum(xx%1024,1024-xx%1024); py=np.minimum(yy%683,683-yy%683); s=np.exp(-(np.minimum(px,py)/5)**2); bol=np.zeros((S,S))
for bx in (190,834):
    for by in (150,533): bol=np.maximum(bol,np.exp(-((((xx%1024)-bx)**2+((yy%683)-by)**2)/22**2)**3))
pit=ss(.86,1.0,fbm(4))*.6; h=.6+.06*(mid-.5)+.05*(fine-.5)-.22*s-.3*bol-.12*pit; t=np.clip(.5+.7*(big-.5)+.4*(mid-.5)+.2*(fine-.5),0,1); c=pal(t,[.27,.27,.26],[.52,.52,.50]); rust=ss(.60,.85,streak*fbm(140)*1.6)
c*=(1-.34*streak-.4*s-.55*bol-.25*pit+.12*(gr-.5))[...,None]; c=c*(1-rust*.45)[...,None]+np.array([.30,.17,.09])*(rust*.45)[...,None]; save('dconc',c,h,4.0)
