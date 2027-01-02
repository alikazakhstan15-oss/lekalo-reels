# python3 -I build_audio.py ПАПКА_ПАКА : тёмный бит своим синтезом + мягкие звуки пака на движениях + голос
import sys,json,re,wave,os,subprocess,numpy as np
K=sys.argv[1];D=os.path.dirname(os.path.abspath(__file__));SR=44100;s=open(D+'/timing.js').read();W=json.loads(re.search(r'W=(\[.*?\]);export',s)[1]);END=float(re.search(r'END=([\d.]+)',s)[1]);N=int(END*SR);rng=np.random.default_rng(3)
at=lambda l,i:W[l][i][1];M=np.zeros((N,2));X=np.zeros((N,2));T=lambda d:np.arange(int(d*SR))/SR
def add(B,t,a,g=1,p=0):
    i=int(t*SR);a=a if a.ndim==2 else np.stack([a*(1-max(0,p)),a*(1+min(0,p))],1)
    if i<0:a=a[-i:];i=0
    n=min(len(a),N-i)
    if n>0:B[i:i+n]+=a[:n]*g
def lp(x,f):F=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(F/(1+(q/f)**4),len(x))
no=lambda d:rng.standard_normal(int(d*SR));hz=lambda m:440*2**((m-69)/12);saw=lambda f,t:2*((f*t)%1)-1
b=60/92;q=T(.35);KK=np.sin(2*np.pi*(44*q+5*(1-np.exp(-q*34))))*np.exp(-q*9);q=T(.25);n=no(.25);SN=(lp(n,6000)-lp(n,700))*np.exp(-q*20);q=T(.05);n=no(.05);HH=(n-lp(n,8000))*np.exp(-q*85)
root=[33,33,29,31]
q=T(END);M+=(lp(saw(hz(33),q)+saw(hz(33)*1.004,q),170)*(.8+.2*np.sin(q*.9)))[:N,None]*.10
for i in range(int(END/b)+1):
    t=i*b;r=root[(i//4)%4]
    if i%4 in(0,) or i%8==6:add(M,t,KK,.7)
    if i%4==2:add(M,t,SN,.28)
    for k in range(4):add(M,t+k*b/4,HH,.10 if k%2 else .17,.3 if k%2 else -.3)
    if i%4 in(0,3):
        q=T(b*1.6);add(M,t+(b/2 if i%4==3 else 0),np.tanh(2*np.sin(2*np.pi*hz(r)*q))*np.exp(-q*2.2)*np.minimum(1,q/.01),.30)
    for k,mm in enumerate([57,64,60,68,64,60][(i%3)*2:(i%3)*2+2]):
        q=T(1.1);f=hz(mm+12);a=(np.sin(2*np.pi*f*q)+.4*np.sin(2*np.pi*f*2.01*q)*np.exp(-q*6))*np.exp(-q*4.5)*np.minimum(1,q/.004);add(M,t+k*b/2,a,.06,.4-.8*k);add(M,t+k*b/2+b*.75,a,.022,-.4+.8*k)
C={}
def fx(i,t,g,dur=None):
    if i not in C:
        f=[x for x in os.listdir(K+'/sfx') if x.startswith(i)][0];a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',K+'/sfx/'+f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float);C[i]=a/np.abs(a).max()
    a=C[i];e=np.convolve(np.abs(a).max(1),np.ones(300)/300,'same')[:SR*2];p=int(np.argmax(e>.6*e.max()));
    if dur:a=a[:p+int(dur*SR)].copy();k=int(dur*SR*.5);a[-k:]*=np.linspace(1,0,k)[:,None]
    add(X,t-p/SR,a,g)
def boom(t,g):q=T(1.1);add(X,t,np.sin(2*np.pi*(38*q+3*(1-np.exp(-q*24))))*np.exp(-q*4.5)*np.minimum(1,q/.005),g)
def swell(t,d,g):q=T(d);n=no(d);e=np.sin(np.pi*q/d)**2;add(X,t-d/2,(lp(n,1600)-lp(n,250))*e,g)
boom(.03,.8)
for t,d in [(at(0,2)+.47,1.1),(at(1,0)+.2,.8),(at(2,0)-.1,.7),(at(2,6)+.5,1.1),(at(4,0)+.05,.8),(at(5,0)+.2,1.0),(at(6,0)-.12,.8)]:swell(t,d,.5)
for i,t in [('017',at(0,2)+.47),('020',at(2,0)-.1),('017',at(2,6)+.5),('013',at(5,0)+.22),('020',at(6,0)-.12)]:fx(i,t,.38)
boom(at(0,2)+.75,.7);boom(at(2,0)+.2,.7)
for t in [at(1,2),at(1,5)]:fx('050',t,.28)
fx('052',at(1,8),.3);fx('051',at(3,1),.25);fx('052',at(3,4),.3)
for k in range(12):fx('071',at(3,8)+k*.065,.10)
boom(at(3,9)+.1,.6)
for t in [at(4,1),at(4,6),at(4,8),at(4,11)]:fx('050',t+.03,.3)
fx('022',at(5,3),.28,.8);fx('028',at(5,10)+.02,.6,.4);boom(at(6,0)+.1,.9);fx('052',W[6][-1][2]+.05,.35);boom(W[6][-1][2]+.05,.7)
w=wave.open(D+'/audio/vo.wav');v=np.frombuffer(w.readframes(N),np.int16)/32768.;v=np.pad(v,(0,max(0,N-len(v))))[:N];v=v/np.abs(v).max();F=np.fft.rfft(v);f=np.fft.rfftfreq(N,1/SR);v=np.fft.irfft(F*(f>75)*(1+.35*(f>2500)*(f<6500)),N);v/=np.abs(v).max()
env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.convolve(np.clip(env/.05,0,1),np.ones(5000)/5000,'same');ti=np.arange(N)/SR;fo=np.clip((END-ti)/.35,0,1)
bed=(M*.55*(1-.5*on)[:,None]+X*.5*(1-.35*on)[:,None])*fo[:,None];Y=np.tanh(bed+v[:,None]*.95)
w=wave.open(D+'/audio/pre.wav','w');w.setparams((2,2,SR,0,'NONE',''));w.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'фон',round(db(bed[m]),1));print('мало запаса:',[(round(float(a),2),round(float(r),1)) for a in np.arange(0,END-.3,.25) if env[int((a+.12)*SR)]>.05 for r in [db(v[int(a*SR):int((a+.25)*SR)])-db(bed[int(a*SR):int((a+.25)*SR)])] if r<5])
