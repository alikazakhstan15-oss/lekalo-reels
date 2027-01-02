# голос + музыка и звуки только из пака: python3 audio.py
import sys,os,subprocess,wave,numpy as np
D=os.path.dirname(os.path.abspath(__file__))+'/../';SR=48000;LEN=22.3;N=int(LEN*SR)
def rd(f,af='anull'):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-af',af,'-f','f32le','-'],capture_output=True).stdout,'f4').copy()
def put(m,x,t,g=1):
    i=int(t*SR)
    if i<0:x=x[-i:];i=0
    n=min(len(x),N-i);m[i:i+n]+=x[:n]*g
T0=[.05,1.45,4.05,6.1,11.2,13.35,16.1,19.15];
MAP={1:([.08,.52,.68,1.2],[.08,.52,.64,.96]),6:([.08,.44,1.08,1.32,2.24,2.52,2.72],[.08,.48,1.2,1.44,2.04,2.28,2.48])}
def w(l,s):
    if l in MAP:a,b=MAP[l];s=s+b[-1]-a[-1] if s>a[-1] else np.interp(s,a,b)
    return T0[l]+s/1.06
# голос: один дубль, режется по фразам; громкость общая, фразы отдельно не выравниваются
ST=[.08,1.28,3.20,5.56,8.36,10.84,12.84,16.12];OF=[.08,.08,.12,.12,.12,.20,.08,.12];Z=1.06
x=rd(f'{D}assets/voice/one.wav',f'atempo={Z},highpass=f=80,acompressor=threshold=-20dB:ratio=3:attack=5:release=80');x*=.15/np.sqrt((x[np.abs(x)>.02]**2).mean())
v=np.zeros(N)
for i,t in enumerate(T0):
    q=x[int(max(0,ST[i]-.09)/Z*SR):int((ST[i+1]-.11)/Z*SR) if i<7 else len(x)].copy();k=int(.008*SR);q[:k]*=np.linspace(0,1,k);q[-4*k:]*=np.linspace(1,0,4*k)
    put(v,q,t+(OF[i]-min(.09,ST[i]))/Z)
# музыка из пака: «Для свободного использования.mp3», 142,5 удара в минуту, бит входит на 8,88 с
x=rd(D+'assets/sfx/music.mp3');m=x[int(.28*SR):int(.28*SR)+N].copy();m/=np.sqrt((m[int(9*SR):int(13*SR)]**2).mean())
tt=np.arange(N)/SR;lvl=np.interp(tt,[0,2.88,2.95,4.02,4.1,8.5,8.6,11.1,11.3,15.0,15.06,16.08,16.16,19.1,19.2,21.3,21.6,22.3],[.08,.08,0,0,.08,.08,.21,.21,.026,.026,0,0,.026,.026,.03,.03,.14,.14])
env=np.convolve(np.abs(v),np.ones(4800)/4800,'same');m*=1-.35*np.clip(env/.04,0,1)
e=np.zeros(N);C={}
def s(n,t,g):  # звук ставится так, чтобы его громкая часть попала в t
    if n not in C:
        x=rd(f'{D}assets/sfx/{n}');x/=np.abs(x).max()+1e-9;r=np.array([np.sqrt((x[i:i+480]**2).mean()) for i in range(0,len(x),480)]);C[n]=x[max(0,int(np.argmax(r>r.max()*.25))*480-240):]
    put(e,C[n],t,g)
for t,n in((.05,1),(1.42,4),(1.62,3),(2.98,5),(4.05,1),(6.06,4),(8.5,3),(10.25,5),(11.1,1),(13.33,4),(16.05,3),(w(6,1.04),1),(19.1,3),(19.4,5)):s(f'вуш {n}.mp3',t,.34)
for t,n,g in((.05,'удар мемный',.55),(w(1,1.2),'удар майнкрафт',.4),(w(3,.68),'удар мемный',.5),(w(4,1.64),'бонк',.4),(w(6,.44),'удар майнкрафт',.4),(19.12,'удар майнкрафт',.3)):s(n+'.mp3',t,g)
s('скала.mp3',3.02,.34);s('вспышка фотоаппарата.mp3',8.56,.3);s('телепорт эндермена майнкрафт.mp3',4.05,.25)
for t in(w(2,1.16),w(3,1.8),11.28,11.7,11.96,w(7,1.4)):s('поп 1.mp3',t,.3)
for i in range(4):s('поп 3.mp3',8.58+.07*i,.25)
for t in(10.524,10.654,10.784,10.914):s('удар майнкрафт.mp3',t,.3)
x=rd(D+'assets/sfx/scream.wav');x=x/np.abs(x).max();x=x[int(.08*SR):int(.08*SR)+int(.77*SR)];put(e,x,15.08,.62)
s('прерывание пластинки.mp3',15.6,.35)
c=rd(D+'assets/sfx/сверчки мкем.mp3');c/=np.abs(c).max();put(e,c[int(.3*SR):int(.55*SR)],15.86,.2)
x=rd(D+'assets/sfx/boom.wav');x/=np.abs(x).max();x=x[int(.28*SR):int(.95*SR)];put(e,x*np.linspace(1,0,len(x))**.7,w(6,2.72)-.1,.42)
s('щелкает выключателем.mp3',w(7,1.96)+.35,.5);x=rd(D+'assets/sfx/майнкрафт левел.mp3');put(e,x[:int(.9*SR)]/np.abs(x).max()*np.linspace(1,0,int(.9*SR)),w(7,1.96)+.42,.3)
mm=m*lvl;o=v+mm+e*.62;o[-int(.15*SR):]*=np.linspace(1,0,int(.15*SR));o=np.tanh(o*1.15)/1.15
h=wave.open(D+'mix_raw.wav','wb');h.setparams((1,2,SR,0,'NONE',''));h.writeframes((np.clip(o/max(1,np.abs(o).max()/.98),-1,1)*32767).astype('<i2').tobytes());h.close()
q=lambda a,x,y:20*np.log10(np.sqrt((a[int(x*SR):int(y*SR)]**2).mean())+1e-9)
print('под речью 16.2-18.5: голос %.0f, музыка %.0f; монтаж 8.7-11: музыка %.0f, эффекты %.0f'%(q(v,16.2,18.5),q(mm,16.2,18.5),q(mm,8.7,11),q(e*.62,8.7,11)))
