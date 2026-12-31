'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const fsp = fs.promises;
const path = require('node:path');
const os = require('node:os');
const https = require('node:https');
const http = require('node:http');
const net = require('node:net');
const {execFileSync} = require('node:child_process');
const {setTimeout:sleep} = require('node:timers/promises');
const {createHash} = require('node:crypto');
const Module = require('node:module');
const cwd = process.cwd();
const dist = path.join(cwd,'dist');
process.env.NODE_PATH = dist; Module._initPaths();
global.nniUnitTest=true; require(path.join(dist,'common/globals/unittest.js'));
const adapter = require(path.join(dist,'training_service/kubernetes/azureStorageClientUtils.js'));
const {TransportResourceGate} = require(path.join(dist,'common/httpResourceGate.js'));
const {managerTransportGate} = require(path.join(dist,'common/httpKubernetesManagerBinding.js'));
assert.equal(JSON.parse(fs.readFileSync(path.join(cwd,'node_modules/@azure/storage-file-share/package.json'))).version,'12.33.0');
assert.equal(JSON.parse(fs.readFileSync(path.join(cwd,'node_modules/undici/package.json'))).version,'8.14.1');
const temp=fs.mkdtempSync(path.join(os.tmpdir(),'azure-migration-'));
const digest=b=>createHash('sha256').update(b).digest('hex');
const account='fixtureaccount', key=Buffer.alloc(32,7).toString('base64'), share='fixture-share';
const file=Buffer.alloc(4*1024*1024+193); for(let i=0;i<file.length;i++)file[i]=i%251;
const small=Buffer.from('fixture-binary\u0000\u00ff'); const old=Buffer.from('old destination');
const routes=['direct','http-connect','https-connect'];
const modes=['roundtrip','restart','changed-restart','changed-header','missing-tag','wrong-range','mutation-503','redirect','cancel','path-rejection','cleanup-complete','cleanup-primary'];
const results=[], failures=[];
const teardownModule=require(path.join(dist,'common/httpBoundedTeardown.js'));
function pair(name){const k=path.join(temp,name+'.key'),c=path.join(temp,name+'.crt');execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',k,'-out',c],{stdio:'ignore'});return {key:fs.readFileSync(k),cert:fs.readFileSync(c,'utf8')};}
const listen=s=>new Promise((ok,bad)=>{s.once('error',bad);s.listen(0,'127.0.0.1',()=>ok(s.address().port));});
const close=s=>s?new Promise(ok=>s.close(ok)):Promise.resolve();
async function empty(peers){const end=performance.now()+8000;while(peers.size){assert(performance.now()<end,'peer closure');await sleep(5);}}
const gateEmpty=g=>({reserved:{exchanges:0,azureBytes:0,kubeRequestBytes:0,kubeResponseBytes:0},waiting:0});
const xmlError=code=>'<Error><Code>'+code+'</Code><Message>fixture</Message></Error>';
const escaped=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
async function scenario(route,mode,tls,proxyTls){
 const scratch=path.join(temp,route+'-'+mode),src=path.join(scratch,'src'),dst=path.join(scratch,'dst');fs.mkdirSync(src,{recursive:true});fs.mkdirSync(dst);fs.mkdirSync(path.join(src,'nested'));fs.writeFileSync(path.join(src,'large.bin'),file);fs.writeFileSync(path.join(src,'nested','small.bin'),small);fs.writeFileSync(path.join(src,'empty.bin'),'');
 const gate=new TransportResourceGate(), peers=new Set(), events=[],faults=[];let opens=0,closes=0,connects=0,getCount=0,origin,server,proxy;
 const tracked=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};
 const files=new Map(),dirs=new Set(),sharePath='/'+account+'/'+share, root=sharePath+'/folder', target=root+'/target.bin';let tag='"fixture-v1"';
 const ctl=new AbortController();let shareExists=false;
 if(mode!=='roundtrip'){files.set(target,small);dirs.add(root);fs.writeFileSync(path.join(dst,'target.bin'),old);}
 try {
  server=https.createServer(tls,async(req,res)=>{
   try {
    const u=new URL(req.url,'https://127.0.0.1'),p=decodeURIComponent(u.pathname),comp=u.searchParams.get('comp'),restype=u.searchParams.get('restype');
    const range=req.headers['x-ms-range']??req.headers.range??null;
    assert(p===sharePath||p.startsWith(sharePath+'/'));assert((req.headers.authorization||'').startsWith('SharedKey '+account+':'));assert(!req.headers['proxy-authorization']);
    const snap=gate.snapshot();assert.equal(snap.reserved.exchanges,1);assert(snap.reserved.azureBytes>0);
    const parts=[];let bytes=0;for await(const chunk of req){bytes+=chunk.length;assert(bytes<=4*1024*1024);parts.push(chunk);}const body=Buffer.concat(parts);
    const row={method:req.method,path:p.slice(sharePath.length)||'/',comp,restype,range,bytes,bodyHash:digest(body),status:0};events.push(row);
    const headers={'etag':tag,'last-modified':'Sat, 12 Dec 2026 10:00:00 GMT','x-ms-request-id':'fixture','x-ms-version':'2022-11-02','x-ms-type':'File'};
    const reply=(status,data='',extra={})=>{row.status=status;res.writeHead(status,{...headers,'content-length':String(Buffer.byteLength(data)),...extra});res.end(data);};
    const error=(status,code)=>reply(status,xmlError(code),{'content-type':'application/xml','x-ms-error-code':code});
    if(req.method==='PUT'&&restype==='share'){if(shareExists){error(409,'ShareAlreadyExists');return;}shareExists=true;reply(201);return;}
    if(req.method==='PUT'&&restype==='directory'){if(mode==='mutation-503'){error(503,'ServerBusy');return;}if(dirs.has(p)){error(409,'ResourceAlreadyExists');return;}dirs.add(p);reply(201);return;}
    if(req.method==='PUT'&&comp==='range'){assert(files.has(p));const m=/^bytes=(\d+)-(\d+)$/.exec(range);assert(m);const start=Number(m[1]),end=Number(m[2]);assert.equal(end-start+1,body.length);assert(end<files.get(p).length);body.copy(files.get(p),start);reply(201);return;}
    if(req.method==='PUT'){const len=Number(req.headers['x-ms-content-length']);assert(Number.isSafeInteger(len)&&len>=0&&len<=file.length);files.set(p,Buffer.alloc(len));reply(201);return;}
    if(req.method==='GET'&&comp==='list'){
     if(mode==='cleanup-primary'){error(503,'ServerBusy');return;}
     let names=[...files.keys()].filter(n=>path.posix.dirname(n)===p).map(n=>({name:path.posix.basename(n),dir:false,len:files.get(n).length}));
     names.push(...[...dirs].filter(n=>path.posix.dirname(n)===p).map(n=>({name:path.posix.basename(n),dir:true})));
     names.sort((a,b)=>a.name.localeCompare(b.name));if(mode==='path-rejection')names=[{name:'../escape',dir:false,len:1}];
     const marker=u.searchParams.get('marker')||'',index=marker?Number(marker):0;assert(Number.isSafeInteger(index)&&index>=0);const page=names.slice(index,index+1);const next=index+1<names.length?String(index+1):'';
     const entries=page.map(n=>n.dir?'<Directory><Name>'+escaped(n.name)+'</Name></Directory>':'<File><Name>'+escaped(n.name)+'</Name><Properties><Content-Length>'+n.len+'</Content-Length></Properties></File>').join('');
     reply(200,'<?xml version="1.0" encoding="utf-8"?><EnumerationResults ServiceEndpoint="'+origin+'/'+account+'/" ShareName="'+share+'" DirectoryPath="folder"><Prefix/><Marker>'+marker+'</Marker><MaxResults>1</MaxResults><Entries>'+entries+'</Entries><NextMarker>'+next+'</NextMarker></EnumerationResults>',{'content-type':'application/xml'});return;
    }
    assert(files.has(p));const data=files.get(p);
    if(req.method==='HEAD'){row.status=200;res.writeHead(200,{...headers,'content-length':String(data.length)});res.end();return;}
    assert.equal(req.method,'GET');getCount++;assert.equal(range,'bytes=0-'+(data.length-1));
    if(mode==='redirect'){reply(307,'',{'location':origin+'/denied'});return;}
    const rangeHeader='bytes 0-'+(data.length-1)+'/'+data.length,extra={'content-type':'application/octet-stream','content-range':rangeHeader};
    if(mode==='missing-tag'){row.status=206;const h={...headers,...extra,'content-length':String(data.length)};delete h.etag;res.writeHead(206,h);res.end(data);return;}
    if(mode==='changed-header'){reply(206,data,{...extra,etag:'"fixture-v2"'});return;}
    if(mode==='wrong-range'){reply(206,data,{...extra,'content-range':'bytes 1-'+data.length+'/'+(data.length+1)});return;}
    if((mode==='restart'||mode==='changed-restart'||mode==='cancel')&&getCount===1){row.status=206;res.writeHead(206,{...headers,...extra,'content-length':String(data.length)});res.write(data.subarray(0,4));await sleep(50);if(mode==='changed-restart')tag='"fixture-v2"';if(mode==='cancel')ctl.abort();res.destroy();return;}
    reply(206,data,extra);
   }catch(e){faults.push(e.name);res.destroy();}
  });server.on('connection',tracked);origin='https://127.0.0.1:'+await listen(server);
  let proxyUrl=null;
  if(route!=='direct'){
   proxy=route==='http-connect'?http.createServer():https.createServer(proxyTls);proxy.on('request',(_q,s)=>{faults.push('proxy-http');s.destroy();});proxy.on('connection',tracked);
   proxy.on('connect',(req,client,head)=>{try{assert.equal(req.url,new URL(origin).host);assert(!req.headers.authorization);assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('fixture-proxy:fixture-password').toString('base64'));connects++;const upstream=net.connect(server.address().port,'127.0.0.1');tracked(upstream);upstream.on('connect',()=>{client.write('HTTP/1.1 200 Connection Established\r\n\r\n');if(head.length)upstream.write(head);client.pipe(upstream);upstream.pipe(client);});client.once('close',()=>upstream.destroy());upstream.once('close',()=>client.destroy());}catch(e){faults.push(e.name);client.destroy();}});
   proxyUrl=(route==='http-connect'?'http':'https')+'://fixture-proxy:fixture-password@127.0.0.1:'+await listen(proxy);
  }
  const client=new adapter.OwnedAzureFiles(account,key,{endpoint:origin+'/'+account,proxy:proxyUrl,environment:{},ca:tls.cert,proxyCa:route==='https-connect'?proxyTls.cert:undefined,gate,timeoutMs:30000});
  let cleanup=null;
  if(mode.startsWith('cleanup-')){
   const original=teardownModule.boundedResponseTeardown;let calls=0,injected=0;
   teardownModule.boundedResponseTeardown=(...args)=>{const finish=original(...args);return async how=>{calls++;await finish(how);injected++;throw new Error('injected teardown rejection');};};
   try{
    await assert.rejects(mode==='cleanup-complete'?client.createShare(share):client.downloadDirectory(share,'folder',dst,2),e=>{
     cleanup={kind:e.kind,primary:e.primary??null};return e.name==='AzureTransferError'&&e.kind==='cleanup'&&cleanup.primary===(mode==='cleanup-primary'?'transient':null);
    });
    assert.equal(calls,1);assert.equal(injected,1);cleanup.calls=calls;cleanup.injected=injected;assert.equal(events.length,1);assert.deepEqual(fs.readFileSync(path.join(dst,'target.bin')),old);
   }finally{teardownModule.boundedResponseTeardown=original;}
  }else if(mode==='roundtrip'){
   await client.createShare(share);await client.createShare(share);await client.uploadDirectory(share,'folder',src,2);
   assert.deepEqual(files.get(root+'/large.bin'),file);assert.deepEqual(files.get(root+'/nested/small.bin'),small);assert.equal(files.get(root+'/empty.bin').length,0);
   await client.downloadDirectory(share,'folder',dst,2);assert.deepEqual(fs.readFileSync(path.join(dst,'large.bin')),file);assert.deepEqual(fs.readFileSync(path.join(dst,'nested','small.bin')),small);assert.equal(fs.statSync(path.join(dst,'empty.bin')).size,0);
   assert.equal(events.filter(e=>e.comp==='range').length,3);assert.equal(events.filter(e=>e.comp==='list').length,4);
  }else if(mode==='mutation-503'){
   assert.equal(await adapter.AzureStorageClientUtility.uploadDirectory(client,'folder',share,src,2),false);assert.equal(events.length,1);assert.equal(events[0].status,503);
  }else if(mode==='restart'){
   await client.downloadDirectory(share,'folder',dst,1);assert.deepEqual(fs.readFileSync(path.join(dst,'target.bin')),small);assert.equal(getCount,2);
  }else{
   await assert.rejects(client.downloadDirectory(share,'folder',dst,2,ctl.signal));assert.deepEqual(fs.readFileSync(path.join(dst,'target.bin')),old);assert.equal(getCount,mode==='path-rejection'?0:1);
  }
  assert.deepEqual(gate.snapshot(),cleanup?{waiting:0,reserved:{exchanges:1,azureBytes:16777216,kubeRequestBytes:0,kubeResponseBytes:0}}:gateEmpty(gate));await empty(peers);assert.equal(opens,closes);assert.equal(connects,route==='direct'?0:events.length);assert.deepEqual(faults,[]);
  assert(!fs.readdirSync(dst).some(n=>n.startsWith('.nni-download-')));
  results.push({route,mode,events,connects,opens,closes,peers:peers.size,gate:gate.snapshot(),destinationHash:mode==='roundtrip'?digest(file):mode==='restart'?digest(small):digest(old),cleanup,qualified:true});
 }finally{for(const socket of peers)socket.destroy();await Promise.all([close(proxy),close(server)]);}
}
async function keyControls(){
 const bin=path.join(temp,'bin');fs.mkdirSync(bin);const az=path.join(bin,'az'),previous=process.env.PATH;const labels=[];
 const setup=body=>fs.writeFileSync(az,'#!/bin/sh\n'+body+'\n',{mode:0o700});
 try{process.env.PATH=bin+':/usr/bin:/bin';
 setup('test "$#" = 11 || exit 7\ntest "$*" = "keyvault secret show --name secret --vault-name vault --query value -o tsv" || exit 8\nprintf "%s\\n" '+key);
 assert.equal(await adapter.readAzureStorageKey('vault','secret'),key);labels.push('argv-success');
 setup('printf bad >&2; exit 4');await assert.rejects(adapter.readAzureStorageKey('vault','secret'));labels.push('nonzero');
 setup('head -c 70000 /dev/zero');await assert.rejects(adapter.readAzureStorageKey('vault','secret'));labels.push('bounded-output');
 await assert.rejects(adapter.readAzureStorageKey('vault;bad','secret'));labels.push('argument-rejection');
 assert.deepEqual(managerTransportGate.snapshot(),gateEmpty(managerTransportGate));return labels;
 }finally{process.env.PATH=previous;}
}
(async()=>{try{const tls=pair('target'),proxy=pair('proxy');for(const route of routes)for(const mode of modes){try{await scenario(route,mode,tls,proxy);}catch(e){failures.push({route,mode,name:e.name,code:typeof e.code==='string'?e.code:null});}}let key=[];try{key=await keyControls();}catch(e){failures.push({route:'local',mode:'key-controls',name:e.name,code:typeof e.code==='string'?e.code:null});}console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',rows:results,keyControls:key,failures}));}finally{await fsp.rm(temp,{recursive:true,force:true});}})().catch(e=>{console.error('Azure migration harness failed: '+e.name);process.exitCode=1;});
