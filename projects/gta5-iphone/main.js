import * as T from './vendor/three.module.min.js';
import {RoundedBoxGeometry} from './vendor/RoundedBoxGeometry.js';
import {RoomEnvironment} from './vendor/RoomEnvironment.js';
import {makeCity,cv,glow} from './world.js';
import {W,END} from './timing.js';
const Q=new URLSearchParams(location.search),FPS=30,w=1080,h=1920;
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),mix=(a,b,k)=>a+(b-a)*k,io=x=>{x=cl(x);return x*x*x*(x*(x*6-15)+10)},oc=x=>1-(1-cl(x))**3,oq=x=>1-(1-cl(x))**5;
const sp=(t,f=2.6,d=4.2,a=.038,r=.13)=>t<=0?0:t<r?t/r:1+a/r*Math.sin(6.2832*f*(t-r))*Math.exp(-d*(t-r)); // пружина: параметры сняты с референсов
await Promise.all(['900 40px Unb','800 40px One'].map(f=>document.fonts.load(f,'АБAB5')));
const C=document.getElementById('gl');const r=new T.WebGLRenderer({canvas:C,antialias:true,preserveDrawingBuffer:true});r.setSize(w,h,false);r.toneMapping=T.ACESFilmicToneMapping;r.toneMappingExposure=1.02;
const city=makeCity(),RTs=[0,1].map(()=>new T.WebGLRenderTarget(560,1212,{type:T.HalfFloatType,samples:2}));
const ST=new T.Scene(),env=new T.PMREMGenerator(r).fromScene(new RoomEnvironment(),.04).texture;ST.environment=env;ST.environmentIntensity=.45;
const cam=new T.PerspectiveCamera(35,w/h,.1,900),cc=new T.PerspectiveCamera(58,w/h,.1,900);
const key=new T.PointLight(0xff6a3d,160,40);key.position.set(5,3,6);const rim=new T.PointLight(0x9b5cff,190,40);rim.position.set(-6,4,2);ST.add(key,rim,new T.AmbientLight(0xffffff,.3));
// фон студии
const bg=new T.Mesh(new T.PlaneGeometry(2,2),new T.ShaderMaterial({depthTest:false,depthWrite:false,uniforms:{a:{value:new T.Color()},b:{value:new T.Color()},t:{value:0},p:{value:0}},vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,1.,1.);}',fragmentShader:`varying vec2 u;uniform vec3 a,b;uniform float t,p;float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}
void main(){vec2 q=(u-vec2(.5,.52))*vec2(.5625,1.);float l=length(q);vec3 c=mix(a,b,smoothstep(.0,.62,l));float s=sin(atan(q.y,q.x)*14.+t*.25);c+=a*.16*smoothstep(.0,1.,s)*smoothstep(.55,.1,l);c+=a*p*exp(-pow((l-p*.9)*9.,2.));c+=(h(u*900.+t)-.5)*.012;gl_FragColor=vec4(c,1.);}`}));bg.frustumCulled=false;bg.renderOrder=-10;ST.add(bg);
// телефон
const rr=(W,H,R)=>{const s=new T.Shape(),x=-W/2,y=-H/2;s.moveTo(x+R,y);s.lineTo(x+W-R,y);s.absarc(x+W-R,y+R,R,-Math.PI/2,0);s.lineTo(x+W,y+H-R);s.absarc(x+W-R,y+H-R,R,0,Math.PI/2);s.lineTo(x+R,y+H);s.absarc(x+R,y+H-R,R,Math.PI/2,Math.PI);s.lineTo(x,y+R);s.absarc(x+R,y+R,R,Math.PI,1.5*Math.PI);return s};
const SW=1.764,SH=3.82,sg=new T.ShapeGeometry(rr(SW,SH,.25),10);{const p=sg.attributes.position,u=sg.attributes.uv;for(let i=0;i<p.count;i++)u.setXY(i,p.getX(i)/SW+.5,p.getY(i)/SH+.5)}
const bodyG=new T.ExtrudeGeometry(rr(1.9,3.96,.33),{depth:.14,bevelEnabled:true,bevelSize:.035,bevelThickness:.035,bevelSegments:4,curveSegments:10});bodyG.translate(0,0,-.07);
const titan=new T.MeshStandardMaterial({color:0x6d6a70,metalness:.95,roughness:.28}),blk=new T.MeshBasicMaterial({color:0x020204}),isl=new T.ShapeGeometry(rr(.5,.14,.07),8),frG=new T.ShapeGeometry(rr(1.9,3.96,.33),10);
function phone(tex){const g=new T.Group();g.add(new T.Mesh(bodyG,titan));const f=new T.Mesh(frG,blk);f.position.z=.107;g.add(f);
  const m=new T.MeshBasicMaterial({map:tex,color:0xffffff});const s=new T.Mesh(sg,m);s.position.z=.112;g.add(s);g.scr=m;const i=new T.Mesh(isl,blk);i.position.set(0,1.73,.116);g.add(i);
  const gls=new T.Mesh(sg,new T.MeshStandardMaterial({color:0x000000,metalness:0,roughness:.06,transparent:true,opacity:.14,blending:T.AdditiveBlending}));gls.position.z=.12;g.add(gls);
  const b=new T.Mesh(new T.BoxGeometry(.03,.4,.08),titan);b.position.set(.985,.6,0);g.add(b);
  const hl=new T.Sprite(new T.SpriteMaterial({map:glow,color:0xff6a4a,transparent:true,opacity:.5,depthWrite:false,blending:T.AdditiveBlending}));hl.scale.set(6.4,8.2,1);hl.position.z=-.6;g.add(hl);g.hl=hl;ST.add(g);return g}
const PA=phone(RTs[0].texture),PB=phone(RTs[1].texture),GR=[];
for(let j=0;j<5;j++)for(let i=0;i<5;i++){const x=(i-2)*2.5,y=(j-2)*4.7;if(j==2&&(i==1||i==2||i==3))continue;const p=phone(RTs[(i+j)%2].texture);p.position.set(x,y,-3.2);p.hl.material.opacity=0;GR.push(p)}
const friend=GR.filter((_,i)=>[13,15].includes(i)); // ещё двое с тем же портом
// связи
const links=[];function link(a,b,c){const m=new T.Vector3().addVectors(a,b).multiplyScalar(.5);m.z+=1.5;m.y+=.9;const cu=new T.QuadraticBezierCurve3(a,m,b),me=new T.Mesh(new T.TubeGeometry(cu,40,.035,8),new T.MeshBasicMaterial({color:new T.Color(...c)}));ST.add(me);const d=[0,1,2].map(()=>{const s=new T.Sprite(new T.SpriteMaterial({map:glow,color:0xffe7b0,transparent:true,depthWrite:false,blending:T.AdditiveBlending}));s.scale.setScalar(.6);ST.add(s);return s});links.push({me,cu,d})}
const AP=new T.Vector3(-1.25,0,0),BP=new T.Vector3(1.25,0,0),up=new T.Vector3(0,1.2,.3);link(AP.clone().add(up),BP.clone().add(up),[4,1.3,.5]);friend.forEach((f,i)=>link((i?BP:AP).clone().add(up),f.position.clone().add(new T.Vector3(0,0,.3)),[4,1.3,.5]));
// плита TAKE-TWO
const slab=new T.Group();{slab.add(new T.Mesh(new RoundedBoxGeometry(5.6,2.3,1.5,4,.12),new T.MeshStandardMaterial({color:0x16161c,metalness:.7,roughness:.35})));const t=cv(1400,560,(x,a,b)=>{x.clearRect(0,0,a,b);x.fillStyle='#fff';x.textAlign='center';x.font='900 200px Unb';x.fillText('TAKE-',a/2,250);x.fillText('TWO',a/2,455)});const p=new T.Mesh(new T.PlaneGeometry(5.2,2.08),new T.MeshBasicMaterial({map:t,transparent:true}));p.position.z=.765;slab.add(p);slab.scale.setScalar(1.45)}ST.add(slab);
const qm=new T.Mesh(new T.PlaneGeometry(1.5,2),new T.MeshBasicMaterial({transparent:true,toneMapped:false,map:cv(600,800,(x,a,b)=>{x.clearRect(0,0,a,b);const g=x.createLinearGradient(0,80,0,720);g.addColorStop(0,'#ffd76b');g.addColorStop(.5,'#ff7a3d');g.addColorStop(1,'#ff3d78');x.fillStyle=g;x.shadowColor='#ff5a3d';x.shadowBlur=50;x.font='900 640px Unb';x.textAlign='center';x.fillText('?',a/2,640)})}));qm.position.z=.13;PA.add(qm);
const dust=Array.from({length:46},(_,i)=>{const s=new T.Sprite(new T.SpriteMaterial({map:glow,color:0xffb08a,transparent:true,depthWrite:false}));ST.add(s);s.a=i*2.399;s.v=1+((i*53)%17)/9;return s});
// стена из 1 + 263 карточек проекта
const ct=(bad)=>cv(320,224,(x,a,b)=>{x.fillStyle=bad?'#3a0710':'#151a2c';x.beginPath();x.roundRect(4,4,a-8,b-8,26);x.fill();x.lineWidth=6;x.strokeStyle=bad?'#ff2b45':'#4b5f96';x.stroke();x.fillStyle=bad?'#ff2b45':'#ffb45e';x.beginPath();x.roundRect(28,32,62,48,9);x.fill();x.fillRect(28,24,30,16);x.fillStyle='#fff';x.font='900 32px Unb';x.fillText('muguet',108,69);x.fillStyle=bad?'#7a1a28':'#33405f';[250,210,140].forEach((l,i)=>x.fillRect(28,106+i*20,l,10));x.font='900 27px Unb';x.fillStyle=bad?'#ff5c70':'#7dffb0';x.fillText(bad?'СНЕСТИ':'ОНЛАЙН',28,200)});
const CG=new T.PlaneGeometry(1.5,1.05),cm=b=>new T.MeshBasicMaterial({map:ct(b),transparent:true,side:T.DoubleSide,toneMapped:false}),NX=11,NY=24,N=264,I0=new T.InstancedMesh(CG,cm(false),N),I1=new T.InstancedMesh(CG,cm(true),N);I0.frustumCulled=I1.frustumCulled=false;ST.add(I0,I1);
const CD=Array.from({length:N},(_,i)=>{const a=i%NX-5,b=Math.floor(i/NX)-12;return{x:a*1.66,y:b*1.2,d:Math.hypot(a*1.66,b*1.2),m:a==0&&b==0,q:((i*7919)%101)/101}}),srt=[...CD].filter(c=>!c.m).sort((a,b)=>a.d-b.d);srt.forEach((c,i)=>c.k=i/263);
// иконка
const ico=new T.Group();{const s=rr(3,3,.68),g=new T.ExtrudeGeometry(s,{depth:.34,bevelEnabled:true,bevelSize:.06,bevelThickness:.06,bevelSegments:5,curveSegments:14});g.translate(0,0,-.17);ico.add(new T.Mesh(g,new T.MeshStandardMaterial({color:0x3b1a52,metalness:.5,roughness:.3})));
 const t=cv(1024,1024,(x,a)=>{let g=x.createLinearGradient(0,0,0,a);g.addColorStop(0,'#2a1060');g.addColorStop(.45,'#d8265f');g.addColorStop(.75,'#ff9a3d');g.addColorStop(1,'#ffcf6b');x.fillStyle=g;x.fillRect(0,0,a,a);x.fillStyle='#ffe9a8';x.beginPath();x.arc(a/2,620,200,0,7);x.fill();x.fillStyle='#1c0b33';let k=3;for(let i=0;i<a;i+=74){k=(k*29+7)%97;const q=150+k*2.3;x.fillRect(i,a-q,68,q)}x.fillStyle='#fff';x.font='900 236px Unb';x.textAlign='center';x.fillText('GTA 5',a/2,390)});
 const u=new T.ShapeGeometry(rr(3,3,.68),14),p=u.attributes.position,v=u.attributes.uv;for(let i=0;i<p.count;i++)v.setXY(i,p.getX(i)/3+.5,p.getY(i)/3+.5);const m=new T.Mesh(u,new T.MeshBasicMaterial({map:t,toneMapped:false}));m.position.z=.24;ico.add(m);ico.face=m;
 const hl=new T.Sprite(new T.SpriteMaterial({map:glow,color:0xff5a4a,transparent:true,opacity:.55,depthWrite:false,blending:T.AdditiveBlending}));hl.scale.setScalar(8);hl.position.z=-1;ico.add(hl);ico.hl=hl}ST.add(ico);
// пыль в воздухе
const bk=Array.from({length:40},(_,i)=>{const s=new T.Sprite(new T.SpriteMaterial({map:glow,color:[0xff7a4a,0xb46bff,0xffc46b][i%3],transparent:true,opacity:.35,depthWrite:false,blending:T.AdditiveBlending}));s.b=[((i*71)%100)/100*11-5.5,((i*37)%100)/100*16-8,-1-((i*13)%10)/3];s.scale.setScalar(.08+((i*17)%10)/36);ST.add(s);return s});

// --- DOM ---
const $=i=>document.getElementById(i),show=(e,o)=>{e.style.opacity=o;e.style.visibility=o>.002?'visible':'hidden'};
const G=[ // субтитры: [линия, первое слово, последнее, текст, акцент]
[0,0,1,'GTA 5',1],[0,2,3,'с друзьями'],[0,4,5,'на айфоне'],[0,6,8,'и её уже'],[0,9,9,'сносят',2],
[1,0,2,'это не стрим',1],[1,3,4,'игра идёт'],[1,5,7,'прямо на телефоне'],[1,8,10,'по словам автора'],[1,11,13,'на 17-м айфоне'],[1,14,16,'50–60 кадров',1],
[2,0,3,'а потом он добавил'],[2,4,4,'мультиплеер',1],[2,5,6,'Лос-Сантос'],[2,7,8,'с друзьями'],[2,9,10,'в маршрутке!',1],
[3,0,2,'но это не'],[3,3,4,'GTA Online',2],[3,5,5,'катаешься'],[3,6,8,'только с теми'],[3,9,10,'у кого'],[3,11,13,'такой же порт',1],
[4,0,2,'и тут пришла'],[4,3,4,'Take-Two',2],[4,5,5,'потребовала'],[4,6,7,'снести проект',2],[4,8,9,'с Гитхаба'],[4,10,11,'и ещё'],[4,12,15,'263 копии',2],
[5,0,0,'официальной'],[5,1,2,'GTA 5',1],[5,3,5,'на айфон нет',2],[5,6,6,'увидел'],[5,7,9,'в App Store?'],[5,10,12,'это не она',2],
[6,0,1,'фанат смог',1],[6,2,3,'а Rockstar'],[6,4,5,'почему нет?',1]].map((g,i,a)=>({t:W[g[0]][g[1]],x:g[3],c:g[4]||0,h:['GTA 5','увидел','в App Store?','Take-Two','263 копии','мультиплеер','50–60 кадров','это не она','а Rockstar','почему нет?','GTA Online'].includes(g[3])}));
G.forEach((g,i)=>{g.e=i<G.length-1?G[i+1].t:END;if(i==23)g.e=W[4][4]+.3+.001});
const at=(l,i)=>W[l][i],HIT={stamp:at(0,9)+.02,slab:at(4,3),kill:at(4,6),wave:at(4,12)-.05,no:at(5,10)+.24,dark:at(6,2)+.05};
window.EV={HIT,W,END,cuts:[at(1,0),at(2,0),at(2,9)-.06,at(3,0),at(4,0),at(4,5),at(5,0),at(6,0)]};
const [c1,c2,c3,c4,c5,c6,c7,c8]=window.EV.cuts;
function cap(t){let g=null;for(const x of G)if(!x.h&&t>=x.t-.05&&t<x.e-.05)g=x;const e=$('cap');if(!g){show(e,0);return}const k=t-g.t+.05;e.textContent=g.x;e.className=['','ac','bad'][g.c];const s=g.c?mix(.55,1,sp(k,2.6,5,.03,.1)):mix(.9,1,oc(k/.12));const fit=Math.min(1,900/(e.scrollWidth||1));e.style.transform=`translate(-50%,-50%) scale(${s*fit}) rotate(${g.c==2?-2:0}deg)`;show(e,cl(.35+k/.1))}
const title=(id,t,a,b,f=.13)=>{const e=$(id),k=t-a,o=t>=a&&t<b;show(e,o?cl(k/.07)*cl((b-t)/.1):0);if(o){const s=sp(k,2.4,4.6,.035,f);e.style.transform=`translateX(-50%) translateY(${(1-oc(k/.25))*70}px) scale(${s})`}return o};
const stamp=(id,t,a,b,rot)=>{const e=$(id),k=t-a,o=k>=0&&t<b;show(e,o?1:0);if(o){const s=k<.1?mix(3.4,.92,(k/.1)**2):mix(.92,1,oc((k-.1)/.12));e.style.transform=`translate(-50%,-50%) rotate(${rot}deg) scale(${s})`}};
const shake=(t,a,A=1)=>{const k=t-a;return k<0||k>.5?[0,0]:[Math.sin(k*95)*A*Math.exp(-k*9),Math.cos(k*81)*A*Math.exp(-k*9)]};
const bl=document.getElementById('bloom'),bx=bl.getContext('2d');
const obj=new T.Object3D(),setC=(a,b)=>{bg.material.uniforms.a.value.set(a);bg.material.uniforms.b.value.set(b)};
const mfov=(f,k)=>2*Math.atan(Math.tan(f*Math.PI/360)*k)*180/Math.PI,SCD=SW/2/(Math.tan(17.5*Math.PI/180)*w/h);
function cityCam(t,aspect,k=1,o={}){cc.aspect=aspect;cc.fov=mfov(62,k);cc.position.set(1.9+Math.sin(t*.7)*.5+(o.x||0),3.5+(o.y||0),8.2+(o.z||0));cc.lookAt(1.6+(o.lx||0),2.9+(o.ly||0),-20);cc.updateProjectionMatrix()}
function meet(t){const k=io((t-(c2+1.15))/1.5);return{gap:mix(-40,-1.5,k)*-1*-1,bx:5.3}}
const gapAt=t=>t<c2+.9?-60:mix(-22,6,oc((t-c2-.95)/1.5));
window.seek=f=>{const t=f/FPS;let sh=[0,0],direct=null,bst=.55;
 const all=[PA,PB,...GR,slab,ico,I0,I1,...dust,...links.flatMap(l=>[l.me,...l.d])];all.forEach(o=>o.visible=false);bk.forEach((s,i)=>{s.visible=true;s.position.set(s.b[0]+Math.sin(t*.5+i)*.25,((s.b[1]+t*.35+8)%16)-8,s.b[2])});
 [PA,PB].forEach(p=>{p.scale.setScalar(1);p.rotation.set(0,0,0);p.scr.color.setScalar(1);p.hl.material.opacity=.5});bg.material.uniforms.t.value=t;bg.material.uniforms.p.value=0;setC('#7a2340','#0d0618');cam.up.set(0,1,0);cam.position.set(0,0,12);let look=[0,0,0];key.intensity=160;rim.intensity=190;
 PA.position.set(0,0,0);PB.position.set(0,0,0);{const q=t-at(6,4),s=sp(q,2,3.6,.035,.15);qm.visible=q>0;qm.scale.setScalar(Math.max(.001,s*(1+.04*Math.sin(q*6))))}const night=x=>{PA.scr.color.setScalar(x);PA.hl.material.opacity=.5*x};
 if(t<c2&&t<c1+.75||t>=c8){ // хук и финал: один телефон
  PA.visible=true;const e=t>=c8,q=e?t-c8:t;
  if(!e){const k=io((t-(c1-.12))/.85);PA.rotation.set(mix(.1+Math.sin(t)*.03,0,k),mix(-.5+oq((t+.25)/1.1)*.72-t*.045,0,k),mix(-.07+oq((t+.25)/1.1)*.04,0,k));PA.position.set(0,mix(-.55+Math.sin(t*1.6)*.06,0,k),0);const d0=mix(9.0,11.2,oq((t+.12)/.6))-t*.18;cam.position.z=mix(d0,SCD+.112,k);cam.position.y=0;sh=shake(t,HIT.stamp+.1,26)}
  else{PA.rotation.set(.06,-.35+oq((q+.1)/.9)*.55-q*.05,0);PA.position.y=-.5;PA.scale.setScalar(mix(.6,1,sp(q+.05,1.8,3.8,.035,.17)));cam.position.z=11.4-q*.32;const d=cl((t-HIT.dark)/.12),fl=d>0&&t<HIT.dark+.4?(Math.sin(t*90)>.2?.5:.0):0;const on=1-d+fl*d;night(Math.max(.015,on));key.intensity=mix(160,50,d);if(d>.5)setC('#31122f','#07040f')}
 }else if(t<c2+.02){direct={k:.8205}}
 else if(t<c3){ // два телефона
  const q=t-c2,z=io(q/.8),k=io((t-at(2,4)+.5)/.6);PA.visible=PB.visible=true;PA.position.set(mix(0,-1.2,k),-.25*z,0);PA.rotation.set(0,mix(0,.24,k),mix(0,.03,k));const b=sp(t-at(2,4)+.05,1.8,3.8,.035,.17);PB.position.set(1.2,(1-Math.min(1,b))*-3-.25,0);PB.rotation.set(0,-.24,-.03+(1-b)*.5);PB.scale.setScalar(Math.max(.001,b));PB.visible=b>0;cam.position.z=mix(SCD+.112,mix(11.4,14.4,k),z)-Math.max(0,q-1)*.2;sh=shake(t,at(2,4)+.1,10);setC('#6a2460','#0c0618')}
 else if(t<c4){direct={van:1}}
 else if(t<c6){ // сеть «своих»
  const q=t-c4,k=io((t-at(3,5)+.25)/1.1),sl=t-HIT.slab;PA.visible=PB.visible=true;PA.position.copy(AP);PB.position.copy(BP);PA.rotation.y=.16;PB.rotation.y=-.16;cam.position.z=mix(14.2,25,k);cam.position.y=mix(0,.4,k);look=[0,mix(0,.2,k),0];
  const off=sl>.1?1:0,fl=t>c5&&!off?(Math.sin(t*70)>-.3?1:.35):1;
  GR.forEach((p,i)=>{p.visible=k>.01;const fr=friend.indexOf(p),on=fr>=0?cl((t-at(3,8)-fr*.28)/.1)*(1-off)*fl:0;p.scr.color.setScalar(.035+on*.965);p.hl.material.opacity=on*.6;p.scale.setScalar(k>.01?Math.min(1,.7+k*.3)*(fr>=0&&on?mix(1,1.0,1)*(1+.25*Math.max(0,sp(t-at(3,8)-fr*.28)-1)):1):.001);p.rotation.y=(1-k)*.9;p.position.z=-3.2;});
  const on=(1-off)*fl;[PA,PB].forEach(p=>{p.scr.color.setScalar(Math.max(.02,on));p.hl.material.opacity=.5*on});
  links.forEach((l,i)=>{const a=i?at(3,8)+(i-1)*.28:c4+.15,g=cl((t-a)/.35);l.me.visible=g>0&&!off&&fl>.5;l.me.geometry.setDrawRange(0,Math.floor(g*40)*48);l.d.forEach((s,j)=>{s.visible=l.me.visible&&g>=1;s.position.copy(l.cu.getPoint(((t*.8+j/3)%1)))})});
  setC(off?'#2a0a12':'#5b2468',off?'#050205':'#0a0616');
  if(sl>-.12){slab.visible=true;const z=cl((sl+.12)/.22);slab.position.set(0,mix(11,0,z*z),4.2);slab.rotation.set(0,mix(-.3,0,z),sl>.1?-.045*Math.exp(-(sl-.1)*7)*Math.cos((sl-.1)*22)-.03:-.03);const u=Math.max(0,sl-.1);if(u>0){const kk=Math.exp(-u*6);[PA,PB,...GR].forEach((p,i)=>{p.rotation.z=Math.sin(i*2.3)*.16*oc(u/.15);p.position.y+=0;p.rotation.x=.12*Math.sin(u*26+i)*kk});dust.forEach(s=>{s.visible=u<1.1;const d=oc(u/1)*s.v*2.1;s.position.set(Math.cos(s.a)*(2.4+d),-1.2+Math.sin(s.a)*.8*d*.5,5);s.scale.setScalar(.5+d*.55);s.material.opacity=.2*(1-u/1.1)})}cam.position.z-=Math.max(0,sl)*.5;sh=shake(t,HIT.slab+.1,46);key.intensity=sl>.1?120:160}
 }else if(t<c7){ // стена копий
  I0.visible=I1.visible=true;const k=io((t-at(4,10)+.12)/.75),q=t-c6;cam.position.set(mix(Math.sin(q)*.15,0,k),0,mix(6.6-q*.35,26.5,k)-Math.max(0,t-at(4,12))*.9);cam.up.set(Math.sin(k*.09),1,0);setC(t>HIT.wave?'#4d0c1c':'#232a5a','#06050f');
  const wv=cl((t-HIT.wave)/1.15),fall=t-(c7-.62);CD.forEach((c,i)=>{const a=c.m?HIT.kill+.1:HIT.wave+c.k*1.15,u=t-a,fp=cl(u/.22),bad=fp>=.5,ins=c.m?1:cl((t-at(4,10)+.1-c.d*.012)/.25);obj.position.set(c.x,c.y,(c.m?.02:0)+Math.sin(fp*Math.PI)*.9);obj.rotation.set(0,bad?(1-fp)*Math.PI:fp*Math.PI,0);obj.scale.setScalar(Math.max(.001,oc(ins)*(u>0?1+.18*Math.exp(-u*9):1)));const fl=Math.max(0,fall-c.q*.22);if(fl>0){obj.position.y-=fl*fl*40;obj.position.x+=(c.q-.5)*fl*8;obj.position.z+=fl*6;obj.rotation.z=(c.q-.5)*fl*10;obj.rotation.x=fl*5*c.q}obj.updateMatrix();I0.setMatrixAt(i,bad?new T.Matrix4().makeScale(0,0,0):obj.matrix);I1.setMatrixAt(i,bad?obj.matrix:new T.Matrix4().makeScale(0,0,0))});I0.instanceMatrix.needsUpdate=I1.instanceMatrix.needsUpdate=true;sh=shake(t,HIT.kill+.1,22);bst=.35}
 else{ // иконка в магазине
  ico.visible=true;const q=t-c7,n=t-HIT.no-.1,s=sp(q+.05,1.9,3.8,.035,.16);ico.scale.setScalar(Math.max(.001,s));ico.position.set(0,-.35+Math.sin(q*1.5)*.06,0);ico.rotation.set(.05,-.75*(1-oq(q/1))+.28-q*.06,0);ico.face.material.color.setScalar(1);ico.hl.material.opacity=.55;setC('#5d2a74','#0b0716');cam.position.z=12.2-q*.12;if(n>0){ico.face.material.color.set('#6c6570');ico.hl.material.opacity=.08;ico.rotation.z=-.14*oq(n/.3);ico.rotation.x=.05-.25*oq(n/.3);ico.position.y-=.25*oq(n/.3);setC('#3d1220','#08040c')}sh=shake(t,HIT.no+.1,26)}
 const bgp=[[HIT.stamp+.1],[at(2,4)+.05],[HIT.no+.1]].map(a=>t-a[0]).find(u=>u>0&&u<.6);if(bgp)bg.material.uniforms.p.value=bgp*1.1;
 cam.lookAt(...look);
 // экраны телефонов
 const gp=gapAt(t),ct0={tags:t>c2-.01,gap:t<c2||t>=c8?6+Math.sin(t*1.1)*1.2:gp};ct0.tags=t<c1+.3||t>c2+.3;
 if(!direct){r.toneMapping=T.NoToneMapping;city.upd(t,ct0);cityCam(t,SW/SH,1);r.setRenderTarget(RTs[0]);r.render(city,cc);if(PB.visible||GR[0].visible){cityCam(t,SW/SH,1,{x:2.5,lx:2.7,z:3.2});r.setRenderTarget(RTs[1]);r.render(city,cc)}r.setRenderTarget(null);r.toneMapping=T.ACESFilmicToneMapping;r.render(ST,cam)}
 else if(direct.van){const q=t-c3;city.upd(t,{van:1,vz:mix(-3.2,.9,oc(q/.45))+q*.3});cc.aspect=w/h;cc.fov=56;cc.position.set(8.9-q*.5,2.3,11.2-q*.9);cc.lookAt(2.1,2.9,-2);cc.updateProjectionMatrix();r.render(city,cc)}
 else{const ex=cl((t-c1-.75)/5);city.upd(t,{tags:false,gap:9+Math.sin(t)*2});cityCam(t,w/h,direct.k,{});const back=cl((c2-t)/.5);const wob=ex>0?Math.sin((t-c1-.75)*Math.PI/Math.max(.1,c2-c1-.75)):0;cc.position.x+=wob*2.4;cc.position.y+=-wob*.9;cc.lookAt(1.6,2.9-wob*.5,-20);r.render(city,cc)}
 bx.globalCompositeOperation='copy';bx.filter='brightness(.75) contrast(2.3) blur(7px)';bx.drawImage(C,0,0,270,480);bl.style.opacity=bst;
 $('v').style.transform=`translate(${sh[0]}px,${sh[1]}px) scale(1.03)`;
 cap(t);
 const hk=t<c1+.1;show($('hook'),hk?cl((c1+.1-t)/.15):0);$('hook').style.transform=`translateX(-50%) scale(${mix(1.12,1,oq((t+.1)/.45))})`;
 stamp('st1',t,HIT.stamp,c1+.18,-11);stamp('st2',t,HIT.no,c8,-9);
 title('t1',t,at(1,0)+.55,at(1,8)-.05);const fo=title('fps',t,at(1,8),c2);if(fo){const k=oc((t-at(1,8)-.2)/(at(1,15)-at(1,8)));$('num').textContent=t>at(1,14)?'50–60':Math.round(k*50);$('bar').style.width=(t>at(1,14)?83+17*oc((t-at(1,14))/.5):k*83)+'%'}
 title('t2',t,at(2,4),c3-.02);title('t3',t,c4+.1,at(3,8)+.02);$('cross').style.width=100*oc((t-at(3,3)-.3)/.18)+'%';$('own').style.opacity=cl((t-at(3,5))/.12);$('own').style.transform=`scale(${sp(t-at(3,5))})`;
 const nn=t-HIT.wave;show($('cnt'),t>HIT.wave-.05&&t<c7-.05?1:0);if(nn>-.1){const v=Math.round(263*cl(nn/1.15));$('cn').textContent=v;$('cp').textContent=(v%100>10&&v%100<20)||v%10>4||v%10==0?'копий':v%10==1?'копия':'копии';$('cnt').style.transform=`translate(-50%,-50%) scale(${nn<1.15?.9+.1*cl(nn/.1):mix(.9,1,sp(nn-1.15,2.6,4.2,.05,.1))})`}
 title('t4',t,at(5,0)+.1,at(5,6)-.05);title('t5',t,at(5,6),c8-.02);title('t6',t,at(6,2),END+1);{const q=t-at(6,4);$('why').style.opacity=cl(q/.08);$('why').style.transform=`scale(${sp(q)})`}
 $('bt').style.transform=`scale(${1-.1*Math.sin(cl((t-at(5,9)-.1)/.22)*Math.PI)})`;show($('tap'),t>at(5,6)+.1&&t<HIT.no?1:0);$('tap').style.transform=`translate(${mix(260,40,io((t-at(5,6)-.1)/.5))}px,${mix(260,20,io((t-at(5,6)-.1)/.5))}px) scale(${1-.15*Math.sin(cl((t-at(5,9)-.1)/.22)*Math.PI)})`;
 const fl=Math.max(...[HIT.stamp+.1,HIT.slab+.1,HIT.no+.1].map(a=>t>=a?Math.exp(-(t-a)*16):0),t>c3-.01&&t<c3+.2?Math.exp(-(t-c3)*16)*.5:0);show($('fl'),fl*.42);
 show($('blk'),cl((t-END+.12)/.12)*0);
};
window.ready=true;if(Q.get('t'))seek(Math.round(Q.get('t')*FPS));
