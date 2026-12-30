#!/usr/bin/env bash
# Milestone 2: preservation-only recovery for immutable R2 evidence.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-milestone2-manager-migration-r2-recovery.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/milestone2-manager-migration-r2-recovery-XXXXXX")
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
ctx['physical_all']('before');ctx['historical']('before');ctx['physical_all']('after');ctx['historical']('after')
for name in ('failed_deployment_scratch','failed_reusable_scratch','failed_reusable_r2_scratch','verify_original','submission_preserve','milestone_r1_preserve','milestone_r2_preserve','credential_preserve','credential_r2_preserve','basic_exec_preserve','basic_exec_r2_preserve','oidc_integrated_preserve','oidc_compat_preserve','registry_r1_preserve','registry_r2_preserve','migration_r1_preserve'):
    ctx[name]('after')
preserve('after')
write('repository-recovery-after.json',ctx['state_check']());ctx['ns']['toolchain']()
need(digest(Path('/usr/bin/openssl'))==load(safe(ctx['old'],'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(ctx['memory']('after')['vmstat']==ctx['mem']['vmstat'],'OOM kill counter changed during recovery')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'manager-migration-r2-preservation-recovery','r2_manifest_sha256':manifest,'r2_archive_sha256':archive,'r2_original_controller_exit':1,'r2_original_final_oom_sample':'MISSING_RETAINED','recovery_runtime_executions':0,'replayed_runtime_groups':6,'physical_plan_count_per_pass':187,'historical_manifest_count_per_pass':183,'migration_candidate_sha256':entries['migration-inventory-before.json'],'limits':['Preservation and exact archived qualification only; R2 original status unchanged. No production publication, live service validation or waiver.']})
print('R2 preservation recovery complete; independent acceptance pending',flush=True)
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
    printf 'Manager migration collection INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'Manager migration collection finished; independent acceptance pending.\n'
