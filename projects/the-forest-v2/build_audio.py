# python3 -I build_audio.py ПАПКА_ПАКА : тёмный бит своим синтезом + мягкие звуки пака на движениях + голос
import sys,json,re,wave,os,subprocess,numpy as np
K=sys.argv[1];D=os.path.dirname(os.path.abspath(__file__));SR=44100;V=D+'/../the-forest';s=open(V+'/timing.js').read();W=json.loads(re.search(r'W=(\[.*?\]);export',s)[1]);END=26.4;N=int(END*SR);rng=np.random.default_rng(3)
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
# каждый звук стоит на своём движении из film/index.html
boom(.05,.9);fx('020',.3,.3);fx('017',3.15,.35);boom(.8,.6)
for t in(3.83,4.47):fx('020',t,.5);boom(t,.9)
swell(4.85,.5,.5);fx('071',5.1,.25);swell(5.8,.5,.5);fx('071',6.05,.2)
swell(6.75,.7,.7);boom(6.9,.8);swell(8.68,.7,.7);fx('017',8.68,.4);boom(9.37,.6);fx('053',9.55,.35)
swell(10.4,.6,.5);fx('052',10.95,.25);fx('051',11.2,.22);swell(11.6,.3,.6);fx('071',11.77,.5);boom(11.77,.6)
for k in range(14):fx('071',12.92+1.0*(k/14)**1.7,.10)
boom(13.95,.5);swell(14.35,.6,.6)
for t in(14.9,16.5,17.44,18.3):
    n=no(.5);q=T(.5);add(X,t-.08,(lp(n,5200)-lp(n,1900))*(.5+.5*np.sin(2*np.pi*9*q))*np.sin(np.pi*q/.5),.10)
swell(19.3,.8,.6);fx('022',20.1,.28,.8);fx('028',22.0,.6,.4);swell(22.3,.4,.6);boom(22.5,1.0);fx('059',22.6,.16,.7);boom(23.27,.5);fx('020',23.24,.22);swell(24.25,.5,.6);fx('052',24.5,.35);boom(24.45,.7)
w=wave.open(V+'/audio/vo.wav');v=np.frombuffer(w.readframes(N),np.int16)/32768.;v=np.pad(v,(0,max(0,N-len(v))))[:N];v=v/np.abs(v).max();F=np.fft.rfft(v);f=np.fft.rfftfreq(N,1/SR);v=np.fft.irfft(F*(f>75)*(1+.35*(f>2500)*(f<6500)),N);v/=np.abs(v).max()
env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.convolve(np.clip(env/.05,0,1),np.ones(5000)/5000,'same');ti=np.arange(N)/SR;fo=np.clip((END-ti)/.35,0,1)
bed=(M*.55*(1-.5*on)[:,None]+X*.5*(1-.35*on)[:,None])*fo[:,None];Y=np.tanh(bed+v[:,None]*.95)
w=wave.open(D+'/pre.wav','w');w.setparams((2,2,SR,0,'NONE',''));w.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/mix.wav'],check=True);os.remove(D+'/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'фон',round(db(bed[m]),1));print('мало запаса:',[(round(float(a),2),round(float(r),1)) for a in np.arange(0,END-.3,.25) if env[int((a+.12)*SR)]>.05 for r in [db(v[int(a*SR):int((a+.25)*SR)])-db(bed[int(a*SR):int((a+.25)*SR)])] if r<5])
