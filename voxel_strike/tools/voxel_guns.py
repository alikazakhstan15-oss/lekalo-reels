# Оружие VOXEL STRIKE: лист tools/concept/weapons.png -> воксели -> объёмные модели (.json для import_models.gd), текстуры, значки.
# Запуск: GLB_DIR=<папка> python3 tools/voxel_guns.py
import numpy as np, json, os
from PIL import Image
from scipy import ndimage as nd
H=os.path.dirname(os.path.abspath(__file__)); OUT=H+'/../assets/models/'; ICO=H+'/../assets/icons/'; SRC=os.environ.get('GLB_DIR','/tmp/voxel_glb'); os.makedirs(SRC,exist_ok=True)
C=5; TX=2                                  # пикселей листа на воксель; текселей на воксель у торцов
# id: рамка на листе, длина м, верх рукояти, цевьё под левую кисть, магазин
G={'roy':((150,30,412,246),.44,(232,140),(325,128),(216,184,264,246)),'mp9':((566,24,886,246),.52,(672,142),(795,160),(642,194,694,246)),'mp7':((1024,20,1382,246),.58,(1160,142),(1292,158),(1132,190,1184,246)),
'mp5sd':((52,304,466,500),.72,(175,412),(385,388),(240,410,306,500)),'ump45':((526,302,918,502),.68,(676,412),(838,402),(748,414,816,502)),'p90':((994,302,1400,482),.60,(1188,424),(1290,440),(1108,352,1306,376)),
'bizon':((24,566,464,728),.74,(156,670),(330,706),(236,650,420,708)),'rif':((492,572,942,746),.90,(626,652),(798,640),(692,640,796,746)),'galil':((976,560,1426,742),.88,(1090,664),(1262,644),(1160,650,1226,742)),
'famas':((32,808,458,998),.80,(208,922),(310,900),(98,910,156,998)),'m4a4':((486,814,926,1000),.86,(614,930),(795,900),(672,916,744,1000)),'m4a1s':((952,814,1430,998),.98,(1072,926),(1228,892),(1132,918,1192,998))}
def key(im):                               # фон листа: тёмное без тонких швов между деталями
    d=im.astype(int).max(2)<36; bg=nd.binary_opening(np.pad(d,4,mode='edge'),np.ones((8,8)))[4:-4,4:-4]; n,k=nd.label(bg); e=set(np.r_[n[0],n[-1],n[:,0],n[:,-1]])
    for i in range(1,k+1):
        if i not in e and (n==i).sum()<130: bg[n==i]=False
    m=~bg; n,k=nd.label(m); z=nd.sum(m,n,range(1,k+1)); md=nd.median(im.max(2),n,range(1,k+1)); return np.isin(n,1+np.where((z>500)&(np.array(md)>48))[0])
def cells(img,m):
    h,w=m.shape[0]//C,m.shape[1]//C; f=m[:h*C,:w*C].reshape(h,C,w,C).mean((1,3))>.5; n,k=nd.label(f,np.ones((3,3))); z=nd.sum(f,n,range(1,k+1)); f=np.isin(n,1+np.where(z>20)[0]); f=nd.binary_closing(np.pad(f,2),np.ones((3,1)))[2:-2,2:-2]
    n,k=nd.label(nd.binary_fill_holes(f)&~f); z=nd.sum(n>0,n,range(1,k+1)); return f|np.isin(n,1+np.where(np.array(z)<14)[0])
