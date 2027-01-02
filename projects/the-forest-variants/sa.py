# A «Глубже»: один непрерывный пролёт, семь миров один в другом
from build import *
lv=['<img class=full src="assets/eye.jpg" style="width:1080px;height:1920px">',
 '<div class=ov style="background:radial-gradient(60% 45% at 50% 47%,#2c4a66,#0a121c 70%,#04070b)"></div><div class=a style="left:270px;top:360px;width:540px;height:1080px;border-radius:70px;background:linear-gradient(100deg,#7a8087,#1c1f22 7%,#0d0f11 93%,#868d94);box-shadow:0 0 160px 30px #7fb6d64d,0 60px 120px #000"></div><div class=a style="left:281px;top:371px;width:518px;height:1058px;border-radius:60px;background:#000"></div><img src="assets/forest0.jpg" class=a style="left:288px;top:452px;width:504px;height:896px">',
 VID('v2','v_forest',1.55,3.1),'<div class=ov>'+VID('v3','v_fence',3.3,2.4)+'</div>','<div class=ov>'+VID('v4','v_mut',5.05,2.0,tr=2)+VID('v4b','v_attack',7.05,1.0,tr=2)+'</div>','<div class=ov>'+VID('v5b','v_back',7.0,3.7,tr=4)+'</div><div class=full style="transform:scale(.72);mix-blend-mode:lighten">'+VID('v5','v_logo',7.0,2.6,tr=3)+'<img class=full id=lg src="assets/logo.jpg" style="width:1080px;height:1920px"></div>',
 '<div class=ov style="background:radial-gradient(70% 50% at 50% 55%,#1e4e70,#0a1826 65%,#050a10)"></div><div class=full style="perspective:2400px">'+st+'</div>']
