#!/usr/bin/env bash
# D.2a.9b.3d.2b.3: owned DELETE and actual SDK GET/POST/DELETE wire batch; affected controls rerun.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a9b3d2b3-sdk-owned-methods-batch.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a9b3d2b3-sdk-owned-methods-batch-XXXXXX")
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
IDENTITY_DOCS='27f81e83505def03e5716a53b4fb65228906a187'
IDENTITY_RUN='step-d2a9b3d2b1-oidc-identity-rotation-geHQio'
IDENTITY_ZIP='a0383d6b5dcb41dc7c1a357ee33184ddf84354818d13f9326e8dfd24c8dbb474'
IDENTITY_MAN='8acedac53c9072a6b936f1b4b921ea710dac94f74bbae84a81999bb9e8b7334e'
IDENTITY_DRIVER='d956e2b968d5170b6966bb462b15ef0712f7cd9b16f71c1eebed8d994203f9a7'
IDENTITY_CAND='1c42169a6ca348b0e8b8efcf65405ecfb84c9d0ddcf00f0c8b2d8add9995676f'
SDK_DOCS='a1a94f3337ab4638a6884487261387d0f4be6689'
SDK_RUN='step-d2a9b3d2b2-sdk-contract-batch-Njh67B'
SDK_ZIP='042570a03c90fbfe8fd7652bc9c42e3b1245db9f7e35d1534b104f74d0c3663f'
SDK_MAN='ecceeb358b6277ec80be2a302aaaf5a5baf4dc91204f293c7eaf1b321fb6015f'
SDK_DRIVER='474aebe92a1fa2a934397d9682a2ee86e489dce3deb06d077db3edbc9c3c5606'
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

