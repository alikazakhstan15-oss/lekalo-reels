// node shoot.js <папка> <всего кадров> <часть> <частей> [подкадров] | node shoot.js <папка> at 0.5,1.2
const {chromium}=require('playwright');(async()=>{const[,,out,n,part,of,sub]=process.argv,b=await chromium.launch({args:['--allow-file-access-from-files']}),g=await b.newPage({viewport:{width:1080,height:1920}})
g.on('pageerror',e=>console.log('ERR',e.message,(e.stack||'').slice(0,300)));await g.goto('file://'+__dirname+'/index.html');await g.evaluate(()=>window.ready)
const shot=async(t,f)=>{await g.evaluate(t=>render(t),t);await g.screenshot({path:f,type:'jpeg',quality:93})}
if(n=='at')for(const t of part.split(','))await shot(+t,`${out}/t${t}.jpg`)
else{const S=+(sub||4);for(let i=Math.floor(n*part/of);i<Math.floor(n*(+part+1)/of);i++)for(let k=0;k<S;k++)await shot((i+k*.5/S)/30,`${out}/${String(i*S+k).padStart(5,'0')}.jpg`)}
await b.close()})()
