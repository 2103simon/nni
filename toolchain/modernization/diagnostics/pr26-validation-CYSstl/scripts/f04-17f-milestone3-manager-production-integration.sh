#!/usr/bin/env bash
# Milestone 3: consolidated manager production integration and publication candidate.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-milestone3-manager-production-integration.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/milestone3-manager-production-integration-XXXXXX")
printf 'Evidence directory: %s\n' "$run"
cp -- "$script" "$run/driver.sh"
set +e
python3 -I -B -u - "$repo" "$root" "$run" <<'PY' 2>&1 | tee "$run/task.log"
import ast, hashlib, json, re, sys
from pathlib import Path
repo,root,run=map(Path,sys.argv[1:])
prior=root/'milestone2-manager-dependency-migration-r2-gdazOh'
pin='7a06566c6f52fcc98401ffa5da0d09f09660c30a67ccbf7bd1204a2e1687537f'
manifest='dafaef5bf64b3eb67e7a2c90c40065a8b5992004e8bcab682a7bafbec9e8f553'
archive='f21d1eba278bf5566332a7a14a920b1048882c92224113d2df1743ed6b479269'
assert prior.is_dir() and not prior.is_symlink()
for p in (prior/'driver.sh',prior/'runtime-evidence.sha256'):
    assert p.is_file() and not p.is_symlink(),p
