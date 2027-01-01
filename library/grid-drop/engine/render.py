"""grid-drop: рендер ролика по project.json.  python3 render.py <project_dir> <out.mp4> [f0 f1] | --still t out.png"""
import sys,json,os,subprocess,numpy as np,cv2
from functools import lru_cache
from PIL import Image,ImageDraw,ImageFont
from scipy.interpolate import PchipInterpolator
cv2.setNumThreads(1)
def remap(i,x,y,**k): return cv2.remap(i,np.asarray(x,np.float32),np.asarray(y,np.float32),cv2.INTER_LINEAR,**k)
W,H=1080,1920; HERE=os.path.dirname(os.path.abspath(__file__)); FD=HERE+'/../fonts/'
P=sys.argv[1]; C=json.load(open(P+'/project.json')); FPS=C['fps']; FL=C['flashes']
eo=lambda x:1-(1-min(max(x,0),1))**3
ex=lambda x:1-2**(-10*min(max(x,0),1)) if x<1 else 1.
ei=lambda x:min(max(x,0),1)**2
def back(x,s=1.5): x=min(max(x,0),1)-1; return 1+(s+1)*x**3+s*x**2
_z=PchipInterpolator(*zip(*C['zoom']))
def zoom(t):
    if t<.4: return float(_z(.4))+1.6*np.exp(-t/.075)*(1-t/.4)
    return float(_z(min(t,C['dur'])))
# ---------- фон: сетка + градиент, изгиб-подушка ----------
K_BG,K_FG=.17,.035
TW,TH=2000,3200; PITCH=124
def _grid():
    y,x=np.mgrid[:TH,:TW].astype(np.float32); dx=np.abs((x-TW/2+PITCH/2)%PITCH-PITCH/2); dy=np.abs((y-TH/2+PITCH/2)%PITCH-PITCH/2); d=np.minimum(dx,dy)
    return np.clip(4.6-d,0,1)*.95+np.exp(-(d/11)**2)*.22
GRID=np.clip(_grid(),0,1).astype(np.float32)
def _noise():
    r=np.random.default_rng(11); n=sum(cv2.resize(r.random((a*2,a)).astype(np.float32),(500,1000),interpolation=cv2.INTER_CUBIC)*w for a,w in ((4,1.),(7,.5)))
    n=cv2.GaussianBlur(n,(0,0),14); return np.clip((n-n.min())/(n.max()-n.min())*1.5-.12,0,1)
NOISE=_noise()
PY,PX=np.mgrid[:H,:W].astype(np.float32); PX-=W/2; PY-=H/2; R2=(PX**2+PY**2)/960**2
def undist(k,z):   # экран -> мир: |p|=|q|(1+k|q|^2)
    r=np.sqrt(R2)/z; q=np.linspace(0,2.2,800); p=q*(1+k*q*q); return (np.interp(r,p,q)/np.maximum(r,1e-6)).astype(np.float32)
BL,CY,LN=[np.array(c[::-1],np.float32) for c in ((60,140,232),(146,216,234),(184,242,255))]
def background(t,z,soft=0):
    s=undist(K_BG,z)/z; X,Y=PX*s,PY*s
    g=remap(GRID,X+TW/2,Y+TH/2,borderMode=cv2.BORDER_REFLECT)
    dx,dy=60*np.sin(t*.5),46*t
    n=remap(NOISE,(X+dx)/4.4+250,(Y+dy)/4.4+420,borderMode=cv2.BORDER_REFLECT)[...,None]
    b=BL*(1-n)+CY*n; f=b+(LN-b)*g[...,None]
    if soft: f=blur(f,18*soft)*(1-.28*soft)+255*.28*soft*np.array([1,.97,.9],np.float32)
    return f.astype(np.float32)