identity_root=checked(root,IDENTITY_RUN)
identity_entries=pinned_manifest(identity_root,'runtime-evidence.sha256',IDENTITY_MAN,45)
need(identity_entries['driver.sh']==IDENTITY_DRIVER and identity_entries['identity-compiled.json']==identity_entries['identity-end.json']==IDENTITY_CAND,'accepted identity identities differ')
sdk_root=checked(root,SDK_RUN)
sdk_entries=pinned_manifest(sdk_root,'runtime-evidence.sha256',SDK_MAN,44)
need(sdk_entries['driver.sh']==SDK_DRIVER and sdk_entries['sdk-compiled.json']==sdk_entries['sdk-end.json']==IDENTITY_CAND,'accepted SDK identities differ')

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
    need(safe(identity_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','identity controller differs')
    check_artifacts(identity_root,identity_entries,{'runtime-evidence.sha256':IDENTITY_MAN})
    need(safe(sdk_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','SDK controller differs')
    check_artifacts(sdk_root,sdk_entries,{'runtime-evidence.sha256':SDK_MAN})
    rows=[optional_zip(SDK_RUN+'.zip',SDK_ZIP),optional_zip(IDENTITY_RUN+'.zip',IDENTITY_ZIP),optional_zip(MUT_RUN+'.zip',MUT_ZIP),optional_zip(OIDC_RUN+'.zip',OIDC_ZIP),optional_zip(oldname+'.zip',R3_ZIP),optional_zip(FAILED_RECOVERY+'.zip',RECOVERY_ZIP),optional_zip(INTERRUPTED+'-interrupted-snapshot.zip',SNAP),optional_zip(DECODED_RUN+'.zip',DECODED_ZIP)]
    write('original-'+label+'.json',{'accepted_r3_manifest':R3_MAN,'accepted_artifacts':len(original),'failed_recovery_manifest':RECOVERY_MAN,'failed_recovery_artifacts':len(failed_entries),'interrupted_snapshot_manifest':SNAP_MAN,'interrupted_original_artifacts':len(interrupted_entries),'archives':rows,'exact_live_artifacts':True,'accepted_decoded_manifest':DECODED_MAN,'accepted_decoded_artifacts':len(decoded_entries),'accepted_oidc_manifest':OIDC_MAN,'accepted_oidc_artifacts':len(oidc_entries),'accepted_mutation_manifest':MUT_MAN,'accepted_mutation_artifacts':len(mutation_entries),'accepted_identity_manifest':IDENTITY_MAN,'accepted_identity_artifacts':len(identity_entries),'accepted_sdk_manifest':SDK_MAN,'accepted_sdk_artifacts':len(sdk_entries)})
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
    need(gs('rev-parse',IDENTITY_DOCS+'^')==MUT_DOCS and set(gs('diff','--name-only',MUT_DOCS,IDENTITY_DOCS).splitlines())==ns['docs'],'identity acceptance documentation scope differs')
    need(gs('rev-parse',SDK_DOCS+'^')==IDENTITY_DOCS and set(gs('diff','--name-only',IDENTITY_DOCS,SDK_DOCS).splitlines())==ns['docs'],'SDK acceptance documentation scope differs')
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
write('accepted-decoded-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':DECODED_MAN,'compiled_sha256':DECODED_CAND,'regressions':250,'repeat_controls':690,'decoded_controls':264,'prior_report_sha256':{k:v for k,v in decoded_entries.items() if k.endswith(('-observations.json','-events.jsonl','-regressions.json'))}})
print('Accepted decoded runtime baseline PASS (1204 historical baseline controls)',flush=True)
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
write('accepted-oidc-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':OIDC_MAN,'compiled_sha256':OIDC_CAND,'report':accepted_oidc,'report_sha256':oidc_entries['oidc-protocol-observations.json']})
print('Accepted OIDC runtime baseline PASS (144 historical baseline controls)',flush=True)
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
write('accepted-mutation-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':MUT_MAN,'compiled_sha256':MUT_CAND,'report':accepted_mutation,'report_sha256':mutation_entries['bounded-mutation-observations.json']})
print('Accepted mutation runtime baseline PASS (150 historical baseline controls)',flush=True)
# Revalidate the accepted identity journal using its exact archived predicates, not its controller.
identity_source=safe(identity_root,'driver.sh').read_text();need(sha(identity_source.encode())==IDENTITY_DRIVER,'identity driver differs')
identity_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",identity_source,re.M|re.S);need(len(identity_blocks)==2,'identity controller count differs')
identity_tree=ast.parse(identity_blocks[0])
identity_receipts=[json.loads(l) for l in safe(identity_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(identity_receipts)==len({r['name'] for r in identity_receipts})==4 and all(r['exit']==0 for r in identity_receipts),'accepted identity receipts differ')
for r in identity_receipts:
    for stream in ('stdout','stderr'):need(identity_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'identity receipt differs')
    network=load(safe(identity_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'identity namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in identity_entries:
        a=load(safe(identity_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'identity active namespace differs')
identity_cases=next(n for n in identity_tree.body if isinstance(n,ast.Assign) and ast.unparse(n.targets[0])=='IDENTITY_CASES')
identity_validator=next(n for n in identity_tree.body if isinstance(n,ast.FunctionDef) and n.name=='oidc_identity')
def archived_identity_command(label,*args):
    need(label=='oidc-identity-tests','unexpected archived command');return safe(identity_root,label+'.stdout').read_bytes()
def archived_identity_write(name,value):need(value==load(safe(identity_root,name)),'identity report projection differs')
identity_ns={**ns,'node':node,'run':identity_root,'command':archived_identity_command,'write':archived_identity_write,'project':project,'route_names':route_names,'digest':digest,'need':need,'collections':collections,'json':json}
exec(compile_nodes([identity_cases,identity_validator]),identity_ns)
accepted_identity=identity_ns['oidc_identity']();need(accepted_identity==load(safe(identity_root,'oidc-identity-summary.json')) and accepted_identity['qualified']==120 and accepted_identity['local_qualified']==8 and accepted_identity['events']==2928,'accepted identity runtime differs')
write('accepted-identity-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':IDENTITY_MAN,'compiled_sha256':IDENTITY_CAND,'report':accepted_identity,'report_sha256':identity_entries['oidc-identity-observations.json']})
print('Accepted identity runtime baseline PASS (128 historical baseline controls)',flush=True)
# Verify the accepted SDK contract using its original archived controller predicate.
sdk_source=safe(sdk_root,'driver.sh').read_text();need(sha(sdk_source.encode())==SDK_DRIVER,'SDK driver differs')
sdk_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",sdk_source,re.M|re.S);need(len(sdk_blocks)==2,'SDK controller count differs')
sdk_tree=ast.parse(sdk_blocks[0])
sdk_receipts=[json.loads(l) for l in safe(sdk_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(sdk_receipts)==len({r['name'] for r in sdk_receipts})==4 and all(r['exit']==0 for r in sdk_receipts),'accepted SDK receipts differ')
for r in sdk_receipts:
    for stream in ('stdout','stderr'):need(sdk_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'SDK output digest differs')
    network=load(safe(sdk_root,r['name']+'-namespace.json'))
    need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'SDK namespace differs')
sdk_validator=next(n for n in sdk_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_contract')
sdk_crds=[('kubeflow.org',v,p) for p in ('tfjobs','pytorchjobs') for v in ('v1alpha2','v1beta1','v1beta2','v1')]+[('frameworkcontroller.microsoft.com','v1','frameworks')]
def archived_sdk_command(label,*args):
    need(label=='sdk-contract-tests','unexpected archived command');return safe(sdk_root,label+'.stdout').read_bytes()
def archived_sdk_write(name,value):need(value==load(safe(sdk_root,name)),'SDK report projection differs')
sdk_ns={**ns,'node':node,'run':sdk_root,'command':archived_sdk_command,'write':archived_sdk_write,'crd_routes':sdk_crds,'digest':digest,'need':need,'json':json}
exec(compile_nodes([sdk_validator]),sdk_ns)
accepted_sdk=sdk_ns['sdk_contract']();need(accepted_sdk==load(safe(sdk_root,'sdk-contract-summary.json')) and accepted_sdk['request_contracts']==33 and accepted_sdk['configuration_contracts']==6 and accepted_sdk['sdk_send_calls']==0,'accepted SDK contract differs')
write('accepted-sdk-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':SDK_MAN,'report':accepted_sdk,'report_sha256':sdk_entries['sdk-contract-observations.json']})
print('Accepted SDK baseline PASS (39 historical local controls)',flush=True)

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
    data=inventory(path,kind);actual=sha(canonical(data));wanted=sdk_entries[baseline.removeprefix('accepted-sdk/')] if baseline.startswith('accepted-sdk/') else identity_entries[baseline.removeprefix('accepted-identity/')] if baseline.startswith('accepted-identity/') else mutation_entries[baseline.removeprefix('accepted-mutation/')] if baseline.startswith('accepted-mutation/') else oidc_entries[baseline.removeprefix('accepted-oidc/')] if baseline.startswith('accepted-oidc/') else decoded_entries[baseline.removeprefix('accepted-decoded/')] if baseline.startswith('accepted-decoded/') else original[baseline];match=actual==wanted
    record('physical-comparisons.jsonl',{'label':label,'baseline':baseline,'path':str(path),'kind':kind,'expected_sha256':wanted,'observed_sha256':actual,'entries':len(data),'match':match})
    if not match:write('physical-mismatch-'+str(len(list(run.glob('physical-mismatch-*.json'))))+'.json',data)
    need(match,'physical inventory mismatch '+baseline+' at '+str(path));return len(data)
need(len(PLAN)==len({x[0] for x in PLAN})==158 and all(x[0] in original and original[x[0]]==interrupted_entries[x[0]] for x in PLAN),'physical plan identity differs')
PLAN += [['candidate-fixture-before.json','stage_inventory','root',oldname+'/scratch/candidate'],['outbound-post-compiled.json','stage_inventory','root',oldname+'/scratch/outbound-post-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',oldname+'/scratch/tmp'],['outbound-post-compiled.json','stage_inventory','root',FAILED_RECOVERY+'/scratch/provider-candidate'],['outbound-post-tmp-end.json','temp_inventory','root',FAILED_RECOVERY+'/scratch/tmp']]
PLAN += [['accepted-decoded/decoded-compiled.json','stage_inventory','root',DECODED_RUN+'/scratch/decoded-candidate'],['accepted-decoded/decoded-tmp-end.json','temp_inventory','root',DECODED_RUN+'/scratch/tmp']]
PLAN += [['accepted-oidc/oidc-compiled.json','stage_inventory','root',OIDC_RUN+'/scratch/oidc-protocol-candidate'],['accepted-oidc/oidc-tmp-end.json','temp_inventory','root',OIDC_RUN+'/scratch/tmp']]
PLAN += [['accepted-mutation/mutation-compiled.json','stage_inventory','root',MUT_RUN+'/scratch/bounded-mutation-candidate'],['accepted-mutation/mutation-tmp-end.json','temp_inventory','root',MUT_RUN+'/scratch/tmp']]
PLAN += [['accepted-identity/identity-compiled.json','stage_inventory','root',IDENTITY_RUN+'/scratch/oidc-identity-candidate'],['accepted-identity/identity-tmp-end.json','temp_inventory','root',IDENTITY_RUN+'/scratch/tmp']]
PLAN += [['accepted-sdk/sdk-compiled.json','stage_inventory','root',SDK_RUN+'/scratch/sdk-contract-candidate'],['accepted-sdk/sdk-tmp-end.json','temp_inventory','root',SDK_RUN+'/scratch/tmp']]
need(len(PLAN)==173 and len({(x[2],x[3]) for x in PLAN})==173,'physical plan coverage differs')
# First verify R3 compiled candidate and tmp before using it. One disposable isolated copy only.
prior_work=checked(identity_root,'scratch/oidc-identity-candidate');prior_tmp=checked(identity_root,'scratch/tmp')
need(original['outbound-post-compiled.json']==original['outbound-post-end.json']==CAND,'R3 compiled/end identity differs')
need(physical(prior_work,'stage_inventory','accepted-identity/identity-compiled.json','accepted-source-before')==21962,'decoded candidate entry count differs')
need(physical(prior_tmp,'temp_inventory','accepted-identity/identity-tmp-end.json','accepted-source-tmp-before')==0,'decoded tmp nonempty')
def memory(label):
    info={k:int(v.split()[0]) for k,v in (l.split(':',1) for l in Path('/proc/meminfo').read_text().splitlines()) if k in ('MemTotal','MemAvailable','SwapTotal','SwapFree')}
    vm={k:int(v) for k,v in (l.split() for l in Path('/proc/vmstat').read_text().splitlines()) if k=='oom_kill'}
    need(set(vm)=={'oom_kill'},'kernel OOM counter unavailable')
    row={'meminfo_kib':info,'vmstat':vm};write('memory-'+label+'.json',row);return row
mem=memory('before');need(mem['meminfo_kib']['MemAvailable']>=2*1024*1024 and mem['meminfo_kib']['SwapFree']>=1024*1024,'insufficient available RAM/swap; close other WSL workloads')
scratch=run/'scratch';scratch.mkdir();work=scratch/'sdk-owned-methods-candidate';home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
shutil.copytree(prior_work,work,symlinks=True,copy_function=shutil.copy2)
need(physical(work,'stage_inventory','accepted-identity/identity-compiled.json','candidate-copy-before')==21962,'OIDC copy differs')
# All candidate symlinks must stay within the isolated copy.
for parent,dirs,files in os.walk(work,followlinks=False,onerror=failwalk):
    for n in dirs+files:
        p=Path(parent)/n
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'provider copy symlink escapes '+str(p))
env=load(safe(identity_root,'candidate-environment.json'));env={k:v.replace(str(identity_root),str(run)) for k,v in env.items()};need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','isolated env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('candidate-environment.json',env)
namespace=safe(identity_root,'namespace-controller.py').read_text()
mark=",'oidc-identity-tests-namespace.json')";need(namespace.count(mark)==1,'namespace loopback allowlist differs')
namespace=namespace.replace(mark,",'oidc-identity-tests-namespace.json','sdk-wire-tests-namespace.json')")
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
# Exact legacy call-site source snapshots. No legacy SDK execution or production edits.
CALLSITES={
 'kubernetesApiClient.ts':'7409202745164a158b7f75b94d26060e804a96de',
 'kubeflow/kubeflowApiClient.ts':'02a4a30e1f24adbb3ad0e1a5825b179f86e1a008',
 'frameworkcontroller/frameworkcontrollerApiClient.ts':'64598f2ef5bbdb6fb289d46a8cc8684d6de05bcd',
}
source_rows=[]
for rel,expected in CALLSITES.items():
    path='ts/nni_manager/training_service/kubernetes/'+rel
    need(ns['gs']('rev-parse',SDK_DOCS+':'+path)==expected,'legacy source blob differs '+path)
    raw=ns['git']('show',SDK_DOCS+':'+path)
    need(hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()==expected,'legacy source bytes differ '+path)
    archive='legacy-'+Path(rel).name;(run/archive).write_bytes(raw)
    source_rows.append({'path':path,'git_blob':expected,'sha256':sha(raw),'archive':archive,'bytes':len(raw)})
write('sdk-contract-source-identities.json',source_rows)
# Source-derived route map: storage v1beta1 -> v1 is an explicit compatibility obligation, not a waiver.
legacy=(run/'legacy-kubernetesApiClient.ts').read_text()
need(all(x in legacy for x in ('v1beta1.storageclasses.get()', '.deployments.post(', '.deployment(deploymentName).delete()', '.configmaps.post(', '.persistentvolumeclaims.post(', '.secrets.post(', 'this.operator.post(', 'this.operator(kubeflowJobName)', 'labelSelector: matchQuery', "propagationPolicy: 'Background'")),'legacy operation inventory differs')
crd_routes=[('kubeflow.org',v,p) for p in ('tfjobs','pytorchjobs') for v in ('v1alpha2','v1beta1','v1beta2','v1')]+[('frameworkcontroller.microsoft.com','v1','frameworks')]
for group,version,plural in crd_routes:
    source=(run/('legacy-kubeflowApiClient.ts' if group=='kubeflow.org' else 'legacy-frameworkcontrollerApiClient.ts')).read_text()
    need("apis['"+group+"']."+version+'.namespaces(this.namespace).'+plural in source,'CRD source route differs')
PAYLOAD_PATCHES={'common/httpOwnedJsonGet.ts': ['decoded', 'decoded-httpOwnedJsonGet.ts', 'ee4f4a6b480a5a64e049f47eab81dc71cb76c08c4ff70074d4120780b7d00078', 'aa91292a1492e032b63ce5e3d708b39424f204af433d8383f8b49c74267ca706', [[12938, 12938, "/** Bodyless DELETE is a mutation: no status retry, redirect or auth replay. */\nfunction validateDeletePath(path: string): void {\n    if (typeof path !== 'string' || !path.startsWith('/') || path.startsWith('//') ||\n        /[\\s\\\\#]/.test(path) || Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {\n        throw new HttpBudgetError('invalid');\n    }\n}\n\nfunction directDeleteExchange(client: Client, phase: HttpPhaseTimer): OwnedJsonExchange {\n    return {\n        get: (path, token): Promise<Dispatcher.ResponseData> => client.request({\n            path, method: 'DELETE', idempotent: false, signal: phase.signal,\n            ...(token === undefined ? {} : { headers: bearerAuthorizationHeaders(token) })\n        }),\n        close: (): Promise<void> => finishDirectHttpsClient(client, false),\n        destroy: (): Promise<void> => finishDirectHttpsClient(client, true)\n    };\n}\n\n/** One bodyless, verified direct DELETE with the same response owner and phase budget. */\nexport async function ownedPhasedDirectJsonDelete(\n    gate: TransportResourceGate, budget: HttpOperationBudget, origin: string, trust: DirectHttpsTrust,\n    path: string, byteLimit: number, teardownMs: number,\n    limits: PhaseLimits = operationTimeouts, bearerToken?: string\n): Promise<OwnedJsonResponse> {\n    validateDeletePath(path);\n    return runOwnedJsonExchangeGet(gate, budget, phase => {\n        if (phase === undefined) {\n            throw new HttpBudgetError('invalid');\n        }\n        return directDeleteExchange(createDirectHttpsClient(origin, trust, budget, phase), phase);\n    }, path, byteLimit, teardownMs, limits, false, bearerToken);\n}\n\n/** Bodyless DELETE using the reviewed origin-bound Kubernetes API-only direct factory. */\nexport async function ownedPhasedKubernetesApiJsonDelete(\n    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiHttpsFactory>,\n    path: string, byteLimit: number, teardownMs: number,\n    limits: PhaseLimits = operationTimeouts, bearerToken?: string\n): Promise<OwnedJsonResponse> {\n    validateDeletePath(path);\n    return runOwnedJsonExchangeGet(gate, budget, phase => {\n        if (phase === undefined) {\n            throw new HttpBudgetError('invalid');\n        }\n        return directDeleteExchange(factory(budget, phase), phase);\n    }, path, byteLimit, teardownMs, limits, false, bearerToken);\n}\n\n/** Bodyless DELETE over a reviewed verified or API-scoped CONNECT factory. */\nexport async function ownedPhasedProxyJsonDelete(\n    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>,\n    path: string, byteLimit: number, teardownMs: number,\n    limits: PhaseLimits = operationTimeouts, bearerToken?: string\n): Promise<OwnedJsonResponse> {\n    validateDeletePath(path);\n    return runOwnedJsonExchangeGet(gate, budget, phase => {\n        if (phase === undefined) {\n            throw new HttpBudgetError('invalid');\n        }\n        const exchange = factory(budget, phase);\n        return {\n            get: (requestPath: string, token?: string): Promise<Dispatcher.ResponseData> => exchange.delete(requestPath, token),\n            close: (): Promise<void> => exchange.close(),\n            destroy: (): Promise<void> => exchange.destroy()\n        };\n    }, path, byteLimit, teardownMs, limits, false, bearerToken);\n}\n\n"]]], 'common/httpProxyHttps.ts': ['r3', 'outbound-httpProxyHttps.ts', '36d70d478af11cc5469471cdc0963373f7c497e83673cc84b3c883b1779bcbf8', '6b7126b6bf4a6543b56a56db224f273f7a4fbb833195bcd1488111e30e665b30', [[1121, 1121, '    delete(path: string, bearerToken?: string): Promise<Dispatcher.ResponseData>;\n'], [12158, 12384, "    async function request(path: string, bearerToken?: string, post?: JsonPostRequest,\n                           method: 'GET' | 'DELETE' = 'GET'): Promise<Dispatcher.ResponseData> {\n        if (sealed || used || (method === 'DELETE' && post !== undefined) || !path.startsWith('/') || path.startsWith('//') || /[\\s\\\\]/.test(path) ||\n"], [13425, 13539, "        return client.request({ path, method: prepared === undefined ? method : 'POST', idempotent: false, signal,\n"], [14093, 14093, "        delete: (path: string, bearerToken?: string): Promise<Dispatcher.ResponseData> => request(path, bearerToken, undefined, 'DELETE'),\n"]]], 'sdk-wire-probe.mjs': ['sdk', 'sdk-contract-probe.mjs', '02f290204187beb4444cf867ed84347760eec62733108963e9960d8c76abe18e', '04865a9b5e229fd8c67f53bbf9e1284d0666a74b8a156995d84e564233150e0e', [[1299, 1314, 'const rows=[],wireCases=[];\n'], [1975, 2133, "async function request(label,family,method,fields,verb,path,body,query={},targetOrigin=origin,capture=false){\n const ctor={apps:AppsV1ApiRequestFactory,core:CoreV1ApiRequestFactory,storage:StorageV1ApiRequestFactory,custom:CustomObjectsApiRequestFactory}[family];\n const cfg=createConfiguration({baseServer:new ServerConfiguration(targetOrigin,{}),authMethods:{},middleware:[],httpApi:{send(){sends++;throw Error('SDK send forbidden');}}});\n const f=capture?new ctor(cfg):factories[family],fn=f[method];\n if(capture&&body!==undefined)prepareBoundedMutationJson(body,8*1024*1024);assert.equal(typeof fn,'function',label);\n"], [2700, 2854, " const u=new URL(r.getUrl());assert.equal(u.origin,targetOrigin,label);assert.equal(u.pathname,path,label);assert.equal(u.username+u.password+u.hash,'',label);\n"], [3557, 3660, " assert.equal(sends,0);\n if(capture){\n  const encoded=body===undefined?'':raw;\n  assert(Buffer.byteLength(encoded)<=8*1024*1024);\n  return {path:u.pathname+u.search,body:encoded};\n }\n rows.push({label,method:verb,path,query,body:body!==undefined,qualified:true});\n wireCases.push({label,family,method,fields,verb,path,body,query});\n"], [7652, 7778, 'const contracts={status:\'COLLECTED_NOT_ACCEPTED\',sdkVersion:pkg.version,rows,configs,sdkSendCalls:sends};\n\nimport { createRequire } from \'node:module\';\nimport fs from \'node:fs\';\nimport path from \'node:path\';\nimport os from \'node:os\';\nimport net from \'node:net\';\nimport https from \'node:https\';\nimport http from \'node:http\';\nimport crypto from \'node:crypto\';\nimport zlib from \'node:zlib\';\nimport { execFileSync } from \'node:child_process\';\nimport { setTimeout as delay } from \'node:timers/promises\';\nconst require=createRequire(import.meta.url);\nconst common=name=>require(path.join(process.cwd(),\'emitted/common\',name+\'.js\'));\nconst {HttpOperationBudget,AdditionalDispatchBudget}=common(\'httpOperationBudget\');\nconst {TransportResourceGate}=common(\'httpResourceGate\');\nconst {prepareBoundedMutationJson}=common(\'httpBoundedMutationCandidate\');\nconst {\n ownedPhasedDirectJsonGet,ownedPhasedKubernetesApiJsonGet,ownedPhasedProxyJsonGet,ownedPhasedKubernetesApiProxyJsonGet,\n ownedPhasedDirectJsonPost,ownedPhasedKubernetesApiJsonPost,ownedPhasedProxyJsonPost,ownedPhasedKubernetesApiProxyJsonPost,\n ownedPhasedDirectJsonDelete,ownedPhasedKubernetesApiJsonDelete,ownedPhasedProxyJsonDelete\n}=common(\'httpOwnedJsonGet\');\nconst {createProxyHttpsExchange,createKubernetesApiProxyHttpsFactory,proxyHttpsSocketSnapshot}=common(\'httpProxyHttps\');\nconst {createKubernetesApiHttpsFactory,pendingDirectHttpsSockets}=common(\'httpDirectHttps\');\nconst journal=process.argv[2];assert(journal&&!fs.existsSync(journal));\nconst dir=fs.mkdtempSync(path.join(os.tmpdir(),\'nni-sdk-wire-\'));\nconst emit=row=>fs.appendFileSync(journal,JSON.stringify(row)+\'\\n\',{mode:0o600});\nconst digest=body=>crypto.createHash(\'sha256\').update(body).digest(\'hex\');\nconst sortJson=x=>Array.isArray(x)?x.map(sortJson):x!==null&&typeof x===\'object\'?Object.fromEntries(Object.keys(x).sort().map(k=>[k,sortJson(x[k])])):x;\nconst semanticHash=x=>digest(JSON.stringify(sortJson(x)));\nconst routes=[\'direct\',\'http-connect\',\'https-connect\',\'scoped-direct\',\'scoped-http-connect\',\'scoped-https-connect\'];\nconst deleteModes=[\'status-202\',\'status-401\',\'status-403\',\'status-503\',\'status-307\',\'status-204\',\'invalid-json\',\'cancel\',\'reset\',\'gzip-denied\'];\nfunction cert(name){\n const key=path.join(dir,name+\'.key\'),crt=path.join(dir,name+\'.crt\');\n execFileSync(\'/usr/bin/openssl\',[\'req\',\'-x509\',\'-newkey\',\'rsa:2048\',\'-nodes\',\'-days\',\'2\',\'-subj\',\'/CN=\'+name,\'-addext\',\'subjectAltName=IP:127.0.0.1\',\'-keyout\',key,\'-out\',crt],{timeout:10000,stdio:\'pipe\'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,\'utf8\')};\n}\nfunction listen(server){return new Promise((ok,fail)=>{server.once(\'error\',fail);server.listen(0,\'127.0.0.1\',()=>ok(server.address().port));});}\nasync function proof(route,c,mode,targetPair,proxyPair){\n const scoped=route.startsWith(\'scoped-\'),transport=route.replace(/^scoped-/,\'\'),label=route+\'/\'+c.label+\'/\'+mode,start=performance.now();\n const event=(type,fields={})=>emit({label,type,ms:performance.now()-start,...fields});\n const method=c.verb,token=\'fixture-sdk-api-token\',proxyAuth=\'Basic \'+Buffer.from(\'fixture:synthetic-secret\').toString(\'base64\');\n const status=mode.startsWith(\'status-\')?Number(mode.slice(7)):method===\'POST\'?201:200;\n const expectedPrimary=mode===\'status-204\'||mode===\'invalid-json\'?\'invalid-json\':mode===\'cancel\'?\'cancelled\':mode===\'reset\'||mode===\'gzip-denied\'?\'operation-failed\':null;\n const byteLimit=64,allowance=new AdditionalDispatchBudget(2),caller=new AbortController();\n const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});\n const peers=new Set(),snapshots=[];let peerSeq=0,originServer,proxy,budget,work,requestPath,expectedBytes,expectedHash;\n let requests=0,connects=0,targets=0,proxies=0,claims=0,warnings=0,received=0;\n const track=(socket,role)=>{if(peers.has(socket))return;const peer=++peerSeq;peers.add(socket);event(\'peer-open\',{peer,role});socket.on(\'error\',()=>{});socket.once(\'close\',()=>{peers.delete(socket);event(\'peer-close\',{peer,role});});};\n const state=()=>({requests,connects,targets,proxies,claims,warnings,received,allowance:allowance.remaining(),gate:gate.snapshot(),peers:peers.size,owners:snapshots.map(f=>f())});\n const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(x=>x===0);\n const capture=async p=>{try{return {ok:true,value:await p};}catch(e){return {ok:false,error:{name:e?.name,primary:e?.primary??null,code:e?.code??null,failedOwners:e?.failedOwners??null}};}};\n event(\'start\');\n try{\n  originServer=https.createServer(targetPair,(req,res)=>{\n   requests++;const hash=crypto.createHash(\'sha256\');let bytes=0;const chunks=[];\n   const contentLength=req.headers[\'content-length\'];\n   const valid=req.method===method&&req.url===requestPath&&req.headers[\'content-type\']===(method===\'POST\'?\'application/json\':undefined)&&\n    (method===\'POST\'?contentLength===String(expectedBytes):contentLength===undefined||contentLength===\'0\')&&\n    req.headers[\'transfer-encoding\']===undefined&&req.headers.range===undefined&&req.headers[\'proxy-authorization\']===undefined&&\n    req.headers.cookie===undefined&&req.headers.authorization===\'Bearer \'+token;\n   event(\'origin\',{count:requests,status,method:req.method,path:req.url,valid,state:state()});\n   req.on(\'error\',()=>{});req.on(\'data\',chunk=>{bytes+=chunk.length;hash.update(chunk);chunks.push(chunk);});\n   req.once(\'end\',()=>{\n    received++;const bodyHash=hash.digest(\'hex\');let bodySemanticHash=null,semanticValid=true;\n    if(method===\'POST\'){\n     try{bodySemanticHash=semanticHash(JSON.parse(Buffer.concat(chunks).toString(\'utf8\')));semanticValid=bodySemanticHash===semanticHash(c.body);}\n     catch{semanticValid=false;}\n    }\n    const bodyValid=bytes===expectedBytes&&bodyHash===expectedHash&&semanticValid;\n    event(\'body-received\',{bytes,bodyHash,bodySemanticHash,valid:bodyValid,state:state()});\n    if(!valid||!bodyValid||requests!==1){req.socket.destroy();return;}\n    const headers={\'Content-Type\':\'application/json\'};\n    if(status===307)headers.Location=\'/unexpected-redirect\';\n    if(status===503)headers[\'Retry-After\']=\'0\';\n    if(status===401)headers[\'WWW-Authenticate\']=\'Bearer\';\n    if(mode===\'gzip-denied\')headers[\'Content-Encoding\']=\'gzip\';\n    res.writeHead(status,headers);\n    if(status===204){res.end();return;}\n    if(mode===\'cancel\'||mode===\'reset\'){\n     res.write(\'{"ok":\');\n     setTimeout(()=>{if(mode===\'cancel\'){event(\'abort\');caller.abort();}else{event(\'reset\');req.socket.destroy();}},100);\n     return;\n    }\n    res.end(mode===\'invalid-json\'?\'{bad\':mode===\'gzip-denied\'?zlib.gzipSync(\'{"ok":true}\'):\'{"ok":true}\');\n   });\n  });\n  originServer.on(\'connection\',socket=>{targets++;event(\'target-connection\',{count:targets});track(socket,\'target\');});\n  const port=await listen(originServer),url=\'https://127.0.0.1:\'+port;\n  const actual=await request(c.label,c.family,c.method,c.fields,c.verb,c.path,c.body,c.query,url,true);\n  requestPath=actual.path;expectedBytes=Buffer.byteLength(actual.body);expectedHash=digest(actual.body);\n  let proxyUrl;\n  if(transport!==\'direct\'){\n   proxy=transport===\'https-connect\'?https.createServer(proxyPair):http.createServer();\n   proxy.on(\'connection\',socket=>{proxies++;event(\'proxy-connection\',{count:proxies});track(socket,\'proxy\');});\n   proxy.on(\'request\',(req,res)=>{event(\'unexpected-proxy-http\');res.writeHead(400);res.end();});\n   proxy.on(\'connect\',(req,down,head)=>{\n    connects++;track(down,\'tunnel-down\');\n    const valid=req.url===\'127.0.0.1:\'+port&&req.headers[\'proxy-authorization\']===proxyAuth&&req.headers.authorization===undefined&&\n     req.headers[\'content-type\']===undefined&&req.headers[\'content-length\']===undefined&&req.headers.cookie===undefined;\n    event(\'connect\',{count:connects,valid,state:state()});if(!valid){down.destroy();return;}\n    const up=net.connect(port,\'127.0.0.1\');track(up,\'tunnel-up\');\n    up.once(\'connect\',()=>{if(down.destroyed){up.destroy();return;}down.write(\'HTTP/1.1 200 Connection Established\\r\\n\\r\\n\');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});\n    down.once(\'close\',()=>up.destroy());up.once(\'close\',()=>down.destroy());\n   });\n   proxyUrl=(transport===\'https-connect\'?\'https\':\'http\')+\'://fixture:synthetic-secret@127.0.0.1:\'+await listen(proxy);\n  }\n  budget=new HttpOperationBudget(12000,allowance,caller.signal);\n  const realClaim=budget.claimAdditionalDispatch.bind(budget);\n  budget.claimAdditionalDispatch=()=>{realClaim();claims++;event(\'claim\',{state:state()});};\n  const warn=message=>{assert.equal(message,\'Kubernetes API TLS certificate verification explicitly disabled\');warnings++;event(\'warning\');};\n  const trust={targetCa:scoped?undefined:targetPair.cert,proxyCa:transport===\'https-connect\'?proxyPair.cert:undefined};\n  let scopedDirect,proxyFactory;\n  if(scoped&&transport===\'direct\'){\n   const f=createKubernetesApiHttpsFactory(url,{},true,warn);\n   scopedDirect=(parent,phase)=>{const client=f(parent,phase);snapshots.push(()=>({pending:pendingDirectHttpsSockets(client)}));return client;};\n  }else if(transport!==\'direct\'){\n   const f=scoped?createKubernetesApiProxyHttpsFactory(url,proxyUrl,trust,true,warn):(parent,phase)=>createProxyHttpsExchange(url,proxyUrl,trust,parent,phase);\n   proxyFactory=(parent,phase)=>{const exchange=f(parent,phase);snapshots.push(()=>proxyHttpsSocketSnapshot(exchange));return exchange;};\n  }\n  const args=method===\'POST\'?[requestPath,{body:actual.body,contentType:\'application/json\'},byteLimit,1500,undefined,token]:\n   method===\'DELETE\'?[requestPath,byteLimit,1500,undefined,token]:[requestPath,byteLimit,1500,undefined,false,token];\n  event(\'attempt\',{method,path:requestPath,bytes:expectedBytes,bodyHash:expectedHash,bodySemanticHash:c.body===undefined?null:semanticHash(c.body),state:state()});\n  const direct=method===\'POST\'?ownedPhasedDirectJsonPost:method===\'DELETE\'?ownedPhasedDirectJsonDelete:ownedPhasedDirectJsonGet;\n  const scopedGet=method===\'POST\'?ownedPhasedKubernetesApiJsonPost:method===\'DELETE\'?ownedPhasedKubernetesApiJsonDelete:ownedPhasedKubernetesApiJsonGet;\n  const proxied=method===\'POST\'?ownedPhasedProxyJsonPost:method===\'DELETE\'?ownedPhasedProxyJsonDelete:ownedPhasedProxyJsonGet;\n  const scopedProxy=method===\'POST\'?ownedPhasedKubernetesApiProxyJsonPost:method===\'DELETE\'?ownedPhasedProxyJsonDelete:ownedPhasedKubernetesApiProxyJsonGet;\n  work=capture(transport===\'direct\'?(scoped?scopedGet(gate,budget,scopedDirect,...args):direct(gate,budget,url,{ca:targetPair.cert},...args)):\n    (scoped?scopedProxy(gate,budget,proxyFactory,...args):proxied(gate,budget,proxyFactory,...args)));\n  const final=await work;event(\'final-settled\',{result:final,state:state()});\n  await delay(350);const after=state();event(\'before-cleanup\',{state:after});\n  const ok=expectedPrimary?(!final.ok&&final.error.name===\'HttpOperationFailure\'&&final.error.primary===expectedPrimary&&final.error.failedOwners===0):\n   final.ok&&final.value.statusCode===status&&JSON.stringify(final.value.value)===\'{"ok":true}\';\n  const qualified=ok&&received===1&&requests===1&&targets===1&&connects===Number(transport!==\'direct\')&&proxies===connects&&\n   claims===0&&allowance.remaining()===2&&warnings===Number(scoped)&&empty()&&peers.size===0&&\n   after.owners.every(o=>o.pending===0&&(transport===\'direct\'||o.allClosed===true));\n  return {label,route,operation:c.label,method,mode,requestPath,expectedBytes,expectedHash,status,final,after,qualified};\n }finally{\n  budget?.close();for(const socket of peers)socket.destroy();if(work)await work;\n  await Promise.all([originServer,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));\n  const until=performance.now()+1000;while(peers.size&&performance.now()<until)await delay(10);event(\'cleanup-end\',{peers:peers.size});\n }\n}\ntry{\n const target=cert(\'target\'),proxy=cert(\'proxy\'),wireRows=[];\n const deleteCases=wireCases.filter(c=>[\'deployment-delete\',\'kubeflow.org/v1/tfjobs/delete-collection\'].includes(c.label));assert.equal(deleteCases.length,2);\n for(const route of routes){\n  for(const c of wireCases){const row=await proof(route,c,\'normal\',target,proxy);wireRows.push(row);emit({label:row.label,type:\'result\',row});}\n  for(const c of deleteCases)for(const mode of deleteModes){const row=await proof(route,c,mode,target,proxy);wireRows.push(row);emit({label:row.label,type:\'result\',row});}\n }\n assert.equal(sends,0);\n console.log(JSON.stringify({status:\'COLLECTED_NOT_ACCEPTED\',contracts,sdkSendCalls:sends,rows:wireRows,qualified:wireRows.filter(r=>r.qualified).length},null,2));\n}finally{fs.rmSync(dir,{recursive:true,force:true});}\n']]]}

# Exact source bases remain in their accepted original archives; all edits only in disposable work.
bases={'decoded':(decoded_root,decoded_entries),'r3':(old,original),'sdk':(sdk_root,sdk_entries)}
identities=[]
for rel,(base,previous,base_sha,expected,edits) in PAYLOAD_PATCHES.items():
    d,entries=bases[base];raw=safe(d,previous).read_bytes()
    need(sha(raw)==entries[previous]==base_sha,'candidate patch base differs '+rel)
    if rel.startswith('common/'):need(digest(safe(work,rel))==base_sha,'candidate source base differs '+rel)
    text=raw.decode()
    for a,b,t in reversed(edits):text=text[:a]+t+text[b:]
    raw=text.encode();need(sha(raw)==expected,'payload digest differs '+rel)
    if rel.startswith('common/'):
        (work/rel).write_bytes(raw);archive='owned-methods-'+Path(rel).name;(run/archive).write_bytes(raw)
        identities.append({'path':'ts/nni_manager/'+rel,'archive':archive,'sha256':expected,'bytes':len(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
    else:(run/rel).write_bytes(raw)
write('owned-methods-candidate-identities.json',identities)
# Screen compilation and lint before the expensive full physical/historical scans.
args={x['name']:x['argv'][15:] for x in identity_receipts}
def compile_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(prior_work),str(work)).replace(str(identity_root),str(run)) for x in a]
command('route-entry-lint',compile_args('route-entry-lint'),120)
shutil.rmtree(checked(work,'emitted'))
command('route-entry-compile',compile_args('route-entry-compile'),180)
baseline=load(safe(sdk_root,'sdk-compiled.json'))
compiled=inventory(work,'stage_inventory')
changed={k for k in baseline.keys()&compiled.keys() if baseline[k]!=compiled[k]}
need(len(compiled)==21962 and set(compiled)==set(baseline) and changed=={'common/httpOwnedJsonGet.ts','common/httpProxyHttps.ts','emitted/common/httpOwnedJsonGet.js','emitted/common/httpProxyHttps.js'},'unexpected compiled candidate delta')
write('owned-methods-compiled-delta.json',{'changed':sorted(changed),'added':[],'removed':[],'entries':len(compiled)})
write('owned-methods-compiled.json',compiled);compiled_sha=sha(canonical(compiled));del compiled,baseline
def verify_candidate():
    observed=inventory(work,'stage_inventory');need(sha(canonical(observed))==compiled_sha and not ns['temp_inventory'](tmp),'candidate or tmp changed')

# Validate the actual generated SDK requests and the corresponding real wire events independently.
from urllib.parse import urlsplit,parse_qsl
def sdk_wire():
    stdout=command('sdk-wire-tests',[node,run/'sdk-wire-probe.mjs',run/'sdk-wire-events.jsonl'],600,True)
    report=json.loads(stdout);write('sdk-wire-observations.json',report)
    contracts=load(safe(sdk_root,'sdk-contract-observations.json'))
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['contracts']==contracts and report['sdkSendCalls']==0,'SDK contract rerun differs')
    rows=report['rows'];events=[json.loads(l) for l in (run/'sdk-wire-events.jsonl').read_bytes().splitlines()]
    normal=contracts['rows'];by_label={r['label']:r for r in normal}
    deletes=['deployment-delete','kubeflow.org/v1/tfjobs/delete-collection']
    modes=['status-202','status-401','status-403','status-503','status-307','status-204','invalid-json','cancel','reset','gzip-denied']
    labels=[r+'/'+op+'/'+mode for r in route_names for op,mode in [(x['label'],'normal') for x in normal]+[(x,m) for x in deletes for m in modes]]
    need(report['qualified']==len(rows)==len(labels)==318 and [r['label'] for r in rows]==labels,'SDK wire qualification differs')
    project(events,rows,'sdk-wire')
    meta={'name':'nni-job','namespace':'nni-test'}
    bodies={
      'deployment-create':{'apiVersion':'apps/v1','kind':'Deployment','metadata':meta,'spec':{'selector':{'matchLabels':{'app':'nni'}},'template':{'metadata':{'labels':{'app':'nni'}},'spec':{'containers':[{'name':'runner','image':'fixture.invalid/runner:1'}]}}}},
      'configmap-create':{'apiVersion':'v1','kind':'ConfigMap','metadata':meta,'data':{'setting':'fixture'}},
      'pvc-create':{'apiVersion':'v1','kind':'PersistentVolumeClaim','metadata':meta,'spec':{'accessModes':['ReadWriteMany'],'resources':{'requests':{'storage':'1Gi'}}}},
      'secret-create':{'apiVersion':'v1','kind':'Secret','metadata':meta,'type':'Opaque','data':{'sample':'Zml4dHVyZQ=='}}
    }
    for g,v,p in sdk_crds:bodies[g+'/'+v+'/'+p+'/create']={'apiVersion':g+'/'+v,'kind':{'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[p],'metadata':meta,'spec':{'fixture':'value'}}
    empty={'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}
    for row in rows:
        route,op,mode=row['route'],row['operation'],row['mode'];method=by_label[op]['method'];p=urlsplit(row['requestPath']);query=parse_qsl(p.query,keep_blank_values=True)
        need(row['label']==route+'/'+op+'/'+mode and row['method']==method and not p.scheme and not p.netloc and not p.fragment and p.path==by_label[op]['path'] and len(query)==len(by_label[op]['query']) and dict(query)==by_label[op]['query'],'SDK route differs '+row['label'])
        sem=sha(json.dumps(bodies[op],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()) if method=='POST' else None
        size=row['expectedBytes'];body_hash=row['expectedHash']
        need((0<size<=8*1024*1024 if method=='POST' else size==0 and body_hash==sha(b'')) and re.fullmatch('[0-9a-f]{64}',body_hash) is not None,'request body bounds differ')
        after=row['after'];es=[e for e in events if e['label']==row['label']];ec=collections.Counter(e['type'] for e in es);connects=int(not route.endswith('direct'))
        need(ec['origin']==ec['body-received']==ec['target-connection']==after['requests']==after['received']==after['targets']==1 and ec['connect']==ec['proxy-connection']==after['connects']==after['proxies']==connects,'SDK wire dispatch count differs')
        need(ec['attempt']==1 and ec['claim']==after['claims']==0 and after['allowance']==2 and ec['warning']==after['warnings']==int(route.startswith('scoped-')),'SDK additional claim/warning differs')
        status=int(mode[7:]) if mode.startswith('status-') else 201 if method=='POST' else 200
        need(row['status']==status,'SDK expected status differs')
        reserve={'exchanges':1,'azureBytes':0,'kubeRequestBytes':size,'kubeResponseBytes':64}
        for e in es:
            if e['type']=='attempt':
                need(e['path']==row['requestPath'] and e['method']==method and e['bytes']==size and e['bodyHash']==body_hash and e['bodySemanticHash']==sem and e['state']['gate']=={'reserved':empty,'waiting':0},'SDK dispatch preparation differs')
            if e['type'] in ('origin','body-received','connect'):
                need(e['valid'] and e['state']['gate']['reserved']==reserve and e['state']['allowance']==2,'SDK lease/wire differs')
                if e['type']=='origin':need(e['method']==method and e['path']==row['requestPath'] and e['status']==status,'SDK origin projection differs')
                if e['type']=='body-received':need(e['bytes']==size and e['bodyHash']==body_hash and e['bodySemanticHash']==sem,'SDK actual body projection differs')
        order=[e['type'] for e in es];need(order.index('attempt')<order.index('origin')<order.index('body-received')<order.index('final-settled')<order.index('before-cleanup'),'SDK operation order differs')
        expected={'status-204':'invalid-json','invalid-json':'invalid-json','cancel':'cancelled','reset':'operation-failed','gzip-denied':'operation-failed'}.get(mode)
        final=row['final']
        if expected:need(not final['ok'] and final['error']['name']=='HttpOperationFailure' and final['error']['primary']==expected and final['error']['failedOwners']==0,'SDK terminal failure differs '+row['label'])
        else:need(final=={'ok':True,'value':{'statusCode':status,'value':{'ok':True}}},'SDK completed response differs '+row['label'])
        need(ec['abort']==int(mode=='cancel') and ec['reset']==int(mode=='reset'),'SDK fault injection differs')
        need(after['gate']=={'reserved':empty,'waiting':0} and after['peers']==0 and all(o['pending']==0 and (route.endswith('direct') or o['allClosed']) for o in after['owners']),'SDK final ownership differs')
    for raw in (stdout,(run/'sdk-wire-events.jsonl').read_bytes()):
        need(not any(x in raw for x in (b'fixture-sdk-api-token',b'synthetic-secret')),'SDK credential material in runtime evidence')
    need(not (run/'sdk-wire-tests.stderr').read_bytes(),'SDK wire stderr nonempty')
    return {'qualified':318,'events':len(events),'journal_sha256':digest(run/'sdk-wire-events.jsonl'),'probe_sha256':digest(run/'sdk-wire-probe.mjs'),'repeated_sdk_local':39}
command('sdk-wire-syntax',[node,'--check',run/'sdk-wire-probe.mjs'],30)
sdk_result=sdk_wire();write('sdk-wire-summary.json',sdk_result)
verify_candidate()
print('SDK owned methods wire screen PASS; full preservation and affected regression groups follow',flush=True)
physical_all('before');historical('before')
# Changed shared transport source forbids byte-identical current-runtime reuse. Repeat all applicable accepted groups
# with the exact archived probes, validators, command settings, and status/result comparisons.
decoded_work=checked(decoded_root,'scratch/decoded-candidate')
args={x['name']:x['argv'][15:] for x in decoded_receipts}
def archived_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(decoded_work),str(work)).replace(str(decoded_root),str(run)) for x in a]
# Copy only exact manifest-pinned probe bytes, never execute a prior driver controller.
for directory,entries in ((decoded_root,decoded_entries),(oidc_root,oidc_entries),(mutation_root,mutation_entries),(identity_root,identity_entries)):
    for name,pin in entries.items():
        if name.endswith('-probe.cjs'):
            raw=safe(directory,name).read_bytes();need(sha(raw)==pin,'prior probe identity differs '+name)
            dest=run/name
            if absent(dest):dest.write_bytes(raw)
            else:need(digest(dest)==pin,'prior probe filename conflict '+name)
for probe_path in sorted(run.glob('*-probe.cjs')):
    command('syntax-'+probe_path.name,[node,'--check',probe_path],30)
# Load only reviewed function definitions from the exact pinned accepted decoded controller.
exec(compile_nodes([n for n in accepted_tree.body if isinstance(n,ast.FunctionDef) and n.name in ('regression','repeat','decoded_wire')]),globals())
repeats={};errors_by_group={};new_result=None
def checkpoint_group(label,fn,expected):
    try:
        count=fn();need(count==expected,'unexpected completed control count '+label)
        write(label+'-current-checkpoint.json',{'status':'COLLECTED_NOT_ACCEPTED','completed':count})
    except (RuntimeError,ValueError,TypeError,KeyError,IndexError,AssertionError,OSError) as exc:
        errors_by_group[label]=str(exc);write(label+'-current-failure.json',{'status':'INCOMPLETE','reason':str(exc)})
        print('Current group incomplete:',label,str(exc),flush=True);verify_candidate()
def fresh_regressions():
    regression();return repeats['regressions']
def fresh_repeat(tag,meta):
    repeat(tag,meta);return repeats[tag]
def fresh_decoded():
    decoded_wire();return new_result['qualified']
def fresh_oidc():
    fresh={**validation_ns,'run':run,'command':command,'write':write}
    exec(compile_nodes([case_node,next(n for n in oidc_tree.body if isinstance(n,ast.FunctionDef) and n.name=='oidc_protocol')]),fresh)
    result=fresh['oidc_protocol']();write('oidc-protocol-summary.json',result);return result['qualified']
def fresh_mutation():
    fresh={**mutation_ns,'run':run,'command':command,'write':write}
    exec(compile_nodes(mutation_modes+[mutation_validator]),fresh)
    result=fresh['bounded_mutation']();write('bounded-mutation-summary.json',result);return result['qualified']
def fresh_identity():
    fresh={**identity_ns,'run':run,'command':command,'write':write}
    exec(compile_nodes([identity_cases,identity_validator]),fresh)
    result=fresh['oidc_identity']();write('oidc-identity-summary.json',result);return result['qualified']+result['local_qualified']
try:
    checkpoint_group('regressions',fresh_regressions,250)
    for tag,meta in (progress['repeated']|progress['new']).items():checkpoint_group(tag,lambda tag=tag,meta=meta:fresh_repeat(tag,meta),meta['qualified'])
    checkpoint_group('decoded-wire',fresh_decoded,264)
    checkpoint_group('oidc-protocol',fresh_oidc,144)
    checkpoint_group('bounded-mutation',fresh_mutation,150)
    checkpoint_group('oidc-identity',fresh_identity,128)
finally:
    verify_candidate();write('owned-methods-end.json',inventory(work,'stage_inventory'));write('owned-methods-tmp-end.json',ns['temp_inventory'](tmp))
    physical_all('after');historical('after');verify_original('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
    aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
    need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
need(not errors_by_group and sum(repeats.values())==940 and new_result is not None and new_result['qualified']==264,'one or more current regression groups incomplete')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'owned-bodyless-delete-and-actual-sdk-wire-methods','fresh_regressions':250,'fresh_repeated_current_wire_controls':690+264+144+150+120,'fresh_repeated_local_controls':8+39,'new_runtime_observations':318,'new_runtime_outcomes':0,'sdk_wire':sdk_result,'repeat_controls':1665,'candidate_identities':identities,'physical_comparisons_per_phase':173,'limits':['Bodyless DELETE only; one dispatch, no retry/auth replay/redirect, default compression denial and strict JSON response (204 is terminal invalid JSON in this candidate). Actual generated SDK request methods and synthetic bodies/query passed to owned transports in loopback fixtures, no native SDK send/authenticator, real NNI wrapper integration or unfiltered collection authorization proof. StorageClass v1 API availability, actual provider bootstrap/discovery/credential persistence, general response/serialization compatibility, failure classification and Azure ETag remain open.','Full applicable call-site integration/publication validation remains mandatory.']})
print('SDK owned methods batch COMPLETE; independent review pending',flush=True)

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
    printf 'SDK owned methods batch INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'SDK owned methods batch COMPLETE; independent review pending.\n'
