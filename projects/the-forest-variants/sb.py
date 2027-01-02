# B «Как выжить»: бумажная книжка-раскладушка, фигуры встают со страницы, камера едет вдоль
from build import *
import random;R=random.Random(4);G=1400 # линия пола
pops=[];n=[0]
def pop(x,z,w,h,html,t,cls='',d=.5):
    i=n[0];n[0]+=1;pops.append([i,t,d]);return f'<div class=pw style="left:{x-w/2}px;top:{G-h}px;width:{w}px;height:{h}px;transform:translateZ({z}px)"><div class=sh id=q{i}></div><div class="pi {cls}" id=p_{i}>{html}</div></div>'
img=lambda n:f'<img src="assets/p_{n}.png" style="width:100%;display:block">'
def tree(w,h,c):
    s=''.join(f'<path d="M{w/2} {h*(.02+.2*k)} L{w*(.5+.19+.09*k)} {h*(.34+.18*k)} H{w*(.5-.19-.09*k)}Z" fill="{c[k%2]}" stroke="#fbf6ea" stroke-width=9 stroke-linejoin=round />' for k in(3,2,1,0))
    return f'<svg width={w} height={h} style="display:block;overflow:visible"><rect x={w*.45} y={h*.8} width={w*.1} height={h*.2} fill="#7a4a2b" stroke="#fbf6ea" stroke-width=7 />{s}</svg>'
g=[('#2f6b4f','#3b7f5d'),('#24563f','#2f6b4f'),('#4a9470','#3b7f5d')]
def forest(x0,t,k=7,w=1700):return ''.join(pop(x0-w/2+w*(j+.5)/k+R.uniform(-50,50),-R.uniform(420,760),(W:=R.uniform(300,420)),W*R.uniform(1.9,2.4),tree(W,W*2.1,g[j%3]),t+j*.035) for j in range(k))
def fence(w,h,k):return f'<svg width={w} height={h} style="overflow:visible">'+''.join(f'<path d="M{i*w/k+4} {h} V{h*.24+(i*37%40)} L{(i+.5)*w/k} {(i*37%40)} L{(i+1)*w/k-4} {h*.24+(i*37%40)} V{h}Z" fill="{["#9b6236","#b0733f","#8a552d"][i%3]}" stroke="#fbf6ea" stroke-width=8 stroke-linejoin=round />' for i in range(k))+'</svg>'
house='<svg width=620 height=640 style="overflow:visible" stroke="#fbf6ea" stroke-width=10 stroke-linejoin=round>'+''.join(f'<rect x=60 y={270+i*62} width=500 height=62 rx=31 fill="{["#b0733f","#9b6236"][i%2]}"/>' for i in range(6))+'<path d="M310 10 640 290H-20Z" fill="#c8321f"/><path d="M310 75 500 240H120Z" fill="#a82615" stroke="none"/><path d="M250 640V440h120v200Z" fill="#40240f"/><circle cx=310 cy=190 r=38 fill="#ffd25c"/></svg>'
grave='<svg width=560 height=640 style="overflow:visible"><path d="M40 640V240a240 240 0 0 1 480 0V640Z" fill="#8f97a3" stroke="#fbf6ea" stroke-width=12 /><path d="M80 640V245a200 200 0 0 1 400 0V640Z" fill="#a5adb8"/><g font-family=MB text-anchor=middle fill="#3b424d"><text x=280 y=245 font-size=62>КОТЯ</text><text x=280 y=330 font-size=38>играл</text><text x=280 y=385 font-size=46>5 МИНУТ</text></g></svg>'
stick=lambda n,w:f'<div style="position:absolute;left:50%;margin-left:-16px;bottom:0;width:32px;height:330px;background:linear-gradient(90deg,#c99a5b,#eac68c 50%,#b98646);border-radius:16px 16px 0 0"></div><div style="position:absolute;left:0;bottom:230px;width:{w}px">{img(n)}</div>'
phone='<div style="position:absolute;left:0;top:0;width:520px;height:250px;border-radius:38px;background:#111;border:9px solid #fbf6ea;overflow:hidden"><img src="assets/post.jpg" style="width:100%;height:100%;object-fit:cover"></div>'
X=[540,2240,3940,5640,7700,9400]
w=forest(X[0],.0)+pop(X[0],40,600,900,f'<div style="position:absolute;left:0;bottom:120px;width:600px">{img("kit")}</div><div style="position:absolute;left:40px;bottom:0;width:520px;height:250px">{phone}</div>',.12)
w+=forest(X[1],2.25)+pop(X[1]-60,-160,620,640,house,3.02,'',.55)+pop(X[1]+300,60,360,500,stick('saw',360),2.5)+pop(X[1]-270,160,350,430,stick('kit',350),2.62)
w+=forest(X[2],4.2)+pop(X[2]-270,-120,400,760,stick('mut',400),4.75)+pop(X[2]+270,-60,470,760,stick('spider',470),5.05)+pop(X[2]-20,60,480,620,stick('man',480),5.35)+pop(X[2]+20,230,980,230,fence(980,230,11),4.3)
w+=forest(X[3],6.3,6)+forest(X[3]+1300,6.7,6)+pop(X[4],60,560,640,grave,8.55,'',.55)+forest(X[4]+150,8.3,5,1400)+pop(X[4]-360,170,260,300,tree(260,300,('#6d7b52','#7d8c5f')),8.7)+pop(X[4]+380,200,300,240,img('dog'),9.0)
w+=forest(X[5],10.0)
run=f'<div id=run1 class=pw style="left:590px;top:{G-760}px;width:430px;height:700px"><div id=r1 class=pi>{stick("kit",430)}</div></div><div id=run2 class=pw style="left:60px;top:{G-860}px;width:560px;height:860px"><div id=r2 class=pi>{stick("can",560)}</div></div><div id=run3 class=pw style="left:-230px;top:{G-850}px;width:520px;height:850px"><div id=r3 class=pi>{stick("spider",520)}</div></div>'
bush=lambda w,c:f'<svg width={w} height={w*.55} style="overflow:visible"><path d="M0 {w*.55} C{-w*.05} {w*.2} {w*.2} {w*.1} {w*.3} {w*.22} C{w*.35} {-w*.05} {w*.68} {-w*.05} {w*.72} {w*.2} C{w*.9} {w*.1} {w*1.05} {w*.3} {w} {w*.55}Z" fill="{c}" stroke="#fbf6ea" stroke-width=9 /></svg>'
for k,x0 in enumerate(X):
    for dx,bw in((-470,420),(-60,230)) if k==4 else ((-470,420),(430,360),(40,230)) if k!=5 else((-520,360),(470,360)):
        w+=pop(x0+dx,R.uniform(330,400),bw,bw*.55,bush(bw,R.choice(['#3b7f5d','#5fa37f','#c8663a','#e0a83f'])),[.25,2.5,4.5,6.7,8.5,10.1][k]+R.uniform(0,.2))
