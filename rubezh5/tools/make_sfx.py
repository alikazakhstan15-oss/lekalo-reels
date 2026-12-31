"""Синтез всех звуков игры (без сэмплов). python3 tools/make_sfx.py"""
import numpy as np, wave, os
R=22050; out=os.path.join(os.path.dirname(__file__),'../assets/sfx'); rng=np.random.default_rng(5)
t=lambda d:np.arange(int(R*d))/R
noise=lambda d:rng.uniform(-1,1,int(R*d))
def lp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(q/f)**4)**.5,len(x))
def hp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); r=(q/f)**2; return np.fft.irfft(X*r/(1+r),len(x))
bp=lambda x,a,b:hp(lp(x,b),a)
e=lambda d,k:np.exp(-t(d)*k)
def sweep(d,a,b,k): f=b+(a-b)*np.exp(-t(d)*k); return np.sin(2*np.pi*np.cumsum(f)/R)
def save(n,x,g=.9,fade=.01):
    x=np.asarray(x,float); x=np.tanh(x/np.max(np.abs(x))*1.4); x=x/np.max(np.abs(x))*g
    k=int(R*fade); x[-k:]*=np.linspace(1,0,k)
    with wave.open(f'{out}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
def mix(d,*p):
    y=np.zeros(int(R*d))
    for o,x in p: i=int(o*R); m=min(len(x),len(y)-i); y[i:i+m]+=x[:m]
    return y
def shot(n,d,crack,body,f0,tail,cut,g=.95):
    c=hp(noise(d),1500)*e(d,crack); b=lp(noise(d),cut)*e(d,body)*1.6; th=sweep(d,f0,42,28)*e(d,body*.8)*1.3
    tl=bp(noise(d),200,1800)*e(d,tail)*.28
    x=c+b+th+tl
    for o,a in((.055,.22),(.11,.13),(.19,.08)): x=x+mix(d,(o,lp(x,1400)*a))
    save(n,x,g)
shot('shot_pistol',.45,70,38,190,11,3200); shot('shot_pistol2',.5,60,32,160,10,2600); shot('shot_deagle',.7,45,20,130,7,2600)
shot('shot_smg',.35,80,45,210,14,3600); shot('shot_smg2',.4,70,38,170,12,2500)
shot('shot_rifle',.65,48,24,140,7.5,2800); shot('shot_rifle2',.55,60,30,175,9,3600); shot('shot_rifle3',.55,65,27,160,9,4200)
shot('shot_shotgun',.9,34,15,105,6,2200); shot('shot_sniper',1.4,28,11,95,3.6,2400); shot('shot_sniper2',1.0,40,17,125,5,3200)
save('knife',bp(noise(.2),900,6000)*np.sin(np.pi*t(.2)/.2)**2,.45)
save('hit',bp(noise(.09),600,3500)*e(.09,60)+np.sin(2*np.pi*900*t(.09))*e(.09,70)*.5,.6)
save('head',np.sin(2*np.pi*2350*t(.3))*e(.3,18)+np.sin(2*np.pi*3520*t(.3))*e(.3,24)*.6+hp(noise(.3),2500)*e(.3,90),.7)
save('kill',mix(.35,(0,np.sin(2*np.pi*660*t(.1))*e(.1,20)),(.07,np.sin(2*np.pi*990*t(.25))*e(.25,14))),.5)
ck=lambda f,d=.06:bp(noise(d),f*.6,f*2.2)*e(d,70)+np.sin(2*np.pi*f*t(d))*e(d,90)*.5
save('reload_out',mix(.3,(0,ck(1500)),(.09,ck(800,.12))),.6); save('reload_in',mix(.4,(0,ck(700,.1)),(.16,ck(1900)),(.24,ck(1200,.1))),.65)
save('draw',mix(.25,(0,bp(noise(.15),700,3000)*np.sin(np.pi*t(.15)/.15)*.5),(.13,ck(1700))),.45); save('empty',ck(2600,.06),.5); save('pin',mix(.25,(0,ck(3200)),(.1,ck(2400))),.5)
for i in range(4): save(f'step{i}',lp(noise(.13),500+130*i)*e(.13,38)+bp(noise(.13),1200,4000)*e(.13,55)*.25,.55)
save('land',lp(noise(.22),420)*e(.22,22),.7)
save('beep',np.sin(2*np.pi*1860*t(.12))*np.minimum(1,(0.12-t(.12))*60),.5)
save('plant',mix(.6,*[(i*.11,np.sin(2*np.pi*(1200+90*i)*t(.07))*e(.07,20)) for i in range(5)]),.5)
save('defuse',mix(.7,(0,ck(2100)),(.2,ck(1600)),(.38,np.sin(2*np.pi*880*t(.3))*e(.3,9))),.55)
def boom(d,k,f): return lp(noise(d),f)*e(d,k)*2+sweep(d,90,28,9)*e(d,k*.9)*1.6+hp(noise(d),1500)*e(d,k*5)
save('explode',boom(1.5,4.2,1500)); save('bomb',boom(3.0,1.6,1000))
save('flash',hp(noise(1.6),1200)*e(1.6,22)+np.sin(2*np.pi*3300*t(1.6))*e(1.6,2.2)*.4,.75)
save('smoke',bp(noise(1.5),900,5000)*np.minimum(1,t(1.5)*12)*e(1.5,2),.5)
cr=noise(2.2); cr=lp(cr,900)*.7+hp(noise(2.2),2000)*(rng.random(len(cr))>.995)*3; save('fire',cr*np.minimum(1,t(2.2)*8)*np.minimum(1,(2.2-t(2.2))*2),.5)
save('ui',ck(1900,.05),.35); save('buy',mix(.3,(0,ck(1100,.1)),(.08,np.sin(2*np.pi*1320*t(.2))*e(.2,18)*.6)),.45)
save('hurt',lp(noise(.16),900)*e(.16,28)+sweep(.16,220,110,20)*e(.16,22),.6); save('pick',mix(.2,(0,ck(900,.1)),(.07,ck(1500,.1))),.5)
save('bounce',ck(1300,.1),.5)
for i in range(2): save(f'ric{i}',bp(noise(.25),1200,6000)*e(.25,45)+sweep(.25,3200-900*i,1300,9)*e(.25,16)*.35,.45)
def chord(fs,d,k=3): return sum((np.sin(2*np.pi*f*t(d))+.35*np.sin(4*np.pi*f*t(d))+.2*np.sin(6*np.pi*f*t(d)))*e(d,k)*np.minimum(1,t(d)*60) for f in fs)
save('win',mix(2.2,(0,chord([293.7,440],.5)),(.22,chord([349.2,523.3],.5)),(.44,chord([440,587.3,880],1.7,2))),.55)
save('lose',mix(2.2,(0,chord([293.7,349.2],.6)),(.28,chord([261.6,311.1],.6)),(.56,chord([146.8,220,233.1],1.6,2))),.55)
save('round',mix(1,(0,chord([220,330],.4,7)),(.18,chord([330,440],.8,5))),.45)
# меню: 16 с, ре минор; амбиент ветра
d=16; T=t(d); y=np.zeros(len(T))
for i,ch in enumerate([[73.4,146.8,220,349.2],[58.3,116.5,233.1,293.7],[87.3,174.6,261.6,440],[65.4,130.8,196,329.6]]):
    n=int(4*R); tt=np.arange(n)/R; en=np.minimum(1,tt*1.2)*np.minimum(1,(4-tt)*1.2)
    y[i*n:(i+1)*n]+=sum(np.sin(2*np.pi*f*tt+.3*np.sin(tt*5+f))/(1+j*.5) for j,f in enumerate(ch))*en*.5
for b in range(32):
    i=int(b*.5*R); k=sweep(.3,110,45,25)*e(.3,14)*(1.1 if b%4==0 else .45); y[i:i+len(k)]+=k[:len(y)-i]
    h=hp(noise(.06),5000)*e(.06,70)*.3; j=i+int(.25*R); y[j:j+len(h)]+=h[:len(y)-j]
save('music',y,.55,.002)
w=noise(8); w=lp(w,300)*(1+.5*np.sin(2*np.pi*t(8)/4)); n=R//2; w[:n]=w[:n]*np.linspace(0,1,n)+w[-n:]*np.linspace(1,0,n); save('amb',w[:-n],.3,.0005)
