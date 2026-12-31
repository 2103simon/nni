import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import https from 'node:https';
import http from 'node:http';
import net from 'node:net';
import { execFileSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { setTimeout as sleep } from 'node:timers/promises';
const require=createRequire(import.meta.url),cwd=process.cwd();
const common=n=>require(path.join(cwd,'dist/common',n+'.js'));
const {loadOwnedKubernetesConfig:load}=common('httpKubernetesConfigCandidate');
const {HttpOperationBudget}=common('httpOperationBudget');
const {createExecCredentialProvider}=common('httpKubernetesExecCredential');
const {createKubernetesReusableBinding:createBinding}=common('httpKubernetesReusableBindingCandidate');
const {TransportResourceGate}=common('httpResourceGate');
const {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,'dist/common/httpKubernetesClientMigrationCandidate.js'));
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'integrated-kube-'));
const results=[],wire=[];
const checks=(label,fn)=>{fn();results.push(label);};
const token='fixture-raw-token';
const invalid=e=>e?.name==='HttpBudgetError'&&e?.code==='invalid';
function cert(name){
 const key=path.join(tmp,name+'.key'),crt=path.join(tmp,name+'.crt');
 execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',key,'-out',crt],{stdio:'ignore'});
 return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,'utf8')};
}
function write(file,value){fs.writeFileSync(file,typeof value==='string'?value:JSON.stringify(value),{mode:0o600});}
const home=path.join(tmp,'home'),a=path.join(tmp,'a'),b=path.join(tmp,'b');
for(const d of [home,path.join(home,'.kube'),a,b])fs.mkdirSync(d);
const kube=(cluster,user,namespace='fixture-ns')=>({apiVersion:'v1',kind:'Config','current-context':'selected',clusters:[{name:'cluster',cluster}],users:[{name:'user',user}],contexts:[{name:'selected',context:{cluster:'cluster',user:'user',namespace}}]});
const context=c=>c.getContexts()[0];
const endpoint='https://127.0.0.1:9443';
const defaultFile=path.join(home,'.kube','config'),fileA=path.join(a,'config'),fileB=path.join(b,'config');
const routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];
const listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});
async function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}
const helper=path.join(a,'credential helper.cjs'),count=path.join(a,'counter');
write(helper,`const fs=require('node:fs');
const [counter,mode,literal]=process.argv.slice(2);
const info=JSON.parse(process.env.KUBERNETES_EXEC_INFO);
if(literal!=='spaces ; $()' || process.env.FIXTURE_EXEC_ENV!=='fixture value' || info.spec.interactive!==false || info.kind!=='ExecCredential'||!info.spec.cluster?.server.startsWith('https://')||String(info.spec.cluster['proxy-url']??'').includes('@'))process.exit(9);
const generation=fs.existsSync(counter)?Number(fs.readFileSync(counter,'utf8'))+1:1;
fs.writeFileSync(counter,String(generation));
const data={apiVersion:info.apiVersion,kind:'ExecCredential',status:{token:'fixture-exec-'+generation}};
if(mode==='nonzero'||(mode==='fail-after-three'&&generation>3)){console.log(JSON.stringify(data));process.exit(7);}
if(mode==='malformed'){console.log('not json');process.exit(0);}
if(mode==='missing'){delete data.status;}
if(mode==='expired'){data.status.expirationTimestamp='2000-01-01T00:00:00Z';}
if(mode==='wrong-version'){data.apiVersion='client.authentication.k8s.io/v1beta1';}
if(mode==='certificate'){data.status.clientCertificateData='fixture';data.status.clientKeyData='fixture';}
if(mode==='duplicate'){console.log(JSON.stringify(data).replace('"token":','"token":"bad","token":'));process.exit(0);}
if(mode==='stdout-cap'){process.stdout.write('x'.repeat(1024*1024+1));process.exit(0);}
if(mode==='stderr-cap'){process.stderr.write('x'.repeat(1024*1024+1));process.exit(0);}
if(mode==='stall'){setInterval(()=>{},1000);return;}
if(mode==='expiring'){data.status.expirationTimestamp=new Date(Date.now()+1800).toISOString();}
console.log(JSON.stringify(data));`);
const execConfig=(mode='normal',version='client.authentication.k8s.io/v1')=>({apiVersion:version,interactiveMode:'Never',provideClusterInfo:true,command:process.execPath,args:[helper,count,mode,'spaces ; $()'],env:[{name:'FIXTURE_EXEC_ENV',value:'fixture value'}]});
const countNow=()=>fs.existsSync(count)?Number(fs.readFileSync(count,'utf8')):0;
const clearCount=()=>fs.rmSync(count,{force:true});
const empty=gate=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);
const storage='/apis/storage.k8s.io/v1/storageclasses',post='/api/v1/namespaces/fixture-ns/configmaps',del='/apis/apps/v1/namespaces/fixture-ns/deployments/one';
const manifest={apiVersion:'v1',kind:'ConfigMap',metadata:{name:'one',namespace:'fixture-ns'},data:{fixture:'value'}};
const value={items:[{provisioner:'microk8s.io/hostpath',metadata:{name:'fixture-class'}}]};
async function localTests(){
 const file=path.join(a,'config'),cluster={server:'https://127.0.0.1:9443'};
 const invalidUsers=[['basic-missing-password',{username:'fixture'}],['basic-colon',{username:'a:b',password:'x'}],['basic-control',{username:'a',password:'x\n'}],['basic-token',{username:'a',password:'x',token:'abc'}],['exec-token',{exec:execConfig(),token:'abc'}],['exec-basic',{exec:execConfig(),username:'a',password:'x'}],['exec-interactive',{exec:{...execConfig(),interactiveMode:'Always'}}],['exec-env-override',{exec:{...execConfig(),env:[{name:'KUBERNETES_EXEC_INFO',value:'x'}]}}],['oidc-still-explicitly-blocked',{'auth-provider':{name:'oidc'}}]];
 for(const [label,user] of invalidUsers){write(file,kube(cluster,user));assert.throws(()=>load({KUBECONFIG:file},home),invalid);results.push(label);}
 const make=mode=>createExecCredentialProvider(execConfig(mode),a,{},cluster);
 for(const mode of ['nonzero','malformed','missing','expired','wrong-version','certificate','duplicate','stdout-cap','stderr-cap']){
  clearCount();const gate=new TransportResourceGate(),budget=new HttpOperationBudget(10000);
  try{await assert.rejects(make(mode).read(budget,gate),invalid);assert.equal(countNow(),1);assert(empty(gate));results.push('exec-'+mode);}finally{budget.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000);
  try{const p=createExecCredentialProvider({...execConfig(),command:path.join(a,'missing-helper')},a,{},cluster);await assert.rejects(p.read(budget,gate),invalid);assert.equal(countNow(),0);assert(empty(gate));results.push('exec-command-notfound');}finally{budget.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000);
  try{const p=createExecCredentialProvider(execConfig('normal','client.authentication.k8s.io/v1beta1'),a,{},cluster);assert((await p.read(budget,gate))==='fixture-exec-1');assert.equal(countNow(),1);assert(empty(gate));results.push('exec-v1beta1');}finally{budget.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(900),provider=make('stall');
  try{await assert.rejects(provider.read(budget,gate),e=>e?.name==='HttpBudgetError'&&(e.code==='deadline'||e.code==='cancelled'));assert(empty(gate));results.push('exec-deadline');}finally{budget.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000),controller=new AbortController(),waiter=new HttpOperationBudget(5000,undefined,controller.signal),provider=make('normal');
  try{const first=provider.read(budget,gate);const second=provider.read(waiter,gate);controller.abort();await assert.rejects(second);assert((await first)==='fixture-exec-1');assert.equal(countNow(),1);assert(empty(gate));results.push('exec-cancelled-waiter');}finally{budget.close();waiter.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),aBudget=new HttpOperationBudget(5000),bBudget=new HttpOperationBudget(5000),provider=make('normal');
  try{const both=await Promise.all([provider.read(aBudget,gate),provider.read(bBudget,gate)]);assert(both.every(x=>x==='fixture-exec-1'));assert.equal(countNow(),1);assert(empty(gate));const next=await Promise.all([provider.read(aBudget,gate,both[0]),provider.read(bBudget,gate,both[1])]);assert(next.every(x=>x==='fixture-exec-2'));assert.equal(countNow(),2);assert(empty(gate));results.push('exec-single-flight');}finally{aBudget.close();bBudget.close();}
 }
 clearCount();{
  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(7000),provider=make('expiring');
  try{assert((await provider.read(budget,gate))==='fixture-exec-1');await sleep(1900);assert((await provider.read(budget,gate))==='fixture-exec-2');assert.equal(countNow(),2);assert(empty(gate));results.push('exec-proactive-expiry');}finally{budget.close();}
 }
}
async function routeProof(route,pair,proxyPair,mode){
 clearCount();const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';
 const gate=new TransportResourceGate(),peers=new Set(),owners=[],expected=[],events=[];let server,proxy,binding,connects=0,warnings=0,opens=0,closes=0;
 const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};
 const basic='Basic '+Buffer.from('fixture-basic-user:fixture-basic-pass').toString('base64');
 const push=(method,url,status,generation)=>expected.push({method,url,status,generation});
 try{
  server=https.createServer(pair,(req,res)=>{
   const e=expected[events.length];assert(e,'unexpected origin request');assert.equal(req.method,e.method);assert.equal(req.url,e.url);
   assert(req.headers.authorization===(mode==='basic'?basic:'Bearer fixture-exec-'+e.generation),'origin credential differs');
   assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);
   const chunks=[];let bytes=0;req.on('data',chunk=>{bytes+=chunk.length;assert(bytes<=8192);chunks.push(chunk);});
   req.on('end',()=>{if(e.method==='POST')assert.deepEqual(JSON.parse(Buffer.concat(chunks).toString()),manifest);else assert.equal(bytes,0);
    events.push({method:e.method,url:e.url,status:e.status,generation:e.generation,bytes});
    res.writeHead(e.status,{'Content-Type':'application/json',...(e.status===503?{'Retry-After':'0'}:{})});res.end(JSON.stringify(e.status===200&&e.method==='GET'?value:{kind:'Status'}));});
  });server.on('connection',track);
  const port=await listen(server),origin='https://127.0.0.1:'+port;let proxyUrl;
  if(proxied){
   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();proxy.on('connection',track);
   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});
   proxy.on('connect',(req,down,head)=>{
    connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);
    assert(req.headers['proxy-authorization']==='Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'),'proxy authorization differs');
    const up=net.connect(port,'127.0.0.1');track(up);up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\r\n\r\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());
   });proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);
  }
  const file=path.join(a,'config');write(file,kube({server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})},mode==='basic'?{username:'fixture-basic-user',password:'fixture-basic-pass'}:{exec:execConfig('fail-after-three')}));
  const config=load({KUBECONFIG:file},home);assert.equal(countNow(),0);
  binding=createBinding(config,{gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});
  assert.equal(countNow(),0);const general=new GeneralK8sClient(binding.binding);general.setNamespace='fixture-ns';
  const get=async()=>{assert.equal(await general.getStorageClass(),'fixture-class');assert(empty(gate));};
  const reject=async(fn,status)=>{await assert.rejects(fn(),new RegExp('HTTP '+status));assert(empty(gate));};
  if(mode==='basic'){
   push('GET',storage,503,0);push('GET',storage,200,0);await get();
   push('GET',storage,401,0);await reject(()=>general.getStorageClass(),401);
   push('POST',post,201,0);assert.equal(await general.createConfigMap(manifest),true);assert(empty(gate));
   push('DELETE',del,401,0);await reject(()=>general.deleteDeployment('one'),401);
   push('DELETE',del,200,0);assert.equal(await general.deleteDeployment('one'),true);
  }else{
   push('GET',storage,200,1);await get();push('GET',storage,200,1);await get();assert.equal(countNow(),1);
   push('GET',storage,401,1);push('GET',storage,200,2);await get();assert.equal(countNow(),2);
   push('GET',storage,401,2);push('GET',storage,401,3);await reject(()=>general.getStorageClass(),401);assert.equal(countNow(),3);
   push('GET',storage,403,3);await reject(()=>general.getStorageClass(),403);
   push('POST',post,401,3);await reject(()=>general.createConfigMap(manifest),401);
   push('DELETE',del,401,3);await reject(()=>general.deleteDeployment('one'),401);
   push('DELETE',del,200,3);assert.equal(await general.deleteDeployment('one'),true);assert.equal(countNow(),3);
   push('GET',storage,401,3);await assert.rejects(general.getStorageClass(),invalid);assert.equal(countNow(),4);assert(empty(gate));
   await assert.rejects(general.getStorageClass(),invalid);assert.equal(countNow(),5);assert(empty(gate));
  }
  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');await waitFor(()=>peers.size===0);
  assert(empty(gate));assert.equal(binding.snapshot().active,0);assert.equal(events.length,expected.length);assert.equal(connects,proxied?expected.length:0);assert.equal(opens,closes);assert.equal(owners.length,expected.length);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));assert(scoped?warnings>0:warnings===0);
  wire.push({route,mode,events,connects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:binding.snapshot(),warnings,helperCalls:countNow()});
 }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}
}
try{await localTests();const target=cert('target'),proxy=cert('proxy');for(const route of routes)for(const mode of ['basic','exec'])await routeProof(route,target,proxy,mode);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',local:results,wire},null,2));}
finally{fs.rmSync(tmp,{recursive:true,force:true});}
