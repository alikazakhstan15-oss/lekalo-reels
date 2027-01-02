# Генератор текстур и звуков VOXEL STRIKE. Запуск: python3 tools/gen_assets.py
import numpy as np, wave, os, random
from PIL import Image, ImageDraw
R=os.path.join(os.path.dirname(__file__),'..'); T=R+'/assets/textures/'; S=R+'/assets/sounds/'
def hx(s): s=s.strip('#'); return tuple(int(s[i:i+2],16) for i in (0,2,4))
SAND=[hx(c) for c in('8D674E','B68C63','D5AF7E','E5C996','F1DDB1')]
TEAL=[hx(c) for c in('193B40','22595B','317C77','55A79A','9CD0B7')]
rnd=random.Random(7)
class Tex:
    def __init__(s,base,n=64): s.n=n; s.a=np.zeros((n,n,3),np.uint8); s.a[:]=base
    def px(s,x,y,c): s.a[y%s.n,x%s.n]=c
    def rect(s,x,y,w,h,c):
        for j in range(h):
            for i in range(w): s.px(x+i,y+j,c)
    def clump(s,x,y,c,k):          # осмысленная группа 2-5 пикселей
        for _ in range(k):
            s.px(x,y,c)
            if rnd.random()<.65: x+=rnd.choice((-1,1))
            else: y+=rnd.choice((-1,1))
    def clumps(s,c,count,lo=2,hi=5):
        for _ in range(count): s.clump(rnd.randrange(s.n),rnd.randrange(s.n),c,rnd.randint(lo,hi))
    def save(s,name): Image.fromarray(s.a).save(T+name+'.png')
