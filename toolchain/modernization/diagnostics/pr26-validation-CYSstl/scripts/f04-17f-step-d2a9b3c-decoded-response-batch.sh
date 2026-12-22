#!/usr/bin/env bash
# D.2a.9b.3c: explicit bounded decoded response candidate; full affected regression matrix.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a9b3c-decoded-response-batch.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a9b3c-decoded-response-batch-XXXXXX")
printf 'Evidence directory: %s\n' "$run"
cp -- "$script" "$run/driver.sh"
set +e
python3 -I -B -u - "$repo" "$root" "$run" <<'PY' 2>&1 | tee "$run/task.log"
import ast,base64,collections,hashlib,json,os,re,shutil,signal,stat,subprocess,sys,time,zipfile,zlib
from pathlib import Path,PurePosixPath
repo,root,run=map(Path,sys.argv[1:])
oldname='step-d2a9b3b-outbound-post-batch-r3-5E9d28'
old=root/oldname
R3_ZIP='e655289329b763515f0521700044257f9d1677ac2bf02258a1f665a467eaacee'
R3_MAN='27120f8d8f0d493ad9365dd3dec4a6091b760270e3846d7467a484ff5d8fd931'
DRIVER='86646092f60a491c4fe014d988cc1469f51e40c24c3b82d21dadd95796af432f'
CAND='84b1f65b2dc78ef1dd51fd06bc7207ff319ddc82a811d09e0fdbed347b814dd2'
RECOVERY_DOCS='ee844f48716174880d705543190aa9fb515bc483'
ACCEPT_DOCS='b0ff00cb66fb0504640d67785b616f37e2c30862'
INTERRUPTED='step-d2a9b3b-outbound-post-batch-r3-fLQ4rp'
FAILED_RECOVERY='step-d2a9b3b-r3-resume-tgllMt'
RECOVERY_MAN='35d5e140883cdd6d9deee05d37c60f0fb72a7d07a5cf07eca1f1db23c4471f61'
RECOVERY_ZIP='e71cf67e45235e367ac6d632063165d9534fb4120b712969efa4501036599826'
SNAP='5a837809986b3fd5eb66a1903644c0d39c1270339c19d1fd75cacf8c22679c3a'
SNAP_MAN='ba5deb168829865f29b0630c473a8fa1582f7b78a58328fa1bd6187f25b1db90'
PLAN=json.loads(zlib.decompress(base64.b64decode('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')))

def need(ok,msg):
    if not ok: raise RuntimeError(msg)
