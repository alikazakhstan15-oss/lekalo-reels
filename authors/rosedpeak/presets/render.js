// node render.js probe.html out.mp4  — детерминированный рендер 1080x1920@30, H.264+AAC
const {chromium}=require('playwright'),fs=require('fs'),os=require('os'),path=require('path'),{execFileSync:x}=require('child_process');
(async()=>{const[,,html,out]=process.argv,d=fs.mkdtempSync(path.join(os.tmpdir(),'rr-')),b=await chromium.launch();
const open=async()=>{const p=await b.newPage({viewport:{width:1080,height:1920}});await p.goto('file://'+path.resolve(html));await p.evaluate(()=>Promise.all([...document.fonts].map(f=>f.load())));return p};
const ps=await Promise.all([0,1,2,3].map(open)),ev=await ps[0].evaluate(()=>window.EV),N=Math.round(ev.end*30);
await Promise.all(ps.map(async(p,k)=>{for(let f=k;f<N;f+=4){await p.evaluate(f=>seek(f),f);await p.screenshot({path:`${d}/${String(f).padStart(5,'0')}.jpg`,type:'jpeg',quality:95})}}));await b.close();
// Звук: пик удара через 110 мс после старта движения (медиана по референсам)
const SR=44100,a=new Float32Array(N/30*SR|0),add=(t,len,fn)=>{for(let i=0;i<len*SR;i++){const j=(t*SR|0)+i;if(j>=0&&j<a.length)a[j]+=fn(i/SR)}};
for(const t of ev.lo){let y=0;add(t-.06,.17,q=>{y+=.18*(Math.random()*2-1-y);return y*.6*(q/.17)**2});add(t+.1,.35,q=>.75*Math.sin(2*Math.PI*(48*q+2.2*(1-Math.exp(-q*28))))*Math.exp(-q*11)*Math.min(1,q/.008))}
for(const t of ev.hi)add(t+.02,.05,q=>.28*Math.sin(2*Math.PI*2100*q)*Math.exp(-q*95));
const w=Buffer.alloc(44+a.length*2);w.write('RIFF');w.writeUInt32LE(36+a.length*2,4);w.write('WAVEfmt ',8);w.writeUInt32LE(16,16);w.writeUInt16LE(1,20);w.writeUInt16LE(1,22);w.writeUInt32LE(SR,24);w.writeUInt32LE(SR*2,28);w.writeUInt16LE(2,32);w.writeUInt16LE(16,34);w.write('data',36);w.writeUInt32LE(a.length*2,40);a.forEach((v,i)=>w.writeInt16LE(Math.max(-1,Math.min(1,v))*32000|0,44+i*2));fs.writeFileSync(d+'/a.wav',w);
x('ffmpeg',['-v','error','-y','-framerate','30','-i',d+'/%05d.jpg','-i',d+'/a.wav','-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-vf','scale=out_color_matrix=bt709:out_range=tv','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',out]);fs.rmSync(d,{recursive:true})})();
