# Текстуры блоков по листу «01 / МАТЕРИАЛЫ»: мозаика из кубиков 8 px, рельеф со светлой кромкой и тенью. 256 px на 4 блока, бесшовно.
# Запуск: python3 tools/gen_blocks.py
import numpy as np, os
from PIL import Image
H0=os.path.dirname(os.path.abspath(__file__)); T=H0+'/../assets/textures/'; N=256; P=8; M=N//P
Y,X=np.mgrid[0:N,0:N]; R=np.random.default_rng(4)
hx=lambda s: np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
up=lambda a: np.repeat(np.repeat(a,P,0),P,1)                       # кубики -> пиксели
def noise(cx,cy=None,oct=3,n=M):                                   # бесшовный шум 0..1 по кубикам
    cy=cy or cx; y0,x0=np.mgrid[0:n,0:n]; o=np.zeros((n,n)); a=1.
    for k in range(oct):
        nx,ny=min(cx*2**k,n),min(cy*2**k,n); g=R.random((ny,nx)); fx,fy=x0*nx/n,y0*ny/n; x,y=fx.astype(int),fy.astype(int); u,v=fx-x,fy-y
        o+=a*((g[y,x]*(1-u)+g[y,(x+1)%nx]*u)*(1-v)+(g[(y+1)%ny,x]*(1-u)+g[(y+1)%ny,(x+1)%nx]*u)*v); a*=.5
    r=o.argsort(None).argsort().reshape(n,n)/(n*n-1); return r     # выровненная гистограмма: доля порога = доля площади
