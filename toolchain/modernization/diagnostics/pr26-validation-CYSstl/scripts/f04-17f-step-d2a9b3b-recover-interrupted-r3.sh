#!/usr/bin/env bash
# Read-only interrupted R3 evidence snapshot; not a qualification run.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
run="$root/step-d2a9b3b-outbound-post-batch-r3-fLQ4rp"
test -d "$root" && test ! -L "$root"
test -d "$run" && test ! -L "$run"
python3 -I -B - "$run" "$0" <<'PY'
import datetime, hashlib, json, os, re, stat, sys, tempfile, zipfile
from pathlib import Path
r, script = map(Path, sys.argv[1:])
out = r.parent / (r.name + '-interrupted-snapshot.zip')
def need(ok, msg):
    if not ok:
        raise RuntimeError(msg)
def sha(p):
    with p.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()
def regular(p):
    return p.is_file() and not p.is_symlink()
def load(n):
    p = r / n
    need(regular(p), 'missing/nonregular artifact: ' + n)
    return json.loads(p.read_bytes())
def absent(p):
    return not p.exists() and not p.is_symlink()
def identity(p):
    s = p.lstat()
    need(stat.S_ISREG(s.st_mode), 'nonregular artifact: ' + str(p))
    return (s.st_dev, s.st_ino, s.st_size, s.st_mtime_ns, s.st_ctime_ns, s.st_mode)
def walk_error(e):
    raise e
def inventory():
    rows = {}
    for parent, dirs, files in os.walk(r, followlinks=False, onerror=walk_error):
        d = Path(parent)
        if d == r and 'scratch' in dirs:
            dirs.remove('scratch')
        for name in dirs:
            p = d / name
            need(p.is_dir() and not p.is_symlink(), 'unsafe directory: ' + str(p))
        for name in files:
            p = d / name
            rel = p.relative_to(r).as_posix()
            need('\n' not in rel and '\r' not in rel and '\\' not in rel, 'unsafe filename')
            need(rel not in rows, 'duplicate artifact: ' + rel)
            rows[rel] = (p, identity(p))
    return dict(sorted(rows.items()))
need(absent(out), 'snapshot already exists; no overwrite')
for name in ('test-exits.tsv','runtime-evidence.sha256','summary.json'):
    need(absent(r / name), 'completion artifact now exists: ' + name)
need(absent(r.with_suffix('.zip')), 'original ZIP now exists')
need(regular(r/'driver.sh') and sha(r/'driver.sh') ==
     '86646092f60a491c4fe014d988cc1469f51e40c24c3b82d21dadd95796af432f',
     'R3 driver identity mismatch')
for name in ('outbound-post-compiled.json','outbound-post-end.json'):
    need(regular(r/name) and sha(r/name) ==
         '84b1f65b2dc78ef1dd51fd06bc7207ff319ddc82a811d09e0fdbed347b814dd2',
         'candidate inventory identity mismatch: ' + name)
need(load('outbound-post-tmp-end.json') == {}, 'temporary inventory differs')
p = load('outbound-batch-progress.json')
need(sum(x['qualified'] for x in p['repeated'].values()) == 492, 'repeat count differs')
need(p['new']['outbound-post']['qualified'] == 150, 'outbound count differs')
need(set(p['incomplete']) == {'provider-post'}, 'incomplete group differs')
report = load('provider-post-observations.json')
need(report['qualified'] == 47 and len(report['rows']) == 48, 'provider count differs')
need([x['label'] for x in report['rows'] if not x['qualified']] ==
     ['https-connect/auth-repeat-401'], 'failed provider label differs')
receipts = load('command-receipts.json') + load('early-screen-receipts.json')
need(isinstance(receipts,list) and len({x['name'] for x in receipts}) == len(receipts),
     'duplicate command receipt')
for row in receipts:
    name = row['name']
    need(re.fullmatch(r'[a-z0-9-]+',name) is not None, 'invalid receipt name')
    for stream in ('stdout','stderr'):
        pth = r / (name+'.'+stream)
        need(regular(pth) and sha(pth) == row[stream+'_sha256'],
             'receipt digest differs: ' + str(pth))
