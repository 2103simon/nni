#!/usr/bin/env bash
# Milestone 4: exact production publication and final CI registration.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-milestone4-publication-final-ci.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/milestone4-publication-final-ci-XXXXXX")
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

# Final publication: use the already accepted immutable 46-path artifact, never
# reconstruct from an unverified working tree. CI adds three separate test files.
import os, shutil, subprocess, time, signal, zipfile, stat
BASE='59d4fa29a4618450255f110c5d5413a3d17e1081'
DOCS='0e959c076bb9a167824af615b8dec7900ba59b72'
M3='milestone3-manager-production-integration-F3umCj'
M3_MAN='6ca9013468235074677f5409780d3c9a4e6086878d600eb3b9fcecb533e8c235'
M3_ZIP='5976fabd36a6d106dc6370a64ece63f9597a1b04298f649c50c30ed5714d0420'
M3_TREE='e248faa05589f0a3ec78fadc9c927efed37671de'
M3_PATCH='89027f9ab10f19d61713bac0f12d116e1c42202ba4c2f5c0df83655c4a9eeab9'
M3_INV='beb327bcec6a0a432b9b2d9d897fc61daa57547653042438e49ab6e5566d4b75'
m3=checked(root,M3)
m3_entries=ctx['pinned_manifest'](m3,'runtime-evidence.sha256',M3_MAN,236)
need(m3_entries['driver.sh']=='fd97ee714819a21ca81158861cb239dd5c07b591a8d78afa0041ceec1adbb4b6','milestone 3 driver differs')
need(safe(m3,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','milestone 3 exit differs')
need(m3_entries['publication-compiled-inventory.json']==m3_entries['publication-inventory-after.json']==M3_INV,'milestone 3 inventory pin differs')
def m3_preserve(phase):
    ctx['check_artifacts'](m3,m3_entries,{'runtime-evidence.sha256':M3_MAN})
    a=ctx['optional_zip'](M3+'.zip',M3_ZIP)
    if a['present']:
        with zipfile.ZipFile(safe(root,M3+'.zip')) as z:
            infos=z.infolist()
            names=[i.filename for i in infos]
            expected={**m3_entries,'runtime-evidence.sha256':M3_MAN}
            need(len(names)==len(set(names))==len(expected) and set(names)==set(expected),'milestone 3 ZIP coverage differs')
            for i in infos:
                need(stat.S_ISREG(i.external_attr>>16) and sha(z.read(i))==expected[i.filename],'milestone 3 ZIP member differs')
    live=inventory(checked(m3,'scratch/production-manager'),'stage_inventory')
    need(len(live)==22401 and sha(canonical(live))==M3_INV,'milestone 3 live candidate differs')
    result={'manifest':M3_MAN,'artifacts':236,'candidate':M3_INV,'entries':len(live),'archive':a}
    if phase=='after':
        b=load(safe(run,'milestone3-preservation-before.json'))
        need({k:v for k,v in b.items() if k!='archive'}=={k:v for k,v in result.items() if k!='archive'},'milestone 3 preservation changed')
    write('milestone3-preservation-'+phase+'.json',result)
    print('Milestone 3 artifacts and live production tree '+phase+' PASS',flush=True)
m3_preserve('before')
publication=load(safe(m3,'publication-result.json'))
need(publication['status']=='COLLECTED_NOT_ACCEPTED' and publication['base']==BASE and publication['candidate_tree']==M3_TREE and publication['patch_sha256']==M3_PATCH and publication['changed_paths']==46 and len(publication['groups'])==10 and all(g['status']=='PASS' for g in publication['groups'].values()) and len(publication['durable'])==6 and all(g['status']=='PASS' for g in publication['durable'].values()),'accepted publication projection differs')
need(load(safe(m3,'publication-compiled-equivalence.json'))=={'identical':True,'prior_entries':188,'fresh_entries':188,'changed':[],'added':[],'removed':[]} and not any(load(safe(m3,'publication-runtime-delta.json')).values()) and not load(safe(m3,'publication-legacy-imports.json')),'accepted build projection differs')
for name,g in publication['groups'].items():
    row=g['receipt']
    need(row['name']==name and row['exit']==0 and g['temporary_entries']==0,'publication exit differs')
    for stream in ('stdout','stderr'):need(row[stream+'_sha256']==m3_entries[name+'.'+stream],'publication command output differs')
    network=load(safe(m3,name+'-namespace.json'))
    need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'publication namespace differs')
identity=load(safe(m3,'publication-source-identities.json'))
rows=identity['paths']
need(identity['base']==BASE and identity['tree']==M3_TREE and identity['patch_sha256']==M3_PATCH and identity['manager_sources']==260 and len(rows)==len({r['path'] for r in rows})==46,'publication source projection differs')
patch=safe(m3,'production-candidate.patch').read_bytes()
need(sha(patch)==M3_PATCH,'production patch differs')
scratch=run/'scratch';scratch.mkdir()
gitdir=scratch/'publication.git'
git_env={'PATH':'/usr/bin:/bin','HOME':str(scratch),'LANG':'C.UTF-8','LC_ALL':'C.UTF-8','GIT_CONFIG_NOSYSTEM':'1','GIT_CONFIG_GLOBAL':'/dev/null','GIT_OPTIONAL_LOCKS':'0','GIT_CONFIG_COUNT':'0'}
def git_read(*args):
    return subprocess.check_output(['/usr/bin/git','-C',str(repo),*args],env=git_env)
need(git_read('rev-parse',DOCS+'^').decode().strip()==BASE,'new documentation parent differs')
need(set(git_read('diff','--name-only',BASE,DOCS).decode().splitlines())=={'ROADMAP.md','modernization/WP04-manager-webui.md','modernization/build/B03.md'},'new documentation scope differs')
common=Path(git_read('rev-parse','--path-format=absolute','--git-common-dir').decode().strip())
need((common/'objects').is_dir(),'repository object database missing')
subprocess.run(['/usr/bin/git','init','--bare','--object-format=sha1',str(gitdir)],env=git_env,check=True,stdout=subprocess.DEVNULL)
private_env={**git_env,'GIT_ALTERNATE_OBJECT_DIRECTORIES':str(common/'objects'),'GIT_INDEX_FILE':str(scratch/'publication.index')}
def gp(*args,input=None,environment=None):
    return subprocess.check_output(['/usr/bin/git','--git-dir='+str(gitdir),*args],input=input,env=environment or private_env)
def blob(b):return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
gp('read-tree',BASE)
gp('apply','--cached','--binary','--whitespace=nowarn','-',input=patch)
need(gp('write-tree').decode().strip()==M3_TREE,'accepted entire tree differs')
need(set(gp('diff','--cached','--name-only','--no-renames',BASE).decode().splitlines())=={r['path'] for r in rows},'accepted patch scope differs')
for row in rows:
    path=row['path'];need(path.startswith('ts/nni_manager/') and row['archive']=='publication-sources/'+path.removeprefix('ts/nni_manager/'),'source path differs')
    b=safe(m3,row['archive']).read_bytes()
    need(len(b)==row['bytes'] and sha(b)==row['sha256'] and blob(b)==row['blob'] and gp('show',':'+path)==b,'accepted blob differs '+path)
gp('read-tree',DOCS)
gp('apply','--cached','--binary','--whitespace=nowarn','-',input=patch)
source_tree=gp('write-tree').decode().strip()
need(gp('rev-parse',source_tree+':ts/nni_manager')==gp('rev-parse',M3_TREE+':ts/nni_manager'),'source tree differs after documentation rebase')
need(set(gp('diff','--cached','--name-only','--no-renames',DOCS).decode().splitlines())=={r['path'] for r in rows},'source rebase scope differs')
# Use maintainer's configured Git identity, without copying personal data to logs.
def git_identity(key):
    value=subprocess.check_output(['/usr/bin/git','-C',str(repo),'config','--get',key],text=True).strip()
    need(bool(value) and '\n' not in value and '\r' not in value,'Git identity missing or invalid')
    return value
author=git_identity('user.name');email=git_identity('user.email')
commit_env={**private_env,'GIT_AUTHOR_NAME':author,'GIT_AUTHOR_EMAIL':email,'GIT_COMMITTER_NAME':author,'GIT_COMMITTER_EMAIL':email}
source_commit=gp('commit-tree',source_tree,'-p',DOCS,'-m','fix: publish verified Kubernetes Azure Files and REST manager migration',environment=commit_env).decode().strip()
# Explicitly separate CI registration from the exact 46-path production patch.
assets={'.github/workflows/modernization-manager.yml': 'name: Modernization manager acceptance\n\non:\n  pull_request:\n    branches:\n      - modernization/python-compatibility\n  workflow_dispatch:\n\npermissions:\n  contents: read\n\njobs:\n  manager:\n    name: Manager / Python ${{ matrix.python-version }}\n    runs-on: ubuntu-24.04\n    timeout-minutes: 45\n    strategy:\n      fail-fast: false\n      matrix:\n        python-version: [\'3.11\', \'3.14\']\n    steps:\n      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1\n        with:\n          persist-credentials: false\n          fetch-depth: 0\n      - uses: actions/setup-python@6d4fd22b20465ccc0f7354476588e8df7c9ca0e0 # v7.1.0\n        with:\n          python-version: ${{ matrix.python-version }}\n      - name: Acquire verified Node and isolated Python dependencies\n        run: |\n          python modernization/environment/node_toolchain.py\n          python -m venv "$RUNNER_TEMP/nni-manager-python"\n          "$RUNNER_TEMP/nni-manager-python/bin/python" -m pip install -r dependencies/required.txt pytest==9.2.0\n          "$RUNNER_TEMP/nni-manager-python/bin/python" -m pip check\n          "$RUNNER_TEMP/nni-manager-python/bin/python" -m pip freeze\n      - name: Clean install, native lifecycle, build, runtime and HPO\n        env:\n          NNI_FINAL_PYTHON: ${{ runner.temp }}/nni-manager-python/bin/python\n          NNI_FINAL_OUTPUT: ${{ runner.temp }}/nni-manager-results\n        run: bash ts/nni_manager/test/integration/httpMigration/ci-final.sh\n      - name: Review full and production lock audits\n        if: ${{ !cancelled() }}\n        env:\n          BASE_SHA: ${{ github.event.pull_request.base.sha }}\n        shell: bash\n        run: |\n          set -euo pipefail\n          node="$PWD/toolchain/modernization/node-v24.23.0-linux-x64/bin/node"\n          npm="$PWD/toolchain/modernization/node-v24.23.0-linux-x64/lib/node_modules/npm/bin/npm-cli.js"\n          test -x "$node"\n          audit=$(mktemp -d "$RUNNER_TEMP/manager-audit.XXXXXX")\n          mkdir "$audit/candidate" "$audit/baseline" "$audit/home"\n          cp ts/nni_manager/package{,-lock}.json "$audit/candidate/"\n          if [[ -n "$BASE_SHA" ]]; then\n            [[ "$BASE_SHA" =~ ^[0-9a-f]{40}$ ]]\n            for file in package.json package-lock.json; do\n              git show "$BASE_SHA:ts/nni_manager/$file" > "$audit/baseline/$file"\n            done\n          fi\n          export HOME="$audit/home" npm_config_userconfig=/dev/null npm_config_globalconfig=/dev/null\n          export npm_config_cache="$audit/cache" npm_config_registry=https://registry.npmjs.org/ npm_config_ignore_scripts=true\n          export npm_config_audit_level=low\n          rc=0\n          for target in candidate baseline; do\n            if [[ "$target" == baseline && -z "$BASE_SHA" ]]; then\n              echo "No pull-request baseline for workflow_dispatch"\n              continue\n            fi\n            for scope in production full; do\n              opts=()\n              if [[ "$scope" == production ]]; then opts+=(--omit=dev); fi\n              status=0\n              (cd "$audit/$target" && "$node" "$npm" audit --package-lock-only --json "${opts[@]}") \\\n                > "$audit/$target-$scope.json" 2> "$audit/$target-$scope.stderr" || status=$?\n              echo "$target $scope npm audit exit: $status"\n              python - "$audit/$target-$scope.json" <<\'PY\'\n          import json, sys\n          from pathlib import Path\n          report = json.loads(Path(sys.argv[1]).read_text())\n          assert "error" not in report and isinstance(report["vulnerabilities"], dict)\n          counts = report["metadata"]["vulnerabilities"]\n          print(json.dumps({"counts": counts, "vulnerabilities": report["vulnerabilities"]}, sort_keys=True))\n          PY\n              if [[ "$target" == candidate && "$status" != 0 ]]; then rc=1; fi\n              if [[ "$status" != 0 && "$status" != 1 ]]; then rc=1; fi\n            done\n          done\n          exit "$rc"\n', 'ts/nni_manager/test/integration/httpMigration/ci-final.sh': '#!/usr/bin/env bash\n# Copyright (c) Microsoft Corporation.\n# Licensed under the MIT license.\n# CI-only disposable source checkout; never execute on a maintainer checkout.\nset -euo pipefail\n[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_OS:-}" == Linux ]]\nrepo=$(git rev-parse --show-toplevel)\nwork="$repo/ts/nni_manager"\nnode_root="$repo/toolchain/modernization/node-v24.23.0-linux-x64"\nnode="$node_root/bin/node"\nnpm="$node_root/lib/node_modules/npm/bin/npm-cli.js"\npython="${NNI_FINAL_PYTHON:?}"\nout="${NNI_FINAL_OUTPUT:?}"\n[[ "$out" == "$RUNNER_TEMP/"* && "$python" == "$RUNNER_TEMP/"* ]]\n[[ ! -e "$out" && ! -L "$out" ]]\nmkdir "$out"\ntest -x "$python"\ntest "$("$node" --version)" = v24.23.0\ntest "$("$node" "$npm" --version)" = 11.21.3\nexport PATH="$node_root/bin:$(dirname "$python"):/usr/bin:/bin"\nexport PYTHONPATH="$repo" PYTHONDONTWRITEBYTECODE=1\nexport npm_config_registry=https://registry.npmjs.org/ npm_config_cache="$out/npm-cache"\nexport npm_config_userconfig=/dev/null npm_config_globalconfig=/dev/null\nexport npm_config_fund=false npm_config_update_notifier=false\nexport npm_config_strict_peer_deps=true npm_config_legacy_peer_deps=false npm_config_force=false\nexport npm_config_ignore_scripts=true\ncd "$work"\ntest ! -e node_modules\ntest ! -e dist\ngit rev-parse HEAD\nsha256sum package.json package-lock.json\n# All remote package retrieval is script-disabled; native execution is separate.\n"$node" "$npm" ci --ignore-scripts --no-audit --no-fund --strict-peer-deps\n"$node" "$npm" ls --all --json > "$out/full-graph.json"\n# Confirm exact lock identities and allowable install hooks before executing any.\n"$node" - <<\'JS\'\nconst assert=require(\'node:assert/strict\');\nconst lock=require(\'./package-lock.json\');\nconst hooks=Object.entries(lock.packages).filter(([,v])=>v.hasInstallScript).map(([k,v])=>[k,v.version]);\nassert.deepEqual(hooks,[[\'node_modules/cpu-features\',\'0.0.4\'],[\'node_modules/fsevents\',\'2.3.3\'],[\'node_modules/ssh2\',\'1.11.0\']]);\nassert.equal(require(\'./node_modules/cpu-features/package.json\').scripts.install,\'node buildcheck.js > buildcheck.gypi && node-gyp rebuild\');\nassert.equal(require(\'./node_modules/ssh2/package.json\').scripts.install,\'node install.js\');\nassert.ok(!require(\'node:fs\').existsSync(\'node_modules/fsevents\'));\nconst fs=require(\'node:fs\');\nfor (const [loc,v] of Object.entries(lock.packages)) {\n  if (!loc || loc===\'node_modules/fsevents\') continue;\n  const installed=JSON.parse(fs.readFileSync(loc+\'/package.json\',\'utf8\'));\n  assert.equal(installed.version,v.version,loc);\n}\nJS\ncat > "$out/native-shell" <<\'SH\'\n#!/bin/bash\nset -euo pipefail\n[[ "$#" == 2 && "$1" == -c && "$npm_lifecycle_event" == install ]]\ncase "$PWD" in\n  "$NNI_NATIVE_WORK/node_modules/cpu-features") [[ "$2" == \'node buildcheck.js > buildcheck.gypi && node-gyp rebuild\' ]];;\n  "$NNI_NATIVE_WORK/node_modules/ssh2") [[ "$2" == \'node install.js\' ]];;\n  *) exit 99;;\nesac\ntest "$(realpath "$(command -v node)")" = "$(realpath "$NNI_NATIVE_NODE")"\ntest "$(realpath "$(command -v node-gyp)")" = "$NNI_NATIVE_NODE_ROOT/lib/node_modules/npm/node_modules/@npmcli/run-script/lib/node-gyp-bin/node-gyp"\ntest "$(realpath "$npm_config_node_gyp")" = "$NNI_NATIVE_NODE_ROOT/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js"\nexport npm_package_config_node_gyp_nodedir="$NNI_NATIVE_NODE_ROOT"\nexport npm_package_config_node_gyp_python=/usr/bin/python3\nprintf \'%s\\t%s\\n\' "${PWD##*/}" "$2" >> "$NNI_NATIVE_LOG"\nexec /bin/sh "$@"\nSH\nchmod 700 "$out/native-shell"\n\n# Only loopback is available; namespace creation is privileged, test code is not.\n# The explicit environment contains no GitHub credentials or inherited secrets.\nisolated() {\n    local label=$1 seconds=$2; shift 2\n    local h="$out/$label-home" t="$out/$label-tmp"\n    mkdir "$h" "$t"\n    sudo timeout --kill-after=10s "${seconds}s" unshare --net --pid --fork --mount-proc --kill-child -- \\\n      /bin/bash -c \'\n        set -euo pipefail\n        /usr/sbin/ip link set lo up\n        test "$(/usr/sbin/ip -o link show | wc -l)" = 1\n        test -z "$(/usr/sbin/ip -4 route show default)"\n        test -z "$(/usr/sbin/ip -6 route show default)"\n        uid=$1; gid=$2; shift 2\n        exec /usr/bin/setpriv --reuid "$uid" --regid "$gid" --clear-groups --no-new-privs \\\n          /usr/bin/env -i "$@"\n      \' bash "$(id -u)" "$(id -g)" \\\n      "HOME=$h" "TMPDIR=$t" "PATH=$PATH" "LANG=C.UTF-8" "LC_ALL=C.UTF-8" \\\n      "PYTHONPATH=$repo" PYTHONDONTWRITEBYTECODE=1 "NNI_TEST_HOME=$h" "NNI_TEST_PYTHON=$python" \\\n      "NNI_NATIVE_WORK=$PWD" "NNI_NATIVE_NODE=$node" "NNI_NATIVE_NODE_ROOT=$node_root" "NNI_NATIVE_LOG=$out/$label-lifecycle.tsv" \\\n      "npm_config_cache=$out/npm-cache" npm_config_userconfig=/dev/null npm_config_globalconfig=/dev/null \\\n      npm_config_offline=true npm_config_audit=false npm_config_fund=false npm_config_update_notifier=false \\\n      "npm_package_config_node_gyp_nodedir=$node_root" npm_package_config_node_gyp_python=/usr/bin/python3 \\\n      CI_CHECK_FAIL=ssh2 "$@"\n}\nrebuild() {\n    local label=$1\n    isolated "$label" 900 "$node" "$npm" rebuild cpu-features ssh2 --offline --foreground-scripts \\\n      --ignore-scripts=false --no-audit --no-fund --script-shell="$out/native-shell"\n    test "$(wc -l < "$out/$label-lifecycle.tsv")" = 2\n    test "$(cut -f1 "$out/$label-lifecycle.tsv" | sort | tr \'\\n\' \' \')" = \'cpu-features ssh2 \'\n    isolated "$label-load" 60 "$node" -e \'\n      const assert=require("node:assert/strict");\n      assert.ok(require("cpu-features")());\n      require("ssh2");\n      for (const p of ["cpu-features/build/Release/cpufeatures.node","ssh2/lib/protocol/crypto/build/Release/sshcrypto.node"]) {\n        const f=require.resolve(p.replace(/^(cpu-features|ssh2)\\//,"./node_modules/$1/"));\n        require(f);\n        assert.ok(require.cache[f]);\n      }\n    \'\n}\nrebuild full-native\n"$node" "$npm" ls --all --json > "$out/full-graph-after-native.json"\nisolated build 420 "$node" node_modules/typescript/bin/tsc --project tsconfig.json --noEmitOnError --incremental false --pretty false\nrc=0\nisolated lint 300 "$node" node_modules/eslint/bin/eslint.js . --ext .ts --max-warnings=0 || rc=1\nisolated launcher 90 "$node" --test test/run.test.js || rc=1\nmkdir "$out/durable"\nisolated durable 3000 "$python" -I -B test/integration/httpMigration/run.py "$node" "$out/durable" || rc=1\n\n# Run repository tests in separate isolated processes to avoid shared global state.\n# import_all is a coverage-only import shim, not a test. The existing Kubeflow\n# test silently returns without a real cluster; keep live applicability OPEN.\nindex=0\nwhile IFS= read -r -d \'\' file; do\n    case "$file" in\n      test/core/import_all.test.ts) echo "Coverage-only shim: $file"; continue;;\n      test/training_service/kubeflowTrainingService.test.ts)\n        echo "LIVE_CLUSTER_REQUIRED (not counted): $file"; continue;;\n    esac\n    index=$((index+1))\n    label=$(printf \'suite-%03d\' "$index")\n    status=0\n    isolated "$label" 360 "$node" test/run.js mocha "$file" > "$out/$label.stdout" 2> "$out/$label.stderr" || status=$?\n    cat "$out/$label.stdout" "$out/$label.stderr"\n    printf \'%s\\t%s\\t%s\\n\' "$label" "$file" "$status" >> "$out/suites.tsv"\n    if [[ "$status" != 0 ]]; then rc=1; fi\n    plain=$(sed -E \'s/\\x1B\\[[0-9;]*m//g\' "$out/$label.stdout")\n    if ! grep -Eq \'[1-9][0-9]* passing\' <<< "$plain" ||\n       grep -Eq \'[1-9][0-9]* (pending|failing)\' <<< "$plain"; then rc=1; fi\ndone < <(find test -type f -name \'*.test.ts\' -print0 | sort -z)\n\n# Clean, distinct production-only install, with no inherited dev modules.\nprod="$out/production"\nmkdir "$prod"\ncp package.json package-lock.json "$prod/"\ncd "$prod"\n"$node" "$npm" ci --omit=dev --ignore-scripts --no-audit --no-fund --strict-peer-deps\nrebuild production-native\n"$node" "$npm" ls --all --omit=dev --json > "$out/production-graph.json"\n# Staging for actual Python/HPO tests, not an installed wheel or WebUI build.\ncp -a "$work/dist/." "$prod/"\ncp -a "$work/config" "$prod/config"\ncp "$node" "$prod/node"\ntest ! -e "$repo/nni_node"\nmkdir "$repo/nni_node"\nprintf \'"""Source CI manager stage, not a wheel."""\\n\' > "$repo/nni_node/__init__.py"\nfor path in "$prod"/*; do ln -s "$path" "$repo/nni_node/${path##*/}"; done\ncd "$repo"\nisolated real-hpo 300 "$python" "$work/test/integration/httpMigration/hpo-smoke.py" "$out/hpo" || rc=1\ngit diff --exit-code\nprintf \'Manager suite files executed: %s\\n\' "$index"\necho "D.6e installed wheel, WebUI and live provider/cluster/storage applicability are not claimed."\nexit "$rc"\n', 'ts/nni_manager/test/integration/httpMigration/hpo-smoke.py': '# Copyright (c) Microsoft Corporation.\n# Licensed under the MIT license.\n"""Six actual CPU trials using the source SDK and separately staged production manager."""\nimport json\nfrom pathlib import Path\nimport shlex\nimport socket\nimport subprocess\nimport sys\nimport time\n\nfrom nni.experiment import Experiment\n\nroot = Path(sys.argv[1]).resolve()\nroot.mkdir()\ncode = root / \'code\'\ncode.mkdir()\n(code / \'trial.py\').write_text(\n    \'import nni\\n\'\n    \'p = nni.get_next_parameter()\\n\'\n    \'nni.report_intermediate_result(p["x"])\\n\'\n    \'nni.report_final_result(p["x"] * 10 + p["y"])\\n\'\n)\nexperiment = Experiment(\'local\')\nexperiment.config.experiment_name = \'http-migration-final-hpo\'\nexperiment.config.experiment_working_directory = str(root / \'experiments\')\nexperiment.config.trial_code_directory = str(code)\nexperiment.config.trial_command = shlex.quote(sys.executable) + \' trial.py\'\nexperiment.config.trial_concurrency = 2\nexperiment.config.max_trial_number = 6\nexperiment.config.max_experiment_duration = \'180s\'\nexperiment.config.tuner.name = \'GridSearch\'\nexperiment.config.tuner.class_args = {\'optimize_mode\': \'maximize\'}\nexperiment.config.search_space = {\'x\': {\'_type\': \'choice\', \'_value\': [1, 2, 3]},\n                                  \'y\': {\'_type\': \'choice\', \'_value\': [4, 5]}}\nport = 18080\ntry:\n    assert experiment.run(port) is True\n    assert experiment.get_status() == \'DONE\'\n    jobs = experiment.list_trial_jobs()\n    exported = experiment.export_data()\n    assert len(jobs) == len(exported) == 6\n    ids = {job.trialJobId for job in jobs}\n    assert len(ids) == 6 and all(job.status == \'SUCCEEDED\' for job in jobs)\n    assert {row.trialJobId for row in exported} == ids\n    expected = {(x, y) for x in (1, 2, 3) for y in (4, 5)}\n    assert {(row.parameter[\'x\'], row.parameter[\'y\']) for row in exported} == expected\n    assert all(row.value == row.parameter[\'x\'] * 10 + row.parameter[\'y\'] for row in exported)\n    cli = subprocess.run([sys.executable, \'-m\', \'nni.tools.nnictl.nnictl\',\n                          \'experiment\', \'list\', \'--all\'],\n                         check=True, capture_output=True, text=True, timeout=30)\n    assert experiment.id in cli.stdout, cli.stdout\n    print(cli.stdout)\n    metrics = experiment.get_job_metrics()\n    assert set(metrics) == ids\n    for row in exported:\n        finals = [m for m in metrics[row.trialJobId] if m.type == \'FINAL\']\n        assert len(finals) == 1 and finals[0].data == row.value\n    print(json.dumps({\'trials\': len(ids), \'points\': sorted(expected),\n                      \'final_metrics\': sorted(row.value for row in exported)}))\nfinally:\n    experiment.stop()\nfor _ in range(50):\n    with socket.socket() as sock:\n        if sock.connect_ex((\'127.0.0.1\', port)) != 0:\n            break\n    time.sleep(0.1)\nelse:\n    raise RuntimeError(\'manager port remained open after stop\')\n'}
ci_rows=[]
for path,content in sorted(assets.items()):
    need(path not in {r['path'] for r in rows},'CI path overlaps accepted patch')
    b=content.encode();oid=gp('hash-object','-w','--stdin',input=b).decode().strip()
    need(oid==blob(b),'CI blob differs')
    gp('update-index','--add','--cacheinfo','100644',oid,path)
    dest=run/'ci-registration-sources'/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(b)
    ci_rows.append({'path':path,'blob':oid,'sha256':sha(b),'bytes':len(b)})
need(set(gp('diff','--cached','--name-only','--no-renames',source_commit).decode().splitlines())==set(assets),'CI registration scope differs')
ci_tree=gp('write-tree').decode().strip()
final_commit=gp('commit-tree',ci_tree,'-p',source_commit,'-m','ci: register clean manager dependency and real HPO acceptance matrix',environment=commit_env).decode().strip()
gp('update-ref','refs/heads/publication',final_commit)
need(gp('rev-parse',final_commit+'^').decode().strip()==source_commit and gp('rev-parse',source_commit+'^').decode().strip()==DOCS,'publication parent differs')
write('publication-ready.json',{'status':'READY_TO_PUSH','accepted_tree':M3_TREE,'patch_sha256':M3_PATCH,'base':BASE,'docs_parent':DOCS,'source_commit':source_commit,'source_tree':source_tree,'final_commit':final_commit,'final_tree':ci_tree,'production_paths':46,'ci_paths':ci_rows})
print('Exact source publication and separate CI commits prepared',flush=True)
m3_preserve('after')
ready=True
recovery_preserve('after')
print('Production candidate patch and build/regression results collected; final preservation follows',flush=True)
ctx['physical_all']('after');ctx['historical']('after')
for name in ('failed_deployment_scratch','failed_reusable_scratch','failed_reusable_r2_scratch','verify_original','submission_preserve','milestone_r1_preserve','milestone_r2_preserve','credential_preserve','credential_r2_preserve','basic_exec_preserve','basic_exec_r2_preserve','oidc_integrated_preserve','oidc_compat_preserve','registry_r1_preserve','registry_r2_preserve','migration_r1_preserve'):
    ctx[name]('after')
preserve('after')
write('repository-recovery-after.json',ctx['state_check']());ctx['ns']['toolchain']()
need(digest(Path('/usr/bin/openssl'))==load(safe(ctx['old'],'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(ctx['memory']('after')['vmstat']==ctx['mem']['vmstat'],'OOM kill counter changed during recovery')

# The user's invocation must explicitly select publication.
publish=os.environ.get('NNI_PUBLISH_TOPIC')=='1'
receipt={'status':'READY_TO_PUSH','commit':final_commit,'branch':'fix/critical-http-dependencies','expected_parent':DOCS}
if publish:
    remote=subprocess.check_output(['/usr/bin/git','-C',str(repo),'remote','get-url','origin'],text=True).strip()
    need(remote in ('https://github.com/2103simon/nni.git','https://github.com/2103simon/nni','git@github.com:2103simon/nni.git','git@github.com:2103simon/nni','ssh://git@github.com/2103simon/nni.git'),'unexpected origin; refuse publication')
    # Preserve user authentication configuration without capturing its data.
    netenv={k:v for k,v in os.environ.items() if not k.startswith('GIT_TRACE') and k not in ('GIT_DIR','GIT_WORK_TREE','GIT_INDEX_FILE','GIT_OBJECT_DIRECTORY','GIT_ALTERNATE_OBJECT_DIRECTORIES','GIT_CONFIG_COUNT','GIT_CONFIG_PARAMETERS','GIT_CURL_VERBOSE')}
    netenv['GIT_ALTERNATE_OBJECT_DIRECTORIES']=str(common/'objects')
    def network_git(*args):
        try:
            p=subprocess.run(['/usr/bin/git','--git-dir='+str(gitdir),'-c','http.version=HTTP/1.1',*args],env=netenv,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=240)
            return p.returncode,p.stdout,p.stderr
        except subprocess.TimeoutExpired as e:
            return 124,e.stdout or b'',e.stderr or b''
    ref='refs/heads/fix/critical-http-dependencies'
    def remote_head():
        code,out,err=network_git('ls-remote','--exit-code',remote,ref)
        need(code==0 and len(out.splitlines())==1,'cannot establish remote topic identity')
        got,name=out.decode().strip().split('\t')
        need(name==ref and re.fullmatch('[0-9a-f]{40}',got),'remote topic response differs')
        return got
    before=remote_head();need(before==DOCS,'remote topic advanced; no push')
    code,out,err=network_git('push','--porcelain',remote,final_commit+':'+ref)
    receipt.update(before=before,push_exit=code,push_stdout_sha256=sha(out),push_stderr_sha256=sha(err))
    try:
        actual=remote_head()
    except RuntimeError:
        actual=None
    receipt['after']=actual
    receipt['status']='PUBLISHED' if actual==final_commit else 'PUSH_NOT_VERIFIED'
write('remote-publication.json',receipt)
# No local ref or checkout update is performed by publication from private Git.
need(ctx['state_check']()==load(safe(run,'repository-recovery-before.json')),'local repository changed')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED' if receipt['status'] in ('PUBLISHED','READY_TO_PUSH') else 'INCOMPLETE','classification':'verified-source-publication-and-final-ci-registration','publication':load(safe(run,'publication-ready.json')),'remote':receipt,'accepted_milestone3_manifest':M3_MAN,'replayed_runtime_groups':6,'new_runtime_outcomes':0,'limits':['Source publication and CI registration only; actual fresh CI clean install/native lifecycle/full manager/HPO/audit outcomes pending.','No live Kubernetes, Azure, provider/platform or installed-wheel/WebUI acceptance; D.6e and B04-B09 remain mandatory. No merge or release.']})
print('Publication status: '+receipt['status'],flush=True)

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
    printf 'Publication/final CI preparation INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'Publication/final CI preparation complete; review remote status and CI.\n'
