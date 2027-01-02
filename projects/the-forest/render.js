// AS=кадры OUT=папка node render.js still t1 t2…   |   AS=… FR=папка node render.js part A B (кадры 30к/с, 60 к/с, на переездах по 4 подкадра для размытия)
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path'),{spawn}=require('child_process');
const AS=process.env.AS,ty={'.js':'text/javascript','.html':'text/html','.jpg':'image/jpeg','.png':'image/png','.ttf':'font/ttf'};
const srv=http.createServer((q,r)=>{const u=decodeURI(q.url.split('?')[0]);if(u=='/counts'){return r.end('{}')}
 const f=u.startsWith('/as/')?path.join(AS,path.normalize(u.slice(3))):path.join(__dirname,path.normalize(u=='/'?'/index.html':u));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':ty[path.extname(f)]||'','cache-control':'max-age=999'});r.end(b)})});
(async()=>{await new Promise(k=>srv.listen(0,k));const B=await chromium.launch({args:['--force-gpu-mem-available-mb=6000']}),mode=process.argv[2];
 const open=async()=>{const p=await B.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log('C',m.text()));await p.goto('http://localhost:'+srv.address().port+'/');await p.waitForFunction('window.ready',null,{timeout:30000});return p};
 if(mode=='still'){const T=process.argv.slice(3).map(Number);let n=0;await Promise.all([0,1,2,3].map(async()=>{const p=await open();for(;;){const i=n++;if(i>=T.length)break;await p.evaluate(t=>seek(t),T[i]);await p.screenshot({path:`${process.env.OUT}/s_${String(i).padStart(2,'0')}.jpg`,type:'jpeg',quality:88})}}))}
 if(mode=='ev'){const p=await open();console.log(JSON.stringify(await p.evaluate('EV')))}
 if(mode=='part'){const a=+process.argv[3],b=+process.argv[4],p=await open();const ff=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-c:v','mjpeg','-r','240','-i','-','-vf','tmix=frames=4,select=eq(mod(n\\,4)\\,3),setpts=N/60/TB','-r','60','-c:v','libx264','-preset','veryfast','-crf','12','-pix_fmt','yuv420p',process.env.FR+`/p_${String(a).padStart(4,'0')}.mp4`],{stdio:['pipe','inherit','inherit']});
  const w=async s=>{if(!ff.stdin.write(s))await new Promise(k=>ff.stdin.once('drain',k))};
  for(let i=a;i<b;i++){const t=i/60,m=await p.evaluate(t=>blurry(t),t);let s;for(let j=0;j<4;j++){if(m||!j){await p.evaluate(([t,v])=>seek(t,v),[t+j/240*.75,t]);s=await p.screenshot({type:'jpeg',quality:92})}await w(s)}}ff.stdin.end();await new Promise(k=>ff.on('close',k))}
 await B.close();srv.close()})();
