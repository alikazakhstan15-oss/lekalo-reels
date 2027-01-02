# склейка реплик: старт каждой линии + пауза 0.4 с после «Take-Two»; пишет vo.wav и timing.js
import json,wave,numpy as np,os
D=os.path.dirname(os.path.abspath(__file__));A=json.load(open(D+'/audio/align.json'));SR=44100
def rd(i):
    w=wave.open(f'{D}/audio/l{i}.wav');return np.frombuffer(w.readframes(w.getnframes()),np.int16).astype(float)/32768
START=[.10,3.45,9.55,14.05,18.0,24.15,28.45];PAUSE=.42;END=32.0
out=np.zeros(int(END*SR));W=[]
for i,s in enumerate(START):
    a=rd(i);ws=[x['start'] for x in A[str(i)]['segments']]
    if i==4:
        lo,hi=int(1.02*SR),int(1.3*SR);e=np.convolve(np.abs(a),np.ones(600)/600,'same');c=lo+int(e[lo:hi].argmin());print('cut',c/SR,'level',e[c])
        a[c-200:c]*=np.linspace(1,0,200);a[c:c+200]*=np.linspace(0,1,200)
        a=np.concatenate([a[:c],np.zeros(int(PAUSE*SR)),a[c:]]);ws=[w+(PAUSE if k>=5 else 0) for k,w in enumerate(ws)]
    n=int(s*SR);out[n:n+len(a)]+=a[:len(out)-n];W.append([round(s+w,3) for w in ws]);print(i,s,round(s+len(a)/SR,2))
w=wave.open(D+'/audio/vo.wav','w');w.setparams((1,2,SR,0,'NONE',''));w.writeframes((np.clip(out,-1,1)*32767).astype(np.int16).tobytes());w.close()
open(D+'/timing.js','w').write('export const W='+json.dumps(W)+';export const END='+str(END)+';\n')