def drawn(w,h,parts,seed):                 # для стволов, которых нет на листе: тот же приём, но по списку брусков
    r=np.random.default_rng(seed); g=np.zeros((h,w,3)); m=np.zeros((h,w),bool); t=np.zeros((h,w),int)
    for x0,y0,x1,y1,c,d in parts: col=[int(c[i:i+2],16) for i in(0,2,4)]; g[y0:y1,x0:x1]=col; m[y0:y1,x0:x1]=c!='000000'; t[y0:y1,x0:x1]=d
    big=np.repeat(np.repeat(g,C,0),C,1); b=np.repeat(np.repeat(r.choice([.86,.94,1,1.06,1.15],(h//2+1,w//2+1)),2*C,0),2*C,1)[:h*C,:w*C]; big*=b[...,None]
    yy,xx=np.mgrid[0:h*C,0:w*C]; big*=np.where((yy%(2*C)==0)|(xx%(2*C)==0),.86,1)[...,None]
    M=np.repeat(np.repeat(m,C,0),C,1); T=np.repeat(np.repeat(t+m*1+(g.sum(2)*.01).astype(int)*20,C,0),C,1)
    up=(T!=np.roll(T,2,0)); dn=(T!=np.roll(T,-2,0)); big*=np.where(up,1.35,1)[...,None]; big*=np.where(dn&~up,.68,1)[...,None]; return np.clip(big,0,255).astype(np.uint8),m,t
def build(name,tex,f,th,L,grip,hand,mag,bolt):
    h,w=f.shape; s=L/(np.where(f.any(0))[0][-1]-np.where(f.any(0))[0][0]+1)        # метров на воксель
    parts={'body':f.copy(),'mag':np.zeros_like(f)}; x0,y0,x1,y1=mag; parts['mag'][y0:y1,x0:x1]=f[y0:y1,x0:x1]; parts['body']&=~parts['mag']
    TH,TW=tex.shape[:2]; W=512; A=np.zeros((512,W,3),np.uint8); A[:TH,:TW]=tex; sx,sy,row=0,TH+2,0; rng=np.random.default_rng(5); out={}
    solid=nd.distance_transform_edt(~f,return_distances=False,return_indices=True)
    def strip(cols,n):                     # торец: цвета кромки по длине, n вокселей поперёк, блики на рёбрах
        nonlocal sx,sy,row
        k=len(cols); a=np.repeat(np.repeat(np.array(cols,float)[None],n,0),1,1); a=a*rng.choice([.86,.95,1,1.05,1.14],(n,k))[...,None]; a=np.repeat(np.repeat(a,TX,0),TX,1); a[0]*=1.3; a[-1]*=1.3
        q,p=a.shape[:2]
        if sx+p+2>W: sx=0; sy+=row+2; row=0
        assert sy+q<=512,name; A[sy:sy+q,sx:sx+p]=np.clip(a,0,255); u=(sx,sy,p,q); sx+=p+2; row=max(row,q); return u
    def P(x,y,z): return [z*s,-(y-grip[1])*s,-(x-grip[0])*s]
    def part(mask,org=(0,0)):
        v=[];n=[];uv=[];ix=[]
        def quad(pts,nn,u):
            b=len(v); v.extend([[p[0],p[1]-org[1],p[2]-org[0]] for p in pts]); n.extend([nn]*4); uv.extend(u); ix.extend([b,b+1,b+2,b,b+2,b+3])
        T=np.where(mask,th,0)
        for t in sorted(set(T[T>0].ravel())):           # боковины: одинаковая толщина сливается в крупные прямоугольники
            left=T==t
            while left.any():
                y,x=np.argwhere(left)[0]; e=x
                while e<w and left[y,e]: e+=1
                b=y
                while b<h and left[b,x:e].all(): b+=1
                left[y:b,x:e]=False; U=[[x*C/W,y*C/512],[e*C/W,y*C/512],[e*C/W,b*C/512],[x*C/W,b*C/512]]; z=t/2
                quad([P(x,y,z),P(x,b,z),P(e,b,z),P(e,y,z)],[1,0,0],[U[0],U[3],U[2],U[1]]); quad([P(x,y,-z),P(e,y,-z),P(e,b,-z),P(x,b,-z)],[-1,0,0],U)
        def col(x,y):                       # цвет с отступом внутрь, чтобы не брать контур
            c=tex[y*C:(y+1)*C,x*C:(x+1)*C].reshape(-1,3); return np.median(c,0)
        for dx,dy in((0,-1),(0,1),(-1,0),(1,0)):        # торцы и уступы между толщинами
            o=np.zeros_like(T); ys,xs=slice(max(0,-dy),h-max(0,dy)),slice(max(0,-dx),w-max(0,dx)); o[ys,xs]=T[slice(max(0,dy),h+min(0,dy)),slice(max(0,dx),w+min(0,dx))]
            D=np.where((T>o)&mask,T*100+o,0); seen=np.zeros_like(mask)
            for y,x in np.argwhere(D>0):
                if seen[y,x]: continue
                e=0
                while (0<=y+(e if dx else 0)<h and 0<=x+(e if dy else 0)<w) and D[y+(e if dx else 0),x+(e if dy else 0)]==D[y,x] and not seen[y+(e if dx else 0),x+(e if dy else 0)]: seen[y+(e if dx else 0),x+(e if dy else 0)]=True; e+=1
                t,q=T[y,x],o[y,x]; cs=[]
                for i in range(e):
                    a,b=x+(i if dy else 0),y+(i if dx else 0); a2,b2=a-dx,b-dy; cs.append(.35*col(a,b)+.65*col(a2,b2) if 0<=a2<w and 0<=b2<h and mask[b2,a2] else col(a,b))
                for lo,hi in([(-t/2,t/2)] if q==0 else [(-t/2,-q/2),(q/2,t/2)]):
                    u=strip(cs,max(1,round(hi-lo))); ua,ub,va,vb=(u[0]+.1)/W,(u[0]+u[2]-.1)/W,(u[1]+.1)/512,(u[1]+u[3]-.1)/512; nn=[0,-dy,-dx]
                    if dy: Y=y+(dy>0); p=[P(x,Y,lo),P(x+e,Y,lo),P(x+e,Y,hi),P(x,Y,hi)]
                    else: X=x+(dx>0); p=[P(X,y,lo),P(X,y+e,lo),P(X,y+e,hi),P(X,y,hi)]
                    U=[[ua,va],[ub,va],[ub,vb],[ua,vb]]
                    a=np.array(p); nr=np.cross(a[1]-a[0],a[2]-a[0])
                    if nr@np.array(nn)>0: p=p[::-1]; U=U[::-1]       # лицевая сторона в Godot по часовой
                    quad(p,nn,U)
        for i in range(0,len(ix),3):        # единый обход для боковин
            a,b,c=[np.array(v[j]) for j in ix[i:i+3]]
            if np.cross(b-a,c-a)@np.array(n[ix[i]])>0: ix[i+1],ix[i+2]=ix[i+2],ix[i+1]
        return dict(v=v,n=n,uv=uv,ix=ix)
    mc=((x0+x1)/2,y0); mo=P(mc[0],mc[1],0); out['mag']=part(parts['mag'],(mo[2],mo[1])); out['body']=part(parts['body'])
    bx,by=bolt; B=np.zeros_like(f); sv=th.copy(); B[by:by+2,bx:bx+7]=True; th[by:by+2,bx:bx+7]=sv[by:by+2,bx:bx+7].max()+2; tx=tex.copy(); tex[by*C:(by+2)*C,bx*C:(bx+7)*C]=(118,116,124); out['bolt']=part(B); tex[:]=tx; th[:]=sv
    ys=np.where(f[:,np.where(f.any(0))[0][-2]])[0]; r=np.where(f.any(0))[0]; pts=dict(muzzle=P(r[-1]+1,(ys[0]+ys[-1]+1)/2,0),l=P(*hand,0),mag=mo,eject=P(bx+3,by,th[by,bx]/2))
    out['points']={k:[round(float(x),4) for x in p] for k,p in pts.items()}
    Image.fromarray(A).save(OUT+name+'.png',optimize=True); json.dump(out,open(SRC+'/'+name+'.json','w'))
    i=np.zeros((h,w,4),np.uint8); i[f]=255; yy,xx=np.where(f); Image.fromarray(i[yy.min():yy.max()+1,xx.min():xx.max()+1]).resize(((xx.max()-xx.min()+1)*2,(yy.max()-yy.min()+1)*2),0).save(ICO+name+'.png')
    print(name,f.shape,'вокселей',int((f*th).sum()),'треугольников',sum(len(out[p]['ix']) for p in('body','mag','bolt'))//3,out['points'],flush=True)
def thick(f):
    d=nd.distance_transform_edt(np.pad(f,1))[1:-1,1:-1]; d=nd.maximum_filter(d,3)*f; return np.where(f,np.clip(np.round(d*1.15),2,6).astype(int)//2*2,0)
if __name__=='__main__':
    sheet=np.array(Image.open(H+'/concept/weapons.png').convert('RGB'))
    for n,((x0,y0,x1,y1),L,g,l,m) in G.items():
        im=sheet[y0:y1,x0:x1]; k=key(im); f=cells(im,k); hh,ww=f.shape; im=im[:hh*C,:ww*C].copy(); K=k[:hh*C,:ww*C]
        q=nd.distance_transform_edt(~(K&(im.max(2)>52)),return_distances=False,return_indices=True); im=np.where(K[...,None],im,im[q[0],q[1]])   # фон не просвечивает на кромках
        im=np.clip(im*1.18+6,0,255).astype(np.uint8); c=lambda p:((p[0]-x0)/C,(p[1]-y0)/C); r=[round((m[0]-x0)/C),round((m[1]-y0)/C),round((m[2]-x0)/C),round((m[3]-y0)/C)]; th=thick(f)
        if n=='bizon': th[r[1]:r[3],r[0]:r[2]]=np.where(f[r[1]:r[3],r[0]:r[2]],6,0)
        gx,gy=c(g); bx=int(min(gx+4,ww-9)); cy=[y for y in range(hh) if f[y,bx:bx+7].all()]; build(n,im,f,th,L,(gx,gy),c(l),r,(bx,cy[0]+4))
    D,E,M,X,T,K,W,G2='3c3b44','2a2a32','55535e','8a8894','c6ab7c','7f8a4a','e9e7df','48606e'
    im,f,t=drawn(40,29,[(2,3,37,10,M,6),(2,3,9,10,D,6),(3,4,4,9,X,6),(5,4,6,9,X,6),(7,4,8,9,X,6),(22,3,33,7,T,6),(24,4,26,6,E,6),(28,4,30,6,E,6),(2,2,5,3,E,4),(33,1,35,3,E,2),(37,5,39,8,E,4),(4,10,34,13,D,4),(24,11,33,12,E,4),(6,13,15,25,E,6),(5,17,14,25,E,6),(7,14,13,16,D,6),(4,20,13,28,E,6),(3,26,14,29,T,6),(15,13,16,17,D,2),(15,17,23,18,D,2),(22,13,23,17,D,2),(18,13,19,16,T,2),(13,6,14,7,W,6),(14,5,15,6,W,6),(15,4,16,5,W,6)],3)
    build('shtrih',im,f,np.where(f,t,0),.34,(10,13),(11,18),[4,22,14,29],(16,5))
    im,f,t=drawn(100,32,[(2,11,20,16,G2,4),(2,11,6,24,E,6),(6,16,10,23,G2,4),(10,16,14,20,G2,4),(8,8,20,11,T,4),(18,11,48,18,D,6),(20,18,46,20,E,4),(46,12,66,18,G2,6),(48,14,50,16,E,6),(53,14,55,16,E,6),(58,14,60,16,E,6),(66,13,92,16,M,4),(66,12,70,17,D,4),(92,12,99,17,E,6),(94,13,95,16,T,6),(97,13,98,16,T,6),(22,18,30,24,E,4),(21,22,29,28,E,4),(20,26,28,31,E,4),(31,20,32,25,D,2),(31,25,39,26,D,2),(38,20,39,25,D,2),(34,20,35,23,T,2),(40,20,50,28,M,4),(41,22,49,23,E,4),(41,25,49,26,E,4),(40,27,51,29,T,4),(24,2,46,7,E,4),(20,1,28,8,D,6),(42,0,52,9,D,6),(20,2,21,7,G2,6),(51,1,52,8,G2,6),(32,0,37,2,T,4),(27,7,30,11,M,4),(40,7,43,11,M,4),(24,12,26,13,W,6),(26,11,28,12,W,6)],9)
    build('linza',im,f,np.where(f,t,0),1.16,(27,18),(56,20),[40,20,51,29],(33,13))
    # пистолеты: x вправо — к дулу, рукоять внизу слева; (x0,y0,x1,y1,цвет,толщина), 000000 — дыра
    S,S2,O,O2='b9b6bb','8f8d95','5d6a3a','74824a'
    grip=lambda c,c2,x=4: [(x,13,x+10,18,c,6),(x-1,17,x+10,24,c,6),(x-2,23,x+9,29,c,6),(x+1,16,x+8,26,c2,6),(x+10,12,x+12,17,c,2),(x+10,17,x+19,18,c,2),(x+18,12,x+19,17,c,2),(x+13,12,x+14,16,S2,2)]
    sight=lambda e,c=E: [(3,2,6,4,c,4),(e-3,2,e-1,4,c,2)]
    PG=[('glock',40,[(2,4,37,10,D,6),(2,4,9,10,E,6),(4,5,5,10,M,6),(6,5,7,10,M,6),(20,4,27,6,M,6),(4,10,36,13,E,4),(28,12,35,13,M,4),*grip(D,E),*sight(36)],(10,13),[4,23,13,29],(16,6)),
    ('p250',37,[(2,4,34,10,S2,6),(2,4,9,10,M,6),(4,5,5,10,E,6),(6,5,7,10,E,6),(18,4,25,6,S,6),(30,5,33,8,M,6),(4,10,33,14,D,6),(26,11,32,13,E,6),*grip(D,T),*sight(33)],(10,13),[4,23,13,29],(15,6)),
    ('fiveseven',43,[(2,3,39,10,D,6),(3,4,10,9,E,6),(12,4,14,9,M,6),(16,4,18,9,M,6),(30,4,37,6,M,6),(4,10,38,13,T,6),(26,11,36,12,'a88d5f',6),*grip(T,'a88d5f'),*sight(38)],(10,13),[4,23,13,29],(20,6)),
    ('tec9',50,[(2,4,28,12,D,6),(2,3,6,11,E,6),(27,5,46,11,M,4),(29,6,31,10,E,4),(33,6,35,10,E,4),(37,6,39,10,E,4),(41,6,43,10,E,4),(45,6,49,10,E,6),(4,12,26,15,E,4),(22,14,29,21,E,4),(23,20,30,28,M,4),(23,27,31,30,D,4),*grip(E,M,5),*sight(44)],(11,13),[22,18,31,30],(14,6)),
    ('cz75',42,[(3,4,38,9,S,6),(3,4,10,9,S2,6),(5,5,6,9,M,6),(7,5,8,9,M,6),(21,4,28,6,M,6),(4,9,37,13,S2,6),(24,10,35,12,S,6),(28,13,34,22,D,4),(27,21,35,24,E,4),*grip(M,'7a4a2c'),*sight(37)],(10,13),[4,23,13,29],(17,6)),
    ('deagle',50,[(2,2,47,10,S,6),(2,2,11,10,S2,6),(4,3,5,9,M,6),(6,3,7,9,M,6),(8,3,9,9,M,6),(20,2,45,3,S2,6),(24,1,42,2,S2,4),(22,4,31,7,M,6),(36,8,46,9,S2,6),(4,10,44,14,S2,6),(30,11,42,13,S,6),(46,4,49,8,M,4),*grip(D,E,5),(4,0,7,2,E,4),(43,0,45,1,E,2)],(11,13),[5,23,14,29],(23,5))]
    for i,(n,w,q,g,m,b) in enumerate(PG):
        im,f,t=drawn(w+2,31,q,20+i); build(n,im,f,np.where(f,t,0),.34*w/40*(1.06 if n=='deagle' else 1),g,(g[0]+1,g[1]+5),m,b)
    # автоматы с оптикой и лёгкая снайперская
    im,f,t=drawn(84,36,[(2,12,40,22,O,6),(2,12,6,28,E,6),(6,20,24,27,O2,6),(8,14,20,18,O2,6),(40,12,56,18,O,6),(56,13,72,16,M,4),(72,12,80,17,E,4),(54,11,60,18,D,6),(30,8,56,12,D,4),(30,2,52,8,E,6),(28,1,33,9,M,6),(49,1,54,9,M,6),(36,1,42,2,S2,4),(12,24,22,35,D,4),(13,26,21,28,M,4),(13,30,21,32,M,4),(32,22,40,32,O,6),(33,24,39,30,O2,6),(40,22,52,23,O,2),(50,18,56,30,O,4),(51,20,55,29,O2,4),(43,18,44,21,S2,2),(24,14,30,17,E,6)],31)
    build('aug',im,f,np.where(f,t,0),.80,(36,22),(53,24),[11,26,23,35],(23,14))
    im,f,t=drawn(92,34,[(24,10,56,19,D,6),(2,11,6,24,E,6),(6,12,24,15,M,4),(6,20,16,23,M,4),(14,15,18,22,M,4),(28,12,40,16,M,6),(56,10,74,18,O,6),(58,12,61,16,O2,6),(63,12,66,16,O2,6),(68,12,71,16,O2,6),(74,12,86,15,M,4),(84,11,91,16,E,4),(78,8,80,12,E,2),(30,6,54,10,E,4),(32,1,50,7,D,6),(30,0,35,8,E,6),(47,0,52,8,E,6),(28,19,36,31,E,6),(29,21,35,29,M,6),(36,19,46,20,D,2),(39,20,40,23,S2,2),(45,18,46,22,D,2),(36,22,46,23,D,2),(46,19,56,24,T,4),(47,24,57,29,T,4),(49,28,59,33,T,4),(48,21,55,22,E,4)],32)
    build('sg553',im,f,np.where(f,t,0),.86,(32,19),(63,18),[46,20,59,33],(42,12))
    im,f,t=drawn(100,30,[(2,12,24,18,O,6),(2,12,5,25,E,6),(5,18,16,23,O,6),(10,9,22,12,O2,4),(22,12,60,18,O,6),(30,14,54,16,O2,6),(24,10,54,13,D,4),(54,10,94,13,M,4),(92,9,99,14,E,4),(60,13,72,15,O,4),(26,18,34,28,O,6),(27,20,33,26,O2,6),(34,18,44,19,D,2),(34,22,44,23,D,2),(43,18,44,23,D,2),(37,19,38,22,S2,2),(44,18,54,24,E,4),(45,20,53,22,M,4),(30,7,33,10,E,4),(46,7,49,10,E,4),(26,3,52,7,E,4),(22,2,29,8,D,6),(48,1,56,9,D,6),(36,1,41,3,S2,4),(36,11,42,15,S2,6)],33)
    build('ssg08',im,f,np.where(f,t,0),1.08,(30,18),(58,18),[44,19,54,25],(38,10))