def blur(f,s):
    if s<.6: return f
    q=max(1,int(s/3)); h=cv2.resize(f,(f.shape[1]//q,f.shape[0]//q),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(h,(0,0),s/q),(f.shape[1],f.shape[0]))
# ---------- спрайты (premultiplied BGRA float) ----------
def prem(a): a=a.astype(np.float32)/255; a[...,:3]*=a[...,3:]; return a
def shadow(s,dy=20,b=18,o=.42,pad=70):
    s=cv2.copyMakeBorder(s,pad,pad,pad,pad,cv2.BORDER_CONSTANT,value=(0,0,0,0)); a=cv2.GaussianBlur(np.roll(s[...,3],dy,0),(0,0),b)*o
    o_=s.copy(); k=(1-s[...,3]); o_[...,3]+=a*k; o_[...,:3]+=(a*k)[...,None]*np.array([.28,.12,.04],np.float32); return o_
@lru_cache(None)
def asset(n,w,sh=True,warp=0):
    i=cv2.imread(f'{P}/assets/{n}.png',-1)
    if i.shape[2]==3: i=np.dstack([i,np.full(i.shape[:2],255,np.uint8)])
    i=prem(i); s=w/i.shape[1]; i=cv2.resize(i,(int(w),int(i.shape[0]*s)),interpolation=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC).clip(0,1)
    if s>.8: i[...,:3]=np.clip(i[...,:3]*1.35-cv2.GaussianBlur(i[...,:3],(0,0),1.4)*.35,0,i[...,3:])
    if warp: i=bend(i,warp)
    return shadow(i) if sh else i
def bend(i,k):   # вогнутые края фото/плашек
    p=30; i=cv2.copyMakeBorder(i,p,p,p,p,cv2.BORDER_CONSTANT,value=(0,0,0,0)); h,w=i.shape[:2]; y,x=np.mgrid[:h,:w].astype(np.float32); u,v=(x/w*2-1),(y/h*2-1)
    return remap(i,(u*(1+k*(1-v*v))/1.0+1)*w/2,(v*(1+k*(1-u*u))+1)*h/2)
def put(f,s,cx,cy,sc=1,rot=0,al=1,sx=1,mb=0):
    """поставить спрайт; mb=(dx,dy) — смаз движения в пикселях"""
    if al<=0 or sc<=.01: return
    if mb:
        n=int(min(28,max(6,(abs(mb[0])+abs(mb[1]))*sc/7)))
        L=[(cx+mb[0]*(i/(n-1)-.5),cy+mb[1]*(i/(n-1)-.5)) for i in range(n)]
        g=np.zeros((H,W,4),np.float32); [_put4(g,s,x,y,sc,rot,1/n,sx) for x,y in L]; f*=1-g[...,3:]*al; f+=g[...,:3]*255*al; return
    h,w=s.shape[:2]; c,q=np.cos(np.radians(rot)),np.sin(np.radians(rot)); M=np.array([[c*sc*sx,-q*sc,0],[q*sc*sx,c*sc,0]],np.float32)
    bx=(abs(M[0,0])*w+abs(M[0,1])*h)/2+2; by=(abs(M[1,0])*w+abs(M[1,1])*h)/2+2
    x0,x1,y0,y1=max(0,int(cx-bx)),min(W,int(cx+bx)+1),max(0,int(cy-by)),min(H,int(cy+by)+1)
    if x1<=x0 or y1<=y0: return
    if sc<.55: k=max(sc*1.3,.05); s=cv2.resize(s,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); M[:,:2]/=k; h,w=s.shape[:2]
    M[0,2]=cx-x0-M[0,0]*w/2-M[0,1]*h/2; M[1,2]=cy-y0-M[1,0]*w/2-M[1,1]*h/2
    r=cv2.warpAffine(s,M,(x1-x0,y1-y0),flags=cv2.INTER_LINEAR)*al; f[y0:y1,x0:x1]*=1-r[...,3:]; f[y0:y1,x0:x1]+=r[...,:3]*255
def _put4(g,s,cx,cy,sc,rot,al,sx):
    h,w=s.shape[:2]; c,q=np.cos(np.radians(rot))*sc,np.sin(np.radians(rot))*sc; M=np.array([[c*sx,-q,cx-c*sx*w/2+q*h/2],[q*sx,c,cy-q*sx*w/2-c*h/2]],np.float32); g+=cv2.warpAffine(s,M,(W,H))*al
# ---------- текст ----------
@lru_cache(None)
def font(k,z): return ImageFont.truetype(FD+k+'.ttf',z)
AB='АБВГДЕЖЗИКЛМНОПРСТУФХЦЧШЩЬЫЭЮЯ'
@lru_cache(None)
def glyph(ch,z,col,fam='tektur'):
    cyr='а'<=ch.lower()<='я' or ch in 'ёЁ'; flip=ch=='Л' and fam=='tektur'; c='V' if flip else ch
    F=font(fam+('-cyr' if cyr and not flip else '-lat'),z); w=int(F.getlength(c))+2; im=Image.new('L',(w+20,int(z*1.5)),0); ImageDraw.Draw(im).text((10,int(z*.15)),c,font=F,fill=255); a=np.array(im)
    if flip: ys=np.where(a.any(1))[0]; a[ys[0]:ys[-1]+1]=a[ys[0]:ys[-1]+1][::-1]
    k=.9 if fam=='tektur' else 1
    a=cv2.resize(a,(int(a.shape[1]*k),a.shape[0]),interpolation=cv2.INTER_AREA); o=np.zeros((*a.shape,4),np.float32); o[...,3]=a/255.; o[...,:3]=o[...,3:]*np.array(col[::-1],np.float32)/255; return o,int(w*k)
def line(txt,z,col,p=None,fam='tektur',tr=.05):
    """строка; p — прогресс дешифровки (сдвиг по алфавиту -> 0, слева направо)"""
    G=[];x=0;n=max(len(txt),1)
    for i,ch in enumerate(txt):
        if ch==' ': x+=int(z*.34); continue
        adv=glyph(ch,z,col,fam)[1]; al=1; c2=ch; dy=0
        if p is not None:
            q=min(max((p*1.6-i/n*.6),0),1); off=int(round((1-q)*4)); al=min(1,q*2.2); dy=(1-min(1,q*1.6))*z*.12
            if off and ch in AB: c2=AB[(AB.index(ch)+off)%len(AB)]
        g=glyph(c2,z,col,fam)[0]; wob=((i*37)%5-2)*z*.006; G.append((g,x+(adv-g.shape[1]+20*.9)/2-9,wob+dy,al)); x+=adv+int(z*tr)
    o=np.zeros((int(z*1.7),x+60,4),np.float32)
    for g,gx,gy,al in G:
        gx=int(gx+30-0); gy=int(gy+z*.1); h,w=g.shape[:2]; w=min(w,o.shape[1]-gx); gx=max(gx,0); r=o[gy:gy+h,gx:gx+w]; g=g[:r.shape[0],:r.shape[1]]*al; r*=1-g[...,3:]; r+=g
    return o
def tsh(s,z): return shadow(s,dy=max(3,int(z*.09)),b=z*.085,o=.6,pad=int(z*.5))
@lru_cache(256)
def text(txt,z,col=(255,255,255)): return tsh(line(txt,z,col),z)
def textp(txt,z,col,p): return text(txt,z,col) if p>=1 else tsh(line(txt,z,col,p),z)
# ---------- графика ----------
def sup(w,h,fn,k=2):
    im=Image.new('RGBA',(w*k,h*k),(0,0,0,0)); fn(ImageDraw.Draw(im),k); a=cv2.cvtColor(np.array(im.resize((w,h),Image.LANCZOS)),cv2.COLOR_RGBA2BGRA); return prem(a)
@lru_cache(None)
def plate(sku):
    t=line(sku,62,(92,116,232)); w,h=t.shape[1]+50,112; r=np.random.default_rng(int(sku)%9999)
    def d(D,k):
        top=[(x,8+r.integers(0,7)) for x in range(6,w-4,26)]; bot=[(x,h-10-r.integers(0,8)) for x in range(w-6,4,-26)]; D.polygon([(x*k,y*k) for x,y in top+bot],fill=(255,255,255,255))
    s=sup(w,h,d); th,tw=t.shape[:2]; y=(h-th)//2+4; y0=max(0,y); t=t[y0-y:][:h-y0]; x=(w-tw)//2; q=s[y0:y0+len(t),x:x+tw]; q*=1-t[...,3:]; q+=t; return shadow(s,dy=9,b=10,o=.45,pad=40)
@lru_cache(None)
def crate(front):
    w,h=700,760
    def d(D,k):
        p=lambda *a:[(x*k,y*k) for x,y in a]
        if not front: D.polygon(p((60,10),(640,10),(690,70),(10,70)),fill=(70,140,10,255)); D.polygon(p((84,22),(616,22),(655,70),(45,70)),fill=(48,104,6,255)); return
        D.polygon(p((40,110),(660,110),(615,760),(85,760)),fill=(122,208,12,255)); D.polygon(p((40,110),(660,110),(656,150),(44,150)),fill=(92,172,6,255))
        for x in (150,420): D.rounded_rectangle([x*k,210*k,(x+130)*k,600*k],22*k,fill=(108,192,8,255),outline=(96,176,6,255),width=5*k)
        D.rounded_rectangle([4*k,64*k,696*k,122*k],12*k,fill=(140,226,24,255)); D.rounded_rectangle([4*k,64*k,696*k,80*k],8*k,fill=(176,244,70,255))
        for x in (14,668): D.arc([x*k,170*k,(x+20)*k,300*k],0,360,fill=(70,80,90,255),width=6*k)
    return shadow(sup(w,h,d),o=.3) if front else shadow(sup(w,h,d),o=0)
@lru_cache(None)
def rr(w,h,r):
    im=Image.new('L',(w*2,h*2),0); ImageDraw.Draw(im).rounded_rectangle([0,0,w*2-1,h*2-1],r*2,fill=255); return np.array(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255
def glass(f,cx,cy,w,h,z,al=1):
    w2,h2=int(w*z),int(h*z); x0,y0=int(cx-w2/2),int(cy-h2/2); m=rr(w2,h2,int(44*z)); edge=np.clip(m-cv2.erode(m,np.ones((5,5))),0,1); g=np.linspace(1,0,w2,dtype=np.float32)[None]*np.linspace(1,.2,h2,dtype=np.float32)[:,None]
    a,b,c,d=max(0,x0),min(W,x0+w2),max(0,y0),min(H,y0+h2)
    if b<=a or d<=c: return
    s=np.s_[c-y0:d-y0,a-x0:b-x0]; r=f[c:d,a:b]; q=blur(r.copy(),20); q=q*.74+np.array([255,246,236],np.float32)*.26; M=(m[s]*al)[...,None]; r[:]=r*(1-M)+q*M; E=(edge[s]*(.25+.75*g[s])*al)[...,None]; r[:]=r*(1-E)+255*E
@lru_cache(None)
def phone():
    w,h=800,1500; c=C['cta']
    def d(D,k):
        R=lambda b,r,**q:D.rounded_rectangle([v*k for v in b],r*k,**q)
        R((0,300,10,400),4,fill=(120,124,132,255)); R((790,330,800,480),4,fill=(120,124,132,255))
        R((5,0,795,1600),104,fill=(196,200,208,255)); R((12,7,788,1600),98,fill=(58,60,66,255)); R((20,15,780,1600),90,fill=(6,7,12,255)); R((38,33,762,1600),74,fill=(14,18,32,255)); R((285,58,515,120),31,fill=(0,0,0,255))
        for i in range(4): D.rectangle([(590+i*11)*k,(100-8-i*5)*k,(597+i*11)*k,100*k],fill=(255,255,255,255))
        R((655,78,704,102),7,fill=(255,255,255,255)); R((70,235,730,241),3,fill=(40,50,80,255))
        for i in range(4): y=275+i*265; R((70,y,730,y+240),34,fill=(26,34,58,255)); R((88,y+18,292,y+222),26,fill=(122,190,240,255))
    s=sup(w,h,d)
    def t(x,y,tx,z,col): a=line(tx,z,col,fam='mont',tr=0); a=a[:,:730-x] if x<700 else a; q=s[y:y+a.shape[0],x-30:x-30+a.shape[1]]; q*=1-a[...,3:]; q+=a
    t(100,62,'21:07',34,(255,255,255)); a=line(c['header'],44,(255,255,255),fam='mont',tr=0); x=(w-a.shape[1])//2; q=s[152:152+a.shape[0],x:x+a.shape[1]]; q*=1-a[...,3:]; q+=a
    for i,(n,l) in enumerate(c['list']):
        y=275+i*265; im=asset(n,180,False); hh,ww=im.shape[:2]; yy=y+120-hh//2; q=s[yy:yy+hh,100:100+ww]; q*=1-im[...,3:]; q+=im
        t(320,y+48,l,36,(255,255,255)); t(320,y+112,n,50,(120,190,255))
    return shadow(s,dy=10,b=30,o=.35,pad=60)
# ---------- кисть-вспышка ----------
@lru_cache(None)
def brush(k):
    r=np.random.default_rng(40+k); m=np.zeros((960,540),np.uint8)
    def st(pts,th): 
        for a,b in zip(pts,pts[1:]):
            n=int(np.hypot(b[0]-a[0],b[1]-a[1])/5)+1
            for j in range(n+1): u=j/n; x,y=a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u; cv2.circle(m,(int(x+r.normal(0,1.5)),int(y+r.normal(0,1.5))),max(2,int(th*(.75+.3*np.sin(u*3)+r.normal(0,.07)))),255,-1)
    if k==0:
        for cx,cy,q,th in ((300,90,120,8),(310,470,130,10)): st([(cx-q*.6,cy-q),(cx+q*.7,cy+q)],th); st([(cx+q*.5,cy-q*1.1),(cx-q*.5,cy+q*1.2)],th)
        for a in np.linspace(0,np.pi,6)[:-1]: st([(310-80*np.cos(a),860-80*np.sin(a)),(310+80*np.cos(a),860+80*np.sin(a))],13)
    if k==1:
        for y in range(10,960,50):
            if 190<y<400 or 500<y<560 or 690<y<800: continue
            e=r.integers(0,90,2); st([(-10+(e[0] if 130<y<850 else 0),y),(550-(e[1] if 130<y<850 else 0),y+r.integers(-12,12))],30)
        st([(160,610),(300,570),(260,660),(420,640)],24)
    if k==2: st([(-10,760),(90,480)],34); st([(200,760),(400,470)],36); st([(330,640),(520,560),(470,780)],32); st([(160,385),(185,365)],20); st([(0,420),(180,390)],3)
    if k==3: st([(20,60),(70,130)],38); st([(400,420),(190,740)],40); st([(170,770),(400,760)],34); st([(-10,600),(30,690)],26)
    n=cv2.resize(r.random((960,90)).astype(np.float32),(540,960)); a=cv2.GaussianBlur(m,(0,0),2.2).astype(np.float32)/255; a=np.clip((a-.25-.35*n)*5,0,1); a=np.maximum(a,cv2.GaussianBlur(a,(0,0),16)*.55); return cv2.resize(a,(W,H))[...,None]
def flash(f,t):
    for F in FL:
        k=int(round((t-F)*FPS))
        if k in(0,1): a=brush(k); return f*(1-a)+255*a
        if 2<=k<=6: return np.full_like(f,253.)
        if k in(11,12,13): a=brush(2 if k<13 else 3); return f*(1-a)+255*a
    return f
SW=5/FPS  # смена сцены внутри белого
# ---------- сцены ----------
def frame(t):
    z=zoom(t); cx,cy=W/2,H/2; cta=FL[-1]+SW
    X=lambda x:cx+(x-540)*z; Y=lambda y:cy+(y-960)*z
    if t>=cta:
        f=background(t,z,1); u=t-cta; p=ex(u/.42); v=(ex((u+.016)/.42)-ex((u-.016)/.42))*1300
        put(f,phone(),X(540),Y(1630+1300*(1-p)),z*.96,mb=(0,v*z) if v>25 else 0)
        T=C['cta']['title']; 
        if u>.3: put(f,textp(T[0],168,(255,255,255),(u-.3)/.6),X(540),Y(560),z)
        if u>.5: put(f,textp(T[1],140,(255,238,0),(u-.5)/.6),X(540),Y(715),z)
    elif t>=FL[0]+SW:
        i=max(j for j in range(3) if t>=FL[j]+SW); f=block(C['blocks'][i],t,t-FL[i]-SW,z,X,Y)
    else: f=background(t,z); hook(f,t,z,X,Y)
    s=undist(K_FG,1); f=remap(f,PX*s*1.0+cx,PY*s+cy)
    return flash(f,t)
def hook(f,t,z,X,Y):
    h=C['hook']
    if t<h['end']:
        w=[x for x in h['words'] if t>=x[1]][-1]; put(f,text(w[0],150),X(540),Y(960),z); return
    if t<h['bin_out']+.25:
        u=t-h['old_in']; q=(t-h['throw'])/.5; b=ex((t-h['bin_in'])/.35); o=ei((t-h['bin_out'])/.22)
        bx,by,br=X(540),Y(1790+(1-b)*520+o*600),(1-b)*-24; bz=z*.9
        if b>0 : put(f,crate(False),bx,by,bz,br)
        if q<1:
            s=back(u/.22) if u<.22 else 1; e=ei(q); 
            for k,(n,ox,oy,w,r0) in enumerate((('old_sw',-215,-10,500,-7),('old_tee',150,30,600,5))):
                sc=s*(1-.74*e); a=np.radians(-75*e); x=(ox*np.cos(a)-oy*np.sin(a))*sc; y=(ox*np.sin(a)+oy*np.cos(a))*sc; hop=-130*np.sin(min(max(q,0),1)*np.pi)*(1-e)
                put(f,asset(n,w),X(540+x),Y(860+y+hop+e*640),z*sc,r0-75*e-(40*max(0,q-.6) if q>0 else 0),mb=(0,46*e) if q>.35 else 0)
        if b>0: put(f,crate(True),bx,by,bz,br)
    p=C['promise']
    if t>=p['t']+.05:
        for i,l in enumerate(p['lines']):
            q=(t-p['t']-.05-i*.13)/.5
            if q>0: put(f,textp(l,92,(255,255,255),q),X(540),Y(840+i*122),z)
def block(b,t,u,z,X,Y):
    ph=b['photos']; f=background(t,z); nx,ny=b['grid']; cw,ch,iw=(500,600,478) if nx==2 else (640,480,530); w,h=nx*cw+(20 if nx==2 else 60),ny*ch+70; outs=ny>2
    glass(f,540*0+W/2,H/2,w,h,z)
    for k,n in enumerate(b['items']):
        c,r=k%nx,k//nx; side=(-1 if c==0 else 1) if nx==2 else (-1 if r%2==0 else 1); d=r*.035; p=ex((u+.05-d)/.38); dp=ex((u+.066-d)/.38)-ex((u+.034-d)/.38)
        x=540+(c-(nx-1)/2)*cw+side*760*(1-p); y=960+(r-(ny-1)/2)*ch-16; v=side*760*dp; put(f,asset(n,iw),X(x),Y(y),z,mb=(v*z,0) if abs(v)>18 else 0)
        q=(t-b['tags_at']-k*.13)/.33
        if q>0: e=eo(q); put(f,plate(n),X(540+(c-(nx-1)/2)*cw),Y(y+ch*.33),z*e*(.92 if nx==2 else 1.05),-65*(1-e)+(-2 if k%2 else 1.5))
    if ph and t>=ph[0][1]:
        q=eo((t-ph[0][1])/.22); g=blur(f,15*q); f[:]=g
        for n,t0,x,y,w,r in ph:
            u=(t-t0)/.2
            if u>0: e=eo(u); put(f,asset(n,w,True,.03),X(x),Y(y),z*(.25+.75*e),r+(1-e)*8,mb=(0,40*(1-e)) if u<.7 else 0)
    return f
def render(n):
    t=n/FPS; k=any(0<=int(round((t-F)*FPS))<=13 for F in FL); d=abs(zoom(t+.5/FPS)-zoom(t))/zoom(t); m=5 if d>.02 else 3 if d>.007 and not k else 1
    a=sum(frame(t+(i/m)*.5/FPS) for i in range(m))/m if m>1 else frame(t)
    return np.clip(a+.5,0,255).astype(np.uint8)
if __name__=='__main__':
    if sys.argv[2]=='--still': [cv2.imwrite(f'{sys.argv[3]}_{float(x):05.2f}.png',render(int(round(float(x)*FPS)))) for x in sys.argv[4:]]; sys.exit()
    f0,f1=(int(sys.argv[3]),int(sys.argv[4])) if len(sys.argv)>4 else (0,int(C['dur']*FPS))
    e=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-c:v','libx264','-threads','1','-preset','veryfast','-crf','8','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',sys.argv[2]],stdin=subprocess.PIPE)
    for n in range(f0,f1): e.stdin.write(render(n).tobytes())
    e.stdin.close(); sys.exit(e.wait())
