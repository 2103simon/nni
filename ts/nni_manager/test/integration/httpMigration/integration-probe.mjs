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
const {readKubernetesEnvironmentStatus:readStatus}=common('httpKubernetesEnvironmentStatus');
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
function testConfigs(pair){
 const ca=path.join(a,'ca.crt'),tokenPath=path.join(b,'token');
 write(ca,pair.cert);write(tokenPath,token+'\r\n');
 write(defaultFile,kube({server:endpoint,'certificate-authority-data':Buffer.from(pair.cert).toString('base64')},{token}));
 checks('default-config',()=>{const c=load({},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});
 const first=kube({server:endpoint,'certificate-authority':'ca.crt'},{token:'unused'});first.users=[];
 write(fileA,first);
 write(fileB,{apiVersion:'v1',kind:'Config',users:[{name:'user',user:{tokenFile:'token'}},{name:'unused',user:{tokenFile:'missing'}}]});
 checks('merged-relative-token-ca',()=>{const c=load({KUBECONFIG:fileA+path.delimiter+fileB},home);assert.equal(c.getCurrentUser().token,token);assert.equal(Buffer.from(c.getCurrentCluster().caData,'base64').toString(),pair.cert);});
 const inCluster=path.join(tmp,'serviceaccount');fs.mkdirSync(inCluster);
 write(path.join(inCluster,'ca.crt'),pair.cert);write(path.join(inCluster,'token'),token+'\n');write(path.join(inCluster,'namespace'),'fixture-ns\n');
 checks('incluster-precedence',()=>{const c=load({KUBERNETES_SERVICE_HOST:'127.0.0.1',KUBERNETES_SERVICE_PORT:'9443',KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT:inCluster,KUBECONFIG:'/missing-fixture'},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});
 const negatives=[
  ['token-ambiguity',{token,tokenFile:'missing'}],
  ['unsupported-exec',{exec:{command:'fixture-must-not-run'},tokenFile:'missing'}],
  ['unsupported-oidc',{'auth-provider':{name:'oidc'},tokenFile:'missing'}],
  ['unsupported-basic',{username:'fixture',password:'fixture',tokenFile:'missing'}],
  ['missing-token-file',{tokenFile:'missing'}],
  ['invalid-inline-token',{token:token+'\n'}]
 ];
 for(const [label,user] of negatives){write(fileA,kube({server:endpoint},user));checks(label,()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));}
 write(fileA,kube({server:'http://127.0.0.1:9443'},{token}));
 checks('plaintext-rejected',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));
 const duplicate=kube({server:endpoint},{token});duplicate.users.push(duplicate.users[0]);write(fileA,duplicate);
 checks('duplicate-selected-name',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));
 write(fileA,'a: 1\na: 2\n');
 checks('duplicate-yaml-key',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));
 checks('kubeflow-empty-condition',()=>assert.equal(readStatus({status:{conditions:[]}},false),undefined));
 checks('kubeflow-running',()=>assert.equal(readStatus({status:{conditions:[{type:'Created'},{type:'Running'}]}},false),'RUNNING'));
 checks('framework-complete',()=>assert.equal(readStatus({status:{state:'Completed',attemptStatus:{completionStatus:{type:{name:'Succeeded'}}}}},true),'SUCCEEDED'));
 checks('framework-malformed',()=>assert.throws(()=>readStatus({status:{state:'Completed'}},true)));
}
const routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];
const crds=[];
for(const plural of ['tfjobs','pytorchjobs'])for(const version of ['v1alpha2','v1beta1','v1beta2','v1'])crds.push(['kubeflow.org',version,plural,plural==='tfjobs'?'TFJob':'PyTorchJob']);
crds.push(['frameworkcontroller.microsoft.com','v1','frameworks','Framework']);
const listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});
async function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}
async function routeProof(route,pair,proxyPair){
 const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';
 const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});
 const peers=new Set(),owners=[],expected=[],events=[];let server,proxy,binding,connects=0,warnings=0,opens=0,closes=0;
 const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};
 const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);
 try{
  server=https.createServer(pair,(req,res)=>{
   const e=expected[events.length];assert(e,'unexpected origin request');
   const u=new URL(req.url,'https://fixture.invalid');
   assert.equal(req.method,e.method);assert.equal(u.pathname,e.path);assert.deepEqual(Object.fromEntries(u.searchParams),e.query??{});
   assert.equal(req.headers.authorization,'Bearer '+token);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);
   let bytes=0;req.on('data',chunk=>{bytes+=chunk.length;assert(bytes<=8192);});
   req.on('end',()=>{assert.equal(bytes,0);events.push({method:req.method,path:u.pathname,query:Object.fromEntries(u.searchParams),status:e.status,bytes});
    res.writeHead(e.status,{'Content-Type':'application/json',...(e.status===503?{'Retry-After':'0'}:{})});res.end(JSON.stringify(e.body));});
  });server.on('connection',track);
  const port=await listen(server),origin='https://127.0.0.1:'+port;
  let proxyUrl;
  if(proxied){
   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();proxy.on('connection',track);
   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});
   proxy.on('connect',(req,down,head)=>{
    connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);
    assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'));
    const up=net.connect(port,'127.0.0.1');track(up);
    up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\r\n\r\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});
    down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());
   });
   proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);
  }
  write(fileA,kube({server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})},{token}));
  const config=load({KUBECONFIG:fileA},home);
  binding=createBinding(config,{gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,
    proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,
    additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});
  const owned=Object.freeze({...binding.binding,selectorKind:'envId'}),general=new GeneralK8sClient(owned);
  const storage='/apis/storage.k8s.io/v1/storageclasses';
  expected.push({method:'GET',path:storage,status:503,body:{kind:'Status'}},{method:'GET',path:storage,status:200,body:{items:[{provisioner:'microk8s.io/hostpath',metadata:{name:'fixture-class'}}]}});
  assert.equal(await general.getStorageClass(),'fixture-class');assert(empty());
  expected.push({method:'GET',path:storage,status:403,body:{kind:'Status'}});
  await assert.rejects(general.getStorageClass(),/HTTP 403/);assert(empty());
  for(const [g,v,p,k] of crds){
   const client=new KubernetesCRDClient(owned,{group:g,version:v,plural:p},k,v,'fixture','fixture-ns');
   const labels=new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp'],['envId','one']]);
   const before=events.length;
   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp']])),invalid);
   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp'],['trialId','one']])),invalid);
   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','other'],['envId','one']])),invalid);
   assert.equal(events.length,before);
   const endpoint='/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p;
   expected.push({method:'DELETE',path:endpoint,query:{labelSelector:'app=nni-kubernetes-trial,expId=fixture-exp,envId=one',propagationPolicy:'Background'},status:200,body:{kind:'Status'}});
   assert.equal(await client.deleteKubernetesJob(labels),true);assert(empty());
  }
  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');
  await waitFor(()=>peers.size===0);assert(empty());assert.equal(binding.snapshot().active,0);
  assert.equal(events.length,12);assert.equal(connects,proxied?12:0);assert.equal(opens,closes);
  assert.equal(owners.length,12);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));
  assert(scoped?warnings>0:warnings===0);
  wire.push({route,events,connects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),closed:binding.snapshot().closed,warnings});
 }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}
}
try{const target=cert('target'),proxy=cert('proxy');testConfigs(target);for(const route of routes)await routeProof(route,target,proxy);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',local:results,wire},null,2));}
finally{fs.rmSync(tmp,{recursive:true,force:true});}