def sha(raw):return hashlib.sha256(raw).hexdigest()
def digest(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def canonical(x):return (json.dumps(x,indent=2,sort_keys=True)+'\n').encode()
def write(n,x):
    p=run/n
    with p.open('xb') as f:f.write(canonical(x));f.flush();os.fsync(f.fileno())
def record(n,x):
    with (run/n).open('ab') as f:f.write((json.dumps(x,sort_keys=True)+'\n').encode());f.flush();os.fsync(f.fileno())
def safe(d,n):
    p=PurePosixPath(n);need(not p.is_absolute() and p.parts and '..' not in p.parts and str(p)==n and '\\' not in n,'unsafe artifact '+n)
    need(d.is_dir() and not d.is_symlink(),'unsafe artifact root '+str(d))
    for part in p.parts:d=d/part;need(not d.is_symlink(),'symlink '+str(d))
    need(d.is_file(),'missing/nonregular '+str(d));return d
def checked(d,n):
    p=PurePosixPath(n);need(not p.is_absolute() and p.parts and '..' not in p.parts and str(p)==n,'unsafe directory '+n)
    need(d.is_dir() and not d.is_symlink(),'unsafe directory root '+str(d))
    for part in p.parts:d=d/part;need(d.is_dir() and not d.is_symlink(),'missing/unsafe directory '+str(d))
    return d
def failwalk(e):raise e
def load(p):return json.loads(p.read_bytes())
def absent(p):return not p.exists() and not p.is_symlink()
def parse_manifest(raw):
    out={}
    for line in raw.decode().splitlines():
        h,n=line.split('  ',1);p=PurePosixPath(n)
        need(re.fullmatch('[0-9a-f]{64}',h) and n not in out and not p.is_absolute() and p.parts and '..' not in p.parts and str(p)==n and '\\' not in n,'invalid manifest path/hash')
        out[n]=h
    return out

def pinned_manifest(d,name,pin,count):
    raw=safe(d,name).read_bytes();need(sha(raw)==pin,'manifest identity differs '+str(d));entries=parse_manifest(raw);need(len(entries)==count,'manifest count differs');return entries

need(checked(root,oldname)==old,'accepted R3 root differs')
original=pinned_manifest(old,'runtime-evidence.sha256',R3_MAN,1386)
failed_root=checked(root,FAILED_RECOVERY)
failed_entries=pinned_manifest(failed_root,'runtime-evidence.sha256',RECOVERY_MAN,29)
snapshot_raw=safe(failed_root,'snapshot-manifest.sha256').read_bytes();need(sha(snapshot_raw)==SNAP_MAN,'interrupted snapshot manifest differs')
snapshot_entries=parse_manifest(snapshot_raw);need(len(snapshot_entries)==904,'snapshot entries differ')
interrupted_entries={n[len('original/'):]:h for n,h in snapshot_entries.items() if n.startswith('original/')};need(len(interrupted_entries)==902,'interrupted artifact count differs')
interrupted=checked(root,INTERRUPTED)

def check_artifacts(d,entries,extra):
    seen=set()
    for parent,dirs,files in os.walk(d,followlinks=False,onerror=failwalk):
        p=Path(parent)
        if p==d and 'scratch' in dirs:dirs.remove('scratch')
        for n in dirs:need((p/n).is_dir() and not (p/n).is_symlink(),'unsafe artifact directory')
        for n in files:
            rel=(p/n).relative_to(d).as_posix()
            if rel in extra:need(digest(safe(d,rel))==extra[rel],'manifest changed');continue
            need(rel in entries and rel not in seen,'unexpected artifact '+rel)
            need(digest(safe(d,rel))==entries[rel],'artifact differs '+str(d/rel));seen.add(rel)
    need(seen==set(entries),'artifact coverage differs '+str(d))

def optional_zip(name,pin):
    p=root/name
    if absent(p):return {'name':name,'present':False,'sha256':None}
    need(digest(safe(root,name))==pin,'archive identity differs '+name)
    return {'name':name,'present':True,'sha256':pin}

def verify_original(label):
    need(safe(old,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','R3 controller differs')
    need(safe(failed_root,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n','failed recovery controller differs')
    need(all(absent(interrupted/n) for n in ('test-exits.tsv','runtime-evidence.sha256','summary.json')) and absent(interrupted.with_suffix('.zip')),'interrupted completion unexpectedly appeared')
    check_artifacts(old,original,{'runtime-evidence.sha256':R3_MAN})
    check_artifacts(failed_root,failed_entries,{'runtime-evidence.sha256':RECOVERY_MAN})
    check_artifacts(interrupted,interrupted_entries,{})
    rows=[optional_zip(oldname+'.zip',R3_ZIP),optional_zip(FAILED_RECOVERY+'.zip',RECOVERY_ZIP),optional_zip(INTERRUPTED+'-interrupted-snapshot.zip',SNAP)]
    write('original-'+label+'.json',{'accepted_r3_manifest':R3_MAN,'accepted_artifacts':len(original),'failed_recovery_manifest':RECOVERY_MAN,'failed_recovery_artifacts':len(failed_entries),'interrupted_snapshot_manifest':SNAP_MAN,'interrupted_original_artifacts':len(interrupted_entries),'archives':rows,'exact_live_artifacts':True})
    print('Accepted R3, failed recovery and interrupted original artifacts '+label+' PASS',flush=True)
verify_original('before')
need(original['driver.sh']==DRIVER,'R3 driver pin differs')
source=safe(old,'driver.sh').read_text();need(sha(source.encode())==DRIVER,'R3 source differs')
blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",source,re.M|re.S);need(len(blocks)==2,'R3 controller count differs')
tree=ast.parse(blocks[0]);graph=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='run_graph')
def compile_nodes(nodes):return compile(ast.fix_missing_locations(ast.Module(body=nodes,type_ignores=[])),'pinned-R3-controller','exec')
# Only import/definition/constant prefix, never execute R3's top-level controller or run_graph.
prefix=[n for n in tree.body if n.lineno<graph.lineno and n.lineno!=3]
need(all(isinstance(n,(ast.Import,ast.ImportFrom,ast.Assign,ast.FunctionDef)) for n in prefix),'unexpected R3 declaration prefix')
ns={'repo':repo,'root':root,'run':run};exec(compile_nodes(prefix),ns)
# Preserve original R3 state/ancestry gate, and check new docs-only checkpoint separately.
def state_check():
    got=ns['state']();need(sha(canonical(got))==original['repo-before.json'],'R3 repository baseline differs')
    gs=ns['gs'];need(gs('rev-parse',RECOVERY_DOCS+'^')==ns['outbound_r2_docs'] and set(gs('diff','--name-only',ns['outbound_r2_docs'],RECOVERY_DOCS).splitlines())==ns['docs'],'recovery documentation scope differs')
    need(gs('rev-parse',ACCEPT_DOCS+'^')==RECOVERY_DOCS and set(gs('diff','--name-only',RECOVERY_DOCS,ACCEPT_DOCS).splitlines())==ns['docs'],'acceptance documentation scope differs')
    return got
write('repository-recovery-before.json',state_check())
node,cli=ns['toolchain']();need(load(safe(old,'openssl-identity.json'))=={'path':'/usr/bin/openssl','sha256':digest(Path('/usr/bin/openssl'))},'OpenSSL identity differs')
# Exact original runtime receipts and raw journal projections, without rerunning successful groups.
receipts=load(safe(old,'command-receipts.json'))+load(safe(old,'early-screen-receipts.json'))
need(len(receipts)==len({x['name'] for x in receipts})==33 and all(x['exit']==0 for x in receipts),'original command receipts differ')
for r in receipts:
    for stream in ('stdout','stderr'):need(original[r['name']+'.'+stream]==r[stream+'_sha256'],'original receipt output differs')
    network=load(safe(old,r['name']+'-namespace.json'))
    need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'original namespace isolation differs '+r['name'])
    active=r['name']+'-loopback-active.json'
    if active in original:
        a=load(safe(old,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'original active namespace differs '+r['name'])
proj=next(n for n in ast.walk(graph) if isinstance(n,ast.FunctionDef) and n.name=='journal_projection')
exec(compile_nodes([proj]),ns);project=ns['journal_projection']
provider_loop=next(n for n in ast.walk(graph) if isinstance(n,ast.For) and ast.unparse(n.target)=='(group_name, expected_count)')
provider_rows=next(n for n in provider_loop.body[-1].body if isinstance(n,ast.For) and ast.unparse(n.target)=='row')
outbound_rows=next(n for n in ast.walk(graph) if isinstance(n,ast.For) and ast.unparse(n.target)=='row' and any(isinstance(i,ast.Assign) and ast.unparse(i.targets[0])=='expected_body' for i in n.body))
cases=json.loads(next(n for n in ast.walk(graph) if isinstance(n,ast.Assign) and ast.unparse(n.targets[0])=='adapter_cases_raw').value.value)
provider_code=compile_nodes([provider_rows]);outbound_code=compile_nodes([outbound_rows])
route_names=('direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect')
provider_labels=[r+'/'+m for r in route_names for m,c in cases.items() if c['group']=='auth' and 'refreshAt' in c]
need(len(provider_labels)==48,'provider label projection differs')
def report_events(d,tag):
    report=load(safe(d,tag+'-observations.json'));need(report==load(safe(d,tag+'-tests.stdout')) and report['status']=='COLLECTED_NOT_ACCEPTED','runtime report projection differs '+tag)
    journal=safe(d,tag+'-events.jsonl');events=[json.loads(l) for l in journal.read_bytes().splitlines()]
    return report,events,journal
progress=load(safe(old,'outbound-batch-progress.json'))
need(sum(x['qualified'] for x in progress['repeated'].values())==492 and {k:v['qualified'] for k,v in progress['new'].items()}=={'outbound-post':150,'provider-post':48} and not progress['incomplete'],'accepted R3 progress differs')
for tag,summary in (progress['repeated']|progress['new']).items():
    report,events,j=report_events(old,tag);rows=report['rows'];need(report['qualified']==len(rows)==summary['qualified'] and len(events)==summary['events'] and digest(j)==summary['journal_sha256'],'R3 report/journal differs '+tag)
    project(events,rows,tag)
    if tag=='outbound-post':exec(outbound_code,{**ns,'rows':rows,'events':events})
    if tag in ('adapter-auth','adapter-status','provider-post'):exec(provider_code,{**ns,'rows':rows,'events':events,'adapter_cases':cases,'is_provider':tag=='provider-post'})
reg=load(safe(old,'route-entry-regressions.json'));sel=load(safe(old,'route-entry-test-selection.json'));need(reg==load(safe(old,'route-entry-regressions.stdout')) and reg['stats']['tests']==reg['stats']['passes']==250 and reg['stats']['pending']==reg['stats']['failures']==0 and [x['fullTitle'] for x in reg['tests']]==sel['fresh_expected']==[x['fullTitle'] for x in reg['passes']],'R3 regression report differs')
print('Accepted R3 runtime baseline PASS',flush=True)
# One inventory at a time; hash canonical serialization, compare exact pinned original bytes.
# Write full observed inventory only on mismatch, with a durable receipt per comparison.
def inventory(path,kind):
    if kind=='temp_inventory':return ns['temp_inventory'](path)
    result={}
    for directory,dirs,files in os.walk(path,followlinks=False,onerror=failwalk):
        dirs.sort();files.sort()
        for n in sorted(dirs+files):
            p=Path(directory)/n;rel=p.relative_to(path).as_posix();s=p.lstat();v={'mode':stat.S_IMODE(s.st_mode)}
            if stat.S_ISLNK(s.st_mode):v.update(kind='symlink',target=os.readlink(p))
            elif stat.S_ISDIR(s.st_mode):v.update(kind='directory')
            elif stat.S_ISREG(s.st_mode):
                v.update(kind='file',size=s.st_size,sha256=digest(p));t=p.lstat();need((s.st_dev,s.st_ino,s.st_size,s.st_mtime_ns,s.st_mode)==(t.st_dev,t.st_ino,t.st_size,t.st_mtime_ns,t.st_mode),'file changed while hashing '+str(p))
            else:raise RuntimeError('unexpected inventory entry '+str(p))
            need(rel not in result,'duplicate inventory path');result[rel]=v
    return result

def physical(path,kind,baseline,label):
    data=inventory(path,kind);actual=sha(canonical(data));wanted=original[baseline];match=actual==wanted
    record('physical-comparisons.jsonl',{'label':label,'baseline':baseline,'path':str(path),'kind':kind,'expected_sha256':wanted,'observed_sha256':actual,'entries':len(data),'match':match})
    if not match:write('physical-mismatch-'+str(len(list(run.glob('physical-mismatch-*.json'))))+'.json',data)
    need(match,'physical inventory mismatch '+baseline+' at '+str(path));return len(data)
need(len(PLAN)==len({x[0] for x in PLAN})==158 and all(x[0] in original and original[x[0]]==interrupted_entries[x[0]] for x in PLAN),'physical plan identity differs')
PLAN += [['candidate-fixture-before.json','stage_inventory','root',oldname+'/scratch/candidate'],['outbound-post-compiled.json','stage_inventory','root',oldname+'/scratch/outbound-post-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',oldname+'/scratch/tmp'],['outbound-post-compiled.json','stage_inventory','root',FAILED_RECOVERY+'/scratch/provider-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',FAILED_RECOVERY+'/scratch/tmp']]
need(len(PLAN)==163 and len({(x[2],x[3]) for x in PLAN})==163,'physical plan coverage differs')
# First verify R3 compiled candidate and tmp before using it. One disposable isolated copy only.
prior_work=checked(old,'scratch/outbound-post-candidate');prior_tmp=checked(old,'scratch/tmp')
need(original['outbound-post-compiled.json']==original['outbound-post-end.json']==CAND,'R3 compiled/end identity differs')
need(physical(prior_work,'stage_inventory','outbound-post-compiled.json','accepted-source-before')==21954,'R3 candidate entry count differs')
need(physical(prior_tmp,'temp_inventory','outbound-post-tmp-end.json','accepted-source-tmp-before')==0,'R3 tmp nonempty')
def memory(label):
    info={k:int(v.split()[0]) for k,v in (l.split(':',1) for l in Path('/proc/meminfo').read_text().splitlines()) if k in ('MemTotal','MemAvailable','SwapTotal','SwapFree')}
    vm={k:int(v) for k,v in (l.split() for l in Path('/proc/vmstat').read_text().splitlines()) if k=='oom_kill'}
    need(set(vm)=={'oom_kill'},'kernel OOM counter unavailable')
    row={'meminfo_kib':info,'vmstat':vm};write('memory-'+label+'.json',row);return row
mem=memory('before');need(mem['meminfo_kib']['MemAvailable']>=2*1024*1024 and mem['meminfo_kib']['SwapFree']>=1024*1024,'insufficient available RAM/swap; close other WSL workloads')
scratch=run/'scratch';scratch.mkdir();work=scratch/'decoded-candidate';home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
shutil.copytree(prior_work,work,symlinks=True,copy_function=shutil.copy2)
need(physical(work,'stage_inventory','outbound-post-compiled.json','candidate-copy-before')==21954,'provider copy differs')
# All candidate symlinks must stay within the isolated copy.
for parent,dirs,files in os.walk(work,followlinks=False,onerror=failwalk):
    for n in dirs+files:
        p=Path(parent)/n
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'provider copy symlink escapes '+str(p))
env=load(safe(old,'candidate-environment.json'));env={k:v.replace(str(old),str(run)) for k,v in env.items()};need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','isolated env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('candidate-environment.json',env)
namespace=safe(old,'namespace-controller.py').read_text()
needle="'provider-post-tests-namespace.json')";need(namespace.count(needle)==1,'namespace controller scope differs')
namespace=namespace.replace(needle,"'provider-post-tests-namespace.json','decoded-wire-tests-namespace.json')")
(run/'namespace-controller.py').write_text(namespace)
ip=shutil.which('ip',path='/usr/sbin:/usr/bin:/sbin:/bin');unshare=shutil.which('unshare',path='/usr/bin:/bin');need(ip and unshare,'namespace tools missing')
newreceipts=[]
def command(label,args,timeout,active=False):
    net=run/(label+'-namespace.json');stdout=run/(label+'.stdout');stderr=run/(label+'.stderr');cmd=[unshare,'--user','--map-root-user','--net','--pid','--fork','--mount-proc','--kill-child','--','/usr/bin/python3','-I','-B',str(run/'namespace-controller.py'),str(net),ip,*map(str,args)]
    need(not ns['temp_inventory'](tmp),'tmp not empty before '+label);start=time.monotonic_ns()
    with stdout.open('xb') as o,stderr.open('xb') as e:
        with subprocess.Popen(cmd,cwd=work,env=env,stdout=o,stderr=e,start_new_session=True) as proc:
            try:status=proc.wait(timeout=timeout)
            except subprocess.TimeoutExpired:
                try:os.killpg(proc.pid,signal.SIGKILL)
                except ProcessLookupError:pass
                proc.wait();status=124
    row={'name':label,'argv':cmd,'cwd':str(work),'exit':status,'elapsed_monotonic_ns':time.monotonic_ns()-start,'stdout_sha256':digest(stdout),'stderr_sha256':digest(stderr)};newreceipts.append(row);record('command-receipts.jsonl',row);print(label,'exit',status,flush=True)
    need(status==0,'candidate command failed '+label)
    network=load(net);need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'provider namespace differs')
    if active:
        a=load(run/(label+'-loopback-active.json'));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'provider active namespace differs')
    need(not ns['temp_inventory'](tmp),'tmp not empty after '+label)
    return stdout.read_bytes()
transport={}
for name in original:
    if name.endswith('-transport-before.json') and name!='prior-transport-before.json':
        rows=load(safe(old,name));rows=rows if isinstance(rows,list) else [rows]
        for row in rows:
            key=row.get('run',ns['stage_pin'][0] if name=='d6b-transport-before.json' else None);need(key is not None and key not in transport,'duplicate transport baseline');transport[key]=row
need(len(transport)==184,'historical transport baseline count differs')
reuse_log=[]
checked_runs=[]
def reuse_archive(n,h):
    # The original evidence() has already checked digest(z)==h immediately before this predicate.
    previous=transport[n];reuse=previous['present'] and previous['sha256']==h
    reuse_log.append({'run':n,'sha256':h,'method':'EXACT_PRECHECKED_ZIP_IDENTITY' if reuse else 'FULL_ZIP_MEMBER_VERIFICATION'})
    return reuse
# Preserve original validation logic, except skip a redundant full ZIP decompression when
# the exact previously verified archive bytes are identified by their SHA-256.
class ArchiveReuse(ast.NodeTransformer):
    def visit_With(self,n):
        self.generic_visit(n)
        if len(n.items)==1 and isinstance(n.items[0].context_expr,ast.Call) and ast.unparse(n.items[0].context_expr.func)=='zipfile.ZipFile':
            return ast.copy_location(ast.If(test=ast.parse('not reuse_archive(n,zh)',mode='eval').body,body=[n],orelse=[]),n)
        return n
fn=[n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in ('evidence','stage_evidence')];need(len(fn)==2,'historical evidence helpers differ')
# These functions have only one ZipFile block each; both are preceded by exact ZIP hash checks.
need(all(sum(isinstance(x,ast.With) and any(isinstance(it.context_expr,ast.Call) and ast.unparse(it.context_expr.func)=='zipfile.ZipFile' for it in x.items) for x in ast.walk(f))==1 for f in fn),'historical ZIP scope differs')
# Add per-manifest progress without accumulating extra inventory objects.
evidence_fn=next(f for f in fn if f.name=='evidence');loop=next(n for n in evidence_fn.body if isinstance(n,ast.For));loop.body.extend(ast.parse("checkpoint(n,mh,count,exists,zh)").body)
def checkpoint(n,mh,count,exists,zh):
    record('historical-run-comparisons.jsonl',{'phase':history_label,'run':n,'manifest_sha256':mh,'entries':count,'zip_present':exists,'zip_sha256':zh if exists else None,'artifacts_verified':True})
    checked_runs.append(n)
    if len(checked_runs)%10==0 or len(checked_runs)==183:print('Historical manifests '+str(len(checked_runs))+'/183 verified',flush=True)
history_names=set();transport_changes=[]
def history_write(name,value):
    suffix='-'+history_label+'.json';need(name.endswith(suffix),'unexpected history output '+name);baseline=name[:-len(suffix)]+'-before.json';need(baseline in original and baseline not in history_names,'historical baseline differs '+baseline);history_names.add(baseline)
    observed=sha(canonical(value));expected=original[baseline]
    if '-transport-' in name:
        oldvalue=load(safe(old,baseline))
        if value!=oldvalue:transport_changes.append({'baseline':baseline,'before':oldvalue,'after':value})
    else:need(observed==expected,'historical artifact/manifest identity differs '+baseline)
    record('historical-comparison-receipts.jsonl',{'phase':history_label,'baseline':baseline,'expected_sha256':expected,'observed_sha256':observed,'exact':observed==expected,'availability_only':'-transport-' in name})
ns.update(reuse_archive=reuse_archive,checkpoint=checkpoint,write=history_write)
exec(compile_nodes([ArchiveReuse().visit(f) for f in fn]),ns)
def historical(label):
    global history_label
    history_label=label;reuse_log.clear();checked_runs.clear();history_names.clear();transport_changes.clear()
    prior=ns['evidence'](label);d6b,stage_entries=ns['stage_evidence'](label)
    need(len(prior[0])==183 and len(prior[1])==96 and len(prior[2])==3 and len(stage_entries)==419,'historical scope differs')
    need(len(checked_runs)==len(set(checked_runs))==183 and len(history_names)==362,'historical checkpoint/comparison count differs')
    need(d6b==checked(anchors['pr25'],ns['stage_pin'][0]),'D.6b root differs')
    write('historical-zip-reuse-'+label+'.json',{'verified_archive_identity':reuse_log,'availability_changes':transport_changes,'comparison_records':len(history_names),'pr26_manifest_count_including_maintenance':183,'pr26_artifacts_excluding_maintenance':93175,'pr25_manifests':96,'pr25_copies':3,'stage_artifacts':419})
    print('Historical preservation '+label+' PASS',flush=True)

def physical_all(label):
    print('Physical preservation '+label+': one inventory at a time',flush=True)
    for i,(baseline,kind,anchor,rel) in enumerate(PLAN,1):
        physical(checked(anchors[anchor],rel),kind,baseline,label)
        if i%10==0 or i==len(PLAN):print('Physical inventories '+str(i)+'/'+str(len(PLAN)),flush=True)
anchors={'root':root,'modernization':root.parent.parent,'pr25':root.parent/'pr25-validation-ZYJt8o'}
PAYLOADS={'common/httpOwnedJsonGet.ts': ['ee4f4a6b480a5a64e049f47eab81dc71cb76c08c4ff70074d4120780b7d00078', 'outbound-httpOwnedJsonGet.ts', 'eNq9VttOGzEQ/ZWBB0gkK937hTagSpWqVqVClD4BD87uJLEg9tb2lkaQf+94NyEBklJowVI2Wtsz58zMmbVPT4M0Yu63LSaV0haugVcVyvIDFqrE8rNREmYw1GoCu703Y2urlZXdt2dy+5ydhqEfszCMPLYNNAbINeoTdYHyYA+M1UKOGFwJjV/ERFiak/VkgLo1jrw8YZHvODjjGYOK2zGDwdS2+xlYcliqK3loGFy6KfrnZSmsUJJffhCGLApnsgRmUMsSh0JiuQLdnROO0jBjUZqEzyEcR1nG4jhJXpFw6sUhS700ew7hNPQiRhEHr0k4yzOW5sGzMpzmccwyL5tLQqOttQSih+XRmBt6avVr6hT4EW1nxC0Ss7ocIUUy5IVVevq/YnwQWJ5HEfM9z5+LvfW0Bw2xZqeBPqgKNXeOT8QEVe2gnpYC3wtyhxMm2dOqNuSXBu8FofFHjcauicb30sDBpPkLh+MHlDB6ZvG/h1NprOh1nex8P05DwknC/IXjyZKYcPIFzguVJwh8Kk8QZC9cniBKc8KJ8/zRljtS5pGeW9bnkWT8udN86oCMSOXpXDMVIRPxBYnjedrOpFvcGFpIHlj7bLy40bndDVv9/vJDBjs70Nn62pj3hPnGh/hJWhyhXlp04eZmiQbv+uDRTEtiMZbL+1Auz8u2YL2LmtxLtGiO0VRKGux2GxcN38TPSMFJEAdLvm6I4Srt/n3aKAmGivwwoDsru6JEaYWd7nbheoEYRpShJM7+HrExhntjqDTwK057OwVFZaEY1/IC1BAGqpyuNWnOhkZFPY0TLiTxPDQdJ4F1W1u3TlVO9q17buC7kDZ7rzWfbrCrnIQPeo4G6Xik0ZhO46XXKBTlyI43YfKiqCf1JSeF99q7UWu6bv/s7tQMkLp9Xdxtmh5ctTqOIbut2EpTsFUebD3TTncPfipRQn+f7nFr07rIRDHG4sK9zzb5amJctNIdxxuT2bhbLBsxolMVDg4WRNqJtrnPfwM6EFJa'], 'common/httpDecodedJson.ts': ['b8dc40e2766787b870cb4667880e3ae02f171160eb8f63ce9b4ad6f68cafa2a1', None, 'eNrNVktv20YQvutXTC4R5dKSkxZFIUU24iZIU9hpEbnwoSiK5XIoLrTaJXaXlmVL/72zy4dI2TF6KVAeJHIe38588yAnE/hZF1sjlrmDiI/gWnCjrc4cyU2hDXNCq/FgMoErwVFZTKFUKRpwOcL15xuQlXg8GIg12Tt4hK/IUpZIjOHGMGUzbdYx3BrhvBD2kBm9hqHSKU6tM8jWw9nBuRAFSqGetZsUJBEWbdeBk8bhpdFOig/I9bowaG1cyz+V6kEUzdNnlUn662M/SJEQ4AHxUvsU01+tVpc63cbwi3OFv/tojDat83iSB3lr7EG4VtYBz0u1WogHhDm8+RFO4M3Z2x9IOzk5gY/3BXEmHOjCnQo1C0xyJiWRqjfKhmdFvN8hUCYFASIwlcIKsbAgnAWJzOKAYEvlhCQHYQ+8edMOhPMlCIk5ZCalEyBnJLfonMR07GFuhUFItg5t8Gacl+vSE5VCSoxSerW29iyY8SxKsaZoxnDjzxfWIyntgAGViVMN4OtiAYnnZ9ZEI1RR1vRUZ3l0DtZ5PCatBrwX1oWoflNyC5oywnvGHdiy8Gmg91EOlfO+Qi3BJ4+GQiHdGL5oMGxT46IvWAiMUYZFmUhh85BNoAgVl9p6DKKFxJpw6oaHk8kA7wNvzG4Vh6xU3KuAFQWq9EPFiy97NAC6EuqPaaf1CTuEN6XkjD9iV9/8+Rfd+p7JqFppDBsi/8ozOQVVrhM0ccBri6DN9GlH8hz5agrRCObncKcF4RDpS9/5JA3FauA6JlYsFZNTeJ9QXovwMBhN4fdqqt55o3N4DMeLDKJXXwLAWNgFy2h2HC7RRG28I9jtDtHDuzmc9SXn8P3buvebv90uoPsrahiCV/P5gRB4/Rp6mqFIqdjCbYdPVUua7WfEBOW79xlNYoajUZ2iv1xu9AYUbvozHg2FumNSpMPRLNjuw69ERyPJkTo5pck+q3TVyK/R0QDPA1a79qJHyGm13lIw5poZqli7GeJqMoNVEFKVyyyj8sPfTcxx2AsJ4yuqkq9ON3Kz7TyFOHxPRHXAzRXqWB1Aw0dzpjjqDP4Qyv303hi2DVUM+rFvmytUS5dT6Q5lPG1zHh2d+CKDfiBOw4oYHsW07z21hH43fxJH36/p8OjY7Ai/IS1SpZRxBdox2ZOB4zk1oA/0OKfWOWi7nFXb/6JaKjB9sWu6x1UNBPtRt11o66zqbmnejC82y4aM8L9slM6+GVcrLjomrkfP/41QepvSdrbE6WOXt28xCvuuc/WW8+Pbrov5Yb9c9L4lovqkEUXct27XzkX/c6Pj0SbR96S11Dodf8l0z2u35Kxd0m3o3SXarQHbMBri5vMgSsL7I2yrOHRhTIRVL4aW0T2gpI+Of4dRB/BtsEGv5/aDfwD9NFhi'], 'decoded-wire-probe.cjs': ['8a274ad9e9b3f795ed368fd648f78351a66b8b51c3f98a256e6363f8075f0a13', 'outbound-post-probe.cjs', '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']}
# Candidate changes are confined to the disposable copy. The accepted source and all previous probes remain unchanged.
baseline=load(safe(old,'outbound-post-compiled.json'))
need(digest(safe(work,'common/httpOwnedJsonGet.ts'))=='e471473c4dbad8a472be92cc5ad902a6b7a95b3bbe6078ba5244a4e363d11699','accepted owned GET source differs')
need(absent(work/'common/httpDecodedJson.ts'),'unexpected decoded helper exists')
identities=[]
for rel,(expected,previous,encoded) in PAYLOADS.items():
    raw=zlib.decompress(base64.b64decode(encoded))
    if previous is not None:
        prior=safe(old,previous).read_bytes();need(sha(prior)==original[previous],'candidate/probe base differs')
        text=prior.decode()
        for a,b,t in reversed(json.loads(raw)):text=text[:a]+t+text[b:]
        raw=text.encode()
    need(sha(raw)==expected,'payload digest differs '+rel)
    if rel.startswith('common/'):
        (work/rel).write_bytes(raw);archive='decoded-'+Path(rel).name;(run/archive).write_bytes(raw)
        identities.append({'path':'ts/nni_manager/'+rel,'archive':archive,'sha256':expected,'bytes':len(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
    else:(run/rel).write_bytes(raw)
write('decoded-candidate-identities.json',identities)
# Early pinned lint and compile are run before expensive full preservation scans.
receipts=load(safe(old,'command-receipts.json'));args={x['name']:x['argv'][15:] for x in receipts}
def archived_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(prior_work),str(work)).replace(str(old),str(run)) for x in a]
print('Early pinned production lint and strict compilation',flush=True)
command('route-entry-lint',archived_args('route-entry-lint')+['common/httpDecodedJson.ts'],120)
# Rebuild all the exact R3 compile targets, adding only the new helper; remove only new disposable emitted tree.
shutil.rmtree(checked(work,'emitted'))
command('route-entry-compile',archived_args('route-entry-compile')+['common/httpDecodedJson.ts'],180)
compiled=inventory(work,'stage_inventory')
changed={k for k in baseline.keys()&compiled.keys() if baseline[k]!=compiled[k]};added=set(compiled)-set(baseline);removed=set(baseline)-set(compiled)
need(changed=={'common/httpOwnedJsonGet.ts','emitted/common/httpOwnedJsonGet.js'} and added=={'common/httpDecodedJson.ts','emitted/common/httpDecodedJson.js'} and not removed,'compiled candidate unexpected delta')
write('decoded-compiled-delta.json',{'changed':sorted(changed),'added':sorted(added),'removed':sorted(removed),'entries':len(compiled)})
write('decoded-compiled.json',compiled);compiled_sha=sha(canonical(compiled));del compiled,baseline
for label in args:
    if label.endswith('-syntax'):
        src=Path(args[label][-1]);need(src.parent==old and src.name.endswith('-probe.cjs'),'archived probe path differs');dest=run/src.name
        if absent(dest):dest.write_bytes(safe(old,src.name).read_bytes())
        need(digest(dest)==original[src.name],'probe copy differs')
command('decoded-wire-syntax',[node,'--check',run/'decoded-wire-probe.cjs'],30)
print('Early screen PASS; full historical preservation and tests follow',flush=True)
physical_all('before');historical('before')
# Run new controls first, then all affected prior tests. Fresh journals are independently projected.
new_result=None;repeats={};errors_by_group={}
def verify_candidate():
    observed=inventory(work,'stage_inventory');need(sha(canonical(observed))==compiled_sha and not ns['temp_inventory'](tmp),'candidate or tmp changed')
def run_group(tag,fn):
    try:fn()
    except (RuntimeError,ValueError,TypeError,KeyError,IndexError,AssertionError,OSError) as exc:
        verify_candidate();errors_by_group[tag]=str(exc);write(tag+'-failure.json',{'status':'INCOMPLETE','reason':str(exc)});print('Batch group incomplete:',tag,str(exc),flush=True)
    finally:write(tag+'-checkpoint.json',{'group':tag,'errors':errors_by_group,'completed_repeats':repeats,'decoded':new_result})

def decoded_wire():
    global new_result
    stdout=command('decoded-wire-tests',[node,run/'decoded-wire-probe.cjs',run/'decoded-wire-events.jsonl'],600,True)
    report=json.loads(stdout);write('decoded-wire-observations.json',report);rows=report['rows'];events=[json.loads(l) for l in (run/'decoded-wire-events.jsonl').read_bytes().splitlines()]
    modes=['identity','gzip','deflate','br','gzip-exact','gzip-over','gzip-bomb','gzip-wire-exact','gzip-wire-over','gzip-truncated','deflate-truncated','br-truncated','gzip-invalid-utf8','gzip-invalid-json','gzip-error-status','stacked','duplicate','unknown','gzip-cancel','gzip-reset','gzip-default-denied','wire-invalid']
    labels=[r+'/'+m+'/'+x for r in route_names for m in ('GET','POST') for x in modes]
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['qualified']==len(rows)==len(labels)==264 and [r['label'] for r in rows]==labels,'decoded wire qualification differs');project(events,rows,'decoded-wire')
    for row in rows:
        route,method,mode=row['route'],row['method'],row['mode'];after=row['after'];es=[e for e in events if e['label']==row['label']];ec=collections.Counter(e['type'] for e in es)
        n=int(mode!='wire-invalid');connects=n if not route.endswith('direct') else 0;size=17 if method=='POST' else 0
        need(row['expectedBytes']==size and row['byteLimit']==32 and row['expectedRequests']==n,'decoded expected size/count differs')
        need(ec['origin']==ec['body-received']==ec['target-connection']==after['requests']==after['received']==after['targets']==n and ec['connect']==ec['proxy-connection']==after['connects']==after['proxies']==connects,'decoded wire counts differ')
        need(ec['attempt']==1 and ec['claim']==after['claims']==0 and after['allowance']==2 and ec['warning']==after['warnings']==int(route.startswith('scoped-')),'decoded claim/warning differs')
        for e in es:
            if e['type'] in ('origin','body-received','connect'):
                need(e['valid'] and e['state']['gate']['reserved']=={'exchanges':1,'azureBytes':0,'kubeRequestBytes':size,'kubeResponseBytes':32} and e['state']['allowance']==2,'decoded lease/wire differs')
                if e['type']=='body-received':need(e['bytes']==size,'decoded request body differs')
        expected={'gzip-over':'body-limit','gzip-bomb':'body-limit','gzip-wire-over':'body-limit','gzip-invalid-utf8':'invalid-utf8','gzip-invalid-json':'invalid-json','gzip-cancel':'cancelled','gzip-truncated':'operation-failed','deflate-truncated':'operation-failed','br-truncated':'operation-failed','stacked':'operation-failed','duplicate':'operation-failed','unknown':'operation-failed','gzip-reset':'operation-failed','gzip-default-denied':'operation-failed'}.get(mode)
        final=row['final']
        if mode=='wire-invalid':need(not final['ok'] and final['error']['name']=='HttpBudgetError' and final['error']['code']=='invalid','invalid wire cap differs')
        elif expected:need(not final['ok'] and final['error']['name']=='HttpOperationFailure' and final['error']['primary']==expected and final['error']['failedOwners']==0,'decoded terminal failure differs '+row['label'])
        else:need(final=={'ok':True,'value':{'statusCode':503 if mode=='gzip-error-status' else 200,'value':{'ok':True,**({'v':'x'*14} if mode=='gzip-exact' else {})}}},'decoded success differs')
        if mode=='gzip-exact':need(row['decodedBytes']==32,'decoded exact boundary differs')
        if mode=='gzip-over':need(row['decodedBytes']==33,'decoded over boundary differs')
        if mode=='gzip-bomb':need(row['decodedBytes']==1024*1024+2 and row['wireBytes']<row['decodedBytes'],'decoded bomb projection differs')
        if mode=='gzip-wire-exact':need(row['wireBytes']==row['wireLimit'],'wire exact boundary differs')
        if mode=='gzip-wire-over':need(row['wireBytes']==row['wireLimit']+1,'wire over boundary differs')
        need(not any(after['gate']['reserved'].values()) and not after['gate']['waiting'] and all(o['pending']==0 and (route.endswith('direct') or o['allClosed']) for o in after['owners']),'decoded final resource ownership differs')
    need(not (run/'decoded-wire-tests.stderr').read_bytes() and b'fixture-original-token' not in stdout and b'fixture-original-token' not in (run/'decoded-wire-events.jsonl').read_bytes(),'decoded raw credential/stderr differs')
    new_result={'qualified':264,'events':len(events),'journal_sha256':digest(run/'decoded-wire-events.jsonl'),'probe_sha256':digest(run/'decoded-wire-probe.cjs')};write('decoded-wire-summary.json',new_result)

def regression():
    stdout=command('route-entry-regressions',archived_args('route-entry-regressions'),300,True);report=json.loads(stdout);write('route-entry-regressions.json',report)
    need(report['stats']['tests']==report['stats']['passes']==250 and report['stats']['pending']==report['stats']['failures']==0 and [x['fullTitle'] for x in report['tests']]==sel['fresh_expected']==[x['fullTitle'] for x in report['passes']],'fresh regression title/count differs');repeats['regressions']=250

def repeat(tag,meta):
    label=tag+'-tests';stdout=command(label,archived_args(label),420,True)
    report=json.loads(stdout);write(tag+'-observations.json',report);rows=report['rows'];j=run/(tag+'-events.jsonl');events=[json.loads(l) for l in j.read_bytes().splitlines()]
    oldreport,oldevents,_=report_events(old,tag);oldrows=oldreport['rows']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['qualified']==len(rows)==meta['qualified'] and [r['label'] for r in rows]==[r['label'] for r in oldrows],'repeat count/label differs '+tag);project(events,rows,tag)
    if tag=='outbound-post':exec(outbound_code,{**ns,'rows':rows,'events':events})
    if tag in ('adapter-auth','adapter-status','provider-post'):exec(provider_code,{**ns,'rows':rows,'events':events,'adapter_cases':cases,'is_provider':tag=='provider-post'})
    for r,o in zip(rows,oldrows):
        need(r['final']==o['final'] and all(r['after'].get(k)==o['after'].get(k) for k in ('allowance','claims','competing','connects','constructed','dispatches','gate','peers','proxies','requests','targets','warnings','received','issuerRequests','refreshes')),'repeat stable result differs '+r['label'])
        need([e['status'] for e in events if e['label']==r['label'] and e['type']=='origin']==[e['status'] for e in oldevents if e['label']==r['label'] and e['type']=='origin'],'repeat status order differs '+r['label'])
    need(not (run/(tag+'-tests.stderr')).read_bytes(),'repeat stderr differs '+tag)
    repeats[tag]=len(rows);write(tag+'-repeat-summary.json',{'qualified':len(rows),'journal_sha256':digest(j),'prior_report_sha256':original[tag+'-observations.json'],'events':len(events)})

