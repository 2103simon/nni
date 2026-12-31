'use strict';
const assert=require('node:assert/strict'),path=require('node:path'),Module=require('node:module');
const cwd=process.cwd(),dist=path.join(cwd,'dist');
process.env.NODE_PATH=dist;Module._initPaths();
const files=[path.join(dist,'training_service/kubernetes/kubernetesTrainingService.js'),path.join(dist,'training_service/reusable/environments/kubernetes/kubernetesEnvironmentService.js')];
let active;
const key=Buffer.alloc(32,7).toString('base64');
class FixtureAzure {constructor(account,value){assert.equal(account,'fixtureaccount');assert.equal(value,key);active.events.push('client');}}
const azure={OwnedAzureFiles:FixtureAzure,readAzureStorageKey:async(v,s)=>{assert.deepEqual([v,s],['vault','secret']);active.events.push('key');if(active.mode==='key-failure')throw Error('fixture');return key;},AzureStorageClientUtility:{createShare:async(client,share)=>{assert(client instanceof FixtureAzure);assert.equal(share,'fixture-share');active.events.push('share');return active.mode!=='share-failure';},uploadDirectory:async(client,directory,share,source,retries)=>{assert(client instanceof FixtureAzure);assert.deepEqual([directory,share,source,retries],['folder','fixture-share','fixture-source',0]);active.events.push('upload');return active.mode!=='upload-failure';}}};
const old=Module._load;
Module._load=function(spec,parent,isMain){
 if(files.includes(parent?.filename)){
  if(spec.endsWith('azureStorageClientUtils'))return azure;
  if(spec==='common/utils')return {uniqueString:n=>{assert.equal(n,8);return 'ABCDEFGH';}};
  if(spec==='common/experimentStartupInfo')return {getExperimentId:()=> 'fixture-exp'};
  if(spec==='training_service/reusable/environment')return {EnvironmentService:class {}};
  if(['path','events','fs','js-base64','typescript-string-operations'].includes(spec))return old.call(this,spec,parent,isMain);
  return {};
 }
 return old.call(this,spec,parent,isMain);
};
let ctors;try{ctors=[require(files[0]).KubernetesTrainingService,require(files[1]).KubernetesEnvironmentService];}finally{Module._load=old;}
(async()=>{const rows=[];for(let i=0;i<ctors.length;i++)for(const mode of ['key-failure','share-failure','secret-failure','success','upload-success','upload-failure']){
 const family=i===0?'traditional':'reusable';active={mode,events:[]};
 const obj=Object.create(ctors[i].prototype);Object.assign(obj,{azureStorageAccountName:'fixtureaccount',azureStorageShare:'fixture-share',NNI_KUBERNETES_TRIAL_LABEL:'nni-kubernetes-trial',experimentId:'fixture-exp',log:{error(){active.events.push('log');}},genericK8sClient:{getNamespace:'fixture-ns',createSecret:async body=>{
  active.events.push('secret');assert.deepEqual(body,{apiVersion:'v1',kind:'Secret',metadata:{name:'nni-secret-abcdefgh',namespace:'fixture-ns',labels:{app:'nni-kubernetes-trial',expId:'fixture-exp'}},type:'Opaque',data:{azurestorageaccountname:Buffer.from('fixtureaccount').toString('base64'),azurestorageaccountkey:Buffer.from(key).toString('base64')}});return mode!=='secret-failure';}}});
 let uri=null;const failed=mode.endsWith('-failure')&&mode!=='upload-failure';
 if(failed){await assert.rejects(obj.createAzureStorage('vault','secret'));assert.equal(obj.azureStorageClient,undefined);assert.equal(obj.azureStorageSecretName,undefined);}else{
  await obj.createAzureStorage('vault','secret');assert(obj.azureStorageClient instanceof FixtureAzure);assert.equal(obj.azureStorageSecretName,'nni-secret-abcdefgh');if(mode.startsWith('upload-'))uri=await obj.uploadFolderToAzureStorage('fixture-source','folder',0);
 }
 const expected=mode==='key-failure'?['key']:mode==='share-failure'?['key','client','share']:['key','client','share','secret'];if(mode.startsWith('upload-'))expected.push('upload');assert.deepEqual(active.events,expected);assert.equal(uri,mode==='upload-success'?'https://fixtureaccount.file.core.windows.net/fixture-share/folder':mode==='upload-failure'?'':null);
 rows.push({family,mode,events:active.events,published:!failed,uri,qualified:true});
}console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',rows}));})().catch(e=>{console.error('Provisioning fixture failed: '+e.name);process.exitCode=1;});
