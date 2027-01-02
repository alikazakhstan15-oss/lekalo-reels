# разбор ответов озвучки, чуть быстрее темп, плотная склейка без дыр → vo.wav, timing.js
import json,base64,subprocess,os,re,numpy as np
D=os.path.dirname(os.path.abspath(__file__));SR=44100;TEMPO=1.12;GAP=[.14,.1,.5,.45,.5,.35,0];out=np.zeros(0);W=[]
t=.06
for i in range(7):
    ch=[json.loads(x[6:]) for x in open(f'{D}/audio/r{i}.txt').read().split('\n') if x.startswith('data: ')]
    raw=b''.join(base64.b64decode(c['audio_base64']) for c in ch if c.get('audio_base64'));S=[c['alignment'] for c in ch if c.get('alignment')][-1]['segments']
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','-','-af',f'atempo={TEMPO}','-ac','1','-ar',str(SR),'-f','f32le','-'],input=raw,capture_output=True).stdout,np.float32)
    e=np.convolve(np.abs(a),np.ones(441)/441,'same');k=np.where(e>.012)[0];lo,hi=max(0,k[0]-800),min(len(a),k[-1]+2500);a=a[lo:hi].copy();a[-800:]*=np.linspace(1,0,800);a/=np.sqrt((a[np.abs(a)>.02]**2).mean())/.16
    n=int(t*SR);out=np.pad(out,(0,max(0,n+len(a)-len(out))));out[n:n+len(a)]+=a
    W.append([[s['text'],round(t+max(0,s['start']/TEMPO-lo/SR),3),round(t+s['end']/TEMPO-lo/SR,3)] for s in S if not re.search(r'[\[\]]',s['text'])]);print(i,round(t,2),round(t+len(a)/SR,2),[(w[0],w[1]) for w in W[-1]]);t+=len(a)/SR+GAP[i]
END=round(t+1.2,2);out=np.pad(out,(0,int(END*SR)-len(out)));import wave
w=wave.open(D+'/audio/vo.wav','w');w.setparams((1,2,SR,0,'NONE',''));w.writeframes((np.clip(out,-1,1)*32000).astype(np.int16).tobytes());w.close()
open(D+'/timing.js','w').write('export const W='+json.dumps(W,ensure_ascii=False)+';export const END='+str(END)+';\n');print(END)
