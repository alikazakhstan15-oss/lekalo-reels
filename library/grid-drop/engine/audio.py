"""grid-drop: музыка (синтез), эффекты, озвучка -> wav.  python3 audio.py <project_dir> out.wav"""
import sys,json,wave,numpy as np
from scipy.signal import butter,sosfilt,resample_poly
P=sys.argv[1]; C=json.load(open(P+'/project.json')); SR=48000; N=int(C['dur']*SR); r=np.random.default_rng(5)
def T(d): return np.arange(int(d*SR))/SR
def flt(x,f,k): return sosfilt(butter(2,f,k,fs=SR,output='sos'),x)
def add(b,x,t,g=1,pan=0):
    i=int(t*SR); x=x[:max(0,N-i)]; b[i:i+len(x),0]+=x*g*(1-max(0,pan)); b[i:i+len(x),1]+=x*g*(1+min(0,pan))
# --- ударные / бас / ковбелл, 161 BPM
t=T(.32); kick=np.tanh(2.2*np.sin(2*np.pi*(48*t+7.5*(1-np.exp(-t*34))))*np.exp(-t*9))
t=T(.22); clap=flt(r.normal(size=len(t)),[900,6500],'band')*(np.exp(-t*22)+.7*np.exp(-np.maximum(t-.012,0)*60)*(t>.012)); clap/=abs(clap).max()
t=T(.05); hat=flt(r.normal(size=len(t)),7500,'high')*np.exp(-t*90); hat/=abs(hat).max()
def bass(f,d): t=T(d); return np.tanh(2.6*np.sin(2*np.pi*(f*t+.35*(1-np.exp(-t*30)))))*np.minimum(1,t/.004)*np.exp(-t*2.2)*np.minimum(1,(d-t)/.02)
def bell(f): t=T(.3); s=np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.504*t)); return flt(s,[500,5200],'band')*np.exp(-t*13)*.5
B=60/161; mus=np.zeros((N,2)); duck=np.ones(N); n=0; lead=[0,None,0,3,None,0,-2,None,0,None,7,5,None,3,0,None]; root=[0,0,-4,-2]
while n*B/2<C['dur']-.35:
    tt=n*B/2; bar=n//8; s=n%8; intro=tt<C['flashes'][0]; f0=220*2**(root[bar//2%4]/12)
    if s in((0,3,6) if bar%2 else (0,5)) and not(intro and bar<2): add(mus,kick,tt,.85); i=int(tt*SR); e=1-.6*np.exp(-T(.25)*14); duck[i:i+len(e)]*=e[:len(duck)-i]
    if s==4: add(mus,clap,tt,.42)
    add(mus,hat,tt,.16 if s%2 else .24,.3 if s%2 else -.2)
    if bar%4==3 and s>5: add(mus,hat,tt+B/4,.16)
    if s in(0,3,6) and not(intro and bar<1): add(mus,bass(f0/4,B*1.35),tt,.34)
    m=lead[n%16]
    if m is not None: add(mus,bell(880*2**((m+root[bar//2%4])/12)),tt,.10 if intro else .17,.25)
    n+=1
mus*=duck[:,None]**.5
# --- эффекты
fx=np.zeros((N,2))
def whoosh(d,a=300,b=7000,up=.6):
    t=T(d); x=r.normal(size=len(t)); o=np.zeros(len(t)); k=24; L=len(t)//k
    for i in range(k): c=a*(b/a)**(np.sin(np.pi*min(1,(i+.5)/k/up/2+.0))); o[i*L:(i+1)*L]=flt(x,[c*.7,min(c*1.5,20000)],'band')[i*L:(i+1)*L]
    e=np.where(t<d*up,(t/(d*up))**2,np.exp(-(t-d*up)*12)); o=flt(o,11000,'low')*e; return o/abs(o).max()
def pop(f=620): t=T(.09); return np.sin(2*np.pi*(f*t+3*(1-np.exp(-t*60))))*np.exp(-t*45)
t=T(.7); boom=np.tanh(1.8*np.sin(2*np.pi*(38*t+6*(1-np.exp(-t*16))))*np.exp(-t*5))
t=T(.3); thud=np.sin(2*np.pi*(70*t+3*(1-np.exp(-t*40))))*np.exp(-t*16)+.35*flt(r.normal(size=len(t)),[300,1800],'band')*np.exp(-t*30)
t=T(.03); tick=flt(r.normal(size=len(t)),[2500,8000],'band')*np.exp(-t*160); tick/=abs(tick).max()
t=T(.14); paper=flt(r.normal(size=len(t)),3000,'high')*np.exp(-t*26); paper/=abs(paper).max()
h=C['hook']; add(fx,boom,0,.6); add(fx,whoosh(.35,up=.15),0,.3)
for w,x in h['words'][1:]: add(fx,pop(),x,.28)
add(fx,whoosh(.3),h['old_in']-.1,.25); add(fx,whoosh(.4,200,3000),h['bin_in']-.1,.3); add(fx,whoosh(.5),h['throw']+.02,.35); add(fx,thud,h['throw']+.49,.9); add(fx,whoosh(.25),h['bin_out']-.05,.2)
def decode(a,d): [add(fx,tick,a+x,.16,.3*np.sin(i)) for i,x in enumerate(np.arange(0,d,.045))]
decode(C['promise']['t']+.05,.75)
for F in C['flashes']: add(fx,whoosh(.45,400,9000,.55),F-.12,.55); add(fx,boom,F+.1,.5)
for b in C['blocks']:
    for k in range(len(b['items'])): add(fx,paper,b['tags_at']+k*.13,.26); add(fx,pop(900+60*k),b['tags_at']+k*.13+.05,.2)
    for p in b['photos']: add(fx,whoosh(.25),p[1]-.08,.3); add(fx,pop(480),p[1]+.08,.25)
c=C['flashes'][-1]+.17; add(fx,whoosh(.4,250,5000,.4),c-.05,.35); decode(c+.3,.8)
# --- голос + дакинг
vo=np.zeros(N)
for t0,n in C['vo']:
    w=wave.open(f'{P}/vo/{n}.wav'); x=np.frombuffer(w.readframes(w.getnframes()),np.int16)/32768.; x=resample_poly(x,SR//50,w.getframerate()//50); x=flt(x,85,'high'); x=x+.35*flt(x,3200,'high'); x=np.tanh(x/np.sqrt((x[abs(x)>.02]**2).mean())*.2*1.5)/1.2; i=int(t0*SR); x=x[:N-i]; vo[i:i+len(x)]+=x
e=sosfilt(butter(1,6,'low',fs=SR,output='sos'),abs(vo)); g=1/(1+np.clip(e,0,.3)*9)
out=mus*.42*g[:,None]+fx*.55*(g[:,None]**.5)+vo[:,None]*1.05
fo=int(.25*SR); out[-fo:]*=np.linspace(1,0,fo)[:,None]; out=np.tanh(out*1.1)*.9
w=wave.open(sys.argv[2],'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out*32767).astype(np.int16).tobytes()); w.close()
