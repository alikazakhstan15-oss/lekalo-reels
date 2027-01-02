// Свой закатный город: дома, пальмы, дорога, машины, маршрутка. Кадров из игры нет.
import * as T from './vendor/three.module.min.js';
import {mergeGeometries} from './vendor/BufferGeometryUtils.js';
let sd=7;const R=()=>(sd=(sd*16807)%2147483647)/2147483647;
const cv=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;return t};
export {cv};
const mat=(o)=>new T.MeshStandardMaterial({roughness:.6,...o});
const L=480; // длина петли дороги
function winTex(seed){sd=seed;return cv(128,256,(x,w,h)=>{x.fillStyle='#000';x.fillRect(0,0,w,h);for(let i=0;i<8;i++)for(let j=0;j<16;j++){const r=R();if(r<.42)continue;x.fillStyle=r>.93?'#8fe9ff':r>.6?'#ffb45e':'#5a2c3c';x.globalAlpha=.35+R()*.65;x.fillRect(i*16+3,j*16+3,10,9)}})}
export function car(col,tail=1){
  const g=new T.Group(),s=new T.Shape();
  s.moveTo(-2.2,.35);s.lineTo(-2.25,.95);s.quadraticCurveTo(-2.2,1.12,-1.9,1.14);s.lineTo(-1.35,1.18);s.quadraticCurveTo(-.9,1.62,-.5,1.66);s.lineTo(.35,1.64);s.quadraticCurveTo(.7,1.6,1.15,1.14);s.lineTo(2.0,1.0);s.quadraticCurveTo(2.3,.95,2.3,.6);s.lineTo(2.25,.35);s.closePath();
  const b=new T.ExtrudeGeometry(s,{depth:1.7,bevelEnabled:true,bevelSize:.1,bevelThickness:.12,bevelSegments:3,curveSegments:8});b.translate(0,0,-.85);
  g.add(new T.Mesh(b,mat({color:col,metalness:.55,roughness:.25})));
  const k=new T.Shape();k.moveTo(-1.2,1.2);k.quadraticCurveTo(-.85,1.56,-.5,1.58);k.lineTo(.33,1.56);k.quadraticCurveTo(.62,1.52,.98,1.18);k.closePath();
  const kg=new T.ExtrudeGeometry(k,{depth:1.96,bevelEnabled:false});kg.translate(0,0,-.98);g.add(new T.Mesh(kg,mat({color:0x0a0d16,roughness:.1,metalness:.8})));
  const rw=new T.Mesh(new T.PlaneGeometry(1.5,.55),mat({color:0x0b0f1c,roughness:.08,metalness:.9}));rw.position.set(-1.24,1.46,0);rw.rotation.set(0,-Math.PI/2,0);rw.rotateX(-.75);g.add(rw);
  const wg=new T.CylinderGeometry(.42,.42,.3,18);wg.rotateX(Math.PI/2);const rg=new T.CylinderGeometry(.24,.24,.32,10);rg.rotateX(Math.PI/2);
  g.w=[];for(const x of[-1.35,1.4])for(const z of[-.92,.92]){const w=new T.Mesh(wg,mat({color:0x0a0a0c}));w.position.set(x,.42,z);w.add(new T.Mesh(rg,mat({color:0xbfc6d2,metalness:.9,roughness:.3})));g.add(w);g.w.push(w)}
  const tl=new T.Mesh(new T.BoxGeometry(.06,.13,1.5),new T.MeshBasicMaterial({color:new T.Color(2.6,.04,.08)}));tl.position.set(-2.37,.9,0);g.add(tl);
  for(const z of[-.65,.65]){const h=new T.Mesh(new T.BoxGeometry(.08,.14,.42),new T.MeshBasicMaterial({color:new T.Color(5,4.6,3.6)}));h.position.set(2.36,.78,z);g.add(h)}
  const gl=(x,c,sz,o)=>{const s=new T.Sprite(new T.SpriteMaterial({map:glow,color:c,transparent:true,opacity:o,depthWrite:false,blending:T.AdditiveBlending}));s.scale.setScalar(sz);s.position.set(x,.85,0);g.add(s)};gl(-2.5,0xff2233,3.2,.55);gl(2.5,0xffe2a8,3,.45);
  return g}
