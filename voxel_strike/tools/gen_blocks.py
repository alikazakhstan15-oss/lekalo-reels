# Текстуры блоков VOXEL STRIKE: 256 px на 4 блока, бесшовные. Рельеф -> свет, тень в швах, светлые кромки.
# Запуск: python3 tools/gen_blocks.py
import numpy as np, os
from PIL import Image
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets/textures/'); N=256; B=64
Y,X=np.mgrid[0:N,0:N]; R=np.random.default_rng(11)
hx=lambda s: np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
def noise(cx,cy=None,oct=3):                      # бесшовный плавный шум 0..1
    cy=cy or cx; o=np.zeros((N,N)); a=1.; t=0
    for k in range(oct):
        nx,ny=cx*2**k,cy*2**k
        if max(nx,ny)>N: break
        g=R.random((ny,nx)); fx,fy=X*nx/N,Y*ny/N; x,y=fx.astype(int),fy.astype(int); u,v=fx-x,fy-y; u=u*u*(3-2*u); v=v*v*(3-2*v)
        o+=a*((g[y,x]*(1-u)+g[y,(x+1)%nx]*u)*(1-v)+(g[(y+1)%ny,x]*(1-u)+g[(y+1)%ny,(x+1)%nx]*u)*v); t+=a; a*=.5
    o/=t; return (o-o.min())/(o.max()-o.min())
def blur(a,r):
    f=np.fft.fftfreq(N); k=np.exp(-2*(np.pi*r)**2*(f[:,None]**2+f[None]**2)); return np.fft.ifft2(np.fft.fft2(a)*k).real
