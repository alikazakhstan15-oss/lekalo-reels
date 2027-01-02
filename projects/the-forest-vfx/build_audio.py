# python3 -I build_audio.py ПАПКА_ПАКА : тёмный бит своим синтезом + мягкие звуки пака на движениях + голос
import sys,json,re,wave,os,subprocess,numpy as np
K=sys.argv[1];D=os.path.dirname(os.path.abspath(__file__));SR=44100;s=open(D+'/timing.js').read();W=json.loads(re.search(r'W=(\[.*?\]);export',s)[1]);END=float(re.search(r'END=([\d.]+)',s)[1]);N=int(END*SR);rng=np.random.default_rng(3)
at=lambda l,i:W[l][i][1];M=np.zeros((N,2));Z=np.zeros((N,2));X=np.zeros((N,2));T=lambda d:np.arange(int(d*SR))/SR
def add(B,t,a,g=1,p=0):
    i=int(t*SR);a=a if a.ndim==2 else np.stack([a*(1-max(0,p)),a*(1+min(0,p))],1)
    if i<0:a=a[-i:];i=0
    n=min(len(a),N-i)
    if n>0:B[i:i+n]+=a[:n]*g
def lp(x,f):F=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(F/(1+(q/f)**4),len(x))
no=lambda d:rng.standard_normal(int(d*SR));hz=lambda m:440*2**((m-69)/12);saw=lambda f,t:2*((f*t)%1)-1

def load(p,a,d):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',str(a),'-t',str(d),'-i',p,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float)
q=T(.3);KK=np.sin(2*np.pi*(46*q+5*(1-np.exp(-q*34))))*np.exp(-q*10)
def drone(t,d,g):
    q=T(d);x=lp(saw(hz(28),q)+saw(hz(28)*1.01,q)+saw(hz(34),q)*.5,240)*np.minimum(1,q/.3)*np.minimum(1,(d-q)/.1);add(M,t,x,g)
C={}
def fx(i,t,g,dur=None):
    if i not in C:
        f=[x for x in os.listdir(K+'/sfx') if x.startswith(i)][0];a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',K+'/sfx/'+f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float);C[i]=a/np.abs(a).max()
    a=C[i];e=np.convolve(np.abs(a).max(1),np.ones(300)/300,'same')[:SR*2];p=int(np.argmax(e>.6*e.max()));
    if dur:a=a[:p+int(dur*SR)].copy();k=int(dur*SR*.5);a[-k:]*=np.linspace(1,0,k)[:,None]
    add(X,t-p/SR,a,g)
def boom(t,g):q=T(1.1);add(X,t,np.sin(2*np.pi*(38*q+3*(1-np.exp(-q*24))))*np.exp(-q*4.5)*np.minimum(1,q/.005),g)
def swell(t,d,g):q=T(d);n=no(d);e=np.sin(np.pi*q/d)**2;add(X,t-d/2,(lp(n,1600)-lp(n,250))*e,g)


def mus(src,a,t,d,g,fi=.02,fo=.05):
    x=load(K+'/mus/050.mp3',src,d);x/=np.abs(x).max();q=np.arange(len(x))/SR;add(M,t,x*(np.minimum(1,q/fi)*np.minimum(1,np.maximum(0,(d-q)/fo)))[:,None],g)
def heart(t,g=.45):
    for o in(0,.2):q=T(.25);add(X,t+o,np.sin(2*np.pi*48*q)*np.exp(-q*16),g*(1-o))
