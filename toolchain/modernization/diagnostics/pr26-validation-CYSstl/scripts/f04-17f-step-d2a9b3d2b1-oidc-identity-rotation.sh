#!/usr/bin/env bash
# D.2a.9b.3d.2b.1: pinned OIDC identity verification and rotation ownership; unchanged transport evidence reuse.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a9b3d2b1-oidc-identity-rotation.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a9b3d2b1-oidc-identity-rotation-XXXXXX")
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
DECODED_DOCS='004d9c48f5da28d06450d7b8bd4fa59f0ca74faf'
DECODED_RUN='step-d2a9b3c-decoded-response-batch-RKgWgI'
DECODED_ZIP='42d5f206ccb12312bfe55c15cf64ed745aeecd4df6a54c08a19646a2cc1f5ffc'
DECODED_MAN='f100fdb24d62879908f574aa13f45d6bc3671153651d7360b46ebbed2a640964'
DECODED_DRIVER='fb5a317a988b2af013817447b9b58d344fb63583cecf76de1fdf57741972f4e0'
DECODED_CAND='e52f03f3229ef961faeb67a93bbc767d49286a3981c673ed99e26443a69d8ba7'
OIDC_DOCS='bc4b5a74b4477b8e5e40c0c8ee265d1b1b368940'
OIDC_RUN='step-d2a9b3d1-oidc-protocol-batch-DKU05j'
OIDC_ZIP='8c61661d22e11c19519ccba39b99af1ff046028727249038596f25efe1099ba0'
OIDC_MAN='f80ac59152afe4d23b18a3ca6f5fc3ebf3aaf2d803086682c57fc39534f5e50a'
OIDC_DRIVER='e6e82a09bd4e5fc34982140e203775e5b27352fea3a4b5fd715efc6559a76cef'
OIDC_CAND='d841fbad53f07286faf1398152a7daa4af4775de99f717456cd606169b9a2a50'
MUT_DOCS='48e05d19e94f785916fa4e7e42cd4d70c8cf6c91'
MUT_RUN='step-d2a9b3d2a-bounded-mutation-batch-Su2EgN'
MUT_ZIP='b7b7c3cea360ef4bae2d593a08a40d62f33762e868abc908c83215c8edce4d41'
MUT_MAN='cb90f9073d96eb3671545386ddc337b792e500be28fd45a15fecf69a0de85865'
MUT_DRIVER='2389835d592f64e4abc499d77ad3fa351b612fb12908d26cf449a18126320ccf'
MUT_CAND='be9d01ee541484d32e36bb89a7b1a41384891ac72474f69a8c961cd9d586615d'
INTERRUPTED='step-d2a9b3b-outbound-post-batch-r3-fLQ4rp'
FAILED_RECOVERY='step-d2a9b3b-r3-resume-tgllMt'
RECOVERY_MAN='35d5e140883cdd6d9deee05d37c60f0fb72a7d07a5cf07eca1f1db23c4471f61'
RECOVERY_ZIP='e71cf67e45235e367ac6d632063165d9534fb4120b712969efa4501036599826'
SNAP='5a837809986b3fd5eb66a1903644c0d39c1270339c19d1fd75cacf8c22679c3a'
SNAP_MAN='ba5deb168829865f29b0630c473a8fa1582f7b78a58328fa1bd6187f25b1db90'
PLAN=json.loads(zlib.decompress(base64.b64decode('eNq1XFtbozoU/S8+D6OlrdpHddRqdWa03up85/PjktIoBQxQW3/9CbdCKA3Jhr6cMzNk77VWstcmoaX//u250yk2sGYrLsEWdugfdDR1Cfr57rvO3o89P9As9IadBXICl6zovxDXDeILyFMMVeso6xTYoaNtW/l8v3jU0b5vEC0wZvvZ9b3/fvzbm+IFUkxMkBFAIXVV7yjFPBnu/Wh0//2xxi0MiaEdb64EBKFauLlrIuLgby3A8QiH/l1ZqL2favfngWJjJ1wqy8Pevo31/ejaGw0IbeTvU4QYiagwbWaHKsvUaKGJA4WmOr41wpOntSxDc0xsagFKREXcZkijjP3WhGHHsEMTxeJiFI9QhUYUBRbWNTpKIU2m8uA9wE5eK/mIRB1lShcRjqnqRdA03eq593R3WIGZDoih/YBgWlttKLeUNFkmejL47l1uFZ0Onoa2vTvMKHuMtkYwNGOGdlGuNO3+G/1f9Ie0mrBLFIuWsBxc1GwI8t2QGCgJp3DOp+bejLe4I0HSQ9NCgSwW9bCHSGyVLAOFOzq5GxxZXLgIQBasq+hu6JjITKKfPs3bmyMuivvlICIL04vmz3MdHyXx/gx7inrqLK/4YAHSiEkjZPH6a1nrDO/G5AsTLpo303zp0jhMwwI8j1rh9OS093rChSEoICtZmKM0zHNtbKwUazn/PJtxYah+evtTSEcW6ljLYqO1Sivj/pdqDe+FANVWAGmai+fZyNb5BUI0hxYWkXbZsV6ITa199ffz4+qbi5fe+QPblwY0isE+7hwNHrhQ8zAIaXsErJ+ZxUZIU1W/vBwIIanNkGj8qz25f10KggVzrwQYoLnXBI9mrJzApkilOWRhfIP2a1N66lAWqHk4BsHfnXDFb4dpBEBOHRoriW4MlitI5U3TUB/ZKNm8mB9//KcJv+1maABdtYCVwtQWhNEkD8dm6F+IaFPb0baJycozXMeJOoysOitFyuL7T6MD+w9XWDYUoKsGjZWU3BGSAFlZMyY6vqs89oerq4PaDU4WA1BXD1pVkmmzkVWI2fDI2JPb5/MVFijKLEZeYj1qlURgn3zPAtMVoWC/x8Pxx6uARHi/rEctSYz3gChKKL8z+Oiw8Rp5Gd1ZAlvVdDxAXw1kSRyiBBwLtOv5UDUm/vzcOr065msrDIdI4yOy0rInQutDibw+ehbdyEK6ins6eui9imwm8zCQWjH8StlxCfiQGz2FpdPMphlg9XjxLqI4x4UproPmilVbEUvTfC5e3/0zGb1qW3o30bmSe+1I7im9l+fPGZKR3GtN8gY6V3K/Hcl9ZfaiHVyOZST3W5O8gV558khHQ/TS3pEmYZEn3tdwhEXOImkAULEgfuVKY9+106dkEOX5bOeJlmgezD5F1jqPgSoXwC8dZ/Ey2suQ0A+AinUmx9D5RWaP/LN6YThYJxeVlRg/tNMIhlazun7GUsj0Muve/nH4D2rz0WCZAtCVZ1G0wOhLXm5XSxMk27g0jTo5udFPRU6kyXiIWiHk6g0k7Bj30dVLGVbXr9ZwKLSJBJ/jalG37JE1AnjmT9GMcopo77o8n7w8H4rtltMoiFIR7KpjOfR5w0fX7JRS0Cl2p8rIs+aLM4HjeYPHD6LgWx6tNGhRXfrfqkSri/GF/UvocUvDTiXIYKNRZR9F0h37DPs0OzYATysieOZzUXYVrq/tM+u8rnkVqKxH7JjJtnFbiQGXRpzR9gVSd7hANPn11/zrryG8Ruru1miTjOQyqTtYpk1S7EotEMFTnG2bmy0V6hTS5Tfk+HCofnfdR/4ylag0eAIiw0RgjUrEmhSQBLHKcdtZgUpHgk71QS+OaVY0KpssO76NbyfWROi8F4c1qhYhCgKFwmRZT+yuCNUVCJMC+KxblEvFkG1MYIUqxGJjg2SEhNCsbdTptLOZMD8nhwc3nb+ndRsmNrpJyUqxEajcjWQNqleKW10Rb2QCF7IULX49b+Qp/MOuK2vrSB4/kOekeLHW0yyLoPh7aW04T2WO94VDgt1//DqZc11XZtLIdKJEBAxX5tXEb6K06rxW5gS3migjvs3KfJq5TLiKRBxWppamW+24qipGcUjBXC9Kh3V88l3A9NEb3O4DLc1kYt+LYLKU9y9HA08X+BZjOh7sc1EGAh5nCEENLsqnztwMGZizRanwXc0QgVtauFJE7MxwgnpZonL4PmbYyJtYlAfHwOnrAY2e3Qz0zjoP8mwt/tLZ88PAPrTEbZwTgRtagIesmXNaYFsLsJKydE4JaG4BQhLGzuk0sLhIBUnbO2cGNrpYRfFNntMAOFyAAMfdSYnTkKlrhD6kVFQtS5K8AhB/WkETXl0/LMa3cnfpmEnBgLsiI+vxNTe4xQWZSfl8TQtqc0FSEl5fU2piddGSkvb7mh3c7uIVxvd8MQnQ+IJUOO6P+dHqtzU8b9AB9A6bSR0PNe9M3PpMcCP71zCR9T2Tq4H3a2hJmZ5JBDZ+DSMJxzNpGrm+royk7c5ka2D5+qqS2MSz85VQa50Rg7HtG9rZAFDvqWHANp2phu3i644NWg1teuVs/a+RF/7mtptySLMmU89BoNGUMzRpL/WE6lpMORzeWOq58JtLObhZSxEoF5G2Us7RpJkIVQ+/oWzMEbSNCHCpayXleFg3qSdS2sa4YYAUmhG4BrR9FVO478d3R/lbXsVLlbuXwnWgXj6Bqj2b7boeTKuqFVOcf65+91a51vzK9o1afBmqlAtf+rDIMJAX0CqYYaDfk5mN4bRpgIjy/X5y9zotyU0uVX5IxDAAS+aTYEXTAfP4xyamWmjLv6GVIdJpLme6OTm/e8nf9y9frv5RA3YMfAYE+LCf0duuHxLa8eLnlPKTkE44m+YC3xvdR6kZYBOA9AtRYQvf1LyoUOTfdhro3Tw6eQKU4M2DWajlrymUxlTWfk4CIluMxxbdamu6o1TD54fra5B0tU3pm1RKX1QOg/j+Dlt2PY/33Oi9ixhz9nLrjdX8d6aYIZXfWS6QAGkX4rFNuNqacJrq8vfTq3kO0q62qX2TSiY//8LgFC+DuDm0Jb+rTG/uesTbchAqTYY796Lt1i5wedPOXoumHDlm8/ne4JDNd6yrdo49ovbXOIdKNCB638C9NkbLj/2ZO0f+Pgmd6Fd09h0HvyU/Afbf/wZhN3c=')))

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
decoded_root=checked(root,DECODED_RUN)
decoded_entries=pinned_manifest(decoded_root,'runtime-evidence.sha256',DECODED_MAN,165)
need(decoded_entries['driver.sh']==DECODED_DRIVER and decoded_entries['decoded-compiled.json']==decoded_entries['decoded-end.json']==DECODED_CAND,'accepted decoded identities differ')

