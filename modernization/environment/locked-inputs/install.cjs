'use strict';
const fs=require('node:fs');
const assert=require('node:assert/strict');
const path=require('node:path');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
const app=process.argv[3] || '/work';
assert.ok(['/work','/source/ts/nni_manager','/source/ts/webui','/source/.locked-production'].includes(app));
const mode=process.argv[2];
assert.ok(['full','production'].includes(mode));
assert.ok(!fs.existsSync(app+'/node_modules'));
const manifest=JSON.parse(fs.readFileSync(app+'/package.json'));
assert.ok(!manifest.workspaces);
assert.ok(!manifest.overrides || typeof manifest.overrides==='object');
const lock=JSON.parse(fs.readFileSync(app+'/package-lock.json'));
const opts={path:app,cache:'/cache/_cacache',registry:'https://registry.npmjs.org/',
  offline:true,ignoreScripts:true,strictPeerDeps:true,legacyPeerDeps:false,
  force:false,audit:false,fund:false,save:false,packageLock:true,
  installStrategy:'hoisted',omit:mode==='production'?['dev']:[],
  allowGit:'none',allowRemote:'all',allowFile:'none',allowDirectory:'none'};
// Locked registry tarball URLs are allowed; the verified cache is mounted
// read-only and the process has no external network. The host verifies URLs.
(async()=>{
 const virtual=new Arborist(opts);
 await virtual.loadVirtual();
 const arb=new Arborist(opts);
 await arb.buildIdealTree();
 for(const [loc,pkg] of arb.idealTree.inventory){
   if(!loc) continue;
   const before=virtual.virtualTree.inventory.get(loc);
   assert.ok(before,'new ideal location '+loc);
   assert.equal(pkg.version,before.version,'ideal version '+loc);
   assert.equal(pkg.resolved,before.resolved,'ideal resolution '+loc);
   assert.equal(pkg.integrity,before.integrity,'ideal integrity '+loc);
 }
 // Arborist 10.0.5 promotes idealTree to actualTree during reify
 // and clears idealTree. Capture the count before the transition.
 const virtualCount=virtual.virtualTree.inventory.size;
 const idealCount=arb.idealTree.inventory.size;
 const result=await arb.reify(opts);
 console.log('REIFY_RESOLVED');
 assert.ok(result && result.inventory,'reify did not return an installed tree');
 assert.equal(result,arb.actualTree,'returned tree differs from actualTree');
 assert.equal(arb.idealTree,null,'unexpected post-reify tree state');
 // Read the actual installed tree through a fresh Arborist instance;
 // host-side file walk and byte comparison are still mandatory.
 const verifier=new Arborist(opts);
 const loaded=await verifier.loadActual();
 assert.ok(loaded && loaded.inventory,'fresh actual tree unavailable');
 console.log(JSON.stringify({mode,virtual:virtualCount,ideal:idealCount,
   actual:result.inventory.size,reloaded:loaded.inventory.size,
   ignoreScripts:true,offline:true}));
 console.log('POST_REIFY_TREE_TRANSITION PASS');
 console.log('LOCKED_INSTALLER_REIFY PASS');
})().catch(err=>{console.error(err);process.exitCode=1;});
