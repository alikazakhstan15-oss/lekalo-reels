# музыка + эффекты синтезом, голос сверху; пик удара на 100–110 мс позже старта движения
import wave,re,os,subprocess,json,numpy as np
D=os.path.dirname(os.path.abspath(__file__));SR=44100;s=open(D+'/timing.js').read()
W=json.loads(re.search(r'W=(\[\[.*?\]\])',s)[1]);END=float(re.search(r'END=([\d.]+)',s)[1]);N=int(END*SR);rng=np.random.default_rng(5)
at=lambda l,i:W[l][i];M=np.zeros((N,2));X=np.zeros((N,2));T=lambda d:np.arange(int(d*SR))/SR
def add(B,t,a,g=1,pan=0):
    i=int(t*SR);a=a[-i:] if i<0 else a;i=max(0,i);n=min(len(a),N-i)
    if n>0:B[i:i+n,0]+=a[:n]*g*(1-max(0,pan));B[i:i+n,1]+=a[:n]*g*(1+min(0,pan))
def lp(x,f):
    F=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(F/(1+(q/f)**4),len(x))
def bp(x,a,b):return lp(x,b)-lp(x,a)
saw=lambda f,t:2*((f*t)%1)-1;no=lambda d:rng.standard_normal(int(d*SR))
# музыка: 112 BPM, синтвейв; глохнет на Take-Two, возвращается к стене копий
b=60/112;slab=at(4,3)+.1;back=at(4,5);ch=[[45,57,60,64],[41,53,57,60],[48,55,60,64],[43,55,59,62]];hz=lambda m:440*2**((m-69)/12)
def kick():t=T(.3);return np.sin(2*np.pi*(46*t+5*(1-np.exp(-t*32))))*np.exp(-t*11)
def clap():t=T(.2);return bp(no(.2),900,5200)*np.exp(-t*24)*.9
def hat():t=T(.05);n=no(.05);return (n-lp(n,7000))*np.exp(-t*80)
K,C,H=kick(),clap(),hat()
for i in range(int(END/b)+1):
    t=i*b;c=ch[(i//4)%4]
    if slab-.05<=t<back:continue
    dark=back<=t<at(5,0);last=t>at(6,2)
    if not last:add(M,t,K,.62);add(M,t+b/2,H,.22)
    if i%2 and not last:add(M,t,C,.2)
    for k in range(4):
        tt=t+k*b/4
        if slab-.05<=tt<back or tt>END-1:continue
        q=T(b/4*.95);f=hz(c[0]-(12 if c[0]>46 else 0));e=np.exp(-q*9)*np.minimum(1,q/.004);add(M,tt,lp(saw(f,q)+.6*saw(f*1.006,q),420 if dark else 620)*e,.34)
        if not dark:
            q=T(.28);m=c[1+((i*4+k)*3)%3]+12*(1+(k%2));a=lp(saw(hz(m),q)+saw(hz(m)*1.007,q),2600)*np.exp(-q*11);add(M,tt,a,.07,.5 if k%2 else -.5);add(M,tt+b*.75,a,.028,-.6 if k%2 else .6)
    if i%4==0:
        q=T(b*4);p=sum(saw(hz(m)*d,q) for m in c[1:] for d in(.996,1.005));add(M,t,lp(p,900)*np.minimum(1,q/.15)*np.minimum(1,(q[-1]-q)/.1),.02 if dark else .035)
ti=np.arange(N)/SR
g=np.ones(N);g[(ti>slab)&(ti<back)]=0;k=(ti>=slab-.25)&(ti<=slab);g[k]=np.linspace(1,.2,k.sum());g*=np.clip((END-ti)/.9,0,1);M*=g[:,None]
# эффекты
def boom(t,g=1,d=6,f=44):q=T(.9);add(X,t,(np.sin(2*np.pi*(f*q+3.2*(1-np.exp(-q*26))))*np.exp(-q*d)+lp(no(.9),900)*np.exp(-q*22)*.9)*np.minimum(1,q/.004),g)
def whoosh(t,d=.5,g=.5,pan=0):q=T(d);e=np.sin(np.pi*q/d)**2;x=no(d);add(X,t-d/2,(bp(x,500,2200)*(1-q/d)+bp(x,1800,7500)*(q/d))*e,g,pan)
def pop(t,f=620,g=.3):q=T(.13);add(X,t,np.sin(2*np.pi*(f*q+f*.5*(1-np.exp(-q*40))/40))*np.exp(-q*32),g)
def tick(t,g=.14,f=2400):q=T(.03);add(X,t,np.sin(2*np.pi*f*q)*np.exp(-q*160),g)
def horn(t,f,g=.12,pan=0,d=.16):q=T(d);e=np.minimum(1,np.minimum(q/.01,(d-q)/.03));add(X,t,lp(np.sign(np.sin(2*np.pi*f*q))+np.sign(np.sin(2*np.pi*f*1.26*q)),2600)*e,g,pan)
def stampfx(t):boom(t+.1,.95,7,52);q=T(.07);add(X,t+.1,bp(no(.07),1200,6000)*np.exp(-q*50),.8)
q=T(1.5);ph=np.cumsum(70+95*np.clip(q/.9,0,1)**1.5)/SR;add(X,0,lp(sum(saw(k,ph) for k in(1,2,3.01)),950)*np.minimum(1,q/.03)*np.exp(-np.maximum(0,q-.7)*4),.16)
stampfx(at(0,9)+.02);whoosh(at(1,0)+.3,.8,.7)
t0,t1=at(1,8)+.2,at(1,15)+.2
for i in range(26):tick(t0+(t1-t0)*(i/25)**.8,.12,1900+i*45)
pop(t1+.05,880,.35);whoosh(at(2,0)+.35,.7,.5);whoosh(at(2,4)-.1,.45,.4,.4);boom(at(2,4)+.08,.5,9);whoosh(at(2,5)+.15,.5,.5,.5);horn(at(2,7)+.45,430,.1,.4);horn(at(2,7)+.68,430,.1,.4)
whoosh(at(2,9)-.06,.4,.6);horn(at(2,10)+.55,330,.13,-.3,.13);horn(at(2,10)+.74,330,.13,-.3,.22)
q=T(.22);add(X,at(3,3)+.28,bp(no(.22),1500,8000)*np.sin(np.pi*q/.22),.5);boom(at(3,3)+.45,.4,12);pop(at(3,5)+.05,520);whoosh(at(3,5)+.25,1,.35)
pop(at(3,8)+.05,700);pop(at(3,8)+.33,880)
whoosh(at(4,3)-.02,.35,.8);boom(slab,1.5,3.6,38);q=T(1);add(X,slab,bp(no(1),200,2600)*np.exp(-q*9),.5)
whoosh(at(4,5)-.02,.3,.4);stampfx(at(4,6));whoosh(at(4,10)+.25,.8,.6)
w0=at(4,12)-.05
for i in range(44):
    qq=T(.06);add(X,w0+.08+i/43*1.15,bp(no(.06),900,5200)*np.exp(-qq*60),.34,rng.uniform(-.7,.7))
boom(w0+1.25,1.0,6);whoosh(at(5,0)-.3,.9,.7);pop(at(5,0)+.05,460,.35);pop(at(5,6)+.05,600,.25);tick(at(5,9)+.18,.3,1500);stampfx(at(5,10)+.24)
whoosh(at(6,0)+.05,.4,.5);pop(at(6,1)+.05,760,.3)
q=T(.55);d=at(6,2)+.05;add(X,d,np.sin(2*np.pi*(620*q-470*q*q))*np.exp(-q*6),.28);boom(d+.1,.6,7);boom(at(6,4)+.1,.7,5)
v=wave.open(D+'/audio/vo.wav');V=np.frombuffer(v.readframes(N),np.int16)/32768.;V=np.pad(V,(0,N-len(V)))
V=V-lp(V,75);env=np.convolve(np.abs(V),np.ones(3000)/3000,'same');duck=1-.62*np.clip(env/.07,0,1);duck=np.convolve(duck,np.ones(2500)/2500,'same')
fx=X*.42*(1-.35*(1-duck[:,None])/.62);Y=np.tanh((M*.5*duck[:,None]+fx+V[:,None]*.95)*1.05)
f=wave.open(D+'/audio/pre.wav','w');f.setparams((2,2,SR,0,'NONE',''));f.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());f.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar','44100',D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
rm=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос дБ',rm(V[m]*.95),'фон под голосом',rm((M*.5*duck[:,None]+fx)[m].mean(1)))
print('пауза после удара',rm(Y[int((slab+.55)*SR):int(at(4,5)*SR-2000)]))
