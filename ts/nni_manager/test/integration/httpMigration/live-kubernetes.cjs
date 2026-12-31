'use strict';
// Live API qualification only. No controller-managed training is claimed.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const Module=require('node:module'),http=require('node:http'),net=require('node:net');
const {setTimeout:sleep}=require('node:timers/promises');
const [stage,configPath,resultPath,route]=process.argv.slice(2);
process.env.NODE_PATH=stage;Module._initPaths();
global.nniUnitTest=true;
require(path.join(stage,'common/globals/unittest.js'));
const {createManagerKubernetesBinding,managerTransportGate}=require(path.join(stage,'common/httpKubernetesManagerBinding.js'));
const {GeneralK8sClient,KubeflowOperatorClientFactory,FrameworkControllerClientFactory}=require(path.join(stage,'common/httpKubernetesClientMigrationCandidate.js'));
const config=JSON.parse(fs.readFileSync(configPath,'utf8'));
const endpoint=new URL(config.clusters[0].cluster.server);
assert.equal(endpoint.protocol,'https:');assert.equal(endpoint.hostname,'127.0.0.1');
const ns='nni-live',app='nni-kubernetes-trial',exp='nni-'+route;
const checks=[],bindings=[],sockets=new Set();let server,connects=0,opens=0,closes=0;
const empty={waiting:0,reserved:{exchanges:0,azureBytes:0,kubeRequestBytes:0,kubeResponseBytes:0}};
function track(s){if(sockets.has(s))return;sockets.add(s);opens++;s.on('error',()=>{});s.once('close',()=>{sockets.delete(s);closes++;});}
function record(name){checks.push(name);console.log('LIVE_CHECK PASS '+route+' '+name);}
function newBinding(){const b=createManagerKubernetesBinding(exp,'trialId');bindings.push(b);assert.equal(b.route,route==='direct'?'direct':'http-connect');assert.equal(b.scoped,false);return b;}
function meta(name,extra={}){return {name,namespace:ns,labels:{app,expId:exp,trialId:'one',...extra}};}
async function get(b,p,status=200){const r=await b.binding.send({method:'GET',path:p,body:''});assert.equal(r.statusCode,status);return r.value;}
async function absent(b,p){for(let i=0;i<60;i++){const r=await b.binding.send({method:'GET',path:p,body:''});if(r.statusCode===404)return;assert.equal(r.statusCode,200);await sleep(250);}throw Error('resource deletion timed out');}
async function run(){
 if(route==='http-connect'){
  server=http.createServer((req,res)=>{res.writeHead(405);res.end();});
  server.on('connection',track);
  server.on('connect',(req,client,head)=>{
   if(req.url!==endpoint.host||req.headers['proxy-authorization']){client.destroy();return;}
   connects++;
   const upstream=net.connect({host:endpoint.hostname,port:Number(endpoint.port)});
   track(upstream);
   upstream.once('connect',()=>{
    client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
    if(head.length)upstream.write(head);
    client.pipe(upstream);upstream.pipe(client);
   });
   client.once('close',()=>upstream.destroy());upstream.once('close',()=>client.destroy());
  });
  await new Promise((ok,bad)=>{server.once('error',bad);server.listen(0,'127.0.0.1',ok);});
  config.clusters[0].cluster['proxy-url']='http://127.0.0.1:'+server.address().port;
 }
 const selected=path.join(path.dirname(resultPath),route+'.config.json');
 fs.writeFileSync(selected,JSON.stringify(config),{mode:0o600,flag:'wx'});
 process.env.KUBECONFIG=selected;
 const b=newBinding();
 const client=new GeneralK8sClient(b.binding);client.setNamespace=ns;
 assert.equal(await client.getStorageClass(),'nni-live-fixture');record('storage-class-selection');
 await get(b,'/api/v1/namespaces/default/configmaps',403);record('cross-namespace-rbac-denial');
 await get(b,'/api/v1/namespaces/kube-system/secrets',403);record('system-secret-rbac-denial');
 const prefix='nni-'+route,core='/api/v1/namespaces/'+ns;
 const cm=prefix+'-config';
 assert.equal(await client.createConfigMap({apiVersion:'v1',kind:'ConfigMap',metadata:meta(cm),data:{fixture:'nni-live'}}),true);
 assert.equal((await get(b,core+'/configmaps/'+cm)).data.fixture,'nni-live');record('configmap-create-read');
 const sec=prefix+'-secret';
 assert.equal(await client.createSecret({apiVersion:'v1',kind:'Secret',metadata:meta(sec),type:'Opaque',data:{fixture:'bm5pLWZpeHR1cmU='}}),true);
 assert.equal((await get(b,core+'/secrets/'+sec)).data.fixture,'bm5pLWZpeHR1cmU=');record('secret-create-read');
 const pvc=prefix+'-pvc';
 assert.equal(await client.createPersistentVolumeClaim({apiVersion:'v1',kind:'PersistentVolumeClaim',metadata:meta(pvc),spec:{accessModes:['ReadWriteOnce'],storageClassName:'',resources:{requests:{storage:'1Mi'}}}}),true);
 assert.equal((await get(b,core+'/persistentvolumeclaims/'+pvc)).spec.storageClassName,'');record('pvc-create-read-no-provisioning');
 const dep=prefix+'-deployment';
 const uid=await client.createDeployment({apiVersion:'apps/v1',kind:'Deployment',metadata:meta(dep),spec:{replicas:0,selector:{matchLabels:{app:dep}},template:{metadata:{labels:{app:dep}},spec:{containers:[{name:'fixture',image:'invalid.invalid/nni-no-pull:fixture'}]}}}});
 assert.equal((await get(b,'/apis/apps/v1/namespaces/'+ns+'/deployments/'+dep)).metadata.uid,uid);
 assert.equal(await client.deleteDeployment(dep),true);
 await absent(b,'/apis/apps/v1/namespaces/'+ns+'/deployments/'+dep);record('deployment-create-read-delete-zero-replicas');
 const routes=[];
 for(const operator of ['tf-operator','pytorch-operator'])for(const version of ['v1alpha2','v1beta1','v1beta2','v1'])routes.push([operator,version]);
 routes.push(['framework','v1']);
 for(const [op,v] of routes){
  const c=op==='framework'?FrameworkControllerClientFactory.createClient(ns,b.binding):KubeflowOperatorClientFactory.createClient(op,v,b.binding);
  c.namespace=ns;
  const group=op==='framework'?'frameworkcontroller.microsoft.com':'kubeflow.org';
  const plural=op==='framework'?'frameworks':op==='tf-operator'?'tfjobs':'pytorchjobs';
  const base='/apis/'+group+'/'+v+'/namespaces/'+ns+'/'+plural;
  const name=prefix+'-'+plural+'-'+v, sentinel=name+'-sentinel';
  assert.equal(await c.createKubernetesJob({apiVersion:group+'/'+v,kind:c.jobKind,metadata:meta(name),spec:{fixture:'nni'}}),true);
  assert.equal(await c.createKubernetesJob({apiVersion:group+'/'+v,kind:c.jobKind,metadata:meta(sentinel,{expId:'unrelated'}),spec:{fixture:'sentinel'}}),true);
  const read=await c.getKubernetesJob(name);assert.equal(read.metadata.name,name);assert.equal(read.spec.fixture,'nni');
  const before=connects;
  await assert.rejects(c.deleteKubernetesJob(new Map([['app',app]])));
  assert.equal(connects,before);
  assert.equal(await c.deleteKubernetesJob(new Map([['app',app],['expId',exp],['trialId','one']])),true);
  await absent(b,base+'/'+name);
  assert.equal((await c.getKubernetesJob(sentinel)).spec.fixture,'sentinel');
  record('crd-'+op+'-'+v+'-create-read-scoped-delete');
 }
 const bad=structuredClone(config);bad.users[0].user={token:'invalid-nni-fixture-token'};
 const badPath=selected+'.invalid';fs.writeFileSync(badPath,JSON.stringify(bad),{mode:0o600,flag:'wx'});
 process.env.KUBECONFIG=badPath;
 const unauthorized=newBinding();
 await get(unauthorized,'/apis/storage.k8s.io/v1/storageclasses',401);record('invalid-bearer-denied');
 for(const x of bindings){x.close();assert.deepEqual(x.snapshot(),{active:0,closed:true});}
 assert.deepEqual(managerTransportGate.snapshot(),empty);record('binding-and-gate-closed');
 for(let i=0;i<100&&sockets.size;i++)await sleep(50);
 assert.equal(sockets.size,0);assert.equal(opens,closes);
 assert.ok(route==='direct'?connects===0:connects>=45);record('transport-peer-closure');
 fs.writeFileSync(resultPath,JSON.stringify({route,status:'PASS',checks,connects,opens,closes,crd_routes:routes.length,scope:'API only; fixture CRDs, zero-replica deployment, no storage provisioning'},null,2)+'\n',{flag:'wx'});
}
run().catch(e=>{console.error('LIVE_CHECK FAIL '+route+' after '+checks.length+' checks: '+String(e.message).slice(0,500));process.exitCode=1;}).finally(()=>{
 for(const b of bindings)b.close();
 for(const s of sockets)s.destroy();
 if(server)server.close();
});