body=''.join(f'<div class="full lv" id=l{i}>{h if i in(0,2) else "<div class=mk><div class=in>"+h+"</div></div>"}</div>' for i,h in enumerate(lv))+'<div class=full style="background:radial-gradient(75% 60% at 50% 50%,#0000 60%,#000a)"></div><div id=cap></div>'
c='.lv{transform-origin:0 0}.c{position:absolute;left:0;width:1080px;text-align:center;white-space:nowrap;line-height:1;letter-spacing:-.045em;transform-origin:50% 50%}'
js='''
const T=14.1,E=(a,b,x)=>Math.max(0,Math.min(1,(x-a)/(b-a))),sm=x=>x*x*(3-2*x);
// глубина полёта: плавная кривая без остановок (монотонный кубический сплайн)
const Kx=[0,.8,1.6,2.75,3.4,4.05,4.62,5.45,6.3,7.35,7.95,9.75,10.55,14.1],Ky=[0,.16,1,1.14,2,2.16,3,3.16,4,4.2,5,5.14,6,6];
const n=Kx.length,dd=[],mm=[];for(let i=0;i<n-1;i++)dd[i]=(Ky[i+1]-Ky[i])/(Kx[i+1]-Kx[i]);mm[0]=dd[0];mm[n-1]=0;for(let i=1;i<n-1;i++)mm[i]=dd[i-1]*dd[i]<=0?0:2*dd[i-1]*dd[i]/(dd[i-1]+dd[i]);
const Z=t=>{t=Math.max(0,Math.min(T,t));let i=0;while(i<n-2&&t>Kx[i+1])i++;const h=Kx[i+1]-Kx[i],u=(t-Kx[i])/h;return (2*u**3-3*u*u+1)*Ky[i]+(u**3-2*u*u+u)*h*mm[i]+(-2*u**3+3*u*u)*Ky[i+1]+(u**3-u*u)*h*mm[i+1]};
// окно в следующий мир: центр, масштаб, поворот
const W=[[752,838,.1,-14],[540,900,.46667,0],[545,690,.2,10],[470,560,.2,-12],[550,1020,.16,14],[LOGOX,LOGOY,.065,-10]];
// мир j в координатах экрана: подобие z' = c + k·e^(iφ)(z−c)
const pos=(j,t)=>{const z=Z(t),i=Math.min(5,Math.floor(z)),u=z-i;if(j<i||j>i+1)return{o:0,k:1,r:0,x:0,y:0,m:400};
 const [fx,fy,sc,rt]=W[i],ph=rt*Math.PI/180,a=sc*Math.cos(ph),b=sc*Math.sin(ph),O=[540,960];
 // неподвижная точка: c = f + S(c−O) → (1−S)c = f − S·O
 const px=fx-(a*O[0]-b*O[1]),py=fy-(b*O[0]+a*O[1]),A=1-a,B=-b,D=A*A+B*B,cx=(A*px+B*py)/D,cy=(A*py-B*px)/D;
 const e=j===i?-u:1-u,k=Math.pow(sc,e),q=ph*e;const X=cx-k*(Math.cos(q)*cx-Math.sin(q)*cy),Y=cy-k*(Math.sin(q)*cx+Math.cos(q)*cy);
 return{o:j===i?1:(j===2?1:sm(E(.03,.3,u))),k,r:q*180/Math.PI,x:X,y:Y,m:j===i?400:u<.84?100:100+300*E(.84,.99,u)}};
for(let j=0;j<7;j++){const e='#l'+j,g=(p,a,b,fn)=>f(e,{[p]:a},{[p]:b,duration:T,ease:q=>fn(pos(j,q*T))},0);
 g('scale',0,1,p=>p.k);g('rotation',0,1,p=>p.r);g('x',0,1,p=>p.x);g('y',0,1,p=>p.y);g('opacity',0,1,p=>p.o);if(j!==2&&j!==0)g('--m',0,1,p=>p.m)}
s('#lg',{opacity:0},0);s('#lg',{opacity:1},9.5);s('#p2',{x:0,rotationY:-16,rotationX:6},0);f('#p2',{rotationY:-16,rotationX:6},{rotationY:5,rotationX:0,duration:2.4,ease:'power2.out'},9.8);f('#p2',{rotationY:5},{rotationY:-3,duration:1.8,ease:'sine.inOut'},12.25);
TG(10.95,11.72,12.5);
// подписи вылетают из глубины и пролетают сквозь камеру
const C=[[.06,1.15,1290,92,'w','СМОТРИ'],[.46,1.15,1400,102,'r','ВНИМАТЕЛЬНО'],[1.62,2.72,1500,150,'r','ТЕЛЕФОН'],[2.93,3.9,1290,100,'w','В ТЕЛЕФОНЕ'],[3.48,4.1,1400,240,'r','ЛЕС'],[4.22,4.9,1290,100,'w','В ЛЕСУ'],[4.6,5.4,1400,200,'r','ЗАБОР'],[5.58,6.3,1290,110,'w','ЗА ЗАБОРОМ'],[6.42,7.6,1290,150,'w','УЖЕ'],[6.7,7.6,1440,230,'r','НЕ ТЫ'],[8.7,9.75,1290,124,'r','НА ANDROID'],[9.89,10.5,1000,104,'w','ХОЧЕШЬ'],[10.25,10.6,1120,180,'r','ВНУТРЬ?'],[10.64,11.78,225,100,'w','ПОРТ В МОЁМ'],[11.2,11.78,318,140,'r','ТЕЛЕГЕ'],[11.84,14.2,222,108,'w','ССЫЛКА'],[12.2,14.2,318,132,'r','В ПРОФИЛЕ']];
const box=document.getElementById('cap');C.forEach(([a,b,y,z,c,w],i)=>{const d=document.createElement('div');d.className='c '+c;d.id='c'+i;d.textContent=w;d.style.cssText=`top:${y}px;font-size:${z}px`;box.append(d);const e='#c'+i;s(e,{opacity:0},0);f(e,{opacity:0,scale:.25},{opacity:1,scale:1,duration:.26,ease:'back.out(1.5)'},a-.05);if(b-a>.4)f(e,{scale:1},{scale:1.07,duration:Math.max(.05,b-a-.4),ease:'none'},a+.22);if(b<14)f(e,{opacity:1,scale:1.07},{opacity:0,scale:3.2,duration:.24,ease:'power2.in'},b-.12)});
'''.replace('LOGOX','412').replace('LOGOY','974')
c+='.in{position:absolute;left:216px;top:384px;width:1080px;height:1920px}.lv{--m:400}.mk{position:absolute;left:-216px;top:-384px;width:1512px;height:2688px;-webkit-mask-image:radial-gradient(ellipse 756px 1344px at 50% 50%,#000 calc(var(--m)*.5%),#0000 calc(var(--m)*1%))}.ov{position:absolute;left:-216px;top:-384px;width:1512px;height:2688px}.ov video{width:1512px!important;height:2688px!important}'
page('a',14.1,c,body,js)