const glow=cv(64,64,(x)=>{const g=x.createRadialGradient(32,32,0,32,32,32);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.35,'rgba(255,255,255,.35)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,64,64)});
export {glow};
function van(){
  const g=new T.Group(),s=new T.Shape();s.moveTo(-3,.5);s.lineTo(-3,2.9);s.quadraticCurveTo(-3,3.2,-2.7,3.2);s.lineTo(1.5,3.2);s.quadraticCurveTo(2,3.15,2.3,2.5);s.lineTo(2.75,1.6);s.quadraticCurveTo(3.3,1.5,3.35,1.1);s.lineTo(3.35,.5);s.closePath();
  for(const[a,b]of[[-2.6,-1.35],[-1.15,.1],[.3,1.35]]){const h=new T.Path();h.moveTo(a,1.65);h.lineTo(b,1.65);h.lineTo(b,2.8);h.lineTo(a,2.8);h.closePath();s.holes.push(h)}
  const sg=new T.ExtrudeGeometry(s,{depth:.08,bevelEnabled:true,bevelSize:.04,bevelThickness:.04,bevelSegments:2}),m=mat({color:0xffb81c,roughness:.35,metalness:.15});
  for(const z of[1.1,-1.2]){const a=new T.Mesh(sg,m);a.position.z=z;g.add(a)}
  const bx=(x,y,z,w,h,d,mm)=>{const a=new T.Mesh(new T.BoxGeometry(w,h,d),mm);a.position.set(x,y,z);g.add(a);return a};
  bx(-.6,3.2,0,4.3,.12,2.3,m);bx(0,.55,0,6.4,.2,2.3,mat({color:0x22242a}));bx(-.3,1.55,-1.05,5,2.1,.06,mat({color:0x3a2416,emissive:0xff8a3c,emissiveIntensity:.55}));bx(3.05,1.05,0,.6,1,2.2,m);bx(-3,1.8,0,.1,2.6,2.3,m);bx(3.4,.95,.75,.06,.25,.45,new T.MeshBasicMaterial({color:new T.Color(6,5.4,4)}));
  const t=cv(1024,128,(x,w,h)=>{x.fillStyle='#15151c';x.fillRect(0,0,w,h);x.fillStyle='#fff';x.font='900 82px Unb';x.textAlign='center';x.textBaseline='middle';x.fillText('МАРШРУТКА',w/2,h/2+4)});
  const p=new T.Mesh(new T.PlaneGeometry(4.3,.54),new T.MeshBasicMaterial({map:t}));p.position.set(-.6,1.12,1.24);g.add(p);
  g.w=[];const wg=new T.CylinderGeometry(.52,.52,.35,20);wg.rotateX(Math.PI/2);for(const x of[-1.9,2.1]){const w=new T.Mesh(wg,mat({color:0x0b0b0d}));w.position.set(x,.52,1.08);const r=new T.Mesh(new T.BoxGeometry(.62,.14,.4),mat({color:0xcfd4dc,metalness:.8}));w.add(r);const r2=r.clone();r2.rotation.z=Math.PI/2;w.add(r2);g.add(w);g.w.push(w)}
  g.p=[];[[-1.95,0xff4f7b],[-.5,0x35c8ff],[.85,0x7dff9b]].forEach(([x,c],i)=>{const q=new T.Group();const hd=new T.Mesh(new T.SphereGeometry(.34,20,16),mat({color:0xf0b48c}));hd.position.y=.42;const hr=new T.Mesh(new T.SphereGeometry(.36,20,10,0,7,0,1.25),mat({color:[0x2b1a14,0x14161f,0x6b3b1d][i]}));hr.position.y=.47;const bd=new T.Mesh(new T.CapsuleGeometry(.36,.5,6,14),mat({color:c}));bd.position.y=-.35;for(const e of[-.12,.12]){const y=new T.Mesh(new T.SphereGeometry(.05,10,8),mat({color:0x140c10}));y.position.set(e,.44,.315);q.add(y)}
   const ph=new T.Mesh(new T.BoxGeometry(.62,.34,.06),mat({color:0x0c0d12}));ph.position.set(.05,-.02,.5);ph.rotation.x=-.25;const sc=new T.Mesh(new T.PlaneGeometry(.56,.28),new T.MeshBasicMaterial({color:new T.Color(1.3,2.6,3.4)}));sc.position.z=-.035;sc.rotation.y=Math.PI;ph.add(sc);
   const lg=new T.Sprite(new T.SpriteMaterial({map:glow,color:0x58d4ff,transparent:true,opacity:.75,depthWrite:false,blending:T.AdditiveBlending}));lg.scale.setScalar(1.5);lg.position.set(0,.2,.45);q.add(hd,hr,bd,ph,lg);q.position.set(x,1.9,.35);g.add(q);g.p.push(q)});
  return g}
export function tag(txt,col){const t=cv(512,160,(x,w,h)=>{x.fillStyle='rgba(10,10,20,.78)';x.beginPath();x.roundRect(8,8,w-16,112,40);x.fill();x.beginPath();x.moveTo(226,118);x.lineTo(286,118);x.lineTo(256,152);x.fill();x.fillStyle=col;x.beginPath();x.arc(76,64,22,0,7);x.fill();x.fillStyle='#fff';x.font='900 64px Unb';x.textBaseline='middle';x.fillText(txt,122,68)});
  const s=new T.Sprite(new T.SpriteMaterial({map:t,transparent:true,depthTest:false,fog:false}));s.scale.set(3.6,1.125,1);s.renderOrder=9;return s}
export function makeCity(){
  const S=new T.Scene();S.fog=new T.Fog(0xe0655f,45,300);
  S.add(new T.HemisphereLight(0xb48cff,0x40203a,1.5));const sun=new T.DirectionalLight(0xffa35c,3.4);sun.position.set(18,22,-60);S.add(sun);const back=new T.DirectionalLight(0xff8fc0,1.5);back.position.set(-14,20,40);S.add(back);
  const sky=new T.Mesh(new T.SphereGeometry(600,32,24),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,fog:false,uniforms:{t:{value:0}},vertexShader:'varying vec3 v;void main(){v=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader:`varying vec3 v;uniform float t;float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
  void main(){vec3 d=normalize(v);float y=d.y;vec3 c=mix(vec3(1.25,.42,.16),vec3(.95,.16,.3),smoothstep(0.,.16,y));c=mix(c,vec3(.34,.07,.42),smoothstep(.1,.38,y));c=mix(c,vec3(.05,.03,.2),smoothstep(.3,.8,y));
  float a=acos(clamp(dot(d,normalize(vec3(0.,.105,-1.))),-1.,1.));c+=vec3(1.5,.62,.18)*exp(-a*7.)*.8;c=mix(c,vec3(3.2,2.,.85),smoothstep(.092,.087,a));
  vec2 q=vec2(atan(d.x,-d.z)*5.+t*.012,y*26.);float k=n(q)*.55+n(q*2.3)*.3+n(q*5.)*.15;float m=smoothstep(.5,.78,k)*smoothstep(.03,.12,y)*smoothstep(.62,.2,y);c=mix(c,mix(vec3(1.5,.5,.35),vec3(.5,.12,.42),smoothstep(.08,.4,y)),m*.75);gl_FragColor=vec4(c,1.);}`}));S.add(sky);S.sky=sky;
  const city=new T.Group(),tx=[winTex(11),winTex(77),winTex(303)];tx.forEach(t=>{t.wrapS=t.wrapT=T.RepeatWrapping});
  const gs=[[],[],[]];sd=4242;const box=(w,h,d,x,y,z,k)=>{const g=new T.BoxGeometry(w,h,d),u=g.attributes.uv,n=g.attributes.normal;for(let i=0;i<u.count;i++){const sx=Math.abs(n.getY(i))>.5?0:(Math.abs(n.getX(i))>.5?d:w);u.setXY(i,u.getX(i)*Math.round(sx/2)/8+.01,sx?u.getY(i)*Math.round(h/2)/16:.01)}g.translate(x,y+h/2,z);gs[k].push(g)};
  for(const s of[-1,1])for(let r=0;r<4;r++)for(let z=0;z<L;z+=16){const w=10+R()*5,x=s*(21+r*17+R()*3),h=r==0?7+R()*16:12+R()*R()*58+r*5,k=(R()*3)|0;box(w,h,11+R()*3,x,0,-z,k);if(h>26)box(w*.55,h*.22,7,x,h,-z,k);if(R()>.7)box(.4,8,.4,x,h*(h>26?1.22:1),-z,k)}
  const cols=[0x3b2350,0x4d2a52,0x2a2147];gs.forEach((g,i)=>{const m=new T.Mesh(mergeGeometries(g),mat({color:cols[i],emissive:0xffffff,emissiveMap:tx[i],emissiveIntensity:1.5,roughness:.5,metalness:.25}));city.add(m)});
  // пальмы
  const tr=new T.TubeGeometry(new T.CatmullRomCurve3([new T.Vector3(0,0,0),new T.Vector3(.2,3,0),new T.Vector3(.75,6,0),new T.Vector3(1.5,8.6,0)]),10,.17,6),lf=[];
  for(let i=0;i<11;i++){const g=new T.PlaneGeometry(4.2,.85,8,1),p=g.attributes.position;for(let j=0;j<p.count;j++){const x=p.getX(j)+2.1,q=x/4.2;p.setXYZ(j,x,.9*Math.sin(q*2.2)-q*q*2.6-Math.abs(p.getY(j))*.35,p.getY(j)*(1.15-q)*1.3)}g.rotateY(i/11*6.283+.2);g.translate(1.5,8.6,0);lf.push(g)}
  const leaf=mergeGeometries(lf);leaf.computeVertexNormals();const pos=[];for(let z=0;z<L;z+=20)for(const s of[-1,1])pos.push([s*10.6,z+(s>0?10:0),s]);
  const inst=(g,m)=>{const q=new T.InstancedMesh(g,m,pos.length),o=new T.Object3D();pos.forEach(([x,z,s],i)=>{o.position.set(x,0,-z);o.rotation.y=i*1.7;o.scale.setScalar(.95+(i*37%10)/28);o.updateMatrix();q.setMatrixAt(i,o.matrix)});q.frustumCulled=false;city.add(q)};
  inst(tr,mat({color:0x2c1726}));inst(leaf,mat({color:0x1d4a45,side:T.DoubleSide,emissive:0x0c1f28}));
  // фонари
  const lp=new T.InstancedMesh(new T.BoxGeometry(.1,.1,1.4),new T.MeshBasicMaterial({color:new T.Color(5,2.6,3.4)}),48),pl=new T.InstancedMesh(new T.BoxGeometry(.14,7,.14),mat({color:0x15101f}),48),o=new T.Object3D();
  for(let i=0;i<48;i++){const s=i%2?1:-1;o.rotation.set(0,Math.PI/2,0);o.position.set(s*8,7,-((i>>1)*20+5));o.updateMatrix();lp.setMatrixAt(i,o.matrix);o.position.set(s*8.7,3.5,o.position.z);o.updateMatrix();pl.setMatrixAt(i,o.matrix)}lp.frustumCulled=pl.frustumCulled=false;city.add(lp,pl);
  const c2=city.clone();c2.position.z=-L;const c3=city.clone();c3.position.z=L;const all=new T.Group();all.add(city,c2,c3);S.add(all);
  const mir=all.clone();mir.scale.y=-1;S.add(mir); // отражение в мокром асфальте
  const rt=cv(512,512,(x,w,h)=>{x.fillStyle='#14101f';x.fillRect(0,0,w,h);for(let i=0;i<5000;i++){x.fillStyle=`rgba(255,200,220,${Math.random()*.045})`;x.fillRect(Math.random()*w,Math.random()*h,2,2)}x.fillStyle='#ffd9a0';x.fillRect(20,0,7,h);x.fillRect(485,0,7,h);x.fillStyle='#ffe9c8';x.fillRect(170,0,6,h/2);x.fillRect(336,0,6,h/2);x.fillStyle='#ffb02e';x.fillRect(250,0,4,h);x.fillRect(258,0,4,h)});
  rt.wrapS=rt.wrapT=T.RepeatWrapping;rt.repeat.set(1,L*3/14);const road=new T.Mesh(new T.PlaneGeometry(15,L*3),new T.MeshStandardMaterial({map:rt,transparent:true,opacity:.8,roughness:.35,metalness:.2}));road.rotation.x=-Math.PI/2;road.position.set(0,.01,0);S.add(road);
  for(const s of[-1,1]){const w=new T.Mesh(new T.BoxGeometry(70,.24,L*3),mat({color:0x3a2440,roughness:.9}));w.position.set(s*42.6,0,0);S.add(w)}
  const A=car(0xff2d55),B=car(0x18b8ff);A.rotation.y=B.rotation.y=Math.PI/2;S.add(A,B);A.tag=tag('ТЫ','#ff2d55');B.tag=tag('ДРУГ','#18b8ff');S.add(A.tag,B.tag);
  const tc=[0xf2c14e,0xe8e8f0,0x7a5cff,0x2bd67b].map((c,i)=>{const k=car(c);k.rotation.y=-Math.PI/2;S.add(k);return k}); // встречка
  const V=van();S.add(V);V.visible=false;
  const mod=(a,b)=>((a%b)+b)%b;
  S.upd=(t,o={})=>{const v=26,z=-v*t;sky.material.uniforms.t.value=t;const gap=o.gap??-60;
    A.position.set(2.2+Math.sin(t*1.3)*.35,0,0);A.rotation.z=0;A.rotation.y=Math.PI/2-Math.cos(t*1.3)*.035;B.position.set(-(o.bx??-5.2)*-1,0,-(gap));B.position.x=o.bx??4.9;
    all.position.z=mir.position.z=mod(-z,L);rt.offset.y=-z/14;
    for(const c of[A,B,...tc])c.w.forEach(w=>w.rotation.z=-t*30);
    A.tag.position.set(A.position.x,3.1,A.position.z);B.tag.position.set(B.position.x,3.1,B.position.z);A.tag.visible=B.tag.visible=!!o.tags;B.visible=gap>-59;if(!B.visible)B.tag.visible=false;
    tc.forEach((c,i)=>{c.position.set(i%2?-5.3:-1.9,0,mod(i*67+t*(v+20+i*3),270)-230)});
    V.visible=!!o.van;if(o.van){A.visible=B.visible=false;A.tag.visible=B.tag.visible=false;V.rotation.y=Math.PI/2;V.position.set(1.6,Math.abs(Math.sin(t*9))*.07,o.vz);V.rotation.x=Math.sin(t*9)*.012;V.w.forEach(w=>w.rotation.z=-t*16);V.p.forEach((p,i)=>{p.position.y=1.9+Math.abs(Math.sin(t*9+i*.8))*.08;p.rotation.z=Math.sin(t*5+i)*.06})}else A.visible=true;
    return{A,B,V}};
  return S}