def px(a,s=2): return np.repeat(np.repeat(a[::s,::s],s,0),s,1)   # крупный пиксель
def bricks(w,h,shift,gap=2,r=3,wob=0.):           # высота 0..1, номер камня, координаты внутри
    d=(px(noise(16))-.5)*wob; yy=(Y+d)%N; row=(yy//h).astype(int); xx=(X+d+(row%2)*shift)%N; col=(xx//w).astype(int)
    ix,iy=xx%w,yy%h; e=np.minimum(np.minimum(ix,w-1-ix),np.minimum(iy,h-1-iy))
    return np.clip((e-gap+1)/r,0,1),row*64+col,ix,iy
def each(ids,lo=0,hi=1):                          # случайное число на камень
    u,i=np.unique(ids,return_inverse=True); return R.uniform(lo,hi,len(u))[i.reshape(ids.shape)]
def mix(a,b,m): return a*(1-m[...,None])+b*m[...,None]
def steps(v,cols):                                # ступенчатая палитра, пиксельный характер
    c=np.array([hx(x) for x in cols]); return c[np.clip((v*len(c)).astype(int),0,len(c)-1)]
def save(name,c,h,depth=1.,edge=1.,ao=1.):        # свет сверху-слева, затенение впадин, светлая кромка
    gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2; gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2
    l=1+np.clip((gx*.5+gy)*depth*.55,-.34,.30)*edge; o=1-np.clip(blur(h,5)-h,0,1)*.75*ao-np.clip(blur(h,1.6)-h,0,1)*.35*ao
    c=c*np.maximum(l*o,.62)[...,None]; c=np.round(c/5)*5; Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(T+name+'.png',optimize=True)
def cracks(n,steps_=46):
    m=np.zeros((N,N))
    for _ in range(n):
        x,y=R.integers(0,N,2); a=R.uniform(0,6.28)
        for i in range(int(R.integers(steps_//2,steps_))): a+=R.normal(0,.45); x+=np.cos(a)*1.3; y+=np.sin(a)*1.3; m[int(y)%N,int(x)%N]=1
    return m
grain=lambda k=.05:(1+(px(R.random((N,N)))-.5)*2*k)[...,None]
# штукатурка: мазки, сколы до кирпича, подтёки
n=noise(6,oct=4); c=steps(px(n),['DCCDB2','E4D7BE','E9DDC7','EEE4D0']); h=noise(24,oct=3)*.35
ch=px(noise(5,oct=5)); m=(ch>.93).astype(float); rim=((ch>.90)&(ch<=.93)).astype(float); bh,bid,_,_=bricks(32,16,16,1,2)
c=mix(c,mix(hx('8d765f')*np.ones((N,N,3)),hx('B9835A')*each(bid,.85,1.12)[...,None],bh),m); c=mix(c,hx('F7EFDF')*np.ones((N,N,3)),rim); h=h+1-m*(1-bh*.45); cr=cracks(2); h-=cr*.35
c=c*(1-.10*np.clip(noise(20,3,2)-.55,0,1)*2)[...,None]; save('plaster',c*grain(.018),h,.9,1,.9)
# песчаник: тёсаная кладка с отколотыми углами
bh,i,ix,iy=bricks(64,32,32,1,3,4.); n=noise(20,oct=4); chip=(px(noise(18,oct=3))>.74)*(bh<1); h=bh*(1-.55*chip)+n*.3*bh+each(i,0,.25)*bh
c=steps(px(np.clip(n*.7+each(i,0,.3),0,.99)),['BE966A','CBA576','D6B284','DFBF93','E8CCA4']); c=mix(hx('84664a')*np.ones((N,N,3)),c,np.clip(bh*1.6,0,1)); c*=(1-.10*(noise(3,48,2)>.6))[...,None]; save('sandstone',c*grain(.03),h,1.15)
# плитка: глазурь со знаком, фаска и блик
def tile(name,pat):
    bh,i,ix,iy=bricks(64,64,0,2,4); k=((X//64)+(Y//64))%2; n=noise(10,oct=3); c=steps(px(np.clip(n*.55+each(i,0,.4),0,.99)),['D9D6C6','E1DECF','E8E5D8','EFECE0'])
    band=((iy>=48)&(iy<56)).astype(float); c=mix(c,steps(px(n),['2B6F6C','347F7A','3F8C86']),band); c=mix(c,hx('6DB8AC')*np.ones((N,N,3)),((iy>=47)&(iy<48)).astype(float)); h=bh+n*.08
    for a,row in enumerate(pat):
        for b,q in enumerate(row):
            if q!='.':
                m=((ix//4==b+4)&(iy//4==a+3)&(k==0)).astype(float); c=mix(c,hx({'#':'317C77','o':'55A79A','x':'22595B'}[q])*np.ones((N,N,3)),m); h-=m*.28
    c=mix(hx('8b8a7c')*np.ones((N,N,3)),c,np.clip(bh*1.7,0,1)); chip=(px(noise(20,oct=3))>.83)*(bh<1)*(iy<46); c=mix(c,hx('B9AE98')*np.ones((N,N,3)),chip.astype(float)); h-=chip*.4; cr=cracks(3,40); h-=cr*.3; save(name,c*grain(.012),h,1.1)
tile('tile_step',["......oo","......##","...oo.##","...##.##","oo.##.##","##.##.##","xx.xx.xx"]); tile('tile_ring',["..oooo..",".##...#.","##......","##....##","......##",".#...##.","..xxxx.."])
# бетон: плиты опалубки, раковины, анкеры, потёки
bh,i,ix,iy=bricks(128,128,0,1,3); n=noise(8,oct=5); pit=(px(noise(40,oct=2))>.84).astype(float); an=sum((np.hypot(ix-a,iy-b)<4.2).astype(float) for a in(20,107) for b in(20,107)); h=bh+n*.25-pit*.35-an*.6
c=steps(px(np.clip(n*.8+each(i,0,.2),0,.99)),['979D98','A1A7A1','A9AFA9','B1B7B0','BABFB8']); c=mix(hx('6f7572')*np.ones((N,N,3)),c,np.clip(bh*1.4,0,1)); c*=(1-.35*an-.08*(noise(24,2,2)>.62))[...,None]; h-=cracks(4,60)*.35; save('concrete',c*grain(.025),h,1.0)
# мостовая: крупные плиты, стёртые края
bh,i,ix,iy=bricks(128,64,64,1,3,3.); n=noise(14,oct=4); h=bh+n*.28*bh+each(i,0,.2)*bh; c=steps(px(np.clip(n*.65+each(i,0,.35),0,.99)),['9C8F7B','A59883','AEA18B','B6A994','BFB29D']); c=mix(hx('7d715e')*np.ones((N,N,3)),c,np.clip(bh*1.5,0,1)); moss=(px(noise(12,oct=4))>.66)*(bh<.55); c=mix(c,hx('7C8458')*np.ones((N,N,3)),moss*.6); h-=cracks(6,50)*.35; save('paving',c*grain(.03),h,1.1)
# доски: волокна, сучки, гвозди
row=Y//32; iy=Y%32; off=np.array([0,90,170,40,210,120,60,150])[row]; ix=(X+off)%N; e=np.minimum(iy,31-iy); bh=np.clip((e)/3,0,1)*np.clip(np.minimum(ix,N-1-ix)/2,0,1)
g=noise(6,64,2); g=.6*g+.4*noise(10,128,1); kn=np.zeros((N,N)); rg=g.copy()
for q in range(8): a,b=R.integers(20,236),q*32+R.integers(10,22); d=np.hypot((X-a+128)%N-128,((Y-b+128)%N-128)*1.9); rg=np.where(d<15,(np.sin(d*1.15)+1)/2*.6+.15,rg); kn=np.maximum(kn,d<4)
c=steps(px(np.clip(rg*.75+np.array([.05,.22,.1,.28,.0,.18,.12,.24])[row],0,.99)),['7E5230','8D5E38','9B6A41','AA794C','B8885A']); c*=(1-.45*kn)[...,None]; nail=((np.hypot(ix-9,iy-9)<2.3)|(np.hypot(ix-9,iy-23)<2.3)|(np.hypot(ix-247,iy-9)<2.3)|(np.hypot(ix-247,iy-23)<2.3)).astype(float); c=mix(c,hx('3f3a36')*np.ones((N,N,3)),nail); c=mix(hx('3d2817')*np.ones((N,N,3)),c,np.clip(bh*1.6,0,1)); save('planks',c*grain(.02),bh+rg*.3-nail*.2,1.1)
# металл: панели с заклёпками, потёртая краска
def metal(name,cols,wear,rust=None):
    bh,i,ix,iy=bricks(128,128,0,2,4); n=noise(6,oct=4); ins=np.clip((np.minimum(np.minimum(ix,127-ix),np.minimum(iy,127-iy))-20)/3,0,1); riv=np.zeros((N,N))
    for a in(11,38,64,89,116):
        for b in(11,116): riv=np.maximum(riv,np.maximum(np.clip(1-np.hypot(ix-a,iy-b)/4.5,0,1),np.clip(1-np.hypot(ix-b,iy-a)/4.5,0,1)))
    h=bh-ins*.5+np.sqrt(riv)*.9+noise(3,oct=2)*.1; c=steps(px(np.clip(n*.8+each(i,0,.2),0,.99)),cols); ed=np.clip(h-blur(h,2.5),0,1); w=((px(noise(32,oct=3))+ed*1.5)>1.02).astype(float); c=mix(c,hx(wear)*np.ones((N,N,3)),w*.75)
    scr=(px(noise(8,128,1),1)>.93)*(px(noise(6,oct=2))>.55); c=mix(c,hx(wear)*np.ones((N,N,3)),scr*.35)
    if rust: r=np.clip((noise(20,4,3)-.55)*3,0,1)*(ins<1); c=mix(c,hx(rust)*np.ones((N,N,3)),r*.55)
    c=mix(c*.6,c,np.clip(bh*1.6,0,1)); save(name,c*grain(.015),h,1.05)
metal('metal',['2A6764','2F716D','347B76','3A857F'],'8FC4B6','7A5A3C'); metal('metal_amber',['B47B2C','C08632','CB9139','D49C43'],'F3D08A','7C4A20'); metal('metal_dark',['2F3A42','354149','3B4850','424F58'],'8896A0'); metal('copper',['9A583A','A76341','B46E48','C07A52'],'EBB188','5F8F7C')
# черепица: изогнутые ряды
row=Y//32; iy=Y%32; ix=(X+(row%2)*16)%32; cur=np.sqrt(np.clip(1-((ix-15.5)/16.5)**2,0,1)); cut=iy-(25+cur*6); body=(cut<0).astype(float); ids=row*64+((X+(row%2)*16)%N)//32; n=noise(20,oct=3); h=cur*.9+iy/32*.8-(1-body)*.9
c=steps(px(np.clip(n*.5+each(ids,0,.5),0,.99)),['9B4A35','AB5640','B8624A','C67155','D28263']); c*=(.55+.45*body)[...,None]; moss=(px(noise(10,oct=4))>.72)*(iy>20); c=mix(c,hx('7A7C4E')*np.ones((N,N,3)),moss*.5); save('roof',c*grain(.03),h,1.0)
# резина: ромбический настил
u=(X+Y)%32; v=(X-Y)%32; bar=(((u<7)&(v>6)&(v<26))|((v<7)&(u>6)&(u<26))).astype(float); n=noise(12,oct=3); c=steps(px(n),['262C30','2B3236','30383C','363F44']); save('rubber',c*(1+.25*bar)[...,None]*grain(.03),blur(bar,1)*1.1,1.0)
# канат: витые пряди
k=X%32; t=((Y+np.where(X//32%2==0,k,-k))%32)/32; st=np.sin(t*np.pi); col=np.sqrt(np.clip(1-((k-15.5)/17)**2,0,1)); c=steps(px(np.clip(st*.75+noise(64,oct=1)*.25,0,.99)),['8C7149','A68A5C','B79B6B','C8AF7F','D8C097']); save('rope',c,col*st*1.2,1.0)
# ткань навеса: полосы, складки, строчка
k=X%64; s=(k<32).astype(float); wv=((X//2+Y//2)%2)*.05; n=noise(5,2,3); c=mix(steps(px(n),['E4DAC4','EDE4D0','F4ECDB']),steps(px(n),['469488','4FA094','5BAB9F']),s); ed=((k==0)|(k==31)).astype(float); st=(((k==4)|(k==27)|(k==36)|(k==59))&(Y%8<4)).astype(float); c=c*(1-wv-.2*ed)[...,None]; c=mix(c,hx('F7F0E0')*np.ones((N,N,3)),st*.5); save('cloth',c,noise(8,2,2)*1.4,1.6)
# вода: слои ряби
n=.6*noise(8,20,4)+.4*noise(16,40,2); c=steps(px(n),['2C6173','316B7F','36768A','3F8598','55A0AC','7FC2C6']); save('water',c,n*.6,1.0)
