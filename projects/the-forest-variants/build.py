# python3 build.py : собирает a/ b/ c/index.html из общих кусков (шрифты, экран Telegram) и трёх разных сцен
import re,os,json
H=os.path.dirname(os.path.abspath(__file__));v=open(H+'/../the-forest-v3/film/index.html').read()
css=v[v.index('.scr2,#p2 *'):v.index('</style>')];st=v[v.index('<div id=st2'):v.index('<div id=axe')]
st=st.replace('<div id=st2 class="a full" style="perspective:2400px">','<div id=st2>')
FONT='@font-face{font-family:MB;src:url(assets/fonts/004.ttf)}'+''.join(f'@font-face{{font-family:{n};src:url(assets/fonts/{f}-{l}{x}.woff2);unicode-range:{u}}}' for n,f,x in(('SX','sx',''),('CV','caveat','-700-normal')) for l,u in(('cyrillic','U+0400-04FF,U+2116'),('latin','U+0000-00FF,U+2000-206F')))
BASE=FONT+'''*{margin:0;box-sizing:border-box}body{width:1080px;height:1920px;overflow:hidden;background:#000}#root{position:relative;width:1080px;height:1920px;overflow:hidden;font-family:MB;color:#fff}.a{position:absolute}.full{position:absolute;inset:0}#st2{position:absolute;left:0;top:0;width:1080px;height:1920px}
.r{color:#f2161c;text-shadow:0 -2px 0 #ff7d78,1px 2px 0 #a80a10,2px 4px 0 #9c080e,3px 6px 0 #90070c,4px 8px 0 #84060a,5px 10px 0 #780509,6px 12px 0 #6c0407,7px 14px 0 #5c0305,10px 22px 26px #000b}
.w{color:#fff;text-shadow:0 -1px 0 #fff,1px 2px 0 #aeb4bd,2px 4px 0 #989fa9,3px 6px 0 #828a95,4px 8px 0 #69717c,7px 15px 20px #000c}'''
COMMON='''const tl=gsap.timeline({paused:true}),f=(e,a,b,t)=>tl.fromTo(e,a,{immediateRender:false,...b},t),s=(e,v,t)=>tl.set(e,v,t||0);
// экран Telegram: загрузка файла с t, профиль с p, снова канал и подписка в k
function TG(t,p,k){s(['#tap','#tap2','#rip','#b2','#dx','#dd','#rg'],{opacity:0},0);s('#pr',{x:412},0);
s(['#dx','#rg'],{opacity:1},t);s('#dl',{opacity:0},t);f('#rc',{strokeDashoffset:120},{strokeDashoffset:0,duration:.6,ease:'power1.inOut'},t);s(['#dx','#rg'],{opacity:0},t+.62);f('#dd',{opacity:0,scale:.4,transformOrigin:'50% 50%'},{opacity:1,scale:1,duration:.16,ease:'power3.out'},t+.62);
if(p){f('#tg',{x:0},{x:-120,duration:.28,ease:'power3.inOut'},p);f('#pr',{x:412},{x:0,duration:.28,ease:'power3.inOut'},p);f('#tap2',{opacity:0,scale:1.7},{opacity:1,scale:1,duration:.14,ease:'power3.out'},k-.34);f('#tap2',{opacity:1,scale:1},{opacity:0,scale:1.5,duration:.2,ease:'power2.out'},k-.16);f('#pr',{x:0},{x:412,duration:.28,ease:'power3.inOut'},k);f('#tg',{x:-120},{x:0,duration:.28,ease:'power3.inOut'},k)}
const q=k+.5;f('#tap',{opacity:0,scale:1.8},{opacity:1,scale:1,duration:.18,ease:'power3.out'},q);f('#tap',{opacity:1,scale:1},{opacity:0,scale:1.4,duration:.25,ease:'power2.out'},q+.24);f('#rip',{opacity:.35,scale:.2},{opacity:0,scale:5,duration:.5,ease:'power2.out'},q+.18);f('#b1',{opacity:1},{opacity:0,duration:.12},q+.28);f('#b2',{opacity:0},{opacity:1,duration:.16},q+.34)}
'''
VID=lambda id,src,t,d,x='',tr=1:f'<video id={id} class="clip full" src="assets/{src}.mp4" muted playsinline data-start={t} data-duration={d} data-track-index={tr} style="width:1080px;height:1920px;object-fit:cover;{x}"></video>'
def page(k,end,c,body,js):
    os.makedirs(f'{H}/{k}',exist_ok=True)
    open(f'{H}/{k}/index.html','w').write(f'''<!doctype html><html lang=ru><head><meta charset=utf-8><meta name=viewport content="width=1080,height=1920"><script src="assets/gsap.min.js"></script><style>
{BASE}
{css}{c}</style></head><body><div id=root data-composition-id=main data-start=0 data-duration={end} data-width=1080 data-height=1920 data-motion-blur="on">{body}</div>
<script>
{COMMON}{js}
window.__timelines=window.__timelines||{{}};window.__timelines.main=tl;
</script></body></html>''')
if __name__=='__main__':
    import sa,sb,sc