folds=''.join(f'<i class=fold style="left:{x-850}px"></i>' for x in X)
cap=[('t0','r',180,128,'КАК ВЫЖИТЬ'),('t1','w',330,96,'в The Forest'),('t2','w',440,82,'на телефоне')]
tag=lambda i,a,b,fs:f'<div class=tag id=g{i}><div class=rp></div><div class=rp style="left:620px"></div><div class=st>ШАГ {i}</div><div class=tt style="font-size:{fs}px">{b}</div></div>'
eyes=''.join(f'<div class=ey style="left:{x}px;top:{y}px;transform:scale({k})"><i></i><i></i></div>' for x,y,k in((30,820,1),(930,980,1.1),(60,1180,.8),(950,690,.7),(20,1480,1.2),(925,1400,.9)))
body=f'''<div id=sky class=full></div><div id=sun class=a></div><div id=stage class=full><div id=tilt class=full><div id=cam class=full><div id=floor>{folds}</div>{w}<div id=tgw class=a style="left:{X[5]-540}px;top:0;width:1080px;height:1920px;transform-origin:50% 1860px">{st}</div></div>{run}</div></div>
<div class=full style="background:url(assets/paper.png);mix-blend-mode:multiply;opacity:.55"></div><div id=night class=full></div>{eyes}<div class=full style="perspective:1900px"><div id=tgw class=full style="transform-origin:50% 1860px">{st}</div></div>
'''+''.join(f'<div class="ttl {c}" id={i} style="top:{y}px;font-size:{z}px">{t}</div>' for i,c,y,z,t in cap)+tag(1,'','построй дом',118)+tag(2,'','познакомься с соседями',80)+tag(3,'','БЕГИ!',170)+tag(4,'','поздно…',150)+'''<div class="ttl w" id=e0 style="top:205px;font-size:96px">ПОРТ В ТЕЛЕГЕ</div><div class="ttl r" id=e1 style="top:305px;font-size:148px">GAMEHUNT</div><div class="ttl w" id=e2 style="top:205px;font-size:108px">ССЫЛКА</div><div class="ttl r" id=e3 style="top:312px;font-size:136px">В ПРОФИЛЕ</div>'''
c='''#stage{perspective:1900px;perspective-origin:50% 38%}#tilt,#cam{transform-style:preserve-3d}#tilt{transform-origin:540px 1400px}#floor{position:absolute;left:-1200px;top:1400px;width:13000px;height:3000px;margin-top:-1500px;transform:rotateX(90deg);background:url(assets/paper.png),#f0e2c4;background-blend-mode:multiply}.fold{position:absolute;top:0;width:0;height:3000px;border-left:6px dashed #c9b48c}
.pw{position:absolute;transform-style:preserve-3d}.pi{position:absolute;inset:0;transform-origin:50% 100%}.pi>svg{position:absolute;left:0;bottom:0}.sh{position:absolute;left:4%;right:4%;bottom:0;height:150px;transform-origin:50% 100%;transform:rotateX(-90deg);background:radial-gradient(closest-side,#5b432266,#5b432200)}
#sky{background:linear-gradient(#8fd0c0,#d9ecd0 70%)}#sun{left:760px;top:520px;width:220px;height:220px;border-radius:50%;background:#ffd25c;border:12px solid #fbf6ea;box-shadow:0 14px 24px #4a382255}#night{background:radial-gradient(60% 45% at 50% 55%,#0b1338aa,#040718f5)}
.ey{position:absolute;width:120px;height:46px;opacity:0}.ey i{position:absolute;left:0;top:0;width:46px;height:46px;border-radius:50%;background:radial-gradient(circle at 55% 50%,#111 0 24%,#ffd83a 28%);box-shadow:0 0 30px #ffb400}.ey i+i{left:66px}
.ttl{position:absolute;left:0;width:1080px;text-align:center;line-height:1;white-space:nowrap;letter-spacing:-.045em}
.tag{position:absolute;left:190px;top:210px;width:700px;height:330px;transform-origin:50% -400px;background:url(assets/paper.png),#fbf3df;background-blend-mode:multiply;border-radius:10px;box-shadow:0 22px 34px #2a1c0a66;color:#2b211a;text-align:center}.rp{position:absolute;left:70px;top:-500px;width:7px;height:515px;background:#a8814d}.st{position:absolute;left:215px;top:28px;width:270px;line-height:92px;font-size:64px;background:#e3131b;color:#fff;border-radius:12px;letter-spacing:-.03em;transform:rotate(-3deg);box-shadow:0 6px 0 #8f0a0f}.tt{position:absolute;left:0;right:0;top:142px;line-height:150px;font-family:CV;white-space:nowrap}'''
js='const PP='+json.dumps(pops)+''';
// фигуры встают со страницы
PP.forEach(([i,t,d])=>{const e='#p_'+i,q='#q'+i;s(e,{rotationX:-92,opacity:0},0);s(q,{opacity:0},0);s(e,{opacity:1},t);f(e,{rotationX:-92},{rotationX:0,duration:d,ease:'back.out(1.9)'},t);f(q,{opacity:0},{opacity:1,duration:d*.6},t)});
// камера едет вдоль книги
const cx=[0,-1700,-3400,-5100,-7160,-8860];const pan=(a,b,t,d,e='power3.inOut')=>f('#cam',{x:a},{x:b,duration:d,ease:e},t);
f('#tilt',{rotationX:-62,scale:.8,y:120},{rotationX:-13,scale:1,y:0,duration:.75,ease:'power3.out'},0);s('#cam',{x:0},0);f('#cam',{x:0},{x:-60,duration:1.1,ease:'none'},.9);pan(-60,-1700,2.0,.6);pan(-1700,-1760,2.6,1.3,'none');pan(-1760,-3400,4.0,.62);pan(-3400,-3460,4.62,1.68,'none');pan(-3460,-5100,6.3,.5,'power2.in');pan(-5100,-6500,6.8,1.15,'none');pan(-6500,-7160,7.95,.6,'power3.out');pan(-7160,-7210,8.55,1.3,'none');pan(-7210,-8860,9.85,.6);
f('#tilt',{rotationX:-13},{rotationX:-20,duration:.4,ease:'sine.inOut'},6.3);f('#tilt',{rotationX:-20},{rotationX:-10,duration:.6,ease:'power2.out'},7.95);f('#tilt',{rotationX:-10},{rotationX:-5,duration:.5},9.9);
// погоня: куклы на палочках скачут
[['#run1','#r1',170,0],['#run2','#r2',20,.09],['#run3','#r3',-160,.16]].forEach(([w,r,z,o])=>{s(w,{opacity:0,z,x:-1300},0);s(w,{opacity:1},6.3);f(w,{x:-1300},{x:-40,duration:.5,ease:'power3.out'},6.38+o);f(w,{x:-40},{x:30,duration:.95,ease:'sine.inOut'},6.89+o);f(w,{x:30},{x:1500,duration:.42,ease:'power2.in'},7.86+o);s(w,{opacity:0},8.55);for(let i=0;i<7;i++){const t=6.38+i*.26+o*.5;f(r,{y:0,rotation:i%2?-9:9},{y:-95,rotation:0,duration:.13,ease:'power2.out'},t);f(r,{y:-95,rotation:0},{y:0,rotation:i%2?9:-9,duration:.125,ease:'power2.in'},t+.13)}});
// подписи
const pt=(e,a,b)=>{s(e,{opacity:0},0);f(e,{opacity:0,scale:1.7},{opacity:1,scale:1,duration:.24,ease:'back.out(1.5)'},a);if(b)f(e,{y:0,opacity:1},{y:-420,opacity:0,duration:.22,ease:'power3.in'},b)};
s('#t0',{opacity:1},0);f('#t0',{scale:1.5},{scale:1,duration:.35,ease:'back.out(1.5)'},0);f('#t0',{y:0,opacity:1},{y:-420,opacity:0,duration:.22,ease:'power3.in'},1.95);pt('#t1',.55,1.97);pt('#t2',1.2,2.0);
[[1,2.27,4.0],[2,4.3,6.35],[3,6.6,8.15],[4,8.42,9.9]].forEach(([i,a,b])=>{const e='#g'+i;s(e,{y:-900},0);f(e,{y:-900,rotation:10},{y:0,rotation:-3,duration:.38,ease:'back.out(1.3)'},a-.05);f(e,{rotation:-3},{rotation:2,duration:.45,ease:'sine.inOut'},a+.33);f(e,{rotation:2},{rotation:-.5,duration:.5,ease:'sine.inOut'},a+.78);f(e,{y:0},{y:-900,duration:.24,ease:'power3.in'},b)});
[[1,3.05],[2,5.02],[3,7.38],[4,9.45]].forEach(([i,t])=>{const e='#g'+i+' .tt';s(e,{clipPath:'inset(0% 100% 0% 0%)'},0);f(e,{clipPath:'inset(0% 100% 0% 0%)'},{clipPath:'inset(0% 0% 0% 0%)',duration:i==2?.55:.26,ease:'power2.out'},t-.04)});
// небо
f('#sky',{filter:'hue-rotate(0deg) saturate(1)'},{filter:'hue-rotate(-130deg) saturate(2.1)',duration:.3},6.4);f('#sky',{filter:'hue-rotate(-130deg) saturate(2.1)'},{filter:'hue-rotate(0deg) saturate(1)',duration:.4},9.9);f('#sun',{y:0},{y:900,duration:.5,ease:'power2.in'},8.1);f('#sun',{y:900},{y:0,duration:.6,ease:'back.out(1.3)'},10.0);
s('#night',{opacity:0},0);f('#night',{opacity:0},{opacity:.62,duration:.35},8.3);f('#night',{opacity:.62},{opacity:0,duration:.35},9.95);f('#night',{opacity:0},{opacity:.95,duration:.07},13.36);[...document.querySelectorAll('.ey')].forEach((e,i)=>{const t=13.5+i*.13;s(e,{opacity:1},t);f(e,{scaleY:0},{scaleY:1,duration:.12},t);f(e,{scaleY:1},{scaleY:.05,duration:.06},14.5+i*.05);f(e,{scaleY:.05},{scaleY:1,duration:.08},14.57+i*.05)});
// телефон встаёт со страницы
s('#tgw',{rotationX:-92,opacity:0},0);s('#tgw',{opacity:1},10.15);f('#tgw',{rotationX:-92},{rotationX:0,duration:.6,ease:'back.out(1.4)'},10.15);f('#p2',{rotation:-2,rotationY:6},{rotation:2,rotationY:-6,duration:4.9,ease:'sine.inOut'},10.7);
TG(11.0,11.9,12.75);pt('#e0',10.27,11.95);pt('#e1',11.3,11.98);pt('#e2',12.02,0);pt('#e3',12.45,0);
'''
page('b',15.7,c,body,js)
