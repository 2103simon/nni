import assert from 'node:assert/strict';
import { generateKeyPairSync, sign } from 'node:crypto';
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
const results=[],wire=[],faults=[];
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
const storage='/apis/storage.k8s.io/v1/storageclasses',post='/api/v1/namespaces/fixture-ns/configmaps',del='/apis/apps/v1/namespaces/fixture-ns/deployments/one';
const manifest={apiVersion:'v1',kind:'ConfigMap',metadata:{name:'one',namespace:'fixture-ns'},data:{fixture:'value'}};
const value={items:[{provisioner:'microk8s.io/hostpath',metadata:{name:'fixture-class'}}]};
const empty=gate=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);
const keys=[generateKeyPairSync('rsa',{modulusLength:2048}),generateKeyPairSync('rsa',{modulusLength:2048})];
const jwk=i=>({...keys[i].publicKey.export({format:'jwk'}),kid:'key-'+i,alg:'RS256',use:'sig'});
function jwt(issuer,generation,options={}){
 const key=options.key??(generation===1?0:1),now=Math.floor(Date.now()/1000);
 const claims={iss:issuer,sub:'fixture-subject',aud:'fixture-client +:',iat:now-120,exp:now+600,generation,...options.claims};
 const header={alg:'RS256',typ:'JWT',kid:'key-'+key,...options.header};
 const data=[header,claims].map(x=>Buffer.from(JSON.stringify(x)).toString('base64url')).join('.');
 return data+'.'+sign('RSA-SHA256',Buffer.from(data),keys[options.signKey??key].privateKey).toString('base64url');
}
function reply(res,status,data){res.writeHead(status,{'Content-Type':'application/json'});res.end(JSON.stringify(data));}
async function routeProof(route,pair,proxyPair,issuerPair){
 const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';
 const gate=new TransportResourceGate(),peers=new Set(),owners=[],expected=[],events=[],identity=[];
 let server,proxy,discovery,jwks,tokenServer,binding,connects=0,issuerConnects=0,warnings=0,opens=0,closes=0,issuer,jwksUrl,tokenUrl,refreshes=0,mode='normal',initial,barrier,idpProxyUrl;
 const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};
 const servers=[];const serve=async fn=>{const s=https.createServer(issuerPair,fn);servers.push(s);s.on('connection',track);return [s,'https://127.0.0.1:'+await listen(s)];};
 const noAuth=req=>{assert.equal(req.headers.authorization,undefined);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);};
 const push=(method,url,status,generation)=>expected.push({method,url,status,generation});
 const issued=new Map();
 const issue=(g,options)=>{const t=jwt(issuer,g,options);issued.set(g,t);return t;};
 try{
  [discovery,issuer]=await serve((req,res)=>{
   noAuth(req);assert.equal(req.method,'GET');assert.equal(req.url,'/.well-known/openid-configuration');identity.push('discovery');
   const send=()=>{if(mode==='redirect'){res.setHeader('Location',tokenUrl+'/token');reply(res,302,{});return;}reply(res,200,{issuer:mode==='wrong-issuer'?issuer+'/wrong':issuer,jwks_uri:mode==='forbidden-endpoint'?'https://127.0.0.1:1/jwks':jwksUrl+'/jwks',token_endpoint:tokenUrl+'/token',...(route==='scoped-direct'?{}:{token_endpoint_auth_methods_supported:['client_secret_basic','none']})});};
   if(barrier){const b=barrier;barrier=undefined;b.enter();void b.release.then(send);}else send();
  });
  [jwks,jwksUrl]=await serve((req,res)=>{
   noAuth(req);assert.equal(req.method,'GET');assert.equal(req.url,'/jwks');identity.push('jwks');
   reply(res,200,{keys:mode==='duplicate-key'?[jwk(0),jwk(0)]:refreshes===0?[jwk(0)]:[jwk(1)]});
  });
  [tokenServer,tokenUrl]=await serve((req,res)=>{
   assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);
   const encode=x=>new URLSearchParams({v:x}).toString().slice(2);
   assert.equal(req.headers.authorization,mode==='public-client'?undefined:'Basic '+Buffer.from(encode('fixture-client +:')+':'+encode('fixture-oidc-secret +:%')).toString('base64'));
   assert.equal(req.method,'POST');assert.equal(req.url,'/token');assert.equal(req.headers['content-type'],'application/x-www-form-urlencoded');
   const chunks=[];req.on('data',x=>chunks.push(x));req.on('end',()=>{
    const form=new URLSearchParams(Buffer.concat(chunks).toString());
    assert.equal(form.get('grant_type'),'refresh_token');assert.equal(form.get('client_id'),mode==='public-client'?'fixture-client +:':null);assert.equal(form.get('client_secret'),null);assert.equal([...form.keys()].length,mode==='public-client'?3:2);
    assert(form.get('refresh_token')===(refreshes===0?'fixture-refresh-initial':'fixture-refresh-rotated'),'refresh rotation differs');
    refreshes++;identity.push('token');
    const g=refreshes+1;reply(res,200,{token_type:'Bearer',access_token:'fixture-access',id_token:issue(g,mode==='wrong-subject'?{claims:{sub:'wrong'}}:undefined),...(refreshes===1?{refresh_token:'fixture-refresh-rotated'}:{})});
   });
  });
  server=https.createServer(pair,(req,res)=>{
   const e=expected[events.length];assert(e,'unexpected origin request');assert.equal(req.method,e.method);assert.equal(req.url,e.url);
   assert(req.headers.authorization==='Bearer '+issued.get(e.generation),'API identity differs');assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);
   const chunks=[];let bytes=0;req.on('data',chunk=>{bytes+=chunk.length;assert(bytes<=8192);chunks.push(chunk);});
   req.on('end',()=>{if(e.method==='POST')assert.deepEqual(JSON.parse(Buffer.concat(chunks).toString()),manifest);else assert.equal(bytes,0);events.push({...e,bytes});reply(res,e.status,e.status===200&&e.method==='GET'?value:{kind:'Status'});});
  });servers.push(server);server.on('connection',track);
  const port=await listen(server),origin='https://127.0.0.1:'+port;let proxyUrl;
  if(proxied){
   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();servers.push(proxy);proxy.on('connection',track);
   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});
   proxy.on('connect',(req,down,head)=>{
    connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);
    assert(req.headers['proxy-authorization']==='Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'),'proxy authorization differs');
    const up=net.connect(port,'127.0.0.1');track(up);up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\r\n\r\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());
   });proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);
  }
  if(proxied){
   const idpProxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();servers.push(idpProxy);idpProxy.on('connection',track);
   const targets=new Set([issuer,jwksUrl,tokenUrl].map(x=>new URL(x).host));
   idpProxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected issuer proxy HTTP');});
   idpProxy.on('connect',(req,down,head)=>{
    issuerConnects++;track(down);assert(targets.has(req.url),'unexpected issuer CONNECT target');assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);
    assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('issuer-proxy:fixture-proxy-secret').toString('base64'));
    if(mode==='proxy-denied'){down.end('HTTP/1.1 407 Proxy Authentication Required\r\nContent-Length: 0\r\nConnection: close\r\n\r\n');return;}
    const up=net.connect(Number(req.url.split(':').at(-1)),'127.0.0.1');track(up);
    up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\r\n\r\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());
   });idpProxyUrl=(transport==='https-connect'?'https':'http')+'://issuer-proxy:fixture-proxy-secret@127.0.0.1:'+await listen(idpProxy);
  }
  initial=issue(1);const configPath=path.join(a,'oidc-config');
  const cluster={server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})};
  const caPath=path.join(a,'issuer.crt');write(caPath,issuerPair.cert);
  const authConfig={'idp-issuer-url':issuer,'client-id':'fixture-client +:','client-secret':'fixture-oidc-secret +:%','id-token':initial,'refresh-token':'fixture-refresh-initial','nni-trusted-endpoint-origins':[jwksUrl,tokenUrl],...(scoped?{'idp-certificate-authority':'issuer.crt'}:{'idp-certificate-authority-data':Buffer.from(issuerPair.cert).toString('base64')})};
  if(!scoped){authConfig['nni-token-endpoint-auth-method']='client_secret_basic';if(idpProxyUrl)authConfig['nni-idp-proxy-url']=idpProxyUrl;}
  if(route==='scoped-direct')authConfig['nni-idp-proxy-url']=null;
  if(transport==='https-connect'){
   if(scoped){write(path.join(a,'issuer-proxy.crt'),proxyPair.cert);authConfig['nni-idp-proxy-ca']='issuer-proxy.crt';}
   else authConfig['nni-idp-proxy-ca-data']=Buffer.from(proxyPair.cert).toString('base64');
  }
  const env={KUBECONFIG:configPath,...(scoped&&idpProxyUrl?{HTTPS_PROXY:idpProxyUrl}:route==='scoped-direct'?{HTTPS_PROXY:'http://127.0.0.1:1'}:{})};
  function config(overrides={},userExtra={}){write(configPath,kube(cluster,{'auth-provider':{name:'oidc',config:{...authConfig,...overrides}},...userExtra}));return load(env,home);}
  const c=config();const original=fs.readFileSync(configPath);const settings={gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)};
  binding=createBinding(c,settings);assert.equal(identity.length,0);assert.equal(events.length,0);
  let enter,release;const entered=new Promise(r=>{enter=r;}),released=new Promise(r=>{release=r;});barrier={enter,release:released};
  const cancel=new AbortController(),firstBudget=new HttpOperationBudget(10000,undefined,cancel.signal),secondBudget=new HttpOperationBudget(10000);
  try{
   const first=c.credentialProvider.read(firstBudget,gate);void first.catch(()=>undefined);await entered;
   const second=c.credentialProvider.read(secondBudget,gate);cancel.abort();await assert.rejects(first,e=>e?.name==='HttpBudgetError');release();
   assert(await second===initial,'single-flight token differs');assert.deepEqual(identity,['discovery','jwks']);assert(empty(gate));
  }finally{release();firstBudget.close();secondBudget.close();}
  const general=new GeneralK8sClient(binding.binding);general.setNamespace='fixture-ns';
  const get=async()=>{assert.equal(await general.getStorageClass(),'fixture-class');assert(empty(gate));};
  const reject=async(fn,status)=>{await assert.rejects(fn(),new RegExp('HTTP '+status));assert(empty(gate));};
  push('GET',storage,200,1);await get();push('GET',storage,200,1);await get();assert.equal(identity.length,2);
  push('GET',storage,401,1);push('GET',storage,200,2);await get();assert.equal(refreshes,1);
  push('GET',storage,401,2);push('GET',storage,401,3);await reject(()=>general.getStorageClass(),401);assert.equal(refreshes,2);
  push('GET',storage,401,3);push('GET',storage,200,4);await get();assert.equal(refreshes,3);
  push('GET',storage,403,4);await reject(()=>general.getStorageClass(),403);
  push('POST',post,401,4);await reject(()=>general.createConfigMap(manifest),401);
  push('DELETE',del,401,4);await reject(()=>general.deleteDeployment('one'),401);
  push('DELETE',del,200,4);assert.equal(await general.deleteDeployment('one'),true);
  assert.equal(refreshes,3);assert(fs.readFileSync(configPath).equals(original),'kubeconfig modified');
  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.code==='closed');await waitFor(()=>peers.size===0);
  assert(empty(gate));assert.equal(binding.snapshot().active,0);assert.equal(events.length,12);assert.equal(connects,proxied?12:0);assert.equal(opens,closes);assert.equal(owners.length,12);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));assert(scoped?warnings>0:warnings===0);
  const identityExpected=['discovery','jwks',...Array.from({length:3},()=>['discovery','token','jwks']).flat()];assert.deepEqual(identity,identityExpected);
  assert.equal(issuerConnects,proxied?11:0);
  wire.push({route,events,identity:[...identity],refreshes,connects,issuerConnects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:binding.snapshot(),warnings,waiterCancellation:true,configUnchanged:true});
  if(route==='http-connect'||route==='https-connect'){
   mode=route==='http-connect'?'proxy-denied':'untrusted-proxy';const start=identity.length,api=events.length,connectStart=issuerConnects;
   const testConfig=config(route==='https-connect'?{'nni-idp-proxy-ca-data':Buffer.from(pair.cert).toString('base64')}:{}),budget=new HttpOperationBudget(10000);
   try{await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);}finally{budget.close();}
   await waitFor(()=>peers.size===0);assert.equal(identity.length,start);assert.equal(events.length,api);assert.equal(issuerConnects-connectStart,route==='http-connect'?1:0);assert(empty(gate));
   faults.push({label:mode,identity:[],api:0,peers:0,gate:gate.snapshot(),issuerConnects:issuerConnects-connectStart});
  }
  if(route==='direct'){
   const cases=[['wrong-issuer',{},1],['forbidden-endpoint',{},1],['redirect',{},1],['duplicate-key',{},2],['bad-signature',{'id-token':jwt(issuer,1,{signKey:1})},2],['wrong-audience',{'id-token':jwt(issuer,1,{claims:{aud:'other'}})},2],['untrusted-issuer',{'idp-certificate-authority-data':Buffer.from(pair.cert).toString('base64')},0],['unsupported-method',{'nni-token-endpoint-auth-method':'client_secret_post'},1]];
   for(const [label,overrides,count] of cases){
    mode=label;refreshes=0;const start=identity.length,api=events.length;const testConfig=config(overrides);const b=new HttpOperationBudget(10000);
    try{await assert.rejects(testConfig.credentialProvider.read(b,gate),invalid);}finally{b.close();}
    await waitFor(()=>peers.size===0);assert.equal(identity.length-start,count);assert.equal(events.length,api);assert(empty(gate));faults.push({label,identity:identity.slice(start),api:0,peers:0,gate:gate.snapshot()});
   }
   for(const [label,overrides,extra] of [['ambiguous-token',{}, {token:'fixture-other'}],['missing-id-token',{'id-token':undefined},{}],['untrusted-plain-origin',{'nni-trusted-endpoint-origins':['http://127.0.0.1:1']},{}],['invalid-auth-method',{'nni-token-endpoint-auth-method':'unsupported'},{}],['invalid-issuer-proxy',{'nni-idp-proxy-url':'socks5://127.0.0.1:1'},{}]]){
    assert.throws(()=>config(overrides,extra),invalid);results.push(label);
   }
   mode='normal';refreshes=0;const start=identity.length;const expired=config({'id-token':jwt(issuer,1,{claims:{exp:Math.floor(Date.now()/1000)-1}})});const b=new HttpOperationBudget(10000);
   try{assert(await expired.credentialProvider.read(b,gate)===issued.get(2),'expired credential did not refresh');}finally{b.close();}
   await waitFor(()=>peers.size===0);assert.equal(refreshes,1);assert(empty(gate));faults.push({label:'expired-bootstrap',identity:identity.slice(start),api:0,peers:0,gate:gate.snapshot()});
   for(const label of ['public-client','wrong-subject']){
    mode=label;refreshes=0;const offset=identity.length,api=events.length;
    const testConfig=config({'id-token':jwt(issuer,1,{claims:{exp:Math.floor(Date.now()/1000)-1}}),...(label==='public-client'?{'client-secret':undefined,'nni-token-endpoint-auth-method':'none'}:{})});const budget=new HttpOperationBudget(10000);
    try{if(label==='public-client'){assert(await testConfig.credentialProvider.read(budget,gate)===issued.get(2));}else{await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);}}finally{budget.close();}
    await waitFor(()=>peers.size===0);assert.equal(refreshes,1);assert.equal(events.length,api);assert(empty(gate));faults.push({label,identity:identity.slice(offset),api:0,peers:0,gate:gate.snapshot()});
   }
  }
 }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all(servers.map(s=>new Promise(resolve=>s.close(()=>resolve()))));}
}
try{const target=cert('target'),proxy=cert('proxy'),issuer=cert('issuer');for(const route of routes)await routeProof(route,target,proxy,issuer);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',local:results,wire,faults},null,2));}
finally{fs.rmSync(tmp,{recursive:true,force:true});}
