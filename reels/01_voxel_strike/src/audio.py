# голос по фразам + свой бит + эффекты; python3 audio.py <папка игры>/assets/sounds
import sys,os,subprocess,wave,numpy as np
D=os.path.dirname(os.path.abspath(__file__));SR=48000;N=int(14.8*SR);G=sys.argv[1]
def rd(f,a=0,b=None,af='anull'):
    c=['ffmpeg','-v','error','-ss',str(a)]+(['-to',str(b)] if b else [])+['-i',f]+['-ac','1','-ar',str(SR),'-af',af,'-f','f32le','-']
    return np.frombuffer(subprocess.run(c,capture_output=True).stdout,'f4').copy()
def put(m,x,t,g=1):
    i=int(t*SR);n=min(len(x),N-i);m[i:i+n]+=x[:n]*g
SEG=[(.08,1.28),(1.45,2.30),(2.45,3.48),(3.68,4.38),(4.59,5.42),(5.57,5.96),(6.11,6.80),(6.91,8.01),(8.31,9.08),(9.22,9.68),(9.98,10.61),(11.15,12.09),(12.27,13.43),(13.57,14.05)]
AT=[.10,1.30,2.30,3.45,4.50,5.33,6.06,6.95,9.05,9.83,10.76,11.45,12.50,13.68]
v=np.zeros(N)
for (a,b),t in zip(SEG,AT):
    x=rd(D+'/../assets/voice_raw.wav',a-.04,b+.07,'atempo=1.08');f=int(.012*SR);x[:f]*=np.linspace(0,1,f);x[-f*2:]*=np.linspace(1,0,f*2)
    x*=.13/np.sqrt((x[np.abs(x)>.02]**2).mean());put(v,x,t-.035)
rng=np.random.default_rng(1);T=lambda d:np.arange(int(d*SR))/SR
def kick():t=T(.22);return np.sin(2*np.pi*(48*t+9*(1-np.exp(-t*32))))*np.exp(-t*16)
def hat():t=T(.05);return np.diff(rng.normal(size=len(t)+1))*np.exp(-t*90)*.3
def clap():t=T(.16);return np.diff(rng.normal(size=len(t)+1))*np.exp(-t*28)*.45
def sq(f,d):t=T(d);return (np.tanh(4*np.sin(2*np.pi*f*t)))*np.exp(-t*7)*np.minimum(1,t*300)
def whoosh(d=.35):
    t=T(d);n=rng.normal(size=len(t));y=np.zeros_like(n);a=0
    k=.02+.3*np.sin(np.pi*t/d)**2
    for i in range(len(n)):a+=k[i]*(n[i]-a);y[i]=a
    return y*np.sin(np.pi*t/d)**2
def hit():t=T(.6);return np.sin(2*np.pi*(38*t+14*(1-np.exp(-t*22))))*np.exp(-t*7)+.25*rng.normal(size=len(t))*np.exp(-t*45)
def tick():t=T(.03);return np.sin(2*np.pi*1900*t)*np.exp(-t*160)
m=np.zeros(N);b=60/132;bass=[55,55,65.4,49];mel=[220,0,330,262,0,330,392,0]
quiet=lambda t:5.72<t<6.05 or 9.0<t<10.74
for i in range(int(14.8/b*4)):
    t=i*b/4
    if t>14.35 or quiet(t):continue
    hot=6.9<t<9.0 or t>10.74
    if i%4==0:put(m,kick(),t,.9)
    if i%8==4:put(m,clap(),t,.5)
    if i%2==0:put(m,hat(),t,.5 if hot else .3)
    f=bass[i//16%4]
    if i%4!=1:put(m,sq(f,.11),t,.28)
    q=mel[i//2%8]
    if hot and i%2==0 and q:put(m,sq(q*(1 if i//16%2==0 else 1.122),.16),t,.13)
for a,c in((5.66,5.72),(8.94,9.0),(14.3,14.35)):
    i,j=int(a*SR),int(c*SR);m[i:j]*=np.linspace(1,0,j-i)
env=np.convolve(np.abs(v),np.ones(4800)/4800,'same');m*=1-.55*np.clip(env/.04,0,1)
e=np.zeros(N)
for t in(.02,1.22,2.28,4.3,6.72,8.92,12.38):put(e,whoosh(),t,.5)
for t,g in((.03,.8),(5.33,.5),(6.9,.7),(10.76,1),(12.47,.6)):put(e,hit(),t,g)
for t in(2.75,3.2,3.6,12.9,13.06,13.22):put(e,tick(),t,.35)
put(e,whoosh(.7),1.72,.6)
g=lambda n:rd(f'{G}/{n}.wav')
put(e,g('bounce'),5.1,.3);put(e,g('hiss')[:int(.8*SR)]*np.linspace(1,0,min(len(g('hiss')),int(.8*SR))),6.05,.4);put(e,g('land'),6.06,.5)
S=[6.95+f/30 for f in(6,9,12,15,18,21)]+[7.85+f/30 for f in(5,8,11,14,17,20,33,36,39)];K=[6.95+21/30,7.85+14/30,7.85+36/30,7.85+39/30]
r=g('fire_rif')
for t in S:put(e,r,t,.34)
for t in K:put(e,g('mark_head'),t+.03,.45)
# тихий сверчок в паузе «друзей нет»
for t0 in(9.35,10.33,10.5):
    t=T(.1);put(e,np.sin(2*np.pi*4300*t)*np.sin(np.pi*t/.1)*(np.sin(2*np.pi*45*t)>0),t0,.035)
o=v+m*.08+e*.55;o[-int(.25*SR):]*=np.linspace(1,0,int(.25*SR))
def w(n,x):
    h=wave.open(D+'/../'+n,'wb');h.setparams((1,2,SR,0,'NONE',''));h.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes());h.close()
w('mix_raw.wav',o/max(1,np.abs(o).max()/.98))
sub=lambda a:20*np.log10(np.sqrt((a[int(2.3*SR):int(4*SR)]**2).mean())+1e-9);print('голос/музыка дБ',sub(v),sub(m*.08))