assert hashlib.sha256((prior/'runtime-evidence.sha256').read_bytes()).hexdigest()==manifest
raw=(prior/'driver.sh').read_bytes();assert hashlib.sha256(raw).hexdigest()==pin
blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",raw.decode(),re.M|re.S)
assert len(blocks)==2
controller=ast.parse(blocks[0]); lines=blocks[0].splitlines()
# Exact pinned sections only: historical declarations/checks, preservation
# traversal, and later accepted-run preservation. No candidate assembly or runtime.
ranges=((1,646),(681,738),(905,1204))
selected=[n for n in controller.body if any(a<=n.lineno and n.end_lineno<=b for a,b in ranges)]
assert all(not any(a<=n.lineno<=b<n.end_lineno for a,b in ranges) for n in controller.body)
assert lines[645].startswith('mem=memory(') and lines[737].startswith('anchors=') and lines[1203].startswith('need(load(safe(registry_r1_root,')
ctx={'__name__':'__recovery__'}
exec(compile(ast.Module(body=selected,type_ignores=[]),'pinned-R2-preservation','exec'),ctx)
# The exact original manifest must still be a mapping, not TypeScript text.
assert isinstance(ctx['original'],dict) and len(ctx['original'])==1386
need,sha,canonical,load,safe,checked,digest,inventory,write=(ctx[k] for k in ('need','sha','canonical','load','safe','checked','digest','inventory','write'))
entries=ctx['pinned_manifest'](prior,'runtime-evidence.sha256',manifest,305)
need(entries['driver.sh']==pin,'R2 driver manifest identity differs')
need(safe(prior,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n' and ctx['absent'](prior/'summary.json'),'R2 original disposition differs')
need(entries['migration-inventory-before.json']==entries['migration-inventory-after.json']=='ff41205d6fbe52c9e4b95f658b8256937efcf7a38359600cfc7d2182d3eed598','R2 inventory identity differs')
need(entries['integrated-inventory-before.json']=='c1392143a264e7457da08b0b7302346c142cfa5e7663c5532818bdb00263ee50','R2 base inventory differs')
need(entries['integrated-caller-fixture-before.json']=='151a412e0dfb84e525498cd82cd6dd95125756723a99fab70fc821f083b91a43','R2 base fixture differs')
need(entries['migration-caller-fixture.json']=='76cd943c47df3112c7c4d9445a56e5db2a3cb6d11acfe980fe125fc4644be5df','R2 migration fixture differs')
need(load(safe(prior,'migration-legacy-imports.json'))==[],'R2 legacy imports remain')
need(load(safe(prior,'migration-r1-preservation-before.json'))['only_expected_mock_additions'] is True,'R1 delta differs')
need(ctx['state_check']()==load(safe(prior,'repository-recovery-before.json')),'R2 repository identity differs')
need(ctx['mem']['vmstat']==load(safe(prior,'memory-before.json'))['vmstat']=={'oom_kill':0},'OOM counter differs from R2 initial sample')

def preserve(label):
    ctx['check_artifacts'](prior,entries,{'runtime-evidence.sha256':manifest})
    a=ctx['optional_zip'](prior.name+'.zip',archive)
    observed=[]
    for rel,artifact,count in [('scratch/nni-manager-migration-candidate','migration-inventory-before.json',22439),('scratch/nni-reusable-binding-candidate','integrated-inventory-before.json',22250),('scratch/nni-caller-fixture','integrated-caller-fixture-before.json',16),('migration-probes/scratch/nni-caller-fixture','migration-caller-fixture.json',16)]:
        data=inventory(checked(prior,rel),'stage_inventory'); h=sha(canonical(data));need(len(data)==count and h==entries[artifact],'R2 physical inventory differs '+rel)
        observed.append({'relative':rel,'entries':count,'sha256':h});del data
    need(not inventory(checked(prior,'scratch/tmp'),'temp_inventory'),'R2 tmp not empty')
    receipt={'manifest_sha256':manifest,'artifacts':305,'archive':a,'inventories':observed,'tmp_entries':0,'status':'REUSED_R2_NOT_EXECUTED'}
    if label=='after':need(receipt==load(safe(run,'migration-r2-preservation-before.json')),'R2 preservation changed')
    write('migration-r2-preservation-'+label+'.json',receipt)
    print('R2 exact artifacts and compiled trees '+label+' PASS',flush=True)
preserve('before')
receipts=[json.loads(line) for line in safe(prior,'command-receipts.jsonl').read_bytes().splitlines()]
labels=('route-entry-lint','route-entry-compile','integrated-affected-lint','full-manager-typecheck','full-manager-lint','integrated-transport-compile','migration-affected-lint','migration-full-lint','migration-full-build','azure-migration-syntax','azure-migration-tests','migration-rest-tests','migration-provisioning-syntax','migration-provisioning-tests','migration-caller-syntax','migration-caller-tests','migration-application-syntax','migration-application-tests','migration-registry-syntax','migration-registry-tests')
need([r['name'] for r in receipts]==list(labels),'R2 command coverage differs')
for r in receipts:
    name=r['name'];need(r['exit']==(2 if name=='full-manager-typecheck' else 0),'R2 command exit differs '+name)
    for stream in ('stdout','stderr'):need(entries[name+'.'+stream]==r[stream+'_sha256'],'R2 output differs '+name)
    network=load(safe(prior,name+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'R2 namespace differs '+name)
    if name in ('azure-migration-tests','migration-rest-tests','migration-caller-tests','migration-application-tests','migration-registry-tests'):
        active=load(safe(prior,name+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'R2 active namespace differs '+name)
for fname,expected,rel in [('integrated-source-identities.json',52,'scratch/nni-reusable-binding-candidate'),('migration-source-identities.json',6,'scratch/nni-manager-migration-candidate')]:
    rows=load(safe(prior,fname));need(len(rows)==expected and len({r['path'] for r in rows})==expected,'R2 source coverage differs')
    for r in rows:
        b=safe(prior,r['archive']).read_bytes();need(len(b)==r['bytes'] and sha(b)==r['sha256'] and hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==r['git_blob'],'R2 source identity differs')
        need(safe(checked(prior,rel),r['path'].removeprefix('ts/nni_manager/')).read_bytes()==b,'R2 live source differs '+r['path'])
groups={n.removeprefix('integration-group-').removesuffix('.json'):load(safe(prior,n)) for n in entries if n.startswith('integration-group-') and n.endswith('.json')}
required=('migration-affected-lint','migration-full-lint','migration-full-build','migration-azure-wire','migration-rest','migration-provisioning','migration-legacy-caller','migration-reusable-application','migration-registry')
base=('affected-lint','basic-exec-provider-integration','configuration-retry-selector','deployment-wire','full-manager-lint','legacy-caller-wire','oidc-provider-compatibility','oidc-provider-integration','registry-provisioning','reusable-application-credential-lifecycle','reusable-wire','transport-compile')
need(set(groups)==set(required+base+('full-manager-typecheck',)) and all(groups[k]['status']=='PASS' for k in required) and all(groups[k]['status']=='PASS' or groups[k]['status'].startswith('REUSED_VERIFIED_') for k in base),'R2 group coverage differs')
for k in required[3:]:
    row=load(safe(prior,'migration-preservation-'+k+'.json'));need(row=={'expected_sha256':entries['migration-inventory-before.json'],'actual_sha256':entries['migration-inventory-before.json'],'delta':{}},'R2 runtime inventory differs '+k)
# Run exact archived validators using only immutable saved outputs, not commands.
def archived_command(name,*args):return safe(prior,name+'.stdout').read_bytes()
def archived_write(name,value):need(value==load(safe(prior,name)),'R2 replay projection differs '+name)
validation={**ctx,'run':prior,'probes':checked(prior,'migration-probes'),'work':checked(prior,'scratch/nni-manager-migration-candidate'),'command':archived_command,'write':archived_write}
source=safe(ctx['submission_root'],'driver.sh').read_text();pblocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",source,re.M|re.S);need(len(pblocks)==2,'submission controller count differs');validation['submission_ast']=ast.parse(pblocks[0])
funcs=('qualify_application','qualify_registry','migration_azure','migration_provisioning','migration_rest','migration_callers','migration_application','migration_registry')
found=[n for n in controller.body if isinstance(n,ast.FunctionDef) and n.name in funcs];need(len(found)==len(funcs),'R2 validator coverage differs')
exec(compile(ast.Module(body=found,type_ignores=[]),'pinned-R2-qualifiers','exec'),validation)
replayed={}
for name,func in [('azure-wire','migration_azure'),('rest','migration_rest'),('provisioning','migration_provisioning'),('legacy-caller','migration_callers'),('reusable-application','migration_application'),('registry','migration_registry')]:
    result=validation[func]();need(result==groups['migration-'+name]['result'],'R2 qualifier result differs '+name);replayed[name]=result
write('migration-r2-runtime-replay.json',{'status':'REUSED_R2_NOT_EXECUTED','results':replayed,'commands_verified':len(receipts),'groups':groups})
print('R2 all six runtime qualifiers replayed PASS; no runtime re-executed',flush=True)
# Production-integration publication candidate. No checkout, ref or host object writes.
import os, shutil, subprocess, stat, time, signal
from pathlib import PurePosixPath
TOPIC='59d4fa29a4618450255f110c5d5413a3d17e1081'
PARENT='acf7de13cc88a0053698d091d84c91dfb3448ee0'
RECOVERY='milestone2-manager-migration-r2-recovery-8ne8VE'
REC_MAN='57395d45a199857c73616bccff1621a98378d99584af3134db0487d9c9c3f582'
REC_ZIP='020d51c8abbeaff93286f0500cb8138fb3f501d6f8260dcf402fb96c49d9e4ad'
recovery=checked(root,RECOVERY)
rec_entries=ctx['pinned_manifest'](recovery,'runtime-evidence.sha256',REC_MAN,75)
need(rec_entries['driver.sh']=='54e1bd599cc50fa2e1e056b529c68f2286ffe5fc98d898be525b2b02273d9da8','recovery driver differs')
need(safe(recovery,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','recovery exit differs')
rec_summary=load(safe(recovery,'summary.json'))
need(rec_summary['status']=='COLLECTED_NOT_ACCEPTED' and rec_summary['r2_manifest_sha256']==manifest and rec_summary['replayed_runtime_groups']==6 and rec_summary['recovery_runtime_executions']==0 and rec_summary['migration_candidate_sha256']==entries['migration-inventory-before.json'],'recovery summary differs')
need(load(safe(recovery,'migration-r2-runtime-replay.json'))==load(safe(run,'migration-r2-runtime-replay.json')),'archived recovery replay differs')
def recovery_preserve(label):
    ctx['check_artifacts'](recovery,rec_entries,{'runtime-evidence.sha256':REC_MAN})
    write('accepted-recovery-'+label+'.json',{'manifest':REC_MAN,'artifacts':len(rec_entries),'archive':ctx['optional_zip'](RECOVERY+'.zip',REC_ZIP)})
recovery_preserve('before')
# Historical preservation is performed before and after new work by the original controller.
ctx['physical_all']('before');ctx['historical']('before')
print('Reconstructing exact tracked manager production candidate',flush=True)
node,_=ctx['ns']['toolchain']()
scratch=run/'scratch';scratch.mkdir();work=scratch/'production-manager';work.mkdir();home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
env={k:v.replace(str(prior),str(run)) for k,v in load(safe(prior,'candidate-environment.json')).items()}
need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','publication env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('publication-environment.json',env)
git_env={**env,'GIT_OPTIONAL_LOCKS':'0','GIT_CONFIG_COUNT':'0'}
def git_read(*args):return subprocess.check_output(['/usr/bin/git','-C',str(repo),*args],env=git_env)
need(git_read('rev-parse',TOPIC+'^').decode().strip()==PARENT,'publication base parent differs')
need(set(git_read('diff','--name-only',PARENT,TOPIC).decode().splitlines())=={'ROADMAP.md','modernization/WP04-manager-webui.md','modernization/build/B03.md'},'publication documentation scope differs')
base={}
for line in git_read('ls-tree','-r','-z',TOPIC,'--','ts/nni_manager').split(b'\0'):
    if not line:continue
    meta,path=line.split(b'\t',1);mode,kind,oid=meta.decode().split();rel=path.decode().removeprefix('ts/nni_manager/')
    need(path.decode()=='ts/nni_manager/'+rel and kind=='blob' and mode in ('100644','100755') and rel not in base and PurePosixPath(rel).as_posix()==rel and '..' not in PurePosixPath(rel).parts and not PurePosixPath(rel).is_absolute(),'unsafe tracked source')
    base[rel]=(mode,oid)
need(len(base)==235,'tracked manager source count differs')
base_rows=load(safe(prior,'integrated-source-identities.json'));migration_rows=load(safe(prior,'migration-source-identities.json'))
first={r['path'].removeprefix('ts/nni_manager/'):r for r in base_rows}
last={**first,**{r['path'].removeprefix('ts/nni_manager/'):r for r in migration_rows}}
need(len(last)==56,'source overlay coverage differs')
for rel,row in first.items():need(row['previous_git_blob']==(base[rel][1] if rel in base else None),'original source base differs '+rel)
for row in migration_rows:
    rel=row['path'].removeprefix('ts/nni_manager/')
    need(row['previous_git_blob']==(first[rel]['git_blob'] if rel in first else base[rel][1] if rel in base else None),'migration overlay base differs '+rel)
oldwork=checked(prior,'scratch/nni-manager-migration-candidate');oldtree=load(safe(prior,'migration-inventory-before.json'))
source_paths=set(base)|set(last)
need(source_paths=={k for k,v in oldtree.items() if v['kind']=='file' and not k.startswith(('node_modules/','dist/','emitted/'))} and len(source_paths)==252,'untracked or missing candidate source')
def blob_id(b):return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
mode_map={};source_map={}
for rel in sorted(source_paths):
    row=last.get(rel);b=safe(prior,row['archive']).read_bytes() if row else git_read('cat-file','blob',base[rel][1]);want=row['git_blob'] if row else base[rel][1]
    need(blob_id(b)==want and sha(b)==oldtree[rel]['sha256'] and len(b)==oldtree[rel]['size'] and safe(oldwork,rel).read_bytes()==b,'publication source identity differs '+rel)
    dest=work/rel;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(b);dest.chmod(oldtree[rel]['mode']);mode_map[rel]=base.get(rel,('100644',None))[0];source_map[rel]=want
need(sum(source_map[k]!=base.get(k,(None,None))[1] for k in source_map)==38,'production source delta differs')
# Retain tested probes as durable, explicit integration tests. No fixture output in source tree.
probe_dir=work/'test/integration/httpMigration';probe_dir.mkdir(parents=True)
probe_sources={'azure-migration-probe.cjs':'migration-probes/azure-migration-probe.cjs','provisioning-probe.cjs':'migration-probes/provisioning-probe.cjs','integration-probe.mjs':'integration-probe.mjs','provider-probe.mjs':'provider-probe.mjs','oidc-integrated-probe.mjs':'oidc-integrated-probe.mjs','oidc-compat-probe.mjs':'oidc-compat-probe.mjs'}
probe_pins=[]
for name,artifact in probe_sources.items():
    original_probe=safe(prior,artifact).read_bytes();need(sha(original_probe)==entries[artifact],'archived probe differs '+name)
    changed_probe=original_probe.replace(b"'emitted/common",b"'dist/common") if name.endswith('.mjs') else original_probe
    need(b'emitted/' not in changed_probe and b'/home/' not in changed_probe,'probe retains diagnostic-only path '+name)
    (probe_dir/name).write_bytes(changed_probe)
    probe_pins.append({'name':name,'original_sha256':sha(original_probe),'sha256':sha(changed_probe)})
write('publication-probe-identities.json',probe_pins)
# Exact archived qualification predicates, now independent of the diagnostic layout.
qualifier_names=('migration_azure','migration_provisioning','qualify_integration','qualify_provider','qualify_oidc_integrated','qualify_oidc_compat')
qualifiers={n.name:ast.get_source_segment(blocks[0],n) for n in controller.body if isinstance(n,ast.FunctionDef) and n.name in qualifier_names}
need(set(qualifiers)==set(qualifier_names),'durable qualification coverage differs')
runner=r'''# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.
# Explicit loopback integration suite. Run after the manager build in a network-isolated test environment.
import hashlib,json,os,re,subprocess,sys
from pathlib import Path
probes=Path(__file__).resolve().parent
work=probes.parents[2]
assert Path.cwd()==work and len(sys.argv)==3
node=Path(sys.argv[1]);run=Path(sys.argv[2]).resolve()
assert node.is_absolute() and node.is_file() and run.is_dir() and not run.is_relative_to(work)
route_names=('direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect')
sdk_crds=[('kubeflow.org',v,p) for p in ('tfjobs','pytorchjobs') for v in ('v1alpha2','v1beta1','v1beta2','v1')]+[('frameworkcontroller.microsoft.com','v1','frameworks')]
def need(ok,msg):
    if not ok:raise RuntimeError(msg)
def sha(b):return hashlib.sha256(b).hexdigest()
def digest(p):return sha(p.read_bytes())
def write(name,value):
    with (run/name).open('x') as f:json.dump(value,f,indent=2,sort_keys=True);f.write('\n')
def command(name,args,timeout,active=False):
    with (run/(name+'.stdout')).open('xb') as o,(run/(name+'.stderr')).open('xb') as e:
        code=subprocess.run(list(map(str,args)),cwd=work,stdout=o,stderr=e,timeout=timeout).returncode
    write(name+'-exit.json',{'exit':code,'stdout_sha256':digest(run/(name+'.stdout')),'stderr_sha256':digest(run/(name+'.stderr'))})
    need(code==0,'probe process failed '+name)
    return (run/(name+'.stdout')).read_bytes()
'''
# The original provider predicates identify the probe in the report directory;
# only their file location changes, not any assertion.
for name in qualifier_names:
    source=qualifiers[name]
    for probe_name in probe_sources:
        source=source.replace("digest(run/'"+probe_name+"')","digest(probes/'"+probe_name+"')")
    runner+='\n'+source+'\n'
runner+=r'''
def kube(name,qualify):
    file=probes/(name+'-probe.mjs')
    command(name+'-syntax',[node,'--check',file],30)
    raw=command(name+'-tests',[node,file],420,True)
    need(not (run/(name+'-tests.stderr')).read_bytes() and not any(x in raw for x in (b'fixture-raw-token',b'fixture-exec-',b'fixture-basic-pass',b'fixture-refresh-',b'fixture-oidc-secret',b'synthetic-secret',b'fixture-access',b'fixture-proxy-secret')),'credential leakage or stderr '+name)
    report=json.loads(raw);write(name+'-observations.json',report)
    return qualify(report)
results={}
for name,fn in [('azure',migration_azure),('provisioning',migration_provisioning),('configuration',lambda:kube('integration',qualify_integration)),('basic-exec',lambda:kube('provider',qualify_provider)),('oidc',lambda:kube('oidc-integrated',qualify_oidc_integrated)),('oidc-compatibility',lambda:kube('oidc-compat',qualify_oidc_compat))]:
    try:results[name]={'status':'PASS','result':fn()}
    except (RuntimeError,AssertionError,ValueError,KeyError,subprocess.SubprocessError) as error:results[name]={'status':'BLOCKED','reason':str(error)[:500]}
    print(name,results[name]['status'],flush=True)
write('integration-results.json',results)
sys.exit(0 if all(x['status']=='PASS' for x in results.values()) else 1)
'''
# probes.parents[2] is manager/test? parents: httpMigration -> integration -> test -> manager.
# For a Path pointing at httpMigration itself, parents[2] is manager.
ast.parse(runner);(probe_dir/'run.py').write_text(runner)
(probe_dir/'README.md').write_text('''# Manager HTTP migration integration regressions\n\nAfter a clean manager build, run from `ts/nni_manager` using the pinned Node interpreter and a fresh output directory outside the source tree:\n\n```sh\npython3 -I -B test/integration/httpMigration/run.py /absolute/path/to/node /absolute/path/to/empty-report-directory\n```\n\nUse a disposable HOME/TMPDIR and a network namespace that allows loopback only. These POSIX loopback fixtures require OpenSSL. They use synthetic credentials and do not contact Kubernetes, Azure or an identity provider. The runner retains raw output and independently qualifies every scenario; a failing group is not a pass. Azure teardown injection and provisioning host boundaries are fixture controls, not live-service validation. Run the existing TypeScript transport and REST suites as well.\n''')
for p in sorted(probe_dir.iterdir()):
    rel=p.relative_to(work).as_posix();mode_map[rel]='100644';source_map[rel]=blob_id(p.read_bytes())
# A private Git object database and index produce an exact source patch, with no writes to the integration repo.
gitdir=scratch/'publication.git';subprocess.run(['/usr/bin/git','init','--bare','--object-format=sha1',str(gitdir)],env=git_env,check=True,stdout=subprocess.DEVNULL)
common=Path(git_read('rev-parse','--path-format=absolute','--git-common-dir').decode().strip());need((common/'objects').is_dir(),'source object database missing')
private_env={**git_env,'GIT_ALTERNATE_OBJECT_DIRECTORIES':str(common/'objects'),'GIT_INDEX_FILE':str(scratch/'publication.index')}
def git_private(*args,input=None,environment=None):return subprocess.check_output(['/usr/bin/git','--git-dir='+str(gitdir),*args],input=input,env=environment or private_env)
git_private('read-tree',TOPIC);changed=[];export=run/'publication-sources';export.mkdir()
for rel,want in sorted(source_map.items()):
    if want==base.get(rel,(None,None))[1]:continue
    b=(work/rel).read_bytes();got=git_private('hash-object','-w','--stdin',input=b).decode().strip();need(got==want,'private object mismatch '+rel)
    path='ts/nni_manager/'+rel;git_private('update-index','--add','--cacheinfo',mode_map[rel],got,path)
    dest=export/rel;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(b)
    changed.append({'path':path,'mode':mode_map[rel],'old_blob':base.get(rel,(None,None))[1],'blob':got,'sha256':sha(b),'bytes':len(b),'archive':'publication-sources/'+rel})
need(len(changed)==46,'publication changed path count differs')
need(set(git_private('diff','--cached','--name-only','--no-renames',TOPIC).decode().splitlines())=={r['path'] for r in changed},'publication scope differs')
tree=git_private('write-tree').decode().strip();patch=git_private('diff','--cached','--binary','--full-index','--no-ext-diff','--no-renames',TOPIC,'--','ts/nni_manager')
need(bool(patch),'empty publication patch');(run/'production-candidate.patch').write_bytes(patch)
roundtrip={**private_env,'GIT_INDEX_FILE':str(scratch/'roundtrip.index')};git_private('read-tree',TOPIC,environment=roundtrip)
git_private('apply','--cached','--binary','--whitespace=nowarn','-',input=patch,environment=roundtrip)
need(git_private('write-tree',environment=roundtrip).decode().strip()==tree,'publication patch roundtrip differs')
write('publication-source-identities.json',{'base':TOPIC,'tree':tree,'patch_sha256':sha(patch),'paths':changed,'manager_sources':len(source_map)})
need(source_map['package.json']==base['package.json'][1] and source_map['package-lock.json']==base['package-lock.json'][1],'dependency graph changed')
# Clean build: copy only exact verified installed dependencies, never generated code.
shutil.copytree(oldwork/'node_modules',work/'node_modules',symlinks=True,copy_function=shutil.copy2)
for parent,dirs,files in os.walk(work/'node_modules',followlinks=False):
    for name in dirs+files:
        p=Path(parent)/name
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'dependency symlink escapes')
pre=inventory(work,'stage_inventory');need({k:v for k,v in pre.items() if k=='node_modules' or k.startswith('node_modules/')}=={k:v for k,v in oldtree.items() if k=='node_modules' or k.startswith('node_modules/')},'copied dependency identity differs')
need(not (work/'dist').exists() and not (work/'emitted').exists(),'build not clean')
write('publication-prebuild-inventory.json',pre)
namespace=safe(prior,'namespace-controller.py').read_text();marker="'migration-registry-tests-namespace.json')";need(namespace.count(marker)==1,'namespace marker differs')
labels=('publication-transport-tests','publication-rest-tests','publication-rest-server-tests','publication-manager-tests','publication-dispatcher-tests','publication-durable-tests')
namespace=namespace.replace(marker,"'migration-registry-tests-namespace.json',"+','.join(repr(x+'-namespace.json') for x in labels)+')');ast.parse(namespace);(run/'publication-namespace.py').write_text(namespace)
ip=shutil.which('ip',path='/usr/sbin:/usr/bin:/sbin:/bin');unshare=shutil.which('unshare',path='/usr/bin:/bin');need(ip and unshare,'namespace tools missing')
publication_groups={}
def cmd(label,args,timeout,active=False,mocha=False):
    stdout=run/(label+'.stdout');stderr=run/(label+'.stderr');net=run/(label+'-namespace.json')
    argv=[unshare,'--user','--map-root-user','--net','--pid','--fork','--mount-proc','--kill-child','--','/usr/bin/python3','-I','-B',str(run/'publication-namespace.py'),str(net),ip,*map(str,args)]
    group_home=home/label;group_home.mkdir();group_tmp=tmp/label;group_tmp.mkdir();command_env={**env,'HOME':str(group_home),'TMPDIR':str(group_tmp)};start=time.monotonic_ns()
    with stdout.open('xb') as o,stderr.open('xb') as e:
        with subprocess.Popen(argv,cwd=work,env=command_env,stdout=o,stderr=e,start_new_session=True) as proc:
            try:code=proc.wait(timeout=timeout)
            except subprocess.TimeoutExpired:
                try:os.killpg(proc.pid,signal.SIGKILL)
                except ProcessLookupError:pass
                proc.wait();code=124
    row={'name':label,'argv':argv,'exit':code,'elapsed_monotonic_ns':time.monotonic_ns()-start,'stdout_sha256':digest(stdout),'stderr_sha256':digest(stderr)}
    with (run/'publication-command-receipts.jsonl').open('a') as f:f.write(json.dumps(row,sort_keys=True)+'\n')
    need(net.is_file(),'missing namespace receipt '+label);network=load(net);need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'publication namespace differs '+label)
    if active:
        snap=load(safe(run,label+'-loopback-active.json'));need([x['ifname'] for x in snap['links']]==['lo'] and 'UP' in snap['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in snap['routes4']+snap['routes6']),'active namespace differs')
    tmp_state=inventory(group_tmp,'stage_inventory');write(label+'-temporary-state.json',tmp_state)
    if not tmp_state:group_tmp.rmdir()
    result={'status':'PASS' if code==0 and not tmp_state else 'BLOCKED','receipt':row,'temporary_entries':len(tmp_state)}
    if mocha:
        plain=re.sub(r'\x1b\[[0-9;]*m','',stdout.read_text(errors='replace'));m=re.search(r'\b(\d+) passing\b',plain)
        result['passing']=int(m.group(1)) if m else 0
        if not m or not int(m.group(1)) or (label=='publication-rest-tests' and int(m.group(1))!=9) or (label=='publication-rest-server-tests' and int(m.group(1))!=14) or re.search(r'\b[1-9][0-9]* (?:pending|failing)\b',plain):result['status']='BLOCKED'
    publication_groups[label]=result;write(label+'-result.json',result);print(label,code,result['status'],flush=True);return result['status']=='PASS'
print('Full clean manager build, lint and integrated regression batches',flush=True)
eslint=work/'node_modules/eslint/bin/eslint.js';tsc=work/'node_modules/typescript/bin/tsc'
cmd('publication-affected-lint',[node,eslint,'--max-warnings=0','--no-ignore',*sorted(r['path'].removeprefix('ts/nni_manager/') for r in changed if r['path'].endswith('.ts') and '/test/' not in r['path'])],240)
cmd('publication-full-lint',[node,eslint,'.','--ext','.ts','--max-warnings=0'],300)
built=cmd('publication-build',[node,tsc,'--project',work/'tsconfig.json','--noEmitOnError','--incremental','false','--pretty','false'],420)
compiled=inventory(work,'stage_inventory');write('publication-compiled-inventory.json',compiled)
need(all(compiled.get(k)==v for k,v in pre.items()) and all(k=='dist' or k.startswith('dist/') for k in set(compiled)-set(pre)),'build modified input files')
old_dist={k:v for k,v in oldtree.items() if k=='dist' or k.startswith('dist/')};new_dist={k:v for k,v in compiled.items() if k=='dist' or k.startswith('dist/')}
write('publication-compiled-equivalence.json',{'identical':old_dist==new_dist,'prior_entries':len(old_dist),'fresh_entries':len(new_dist),'changed':sorted(k for k in old_dist.keys()&new_dist.keys() if old_dist[k]!=new_dist[k]),'added':sorted(new_dist.keys()-old_dist.keys()),'removed':sorted(old_dist.keys()-new_dist.keys())})
# No diagnostic-only imports or legacy packages in the tracked runtime source.
legacy=[]
for rel in source_paths:
    if rel.endswith('.ts'):
        data=(work/rel).read_text()
        for match in re.finditer(r"(?:from\s+|require\s*\(\s*|import\s*\(\s*)['\"](?:azure-storage|kubernetes-client|request|request-promise)(?:/[^'\"]*)?['\"]",data):legacy.append({'path':rel,'import':match.group()})
write('publication-legacy-imports.json',legacy)
# Keep tests in one consolidated execution, but separate independent failures.
if built:
    suite=[node,work/'test/run.js','mocha']
    transport=sorted(k for k in source_paths if re.fullmatch(r'test/common/http[^/]*\.test\.ts',k));need(len(transport)==11,'transport regression coverage differs')
    cmd('publication-transport-tests',[*suite,*transport],600,True,True)
    cmd('publication-rest-tests',[*suite,'test/rest_server/nni_manager_handlers.test.ts'],240,True,True)
    cmd('publication-rest-server-tests',[*suite,'test/rest_server/rest_server.test.ts'],240,True,True)
    cmd('publication-launcher-tests',[node,'--test','test/run.test.js'],90)
    cmd('publication-manager-tests',[*suite,'test/core/managerHarness.test.ts','test/core/dispatcherProcess.test.ts','test/core/idleShutdown.test.ts'],300,True,True)
    cmd('publication-dispatcher-tests',[*suite,'test/training_service/reusable/trialDispatcher.test.ts'],600,True,True)
    reports=run/'durable-integration-reports';reports.mkdir()
    cmd('publication-durable-tests',['/usr/bin/python3','-I','-B',probe_dir/'run.py',node,reports],3000,True)
    if (reports/'integration-results.json').is_file():
        durable=load(reports/'integration-results.json');need(set(durable)=={'azure','provisioning','configuration','basic-exec','oidc','oidc-compatibility'},'durable result coverage differs')
        need((publication_groups['publication-durable-tests']['status']=='PASS')==all(x['status']=='PASS' for x in durable.values()),'durable exit mismatch')
    else:durable={}
else:durable={}
# Explicitly retain all filesystem effects. No removal or exclusion to obtain green.
after=inventory(work,'stage_inventory');write('publication-inventory-after.json',after)
delta={'changed':sorted(k for k in compiled.keys()&after.keys() if compiled[k]!=after[k]),'added':sorted(after.keys()-compiled.keys()),'removed':sorted(compiled.keys()-after.keys())};write('publication-runtime-delta.json',delta)
required=('publication-affected-lint','publication-full-lint','publication-build','publication-transport-tests','publication-rest-tests','publication-rest-server-tests','publication-launcher-tests','publication-manager-tests','publication-dispatcher-tests','publication-durable-tests')
ready=all(publication_groups.get(k,{}).get('status')=='PASS' for k in required) and old_dist==new_dist and not legacy and not any(delta.values())
# This is a publication candidate, not final acceptance. Prior runtime groups are reused only on exact source/dependency/emitted-dist equivalence.
write('publication-result.json',{'status':'COLLECTED_NOT_ACCEPTED' if ready else 'INCOMPLETE','base':TOPIC,'candidate_tree':tree,'changed_paths':len(changed),'patch_sha256':sha(patch),'groups':publication_groups,'durable':durable,'r2_runtime_reuse':'REUSED_VERIFIED_NOT_EXECUTED' if old_dist==new_dist else 'NOT_QUALIFIED_DIST_DIFFERS','limits':['No repository ref or checkout modification. Publication patch requires independent review.','No claim of live Kubernetes/Azure, real Python manager/HPO, platform/provider compatibility, clean install/audit or final CI; all remain mandatory.','Durable probes are explicit POSIX loopback integration tests; CI registration remains pending.']})
recovery_preserve('after')
print('Production candidate patch and build/regression results collected; final preservation follows',flush=True)
ctx['physical_all']('after');ctx['historical']('after')
for name in ('failed_deployment_scratch','failed_reusable_scratch','failed_reusable_r2_scratch','verify_original','submission_preserve','milestone_r1_preserve','milestone_r2_preserve','credential_preserve','credential_r2_preserve','basic_exec_preserve','basic_exec_r2_preserve','oidc_integrated_preserve','oidc_compat_preserve','registry_r1_preserve','registry_r2_preserve','migration_r1_preserve'):
    ctx[name]('after')
preserve('after')
write('repository-recovery-after.json',ctx['state_check']());ctx['ns']['toolchain']()
need(digest(Path('/usr/bin/openssl'))==load(safe(ctx['old'],'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(ctx['memory']('after')['vmstat']==ctx['mem']['vmstat'],'OOM kill counter changed during recovery')
write('summary.json',{'classification':'manager-production-integration-publication-candidate','status':'COLLECTED_NOT_ACCEPTED' if ready else 'INCOMPLETE','publication':load(safe(run,'publication-result.json')),'r2_manifest_sha256':manifest,'accepted_recovery_manifest':REC_MAN,'replayed_runtime_groups':6,'historical_manifest_count_per_pass':183,'physical_plan_count_per_pass':187,'original_r2_final_oom_sample':'MISSING_RETAINED','new_runtime_outcomes':0})
print('Production integration collection complete; independent review pending',flush=True)
PY
statuses=("${PIPESTATUS[@]}")
set -e
printf 'controller\t%s\ntee\t%s\n' "${statuses[0]}" "${statuses[1]}" > "$run/test-exits.tsv"
python3 -I -B - "$run" <<'PY'
import hashlib,os,sys,tempfile,zipfile,stat
from pathlib import Path
r=Path(sys.argv[1]); m=r/'runtime-evidence.sha256'; z=r.with_suffix('.zip'); assert not m.exists() and not m.is_symlink() and not z.exists() and not z.is_symlink()
files={}
def walk_error(error): raise error
for directory,dirs,names in os.walk(r,followlinks=False,onerror=walk_error):
    base=Path(directory)
    if base==r and 'scratch' in dirs: dirs.remove('scratch')
    for name in dirs:
        p=base/name; assert p.is_dir() and not p.is_symlink(),p
    for name in names:
        p=base/name; assert p.is_file() and not p.is_symlink(),p
        rel=p.relative_to(r).as_posix(); assert rel not in files; files[rel]=p
files=dict(sorted(files.items()))
def sha(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
expected={}
with m.open('x',encoding='utf-8',newline='\n') as f:
    for i,(n,p) in enumerate(files.items(),1):
        h=sha(p);expected[n]=h;f.write(f'{h}  {n}\n')
        if i%100==0: print(f'Manifest {i}/{len(files)} artifacts',flush=True)
    f.flush();os.fsync(f.fileno())
expected[m.name]=sha(m);files[m.name]=m
fd,tmpname=tempfile.mkstemp(prefix='.'+r.name+'-',suffix='.zip.partial',dir=r.parent);os.close(fd);tmp=Path(tmpname)
print(f'Packaging {len(files)} members to {tmp}',flush=True)
with zipfile.ZipFile(tmp,'w',compression=zipfile.ZIP_DEFLATED) as a:
    for i,(n,p) in enumerate(files.items(),1):
        a.write(p,n)
        if i%100==0: print(f'Packed {i}/{len(files)} members',flush=True)
with zipfile.ZipFile(tmp) as a:
    infos=a.infolist();names=[i.filename for i in infos]
    assert len(names)==len(set(names))==len(files) and set(names)==set(files)
    assert all(not i.is_dir() and stat.S_IFMT(i.external_attr>>16)==stat.S_IFREG for i in infos)
    for i,(n,p) in enumerate(files.items(),1):
        with a.open(n) as f: assert hashlib.file_digest(f,'sha256').hexdigest()==expected[n],n
        assert sha(p)==expected[n],n
        if i%100==0: print(f'ZIP verified {i}/{len(files)} members',flush=True)
with tmp.open('rb') as f: os.fsync(f.fileno())
zip_sha=sha(tmp);os.link(tmp,z);tmp.unlink()
print(f'Manifest SHA-256: {expected[m.name]}\nZIP: {z} ({len(files)} members)\nZIP SHA-256: {zip_sha}')
print(f'UPLOAD: {z} ({z.stat().st_size} bytes)')


PY
printf 'Evidence directory: %s\n' "$run"
if (( statuses[0] != 0 || statuses[1] != 0 )); then
    printf 'Production integration collection INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'Production integration collection finished; independent acceptance pending.\n'