def beat(a,b,bpm,root=31,g=1):
    st=60/bpm;k=0
    while a+k*st<b:
        t=a+k*st;add(M,t,KK,.75*g);q=T(st*.9);add(M,t+st/2,np.tanh(5*lp(saw(hz(root+(0,0,3,-2)[k//4%4]),q),900))*np.exp(-q*7),.24*g)
        if k%2:add(M,t,lp(no(.12),7000)*np.exp(-T(.12)*34),.32*g)
        for o in(0,.5):add(M,t+o*st,no(.03)*np.exp(-T(.03)*150),.08*g)
        k+=1

def hit(t,g=1):
    q=T(1.3);add(X,t,np.sin(2*np.pi*(34*q+6*(1-np.exp(-q*20))))*np.exp(-q*4)*g,.95);n=no(.5);e=np.exp(-T(.5)*12);add(X,t,lp(n,3200)*e,.55*g)
def glass(t,g=1):
    for i in range(46):
        d=rng.random()**1.6*.75;f=rng.uniform(2200,8200);q=T(.22);add(X,t+d,np.sin(2*np.pi*f*q)*np.exp(-q*rng.uniform(22,60)),g*.13*(1-d),rng.uniform(-.8,.8))
    n=no(.35);add(X,t,(n-lp(n,2600))*np.exp(-T(.35)*16),.42*g)
def zap(t,d,g=1):
    q=T(d);n=no(d);gate=np.repeat(rng.random(int(d*70)+2)>.45,SR//70)[:len(q)];x=(n-lp(n,1500))*gate+.6*np.sign(np.sin(2*np.pi*100*q))*gate;add(X,t,lp(x,9000)*np.minimum(1,q/.02)*np.minimum(1,(d-q)/.08),.26*g)
def riser(t,d,g=1):
    q=T(d);n=no(d);f=(q/d)**2.2;add(X,t-d,((n-lp(n,900))*.5+np.sin(2*np.pi*np.cumsum(180+1100*f)/SR)*.35)*f,.42*g)
def whoosh(t,g=1):q=T(.4);n=no(.4);add(X,t-.2,(lp(n,2400)-lp(n,300))*np.sin(np.pi*q/.4)**2,.75*g)
beat(0.02,1.1,112,31,.55);beat(1.86,8.5,112,31,.95);beat(8.66,16.0,112,31,1);drone(0,16,.08)
whoosh(.9);hit(1.12,1.1);glass(1.12,.6);riser(1.5,.35,.3);glass(1.5,1.1);hit(1.86,.9)
whoosh(2.5);hit(2.58,.9);riser(3.34,.5,.6);whoosh(3.36);hit(3.74,.6);zap(4.95,.5,.6);riser(5.5,.55,.35);hit(5.56,.75);zap(5.62,.7,.6)
whoosh(6.38,.9);hit(6.8,.7);whoosh(7.1,.7);riser(8.64,1.2,.8);hit(8.66,1.2)
for t in(7.45,7.78,8.11):fx('053',t,.22,.3)
whoosh(9.43);hit(9.96,.6);hit(10.58,.8);riser(11.9,.7,.3);hit(11.95,.75)
for i in range(18):add(X,11.2+.75*(i/18)**1.5,np.sin(2*np.pi*(900+40*i)*T(.03))*np.exp(-T(.03)*90),.16)
whoosh(12.76);zap(12.8,.6,.6);glass(12.95,.5);hit(13.42,1);whoosh(14.1,.7);hit(14.48,.7);fx('028',14.79,.5,.4);fx('028',15.63,.6,.4);fx('011',15.8,.12,.5)
w=wave.open(D+'/audio/vo.wav');v=np.frombuffer(w.readframes(N),np.int16)/32768.;v=np.pad(v,(0,max(0,N-len(v))))[:N];v=v/np.abs(v).max();F=np.fft.rfft(v);f=np.fft.rfftfreq(N,1/SR);v=np.fft.irfft(F*(f>75)*(1+.35*(f>2500)*(f<6500)),N);v/=np.abs(v).max()
env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.convolve(np.clip(env/.05,0,1),np.ones(5000)/5000,'same');ti=np.arange(N)/SR;fo=np.clip((END-ti)/.35,0,1)
bed=(M*.55*(1-.5*on)[:,None]+X*.5*(1-.35*on)[:,None])*fo[:,None];Y=np.tanh(bed+v[:,None]*.95)
w=wave.open(D+'/audio/pre.wav','w');w.setparams((2,2,SR,0,'NONE',''));w.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'фон',round(db(bed[m]),1));print('мало запаса:',[(round(float(a),2),round(float(r),1)) for a in np.arange(0,END-.3,.25) if env[int((a+.12)*SR)]>.05 for r in [db(v[int(a*SR):int((a+.25)*SR)])-db(bed[int(a*SR):int((a+.25)*SR)])] if r<5])