try:
    run_group('decoded-wire',decoded_wire)
    run_group('regressions',regression)
    for tag,meta in (progress['repeated']|progress['new']).items():run_group(tag,lambda tag=tag,meta=meta:repeat(tag,meta))
finally:
    verify_candidate();write('decoded-end.json',inventory(work,'stage_inventory'));write('decoded-tmp-end.json',ns['temp_inventory'](tmp))
    physical_all('after');historical('after');verify_original('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
    aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
    need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(not errors_by_group and new_result is not None and sum(repeats.values())==940,'one or more decoded batch groups incomplete')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'explicit-opt-in-decoded-response-candidate','fresh_regressions':250,'fresh_repeated_current_probes':690,'new_runtime_observations':264,'new_runtime_outcomes':0,'decoded':new_result,'repeats':repeats,'candidate_identities':identities,'physical_comparisons_per_phase':163,'accepted_r3_manifest':R3_MAN,'limits':['Explicit positive per-exchange wire cap; default coding denial unchanged. Single exact gzip/deflate/br or identity; no automatic compression negotiation, SDK/issuer deployment opt-in, or parsed-object/process RSS bound. No production publication.','Full applicable integration/publication validation remains mandatory.']})
print('Decoded-response batch COMPLETE; independent review pending',flush=True)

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
    printf 'Decoded response batch INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'Decoded response batch COMPLETE; independent review pending.\n'
