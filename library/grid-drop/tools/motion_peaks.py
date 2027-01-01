import sys,glob,cv2,numpy as np,json
cv2.setNumThreads(1)
n=sys.argv[1]; c=cv2.VideoCapture(glob.glob(f'/root/.claude/uploads/*/*-{n}.mp4')[0]); p=None; d=[];w=[]
while 1:
    ok,i=c.read()
    if not ok: break
    s=cv2.resize(i,(144,256),interpolation=cv2.INTER_AREA).astype(np.int16)
    w.append(float((s.min(2)>240).mean()))
    if p is not None: d.append(float(np.abs(s-p).mean()))
    p=s
d=np.array(d);w=np.array(w)
pk=[(round((k+1)/30,2),round(float(d[k]),1)) for k in range(len(d)) if d[k]>12 and d[k]==d[max(0,k-6):k+7].max()]
fl=[round(k/30,2) for k in range(1,len(w)-1) if w[k]>.5 and w[k]==w[max(0,k-8):k+9].max() and w[k]>w[k-1]]
json.dump(dict(id=n,frames=len(w),motion_peaks=pk,white_flash=fl),open(f'a/{n}.v.json','w')); print(n,len(w),'peaks',pk,'flash',fl)
