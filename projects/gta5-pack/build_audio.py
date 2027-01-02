# python3 -I build_audio.py ПАПКА_ПАКА ev.json : голос + трек и звуки из пака; пик звука ставится на кадр удара
import sys,json,subprocess,wave,os,numpy as np
K=sys.argv[1];V=json.load(open(sys.argv[2]));H=V['HIT'];w=V['W'];END=V['END'];SR=44100;N=int(END*SR);D=os.path.dirname(os.path.abspath(__file__));at=lambda l,i:w[l][i]
def L(f,ch=2):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac',str(ch),'-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,ch).astype(float)
X=np.zeros((N,2));C={};log=[]
def fx(i,t,g=1,dur=None,pre=.25,ss=None):
    if i not in C:
        f=[x for x in os.listdir(K+'/sfx') if x.startswith(i)][0];a=L(K+'/sfx/'+f);C[i]=a/np.abs(a).max()
    a=C[i]
    if ss is not None:a=a[int(ss*SR):];o=0
    else:
        e=np.convolve(np.abs(a).max(1),np.ones(200)/200,'same');o=int(min(int(np.argmax(e[:SR*2]>.6*e[:SR*2].max())),pre*SR));p=int(np.argmax(e[:SR*2]>.6*e[:SR*2].max()));a=a[p-o:]
    if dur:a=a[:int(dur*SR)].copy();k=min(len(a),int(.12*SR));a[-k:]*=np.linspace(1,0,k)[:,None]
    s=int(t*SR)-o
    if s<0:a=a[-s:];s=0
    n=min(len(a),N-s);X[s:s+n]+=a[:n]*g;log.append((round(t,2),i))
fx('015',.14,.7);fx('066',.3,.45,.6);fx('050',at(0,2),.35);fx('019',at(0,4)+.08,.6);fx('026',at(0,4)+.1,.3,.9,ss=.3)
fx('014',H['d1']+.05,.6);fx('066',H['boom']+.06,.65,.5);fx('038',H['boom']+.06,.42,.8);fx('051',H['boom']+.25,.4)
fx('016',H['c3']+.14,.75);fx('066',at(1,2)+.05,.4,.5);fx('019',at(1,3)+.1,.65);fx('052',at(1,7)+.03,.3)
fx('020',H['c4']+.05,.55);fx('051',at(1,12),.35);fx('013',at(1,14),.6);fx('011',at(1,16)+.1,.4,1.0)
fx('012',H['c5']+.03,.55,.6);fx('066',at(2,4)+.05,.6,.6)
for i in range(4):fx('050',at(2,4)+.1+i*.07,.35)
fx('022',at(2,7)+.05,.5,1.0);fx('018',H['c6']+.06,.7);fx('026',H['c6']+.15,.55,1.1,ss=3.6);fx('061',at(2,10)+.5,.4,.75)
fx('017',H['c7']+.05,.65);fx('066',at(3,3)+.04,.45,.5);fx('055',at(3,4)+.3,.6);fx('019',at(3,7)+.12,.55);fx('051',at(3,8)+.16,.4);fx('013',at(3,13)+.02,.4)
fx('020',H['c8']+.05,.6);fx('066',H['hit']+.07,1);fx('038',H['hit']+.07,.9,.75);fx('066',H['hit2']+.03,.8,.35);fx('071',H['frz']+.02,.9)
fx('017',H['c9']+.05,.6);fx('066',H['kill']+.05,.55,.5);fx('038',H['kill']+.05,.32,.7);fx('016',H['ca']+.05,.65)
for i in range(16):fx('065',H['wv']+.04+i*(H['full']-H['wv'])/16,.28)
fx('066',H['full']+.05,.9);fx('051',at(4,15)+.15,.4);fx('050',at(4,15)+.3,.4)
fx('016',H['cb']+.14,.7);fx('066',at(5,1)+.03,.4,.5);fx('014',H['nt'],.5);fx('043',H['nt']+.08,.5,.55,pre=.05)
fx('018',H['as']+.06,.6);fx('019',at(5,7)+.1,.6);fx('009',H['no']+.15,.75)
fx('012',H['cc']+.02,.55,.6);fx('066',at(6,1)+.05,.6,.6);fx('051',at(6,1)+.2,.35);fx('014',H['rk']+.05,.5);fx('066',at(6,4)+.03,.5,.5);fx('066',at(6,5)+.03,.6,.5);fx('008',H['ob']+.08,.9)
M=L(K+'/mus/050.mp3')[int(10.1*SR):];M=M[:N]/np.abs(M[:N]).max();t=np.arange(N)/SR
g=np.ones(N);a,b=H['frz'],H['c9'];g[(t>a)&(t<b)]=0;g[(t>H['hit']-.12)&(t<=a)]=.35;g*=np.clip((END-t)/.5,0,1);g=np.convolve(g,np.ones(600)/600,'same')
v=L(D+'/audio/vo.wav',1)[:,0];v=np.pad(v,(0,max(0,N-len(v))))[:N];v/=np.abs(v).max();env=np.convolve(np.abs(v),np.ones(2600)/2600,'same');on=np.clip(env/.06,0,1);on=np.convolve(on,np.ones(3000)/3000,'same')
mu=M*(g*(1-.55*on))[:,None]*.42;ef=X*(1-.45*on)[:,None]*.62;Y=np.tanh(mu+ef+v[:,None]*.95)
q=wave.open(D+'/audio/pre.wav','w');q.setparams((2,2,SR,0,'NONE',''));q.writeframes((np.clip(Y,-1,1)*32000).astype(np.int16).tobytes());q.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',D+'/audio/pre.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=9','-ar',str(SR),D+'/audio/mix.wav'],check=True);os.remove(D+'/audio/pre.wav')
db=lambda a:20*np.log10(np.sqrt((a**2).mean())+1e-9);m=env>.03;print('голос',round(db(v[m]*.95),1),'музыка',round(db(mu[m]),1),'эффекты',round(db(ef[m]),1),'пауза',round(db(Y[int((a+.15)*SR):int((b-.06)*SR)]),1),len(log),'звуков')
bad=[(round(s,1),round(db(v[int(s*SR):int((s+.25)*SR)])-db((mu+ef)[int(s*SR):int((s+.25)*SR)]),1)) for s in np.arange(0,END-.3,.25) if env[int((s+.12)*SR)]>.06];print('голос тише фона (<4 дБ):',[x for x in bad if x[1]<4])