original = inventory()
expected = {}
for i,(name,(pth,ident)) in enumerate(original.items(),1):
    expected['original/'+name] = sha(pth)
    need(identity(pth) == ident, 'artifact changed during initial hash: ' + name)
    if i % 100 == 0:
        print(f'Snapshot hashing {i}/{len(original)}', flush=True)
metadata = {
    'status':'INTERRUPTED_SNAPSHOT_NOT_ACCEPTED',
    'run':r.name,
    'created_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'original_artifacts':len(original),
    'original_controller_exit':'NOT_RECORDED',
    'original_manifest':'NOT_CREATED',
    'original_zip':'NOT_CREATED',
    'final_preservation':'INCOMPLETE',
    'candidate_inventory_record_sha256':'84b1f65b2dc78ef1dd51fd06bc7207ff319ddc82a811d09e0fdbed347b814dd2',
    'local_reported_repeated':492,
    'local_reported_outbound':150,
    'local_reported_provider_qualified':47,
    'new_acceptance_credit':0,
    'runtime_rerun':False,
    'notes':['New snapshot hashes are not original runtime manifest hashes.',
             'Scratch excluded before traversal; original files left in place.',
             'Physical candidate and historical preservation remain pending.']
}
extra = {
    'recovery/metadata.json':(json.dumps(metadata,indent=2,sort_keys=True)+'\n').encode(),
    'recovery/snapshot-driver.sh':script.read_bytes()
}
for name, raw in extra.items():
    expected[name] = hashlib.sha256(raw).hexdigest()
manifest_name = 'recovery/snapshot.sha256'
manifest = ''.join(f'{h}  {n}\n' for n,h in sorted(expected.items())).encode()
expected[manifest_name] = hashlib.sha256(manifest).hexdigest()
fd, tmpname = tempfile.mkstemp(prefix='.'+out.name+'-',suffix='.partial',dir=r.parent)
os.close(fd)
tmp = Path(tmpname)
try:
    def add_bytes(z,name,raw):
        info = zipfile.ZipInfo(name)
        info.create_system = 3
        info.external_attr = (stat.S_IFREG | 0o600) << 16
        info.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(info,raw)
    with zipfile.ZipFile(tmp,'w',compression=zipfile.ZIP_DEFLATED) as z:
        for i,(name,(pth,ident)) in enumerate(original.items(),1):
            need(identity(pth) == ident, 'artifact changed before packaging: ' + name)
            z.write(pth,'original/'+name)
            if i % 100 == 0:
                print(f'Snapshot packing {i}/{len(original)}',flush=True)
        for name,raw in extra.items():
            add_bytes(z,name,raw)
        add_bytes(z,manifest_name,manifest)
    with zipfile.ZipFile(tmp) as z:
        names = z.namelist()
        need(all(stat.S_IFMT(i.external_attr >> 16) == stat.S_IFREG and not i.is_dir() for i in z.infolist()), 'nonregular ZIP member')
        need(len(names)==len(set(names))==len(expected) and set(names)==set(expected),
             'snapshot ZIP coverage differs')
        for i,name in enumerate(names,1):
            with z.open(name) as f:
                need(hashlib.file_digest(f,'sha256').hexdigest()==expected[name],
                     'snapshot ZIP digest differs: '+name)
            if i % 100 == 0:
                print(f'Snapshot verifying {i}/{len(names)}',flush=True)
    need(inventory()==original,'original artifact names or metadata changed')
    for name,(pth,ident) in original.items():
        need(sha(pth)==expected['original/'+name] and identity(pth)==ident,
             'original artifact changed: '+name)
    with tmp.open('rb') as f:
        os.fsync(f.fileno())
    zip_hash = sha(tmp)
    os.link(tmp,out)
    print('Snapshot manifest SHA-256:',expected[manifest_name])
    print('Snapshot ZIP SHA-256:',zip_hash)
    print('UPLOAD:',out,'('+str(out.stat().st_size)+' bytes)')
finally:
    tmp.unlink()
PY
