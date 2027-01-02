# python3 -I build_audio.py ПАПКА_ПАКА a|b|c : тёмный бит своим синтезом + мягкие звуки пака на движениях + голос
import sys,json,re,wave,os,subprocess,numpy as np
K=sys.argv[1];V=sys.argv[2];D=os.path.dirname(os.path.abspath(__file__))+'/'+V;SR=44100;s=open(D+'/timing.js').read();W=json.loads(re.search(r'W=(\[.*?\]);export',s)[1]);END=float(re.search(r'END=([\d.]+)',s)[1]);N=int(END*SR);rng=np.random.default_rng(3)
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
if V=='a':
    drone(0,7.6,.2);[heart(t) for t in(.1,1.1,2.1,3.0,3.9,4.8,5.5,6.1)]
    for t,g in((1.3,.5),(3.15,.5),(4.4,.5),(6.25,.3),(7.7,.7),(10.35,.3)):swell(t,1.0,g*.8);fx('017',t+.25,.16);boom(t+.3,.75)
    fx('066',7.0,.35,.5);fx('036',7.1,.22,.5);mus(30,0,7.95,1.9,.5);mus(34,0,10.55,3.6,.55);fx('022',11.0,.25,.7);fx('028',12.34,.6,.4);fx('028',13.18,.6,.4);fx('011',13.34,.14,.8)
if V=='b':
    mus(10,0,0,6.35,.55);beat(6.4,8.25,176);drone(8.4,1.5,.1);mus(30,0,10.0,3.36,.5);fx('055',8.3,.5,.5);fx('059',8.9,.35,1.0);drone(13.4,2.3,.2)
    for t in(.12,2.5,2.62,3.05,4.3,4.75,5.05,5.35,8.58,10.18):fx('052' if t<5 else '053',t,.32,.3)
    for t in(0,2.05,4.05,6.35,9.9):fx('025',t+.1,.4,.5)
    for t in(2.3,4.33,6.63,8.45):fx('020',t,.25)
    fx('065',3.1,.3);fx('036',7.4,.22,.5);boom(8.6,.8);fx('022',11.05,.22,.7);fx('028',12.59,.55,.4);fx('028',13.43-.1,.5,.4);fx('071',13.36,.6);heart(13.9);heart(14.9)
if V=='c':
    beat(0,8.45,105,31,.9);beat(8.5,12.3,105,31,.9)
    for t in(.03,.6,1.17,2.68,3.66,4.24,4.88,6.4,7.58,8.5):boom(t,.75);fx('066',t,.16,.35)
    for t in(.58,1.15,2.1,2.35,3.45,4.2,4.84,5.55,7.25,8.35,10.1):fx('020',t,.28)
    fx('065',3.72,.35,.3);fx('022',9.2,.22,.7);fx('028',10.79,.55,.4);fx('028',11.63,.55,.4);fx('011',11.8,.14,.8)
w=wave.open(D+'/audio/vo.wav');v=np.frombuffer(w.readframes(N),np.int16)/32768.;v=np.pad(v,(0,max(0,N-len(v))))[:N];v=v/np.abs(v).max();F=np.fft.rfft(v);f=np.fft.rfftfreq(N,1/SR);v=np.fft.irfft(F*(f>75)*(1+.35*(f>2500)*(f<6500)),N);v/=np.abs(v).max()
env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.convolve(np.clip(env/.05,0,1),np.ones(5000)/5000,'same');ti=np.arange(N)/SR;fo=np.clip((END-ti)/.35,0,1)
bed=(M*.55*(1-.5*on)[:,None]+X*.5*(1-.35*on)[:,None])*fo[:,None];Y=np.tanh(bed+v[:,None]*.95)
w=wave.open(D+'/audio/pre.wav','w');w.setparams((2,2,SR,0,'NONE',''));w.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'фон',round(db(bed[m]),1));print('мало запаса:',[(round(float(a),2),round(float(r),1)) for a in np.arange(0,END-.3,.25) if env[int((a+.12)*SR)]>.05 for r in [db(v[int(a*SR):int((a+.25)*SR)])-db(bed[int(a*SR):int((a+.25)*SR)])] if r<5])
