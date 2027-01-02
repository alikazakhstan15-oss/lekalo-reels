import {W,END} from './timing.js';
const A='/as/',$=s=>document.getElementById(s),cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),mix=(a,b,k)=>a+(b-a)*k,at=(l,i)=>W[l][i];
const oe=x=>x<=0?0:x>=1?1:1-2**(-10*x),io=x=>{x=cl(x);return x<.5?8*x**4:1-(-2*x+2)**4/2};
// пружина, снятая с разбора автора: пик через .13 с, 2,6 Гц, затухание 4,2
const sp=(q,f=2.6,d=4.2,a=.06,r=.13)=>q<=0?0:q<r?oe(q/r)*(1+a):1+a*Math.exp(-d*(q-r))*Math.cos(2*Math.PI*f*(q-r));
const N=await(await fetch('/counts')).json();const wait=[];
const pad=(n,k)=>String(k).padStart(3,'0');
function fr(img,clip,t,rate=1,ext='jpg'){const n=N[clip];let k=Math.floor(Math.max(0,t)*30*rate+1e-4);k%=2*n-2;if(k>=n)k=2*n-2-k;const s=`${A}${clip}/${pad(0,k+1)}.${ext}`;if(img._s!==s){img._s=s;img.src=s;wait.push(img.decode().catch(()=>{}))}}
const E=(p,c,st='',h='')=>{const e=document.createElement('div');e.className=c;e.style.cssText=st;e.innerHTML=h;p.append(e);return e};
// ---- сцена
const SC=[];function scene(t0,t1,clip,rate,fn,o={}){const el=E($('st'),'sc');const bg=new Image;bg.className='bg';el.append(bg);const w=E(el,'w');const s={t0,t1,el,bg,w,clip,rate,o,items:[]};fn(s);SC.push(s);return s}
const on=(s,f)=>s.items.push(f);
// ---- буквы: каждая разворачивается вокруг своей оси из тонкой полоски
function text(s,str,x,y,size,cls,t0,o={}){const v=o.vary;const el=E(s.w,'tx',`left:${x}px;top:${y}px;font-size:${size}px;z-index:${o.z||5}`);const L=[];
 [...str].forEach((c,i)=>{const e=document.createElement('span');e.className='l '+cls+(v?' v'+(i%4):'');const D=Math.round((o.depth??6)*.6);let h=`<span class=sh style="transform:translateZ(${-size*.1}px) translate(.05em,.09em)">${c}</span>`;for(let k=D;k>0;k--)h+=`<i style="transform:translateZ(${-k*size*.026}px)">${c}</i>`;e.innerHTML=h+`<b>${c}</b>`;el.append(e);L.push(e)});
 const st=o.st??.035,d=o.d??.42;
 on(s,t=>{const q=t-t0;const out=o.t1?cl((t-o.t1)/.15):0;el.style.opacity=q<0?0:1-out;if(q<0)return;
  let sc=1;if(o.fade)el.style.opacity=cl(q/.3)*(1-out);if(o.slam)sc=mix(o.slam,1,oe(q/.16))*(1+.03*Math.exp(-7*q)*Math.sin(q*30));if(o.fade)sc=mix(.93,1,oe(q/.5));
  const dr=(o.drift??.018)*q;const m=o.move?o.move(t):[0,0,1];
  el.style.transform=`translate(-50%,-50%) translate3d(${m[0]}px,${m[1]}px,0) scale(${sc*m[2]*(1+dr)}) rotateX(${o.rx||0}deg) rotateY(${(o.ry||0)+Math.sin(t*1.3)*3}deg) rotateZ(${o.rz||0}deg)`;
  L.forEach((e,i)=>{const p=q-i*st;let ry=0,rz=0,y=0,a=1,z=0;if(!o.fade&&!o.slam){const k=cl(p/d),u=1-(1-k)**3;ry=mix(-100,0,u)+Math.sin(k*Math.PI)*22;rz=mix(24,0,1-(1-k)**4);y=mix(size*.35,0,1-(1-k)**4);z=mix(size*.5,0,u);a=p<=0?0:cl(p/.05)}
   const T=v?[[-4,-18],[1,6],[-6,-10],[4,12],[7,-4]][i%5]:[0,0];
   e.style.opacity=a;e.style.transform=`translate3d(0,${y+T[1]*(v?1:0)}px,${z}px) rotateY(${ry}deg) rotateZ(${rz+T[0]}deg)`})});return el}
