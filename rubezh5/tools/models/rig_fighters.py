import numpy as np, json, struct, sys, io
from PIL import Image
H='/home/user/lekalo-reels/rubezh5/assets/hum/'; L=np.linalg.norm
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def G(v): return np.stack([v[:,0],v[:,2],-v[:,1]],1)
raw=open('oldhum/ranger.glb','rb').read(); n=struct.unpack('<I',raw[12:16])[0]; J0=json.loads(raw[20:20+n]); BIN=raw[28+n:]
def M(q):
    t=q.get('translation',[0,0,0]);x,y,z,w=q.get('rotation',[0,0,0,1]);s=q.get('scale',[1,1,1]); R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); m=np.eye(4); m[:3,:3]=R*s; m[:3,3]=t; return m
W={}
def go(i,p): W[i]=p@M(J0['nodes'][i]); [go(c,W[i]) for c in J0['nodes'][i].get('children',[])]
for r in J0['scenes'][0]['nodes']: go(r,np.eye(4))
JN=[J0['nodes'][i]['name'].split(':')[1] for i in J0['skins'][0]['joints']]; JI={k:i for i,k in enumerate(JN)}; JP={J0['nodes'][i]['name'].split(':')[1]:W[i][:3,3] for i in J0['skins'][0]['joints']}
def arc(a,b):
    a=a/L(a); b=b/L(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
def rz(d): a=np.radians(d); return np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
def proc(A,B):
    ca,cb=A.mean(0),B.mean(0); U,s,Vt=np.linalg.svd((A-ca).T@(B-cb)); D=np.diag([1,1,np.sign(np.linalg.det(U@Vt))]); R=(U@D@Vt).T; return R,cb-R@ca
def load(p):
    d=np.load(p,allow_pickle=True); return dict(V=G(d['V']),N=G(d['N']),UV=d['UV'],T=d['T'],OB=d['OB'],names=[str(x).split('|') for x in d['names']],b={str(k):(G(np.array([h]))[0],G(np.array([t]))[0]) for k,h,t in zip(d['bn'],d['bh'],d['bt'])})
def rig(k,out,tex):
    d=load('bl/%s.npz'%k); T0=load('bl/t.npz'); V,N,OB=d['V'].copy(),d['N'].copy(),d['OB']; nm=[a for a,b in d['names']]; seg=[b for a,b in d['names']]
    # перчатки спецназа приводим к положению перчаток из первой модели
    if k!='t':
        li=[i for i,q in enumerate(nm) if 'Glove .L' in q][0]; ri=[i for i,q in enumerate(nm) if 'Glove .R' in q][0]; ti=[i for i,(q,_) in enumerate(T0['names']) if 'Glove .L' in q][0]
        R,t=proc(V[OB==li],T0['V'][T0['OB']==ti]); m=OB==li; V[m]=V[m]@R.T+t+d['b']['hand.L'][0]-T0['b']['hand.L'][0]; N[m]=N[m]@R.T; print('ошибка перчатки',L(V[m]-T0['V'][T0['OB']==ti]-d['b']['hand.L'][0]+T0['b']['hand.L'][0],axis=1).max().round(4))
        # правая — зеркало левой: исходная сложена в жест
        ix=np.nonzero(m)[0]; T=d['T']; tl=T[OB[T[:,0]]==li]; keep=OB!=ri; mp=np.cumsum(keep)-1; T=mp[T[OB[T[:,0]]!=ri]]; n0=keep.sum(); V=np.concatenate([V[keep],V[ix]*[-1,1,1]]); N=np.concatenate([N[keep],N[ix]*[-1,1,1]]); d['UV']=np.concatenate([d['UV'][keep],d['UV'][ix]]); OB=np.concatenate([OB[keep],np.full(len(ix),ri)]); d['T']=np.concatenate([T,(tl-ix[0]+n0)[:,::-1]])
    AO=occl(V,N,d['T'])
    nv=len(V); WW=np.zeros((nv,len(JN))); X=np.zeros((nv,3)); XN=np.zeros((nv,3)); b=d['b']
    # преобразования сегментов: поза покоя модели -> поза покоя игрового скелета
    TR={}
    def mk(j,R,o,t,sc=1.0): TR[j]=(R*sc,o,t)
    E=np.eye(3)
    hip=(b['thigh.L'][0]+b['thigh.R'][0])/2; gh=(JP['LeftUpLeg']+JP['RightUpLeg'])/2; sh=(b['upper_arm.L'][0]+b['upper_arm.R'][0])/2; gs=(JP['LeftArm']+JP['RightArm'])/2
    sy=(gs[1]-gh[1])/(sh[1]-hip[1]); Sy=np.diag([1,sy,1]); zoff=(gh[2]-hip[2]+gs[2]-sh[2])/2; to=np.array([0,gh[1],hip[2]+zoff])
    for j in ('Hips','Spine','Spine1','Spine2','LeftShoulder','RightShoulder'): mk(j,Sy,np.array([0,hip[1],hip[2]]),to)
    hb=b['head'][0]; nb=np.array([0,sh[1],hb[2]]); nt=np.array([0,gs[1],hb[2]+zoff]); mk('Neck',E,nb,nt); mk('Head',E,nb,nt)
    for s,Sd,sg in (('L','Left',1),('R','Right',-1)):
        P=rz(90*sg)
        for a,g1,g2 in (('upper_arm','Arm','ForeArm'),('forearm','ForeArm','Hand')):
            h,t=b[a+'.'+s]; R=arc(P@(t-h),JP[Sd+g2]-JP[Sd+g1])@P; k_=L(JP[Sd+g2]-JP[Sd+g1])/L(t-h); u=(t-h)/L(t-h); mk(Sd+g1,R@(E+(k_-1)*np.outer(u,u)),h,JP[Sd+g1])
        mk(Sd+'Hand',TR[Sd+'ForeArm'][0],b['forearm.'+s][0],JP[Sd+'ForeArm'])
        for a,g1,g2 in (('thigh','UpLeg','Leg'),('shin','Leg','Foot')):
            h,t=b[a+'.'+s]; R=arc(t-h,JP[Sd+g2]-JP[Sd+g1]); k_=L(JP[Sd+g2]-JP[Sd+g1])/L(t-h); u=(t-h)/L(t-h); mk(Sd+g1,R@(E+(k_-1)*np.outer(u,u)),h,JP[Sd+g1])
        h,t=b['foot.'+s]; fd=t-h; a=np.degrees(np.arctan2(fd[0],fd[2])); ca,sa=np.cos(np.radians(-a*.7)),np.sin(np.radians(-a*.7)); Ry=np.array([[ca,0,sa],[0,1,0],[-sa,0,ca]]); mk(Sd+'Foot',Ry,h,JP[Sd+'Foot']); mk(Sd+'ToeBase',Ry,h,JP[Sd+'Foot'])
    y=V[:,1]; sp=lambda c,r:ss(c-r,c+r,y); q=lambda f:hip[1]+(sh[1]-hip[1])*f
    HARD=('Harness','Carrier','Radio','Waist','Utility','Guards','Elbow')
    for i,o in enumerate(nm):
        m=OB==i; g=seg[i]; v=V[m]; w=np.zeros((m.sum(),len(JN))); hard=any(x in o for x in HARD); Y=v[:,1]
        if g in('spine','pelvis'):
            c=[q(.17),q(.40),q(.62)]; r=.07; a0=ss(c[0]-r,c[0]+r,Y); a1=ss(c[1]-r,c[1]+r,Y); a2=ss(c[2]-r,c[2]+r,Y)
            if g=='pelvis' and hard: a0=ss(c[0]-.02,c[0]+.12,Y)*.6; a1=a2=np.zeros_like(Y)
            w[:,JI['Hips']]=1-a0; w[:,JI['Spine']]=a0*(1-a1); w[:,JI['Spine1']]=a0*a1*(1-a2); w[:,JI['Spine2']]=a0*a1*a2
            nk=ss(b['head'][0][1]-.05,b['head'][0][1]+.03,Y)*(np.abs(v[:,0])<.10)*(0 if hard else 1); w*=(1-nk)[:,None]; w[:,JI['Neck']]+=nk
        for s,Sd,sg in (('L','Left',1),('R','Right',-1)):
            jo=lambda a:b[a+'.'+s][0]; dr=lambda a:(b[a+'.'+s][1]-b[a+'.'+s][0])/L(b[a+'.'+s][1]-b[a+'.'+s][0])
            side=v[:,0]*sg
            if g=='spine' and not hard:
                ax=arc(np.array([0,-1.,0]),np.array([sg*.8,-.6,0]))@np.array([0,-1.,0]); a=ss(-.055,.055,(v-jo('upper_arm'))@ax)*(Y>jo('upper_arm')[1]-.17); f=a*.85; w*=(1-f)[:,None]; w[:,JI[Sd+'Arm']]+=f; c2=ss(.06,.15,side)*ss(q(.8),q(.97),Y)*(1-f)*.5; w[:]*=(1-c2)[:,None]; w[:,JI[Sd+'Shoulder']]+=c2
            if g=='upper_arm.'+s:
                ax=np.array([sg*.8,-.6,0]); a=ss(-.055,.055,(v-jo('upper_arm'))@ax); a=np.maximum(a,ss(.10,.14,(v-jo('upper_arm'))@dr('upper_arm'))); el=ss(-.045,.045,(v-jo('forearm'))@((dr('upper_arm')+dr('forearm'))/2)) if not 'Elbow' in o else .5*np.ones(len(v)); f=a*.85+.15*ss(.02,.12,(v-jo('upper_arm'))@dr('upper_arm'))
                w[:,JI[Sd+'Shoulder']]+=(1-f)*(1-el)*.5; w[:,JI['Spine2']]+=(1-f)*(1-el)*.5; w[:,JI[Sd+'Arm']]+=f*(1-el); w[:,JI[Sd+'ForeArm']]+=1-w.sum(1)
            if g=='forearm.'+s: el=ss(-.045,.045,(v-jo('forearm'))@((dr('upper_arm')+dr('forearm'))/2)); wr=ss(-.02,.03,(v-jo('hand'))@dr('forearm')); w[:,JI[Sd+'Arm']]+=(1-el); w[:,JI[Sd+'ForeArm']]+=el*(1-wr); w[:,JI[Sd+'Hand']]+=el*wr
            if g=='pelvis' and not hard or (g=='pelvis' and 'Waist' in o):
                # брюки в паху тянутся за бёдрами, ремень остаётся на тазу
                a=ss(.02,-.09,Y-jo('thigh')[1])*ss(-.02,.05,side); w*=(1-a)[:,None]; w[:,JI[Sd+'UpLeg']]+=a
            if g=='thigh.'+s:
                a=ss(.02,-.09,Y-jo('thigh')[1])*ss(-.02,.05,side); a=np.maximum(a,ss(-.09,-.14,Y-jo('thigh')[1])); kn=ss(-.055,.055,(v-jo('shin'))@((dr('thigh')+dr('shin'))/2))*(0 if hard else 1)
                if hard: a=np.ones(len(v))
                w[:,JI['Hips']]+=(1-a); w[:,JI[Sd+'UpLeg']]+=a*(1-kn); w[:,JI[Sd+'Leg']]+=a*kn
            if g=='shin.'+s:
                kn=ss(-.055,.055,(v-jo('shin'))@((dr('thigh')+dr('shin'))/2)) if not hard else np.full(len(v),.6); an=ss(-.03,.05,(v-jo('foot'))@dr('shin'))*(0 if hard else 1); w[:,JI[Sd+'UpLeg']]+=(1-kn); w[:,JI[Sd+'Leg']]+=kn*(1-an); w[:,JI[Sd+'Foot']]+=kn*an
            if g=='foot.'+s: up=ss(.02,.09,Y-jo('foot')[1]); te=ss(.075,.12,v[:,2]-jo('foot')[2])*(1-up); w[:,JI[Sd+'Leg']]+=up; w[:,JI[Sd+'Foot']]+=(1-up)*(1-te); w[:,JI[Sd+'ToeBase']]+=(1-up)*te
        if g=='head': a=ss(b['head'][0][1]-.03,b['head'][0][1]+.05,Y); w[:,JI['Head']]=a; w[:,JI['Neck']]=1-a
        if g.startswith('hand'):
            s=g[-1]; Sd={'L':'Left','R':'Right'}[s]; u=uniq(v); w,x,xn=hand(v,N[m],u,Sd,s,b); WW[m]=w; X[m]=x; XN[m]=xn; continue
        w/=w.sum(1,keepdims=True)+1e-9; WW[m]=w; x=np.zeros_like(v); xn=np.zeros_like(v)
        for j in np.nonzero(w.max(0)>0)[0]:
            R,o_,t_=TR[JN[j]]; x+=w[:,j:j+1]*((v-o_)@R.T+t_); xn+=w[:,j:j+1]*(N[m]@np.linalg.inv(R))
        X[m]=x; XN[m]=xn
    XN/=L(XN,axis=1,keepdims=True)+1e-9; fl=min(X[:,1].min(),0); X[:,1]-=X[:,1].min()*ss(.3,0,X[:,1])
    write(out,X,XN,d['UV'],d['T'],WW,AO); return X
def uniq(v):
    K=np.round(v,6); _,ix,inv=np.unique(K,axis=0,return_index=True,return_inverse=True); return comp(v,inv.ravel())
CUR={}
def comp(v,inv):
    # части перчатки: порядок вершин в файле одинаков, делим по связности через треугольники, сохранённые в CUR
    t=CUR[len(v)]; n=inv.max()+1; p=np.arange(n); e=np.concatenate([inv[t[:,[0,1]]],inv[t[:,[1,2]]]])
    while 1:
        a=np.minimum(p[e[:,0]],p[e[:,1]]); q=p.copy(); np.minimum.at(q,e[:,0],a); np.minimum.at(q,e[:,1],a); q=q[q]
        if (q==p).all(): break
        p=q
    lab=p[inv]; cs=sorted([(np.nonzero(lab==c)[0]) for c in np.unique(lab)],key=lambda i:i[0]); return {'palm':cs[0],'all':cs}
def hand(v,nr,u,Sd,s,b):
    cs=u['all']; sg=1 if s=='L' else -1; h=b['hand.'+s][0]; w=np.zeros((len(v),len(JN))); X=np.zeros_like(v); XN=np.zeros_like(v); FN=['Index','Middle','Ring','Pinky']
    long=[c for c in cs[1:] if np.ptp(v[c][:,1])>.074]; fing=[c for c in long if np.ptp(v[c][:,1])<.1045 and v[c][:,1].min()<h[1]-.14]; fing=sorted(fing,key=lambda c:-v[c][:,2].mean())[:4]; th=[c for c in long if not any(c is f for f in fing) and v[c][:,1].max()>h[1]-.05 and v[c][:,2].max()>h[2]+.06]
    assert len(fing)==4 and len(th)>=1,(len(fing),len(th),[np.ptp(v[c],axis=0).round(3) for c in cs])
    ends=[]
    for c in fing: a=v[c]; o=np.argsort(-a[:,1]); ends.append((a[o[:12]].mean(0),a[o[-12:]].mean(0)))
    A=np.array([h]+[e[0] for e in ends]+[e[1] for e in ends]); B=np.array([JP[Sd+'Hand']]+[JP[Sd+'Hand'+f+'1'] for f in FN]+[JP[Sd+'Hand'+f+'4'] for f in FN]); R,t=proc(A,B)
    x=v@R.T+t; Xn=nr@R.T; jh=JI[Sd+'Hand']; w[:,jh]=1; X[:]=x; XN[:]=Xn; print(Sd,'кисть',L(A@R.T+t-B,axis=1).round(3))
    axl=lambda P:(P-JP[Sd+'Hand'])[:,0]*sg
    tc=th[0]; tp=x[tc]; tt=[c for c in cs[1:] if not any(c is z for z in fing+[tc]) and np.abs(v[c].mean(0)-v[tc][np.argsort(v[tc][:,1])[:10]].mean(0)).max()<.03]
    for c in cs[1:]:
        ist=c is tc or any(c is z for z in tt)
        if ist:
            o=np.argsort(axl(tp)); p0,p1=tp[o[:8]].mean(0),tp[o[-8:]].mean(0); J=[JP[Sd+'HandThumb%d'%i] for i in(1,2,3,4)]; g0=J[0]-(J[1]-J[0])*.35; Rt=arc(p1-p0,J[3]-g0); y=(x[c]-p0)@Rt.T+g0; yn=Xn[c]@Rt.T; al=(J[3]-J[0])/L(J[3]-J[0]); r=(y-J[0])@al; d1,d2=(J[1]-J[0])@al,(J[2]-J[0])@al; a=ss(d1-.008,d1+.008,r); e=ss(d2-.007,d2+.007,r); z=ss(-.02,.005,r); w[c]=0; w[c,jh]=1-z; w[c,JI[Sd+'HandThumb1']]=z*(1-a); w[c,JI[Sd+'HandThumb2']]=z*a*(1-e); w[c,JI[Sd+'HandThumb3']]=z*a*e; X[c]=y; XN[c]=yn; continue
        cc=x[c].mean(0); k=int(np.argmin([min(abs(cc[2]-(x[f][:,2].mean())),9) for f in fing])); J=[JP[Sd+'Hand'+FN[k]+str(i)] for i in(1,2,3,4)]; f=x[fing[k]]; o=np.argsort(axl(f)); f0,f1=f[o[:12]].mean(0),f[o[-12:]].mean(0); y=x[c].copy(); q=np.clip((axl(y)-axl(f0[None]))/(axl(f1[None])-axl(f0[None])),0,1)[:,None]; sh=np.array([0,0,1.]); y+=((J[0]-f0)*sh)*(1-q)+((J[3]-f1)*sh)*q; X[c]=y; r=axl(y); j=[axl(a[None])[0] for a in J]; a0=ss(j[0]-.012,j[0]+.010,r); a1=ss(j[1]-.007,j[1]+.007,r); a2=ss(j[2]-.006,j[2]+.006,r); w[c]=0; w[c,jh]=1-a0
        for i,q_ in enumerate((a0*(1-a1),a0*a1*(1-a2),a0*a1*a2)): w[c,JI[Sd+'Hand'+FN[k]+str(i+1)]]=q_
    return w,X,XN
def occl(V,N,T):
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    S=rs.EmbreeScene(); TriangleMesh(S,V[T].astype(np.float32)); K=96; k=(np.arange(K)+.5)/K; a=np.arange(K)*2.399963; r=np.sqrt(k); h=np.where(np.abs(N[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]); t=np.cross(N,h); t/=L(t,axis=1,keepdims=True)+1e-9; b=np.cross(N,t); o=(V+N*.0025).astype(np.float32); c=np.zeros(len(V))
    for x,y,z in zip(r*np.cos(a),r*np.sin(a),np.sqrt(1-k)): q=S.run(o,(t*x+b*y+N*z).astype(np.float32),output=1); c+=np.where(q['primID']<0,1,np.clip(q['tfar']/.22,0,1))
    return np.clip(.38+.70*(c/K)**.9,.38,1)
def write(out,X,XN,UV,T,WW,AO):
    # склейка одинаковых вершин
    idx=np.argsort(-WW,axis=1)[:,:4]; wt=np.take_along_axis(WW,idx,1); wt/=wt.sum(1,keepdims=True); key=np.concatenate([X.round(5),XN.round(2),UV.round(5),AO[:,None].round(2)],1); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); T=inv[T]; X,XN,UV,idx,wt,AO=X[ix],XN[ix],UV[ix],idx[ix],wt[ix],AO[ix]; T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
    a=X[T]; fn=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); print('перевёрнуто',((fn*XN[T].mean(1)).sum(1)<0).mean().round(3))
    j={'asset':{'version':'2.0'},'scene':0,'scenes':J0['scenes'],'nodes':[dict(q) for q in J0['nodes']],'skins':[dict(J0['skins'][0])],'materials':[{'name':out}],'accessors':[],'bufferViews':[]}; b=bytearray(); first=True
    for q in j['nodes']:
        if 'mesh' in q:
            if first: q['mesh']=0; q['name']=out; first=False
            else: q.pop('mesh'); q.pop('skin',None); q['name']='empty'
    def ac(a,ct,ty,tg=None,mm=False):
        while len(b)%4: b.append(0)
        v={'buffer':0,'byteOffset':len(b),'byteLength':a.nbytes}; 
        if tg: v['target']=tg
        j['bufferViews'].append(v); b.extend(a.tobytes()); d={'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(a),'type':ty}
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors'])-1
    s=J0['skins'][0]['inverseBindMatrices']; q=J0['accessors'][s]; bv=J0['bufferViews'][q['bufferView']]; o=bv.get('byteOffset',0)+q.get('byteOffset',0); j['skins'][0]['inverseBindMatrices']=ac(np.frombuffer(BIN[o:o+64*q['count']],'<f4').reshape(-1,16),5126,'MAT4')
    j['meshes']=[{'name':out,'primitives':[{'material':0,'indices':ac(T.astype(np.uint32).reshape(-1,1),5125,'SCALAR',34963),'attributes':{'POSITION':ac(X.astype('<f4'),5126,'VEC3',34962,True),'NORMAL':ac(XN.astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':ac(np.c_[UV[:,0],1-UV[:,1]].astype('<f4'),5126,'VEC2',34962),'COLOR_0':ac(np.c_[AO,AO,AO,np.ones(len(AO))].astype('<f4'),5126,'VEC4',34962),'JOINTS_0':ac(idx.astype(np.uint8),5121,'VEC4',34962),'WEIGHTS_0':ac(wt.astype('<f4'),5126,'VEC4',34962)}}]}]
    while len(b)%4: b.append(0)
    j['buffers']=[{'byteLength':len(b)}]; js=json.dumps(j).encode(); js+=b' '*(-len(js)%4); open(H+out+'.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+bytes(b)); print(out,len(X),'вершин',len(T),'треугольников',X.min(0).round(3),X.max(0).round(3))
def tex(k,out):
    I=lambda n:np.asarray(Image.open('bl/%s_%s.png'%(k,n)).convert('RGB').resize((4096,4096),Image.BICUBIC)).astype(np.float32)/255
    c,r,m,ao=I('color'),I('rough')[...,0],I('metal')[...,0],np.ones((4096,4096),np.float32); mx,mn=c.max(2),c.min(2); sk=ss(.30,.45,(mx-mn)/(mx+1e-6))*ss(.45,.6,mx)*(c[...,0]>c[...,1]*1.18); g=c@np.array([.35,.5,.15],np.float32); c=c*(1-sk[...,None])+(g[...,None]+(c-g[...,None])*.62)*np.array([.86,.80,.80],np.float32)*sk[...,None]; c=c*(.55+.45*ao[...,None]); sv=lambda a,n,s,q:Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((s,s),Image.LANCZOS).save(H+out+n,quality=q); sv(c,'_c.webp',2048,94); sv(np.stack([ao,r,m],-1),'_orm.webp',2048,92); Image.open('bl/%s_normal.png'%k).convert('RGB').resize((2048,2048),Image.LANCZOS).save(H+out+'_n.webp',quality=95)
for k,o in (('t','fighter_t'),('ct','fighter_ct')):
    for kk in ('t',k):
        d=np.load('bl/%s.npz'%kk,allow_pickle=True)
        for i,q in enumerate(d['names']):
            if 'Glove' in str(q): f=np.nonzero(d['OB']==i)[0]; t=d['T']; t=t[(t[:,0]>=f[0])&(t[:,0]<=f[-1])]-f[0]; CUR[len(f)]=t
    if 'notex' not in sys.argv: tex(k,o)
    rig(k,o,None)
