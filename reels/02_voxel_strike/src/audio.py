# голос + свой бит + звуки из пака: python3 audio.py <папка sounds игры>
import sys,os,subprocess,wave,numpy as np
D=os.path.dirname(os.path.abspath(__file__))+'/../';SR=48000;LEN=22.3;N=int(LEN*SR);G=sys.argv[1]
def rd(f,af='anull'):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-af',af,'-f','f32le','-'],capture_output=True).stdout,'f4').copy()
def put(m,x,t,g=1):
    i=int(t*SR)
    if i<0:x=x[-i:];i=0
    n=min(len(x),N-i);m[i:i+n]+=x[:n]*g
T0=[.05,1.45,4.05,6.1,11.2,13.35,16.1,19.15];w=lambda l,s:T0[l]+s/1.06
v=np.zeros(N)
for i,t in enumerate(T0):
    x=rd(f'{D}assets/voice/derz{i}.wav','atempo=1.06,highpass=f=80,acompressor=threshold=-20dB:ratio=3:attack=5:release=80,treble=g=2');x*=.15/np.sqrt((x[np.abs(x)>.02]**2).mean());put(v,x,t)
rng=np.random.default_rng(4);T=lambda d:np.arange(int(d*SR))/SR
def b808(f,d):t=T(d);return np.tanh(3.2*np.sin(2*np.pi*(f*t+f*.35*(1-np.exp(-t*30))/10)))*np.exp(-t*4.2)
def kick():t=T(.25);return np.tanh(2.5*np.sin(2*np.pi*(46*t+10*(1-np.exp(-t*34))))*np.exp(-t*13))
def nse(d,k,g):t=T(d);return np.diff(rng.normal(size=len(t)+1))*np.exp(-t*k)*g
def bell(f):t=T(.22);return (np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.483*t)))*.5*np.exp(-t*15)
def hit():t=T(.7);return np.sin(2*np.pi*(36*t+15*(1-np.exp(-t*22))))*np.exp(-t*6)+.3*rng.normal(size=len(t))*np.exp(-t*40)
def rise(d):t=T(d);n=rng.normal(size=len(t));return np.diff(np.append(n,0))*(t/d)**3*.5
m=np.zeros(N);b=60/132;line=[0,0,3,0,-2,0,5,3,0,7,5,3,-2,0,3,-5]
quiet=lambda t:t<.1 or 2.9<t<4.05 or 14.95<t<16.1 or t>21.9
for i in range(int((LEN+1)/b*4)):
    t=8.6-19*b+i*b/4+0
    if t<0 or t>=LEN or quiet(t):continue
    hot=8.55<t<11.15 or t>19.1;k=i%16
    if k in(0,6,10):put(m,kick(),t,.9);put(m,b808([41.2,41.2,49,36.7][i//16%4],.36),t,.6)
    if k in(4,12):put(m,nse(.17,26,.6),t,.6)
    if i%2==0 or hot and k>12:put(m,nse(.05,90,.3),t,.5)
    if hot or 16.1<t<19:
        if i%2==0:put(m,bell(329.6*2**(line[i//2%16]/12)),t,.34 if hot else .16)
env=np.convolve(np.abs(v),np.ones(4800)/4800,'same');m*=1-.6*np.clip(env/.04,0,1)
lvl=np.where((np.arange(N)/SR>8.55)&(np.arange(N)/SR<11.15)|(np.arange(N)/SR>21.3),.17,.085);lvl=np.convolve(lvl,np.ones(2400)/2400,'same')
e=np.zeros(N);C={}
def s(n,t,g):  # звук ставится так, чтобы его громкая часть попала в t
    if n not in C:
        x=rd(f'{D}assets/sfx/{n}');x/=np.abs(x).max()+1e-9;r=np.array([np.sqrt((x[i:i+480]**2).mean()) for i in range(0,len(x),480)]);C[n]=x[max(0,int(np.argmax(r>r.max()*.25))*480-240):]
    put(e,C[n],t,g)
for t,n in((.05,1),(1.42,4),(1.62,3),(2.98,5),(4.05,1),(6.06,4),(8.52,3),(10.03,5),(11.1,1),(13.33,4),(16.05,3),(w(6,1.04),1),(19.1,3),(19.4,5)):s(f'вуш {n}.mp3',t,.34)
for t,g in((.05,.8),(w(1,1.2),.5),(w(3,.68),.7),(8.6,.6),(w(4,1.64),.6),(w(6,.44),.45),(19.17,.7)):put(e,hit(),t,g*.6)
s('удар мемный.mp3',3.02,.75);s('вспышка фотоаппарата.mp3',8.56,.3)
for t in(w(2,1.16),w(3,1.8),11.28,11.7,11.96,w(7,1.4)):s('поп 1.mp3',t,.3)
for i in range(4):s('поп 3.mp3',8.58+.07*i,.25)
put(e,rise(.5),2.45,.10);put(e,rise(.55),8.0,.10);put(e,rise(.6),18.05,.12)
x=rd(D+'assets/sfx/scream.wav');x=x/np.abs(x).max();x=x[int(.08*SR):int(.08*SR)+int(.77*SR)];put(e,x,15.08,.62)
s('прерывание пластинки.mp3',15.6,.35)
c=rd(D+'assets/sfx/сверчки мкем.mp3');c/=np.abs(c).max();put(e,c[int(.3*SR):int(1.0*SR)],3.35,.16);put(e,c[int(.3*SR):int(.55*SR)],15.86,.2)
x=rd(D+'assets/sfx/boom.wav');x/=np.abs(x).max();put(e,x[int(.28*SR):],w(6,2.72)-.1,.5)
s('щелкает выключателем.mp3',w(7,1.96)+.35,.5);s('поп 1.mp3',w(7,1.96)+.42,.4)
r=rd(G+'/fire_rif.wav')
for t in(8.95,9.05,9.15,9.6,9.7,10.3,10.43,10.56,10.69):put(e,r,t,.26)
for t in(10.58,10.72):put(e,rd(G+'/mark_head.wav'),t,.35)
mm=m*lvl;o=v+mm+e*.62;o[-int(.15*SR):]*=np.linspace(1,0,int(.15*SR));o=np.tanh(o*1.15)/1.15
h=wave.open(D+'mix_raw.wav','wb');h.setparams((1,2,SR,0,'NONE',''));h.writeframes((np.clip(o/max(1,np.abs(o).max()/.98),-1,1)*32767).astype('<i2').tobytes());h.close()
q=lambda a,x,y:20*np.log10(np.sqrt((a[int(x*SR):int(y*SR)]**2).mean())+1e-9)
print('под речью 16.2-18.5: голос %.0f, музыка %.0f; монтаж 8.7-11: музыка %.0f, эффекты %.0f'%(q(v,16.2,18.5),q(mm,16.2,18.5),q(mm,8.7,11),q(e*.62,8.7,11)))