// ---- объёмная карточка / телефон
function box(s,w,h,r,th,html,f,o={}){const e=E(s.w,'o',`width:${w}px;height:${h}px;margin:${-h/2}px 0 0 ${-w/2}px;left:0;top:0;z-index:${o.z||4}`);const n=Math.round(th/3);for(let k=0;k<n;k++)E(e,'s',`border-radius:${r}px;transform:translateZ(${-k*3}px);background:${k==0?(o.edge||'#16181d'):`hsl(220 6% ${k<2||k>n-3?62:30}%)`}${k==n-1?';box-shadow:0 40px 90px 10px #0009':''}`);
 const F=E(e,'f',`border-radius:${r-(o.b??0)}px;inset:${o.b??0}px;transform:translateZ(1px)`,html);
 on(s,t=>{const p=f(t);e.style.display=p?'':'none';if(p)e.style.transform=`translate3d(${p.x}px,${p.y}px,${p.z||0}px) rotateZ(${p.rz||0}deg) rotateY(${p.ry||0}deg) rotateX(${p.rx||0}deg) scale(${p.s??1})`,e.style.opacity=p.a??1});return F}
const gloss='<div style="position:absolute;inset:0;background:linear-gradient(115deg,#fff5 0,#fff0 28%,#fff0 70%,#fff2);pointer-events:none"></div>';
const phoneH=x=>`<div style="position:absolute;inset:0;background:#000"><img>${x}<div style="position:absolute;left:50%;top:22px;width:130px;height:36px;margin-left:-65px;border-radius:20px;background:#000"></div></div>${gloss}`;
function phone(s,clip,rate,f,x='',o={}){const F=box(s,500,1040,84,42,phoneH(x),f,{b:13,edge:'#0a0b0e',...o});const im=F.querySelector('img');on(s,t=>{if(f(t))fr(im,clip,t-s.t0+(o.off||0),rate)});return F}
// ---- наклейка из пака
function sticker(s,src,x,y,w,h,t0,o={}){const e=E(s.w,'em',`left:${x}px;top:${y}px;width:${w}px;height:${h}px;z-index:${o.z||8};${o.raw?'':'border:12px solid #fff;border-radius:34px;overflow:hidden;background:#fff'}`);const im=new Image;im.style.cssText='width:100%;height:100%;object-fit:'+(o.raw?'contain':'cover')+';display:block;'+(o.css||'');e.append(im);const seq=N[src];if(!seq){im.src=A+src;wait.push(im.decode())}
 on(s,t=>{const q=t-t0;const v=q>=0&&!(o.t1&&t>o.t1+.15);e.style.display=v?'':'none';if(!v)return;if(seq)fr(im,src,q+(o.off||0),o.rate||1,'png');const k=sp(q,2.2,4,.12,.14)*(o.t1?1-cl((t-o.t1)/.15):1);const m=o.move?o.move(q,t):[0,0,0];e.style.transform=`translate(-50%,-50%) translate(${m[0]}px,${m[1]}px) rotate(${(o.rz||0)+m[2]+(1-cl(q/.25))*-25+Math.sin(t*2.4)*2}deg) scale(${o.nopop?1:k})`});return e}
const blurAt=[];// [сцена, с какого времени, сила]
const shakes=[];const inv=[];const flash=[];