oidc_root=checked(root,OIDC_RUN)
oidc_entries=pinned_manifest(oidc_root,'runtime-evidence.sha256',OIDC_MAN,43)
need(oidc_entries['driver.sh']==OIDC_DRIVER and oidc_entries['oidc-compiled.json']==oidc_entries['oidc-end.json']==OIDC_CAND,'accepted OIDC identities differ')

mutation_root=checked(root,MUT_RUN)
mutation_entries=pinned_manifest(mutation_root,'runtime-evidence.sha256',MUT_MAN,44)
need(mutation_entries['driver.sh']==MUT_DRIVER and mutation_entries['mutation-compiled.json']==mutation_entries['mutation-end.json']==MUT_CAND,'accepted mutation identities differ')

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
    need(safe(decoded_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','decoded controller differs')
    check_artifacts(decoded_root,decoded_entries,{'runtime-evidence.sha256':DECODED_MAN})
    need(safe(oidc_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','OIDC controller differs')
    check_artifacts(oidc_root,oidc_entries,{'runtime-evidence.sha256':OIDC_MAN})
    need(safe(mutation_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','mutation controller differs')
    check_artifacts(mutation_root,mutation_entries,{'runtime-evidence.sha256':MUT_MAN})
    rows=[optional_zip(MUT_RUN+'.zip',MUT_ZIP),optional_zip(OIDC_RUN+'.zip',OIDC_ZIP),optional_zip(oldname+'.zip',R3_ZIP),optional_zip(FAILED_RECOVERY+'.zip',RECOVERY_ZIP),optional_zip(INTERRUPTED+'-interrupted-snapshot.zip',SNAP),optional_zip(DECODED_RUN+'.zip',DECODED_ZIP)]
    write('original-'+label+'.json',{'accepted_r3_manifest':R3_MAN,'accepted_artifacts':len(original),'failed_recovery_manifest':RECOVERY_MAN,'failed_recovery_artifacts':len(failed_entries),'interrupted_snapshot_manifest':SNAP_MAN,'interrupted_original_artifacts':len(interrupted_entries),'archives':rows,'exact_live_artifacts':True,'accepted_decoded_manifest':DECODED_MAN,'accepted_decoded_artifacts':len(decoded_entries),'accepted_oidc_manifest':OIDC_MAN,'accepted_oidc_artifacts':len(oidc_entries),'accepted_mutation_manifest':MUT_MAN,'accepted_mutation_artifacts':len(mutation_entries)})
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
    need(gs('rev-parse',DECODED_DOCS+'^')==ACCEPT_DOCS and set(gs('diff','--name-only',ACCEPT_DOCS,DECODED_DOCS).splitlines())==ns['docs'],'decoded acceptance documentation scope differs')
    need(gs('rev-parse',OIDC_DOCS+'^')==DECODED_DOCS and set(gs('diff','--name-only',DECODED_DOCS,OIDC_DOCS).splitlines())==ns['docs'],'OIDC acceptance documentation scope differs')
    need(gs('rev-parse',MUT_DOCS+'^')==OIDC_DOCS and set(gs('diff','--name-only',OIDC_DOCS,MUT_DOCS).splitlines())==ns['docs'],'mutation acceptance documentation scope differs')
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
decoded_summary=load(safe(decoded_root,'summary.json'))
need(decoded_summary['status']=='COLLECTED_NOT_ACCEPTED' and decoded_summary['fresh_regressions']==250 and decoded_summary['fresh_repeated_current_probes']==690 and decoded_summary['new_runtime_observations']==264,'accepted decoded scope differs')
decoded_receipts=[json.loads(l) for l in safe(decoded_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(decoded_receipts)==len({r['name'] for r in decoded_receipts})==18 and all(r['exit']==0 for r in decoded_receipts),'accepted decoded receipts differ')
for r in decoded_receipts:
    for stream in ('stdout','stderr'):need(decoded_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'decoded output digest differs')
    network=load(safe(decoded_root,r['name']+'-namespace.json'))
    need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'decoded namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in decoded_entries:
        a=load(safe(decoded_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'decoded active namespace differs')
for tag,meta in (progress['repeated']|progress['new']).items():
    report,events,j=report_events(decoded_root,tag);rows=report['rows'];oldreport,oldevents,_=report_events(old,tag);oldrows=oldreport['rows']
    need(report['qualified']==len(rows)==meta['qualified'] and [r['label'] for r in rows]==[r['label'] for r in oldrows],'decoded repeat scope differs '+tag)
    project(events,rows,tag)
    if tag=='outbound-post':exec(outbound_code,{**ns,'rows':rows,'events':events})
    if tag in ('adapter-auth','adapter-status','provider-post'):exec(provider_code,{**ns,'rows':rows,'events':events,'adapter_cases':cases,'is_provider':tag=='provider-post'})
    for r,o in zip(rows,oldrows):
        need(r['final']==o['final'] and all(r['after'].get(k)==o['after'].get(k) for k in ('allowance','claims','competing','connects','constructed','dispatches','gate','peers','proxies','requests','targets','warnings','received','issuerRequests','refreshes')),'decoded repeat stable result differs '+r['label'])
        need([e['status'] for e in events if e['label']==r['label'] and e['type']=='origin']==[e['status'] for e in oldevents if e['label']==r['label'] and e['type']=='origin'],'decoded repeat status order differs '+r['label'])
report,events,j=report_events(decoded_root,'decoded-wire');rows=report['rows']
accepted_source=safe(decoded_root,'driver.sh').read_text();need(sha(accepted_source.encode())==DECODED_DRIVER,'accepted decoded driver differs')
accepted_tree=ast.parse(re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",accepted_source,re.M|re.S)[0])
validator=next(f for f in accepted_tree.body if isinstance(f,ast.FunctionDef) and f.name=='decoded_wire')
a=next(i for i,n in enumerate(validator.body) if isinstance(n,ast.Assign) and ast.unparse(n.targets[0])=='modes');b=next(i for i,n in enumerate(validator.body) if isinstance(n,ast.For))+1
exec(compile_nodes(validator.body[a:b]),{**ns,'report':report,'rows':rows,'events':events,'route_names':route_names,'project':project})
need(len(events)==4176 and digest(j)==decoded_summary['decoded']['journal_sha256'],'decoded new evidence differs')
reg=load(safe(decoded_root,'route-entry-regressions.json'));need(reg==load(safe(decoded_root,'route-entry-regressions.stdout')) and reg['stats']['tests']==reg['stats']['passes']==250 and reg['stats']['pending']==reg['stats']['failures']==0 and [x['fullTitle'] for x in reg['tests']]==sel['fresh_expected']==[x['fullTitle'] for x in reg['passes']],'decoded regression report differs')
write('accepted-decoded-reuse.json',{'status':'REUSED_HISTORICAL_NOT_EXECUTED','manifest_sha256':DECODED_MAN,'compiled_sha256':DECODED_CAND,'regressions':250,'repeat_controls':690,'decoded_controls':264,'prior_report_sha256':{k:v for k,v in decoded_entries.items() if k.endswith(('-observations.json','-events.jsonl','-regressions.json'))}})
print('Accepted decoded runtime baseline PASS (1204 conditional reuses)',flush=True)
oidc_source=safe(oidc_root,'driver.sh').read_text();need(sha(oidc_source.encode())==OIDC_DRIVER,'OIDC driver differs')
oidc_tree=ast.parse(re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",oidc_source,re.M|re.S)[0])
oidc_receipts=[json.loads(l) for l in safe(oidc_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(oidc_receipts)==len({r['name'] for r in oidc_receipts})==4 and all(r['exit']==0 for r in oidc_receipts),'accepted OIDC receipts differ')
for r in oidc_receipts:
    for stream in ('stdout','stderr'):need(oidc_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'OIDC receipt differs')
    network=load(safe(oidc_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'OIDC namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in oidc_entries:
        a=load(safe(oidc_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'OIDC active namespace differs')
case_node=next(n for n in oidc_tree.body if isinstance(n,ast.Assign) and ast.unparse(n.targets[0])=='OIDC_CASES')
validator=next(n for n in oidc_tree.body if isinstance(n,ast.FunctionDef) and n.name=='oidc_protocol')
def archived_command(label,*args):
    need(label=='oidc-protocol-tests','unexpected archived command');return safe(oidc_root,label+'.stdout').read_bytes()
def archived_write(name,value):need(value==load(safe(oidc_root,name)),'OIDC report projection differs')
validation_ns={**ns,'node':node,'run':oidc_root,'command':archived_command,'write':archived_write,'project':project,'route_names':route_names,'digest':digest}
exec(compile_nodes([case_node,validator]),validation_ns)
accepted_oidc=validation_ns['oidc_protocol']();need(accepted_oidc==load(safe(oidc_root,'oidc-protocol-summary.json')) and accepted_oidc['qualified']==144 and accepted_oidc['events']==3690,'accepted OIDC runtime differs')
write('accepted-oidc-reuse.json',{'status':'REUSED_HISTORICAL_NOT_EXECUTED','manifest_sha256':OIDC_MAN,'compiled_sha256':OIDC_CAND,'report':accepted_oidc,'report_sha256':oidc_entries['oidc-protocol-observations.json']})
print('Accepted OIDC runtime baseline PASS (144 conditional reuses)',flush=True)
# Independently replay the pinned accepted mutation validator, never its top-level controller.
mutation_source=safe(mutation_root,'driver.sh').read_text();need(sha(mutation_source.encode())==MUT_DRIVER,'mutation driver differs')
mutation_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",mutation_source,re.M|re.S);need(len(mutation_blocks)==2,'mutation controller count differs')
mutation_tree=ast.parse(mutation_blocks[0])
mutation_receipts=[json.loads(l) for l in safe(mutation_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(mutation_receipts)==len({r['name'] for r in mutation_receipts})==4 and all(r['exit']==0 for r in mutation_receipts),'accepted mutation receipts differ')
for r in mutation_receipts:
    for stream in ('stdout','stderr'):need(mutation_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'mutation receipt differs')
    network=load(safe(mutation_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'mutation namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in mutation_entries:
        a=load(safe(mutation_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'mutation active namespace differs')
mutation_modes=[n for n in mutation_tree.body if isinstance(n,ast.Assign) and ast.unparse(n.targets[0]) in ('MODES','INVALID')];need(len(mutation_modes)==2,'mutation modes differ')
mutation_validator=next(n for n in mutation_tree.body if isinstance(n,ast.FunctionDef) and n.name=='bounded_mutation')
def archived_mut_command(label,*args):
    need(label=='bounded-mutation-tests','unexpected archived command');return safe(mutation_root,label+'.stdout').read_bytes()
def archived_mut_write(name,value):need(value==load(safe(mutation_root,name)),'mutation report projection differs')
mutation_ns={**ns,'node':node,'run':mutation_root,'command':archived_mut_command,'write':archived_mut_write,'project':project,'route_names':route_names,'digest':digest}
exec(compile_nodes(mutation_modes+[mutation_validator]),mutation_ns)
accepted_mutation=mutation_ns['bounded_mutation']();need(accepted_mutation==load(safe(mutation_root,'bounded-mutation-summary.json')) and accepted_mutation['qualified']==150 and accepted_mutation['events']==1633,'accepted mutation runtime differs')
write('accepted-mutation-reuse.json',{'status':'REUSED_HISTORICAL_NOT_EXECUTED','manifest_sha256':MUT_MAN,'compiled_sha256':MUT_CAND,'report':accepted_mutation,'report_sha256':mutation_entries['bounded-mutation-observations.json']})
print('Accepted mutation runtime baseline PASS (150 conditional reuses)',flush=True)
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
    data=inventory(path,kind);actual=sha(canonical(data));wanted=mutation_entries[baseline.removeprefix('accepted-mutation/')] if baseline.startswith('accepted-mutation/') else oidc_entries[baseline.removeprefix('accepted-oidc/')] if baseline.startswith('accepted-oidc/') else decoded_entries[baseline.removeprefix('accepted-decoded/')] if baseline.startswith('accepted-decoded/') else original[baseline];match=actual==wanted
    record('physical-comparisons.jsonl',{'label':label,'baseline':baseline,'path':str(path),'kind':kind,'expected_sha256':wanted,'observed_sha256':actual,'entries':len(data),'match':match})
    if not match:write('physical-mismatch-'+str(len(list(run.glob('physical-mismatch-*.json'))))+'.json',data)
    need(match,'physical inventory mismatch '+baseline+' at '+str(path));return len(data)
need(len(PLAN)==len({x[0] for x in PLAN})==158 and all(x[0] in original and original[x[0]]==interrupted_entries[x[0]] for x in PLAN),'physical plan identity differs')
PLAN += [['candidate-fixture-before.json','stage_inventory','root',oldname+'/scratch/candidate'],['outbound-post-compiled.json','stage_inventory','root',oldname+'/scratch/outbound-post-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',oldname+'/scratch/tmp'],['outbound-post-compiled.json','stage_inventory','root',FAILED_RECOVERY+'/scratch/provider-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',FAILED_RECOVERY+'/scratch/tmp']]
PLAN += [['accepted-decoded/decoded-compiled.json','stage_inventory','root',DECODED_RUN+'/scratch/decoded-candidate'],['accepted-decoded/decoded-tmp-end.json','temp_inventory','root',DECODED_RUN+'/scratch/tmp']]
PLAN += [['accepted-oidc/oidc-compiled.json','stage_inventory','root',OIDC_RUN+'/scratch/oidc-protocol-candidate'],['accepted-oidc/oidc-tmp-end.json','temp_inventory','root',OIDC_RUN+'/scratch/tmp']]
PLAN += [['accepted-mutation/mutation-compiled.json','stage_inventory','root',MUT_RUN+'/scratch/bounded-mutation-candidate'],['accepted-mutation/mutation-tmp-end.json','temp_inventory','root',MUT_RUN+'/scratch/tmp']]
need(len(PLAN)==169 and len({(x[2],x[3]) for x in PLAN})==169,'physical plan coverage differs')
# First verify R3 compiled candidate and tmp before using it. One disposable isolated copy only.
prior_work=checked(mutation_root,'scratch/bounded-mutation-candidate');prior_tmp=checked(mutation_root,'scratch/tmp')
need(original['outbound-post-compiled.json']==original['outbound-post-end.json']==CAND,'R3 compiled/end identity differs')
need(physical(prior_work,'stage_inventory','accepted-mutation/mutation-compiled.json','accepted-source-before')==21960,'decoded candidate entry count differs')
need(physical(prior_tmp,'temp_inventory','accepted-mutation/mutation-tmp-end.json','accepted-source-tmp-before')==0,'decoded tmp nonempty')
def memory(label):
    info={k:int(v.split()[0]) for k,v in (l.split(':',1) for l in Path('/proc/meminfo').read_text().splitlines()) if k in ('MemTotal','MemAvailable','SwapTotal','SwapFree')}
    vm={k:int(v) for k,v in (l.split() for l in Path('/proc/vmstat').read_text().splitlines()) if k=='oom_kill'}
    need(set(vm)=={'oom_kill'},'kernel OOM counter unavailable')
    row={'meminfo_kib':info,'vmstat':vm};write('memory-'+label+'.json',row);return row
mem=memory('before');need(mem['meminfo_kib']['MemAvailable']>=2*1024*1024 and mem['meminfo_kib']['SwapFree']>=1024*1024,'insufficient available RAM/swap; close other WSL workloads')
scratch=run/'scratch';scratch.mkdir();work=scratch/'oidc-identity-candidate';home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
shutil.copytree(prior_work,work,symlinks=True,copy_function=shutil.copy2)
need(physical(work,'stage_inventory','accepted-mutation/mutation-compiled.json','candidate-copy-before')==21960,'OIDC copy differs')
# All candidate symlinks must stay within the isolated copy.
for parent,dirs,files in os.walk(work,followlinks=False,onerror=failwalk):
    for n in dirs+files:
        p=Path(parent)/n
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'provider copy symlink escapes '+str(p))
env=load(safe(mutation_root,'candidate-environment.json'));env={k:v.replace(str(mutation_root),str(run)) for k,v in env.items()};need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','isolated env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('candidate-environment.json',env)
namespace=safe(mutation_root,'namespace-controller.py').read_text()
needle="'bounded-mutation-tests-namespace.json')";need(namespace.count(needle)==1,'namespace controller scope differs')
namespace=namespace.replace(needle,"'bounded-mutation-tests-namespace.json','oidc-identity-tests-namespace.json')")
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
PAYLOADS={'common/httpOidcIdentityCandidate.ts': ['edd4c88bf687ae86d3a6db6339e2cb9e54a1aacf76661762b143e35601d72ea1', '// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { Buffer } from \'node:buffer\';\nimport { KeyObject, verify } from \'node:crypto\';\nimport { TextDecoder } from \'node:util\';\nimport { bearerAuthorizationHeaders } from \'./httpBearerAuthorization\';\nimport { HttpBudgetError, HttpOperationBudget } from \'./httpOperationBudget\';\nimport { OidcRefreshInput, OidcRefreshResult, prepareOidcRefreshForm } from \'./httpOidcRefreshCandidate\';\n\nexport interface OidcIdentityPolicy {\n    readonly issuer: string;\n    readonly subject: string;\n    readonly clientId: string;\n    readonly keyId: string;\n    readonly publicKey: KeyObject;\n}\n\nfunction invalid(): never {\n    throw new HttpBudgetError(\'invalid\');\n}\n\nfunction segment(value: string): Buffer {\n    if (!/^[A-Za-z0-9_-]+$/.test(value)) { return invalid(); }\n    const bytes = Buffer.from(value, \'base64url\');\n    if (bytes.toString(\'base64url\') !== value) { return invalid(); }\n    return bytes;\n}\n\nfunction object(bytes: Buffer): Record<string, unknown> {\n    try {\n        const text = new TextDecoder(\'utf-8\', { fatal: true }).decode(bytes);\n        const parsed: unknown = JSON.parse(text);\n        if (parsed === null || typeof parsed !== \'object\' || Array.isArray(parsed)) { return invalid(); }\n        // JSON.parse alone accepts duplicate members. Reject them, including escaped aliases.\n        const stack: (Set<string> | null)[] = [];\n        const tokens = /"(?:[^"\\\\]|\\\\.)*"|[{}[\\]:,]/gs;\n        let match: RegExpExecArray | null;\n        while ((match = tokens.exec(text)) !== null) {\n            const token = match[0];\n            if (token === \'{\') { stack.push(new Set()); }\n            else if (token === \'[\') { stack.push(null); }\n            else if (token === \'}\' || token === \']\') { stack.pop(); }\n            else if (token.startsWith(\'"\') && /^\\s*:/.test(text.slice(tokens.lastIndex))) {\n                const keys = stack[stack.length - 1];\n                const key: string = JSON.parse(token);\n                if (!keys || keys.has(key)) { return invalid(); }\n                keys.add(key);\n            }\n        }\n        return parsed as Record<string, unknown>;\n    } catch { return invalid(); }\n}\n\n/** Deliberately narrow candidate: trusted issuer/subject/client and pinned RSA key.\n * No discovery, remote key selection, clock skew, nonce or general JOSE support. */\nexport function verifyRefreshedOidcIdentity(token: string, policy: OidcIdentityPolicy, nowSeconds: number): void {\n    if (typeof token !== \'string\' || token.length > 8192 || !Number.isSafeInteger(nowSeconds) || nowSeconds < 0 ||\n        !policy.issuer || !policy.subject || !policy.clientId || !policy.keyId || policy.publicKey.type !== \'public\' ||\n        policy.publicKey.asymmetricKeyType !== \'rsa\' || (policy.publicKey.asymmetricKeyDetails?.modulusLength ?? 0) < 2048) {\n        return invalid();\n    }\n    bearerAuthorizationHeaders(token);\n    const parts = token.split(\'.\');\n    if (parts.length !== 3) { return invalid(); }\n    const header = object(segment(parts[0]));\n    if (header[\'alg\'] !== \'RS256\' || header[\'kid\'] !== policy.keyId ||\n        Object.keys(header).some(k => ![\'alg\', \'kid\', \'typ\'].includes(k)) ||\n        (header[\'typ\'] !== undefined && header[\'typ\'] !== \'JWT\')) { return invalid(); }\n    if (!verify(\'RSA-SHA256\', Buffer.from(parts[0] + \'.\' + parts[1], \'ascii\'), policy.publicKey, segment(parts[2]))) {\n        return invalid();\n    }\n    const claims = object(segment(parts[1]));\n    const aud = typeof claims[\'aud\'] === \'string\' ? [claims[\'aud\']] : claims[\'aud\'];\n    if (claims[\'iss\'] !== policy.issuer || claims[\'sub\'] !== policy.subject || !Array.isArray(aud) ||\n        aud.length !== 1 || aud[0] !== policy.clientId ||\n        (claims[\'azp\'] !== undefined && claims[\'azp\'] !== policy.clientId)) { return invalid(); }\n    const exp = claims[\'exp\'], iat = claims[\'iat\'], nbf = claims[\'nbf\'];\n    if (typeof exp !== \'number\' || typeof iat !== \'number\' || !Number.isSafeInteger(exp) || !Number.isSafeInteger(iat) ||\n        exp <= nowSeconds || iat < 0 || iat > nowSeconds || exp <= iat ||\n        (nbf !== undefined && (typeof nbf !== \'number\' || !Number.isSafeInteger(nbf) || nbf < 0 || nbf > nowSeconds))) { return invalid(); }\n}\n\n/** In-memory owner. A concurrent caller cannot send a second refresh. Once an\n * attempt begins, an uncertain/invalid response poisons this owner rather than\n * reusing a potentially rotated token. Persistence is a separate obligation. */\nexport class OidcRotationOwner {\n    private state: \'ready\' | \'refreshing\' | \'unusable\' = \'ready\';\n    private generation = 0;\n    private input: OidcRefreshInput;\n    private readonly policy: OidcIdentityPolicy;\n\n    public constructor(input: OidcRefreshInput, policy: OidcIdentityPolicy) {\n        if (input.clientId !== policy.clientId) { invalid(); }\n        prepareOidcRefreshForm(input);\n        this.input = Object.freeze({ ...input });\n        this.policy = Object.freeze({ ...policy });\n    }\n\n    public snapshot(): { state: string; generation: number } {\n        return { state: this.state, generation: this.generation };\n    }\n\n    public async refresh(budget: HttpOperationBudget,\n        send: (input: OidcRefreshInput) => Promise<OidcRefreshResult>, now: () => number): Promise<string> {\n        budget.remainingMs();\n        if (this.state !== \'ready\') { return invalid(); }\n        this.state = \'refreshing\';\n        let result: OidcRefreshResult;\n        try {\n            result = await send(this.input);\n            verifyRefreshedOidcIdentity(result.idToken, this.policy, now());\n            // Commit a valid rotation before checking cancellation, so it is never lost.\n            const next = Object.freeze({ ...this.input, refreshToken: result.refreshToken ?? this.input.refreshToken });\n            prepareOidcRefreshForm(next);\n            this.input = next;\n            this.generation++;\n            this.state = \'ready\';\n        } catch (error) {\n            this.state = \'unusable\';\n            throw error;\n        }\n        budget.remainingMs();\n        return result.idToken;\n    }\n}\n'], 'oidc-identity-probe.cjs': ['161f3be70338180a04aebd53abb525cc91c3246801fe658d911d031282487308', '\'use strict\';\nconst assert = require(\'node:assert/strict\');\nconst fs = require(\'node:fs\');\nconst path = require(\'node:path\');\nconst os = require(\'node:os\');\nconst net = require(\'node:net\');\nconst https = require(\'node:https\');\nconst http = require(\'node:http\');\nconst {execFileSync} = require(\'node:child_process\');\nconst {setTimeout: delay} = require(\'node:timers/promises\');\nconst {isDeepStrictEqual} = require(\'node:util\');\nconst load = name => require(path.join(process.cwd(), \'emitted/common\', name + \'.js\'));\nconst {HttpOperationBudget, AdditionalDispatchBudget} = load(\'httpOperationBudget\');\nconst {TransportResourceGate} = load(\'httpResourceGate\');\nconst {ownedAuthorizedReadOnlyJsonGetWithRetry, ownedPhasedDirectJsonGet, ownedPhasedProxyJsonGet, ownedPhasedDirectJsonPost} = load(\'httpOwnedJsonGet\');\nconst {createProxyHttpsExchange, proxyHttpsSocketSnapshot} = load(\'httpProxyHttps\');\nconst journal = process.argv[2], group = process.argv[3];\nconst {ownedOidcRefresh}=load(\'httpOidcRefreshCandidate\');\nconst {OidcRotationOwner,verifyRefreshedOidcIdentity}=load(\'httpOidcIdentityCandidate\');\nconst {createPublicKey,sign}=require(\'node:crypto\');\nconst fixedNow=1700000000;\nfunction makeToken(key,mode,clientId){\n  const h={alg:\'RS256\',kid:\'fixture-key\',typ:\'JWT\'},c={iss:\'https://fixture.invalid\',sub:\'fixture-subject\',aud:clientId,iat:fixedNow-1,exp:fixedNow+60};\n  if(mode===\'wrong-issuer\')c.iss=\'https://other.invalid\';\n  if(mode===\'wrong-subject\')c.sub=\'other-subject\';\n  if(mode===\'wrong-audience\')c.aud=\'other-client\';\n  if(mode===\'multi-audience\'){c.aud=[clientId,\'other-client\'];c.azp=clientId;}\n  if(mode===\'wrong-azp\')c.azp=\'other-client\';\n  if(mode===\'expired\'){c.exp=fixedNow;c.iat=fixedNow-60;}\n  if(mode===\'future-iat\')c.iat=fixedNow+1;\n  if(mode===\'future-nbf\')c.nbf=fixedNow+1;\n  if(mode===\'wrong-alg\')h.alg=\'HS256\';\n  if(mode===\'wrong-kid\')h.kid=\'other-key\';\n  const enc=x=>Buffer.from(x).toString(\'base64url\');\n  const raw=JSON.stringify(c);\n  const body=mode===\'duplicate-claim\'?raw.slice(0,-1)+\',\\"sub\\":\\"fixture-subject\\"}\':raw;\n  const first=enc(JSON.stringify(h))+\'.\'+enc(body);\n  const input=first;\n  const signature=sign(\'RSA-SHA256\',Buffer.from(input,\'ascii\'),key).toString(\'base64url\');\n  return input+\'.\'+(mode===\'bad-signature\'?(signature[0]===\'A\'?\'B\':\'A\')+signature.slice(1):signature)+(mode===\'bad-base64\'?\'=\':\'\');\n}\nconst {gzipSync}=require(\'node:zlib\');\nassert.ok(journal && !fs.existsSync(journal) && [\'status\',\'auth\'].includes(group));\nconst dir = fs.mkdtempSync(path.join(os.tmpdir(), \'nni-native-replay-\'));\nconst emit = row => fs.appendFileSync(journal, JSON.stringify(row) + \'\\n\', {mode:0o600});\nfunction cert(name) {\n  const key = path.join(dir,name+\'.key\'), crt = path.join(dir,name+\'.crt\');\n  execFileSync(\'/usr/bin/openssl\',[\'req\',\'-x509\',\'-newkey\',\'rsa:2048\',\'-nodes\',\'-days\',\'2\',\'-subj\',\'/CN=\'+name,\'-addext\',\'subjectAltName=IP:127.0.0.1\',\'-keyout\',key,\'-out\',crt],{timeout:10000,stdio:\'pipe\'});\n  return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,\'utf8\')};\n}\nfunction listen(server) { return new Promise((resolve,reject)=>{server.once(\'error\',reject);server.listen(0,\'127.0.0.1\',()=>resolve(server.address().port));}); }\nconst {ownedPhasedKubernetesApiJsonGet,ownedPhasedKubernetesApiProxyJsonGet}=load(\'httpOwnedJsonGet\');\nconst {createKubernetesApiHttpsFactory,pendingDirectHttpsSockets}=load(\'httpDirectHttps\');\nconst {createKubernetesApiProxyHttpsFactory}=load(\'httpProxyHttps\');\nconst cases={"success":{"allow":[503],"codes":[401,200],"group":"auth","plans":1,"refresh":"success","refreshAt":1},"rotated":{"allow":[503],"codes":[401,200],"group":"auth","plans":1,"refresh":"rotated","refreshAt":1},"concurrent":{"allow":[503],"codes":[401,200],"group":"auth","plans":1,"refresh":"concurrent","refreshAt":1},"bad-signature":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"bad-signature","refreshAt":1,"error":"invalid"},"wrong-issuer":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-issuer","refreshAt":1,"error":"invalid"},"wrong-subject":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-subject","refreshAt":1,"error":"invalid"},"wrong-audience":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-audience","refreshAt":1,"error":"invalid"},"multi-audience":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"multi-audience","refreshAt":1,"error":"invalid"},"wrong-azp":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-azp","refreshAt":1,"error":"invalid"},"expired":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"expired","refreshAt":1,"error":"invalid"},"future-iat":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"future-iat","refreshAt":1,"error":"invalid"},"future-nbf":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"future-nbf","refreshAt":1,"error":"invalid"},"wrong-alg":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-alg","refreshAt":1,"error":"invalid"},"wrong-kid":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"wrong-kid","refreshAt":1,"error":"invalid"},"duplicate-claim":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"duplicate-claim","refreshAt":1,"error":"invalid"},"bad-base64":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"bad-base64","refreshAt":1,"error":"invalid"},"failure":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"failure","refreshAt":1,"error":"invalid"},"cancel":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"cancel","refreshAt":1,"error":"cancelled"},"compete":{"allow":[503],"codes":[401],"group":"auth","plans":1,"refresh":"compete","refreshAt":1,"budget":1,"competing":1},"repeat-401":{"allow":[503],"codes":[401,401],"group":"auth","plans":1,"refresh":"repeat-401","refreshAt":1}};\nasync function proof(route, mode, targetPair, proxyPair) {\n  const scoped=route.startsWith(\'scoped-\'), transport=route.replace(/^scoped-/,\'\'), label=route+\'/\'+mode, start=performance.now();\n  const event=(type,fields={})=>emit({label,type,ms:performance.now()-start,...fields});\n  const peers=new Set(), snapshots=[]; let peerSeq=0, origin, proxy, issuer, budget, holder, work;\n  let requests=0, connects=0, targets=0, proxies=0, claims=0, competing=0, warnings=0, refreshes=0, issuerRequests=0, issuerConnections=0;\n  const scenario=cases[mode];assert.ok(scenario);\n  const kind=scenario.refresh;\n  const input={clientId:\'fixture client\',refreshToken:\'synthetic+fixture\',authentication:\'client_secret_post\',clientSecret:\'fixture secret&=+\'};\n  let formBody=\'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=fixture+client&client_secret=fixture+secret%26%3D%2B\';\n  if(kind===\'public\'){input.authentication=\'none\';delete input.clientSecret;formBody=\'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=fixture+client\';}\n  if(kind===\'encoded\'){input.clientId=\'client+&=/\';input.clientSecret=\'secret%+ &=\';formBody=\'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=client%2B%26%3D%2F&client_secret=secret%25%2B+%26%3D\';}\n  if(kind===\'bad-config\')input.authentication=\'none\';\n  if(kind===\'oversize-config\')input.refreshToken=\'x\'.repeat(8193);\n  if(kind===\'form-over\'){input.clientId=\'&\'.repeat(8192);input.refreshToken=\'&\'.repeat(8192);}\n  const expectedIssuer=Number(![\'bad-config\',\'oversize-config\',\'form-over\',\'invalid-limit\'].includes(kind));\n  const responseLimit=kind===\'invalid-limit\'?1048577:1024;\n  const originalToken="fixture-original-token", refreshedToken=makeToken(targetPair.key,kind,input.clientId);\n  const policyIdentity={issuer:\'https://fixture.invalid\',subject:\'fixture-subject\',clientId:input.clientId,keyId:\'fixture-key\',publicKey:createPublicKey(targetPair.key)};\n  const rotation=new OidcRotationOwner(input,policyIdentity);\n  const caller=new AbortController(), allowance=new AdditionalDispatchBudget(scenario.budget??2);\n  const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:256,kubeResponseBytes:1024});\n  const auth=\'Basic \'+Buffer.from(\'fixture:synthetic-secret\').toString(\'base64\');\n  const track=(s,role)=>{if(peers.has(s))return;const peer=++peerSeq;peers.add(s);event(\'peer-open\',{peer,role});s.on(\'error\',()=>{});s.once(\'close\',()=>{peers.delete(s);event(\'peer-close\',{peer,role});});};\n  const state=()=>({requests,connects,targets,proxies,claims,competing,warnings,refreshes,issuerRequests,issuerConnections,allowance:allowance.remaining(),gate:gate.snapshot(),peers:peers.size,owners:snapshots.map(f=>f())});\n  const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(x=>x===0);\n  const capture=async p=>{try{return {ok:true,value:await p};}catch(e){return {ok:false,error:{name:e?.name,primary:e?.primary??null,code:e?.code??null,failedOwners:e?.failedOwners??null}};}};\n  const expected=scenario.codes.length, terminal=scenario.codes.at(-1), expectedRefresh=Number(scenario.refreshAt!==undefined);\n  const expectedCompeting=scenario.competing??0;\n  event(\'start\');\n  try {\n    origin=https.createServer(targetPair,(req,res)=>{\n      requests++;\n      const token=scenario.anonymous?undefined:((scenario.refreshAt!==undefined&&requests>scenario.refreshAt)?refreshedToken:originalToken);\n      const valid=req.method===\'GET\'&&req.url===\'/resource\'&&req.headers.range===undefined&&req.headers[\'proxy-authorization\']===undefined&&\n        req.headers.authorization===(token===undefined?undefined:\'Bearer \'+token);\n      const status=scenario.codes[requests-1];assert.ok(valid&&status!==undefined);\n      event(\'origin\',{count:requests,status,valid,credential:token===undefined?\'absent\':token===originalToken?\'original\':\'refreshed\'});\n      const headers={\'Content-Type\':\'application/json\'};\n      if(requests===1&&scenario.hint!==undefined)headers[\'Retry-After\']=scenario.hint;\n      if(status===307)headers.Location=\'/unexpected-redirect\';\n      res.writeHead(status,headers);res.end(\'{"ok":true}\');\n    });\n    origin.on(\'connection\',s=>{targets++;event(\'target-connection\',{count:targets});track(s,\'target\');});\n    const port=await listen(origin), url=\'https://127.0.0.1:\'+port;let proxyUrl, issuerUrl;\n    if(scenario.refresh!==undefined){\n      issuer=https.createServer(targetPair,(req,res)=>{\n        issuerRequests++;\n        const validHeaders=req.method===\'POST\'&&req.url===\'/refresh\'&&req.headers.authorization===undefined&&req.headers[\'proxy-authorization\']===undefined&&req.headers.range===undefined&&req.headers[\'content-type\']===\'application/x-www-form-urlencoded\'&&req.headers[\'content-length\']===String(Buffer.byteLength(formBody));\n        let received=\'\';req.setEncoding(\'utf8\');req.on(\'data\',chunk=>{received+=chunk;});req.once(\'end\',()=>{\n          const valid=validHeaders&&received===formBody;\n          const status=kind===\'failure\'?500:kind===\'redirect\'?307:200;\n          event(\'issuer\',{count:issuerRequests,status,valid,bodyBytes:Buffer.byteLength(received),state:state()});\n          if(!valid){req.socket.destroy();return;}\n          const data={id_token:kind===\'invalid\'?\'invalid\\nfixture\':refreshedToken,access_token:\'fixture-access-token\',token_type:\'Bearer\'};\n          if(kind===\'missing-id\')delete data.id_token;\n          if(kind===\'missing-access\')delete data.access_token;\n          if(kind===\'wrong-type\')data.token_type=\'MAC\';\n          if(kind===\'missing-type\')delete data.token_type;\n          if(kind===\'rotated\')data.refresh_token=\'rotated+fixture\';\n          if(kind===\'invalid-rotated\')data.refresh_token=\'invalid\\nfixture\';\n          if(kind===\'oversize\')data.padding=\'x\'.repeat(1024);\n          const headers={\'Content-Type\':\'application/json\'};\n          if(kind===\'redirect\')headers.Location=\'/unexpected-redirect\';\n          let body=Buffer.from(kind===\'malformed\'?\'{\':JSON.stringify(data));\n          if(kind===\'compressed\'){headers[\'Content-Encoding\']=\'gzip\';body=gzipSync(body);}\n          res.writeHead(status,headers);res.end(body);\n        });\n      });\n      issuer.on(\'connection\',s=>{issuerConnections++;event(\'issuer-connection\',{count:issuerConnections});track(s,\'issuer\');});\n      issuerUrl=\'https://127.0.0.1:\'+await listen(issuer);\n    }\n    if(transport!==\'direct\'){\n      proxy=transport===\'https-connect\'?https.createServer(proxyPair):http.createServer();\n      proxy.on(\'connection\',s=>{proxies++;event(\'proxy-connection\',{count:proxies});track(s,\'proxy\');});\n      proxy.on(\'request\',(req,res)=>{event(\'unexpected-proxy-http\');res.writeHead(400);res.end();});\n      proxy.on(\'connect\',(req,down,head)=>{\n        connects++;track(down,\'tunnel-down\');const valid=req.url===\'127.0.0.1:\'+port&&req.headers[\'proxy-authorization\']===auth&&req.headers.authorization===undefined;\n        event(\'connect\',{count:connects,valid});if(!valid){down.destroy();return;}\n        const up=net.connect(port,\'127.0.0.1\');track(up,\'tunnel-up\');\n        up.once(\'connect\',()=>{if(down.destroyed){up.destroy();return;}down.write(\'HTTP/1.1 200 Connection Established\\r\\n\\r\\n\');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});\n        down.once(\'close\',()=>up.destroy());up.once(\'close\',()=>down.destroy());\n      });\n      proxyUrl=(transport===\'https-connect\'?\'https\':\'http\')+\'://fixture:synthetic-secret@127.0.0.1:\'+await listen(proxy);\n    }\n    budget=new HttpOperationBudget(7000,allowance,caller.signal);\n    const realClaim=budget.claimAdditionalDispatch.bind(budget);\n    budget.claimAdditionalDispatch=()=>{realClaim();claims++;event(\'claim\',{state:state()});};\n    const warn=message=>{assert.equal(message,\'Kubernetes API TLS certificate verification explicitly disabled\');warnings++;event(\'warning\');};\n    const trust={targetCa:scoped?undefined:targetPair.cert,proxyCa:transport===\'https-connect\'?proxyPair.cert:undefined};\n    let scopedDirect, proxyFactory;\n    if(scoped&&transport===\'direct\'){\n      const f=createKubernetesApiHttpsFactory(url,{},true,warn);\n      scopedDirect=(parent,phase)=>{const client=f(parent,phase);snapshots.push(()=>({pending:pendingDirectHttpsSockets(client)}));return client;};\n    }else if(transport!==\'direct\'){\n      const f=scoped?createKubernetesApiProxyHttpsFactory(url,proxyUrl,trust,true,warn):(parent,phase)=>createProxyHttpsExchange(url,proxyUrl,trust,parent,phase);\n      proxyFactory=(parent,phase)=>{const exchange=f(parent,phase);snapshots.push(()=>proxyHttpsSocketSnapshot(exchange));return exchange;};\n    }\n    const attempt=(additional,token)=>{\n      event(\'attempt\',{additional,state:state(),wall:Date.now(),credential:token===undefined?\'absent\':token===originalToken?\'original\':token===refreshedToken?\'refreshed\':\'invalid\'});\n      // Omit the flag for the initial exchange to verify backward compatibility.\n      const args=[\'/resource\',32,1500,undefined,additional,token];\n      if(transport===\'direct\')return scoped?ownedPhasedKubernetesApiJsonGet(gate,budget,scopedDirect,...args):ownedPhasedDirectJsonGet(gate,budget,url,{ca:targetPair.cert},...args);\n      return scoped?ownedPhasedKubernetesApiProxyJsonGet(gate,budget,proxyFactory,...args):ownedPhasedProxyJsonGet(gate,budget,proxyFactory,...args);\n    };\n    const policy={baseMs:200,capMs:1500};let plans=0;\n    const authorization={transientStatuses:scenario.allow};\n    if(scenario.refresh!==undefined)authorization.refreshBearer=async parent=>{\n      assert.equal(parent,budget);assert.ok(empty());refreshes++;event(\'refresh-start\',{state:state()});\n      let token;\n      const send=actual=>ownedOidcRefresh(gate,parent,issuerUrl,{ca:targetPair.cert},\'/refresh\',actual,responseLimit,1500);\n      try {\n        const pending=rotation.refresh(parent,send,()=>fixedNow);\n        if(kind===\'concurrent\') {\n          let invoked=false;\n          await assert.rejects(rotation.refresh(parent,async()=>{invoked=true;throw Error(\'unexpected send\');},()=>fixedNow),e=>e.code===\'invalid\');\n          assert.equal(invoked,false);event(\'overlap-rejected\',{owner:rotation.snapshot()});\n        }\n        token=await pending;\n      } catch(error) {\n        assert.ok(empty());assert.deepEqual(rotation.snapshot(),{state:\'unusable\',generation:0});\n        let invoked=false;\n        await assert.rejects(rotation.refresh(parent,async()=>{invoked=true;throw Error(\'unexpected send\');},()=>fixedNow),e=>e.code===\'invalid\');\n        assert.equal(invoked,false);event(\'refresh-rejected\',{state:state(),owner:rotation.snapshot(),secondSend:invoked});throw error;\n      }\n      assert.ok(empty());assert.deepEqual(rotation.snapshot(),{state:\'ready\',generation:1});\n      event(\'refresh-owned-complete\',{status:200,rotation:kind===\'rotated\',state:state(),owner:rotation.snapshot()});\n      if(scenario.refresh===\'cancel\')caller.abort();\n      if(scenario.refresh===\'compete\'){\n        const child=new HttpOperationBudget(1000,undefined,parent);\n        try{child.claimAdditionalDispatch();competing++;event(\'competing-claim\',{state:state()});}finally{child.close();}\n      }\n      return token;\n    };\n    const initial=scenario.anonymous?undefined:scenario.invalidToken?\'bad\\r\\nfixture\':originalToken;\n    work=capture(ownedAuthorizedReadOnlyJsonGetWithRetry(budget,attempt,policy,authorization,initial,()=>{\n      plans++;event(\'plan\',{state:state()});assert.ok(empty());return 0;\n    }));\n    const final=await work;event(\'final-settled\',{result:final,state:state()});\n    await delay(350);const after=state();event(\'before-cleanup\',{state:after});\n    const ok=scenario.error?(!final.ok&&final.error.name===\'HttpBudgetError\'&&final.error.code===scenario.error):\n      final.ok&&isDeepStrictEqual(final.value,{statusCode:terminal,value:{ok:true}});\n    const expectedClaims=Math.max(0,expected-1);\n    const qualified=ok&&requests===expected&&targets===expected&&connects===(transport===\'direct\'?0:expected)&&proxies===connects&&\n      refreshes===expectedRefresh&&issuerRequests===expectedIssuer&&issuerConnections===expectedIssuer&&\n      claims===expectedClaims&&plans===scenario.plans&&competing===expectedCompeting&&warnings===Number(scoped)&&\n      allowance.remaining()===(scenario.budget??2)-expectedClaims-expectedCompeting&&empty()&&peers.size===0&&\n      after.owners.every(o=>o.pending===0&&(transport===\'direct\'||o.allClosed===true));\n    return {label,route,mode,final,plans,after,expectedIssuer,owner:rotation.snapshot(),qualified};\n  }finally{\n    holder?.release();budget?.close();for(const s of peers)s.destroy();if(work)await work;\n    await Promise.all([origin,proxy,issuer].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));\n    const until=performance.now()+1000;while(peers.size&&performance.now()<until)await delay(10);\n    event(\'cleanup-end\',{peers:peers.size});\n  }\n}\nasync function ownerControls(key) {\n  const clientId=\'fixture-client\',input={clientId,refreshToken:\'old-token\',authentication:\'none\'},policy={issuer:\'https://fixture.invalid\',subject:\'fixture-subject\',clientId,keyId:\'fixture-key\',publicKey:createPublicKey(key)};\n  const token=makeToken(key,\'success\',clientId),rows=[];\n  const makeBudget=signal=>new HttpOperationBudget(7000,new AdditionalDispatchBudget(2),signal);\n  const verifyCase=async(name,fn)=>{await fn();rows.push({name,qualified:true});};\n  await verifyCase(\'rotation-used-on-next-operation\',async()=>{\n    const o=new OidcRotationOwner(input,policy),a=makeBudget(),b=makeBudget();\n    try {assert.equal(await o.refresh(a,async x=>{assert.equal(x.refreshToken,\'old-token\');return {idToken:token,refreshToken:\'new-token\'};},()=>fixedNow),token);\n      assert.equal(await o.refresh(b,async x=>{assert.equal(x.refreshToken,\'new-token\');return {idToken:token};},()=>fixedNow),token);\n      assert.deepEqual(o.snapshot(),{state:\'ready\',generation:2});}finally{a.close();b.close();}\n  });\n  await verifyCase(\'missing-rotation-retains-token\',async()=>{\n    const o=new OidcRotationOwner(input,policy),a=makeBudget(),b=makeBudget();\n    try {await o.refresh(a,async()=>({idToken:token}),()=>fixedNow);await o.refresh(b,async x=>{assert.equal(x.refreshToken,\'old-token\');return {idToken:token};},()=>fixedNow);assert.deepEqual(o.snapshot(),{state:\'ready\',generation:2});}finally{a.close();b.close();}\n  });\n  await verifyCase(\'cancelled-before-send-preserves-owner\',async()=>{\n    const o=new OidcRotationOwner(input,policy),c=new AbortController(),a=makeBudget(c.signal);c.abort();let called=false;\n    try{await assert.rejects(o.refresh(a,async()=>{called=true;return {idToken:token};},()=>fixedNow),e=>e.code===\'cancelled\');assert.equal(called,false);assert.deepEqual(o.snapshot(),{state:\'ready\',generation:0});}finally{a.close();}\n  });\n  await verifyCase(\'cancel-after-valid-result-retains-rotation\',async()=>{\n    const o=new OidcRotationOwner(input,policy),c=new AbortController(),a=makeBudget(c.signal),b=makeBudget();\n    try{await assert.rejects(o.refresh(a,async()=>{c.abort();return {idToken:token,refreshToken:\'new-token\'};},()=>fixedNow),e=>e.code===\'cancelled\');assert.deepEqual(o.snapshot(),{state:\'ready\',generation:1});await o.refresh(b,async x=>{assert.equal(x.refreshToken,\'new-token\');return {idToken:token};},()=>fixedNow);assert.deepEqual(o.snapshot(),{state:\'ready\',generation:2});}finally{a.close();b.close();}\n  });\n  await verifyCase(\'uncertain-send-poisons-across-operations\',async()=>{\n    const o=new OidcRotationOwner(input,policy),a=makeBudget(),b=makeBudget();let called=false;\n    try{await assert.rejects(o.refresh(a,async()=>{throw Error(\'fixture uncertainty\');},()=>fixedNow),/fixture uncertainty/);assert.deepEqual(o.snapshot(),{state:\'unusable\',generation:0});await assert.rejects(o.refresh(b,async()=>{called=true;return {idToken:token};},()=>fixedNow),e=>e.code===\'invalid\');assert.equal(called,false);}finally{a.close();b.close();}\n  });\n  await verifyCase(\'invalid-rotation-poisons-owner\',async()=>{\n    const o=new OidcRotationOwner(input,policy),a=makeBudget();try{await assert.rejects(o.refresh(a,async()=>({idToken:token,refreshToken:\'bad\\n\'}),()=>fixedNow),e=>e.code===\'invalid\');assert.deepEqual(o.snapshot(),{state:\'unusable\',generation:0});}finally{a.close();}\n  });\n  await verifyCase(\'trusted-client-config-required\',async()=>assert.throws(()=>new OidcRotationOwner({...input,clientId:\'other\'},policy),e=>e.code===\'invalid\'));\n  await verifyCase(\'valid-signature-single-audience-array\',async()=>{const h=Buffer.from(JSON.stringify({alg:\'RS256\',kid:\'fixture-key\'})).toString(\'base64url\'),p=Buffer.from(JSON.stringify({iss:policy.issuer,sub:policy.subject,aud:[clientId],azp:clientId,iat:fixedNow-1,exp:fixedNow+1})).toString(\'base64url\');const first=h+\'.\'+p;verifyRefreshedOidcIdentity(first+\'.\'+sign(\'RSA-SHA256\',Buffer.from(first),key).toString(\'base64url\'),policy,fixedNow);});\n  return rows;\n}\n(async()=>{try{\n  const target=cert(\'target\'),proxy=cert(\'proxy\'),rows=[];\n  for(const route of [\'direct\',\'http-connect\',\'https-connect\',\'scoped-direct\',\'scoped-http-connect\',\'scoped-https-connect\'])for(const mode of Object.keys(cases).filter(m=>cases[m].group===group&&cases[m].refreshAt!==undefined)){\n    const row=await proof(route,mode,target,proxy);rows.push(row);emit({label:row.label,type:\'result\',row});\n  }\n  const local=await ownerControls(target.key);\n  console.log(JSON.stringify({status:\'COLLECTED_NOT_ACCEPTED\',rows,qualified:rows.filter(r=>r.qualified).length,local},null,2));\n}finally{fs.rmSync(dir,{recursive:true,force:true});}})().catch(e=>{console.error(e);process.exitCode=1;});\n']}
IDENTITY_CASES={'success': {'allow': [503], 'codes': [401, 200], 'group': 'auth', 'plans': 1, 'refresh': 'success', 'refreshAt': 1}, 'rotated': {'allow': [503], 'codes': [401, 200], 'group': 'auth', 'plans': 1, 'refresh': 'rotated', 'refreshAt': 1}, 'concurrent': {'allow': [503], 'codes': [401, 200], 'group': 'auth', 'plans': 1, 'refresh': 'concurrent', 'refreshAt': 1}, 'bad-signature': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'bad-signature', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-issuer': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-issuer', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-subject': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-subject', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-audience': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-audience', 'refreshAt': 1, 'error': 'invalid'}, 'multi-audience': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'multi-audience', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-azp': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-azp', 'refreshAt': 1, 'error': 'invalid'}, 'expired': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'expired', 'refreshAt': 1, 'error': 'invalid'}, 'future-iat': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'future-iat', 'refreshAt': 1, 'error': 'invalid'}, 'future-nbf': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'future-nbf', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-alg': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-alg', 'refreshAt': 1, 'error': 'invalid'}, 'wrong-kid': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'wrong-kid', 'refreshAt': 1, 'error': 'invalid'}, 'duplicate-claim': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'duplicate-claim', 'refreshAt': 1, 'error': 'invalid'}, 'bad-base64': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'bad-base64', 'refreshAt': 1, 'error': 'invalid'}, 'failure': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'failure', 'refreshAt': 1, 'error': 'invalid'}, 'cancel': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'cancel', 'refreshAt': 1, 'error': 'cancelled'}, 'compete': {'allow': [503], 'codes': [401], 'group': 'auth', 'plans': 1, 'refresh': 'compete', 'refreshAt': 1, 'budget': 1, 'competing': 1}, 'repeat-401': {'allow': [503], 'codes': [401, 401], 'group': 'auth', 'plans': 1, 'refresh': 'repeat-401', 'refreshAt': 1}}
baseline=load(safe(mutation_root,'mutation-compiled.json'))
need(absent(work/'common/httpOidcIdentityCandidate.ts'),'unexpected identity helper exists')
identities=[]
for rel,(expected,text) in PAYLOADS.items():
    raw=text.encode();need(sha(raw)==expected,'payload digest differs '+rel)
    if rel.startswith('common/'):
        (work/rel).write_bytes(raw);archive='identity-'+Path(rel).name;(run/archive).write_bytes(raw)
        identities.append({'path':'ts/nni_manager/'+rel,'archive':archive,'sha256':expected,'bytes':len(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
    else:(run/rel).write_bytes(raw)
write('identity-candidate-identities.json',identities)
args={x['name']:x['argv'][15:] for x in mutation_receipts}
def archived_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(prior_work),str(work)).replace(str(mutation_root),str(run)) for x in a]
print('Early pinned production lint and strict compilation',flush=True)
command('route-entry-lint',archived_args('route-entry-lint')+['common/httpOidcIdentityCandidate.ts'],120)
shutil.rmtree(checked(work,'emitted'))
command('route-entry-compile',archived_args('route-entry-compile')+['common/httpOidcIdentityCandidate.ts'],180)
compiled=inventory(work,'stage_inventory')
changed={k for k in baseline.keys()&compiled.keys() if baseline[k]!=compiled[k]};added=set(compiled)-set(baseline);removed=set(baseline)-set(compiled)
need(not changed and not removed and added=={'common/httpOidcIdentityCandidate.ts','emitted/common/httpOidcIdentityCandidate.js'},'existing candidate dependency changed; historical runtime reuse forbidden')
write('identity-compiled-delta.json',{'changed':sorted(changed),'added':sorted(added),'removed':sorted(removed),'entries':len(compiled),'unchanged_existing_entries':len(baseline)})
write('identity-compiled.json',compiled);compiled_sha=sha(canonical(compiled));del compiled,baseline
command('oidc-identity-syntax',[node,'--check',run/'oidc-identity-probe.cjs'],30)
print('Early screen PASS; full historical preservation and identity/rotation tests follow',flush=True)
physical_all('before');historical('before')
new_result=None;errors_by_group={}
def verify_candidate():
    observed=inventory(work,'stage_inventory');need(sha(canonical(observed))==compiled_sha and not ns['temp_inventory'](tmp),'candidate or tmp changed')
def oidc_identity():
    stdout = command('oidc-identity-tests', [node, run / 'oidc-identity-probe.cjs', run / 'oidc-identity-events.jsonl', 'auth'], 600, True)
    report = json.loads(stdout)
    write('oidc-identity-observations.json', report)
    rows = report['rows']
    events = [json.loads(l) for l in (run / 'oidc-identity-events.jsonl').read_bytes().splitlines()]
    labels = [r + '/' + m for r in route_names for m in IDENTITY_CASES]
    need(report['status'] == 'COLLECTED_NOT_ACCEPTED' and report['qualified'] == len(rows) == len(labels) == 120 and ([r['label'] for r in rows] == labels), 'OIDC protocol qualification differs')
    project(events, rows, 'oidc-identity')
    empty = {'exchanges': 0, 'azureBytes': 0, 'kubeRequestBytes': 0, 'kubeResponseBytes': 0}
    for row in rows:
        route, mode = (row['route'], row['mode'])
        case = IDENTITY_CASES[mode]
        kind = case['refresh']
        after = row['after']
        es = [e for e in events if e['label'] == row['label']]
        ec = collections.Counter((e['type'] for e in es))
        n = len(case['codes'])
        connects = n if not route.endswith('direct') else 0
        claims = max(0, n - 1)
        competing = case.get('competing', 0)
        issuer = int(kind not in ('bad-config', 'oversize-config', 'form-over', 'invalid-limit'))
        need(row['expectedIssuer'] == issuer and ec['issuer'] == ec['issuer-connection'] == after['issuerRequests'] == after['issuerConnections'] == issuer, 'issuer wire count differs ' + row['label'])
        need(ec['origin'] == ec['target-connection'] == ec['attempt'] == after['requests'] == after['targets'] == n and ec['connect'] == ec['proxy-connection'] == after['connects'] == after['proxies'] == connects, 'API wire count differs ' + row['label'])
        need(ec['claim'] == after['claims'] == claims and ec['competing-claim'] == after['competing'] == competing and (after['allowance'] == case.get('budget', 2) - claims - competing), 'additional allowance differs ' + row['label'])
        need(ec['warning'] == after['warnings'] == int(route.startswith('scoped-')) and ec['plan'] == row['plans'] == case['plans'] and (ec['refresh-start'] == after['refreshes'] == 1), 'plan/refresh count differs ' + row['label'])
        need([e['status'] for e in es if e['type'] == 'origin'] == case['codes'] and [e['credential'] for e in es if e['type'] == 'origin'] == ['original' if i < case['refreshAt'] else 'refreshed' for i in range(n)], 'API status or credential sequence differs ' + row['label'])
        accepted = case.get('error') != 'invalid'
        owner = {'state': 'ready' if accepted else 'unusable', 'generation': int(accepted)}
        need(row['owner']==owner and ec['overlap-rejected']==int(kind=='concurrent'),'rotation ownership differs '+row['label'])
        need(ec['refresh-owned-complete'] == int(accepted) and ec['refresh-rejected'] == int(not accepted), 'provider completion differs ' + row['label'])
        for e in es:
            if e['type'] in ('refresh-start', 'refresh-owned-complete', 'refresh-rejected', 'plan'):
                need(e['state']['gate'] == {'reserved': empty, 'waiting': 0}, 'provider/plan retained reservation ' + row['label'])
            if e['type'] == 'issuer':
                form = 'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=fixture+client&client_secret=fixture+secret%26%3D%2B'
                if kind == 'public':
                    form = 'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=fixture+client'
                if kind == 'encoded':
                    form = 'grant_type=refresh_token&refresh_token=synthetic%2Bfixture&client_id=client%2B%26%3D%2F&client_secret=secret%25%2B+%26%3D'
                need(e['valid'] and e['bodyBytes'] == len(form) and (e['status'] == (500 if kind == 'failure' else 307 if kind == 'redirect' else 200)) and (e['state']['gate']['reserved'] == {'exchanges': 1, 'azureBytes': 0, 'kubeRequestBytes': len(form), 'kubeResponseBytes': 1024}), 'issuer form/reservation differs ' + row['label'])
            if e['type'] == 'refresh-owned-complete':
                need(e['status'] == 200 and e['rotation'] == (kind == 'rotated') and e['owner']==owner, 'rotation result differs')
            if e['type']=='refresh-rejected':need(e['owner']==owner and e['secondSend'] is False,'poisoned owner dispatched')
            if e['type']=='overlap-rejected':need(e['owner']=={'state':'refreshing','generation':0},'overlap owner state differs')
        refresh = next((i for i, e in enumerate(es) if e['type'] == 'refresh-start'))
        first401 = [i for i, e in enumerate(es) if e['type'] == 'origin' and e['status'] == 401][0]
        finish = next((i for i, e in enumerate(es) if e['type'] in ('refresh-owned-complete', 'refresh-rejected')))
        need(first401 < refresh < finish and all((refresh < i < finish for i, e in enumerate(es) if e['type'] == 'issuer')), 'issuer ordering differs ' + row['label'])
        need(all((i > finish for i, e in enumerate(es) if e['type'] == 'origin' and e['credential'] == 'refreshed')), 'replayed before refresh completion ' + row['label'])
        final = row['final']
        if 'error' in case:
            need(not final['ok'] and final['error']['name'] == 'HttpBudgetError' and (final['error']['code'] == case['error']), 'OIDC failure classification differs ' + row['label'])
        else:
            need(final == {'ok': True, 'value': {'statusCode': case['codes'][-1], 'value': {'ok': True}}}, 'OIDC success differs ' + row['label'])
        need(after['gate'] == {'reserved': empty, 'waiting': 0} and after['peers'] == 0 and all((o['pending'] == 0 and (route.endswith('direct') or o['allClosed']) for o in after['owners'])), 'OIDC final resource ownership differs ' + row['label'])
    expected_local=['rotation-used-on-next-operation','missing-rotation-retains-token','cancelled-before-send-preserves-owner','cancel-after-valid-result-retains-rotation','uncertain-send-poisons-across-operations','invalid-rotation-poisons-owner','trusted-client-config-required','valid-signature-single-audience-array']
    need(report['local']==[{'name':name,'qualified':True} for name in expected_local],'local owner control scope differs')
    for artifact in (stdout, (run / 'oidc-identity-events.jsonl').read_bytes()):
        need(not any((secret in artifact for secret in (b'fixture-original-token', b'fixture-refreshed-token', b'fixture-access-token', b'rotated+fixture', b'fixture secret', b'synthetic%2Bfixture',b'eyJ',b'new-token',b'old-token'))), 'credential material in OIDC runtime artifact')
    need(not (run / 'oidc-identity-tests.stderr').read_bytes(), 'OIDC stderr nonempty')
    return {'qualified': len(rows), 'local_qualified':len(expected_local), 'events': len(events), 'journal_sha256': digest(run / 'oidc-identity-events.jsonl'), 'probe_sha256': digest(run / 'oidc-identity-probe.cjs')}
try:
    try:new_result=oidc_identity();write('oidc-identity-summary.json',new_result)
    except (RuntimeError,ValueError,TypeError,KeyError,IndexError,AssertionError,OSError) as exc:
        errors_by_group['oidc-identity']=str(exc);write('oidc-identity-failure.json',{'status':'INCOMPLETE','reason':str(exc)});print('Batch group incomplete: oidc-identity',str(exc),flush=True)
    finally:write('oidc-identity-checkpoint.json',{'group':'oidc-identity','errors':errors_by_group,'new':new_result})
finally:
    verify_candidate();write('identity-end.json',inventory(work,'stage_inventory'));write('identity-tmp-end.json',ns['temp_inventory'](tmp))
    physical_all('after');historical('after');verify_original('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
    aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
    need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(not errors_by_group and new_result is not None,'identity group incomplete')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'additive-pinned-oidc-identity-rotation-candidate','fresh_regressions':0,'fresh_repeated_current_probes':0,'historical_reuse':{'regressions':250,'repeated':690,'decoded':264,'oidc':144,'mutation':150,'decoded_manifest_sha256':DECODED_MAN,'oidc_manifest_sha256':OIDC_MAN,'mutation_manifest_sha256':MUT_MAN,'compiled_sha256':MUT_CAND},'new_runtime_observations':120,'new_local_controls':8,'new_runtime_outcomes':0,'identity':new_result,'candidate_identities':identities,'physical_comparisons_per_phase':169,'limits':['Explicit pinned RS256 public key, trusted issuer/subject/client, one audience, strict token fields, in-memory rotation owner and fail-closed ambiguous response. No discovery, general JOSE, nonce/auth_time or initial identity bootstrap, durable storage, actual SDK migration or production publication.','Full applicable call-site integration/publication validation remains mandatory.']})
print('OIDC identity/rotation batch COMPLETE; independent review pending',flush=True)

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
    printf 'OIDC identity/rotation batch INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'OIDC identity/rotation batch COMPLETE; independent review pending.\n'
