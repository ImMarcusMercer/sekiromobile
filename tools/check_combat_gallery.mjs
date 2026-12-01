// Render only our local review artifact in a disposable headless Chrome profile.
// Uses Chrome's local DevTools API after the UI preview pipe was unavailable.
import fs from 'node:fs/promises';
import path from 'node:path';
const root=process.cwd();
const info=await fs.readFile(path.join(root,'asset_staging/combat_polish/chrome-cdp-review/DevToolsActivePort'),'utf8');
const port=info.split('\n')[0];
const page=await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`,{method:'PUT'})).json();
const ws=new WebSocket(page.webSocketDebuggerUrl);
await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
let serial=0;const pending=new Map();const handlers=new Map();
ws.onmessage=message=>{
 const event=JSON.parse(message.data);
 if(event.id){const [resolve,reject]=pending.get(event.id)||[];pending.delete(event.id);if(resolve){if(event.error)reject(Error(JSON.stringify(event.error)));else resolve(event.result);}}
 if(event.method&&handlers.has(event.method))handlers.get(event.method)(event.params);
};
function call(method,params={}){return new Promise((resolve,reject)=>{const id=++serial;pending.set(id,[resolve,reject]);ws.send(JSON.stringify({id,method,params}));});}
await call('Page.enable');
const receipts=[];
for(const [name,width,mobile] of [['desktop',1440,false],['mobile',390,true]]){
 await call('Emulation.setDeviceMetricsOverride',{width,height:1100,deviceScaleFactor:1,mobile});
 const loaded=new Promise(resolve=>handlers.set('Page.loadEventFired',resolve));
 await call('Page.navigate',{url:'http://127.0.0.1:8766/combat_polish_evidence/index.html'});await loaded;
 const layout=await call('Runtime.evaluate',{expression:'({width:innerWidth,scroll:document.documentElement.scrollWidth,columns:getComputedStyle(document.querySelector(".pair")).gridTemplateColumns,videos:document.querySelectorAll("video").length})',returnByValue:true});
 const metrics=layout.result.value;
 if(metrics.scroll>metrics.width)throw Error('Gallery horizontal overflow: '+JSON.stringify(metrics));
 if(name==='mobile')await call('Runtime.evaluate',{expression:'scrollTo(0,850)'});
 const screenshot=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
 await fs.writeFile(path.join(root,`docs/combat_polish_evidence/gallery-${name}.png`),Buffer.from(screenshot.data,'base64'));
 receipts.push({name,...metrics});
}
await fs.writeFile(path.join(root,'docs/combat_polish_evidence/gallery-layout.json'),JSON.stringify(receipts,null,2));
console.log('PASS isolated headless browser: '+JSON.stringify(receipts));
await call('Browser.close');ws.close();
