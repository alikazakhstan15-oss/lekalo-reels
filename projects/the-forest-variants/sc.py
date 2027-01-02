# C «Бит»: огромные буквы с игрой внутри, полосы и плитка под удары
from build import *
band=lambda i,v,w,t:f'<div class=band id=bd{i} style="top:{1920 if i else 0}px;height:{640 if i else 1920}px"><div class=bi>{VID("bv%d"%i,v,t,2.3-t,"inset:auto;left:0;top:50%;margin-top:-960px;height:1920px",i+1)}</div><div class=bw id=bw{i}>{w}</div></div>'
A=band(0,'v_forest','ЛЕС',0)+band(1,'v_saw2','ТОПОР',.55)+band(2,'v_attack2','КАННИБАЛЫ',1.1)
imgs=['g1','g2','g3','g4','g5','g6','g7','g8','g9'];wall=''.join(f'<div class=row id=w{r}>'+''.join(f'<div class=ph><img src="assets/{imgs[(r*4+q*2)%9]}.jpg"></div>' for q in range(7))+'</div>' for r in range(5))
strip=''.join(f'<div class=stp id=s{i} style="left:{i*216}px"><div class=full style="left:{-i*216}px;width:1080px">@V{i}@</div></div>' for i in range(5))
strip=re.sub(r'@V(\d)@',lambda m:VID('sa'+m[1],'v_saw',3.66,.58,tr=4+int(m[1]))+VID('sb'+m[1],'v_fence',4.24,.64,tr=4+int(m[1]))+VID('sc'+m[1],'v_run2',4.88,.95,tr=4+int(m[1])),strip)
mq=''.join(f'<div class=mq id=m{i}>{"GAMEHUNT "*6}</div>' for i in range(8))
body=f'''<div id=A class=full>{A}</div><div id=B class=full style="background:#e3131b;perspective:1600px"><div id=wall>{wall}</div><div class=big id=t1 style="top:610px;font-size:250px">И ВСЁ ЭТО</div><div class=big id=t2 style="top:850px;font-size:226px">НА ТЕЛЕФОНЕ</div></div>
<div id=C class=full>{strip}<div class="big k" id=k0>РУБИШЬ</div><div class="big k" id=k1>СТРОИШЬ</div><div class="big k" id=k2>БЕЖИШЬ</div></div>
<div id=D class=full style="isolation:isolate">{VID('dv','v_lily2',5.75,2.75,'filter:brightness(1.75) contrast(1.05);',9)}<div class=full id=mask><div class=big id=d0 style="top:390px;font-size:330px">ПОЛНЫЙ</div><div class=big id=d1 style="top:690px;font-size:470px">THE</div><div class=big id=d2 style="top:1075px;font-size:390px">FOREST</div></div><div class=full id=dr style="background:#e3131b"><div class=big id=d3 style="top:560px;font-size:330px">НА</div><div class=big id=d4 style="top:850px;font-size:330px">ANDROID</div></div></div>
<div id=F class=full style="background:#e3131b">{mq}<div class=full style="perspective:2400px">{st}</div><div class=big id=f0 style="top:250px;font-size:150px">ЗАБИРАЙ В ТЕЛЕГЕ</div><div class=big id=f1 style="top:110px;font-size:170px">ССЫЛКА</div><div class=big id=f2 style="top:250px;font-size:240px">В ПРОФИЛЕ</div></div><div id=fl class=full style="background:#fff"></div>'''
c='''.band{position:absolute;left:0;width:1080px;height:640px;overflow:hidden;background:#000}.bi{position:absolute;inset:0;overflow:hidden}.bw,.big{position:absolute;left:0;width:1080px;text-align:center;font-family:SX;font-weight:400;white-space:nowrap;line-height:.8;text-transform:uppercase;letter-spacing:-.01em}.bw{top:50%;margin-top:-185px;font-size:460px;text-shadow:0 14px 0 #e3131b,0 0 80px #000c}#bw2{font-size:238px;margin-top:-90px}
#wall{position:absolute;left:-900px;top:-500px;width:2900px;transform-style:preserve-3d}.row{display:flex;gap:44px;margin-bottom:44px}.ph{width:330px;height:640px;border-radius:44px;background:#08090a;padding:12px;flex:none;box-shadow:0 30px 50px #5a000099}.ph img{width:100%;height:100%;object-fit:cover;border-radius:34px}
#B .big{text-shadow:0 12px 0 #0006,0 0 60px #000a}.stp{position:absolute;top:0;width:217px;height:1920px;overflow:hidden}.k{top:750px;font-size:335px}#k1{font-size:296px;top:775px}#k0,#k1,#k2{text-shadow:0 14px 0 #e3131b,0 0 70px #000a}
#mask{background:#000;mix-blend-mode:multiply}#F .big{text-shadow:0 10px 0 #7d0408}.mq{position:relative;font-family:SX;font-size:330px;line-height:.78;white-space:nowrap;color:#c20d14;letter-spacing:-.01em}'''
js='''
const show=(e,a,b)=>{s(e,{autoAlpha:a<=0?1:0},0);if(a>0)s(e,{autoAlpha:1},a);if(b)s(e,{autoAlpha:0},b)};
show('#A',0,2.45);show('#B',2.08,3.66);show('#C',3.66,5.78);show('#D',5.78,8.5);show('#F',8.45);s('#B',{zIndex:0},0);s('#A',{zIndex:2},0);s('#C',{zIndex:3},0);s('#D',{zIndex:4},0);s('#F',{zIndex:5},0);s('#fl',{opacity:0,zIndex:9},0);
// 1: три полосы раскрываются на слова
f('#bd0',{height:1920},{height:1280,duration:.3,ease:'expo.out'},.56);f('#bd0',{height:1280},{height:640,duration:.3,ease:'expo.out'},1.13);f('#bd1',{top:1920},{top:1280,duration:.3,ease:'expo.out'},.56);f('#bd1',{top:1280},{top:640,duration:.3,ease:'expo.out'},1.13);f('#bd2',{top:1920},{top:1280,duration:.3,ease:'expo.out'},1.13);
f('#bw0',{scale:1.9},{scale:1.5,duration:.5,ease:'expo.out'},0);f('#bw0',{scale:1.5},{scale:1,duration:.4,ease:'expo.out'},.6);
[0,.6,1.17].forEach((t,i)=>{const b='#bd'+i;if(i)f('#bw'+i,{scale:2.2,x:i%2?500:-400},{scale:1,x:0,duration:.34,ease:'expo.out'},t);f(b+' .bi',{scale:1.35},{scale:1.05,duration:2.1-t,ease:'power2.out'},t);f(b,{x:0},{x:i%2?1100:-1100,duration:.3,ease:'power4.in'},2.08+i*.03)});
// 2: стена телефонов
f('#wall',{rotationX:48,rotationZ:-32,scale:1.5,y:-200},{rotationX:34,rotationZ:-20,scale:.86,y:0,duration:1.35,ease:'power3.out'},2.1);f('#wall',{rotationX:34,rotationZ:-20,scale:.86},{rotationX:0,rotationZ:0,scale:3.4,duration:.25,ease:'power3.in'},3.42);
for(let r=0;r<5;r++)f('#w'+r,{x:r%2?-420:260},{x:r%2?260:-420,duration:1.6,ease:'none'},2.08);
f('#t1',{yPercent:60,opacity:0,scale:1.4},{yPercent:0,opacity:1,scale:1,duration:.22,ease:'expo.out'},2.18);f('#t2',{scale:2.6,opacity:0},{scale:1,opacity:1,duration:.26,ease:'expo.out'},2.68);s(['#t1','#t2'],{opacity:0},0);f('#t1',{x:0},{x:-1200,duration:.2,ease:'power3.in'},3.46);f('#t2',{x:0},{x:1200,duration:.2,ease:'power3.in'},3.46);
// 3: пять вертикальных полос со сдвигом
[3.66,4.24,4.88].forEach((t,i)=>{const e=i==2?5.78:[4.24,4.88][i];for(let k=0;k<5;k++)f('#s'+k,{y:(k%2?1:-1)*(900-k*60)},{y:0,duration:.34,ease:'expo.out'},t+(i==1?(4-k):k)*.018);
 for(let k=0;k<5;k++)f('#s'+k+' > div',{scale:1.34},{scale:1.1,duration:e-t-.01,ease:'power2.out'},t);s('#k'+i,{opacity:0},0);s('#k'+i,{opacity:1},t);s('#k'+i,{opacity:0},e);f('#k'+i,{scaleY:2.6,scaleX:1.5,skewX:i==2?-28:0,x:i==2?-700:0},{scaleY:1,scaleX:1,skewX:i==2?-10:0,x:0,duration:.3,ease:'expo.out'},t);f('#k'+i,{scale:1},{scale:1.08,duration:e-t-.31,ease:'none'},t+.3)});
for(let k=0;k<5;k++)f('#s'+k,{y:0},{y:k%2?1950:-1950,duration:.26,ease:'power4.in'},5.52);
// 4: игра внутри букв
f('#mask',{scale:9,transformOrigin:'50% 47%'},{scale:1,duration:.55,ease:'expo.out'},5.78);f('#mask',{scale:1},{scale:1.1,duration:1.05,ease:'none'},6.33);f('#d0',{x:-900},{x:0,duration:.35,ease:'expo.out'},5.8);f('#d1',{x:900},{x:0,duration:.35,ease:'expo.out'},6.1);f('#d2',{y:900},{y:0,duration:.4,ease:'expo.out'},6.4);
s('#dr',{clipPath:'circle(0% at 50% 50%)'},0);f('#dr',{clipPath:'circle(0% at 50% 50%)'},{clipPath:'circle(120% at 50% 50%)',duration:.3,ease:'power2.in'},7.2);f('#d3',{scale:0},{scale:1,duration:.24,ease:'back.out(1.6)'},7.4);f('#d4',{scaleX:0,scaleY:1.7},{scaleX:1,scaleY:1,duration:.3,ease:'back.out(1.5)'},7.58);f(['#d3','#d4'],{rotation:0},{rotation:-4,duration:.6,ease:'power2.out'},7.9);f(['#d3','#d4'],{y:0},{y:-1500,duration:.22,ease:'power3.in',stagger:.03},8.28);
// 5: телефон на бегущем GAMEHUNT
for(let i=0;i<8;i++)f('#m'+i,{x:i%2?-1300:-200},{x:i%2?-200:-1300,duration:3.95,ease:'none'},8.45);
f('#p2',{y:1700,rotationY:-220,rotation:-20},{y:0,rotationY:0,rotation:-3,duration:.75,ease:'expo.out'},8.5);f('#p2',{rotation:-3,rotationY:0},{rotation:3,rotationY:-8,duration:2.9,ease:'sine.inOut'},9.25);
s(['#f0','#f1','#f2'],{opacity:0},0);f('#f0',{opacity:0,scale:1.8},{opacity:1,scale:1,duration:.24,ease:'expo.out'},8.5);f('#f0',{opacity:1,x:0},{opacity:0,x:-900,duration:.16,ease:'power3.in'},9.98);f('#f1',{opacity:0,x:900},{opacity:1,x:0,duration:.26,ease:'expo.out'},10.12);f('#f2',{opacity:0,scale:2.2},{opacity:1,scale:1,duration:.26,ease:'expo.out'},10.5);
TG(9.15,10.1,10.95);
[.6,1.17,2.68,3.66,4.24,4.88,6.4].forEach(t=>f('#fl',{opacity:.5},{opacity:0,duration:.1},t));
'''
page('c',12.4,c,body,js)