// ===== 1. хук: гигантские буквы, отъезд, предмет с третьим словом
const d1=at(0,6),c3=at(1,0)-.06;
const s1=scene(0,c3+.3,'beach',.45,s=>{
 text(s,'GTA 5',540,500,318,'r',-1,{vary:1,st:0,d:.01,depth:9,drift:.006,z:6,move:t=>{const k=oe(t/.5);return[mix(-260,0,k),mix(260,0,k),mix(2.5,1,k)]}});
 text(s,'с друзьями',540,790,142,'wh',at(0,2)-.04,{z:7});
 phone(s,'neon',.8,t=>{const q=t-at(0,4)+.12;if(q<0)return;const k=oe(q/.55);return{x:540,y:mix(2500,1380,k)-q*12,rz:mix(40,-9,k),ry:mix(-70,16,oe(q/.8))+Math.sin(t*2)*4,rx:mix(50,8,k),s:.98}},'<div style="position:absolute;left:0;right:0;top:300px;text-align:center;color:#fff;font-size:90px;line-height:.95;letter-spacing:-.05em;text-shadow:0 6px 22px #000c">НА<br>АЙФОНЕ</div>');
});blurAt.push([s1,d1,20]);
const s2=scene(d1,c3+.3,null,0,s=>{
 text(s,'и её уже',540,520,150,'wh',d1-.03,{z:7});
 sticker(s,'expl',540,900,1500,850,at(0,9)-.05,{raw:1,z:3,nopop:1,rate:1.3});
 text(s,'СНОСЯТ',540,760,212,'r',at(0,9)-.02,{slam:2.4,depth:10,z:9});
 sticker(s,'m001.jpg',560,1240,560,560,at(0,9)+.13,{rz:5});
});shakes.push([at(0,9)+.06,26]);
// ===== 3. не стрим
const c4=at(1,8)-.05;
const s3=scene(c3,at(1,14)+3,'isle',.35,s=>{
 text(s,'это не',540,350,150,'wh',c3+.04,{z:7,t1:c4});text(s,'СТРИМ',540,520,225,'r',at(1,2)-.04,{z:7,t1:c4});
 phone(s,'street',.5,t=>{const q=t-at(1,3)+.1;if(q<0)return;const k=oe(q/.9);return{x:540,y:mix(2600,1210,oe(q/.6)),rz:mix(-75,7,k),ry:mix(-250,-14,k)+q*5,rx:mix(30,6,k),s:mix(1,1.02,k)}},'',{off:.6});
 text(s,'прямо на',540,1120,128,'wh',at(1,5)-.03,{z:9,t1:c4});text(s,'телефоне',540,1265,150,'wh',at(1,7)-.03,{z:9,t1:c4});
},{drop:1});
blurAt.push([s3,c4,16]);
// ===== 4. 50–60 fps
const c5=at(2,0)-.02;
const s4=scene(c4,c5+.35,null,0,s=>{
 text(s,'по словам автора',540,400,100,'wh',c4+.02,{st:.022});text(s,'iPhone 17',540,545,172,'wh',at(1,12)-.03);
 text(s,'50–60',540,850,300,'r',at(1,14)-.02,{fade:1,depth:10,drift:.03});text(s,'КАДРОВ',540,1085,165,'wh',at(1,16)-.05);
 sticker(s,'star',540,1380,400,400,at(1,16)+.05,{raw:1,off:1.25});
});
// ===== 5. мультиплеер: карточки играют одновременно
const c6=at(2,9)-.1;inv.push([c5,5/30]);
const s5=scene(c5+5/30,c6+.3,'sea',.5,s=>{
 text(s,'а потом он',540,330,118,'wh',c5+.12,{st:.02,t1:at(2,5)-.1});text(s,'добавил',540,455,118,'wh',at(2,3)-.03,{st:.02,t1:at(2,5)-.1});
 text(s,'МУЛЬТИ',540,630,196,'r',at(2,4)-.03,{st:.028,depth:8,z:8});text(s,'ПЛЕЕР',540,805,196,'r',at(2,4)+.12,{st:.028,depth:8,z:8});
 text(s,'Лос-Сантос',540,330,132,'wh',at(2,5)-.02,{st:.022});text(s,'с друзьями',540,465,132,'wh',at(2,7)-.02,{st:.022});
 [['k1','ты','#ff2b3c'],['k2','Вован','#2f8cff'],['k3','Санёк','#2ec46b'],['k4','Димон','#b14dff']].forEach(([c,n,col],i)=>{
  const F=box(s,440,410,62,36,`<img>${gloss}<div style="position:absolute;left:22px;bottom:20px;background:${col};color:#fff;font-size:38px;padding:6px 22px 9px;border-radius:30px;letter-spacing:-.03em">${n}</div>`,t=>{const q=t-at(2,4)+.05-i*.07;if(q<0)return;return{x:540+(i%2?232:-232),y:1140+(i>1?440:0),z:mix(-260,0,oe(q/.5)),ry:(i%2?-1:1)*mix(40,11,oe(q/.6)),rx:Math.sin(t*1.5+i)*3,a:cl(q/.3)}},{edge:'#eee'});const im=F.querySelector('img');on(s,t=>fr(im,c,t-at(2,4),.8))});
});
// ===== 6. маршрутка
const c7=at(3,0)-.05;
const s6=scene(c6,c7+.3,'hw',.9,s=>{
 text(s,'в',540,400,190,'wh',c6+.04,{d:.25});text(s,'МАРШРУТКЕ!',540,580,124,'r',at(2,10)-.05,{st:.02,d:.3,depth:8});
 sticker(s,'m182.jpg',540,1060,900,610,c6+.12,{nopop:1,move:q=>[mix(1300,0,oe(q/.5)),Math.sin(q*34)*5,mix(14,-3,oe(q/.6))]});
 on(s,t=>{const k=cl((t-c6-.1)/.25);s.bg.style.filter=k>0?`blur(${9*k}px) brightness(${1-.38*k})`:''});
 sticker(s,'lol',800,1440,330,330,at(2,10)+.45,{raw:1,z:9});
},{punch:1});
// ===== 7. не онлайн
const c8=at(4,0)-.05;const g=at(3,5)-.05;
const s7=scene(c7,c8+.3,'sun',.5,s=>{
 text(s,'но это не',540,480,145,'wh',c7+.03,{t1:g});text(s,'GTA',540,700,330,'r',at(3,3)-.03,{t1:g,depth:9});text(s,'ONLINE',540,960,235,'r',at(3,4)-.03,{t1:g,depth:9});
 const X=E(s.w,'o',`left:50px;top:1000px;width:1000px;height:44px;background:#fff;border-radius:22px;transform-origin:0 50%;z-index:20;box-shadow:0 10px 30px #0008`);on(s,t=>{const q=t-at(3,4)-.17;X.style.display=q>0&&t<g+.1?'':'none';X.style.transform=`rotate(-19deg) scaleX(${oe(q/.18)})`});
 text(s,'катаешься',540,350,138,'wh',g+.03,{st:.022});text(s,'только с теми,',540,490,118,'wh',at(3,6)-.03,{st:.022});
 text(s,'у кого такой же',540,1400,108,'wh',at(3,9)-.05,{st:.018,z:12});text(s,'ПОРТ',540,1560,215,'r',at(3,13)-.05,{z:12,depth:8});
 for(const m of[-1,1])phone(s,m<0?'k4':'k2',.8,t=>{const q=t-at(3,7);if(q<0)return;const k=oe(q/.6);return{x:540+m*mix(1100,250,k),y:950,ry:m*mix(-80,-20,k),rz:m*4,s:.68}});
 sticker(s,'shake',540,960,430,430,at(3,8)+.1,{raw:1,z:11,off:1.75});
},{punch:1});shakes.push([at(3,4)+.25,10]);
// ===== 8. Take-Two + пауза
const c9=at(4,5)-.05,hit=at(4,3)-.02,frz=at(4,4)+.27;
const s8=scene(c8,c9+.05,'mask',.55,s=>{
 text(s,'и тут пришла',540,420,128,'wh',c8+.03,{st:.022});text(s,'TAKE-',540,760,262,'r',hit,{slam:3.2,depth:12,z:9});text(s,'TWO',540,1020,350,'r',at(4,4)-.03,{slam:3.2,depth:12,z:9});
 const p=sticker(s,'pause.png',540,900,1000,298,frz,{raw:1,z:30});
 on(s,t=>{s.el.style.filter=t>frz?'grayscale(1) brightness(.62)':'';p.style.filter='brightness(2.5) drop-shadow(0 20px 40px #000)'});
},{freeze:frz});shakes.push([hit+.05,40],[at(4,4)+.02,40]);flash.push([hit,.5]);
// ===== 9. снести проект
const ca=at(4,10)-.05;
const s9=scene(c9,ca+.3,'boom',.5,s=>{
 text(s,'потребовала',540,350,132,'wh',c9+.03,{st:.02});text(s,'СНЕСТИ',540,530,212,'r',at(4,6)-.02,{slam:2.6,depth:10});
 box(s,800,520,60,40,`<div style="position:absolute;inset:0;background:linear-gradient(160deg,#1b2029,#0c0f14);color:#fff;padding:52px"><div style="font-size:84px;letter-spacing:-.05em">muguet</div><div style="font-size:36px;color:#9fb0c4;margin-top:14px;letter-spacing:-.02em">порт GTA 5 на iPhone</div><div id=bt style="position:absolute;left:52px;bottom:52px;background:#2ea043;border-radius:26px;padding:16px 36px 20px;font-size:48px">онлайн</div></div>${gloss}`,t=>{const q=t-c9-.05;if(q<0)return;const k=oe(q/.7),b=cl((t-at(4,6))/.12);return{x:540,y:1060,ry:mix(-200,-16,k)+q*9,rz:mix(-50,-5,k)+b*9,rx:8,s:.98+.05*Math.exp(-9*Math.max(0,t-at(4,6)))*b}},{z:4});
 const bt=s.w.querySelector('#bt');on(s,t=>{const d=t>at(4,6);bt.textContent=d?'удалить':'онлайн';bt.style.background=d?'#e5141f':'#2ea043'});
 text(s,'проект с GitHub',540,1420,112,'wh',at(4,7)-.03,{st:.02,z:9});
},{punch:1});shakes.push([at(4,6)+.05,28]);flash.push([at(4,6),.35]);
// ===== 10. 263 копии
const cb=at(5,0)-.08,wv=at(4,12)-.05;
const s10=scene(ca,cb+.3,'chase',.35,s=>{
 text(s,'и ещё',540,370,165,'wh',ca+.04);
 const C=[];for(let i=0;i<40;i++){const e=E(s.w,'o',`width:290px;height:170px;left:${[150,540,930][i%3]-145+((i*37)%70)-35}px;top:0;z-index:2;border-radius:26px;background:linear-gradient(160deg,#272e3b,#10141b);border:3px solid #ffffff2e;color:#fff;font-size:38px;padding:22px 26px;letter-spacing:-.04em;box-shadow:0 18px 40px #0008`,'muguet<div style="margin-top:14px;display:inline-block;font-size:24px;background:#e5141f;border-radius:14px;padding:4px 14px 7px">удалить</div>');C.push(e)}
 on(s,t=>C.forEach((e,i)=>{const q=t-ca-.15-i*.045;e.style.display=q>0?'':'none';const yy=-260+q*q*900+q*950;e.style.transform=`translateY(${yy}px) rotateZ(${((i*53)%50)-25+q*((i%2)*90-45)}deg) rotateX(${q*120*(i%3-1)}deg)`}));
 const T=E(s.w,'tx','left:540px;top:800px;font-size:470px;z-index:9');T.innerHTML='<span class="l r"><span class=sh style="transform:translate(.04em,.07em)"></span>'+[9,8,7,6,5,4,3,2,1].map(k=>`<i style="transform:translateZ(${-k*7}px)"></i>`).join('')+'<b></b></span>';const P=T.querySelectorAll('.sh,i,b');
 on(s,t=>{const q=t-wv;T.style.display=q>0?'':'none';const e=at(4,14)+.05,k=cl(q/(e-wv));const v=Math.round(263*(1-(1-k)**2.2));P.forEach(x=>x.textContent=v);const h=Math.max(0,t-e);T.style.transform=`translate(-50%,-50%) scale(${(k<1?mix(.7,.94,k):1+.14*Math.exp(-7*h)*Math.cos(h*20))*(1+h*.02)}) rotateY(${Math.sin(t*2)*5}deg)`});
 text(s,'КОПИИ',540,1115,190,'wh',at(4,15)-.05,{z:9});
 sticker(s,'m109.jpg',330,1420,380,420,at(4,15)+.1,{rz:-7});sticker(s,'cry',745,1420,390,390,at(4,15)+.24,{raw:1});
},{punch:1});shakes.push([at(4,14)+.1,22]);
// ===== 11. официальной нет / App Store
const nt=at(5,5)-.05,as=at(5,6)-.05;
const s11=scene(cb,as+.3,'lake',.5,s=>{
 text(s,'официальной',540,520,136,'wh',cb+.04,{st:.022});text(s,'GTA 5',540,740,320,'r',at(5,1)-.03,{depth:9});text(s,'на айфон',540,960,160,'wh',at(5,3)-.03,{st:.022});
},{drop:1});blurAt.push([s11,nt-.05,20]);
const s11b=scene(nt-.05,as+.3,null,0,s=>{text(s,'нет.',540,820,400,'r',nt-.03,{fade:1,depth:12,drift:.05})});
const cc=at(6,0)-.05,no=at(5,10)-.02;
const s12=scene(as,cc+.3,'vice',.5,s=>{
 text(s,'увидел в',540,350,145,'wh',as+.03,{st:.022});text(s,'App Store?',540,510,158,'wh',at(5,8)-.03,{st:.022});
 box(s,620,620,140,60,`<div style="position:absolute;inset:0"><img style="position:absolute;inset:0"><div style="position:absolute;inset:0;background:#0003"></div><div style="position:absolute;left:0;right:0;top:205px;text-align:center;color:#fff;font-size:182px;letter-spacing:-.06em;text-shadow:0 10px 30px #000a">GTA 5</div></div>${gloss}`,t=>{const q=t-at(5,7)+.1;if(q<0)return;const k=oe(q/.8);return{x:540,y:1040,ry:mix(260,14,k)-q*6,rz:mix(70,-6,k),rx:6}},{z:4});const im=s.w.querySelector('.f img');on(s,t=>fr(im,'neon',t-as,.5));
 text(s,'это не она',540,1470,168,'r',no-.2,{z:12,depth:8,st:.025});
 sticker(s,'clown',540,1030,520,520,no+.08,{raw:1,z:11});
},{punch:1});shakes.push([no+.12,18]);
// ===== 13. финал
const rk=at(6,2)-.04;inv.push([cc-.02,5/30]);
const s13=scene(cc+5/30-.02,END+1,'dusk',.45,s=>{
 text(s,'фанат',540,420,190,'wh',cc+.1,{st:.02});text(s,'СМОГ',540,640,300,'r',at(6,1)-.03,{depth:9});sticker(s,'m083.jpg',540,1160,640,640,at(6,1)+.12,{rz:-4});
});blurAt.push([s13,rk,22]);
const ob=at(6,5)+.5;
const s14=scene(rk,END+1,null,0,s=>{
 text(s,'а Rockstar',540,420,165,'wh',rk+.02,{st:.022});text(s,'ПОЧЕМУ',540,660,200,'r',at(6,4)-.04,{fade:1,depth:10});text(s,'НЕТ?',540,890,330,'r',at(6,5)-.05,{fade:1,depth:11});
 sticker(s,'m129.jpg',540,1330,560,560,ob,{rz:4,z:12});
});shakes.push([ob+.08,16]);