def pal(v,cols): c=np.array([hx(x) for x in cols]); return c[np.clip((v*len(c)).astype(int),0,len(c)-1)]
def mosaic(cols,low=5,rnd=.45): return up(pal(np.clip(noise(low,oct=3)*(1-rnd)+R.random((M,M))*rnd,0,.999),cols)).astype(float)
def put(c,mask,col): return np.where(mask[...,None],col,c)
RR=np.random.default_rng(77)                                       # свой генератор, чтобы рисунок текстур не менялся
def relief(name,h,cube=.30):                                       # RG — наклон грани, B — высота для рельефа в шейдере
    h=h.astype(float); lo,hi=h.min(),h.max(); g=(h-lo)/max(hi-lo,1e-6); n=h.shape[0]; j=h<=lo+.01
    r=np.repeat(np.repeat(np.round(RR.random((n//P,n//P))*3)/3,P,0),P,1); g=np.where(j&(hi>lo),0,g*(1-cube)+r*cube)
    dx=np.roll(g,-1,1)-np.roll(g,1,1); dy=np.roll(g,-1,0)-np.roll(g,1,0); v=np.stack([-dx*1.5,-dy*1.5,np.ones_like(g)],-1); v/=np.linalg.norm(v,axis=-1,keepdims=True)
    Image.fromarray(np.clip(np.stack([v[...,0]*.5+.5,v[...,1]*.5+.5,g],-1)*255+.5,0,255).astype(np.uint8)).save(T+name+'_r.png',optimize=True)
def finish(name,c,h,grid=.10,edge=1.,deep=4,gain=1.):
    g=np.ones((N,N)); g[(Y%P==0)|(X%P==0)]=1-grid; g[(Y%P==1)|(X%P==1)]*=1+grid*.45
    l=np.ones((N,N)); u=lambda k,a: np.roll(h,k,a)
    l*=np.where(h>u(1,0),1+.34*edge,1)*np.where((h>u(2,0))&(h<=u(1,0)),1+.14*edge,1)          # верхняя кромка
    l*=np.where(h>u(-1,0),1-.34*edge,1)*np.where((h>u(-2,0))&(h<=u(-1,0)),1-.16*edge,1)       # нижняя
    l*=np.where(h>u(1,1),1+.16*edge,1)*np.where(h>u(-1,1),1-.20*edge,1)
    for k in range(1,deep+1): l*=np.where(h<u(k,0),1-.40*edge*(1-k/(deep+1)),1)                # тень сверху
    for k in(1,2): l*=np.where(h<u(k,1),1-.16*edge,1)
    if name not in('water','wall_dark','cloth','rope'): relief(name,h,.18 if name in('metal','corrugated','roof') else .30)
    c=np.clip(c*(g*np.clip(l,.34,1.5))[...,None]*gain,0,255); Image.fromarray(c.astype(np.uint8)).save(T+name+'.png',optimize=True)
def stones(rows,wmin,wmax,gap=2,cut=.3):                           # неровная кладка по кубикам: номер камня и высота
    ids=np.zeros((M,M),int); y=0; k=1
    for r in rows:
        x=int(R.integers(0,M)); left=M
        while left>0:
            w=int(R.integers(wmin,wmax+1)); w=left if left-w<wmin else w
            for i in range(w): ids[y:y+r,(x+i)%M]=k
            x+=w; left-=w; k+=1
        y+=r
    I=up(ids); e=np.zeros((N,N),bool)
    for d in range(1,gap): e|=(I!=np.roll(I,d,0))|(I!=np.roll(I,d,1))
    e|=(I!=np.roll(I,-1,0))|(I!=np.roll(I,-1,1)); lv=1+(R.random(k+1)*2).astype(int); h=np.where(e,0,lv[I]*2)
    edge=(ids!=np.roll(ids,1,0))|(ids!=np.roll(ids,-1,0))|(ids!=np.roll(ids,1,1))|(ids!=np.roll(ids,-1,1)); chip=up(edge&(R.random((M,M))<cut*.35)); h=np.where(chip&~e,h-1,h)
    return I,h,R.random(k+1)[I],e
def patch(frac,low=5): return up(noise(low,oct=3)>1-frac)
SAND=['8F6C3C','A07B46','AE8850','BC955B','C9A266','D4AF74']
def sandstone(lo=6,hi=12,rows=(6,5,7,5,4,5)): 
    I,h,v,e=stones(rows,lo,hi); c=mosaic(SAND[1:],4,.5)*(.90+.2*v)[...,None]; wear=patch(.12,7); c=put(c,wear,mosaic(['96763F','A5824A'])); return put(c,e,hx('4E3A20')),h+wear*0
c,h=sandstone(); finish('sandstone',c,h,gain=1.06)
# штукатурка поверх кладки: крупные ступенчатые сколы
b,bh=sandstone(); m=up(noise(3,oct=1)>.045); p=mosaic(['C9BBA4','D2C5AF','D9CDB8','DED3C0','E3D9C7'],4,.35); stain=patch(.10,6); p=put(p,stain,mosaic(['BFAF95','C7B89F'])); c=np.where(m[...,None],p,b); finish('plaster',c,np.where(m,9+stain*0-up(noise(4,oct=1)>.97)*1,bh),grid=.055,edge=.9)
# мостовая: светлые плиты с потёртостями
I,h,v,e=stones((8,8,8,8),7,13); c=mosaic(['948C80','9F978A','A9A194','B2AA9D','BAB3A6'],5,.45)*(.9+.17*v)[...,None]; c=put(c,patch(.14,6),mosaic(['A58F6F','B29B79'])); c=put(c,e,hx('4B463E')); finish('paving',c,h,grid=.08,edge=.8)
# мшистый камень канала
I,h,v,e=stones((6,7,6,6,7),5,10,cut=.6); c=mosaic(['6D6C72','787780','83828A','8E8D94','98979C'],6,.5)*(.88+.22*v)[...,None]; gr=(h==0)|(up(noise(7)>.84)&(h<3)); c=put(c,gr,mosaic(['5A611F','6B7325','7A832C','878F38'],6,.8)); finish('moss',c,np.where(gr,1,h+2))
# бирюзовая глазурь: сбитые углы, на части плиток знак точки
def tile(name,pat):
    ix,iy=X%64,Y%64; e=(ix<2)|(iy<2)|(ix>62)|(iy>62); k=(X//64)+(Y//64)*4; v=R.random(16)[k]; c=mosaic(['1C5560','22636B','2A7276','347F80','418C89'],6,.55)*(.9+.22*v)[...,None]; h=np.where(e,0,4)
    d=np.minimum(np.minimum(X//P%8,7-X//P%8),np.minimum(Y//P%8,7-Y//P%8)); worn=up(noise(6)>.80)&(d<2); c=put(c,worn,mosaic(['B08A5E','BF9A6C','CBA97C'],6,.8)); h=np.where(worn&~e,3,h)
    for a,row in enumerate(pat):
        for b,q in enumerate(row):
            if q!='.': z=((X//P%8)==b+1)&((Y//P%8)==a+1)&(((X//64)+(Y//64))%2==0)&~e; c=put(c,z,hx('E6DFCB')); h=np.where(z,5,h)
    finish(name,put(c,e,hx('8E7B5C')),h,grid=.09)
tile('tile_step',["....##","....##","..##..","..##..","##....","##...."]); tile('tile_ring',[".####.","##..##","#....#","#....#","##..##",".####."])
# бетон: выбоины и выступы
h=np.full((N,N),4); pit=up(R.random((M,M))<.035); nub=up(R.random((M,M))<.02); big=patch(.07,6); h=h-pit*3+nub*1-big*2; c=mosaic(['8A8580','938E89','9B9791','A39F99','AAA69F'],4,.55); c=put(c,big,mosaic(['7E7974','86817B'])); c=put(c,pit,hx('5B5752')); c=put(c,nub,hx('BDB8AE')); sl=(X%128<2)|(Y%128<2); finish('concrete',put(c,sl,hx('5F5B56')),np.where(sl,0,h),grid=.08,edge=.8)
# песок
h=up((noise(6)*4).astype(int)); finish('sand',mosaic(['C19A5E','CBA569','D5B075','DEBB82','E5C591'],5,.5),h,edge=.55,deep=2)
# доски
row=Y//32; iy=Y%32; off=np.array([0,11,21,6,27,16,3,23])[row]*P; ix=(X+off)%N; e=(iy<2)|(iy>30)|(ix<2); v=np.array([.35,.8,.1,.6,.95,.25,.7,.45])[row]
g=up(pal(np.clip(.55*noise(4,32,2)+.45*noise(8,32,1)*1,0,.999),['7A4E2A','8A5A32','98663A','A57244','B07D4D'])).astype(float)*(.84+.3*v)[...,None]; kn=up(R.random((M,M))<.018)&(iy>8)&(iy<24); g=put(g,kn,hx('5A371C')); nail=((ix//P==1)|(ix//P==30))&(iy//P==1); g=put(g,nail,hx('98938C')); finish('planks',put(g,e,hx('2E1C0F')),np.where(e,0,3+(v*2).astype(int))+nail*2-kn*1)
# металл: листы с болтами и заплатками стёртой краски
def metal(name,cols,worn,bolt='8B8994',frac=.16,gap='17171C'):
    I=(X//128)+(Y//64)*2; ix,iy=(X+(Y//64%2)*0)%128,Y%64; e=(ix<2)|(iy<2)|(ix>126)|(iy>62); c=mosaic(cols,4,.4); c=put(c,patch(frac,5),mosaic(worn,6,.7)); b=((ix//P==1)|(ix//P==14))&((iy//P==1)|(iy//P==6)); c=put(c,b,hx(bolt)); finish(name,put(c,e,hx(gap)),np.where(e,0,3)+b*3,grid=.07)
metal('metal_dark',['3D3D49','44444F','4A4A56','51515C'],['5C5B66','686670']); metal('metal_amber',['B0782A','BD8430','C98F37','D39A42'],['8A6233','E0B469'],'E5C07C'); metal('copper',['3E7A68','488A75','529783','5CA38E'],['8A5536','9A6240','A86E49'],'A3A098',.48,'2A211A')
# гофра: контейнеры и стены
def corr(name,cols,rust,frac):
    k=X%16; h=np.select([k<2,k<4,k<10,k<12],[1,2,3,2],0); c=mosaic(cols,4,.3); low=up(noise(10,3,2)*.55+np.repeat(np.linspace(0,1,M)[:,None]%.5*2,M,1)*.45>1-frac); c=put(c,low,mosaic(rust,8,.8)); finish(name,c*np.select([k<2,k<10,k<12],[.8,1.06,.84],.62)[...,None],h,grid=.07,edge=.5,deep=1)
corr('metal',['35685F','3C746A','448075','4C8A7E'],['7A4A2C','8B5733','6D4028'],.16); corr('corrugated',['7D7C84','88878E','929198','9C9BA1'],['7D4427','93532F','A56239'],.36); corr('wall_dark',['2A2B30','2E2F34','323338','37383D'],['26272B','3E3E42'],.15)
# черепица рядами
r=Y//32; iy=Y%32; ix=(X+(r%2)*16)%32; k=((X+(r%2)*16)%N)//32+r*8; v=R.random(64)[k]; prof=np.select([ix<4,ix<8,ix<24,ix<28],[1,3,5,3],1); lip=(iy>=24); h=prof+lip*3+(v*2).astype(int); c=mosaic(['8E3F26','9E4A2D','AD5534','B9603D','C46C48'],6,.6)*(.84+.3*v)[...,None]; finish('roof',c*np.select([ix<3,ix<24],[.6,1.04],.82)[...,None],h,edge=.85)
# резина, канат, ткань, ремни
finish('rubber',mosaic(['232328','29292F','303037'],6,.6),up((np.indices((M,M)).sum(0)%4<1)*1+0)); k=(X+Y*1)%16; finish('rope',mosaic(['A0834F','B2945D','C3A56D','D0B47E'],6,.6),np.where(k<3,0,2+(k>7)),grid=.04)
w=np.where((X//2+Y//2)%2,1.05,.95)[...,None]; c=mosaic(['5E5F37','65663C','6C6D42','737448'],3,.2)*w; st=((X%128//4==2)&(Y%16<10))|((Y%128//4==3)&(X%16<10)); sm=(X%128<2)|(Y%128<2); c=put(c,st,hx('C9B47E')); finish('cloth',put(c,sm,hx('35361E')),np.where(sm,0,2)+st*1,grid=.02)
# вода
v=np.clip(.6*noise(4,10,3)+.4*noise(8,32,1),0,.999); finish('water',up(pal(v,['1D5068','235B74','2A6780','33748B','3F8396','5A9DA8'])).astype(float),np.zeros((N,N)),grid=.04)
# ящик и ставня: цельная грань, снята с листа
im=Image.open(H0+'/concept/materials.png').convert('RGB')
def face(name,i,side,gain):
    x,y=[186,478,771,1072][i%4],[99,370,645,922][i//4]; h=113; q=[(x-h,y+54),(x,y+108),(x,y+246),(x-h+2,y+190)] if side=='L' else [(x,y+108),(x+h,y+54),(x+h-2,y+190),(x,y+246)]
    a=im.transform((N//2,N//2),Image.QUAD,[c for p in(q[0],q[3],q[2],q[1]) for c in p],Image.BICUBIC); Image.fromarray(np.clip(np.array(a,float)*gain+4,0,255).astype(np.uint8)).save(T+name+'.png'); q=np.array(a.convert('L'),float); q=sum(np.roll(q,(i,j),(0,1)) for i in range(-2,3) for j in range(-2,3))/25; q=np.round(q.argsort(None).argsort().reshape(q.shape)/q.size*2); relief(name,q,.0)
face('crate',7,'R',1.45); face('shutter',5,'L',1.2)