def textures():
    # штукатурка: спокойная, со сколами до песчаника
    P=[hx(c) for c in('CFBFA3','E2D5BC','EBE0CA','F3EBDA')]
    t=Tex(P[2]); t.clumps(P[1],26,3,5); t.clumps(P[3],22,3,5)
    for x,y,w,h in((9,6,5,3),(41,28,4,4),(24,51,6,3)):
        t.rect(x,y,w,h,SAND[2]); t.rect(x+1,y-1,w-2,1,SAND[2]); t.rect(x,y,w-1,1,SAND[1]); t.rect(x+1,y+h,w-1,1,P[3]); t.px(x+2,y+1,SAND[1]); t.px(x-1,y+1,P[0])
    t.save('plaster')
    # песчаник: кладка со смещением
    t=Tex(SAND[2])
    for r in range(8):
        off=(r%2)*8
        for b in range(4):
            x=b*16+off; c=rnd.choice((SAND[2],SAND[2],SAND[3])); t.rect(x,r*8,16,8,c)
            t.rect(x,r*8,16,1,SAND[3] if c!=SAND[3] else SAND[4]); t.rect(x,r*8+7,16,1,SAND[1]); t.rect(x+15,r*8,1,8,SAND[1]); t.px(x+15,r*8+7,SAND[0])
            t.clump(x+rnd.randint(2,11),r*8+rnd.randint(2,5),SAND[1] if rnd.random()<.6 else SAND[4],rnd.randint(2,4))
    t.save('sandstone')
    # плитка: 16px блок, бирюзовая полоса 2px, знак ступени / кольца
    def tile(name,pat):
        W=[hx(c) for c in('C9C6B5','DDD9C8','E9E5D6','F4F1E6')]
        t=Tex(W[2])
        for by in range(4):
            for bx in range(4):
                x,y=bx*16,by*16
                t.rect(x,y,16,16,W[2] if (bx+by)%2 else W[1]); t.rect(x,y,16,1,W[3]); t.rect(x,y,1,16,W[3]); t.rect(x,y+15,16,1,W[0]); t.rect(x+15,y,1,16,W[0])
                t.rect(x,y+12,16,2,TEAL[2]); t.rect(x,y+12,16,1,TEAL[3])
                if (bx+by)%2==0:
                    for i,row in enumerate(pat):
                        for j,ch in enumerate(row):
                            if ch!='.': t.px(x+4+j,y+3+i,TEAL[{'#':2,'o':3,'x':1}[ch]])
                else: t.clump(x+rnd.randint(3,11),y+rnd.randint(3,8),W[3],3)
        t.save(name)
    tile('tile_step',["......oo","......##","...oo.##","...##.##","oo.##.##","##.##.##","xx.xx.xx"])
    tile('tile_ring',["..oooo..",".##...#.","##......","##....##","......##",".#...##.","..xxxx.."])
    C=[hx(c) for c in('848A88','999F9B','A6ABA6','B5B9B2')]
    t=Tex(C[2]); t.clumps(C[1],34,3,5); t.clumps(C[3],20,2,4)
    for i in range(0,64,32): t.rect(i,0,1,64,C[1]); t.rect(0,i,64,1,C[1]); t.rect(i+1,0,1,64,C[3]); t.rect(0,i+1,64,1,C[3])
    t.clump(20,40,C[0],5); t.clump(47,12,C[0],5); t.save('concrete')
    # набережная: крупные плиты тёплого камня
    Q=[hx(c) for c in('9F937F','B3A58D','C0B29A','CDC1AB')]
    t=Tex(Q[2])
    for by in range(4):
        for bx in range(2):
            x=bx*32+(by%2)*16; y=by*16; t.rect(x,y,32,16,Q[2] if (bx+by)%3 else Q[1]); t.rect(x,y,32,1,Q[3]); t.rect(x,y+15,32,1,Q[0]); t.rect(x+31,y,1,16,Q[0]); t.clump(x+rnd.randint(4,26),y+rnd.randint(4,11),Q[1],5); t.clump(x+rnd.randint(4,26),y+rnd.randint(4,11),Q[3],4)
    t.save('paving')
    def planks(name,W):
        t=Tex(W[1])
        for p in range(8):
            y=p*8; t.rect(0,y,64,8,W[1+(p*5%3==0)]); t.rect(0,y,64,1,W[3]); t.rect(0,y+7,64,1,W[0])
            for _ in range(7):
                x=rnd.randrange(64); t.rect(x,y+rnd.randint(2,5),rnd.randint(4,11),1,rnd.choice((W[0],W[1],W[2],W[3])) if rnd.random()<.7 else W[2])
            j=(p*23)%64; t.rect(j,y,1,8,W[0]); t.px(j+2,y+3,W[0]); t.px(j-2,y+3,W[0])
        t.save(name)
    planks('planks',[hx(c) for c in('6B4630','93633F','A97549','C08D5C')])
    def metal(name,M):
        t=Tex(M[1])
        for by in range(2):
            for bx in range(2):
                x,y=bx*32,by*32; t.rect(x,y,32,1,M[3]); t.rect(x,y+1,32,1,M[2]); t.rect(x,y+31,32,1,M[0]); t.rect(x+31,y,1,32,M[0]); t.rect(x,y,1,32,M[2])
                for cx,cy in((3,4),(28,4),(3,27),(28,27)): t.rect(x+cx-1,y+cy-1,2,2,M[0]); t.px(x+cx-1,y+cy-1,M[3])
                t.clump(x+rnd.randint(5,25),y+29,M[2],5); t.clump(x+29,y+rnd.randint(8,22),M[3],4); t.clump(x+rnd.randint(8,22),y+rnd.randint(8,22),M[2],4)
        t.save(name)
    metal('metal',TEAL); metal('metal_amber',[hx(c) for c in('7C5422','B67E2E','CF963B','F0C069')]); metal('metal_dark',[hx(c) for c in('1D262C','303C44','3F4D56','66767F')])
    metal('copper',[hx(c) for c in('70402F','A9623F','C07A4D','E3A36E')])
    K=[hx(c) for c in('7A3A2C','9E4E38','B45F43','CB7A57')]
    t=Tex(K[1])
    for r in range(8):
        for b in range(8):
            x=b*8+(r%2)*4; y=r*8; t.rect(x,y,8,8,K[1+((b*3+r)%3==0)]); t.rect(x+1,y,6,1,K[3]); t.rect(x,y+6,8,2,K[0]); t.rect(x+7,y,1,7,K[0])
    t.save('roof')
    G=[hx(c) for c in('1B2023','252B2F','30383C','414A4E')]
    t=Tex(G[1]); [t.rect(0,y,64,2,G[2]) for y in range(0,64,8)]; [t.rect(0,y+2,64,1,G[0]) for y in range(0,64,8)]; t.clumps(G[3],14,2,4); t.save('rubber')
    O=[hx(c) for c in('7D6443','A68A5C','BFA274','D8C097')]
    t=Tex(O[1])
    for y in range(64):
        for x in range(64): t.px(x,y,O[[0,1,2,3,2,1][(x+y)%6 if (x//8)%2 else (x-y)%6]])
    t.save('rope')
    F=[hx(c) for c in('D8CDB6','EDE4D0','F7F0E0')]
    t=Tex(F[1])
    for b in range(4):
        t.rect(b*16,0,8,64,TEAL[3]); t.rect(b*16,0,1,64,TEAL[2]); t.rect(b*16+8,0,1,64,F[0])
    for y in range(0,64,16): t.rect(0,y,64,1,F[0])
    for b in range(4):
        for _ in range(3): t.clump(b*16+rnd.randint(2,5),rnd.randrange(64),TEAL[2],3)
    t.save('cloth')
    U=[hx(c) for c in('2A5E70','347387','3D8296','6FAFB9')]
    t=Tex(U[1])
    for _ in range(46): x,y=rnd.randrange(64),rnd.randrange(64); t.rect(x,y,rnd.randint(4,12),1,rnd.choice((U[0],U[2],U[2])))
    for _ in range(9): t.rect(rnd.randrange(64),rnd.randrange(64),rnd.randint(3,6),1,U[3])
    t.save('water')
    # модели: детали в оттенках серого, умножаются на цвет вершин
    def detail(name,cols,fn):
        t=Tex((cols[1],)*3,32); fn(t,[(c,)*3 for c in cols]); t.save(name)
    def dm(t,c): t.clumps(c[2],10,2,5); t.clumps(c[0],8,2,4); t.rect(4,7,7,1,c[2]); t.rect(20,22,6,1,c[2])
    def dr(t,c):
        for y in range(0,32,4): t.rect(0,y,32,1,c[0]); t.rect(0,y+1,32,1,c[2])
    def dc(t,c):
        for y in range(32):
            for x in range(32):
                if (x+y*2)%5==0: t.px(x,y,c[0])
        t.clumps(c[2],12,2,4)
    detail('d_metal',(214,232,255),dm); detail('d_rubber',(196,228,252),dr); detail('d_cloth',(218,238,252),dc)
    a=np.zeros((16,16,4),np.uint8)       # след попадания
    for x,y in((7,7),(8,7),(7,8),(8,8)): a[y,x]=(20,22,24,255)
    for x,y in((6,7),(6,8),(9,7),(9,8),(7,6),(8,6),(7,9),(8,9)): a[y,x]=(52,48,44,255)
    for x,y in((5,6),(10,9),(9,5),(6,10),(10,6)): a[y,x]=(120,110,98,200)
    Image.fromarray(a).save(T+'mark.png')
    f=np.zeros((16,16,4),np.uint8)
    for y in range(16):
        for x in range(16):
            dx,dy=abs(x-7.5),abs(y-7.5); d=dx+dy
            if d<4: f[y,x]=(255,250,225,255)
            elif d<6 or (min(dx,dy)<1 and d<8): f[y,x]=(250,196,92,255)
    Image.fromarray(f).save(T+'flash.png')
    im=Image.new('RGBA',(192,192),hx('131D25')); d=ImageDraw.Draw(im)
    for i,c in enumerate(('#9CD0B7','#60D0C2','#F4B551')): d.rectangle((42+i*38,122-i*34,42+i*38+29,150),fill=c)
    im.save(R+'/icon.png')
    fg=Image.new('RGBA',(432,432),(0,0,0,0)); d=ImageDraw.Draw(fg)
    for i,c in enumerate(('#9CD0B7','#60D0C2','#F4B551')): d.rectangle((126+i*64,252-i*58,126+i*64+49,300),fill=c)
    fg.save(R+'/assets/icon_fg.png'); Image.new('RGBA',(432,432),hx('131D25')).save(R+'/assets/icon_bg.png')
SR=32000; ng=np.random.default_rng(3)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/max(a,1e-5))*np.exp(-t/d)
def noise(n): return ng.uniform(-1,1,n)
def lp(x,f):
    X=np.fft.rfft(x); k=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(k/f)**4)**.5,len(x))
def hp(x,f): return x-lp(x,f)
def tone(n,f0,f1,d): t=np.arange(n)/SR; f=f1+(f0-f1)*np.exp(-t/d); return np.sin(2*np.pi*np.cumsum(f)/SR)
def N(s): return int(SR*s)
def put(dst,src,at,g=1.):
    i=N(at); m=min(len(src),len(dst)-i); dst[i:i+m]+=src[:m]*g
def save(name,x,g=.85):
    x=x/np.max(np.abs(x))*g; k=min(len(x),160); x[-k:]*=np.linspace(1,0,k)
    with wave.open(S+name+'.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def click(f,d=.006,n=.05): m=N(n); return hp(noise(m),f)*env(m,.0003,d)+.5*tone(m,f*1.2,f*.8,.01)*env(m,.0003,d*1.6)
def shot(body,lo,tail,bright,mech,length):
    n=N(length); x=lp(noise(n),bright)*env(n,.0004,body)*1.3+tone(n,lo*3.2,lo,.014)*env(n,.0008,body*1.7)+lp(noise(n),900)*env(n,.004,tail)*.35
    x=np.tanh(x*2.0); put(x,click(mech),.028,.35); return x
def sounds():
    save('fire_shtrih',shot(.022,120,.07,6500,2600,.28)); save('fire_rif',shot(.030,82,.11,5200,1700,.34))
    save('fire_roy',shot(.017,150,.055,7600,2100,.2)); save('fire_linza',shot(.055,58,.24,4200,1200,.7))
    save('dry',click(2500),.4)
    n=N(.16); x=np.zeros(n); put(x,click(1500),0); put(x,click(900,.01),.05,.8); save('mag_out',x,.55)
    x=np.zeros(n); put(x,click(800,.012),0); put(x,click(1900,.008),.045,1.2); save('mag_in',x,.75)
    n=N(.22); x=np.zeros(n); put(x,click(2200),0); put(x,lp(noise(N(.07)),3000)*env(N(.07),.02,.03),.02,.4); put(x,click(1300,.011),.1,1.1); save('bolt',x,.65)
    n=N(.2); x=lp(noise(n),1400)*env(n,.03,.05); put(x,click(1700),.11,.5); save('deploy',x,.45)
    for i in range(4):
        n=N(.12); save(f'step_stone_{i}',lp(noise(n),1500+i*220)*env(n,.001,.018)+tone(n,170+i*13,90,.02)*env(n,.001,.022)+.25*hp(noise(n),3000)*env(n,.008,.012),.6)
        save(f'step_wood_{i}',lp(noise(n),900+i*80)*env(n,.001,.016)*.7+tone(n,230+i*21,140+i*9,.03)*env(n,.001,.035),.65)
        n=N(.2); save(f'step_metal_{i}',lp(noise(n),2500)*env(n,.001,.01)+.5*tone(n,410+i*37,400+i*37,1)*env(n,.001,.05)+.3*tone(n,1130+i*61,1120+i*61,1)*env(n,.001,.03),.5)
    n=N(.16); save('hit_tile',hp(noise(n),2600)*env(n,.0005,.018)+.5*tone(n,2900,2500,.03)*env(n,.001,.03),.5)
    save('hit_metal',tone(n,1900,1700,.05)*env(n,.0005,.04)+.5*tone(n,3100,3000,.05)*env(n,.0005,.025)+.4*noise(n)*env(n,.0005,.006),.45)
    save('hit_wood',lp(noise(n),1100)*env(n,.0005,.02)+.5*tone(n,300,180,.03)*env(n,.001,.03),.5)
    n=N(.09); save('mark_body',tone(n,820,620,.02)*env(n,.001,.02),.5)
    n=N(.12); save('mark_head',tone(n,1480,1320,.03)*env(n,.001,.03)+.4*tone(n,2220,2100,.03)*env(n,.001,.02),.5)
    n=N(.3); x=np.zeros(n); put(x,tone(N(.1),660,640,.1)*env(N(.1),.002,.04),0); put(x,tone(N(.2),990,985,.1)*env(N(.2),.002,.07),.07); save('mark_out',x,.55)
    n=N(.14); save('hurt',lp(noise(n),700)*env(n,.002,.03)+tone(n,160,80,.04)*env(n,.002,.04),.7)
    n=N(.06); save('ui_tap',tone(n,720,560,.02)*env(n,.001,.014),.35); n=N(.09); save('ui_ok',tone(n,560,860,.03)*env(n,.002,.026),.4); save('ui_no',tone(n,300,220,.03)*env(n,.002,.03),.45)
    n=N(.11); save('beep',tone(n,1250,1250,1)*env(n,.002,.04),.5)
    n=N(.8); x=np.zeros(n)
    for i,f in enumerate((392,494,587)): put(x,tone(N(.5),f,f,1)*env(N(.5),.004,.16),i*.11,.7)
    save('win',x,.5); x=np.zeros(n)
    for i,f in enumerate((440,370,294)): put(x,tone(N(.5),f,f,1)*env(N(.5),.004,.16),i*.12,.7)
    save('lose',x,.5); x=np.zeros(n)
    for i in range(3): put(x,tone(N(.3),523+i*130,523+i*130,1)*env(N(.3),.003,.06),i*.08,.7)
    save('planted',x,.5)
    n=N(.35); save('screen',lp(noise(n),2600)*env(n,.12,.1),.4); n=N(.16); save('land',lp(noise(n),600)*env(n,.001,.035)+tone(n,120,60,.03)*env(n,.001,.04),.6)
    n=N(6); x=lp(noise(n),420); x*=.5+.5*np.sin(np.arange(n)/SR*2*np.pi/3-1)**2
    g=np.zeros(n); k=N(.5); x[:k]=x[:k]*np.linspace(0,1,k)+x[-k:]*np.linspace(1,0,k); x=x[:-k]; x[-160:]=x[-160:]; save('ambient_sea',x,.35)
textures(); sounds()
import runpy; runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen_blocks.py'))   # блоки мира в 256 px
