# голос + музыка и звуки только из пака: python3 audio.py
import sys,os,subprocess,wave,numpy as np
D=os.path.dirname(os.path.abspath(__file__))+'/../';SR=48000;LEN=17.3;N=int(LEN*SR)
Q=D+'../02_voxel_strike/assets/sfx/'
def rd(f,af='anull'):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-af',af,'-f','f32le','-'],capture_output=True).stdout,'f4').copy()
def put(m,x,t,g=1):
    i=int(t*SR)
    if i<0:x=x[-i:];i=0
    n=min(len(x),N-i);m[i:i+n]+=x[:n]*g
T0=[.1,1.95,5.15,6.75,8.45,10.15,11,12.45,13.35,15.25]
w=lambda l,s:T0[l]+s/1.06
# голос: один дубль, режется по фразам; громкость общая, фразы отдельно не выравниваются
ST=[.20,2.32,3.40,5.12,6.92,8.72,9.52,11.24,12.28,14.28];OF=[0]*10;Z=1.06
x=rd(f'{D}assets/voice/one.wav',f'atempo={Z},highpass=f=80,acompressor=threshold=-20dB:ratio=3:attack=5:release=80');x*=.15/np.sqrt((x[np.abs(x)>.02]**2).mean())
v=np.zeros(N)
for i,t in enumerate(T0):
    q=x[int(max(0,ST[i]-.09)/Z*SR):int((ST[i+1]-.11)/Z*SR) if i<9 else len(x)].copy();k=int(.008*SR);q[:k]*=np.linspace(0,1,k);q[-4*k:]*=np.linspace(1,0,4*k)
    put(v,q,t+(OF[i]-min(.09,ST[i]))/Z)
# музыка из пака: «Для свободного использования.mp3», 142,5 удара в минуту, бит входит на 8,88 с и ложится на начало боя
M0=3;BT=60/142.5;o=int((8.88-M0)*SR)
x=rd(Q+'music.mp3');m=x[o:o+N].copy();m/=np.sqrt((m[int(3.4*SR):int(5*SR)]**2).mean())
tt=np.arange(N)/SR;lvl=np.interp(tt,[0,2.9,3,5.05,5.2,11.55,11.65,13.25,13.35,16.3,16.6,17.3],[.06,.06,.27,.27,.03,.03,0,0,.03,.03,.14,.14])
env=np.convolve(np.abs(v),np.ones(4800)/4800,'same');m*=1-.35*np.clip(env/.04,0,1)
e=np.zeros(N);C={}
def s(n,t,g):  # звук ставится так, чтобы его громкая часть попала в t
    if n not in C:
        x=rd(Q+n);x/=np.abs(x).max()+1e-9;r=np.array([np.sqrt((x[i:i+480]**2).mean()) for i in range(0,len(x),480)]);C[n]=x[max(0,int(np.argmax(r>r.max()*.25))*480-240):]
    put(e,C[n],t,g)
for t,n in((.03,1),(1.86,4),(2.95,3),(5.12,4),(w(2,.94),1),(6.74,5),(8.3,3),(w(4,.57),1),(w(4,.85),4),(w(4,1.33),3),(10.82,5),(13.3,1)):s(f'вуш {n}.mp3',t,.32)
for t,n,g in((.03,'удар мемный',.5),(w(0,1.52),'удар майнкрафт',.35),(w(1,.52),'удар майнкрафт',.28),(w(5,.28),'удар мемный',.45),(w(6,.52),'удар мемный',.5),(w(8,1.6),'удар майнкрафт',.35)):s(n+'.mp3',t,g)
for q in(0,1,2.5,3.5,4.25):s('удар майнкрафт.mp3',M0+q*BT,.3)
for q in(0,.6,.88,1.36):s('вспышка фотоаппарата.mp3',w(4,q),.2)
for t in(w(3,.32),w(9,.12)):s('поп 1.mp3',t,.3)
s('печатает на клавиатуре тихо.mp3',w(3,.95),.16) if os.path.exists(Q+'печатает на клавиатуре тихо.mp3') else None
s('прерывание пластинки.mp3',w(7,-.1),.22)
x=rd(Q+'boom.wav');x/=np.abs(x).max();x=x[int(.28*SR):int(.95*SR)];put(e,x*np.linspace(1,0,len(x))**.7,M0+2*BT-.05,.35)
s('щелкает выключателем.mp3',16.45,.45)
mm=m*lvl;o=v+mm+e*.62;o[-int(.15*SR):]*=np.linspace(1,0,int(.15*SR));o=np.tanh(o*1.15)/1.15
h=wave.open(D+'mix_raw.wav','wb');h.setparams((1,2,SR,0,'NONE',''));h.writeframes((np.clip(o/max(1,np.abs(o).max()/.98),-1,1)*32767).astype('<i2').tobytes());h.close()
q=lambda a,x,y:20*np.log10(np.sqrt((a[int(x*SR):int(y*SR)]**2).mean())+1e-9)
print('под речью 13.5-16: голос %.0f, музыка %.0f, эффекты %.0f; бой 3-5: музыка %.0f, эффекты %.0f'%(q(v,13.5,16),q(mm,13.5,16),q(e*.62,13.5,16),q(mm,3,5),q(e*.62,3,5)))
