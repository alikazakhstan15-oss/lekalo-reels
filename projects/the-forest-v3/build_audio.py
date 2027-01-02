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
# уютная музыка → обрыв → тишина → погоня → ночь → бит на призыве
a=load(K+'/mus/050.mp3',10,6);a/=np.abs(a).max();i=int(1.8*SR);n=int(4.5*SR);M[i:i+n]+=a[:n]*.55
a=load(K+'/mus/050.mp3',30,7);a/=np.abs(a).max();i=int(16.42*SR);n=min(len(a),N-i);M[i:i+n]+=a[:n]*.6
def drone(t,d,g):
    q=T(d);x=lp(saw(hz(28),q)+saw(hz(28)*1.01,q)+saw(hz(34),q)*.5,240)*np.minimum(1,q/.3)*np.minimum(1,(d-q)/.1);add(M,t,x,g)
drone(6.5,1.5,.18);drone(12.95,3.4,.13);st=60/172
for k in range(int((12.1-8.46)/st)):
    t=8.46+k*st;add(M,t,KK,.75);q=T(st*.9);add(M,t+st/2,np.tanh(5*lp(saw(hz(31+(k//4%3)),q),900))*np.exp(-q*7),.26)
    if k%2:add(M,t,lp(no(.1),7000)*np.exp(-T(.1)*40),.3)
for t in(6.75,7.1,7.5,7.8):q=T(.25);add(X,t,np.sin(2*np.pi*48*q)*np.exp(-q*16),.4)
for t in(7.3,7.75):n_=no(.42);q=T(.42);add(X,t,(lp(n_,2600)-lp(n_,500))*np.sin(np.pi*q/.42)**2,.34)
C={}
def fx(i,t,g,dur=None):
    if i not in C:
        f=[x for x in os.listdir(K+'/sfx') if x.startswith(i)][0];a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',K+'/sfx/'+f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float);C[i]=a/np.abs(a).max()
    a=C[i];e=np.convolve(np.abs(a).max(1),np.ones(300)/300,'same')[:SR*2];p=int(np.argmax(e>.6*e.max()));
    if dur:a=a[:p+int(dur*SR)].copy();k=int(dur*SR*.5);a[-k:]*=np.linspace(1,0,k)[:,None]
    add(X,t-p/SR,a,g)
def boom(t,g):q=T(1.1);add(X,t,np.sin(2*np.pi*(38*q+3*(1-np.exp(-q*24))))*np.exp(-q*4.5)*np.minimum(1,q/.005),g)
def swell(t,d,g):q=T(d);n=no(d);e=np.sin(np.pi*q/d)**2;add(X,t-d/2,(lp(n,1600)-lp(n,250))*e,g)

fx('066',.03,.55,.9);boom(.04,.9);fx('020',.54,.4);fx('017',1.08,.45);boom(1.2,.8)
for t in(3.96,4.42,4.92):fx('065',t,.3,.3)
fx('011',5.45,.22,.8);fx('055',6.28,.6,.6);fx('071',6.3,.4)
fx('036',8.1,.45,.36);boom(8.03,1.1)
for t in(8.88,10.02,11.02):boom(t,.9)
for t in(9.18,9.64,10.44):fx('020',t,.4)
fx('059',12.2,.35,.7);fx('071',12.9,.4);boom(13.06,.9);fx('008',15.72,.4,.5);fx('017',15.5,.3)
fx('066',16.9,.4,.7);fx('020',17.62,.4);fx('022',17.95,.3,.7);fx('017',18.72,.35);fx('028',19.24,.7,.4);fx('053',20.0,.3);fx('017',20.66,.35);fx('028',21.68,.7,.4);fx('011',21.84,.16,.8);boom(20.72,.7)
w=wave.open(D+'/audio/vo.wav');v=np.frombuffer(w.readframes(N),np.int16)/32768.;v=np.pad(v,(0,max(0,N-len(v))))[:N];v=v/np.abs(v).max();F=np.fft.rfft(v);f=np.fft.rfftfreq(N,1/SR);v=np.fft.irfft(F*(f>75)*(1+.35*(f>2500)*(f<6500)),N);v/=np.abs(v).max()
env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.convolve(np.clip(env/.05,0,1),np.ones(5000)/5000,'same');ti=np.arange(N)/SR;fo=np.clip((END-ti)/.35,0,1)
bed=(M*.55*(1-.5*on)[:,None]+X*.5*(1-.35*on)[:,None])*fo[:,None];Y=np.tanh(bed+v[:,None]*.95)
w=wave.open(D+'/audio/pre.wav','w');w.setparams((2,2,SR,0,'NONE',''));w.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'фон',round(db(bed[m]),1));print('мало запаса:',[(round(float(a),2),round(float(r),1)) for a in np.arange(0,END-.3,.25) if env[int((a+.12)*SR)]>.05 for r in [db(v[int(a*SR):int((a+.25)*SR)])-db(bed[int(a*SR):int((a+.25)*SR)])] if r<5])