window.EV={HIT:{d1,boom:at(0,9),c3,c4,c5,c6,c7,c8,hit,hit2:at(4,4),frz,c9,kill:at(4,6),ca,wv,full:at(4,14)+.05,cb,nt,as,no,cc,rk,ob},W,END};
window.seek=async f=>{const t=f;wait.length=0;
 for(const s of SC){const v=t>=s.t0-1e-6&&t<s.t1&&!(s.next&&t>=s.next);s.el.style.display=v?'':'none';if(!v)continue;const tt=s.o.freeze?Math.min(t,s.o.freeze):t,q=t-s.t0;
  if(s.clip){s.bg.style.display='';fr(s.bg,s.clip,tt-s.t0,s.rate)}else s.bg.style.display='none';
  let b=0;for(const[x,a,k]of blurAt)if(x===s)b=k*oe(cl((t-a)/.45));
  let tr=`scale(${1.1+Math.max(0,q)*.012})`;if(s.o.punch)tr=`scale(${mix(1.38,1.1,oe(q/.35))+q*.012})`;
  s.bg.style.transform=tr;s.w.style.transform=s.o.punch?`scale(${mix(1.25,1,oe(q/.35))})`:'';
  let y=0;if(s.o.drop)y=mix(-1920,0,io((q+.0)/.3));s.el.style.transform=`translateY(${y}px)`;s.el.style.filter=b>.3?`blur(${b}px) saturate(1.15) brightness(${mix(1,.82,b/22)})`:'';if(b>.3)s.el.style.transform+=` scale(${1+b*.004})`;
  for(const f of s.items)f(s.o.freeze&&f.length<2?t:t)}
 let X=0,Y=0;for(const[a,p]of shakes){const q=t-a;if(q>0&&q<.5){const e=p*Math.exp(-9*q);X+=Math.sin(q*95)*e;Y+=Math.cos(q*78)*e}}$('st').style.transform=`translate(${X}px,${Y}px) scale(${1+Math.max(Math.abs(X)/500,Math.abs(Y)/900)})`;
 let i1=0,i2=0;for(const[a,d]of inv){if(t>=a&&t<a+d)i1=1;if(t>=a+d&&t<a+2*d)i2=1}$('inv1').style.display=i1?'block':'none';$('inv2').style.display=i2?'block':'none';
 let F=0;for(const[a,p]of flash){const q=t-a;if(q>=0)F+=p*Math.exp(-q*16)}$('fl').style.opacity=F<.01?0:F;
 await Promise.all(wait)};
// предыдущая сцена исчезает, когда новая закрыла кадр целиком
const full=SC.filter(s=>s.clip);full.forEach((s,i)=>{const n=full[i+1];if(n)for(const x of SC)if(x.t0<n.t0&&x.t1>n.t0)x.next=Math.min(x.next||1e9,n.t0+(n.o.drop?.3:0))});
await document.fonts.load('40px M','ПривGTA');await Promise.all(wait);window.ready=1;
