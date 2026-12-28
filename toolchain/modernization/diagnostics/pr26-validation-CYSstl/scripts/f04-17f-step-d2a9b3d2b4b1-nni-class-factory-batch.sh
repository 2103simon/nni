#!/usr/bin/env bash
# D.2a.9b.3d.2b.4b.1: isolated NNI class/factory migration candidate.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a9b3d2b4b1-nni-class-factory-batch.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a9b3d2b4b1-nni-class-factory-batch-XXXXXX")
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
METHODS_DOCS='7808f4b636714cf3081cdc9b80b4cd2789eb4f98'
CALLSITE_R1_DOCS='8508be2f9413c694f95a62e314eff8fa5c3f423f'
CALLSITE_R1='step-d2a9b3d2b4a-nni-callsite-batch-oZ5TOp'
CALLSITE_R1_ZIP='d6aca351344950ed28dfb3696c6174e3530275cc092d944a88fa49023aeaf252'
CALLSITE_R1_MAN='fe81d8a7bfbc1b4108648b8a80786e565859de4b6bb7e7ca48e651f15b55ff13'
CALLSITE_R1_CAND='a192b49bad287f6c176c29637e8233891cf7fa7557d8bc826fc027f20925adcc'
CALLSITE_DOCS='3890613c900c11ce8d238ff4d81a1282e4612828'
CALLSITE_RUN='step-d2a9b3d2b4a-nni-callsite-batch-r2-pCbU57'
CALLSITE_ZIP='470150d5a88c92eadb3cd0fb98ff73631cfc442f1299d306b3967834d81879d0'
CALLSITE_MAN='3ea2124bc0efc2b9ec20e11aecd27db7ade14aa9965f57da4331a1383020becc'
CALLSITE_DRIVER='12dda89f3b10cf0b50229d5d4732b6a75583908e681c9afe2cb984c9966acd18'
CALLSITE_CAND='3d9f20a9352efb3b6f56fe660b376a1897dfe1d6414a8298eed7ae97e374bc35'
METHODS_RUN='step-d2a9b3d2b3-sdk-owned-methods-batch-VLEqeP'
METHODS_ZIP='bc26aae16254aae56ad6b373e881e0cf3f746ab35b14ef0629f7f0a302741cb5'
METHODS_MAN='e0a9e7305d4b8d4e6a1f47d920777f71258285e68667bab047dda9d267fc9f57'
METHODS_DRIVER='644798e35e58f3603f5b8120fe9b54367da4bdd74b9e8ec150e2950ef602417e'
METHODS_CAND='85058e6a6d823719aa5c550f5395d035194bce423f058f8389fb4644c192c00b'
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

methods_root=checked(root,METHODS_RUN)
methods_entries=pinned_manifest(methods_root,'runtime-evidence.sha256',METHODS_MAN,257)
need(methods_entries['driver.sh']==METHODS_DRIVER and methods_entries['owned-methods-compiled.json']==methods_entries['owned-methods-end.json']==METHODS_CAND,'accepted owned methods identity differs')

callsite_r1_root=checked(root,CALLSITE_R1)
callsite_r1_entries=pinned_manifest(callsite_r1_root,'runtime-evidence.sha256',CALLSITE_R1_MAN,39)
need(callsite_r1_entries['driver.sh']=='4717629306527cfdb2fe9f0767236c90ac71c5b4498d14121a257950f05ea7e7' and callsite_r1_entries['callsite-compiled.json']==CALLSITE_R1_CAND,'failed R1 identities differ')

callsite_root=checked(root,CALLSITE_RUN)
callsite_entries=pinned_manifest(callsite_root,'runtime-evidence.sha256',CALLSITE_MAN,53)
need(callsite_entries['driver.sh']==CALLSITE_DRIVER and callsite_entries['callsite-compiled.json']==callsite_entries['callsite-end.json']==CALLSITE_CAND,'accepted callsite R2 identities differ')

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
    need(safe(methods_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted methods controller differs')
    check_artifacts(methods_root,methods_entries,{'runtime-evidence.sha256':METHODS_MAN})
    need(safe(callsite_r1_root,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n','R1 failed controller differs')
    check_artifacts(callsite_r1_root,callsite_r1_entries,{'runtime-evidence.sha256':CALLSITE_R1_MAN})
    write('failed-callsite-r1-'+label+'.json',{'manifest_sha256':CALLSITE_R1_MAN,'artifacts':39,'compiled_sha256':CALLSITE_R1_CAND,'archive':optional_zip(CALLSITE_R1+'.zip',CALLSITE_R1_ZIP),'status':'INCOMPLETE_NOT_ACCEPTED'})
    need(safe(callsite_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted callsite controller differs')
    check_artifacts(callsite_root,callsite_entries,{'runtime-evidence.sha256':CALLSITE_MAN})
    write('accepted-callsite-'+label+'.json',{'manifest_sha256':CALLSITE_MAN,'artifacts':53,'archive':optional_zip(CALLSITE_RUN+'.zip',CALLSITE_ZIP),'compiled_sha256':CALLSITE_CAND})
    rows=[optional_zip(METHODS_RUN+'.zip',METHODS_ZIP),optional_zip(SDK_RUN+'.zip',SDK_ZIP),optional_zip(IDENTITY_RUN+'.zip',IDENTITY_ZIP),optional_zip(MUT_RUN+'.zip',MUT_ZIP),optional_zip(OIDC_RUN+'.zip',OIDC_ZIP),optional_zip(oldname+'.zip',R3_ZIP),optional_zip(FAILED_RECOVERY+'.zip',RECOVERY_ZIP),optional_zip(INTERRUPTED+'-interrupted-snapshot.zip',SNAP),optional_zip(DECODED_RUN+'.zip',DECODED_ZIP)]
    write('original-'+label+'.json',{'accepted_r3_manifest':R3_MAN,'accepted_artifacts':len(original),'failed_recovery_manifest':RECOVERY_MAN,'failed_recovery_artifacts':len(failed_entries),'interrupted_snapshot_manifest':SNAP_MAN,'interrupted_original_artifacts':len(interrupted_entries),'archives':rows,'exact_live_artifacts':True,'accepted_decoded_manifest':DECODED_MAN,'accepted_decoded_artifacts':len(decoded_entries),'accepted_oidc_manifest':OIDC_MAN,'accepted_oidc_artifacts':len(oidc_entries),'accepted_mutation_manifest':MUT_MAN,'accepted_mutation_artifacts':len(mutation_entries),'accepted_identity_manifest':IDENTITY_MAN,'accepted_identity_artifacts':len(identity_entries),'accepted_sdk_manifest':SDK_MAN,'accepted_sdk_artifacts':len(sdk_entries),'accepted_methods_manifest':METHODS_MAN,'accepted_methods_artifacts':len(methods_entries)})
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
    need(gs('rev-parse',METHODS_DOCS+'^')==SDK_DOCS and set(gs('diff','--name-only',SDK_DOCS,METHODS_DOCS).splitlines())==ns['docs'],'owned methods acceptance documentation scope differs')
    need(gs('rev-parse',CALLSITE_R1_DOCS+'^')==METHODS_DOCS and set(gs('diff','--name-only',METHODS_DOCS,CALLSITE_R1_DOCS).splitlines())==ns['docs'],'failed callsite R1 documentation scope differs')
    need(gs('rev-parse',CALLSITE_DOCS+'^')==CALLSITE_R1_DOCS and set(gs('diff','--name-only',CALLSITE_R1_DOCS,CALLSITE_DOCS).splitlines())==ns['docs'],'accepted callsite documentation scope differs')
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

# Preserve current accepted methods evidence and verify reuse independently of new runtime.
from urllib.parse import urlsplit,parse_qsl
methods_source=safe(methods_root,'driver.sh').read_text();need(sha(methods_source.encode())==METHODS_DRIVER,'methods driver differs')
methods_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",methods_source,re.M|re.S);need(len(methods_blocks)==2,'methods controller count differs')
methods_tree=ast.parse(methods_blocks[0]);methods_receipts=[json.loads(l) for l in safe(methods_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(methods_receipts)==len({r['name'] for r in methods_receipts})==38 and all(r['exit']==0 for r in methods_receipts),'accepted methods receipts differ')
for r in methods_receipts:
    for stream in ('stdout','stderr'):need(methods_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'methods output digest differs')
    network=load(safe(methods_root,r['name']+'-namespace.json'))
    need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'methods namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in methods_entries:
        a=load(safe(methods_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'methods active namespace differs')
def methods_command(label,*args):
    need(label=='sdk-wire-tests','unexpected archived command');return safe(methods_root,label+'.stdout').read_bytes()
def methods_write(name,value):need(value==load(safe(methods_root,name)),'methods report projection differs')
methods_scope={**globals(),'run':methods_root,'command':methods_command,'write':methods_write}
exec(compile_nodes([next(n for n in methods_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_wire')]),methods_scope)
accepted_methods=methods_scope['sdk_wire']();need(accepted_methods==load(safe(methods_root,'sdk-wire-summary.json')) and accepted_methods['qualified']==318,'accepted methods SDK wire differs')
methods_summary=load(safe(methods_root,'summary.json'));need(methods_summary['status']=='COLLECTED_NOT_ACCEPTED' and methods_summary['repeat_controls']==1665 and methods_summary['new_runtime_observations']==318,'methods acceptance scope differs')
repeat_counts={tag:meta['qualified'] for tag,meta in (progress['repeated']|progress['new']).items()}|{'decoded-wire':264,'oidc-protocol':144,'bounded-mutation':150,'oidc-identity':120}
need(sum(repeat_counts.values())==1368 and len(repeat_counts)==17,'methods repeat coverage differs')
for tag,count in repeat_counts.items():
    report,events,journal=report_events(methods_root,tag);need(report['qualified']==len(report['rows'])==count,'methods repeat count differs '+tag)
    project(events,report['rows'],tag)
    expected=count+(8 if tag=='oidc-identity' else 0)
    need(load(safe(methods_root,tag+'-current-checkpoint.json'))=={'status':'COLLECTED_NOT_ACCEPTED','completed':expected},'methods repeat checkpoint differs '+tag)
reg=load(safe(methods_root,'route-entry-regressions.json'));need(reg==load(safe(methods_root,'route-entry-regressions.stdout')) and reg['stats']['tests']==reg['stats']['passes']==250 and reg['stats']['pending']==reg['stats']['failures']==0,'methods regression report differs')
need(load(safe(methods_root,'regressions-current-checkpoint.json'))=={'status':'COLLECTED_NOT_ACCEPTED','completed':250},'methods regression checkpoint differs')
need(accepted_methods['repeated_sdk_local']==39,'methods SDK local count differs')
write('accepted-methods-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':METHODS_MAN,'compiled_sha256':METHODS_CAND,'prior_report_sha256':{k:v for k,v in methods_entries.items() if k.endswith(('-observations.json','-events.jsonl','-regressions.json','-current-checkpoint.json'))},'eligible_prior_controls':1983,'reused_controls':1944,'repeat_regressions':250,'repeat_wire':1368,'repeat_local':47,'sdk_wire':accepted_methods})
print('Accepted methods baseline PASS (1983 prior controls; 1944 conditional reuses and 39 fresh SDK contract projections)',flush=True)

# Requalify exact R2 archived predicates without executing its controller.
callsite_source=safe(callsite_root,'driver.sh').read_text();need(sha(callsite_source.encode())==CALLSITE_DRIVER,'R2 driver differs')
callsite_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",callsite_source,re.M|re.S);need(len(callsite_blocks)==2,'R2 controller count differs')
callsite_tree=ast.parse(callsite_blocks[0]);callsite_receipts=[json.loads(l) for l in safe(callsite_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(callsite_receipts)==len({r['name'] for r in callsite_receipts})==4 and all(r['exit']==0 for r in callsite_receipts),'R2 receipts differ')
for r in callsite_receipts:
    for stream in ('stdout','stderr'):need(callsite_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'R2 output differs')
    network=load(safe(callsite_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'R2 namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in callsite_entries:
        a=load(safe(callsite_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'R2 active namespace differs')
def archived_callsite_command(label,*args):
    need(label=='sdk-callsite-tests','unexpected archived command');return safe(callsite_root,label+'.stdout').read_bytes()
def archived_callsite_write(name,value):need(value==load(safe(callsite_root,name)),'R2 report projection differs')
callsite_scope={**globals(),'run':callsite_root,'command':archived_callsite_command,'write':archived_callsite_write}
exec(compile_nodes([next(n for n in callsite_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),callsite_scope)
accepted_callsite=callsite_scope['sdk_callsite']();need(accepted_callsite==load(safe(callsite_root,'sdk-callsite-summary.json')) and accepted_callsite['qualified']==324 and accepted_callsite['local_qualified']==33 and accepted_callsite['events']==5898,'R2 qualification differs')
write('accepted-callsite-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':CALLSITE_MAN,'compiled_sha256':CALLSITE_CAND,'report':accepted_callsite})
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
    data=inventory(path,kind);actual=sha(canonical(data));wanted=callsite_entries[baseline.removeprefix('accepted-callsite/')] if baseline.startswith('accepted-callsite/') else callsite_r1_entries[baseline.removeprefix('failed-callsite-r1/')] if baseline.startswith('failed-callsite-r1/') else methods_entries[baseline.removeprefix('accepted-methods/')] if baseline.startswith('accepted-methods/') else sdk_entries[baseline.removeprefix('accepted-sdk/')] if baseline.startswith('accepted-sdk/') else identity_entries[baseline.removeprefix('accepted-identity/')] if baseline.startswith('accepted-identity/') else mutation_entries[baseline.removeprefix('accepted-mutation/')] if baseline.startswith('accepted-mutation/') else oidc_entries[baseline.removeprefix('accepted-oidc/')] if baseline.startswith('accepted-oidc/') else decoded_entries[baseline.removeprefix('accepted-decoded/')] if baseline.startswith('accepted-decoded/') else original[baseline];match=actual==wanted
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
PLAN += [['accepted-methods/owned-methods-compiled.json','stage_inventory','root',METHODS_RUN+'/scratch/sdk-owned-methods-candidate'],['accepted-methods/owned-methods-tmp-end.json','temp_inventory','root',METHODS_RUN+'/scratch/tmp']]
PLAN += [['failed-callsite-r1/callsite-compiled.json','stage_inventory','root',CALLSITE_R1+'/scratch/nni-callsite-candidate']]
PLAN += [['accepted-callsite/callsite-compiled.json','stage_inventory','root',CALLSITE_RUN+'/scratch/nni-callsite-candidate'],['accepted-callsite/callsite-tmp-end.json','temp_inventory','root',CALLSITE_RUN+'/scratch/tmp']]
need(len(PLAN)==178 and len({(x[2],x[3]) for x in PLAN})==178,'physical plan coverage differs')
# First verify R3 compiled candidate and tmp before using it. One disposable isolated copy only.
prior_work=checked(callsite_root,'scratch/nni-callsite-candidate');prior_tmp=checked(callsite_root,'scratch/tmp')
need(original['outbound-post-compiled.json']==original['outbound-post-end.json']==CAND,'R3 compiled/end identity differs')
need(physical(prior_work,'stage_inventory','accepted-callsite/callsite-compiled.json','accepted-source-before')==21964,'decoded candidate entry count differs')
need(physical(prior_tmp,'temp_inventory','accepted-callsite/callsite-tmp-end.json','accepted-source-tmp-before')==0,'decoded tmp nonempty')
def memory(label):
    info={k:int(v.split()[0]) for k,v in (l.split(':',1) for l in Path('/proc/meminfo').read_text().splitlines()) if k in ('MemTotal','MemAvailable','SwapTotal','SwapFree')}
    vm={k:int(v) for k,v in (l.split() for l in Path('/proc/vmstat').read_text().splitlines()) if k=='oom_kill'}
    need(set(vm)=={'oom_kill'},'kernel OOM counter unavailable')
    row={'meminfo_kib':info,'vmstat':vm};write('memory-'+label+'.json',row);return row
mem=memory('before');need(mem['meminfo_kib']['MemAvailable']>=2*1024*1024 and mem['meminfo_kib']['SwapFree']>=1024*1024,'insufficient available RAM/swap; close other WSL workloads')
scratch=run/'scratch';scratch.mkdir();work=scratch/'nni-class-factory-candidate';home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
shutil.copytree(prior_work,work,symlinks=True,copy_function=shutil.copy2)
need(physical(work,'stage_inventory','accepted-callsite/callsite-compiled.json','candidate-copy-before')==21964,'OIDC copy differs')
# All candidate symlinks must stay within the isolated copy.
for parent,dirs,files in os.walk(work,followlinks=False,onerror=failwalk):
    for n in dirs+files:
        p=Path(parent)/n
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'provider copy symlink escapes '+str(p))
env=load(safe(callsite_root,'candidate-environment.json'));env={k:v.replace(str(callsite_root),str(run)) for k,v in env.items()};need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','isolated env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('candidate-environment.json',env)
namespace=safe(methods_root,'namespace-controller.py').read_text()
mark=",'sdk-wire-tests-namespace.json')";need(namespace.count(mark)==1,'namespace loopback allowlist differs')
namespace=namespace.replace(mark,",'sdk-wire-tests-namespace.json','sdk-callsite-tests-namespace.json')")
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
# Verify actual schema identity and metadata; no schema registration or SDK native send.
SCHEMAS=[('frameworkcontroller/frameworkcontrollerjob-crd-v1.json', '88777ee376d278dd7fad26d19bd99c1177ec0b3b', 'frameworkcontroller.microsoft.com', 'v1', 'frameworks', 'Framework'), ('kubeflow/tfjob-crd-v1alpha2.json', '7b0e53f3f2ea7bd32a49239223a3871b491468b4', 'kubeflow.org', 'v1alpha2', 'tfjobs', 'TFJob'), ('kubeflow/tfjob-crd-v1beta1.json', '4dd846287d6ebae73adf247b18301f4df36a1fd7', 'kubeflow.org', 'v1beta1', 'tfjobs', 'TFJob'), ('kubeflow/tfjob-crd-v1beta2.json', 'cc6fd104bb7f76229e4aff9c74df4783dd227b55', 'kubeflow.org', 'v1beta2', 'tfjobs', 'TFJob'), ('kubeflow/tfjob-crd-v1.json', 'bcc9d26002d72354a3417f1bb69560e0d490a48f', 'kubeflow.org', 'v1', 'tfjobs', 'TFJob'), ('kubeflow/pytorchjob-crd-v1alpha2.json', 'b6694538f5a72c0b83ae3a829d9ab4d6f59b4c47', 'kubeflow.org', 'v1alpha2', 'pytorchjobs', 'PyTorchJob'), ('kubeflow/pytorchjob-crd-v1beta1.json', '8759b2d101f44fbef164ffa8b15c4fd1f6852b5f', 'kubeflow.org', 'v1beta1', 'pytorchjobs', 'PyTorchJob'), ('kubeflow/pytorchjob-crd-v1beta2.json', '8c454ba378f4b78786fa890ebd249a708344d299', 'kubeflow.org', 'v1beta2', 'pytorchjobs', 'PyTorchJob'), ('kubeflow/pytorchjob-crd-v1.json', '70fed1692235a53085c62bb8a51009dbff1265f0', 'kubeflow.org', 'v1', 'pytorchjobs', 'PyTorchJob')]
schema_rows=[]
for rel,h,g,v,plural,kind in SCHEMAS:
    path='ts/nni_manager/config/'+rel;need(ns['gs']('rev-parse',CALLSITE_DOCS+':'+path)==h,'schema blob differs '+path)
    raw=ns['git']('show',CALLSITE_DOCS+':'+path);need(hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()==h,'schema bytes differ')
    spec=json.loads(raw)['spec'];need((spec['group'],spec['version'],spec['names']['plural'],spec['names']['kind'])==(g,v,plural,kind),'schema route metadata differs')
    archive='schema-'+Path(rel).name;(run/archive).write_bytes(raw);schema_rows.append({'path':path,'git_blob':h,'sha256':sha(raw),'archive':archive})
write('migration-schema-identities.json',schema_rows)
raw=b"// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\nimport { KubernetesOwnedCallsiteCandidate, KubernetesCrdRoute, KubernetesRequestBuilder, KubernetesOwnedSender } from './httpKubernetesCallsiteCandidate';\n\n// Explicit dependency injection until deployment configuration and credential ownership are validated.\nexport interface KubernetesClientBinding {\n    readonly origin: string;\n    readonly build: KubernetesRequestBuilder;\n    readonly send: KubernetesOwnedSender;\n    readonly app: string;\n    readonly experiment: string;\n}\nclass BoundClient {\n    private currentNamespace = 'default';\n    private readonly binding: KubernetesClientBinding;\n    private readonly route: KubernetesCrdRoute | undefined;\n    constructor(binding: KubernetesClientBinding, route?: KubernetesCrdRoute, namespace = 'default') {\n        this.binding = Object.freeze({ ...binding });\n        this.route = route === undefined ? undefined : Object.freeze({ ...route });\n        this.selectNamespace(namespace);\n    }\n    private make(namespace: string): KubernetesOwnedCallsiteCandidate {\n        const b = this.binding;\n        return new KubernetesOwnedCallsiteCandidate(b.origin, namespace, b.build, b.send, b.app, b.experiment, this.route);\n    }\n    protected selectNamespace(namespace: string): void {\n        this.make(namespace);\n        this.currentNamespace = namespace;\n    }\n    protected get selectedNamespace(): string { return this.currentNamespace; }\n    protected owned(): KubernetesOwnedCallsiteCandidate { return this.make(this.currentNamespace); }\n}\nexport class GeneralK8sClient extends BoundClient {\n    constructor(binding: KubernetesClientBinding) { super(binding); }\n    public set setNamespace(namespace: string) { this.selectNamespace(namespace); }\n    public get getNamespace(): string { return this.selectedNamespace; }\n    public async getStorageClass(): Promise<string> { return this.owned().getStorageClass(); }\n    public async createDeployment(manifest: unknown): Promise<string> { return this.owned().createDeployment(manifest); }\n    public async deleteDeployment(name: string): Promise<boolean> { return this.owned().deleteDeployment(name); }\n    public async createConfigMap(manifest: unknown): Promise<boolean> { return this.owned().createConfigMap(manifest); }\n    public async createPersistentVolumeClaim(manifest: unknown): Promise<boolean> { return this.owned().createPersistentVolumeClaim(manifest); }\n    public async createSecret(manifest: unknown): Promise<boolean> { return this.owned().createSecret(manifest); }\n}\nexport class KubernetesCRDClient extends BoundClient {\n    constructor(binding: KubernetesClientBinding, route: KubernetesCrdRoute,\n        private readonly kind: string, private readonly version: string, private readonly container: string,\n        namespace = 'default') { super(binding, route, namespace); }\n    public get namespace(): string { return this.selectedNamespace; }\n    public set namespace(value: string) { this.selectNamespace(value); }\n    public get containerName(): string { return this.container; }\n    public get jobKind(): string { return this.kind; }\n    public get apiVersion(): string { return this.version; }\n    public async createKubernetesJob(manifest: unknown): Promise<boolean> { return this.owned().createKubernetesJob(manifest); }\n    public async getKubernetesJob(name: string): Promise<unknown> { return this.owned().getKubernetesJob(name); }\n    public async deleteKubernetesJob(labels: Map<string, string>): Promise<boolean> { return this.owned().deleteKubernetesJob(labels); }\n}\nexport class KubeflowOperatorClientFactory {\n    public static createClient(operator: string, version: string, binding: KubernetesClientBinding): KubernetesCRDClient {\n        if (!['v1alpha2', 'v1beta1', 'v1beta2', 'v1'].includes(version)) { throw new Error('Unsupported Kubeflow API version'); }\n        if (operator === 'tf-operator') {\n            return new KubernetesCRDClient(binding, { group: 'kubeflow.org', version, plural: 'tfjobs' }, 'TFJob', version, 'tensorflow');\n        }\n        if (operator === 'pytorch-operator') {\n            return new KubernetesCRDClient(binding, { group: 'kubeflow.org', version, plural: 'pytorchjobs' }, 'PyTorchJob', version, 'pytorch');\n        }\n        throw new Error('Unsupported Kubeflow operator');\n    }\n}\nexport class FrameworkControllerClientFactory {\n    public static createClient(namespace: string | undefined, binding: KubernetesClientBinding): KubernetesCRDClient {\n        return new KubernetesCRDClient(binding, { group: 'frameworkcontroller.microsoft.com', version: 'v1', plural: 'frameworks' },\n            'Framework', 'v1', 'framework', namespace === undefined ? 'default' : namespace);\n    }\n}\n";need(sha(raw)=='4e6f653dad5fd5736b352284e11b4f8f7a5394dbeb972d163d03242e7b6fe9f2','migration source differs')
rel='common/httpKubernetesClientMigrationCandidate.ts';need(absent(work/rel),'migration module already exists')
(work/rel).write_bytes(raw);(run/'migration-httpKubernetesClientMigrationCandidate.ts').write_bytes(raw)
identities=[{'path':'ts/nni_manager/'+rel,'archive':'migration-httpKubernetesClientMigrationCandidate.ts','sha256':sha(raw),'bytes':len(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()}]
write('callsite-candidate-identities.json',identities)
raw=safe(callsite_root,'sdk-callsite-probe.mjs').read_bytes();need(sha(raw)==callsite_entries['sdk-callsite-probe.mjs']=='f0065afef840aaecf7d3e97aca3e728c3f7a5cdcc65ec1f29083ee57ff155b13','R2 probe differs')
text=raw.decode()
for a,b in [("const {KubernetesOwnedCallsiteCandidate}=common('httpKubernetesCallsiteCandidate');", "const {KubernetesOwnedCallsiteCandidate}=common('httpKubernetesCallsiteCandidate');\nconst {GeneralK8sClient,KubeflowOperatorClientFactory,FrameworkControllerClientFactory}=common('httpKubernetesClientMigrationCandidate');"), ("  const client=new KubernetesOwnedCallsiteCandidate(url,ns,build,send,'nni','fixture-exp',crd);", "  const binding={origin:url,build,send,app:'nni',experiment:'fixture-exp'};\n  let client;\n  if(!crd){client=new GeneralK8sClient(binding);client.setNamespace=ns;assert.equal(client.getNamespace,ns);event('migration-binding',{family:'general',namespace:client.getNamespace});}\n  else {\n   client=crd.group==='kubeflow.org'?KubeflowOperatorClientFactory.createClient(crd.plural==='tfjobs'?'tf-operator':'pytorch-operator',crd.version,binding):FrameworkControllerClientFactory.createClient(ns,binding);\n   client.namespace=ns;assert.equal(client.apiVersion,crd.version);assert.equal(client.jobKind,crd.plural==='tfjobs'?'TFJob':crd.plural==='pytorchjobs'?'PyTorchJob':'Framework');\n   event('migration-binding',{family:'crd',namespace:client.namespace,version:client.apiVersion,kind:client.jobKind,container:client.containerName});\n  }"), ('try{\n const local=await localControls();', "async function migrationControls(){\n const results=[];\n const noBuild=async()=>{throw Error('unexpected SDK construction');};\n const noSend=async()=>{throw Error('unexpected send');};\n const binding={origin,build:noBuild,send:noSend,app:'nni',experiment:'fixture-exp'};\n const check=(label,fn)=>{fn();results.push({label,qualified:true});};\n for(const [group,version,plural,kind] of crds){\n  const c=group==='kubeflow.org'?KubeflowOperatorClientFactory.createClient(plural==='tfjobs'?'tf-operator':'pytorch-operator',version,binding):FrameworkControllerClientFactory.createClient(undefined,binding);\n  check(group+'/'+version+'/'+plural+'/metadata',()=>{assert.equal(c.namespace,'default');assert.equal(c.jobKind,kind);assert.equal(c.apiVersion,version);assert.equal(c.containerName,plural==='tfjobs'?'tensorflow':plural==='pytorchjobs'?'pytorch':'framework');});\n }\n check('invalid-operator',()=>assert.throws(()=>KubeflowOperatorClientFactory.createClient('other','v1',binding)));\n check('invalid-version',()=>assert.throws(()=>KubeflowOperatorClientFactory.createClient('tf-operator','v2',binding)));\n check('invalid-framework-namespace',()=>assert.throws(()=>FrameworkControllerClientFactory.createClient('../other',binding)));\n check('general-namespace',()=>{const c=new GeneralK8sClient(binding);assert.equal(c.getNamespace,'default');c.setNamespace=ns;assert.equal(c.getNamespace,ns);assert.throws(()=>{c.setNamespace='../other';});assert.equal(c.getNamespace,ns);});\n check('crd-namespace',()=>{const c=FrameworkControllerClientFactory.createClient(ns,binding);assert.equal(c.namespace,ns);c.namespace='other';assert.equal(c.namespace,'other');assert.throws(()=>{c.namespace='../other';});assert.equal(c.namespace,'other');});\n const builds=[],dispatches=[];let release;const first=new Promise(ok=>{release=ok;});\n const b={...binding,build:async plan=>{const n=plan.fields.namespace;builds.push(n);if(n==='first')await first;const path='/apis/kubeflow.org/v1/namespaces/'+n+'/tfjobs/'+name;return {getUrl:()=>origin+path,getHttpMethod:()=> 'GET',getHeaders:()=>({}),getBody:()=>undefined};},send:async r=>{dispatches.push(r.path);return {statusCode:200,value:{ok:true}};}};\n const c=KubeflowOperatorClientFactory.createClient('tf-operator','v1',b);c.namespace='first';const one=c.getKubernetesJob(name);c.namespace='second';await c.getKubernetesJob(name);release();await one;\n assert.deepEqual(builds,['first','second']);assert.deepEqual(dispatches,['/apis/kubeflow.org/v1/namespaces/second/tfjobs/'+name,'/apis/kubeflow.org/v1/namespaces/first/tfjobs/'+name]);results.push({label:'namespace-inflight-snapshot',qualified:true});\n await assert.rejects(c.deleteKubernetesJob(new Map([['app','nni'],['expId','other']])),e=>e?.name==='HttpBudgetError'&&e?.code==='invalid');assert.equal(builds.length,2);assert.equal(dispatches.length,2);results.push({label:'cross-experiment-rejected',qualified:true});\n return results;\n}\ntry{\n const migration=await migrationControls();assert.equal(migration.length,16);assert(migration.every(r=>r.qualified));\n const local=await localControls();"), ('sdkSendCalls:sends,local,headerControls,rows:wireRows', 'sdkSendCalls:sends,local,headerControls,migration,rows:wireRows')]:
    need(text.count(a)==1,'migration probe patch differs');text=text.replace(a,b)
raw=text.encode();need(sha(raw)=='41eea27770c1ef461fe1023c27be3b7232c02f1c939a7645cc1cfb4732147db9','migration probe differs');(run/'sdk-callsite-probe.mjs').write_bytes(raw)
args={x['name']:x['argv'][15:] for x in callsite_receipts}
def compile_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(prior_work),str(work)).replace(str(callsite_root),str(run)) for x in a]+[rel]
command('route-entry-lint',compile_args('route-entry-lint'),120)
shutil.rmtree(checked(work,'emitted'))
command('route-entry-compile',compile_args('route-entry-compile'),180)
baseline=load(safe(callsite_root,'callsite-compiled.json'));compiled=inventory(work,'stage_inventory')
changed={k for k in baseline.keys()&compiled.keys() if baseline[k]!=compiled[k]}
added=set(compiled)-set(baseline)
need(len(baseline)==21964 and len(compiled)==21966 and not changed and not set(baseline)-set(compiled) and added=={rel,'emitted/common/httpKubernetesClientMigrationCandidate.js'},'unexpected compiled candidate delta; reuse forbidden')
write('callsite-compiled-delta.json',{'changed':[],'added':sorted(added),'removed':[],'entries':len(compiled)})
write('callsite-compiled.json',compiled);compiled_sha=sha(canonical(compiled));del compiled,baseline
def verify_candidate():
    observed=inventory(work,'stage_inventory');need(sha(canonical(observed))==compiled_sha and not ns['temp_inventory'](tmp),'candidate or tmp changed')

# Validate the actual generated SDK requests and the corresponding real wire events independently.
from urllib.parse import urlsplit,parse_qsl
def sdk_callsite():
    stdout=command('sdk-callsite-tests',[node,run/'sdk-callsite-probe.mjs',run/'sdk-callsite-events.jsonl'],600,True)
    report=json.loads(stdout);write('sdk-callsite-observations.json',report)
    contracts=load(safe(sdk_root,'sdk-contract-observations.json'))
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['contracts']==contracts and report['sdkSendCalls']==0,'SDK contract rerun differs')
    rows=report['rows'];events=[json.loads(l) for l in (run/'sdk-callsite-events.jsonl').read_bytes().splitlines()]
    normal=contracts['rows'];by_label={r['label']:r for r in normal}
    deletes=['deployment-delete','kubeflow.org/v1/tfjobs/delete-collection']
    modes=['status-401','status-503','status-204','cancel']
    cleanup=[x['label'] for x in normal if x['label'].endswith('/delete-collection')]
    need(len(cleanup)==9,'cleanup contract coverage differs')
    labels=[r+'/'+op+'/'+mode for r in route_names for op,mode in [(x['label'],'normal') for x in normal]+[(x,'experiment-cleanup') for x in cleanup]+[(x,m) for x in deletes for m in modes]+[(x,m) for x in ('storage-list','deployment-create') for m in ('status-401','status-503')]]
    need(report['qualified']==len(rows)==len(labels)==324 and [r['label'] for r in rows]==labels,'SDK wire qualification differs')
    project(events,rows,'sdk-callsite')
    local_names=['empty-selector', 'missing-exp', 'wrong-exp', 'wrong-app', 'injected-selector', 'extra-selector', 'empty-trial', 'invalid-name', 'invalid-namespace', 'invalid-crd', 'getter-body', 'oversize-body', 'cross-origin', 'cross-namespace', 'wrong-method', 'credential-header', 'proxy-header', 'cookie-header', 'range-header', 'unexpected-query', 'unexpected-body', 'missing-selector', 'duplicate-selector', 'altered-body', 'missing-type', 'delete-non-json', 'delete-duplicate-type', 'delete-nonempty-body', 'get-content-type', 'delete-authorization']
    local=report['local'];need(local==[{'label':label,'builds':int(i>=12),'sends':0,'qualified':True} for i,label in enumerate(local_names)],'pre-dispatch guard controls differ')
    need(report['headerControls']==[{'label':label,'builds':1,'sends':1,'qualified':True} for label in ('delete-json-metadata','delete-no-type','collection-json-metadata')],'DELETE context compatibility controls differ')
    migration_names=[g+'/'+v+'/'+p+'/metadata' for g,v,p in sdk_crds]+['invalid-operator','invalid-version','invalid-framework-namespace','general-namespace','crd-namespace','namespace-inflight-snapshot','cross-experiment-rejected']
    need(report['migration']==[{'label':label,'qualified':True} for label in migration_names],'class/factory local controls differ')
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
        expected_query=by_label[op]['query'].copy()
        if op.endswith('/delete-collection'):expected_query['labelSelector']='app=nni,expId=fixture-exp'+('' if mode=='experiment-cleanup' else ',trialId=one')
        need(row['label']==route+'/'+op+'/'+mode and row['method']==method and not p.scheme and not p.netloc and not p.fragment and p.path==by_label[op]['path'] and len(query)==len(expected_query) and dict(query)==expected_query,'SDK route differs '+row['label'])
        sem=sha(json.dumps(bodies[op],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()) if method=='POST' else None
        size=row['expectedBytes'];body_hash=row['expectedHash']
        need((0<size<=8*1024*1024 if method=='POST' else size==0 and body_hash==sha(b'')) and re.fullmatch('[0-9a-f]{64}',body_hash) is not None,'request body bounds differ')
        after=row['after'];es=[e for e in events if e['label']==row['label']];ec=collections.Counter(e['type'] for e in es);connects=int(not route.endswith('direct'))
        need(ec['origin']==ec['body-received']==ec['target-connection']==after['requests']==after['received']==after['targets']==1 and ec['connect']==ec['proxy-connection']==after['connects']==after['proxies']==connects,'SDK wire dispatch count differs')
        need(ec['attempt']==1 and ec['claim']==after['claims']==0 and after['allowance']==2 and ec['warning']==after['warnings']==int(route.startswith('scoped-')),'SDK additional claim/warning differs')
        status=int(mode[7:]) if mode.startswith('status-') else 201 if method=='POST' else 200
        need(row['status']==status,'SDK expected status differs')
        reserve={'exchanges':1,'azureBytes':0,'kubeRequestBytes':size,'kubeResponseBytes':256}
        need(ec['migration-binding']==1,'migration binding projection missing')
        binding=next(e for e in es if e['type']=='migration-binding')
        projection={k:v for k,v in binding.items() if k not in ('label','type','ms')}
        if op.count('/')==3:
            group,version,plural,_=op.split('/');need(projection=={'family':'crd','namespace':'nni-test','version':version,'kind':{'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[plural],'container':{'tfjobs':'tensorflow','pytorchjobs':'pytorch','frameworks':'framework'}[plural]},'migration CRD metadata differs')
        else:need(projection=={'family':'general','namespace':'nni-test'},'migration general namespace differs')
        need(ec['sdk-context']==1,'SDK context projection count differs')
        header=next(e for e in es if e['type']=='sdk-context')
        need(header['contentTypePresent']==header['jsonContentType']==(method!='GET') and header['bodyless']==(method!='POST'),'SDK context header/body differs')
        for e in es:
            if e['type']=='attempt':
                need(e['path']==row['requestPath'] and e['method']==method and e['bytes']==size and e['bodyHash']==body_hash and e['bodySemanticHash']==sem and e['state']['gate']=={'reserved':empty,'waiting':0},'SDK dispatch preparation differs')
            if e['type'] in ('origin','body-received','connect'):
                need(e['valid'] and e['state']['gate']['reserved']==reserve and e['state']['allowance']==2,'SDK lease/wire differs')
                if e['type']=='origin':need(e['method']==method and e['path']==row['requestPath'] and e['status']==status,'SDK origin projection differs')
                if e['type']=='body-received':need(e['bytes']==size and e['bodyHash']==body_hash and e['bodySemanticHash']==sem,'SDK actual body projection differs')
        order=[e['type'] for e in es];need(order.index('sdk-context')<order.index('migration-binding')<order.index('attempt')<order.index('origin')<order.index('body-received')<order.index('final-settled')<order.index('before-cleanup'),'SDK operation order differs')
        expected={'status-204':'invalid-json','invalid-json':'invalid-json','cancel':'cancelled','reset':'operation-failed','gzip-denied':'operation-failed'}.get(mode)
        final=row['final']
        if expected:need(not final['ok'] and final['error']['name']=='HttpOperationFailure' and final['error']['primary']==expected and final['error']['failedOwners']==0,'SDK terminal failure differs '+row['label'])
        else:
            body=({'items':[{'provisioner':'unsupported','metadata':{'name':'wrong'}},{'provisioner':'microk8s.io/hostpath','metadata':{'name':'fixture-storage'}}]} if op=='storage-list' else {'metadata':{'uid':'fixture-uid'}} if op=='deployment-create' else {'metadata':{'name':'nni-job'},'status':{'phase':'Running'}} if op.endswith('/get') else {'ok':True})
            need(final=={'ok':True,'value':{'statusCode':status,'value':body}},'SDK completed response differs '+row['label'])
        wrapper=row['wrapper'];need(row['builds']==row['dispatches']==1 and ec['wrapper-result']==1,'wrapper dispatch count differs')
        wr=next(e for e in es if e['type']=='wrapper-result');need(wr['wrapper']==wrapper and wr['builds']==wr['dispatches']==1 and order.index('body-received')<order.index('wrapper-result')<order.index('final-settled'),'wrapper journal projection differs')
        if expected:need(wrapper==final,'wrapper swallowed transport failure')
        elif 200<=status<300:
            value='fixture-storage' if op=='storage-list' else 'fixture-uid' if op=='deployment-create' else body if op.endswith('/get') else True
            need(wrapper=={'ok':True,'value':value},'wrapper result semantics differ '+row['label'])
        else:need(wrapper=={'ok':False,'error':{'name':'Error','primary':None,'code':None,'failedOwners':None}},'wrapper HTTP error mapping differs')
        need(ec['abort']==int(mode=='cancel') and ec['reset']==int(mode=='reset'),'SDK fault injection differs')
        need(after['gate']=={'reserved':empty,'waiting':0} and after['peers']==0 and all(o['pending']==0 and (route.endswith('direct') or o['allClosed']) for o in after['owners']),'SDK final ownership differs')
    for raw in (stdout,(run/'sdk-callsite-events.jsonl').read_bytes()):
        need(not any(x in raw for x in (b'fixture-sdk-api-token',b'synthetic-secret')),'SDK credential material in runtime evidence')
    need(not (run/'sdk-callsite-tests.stderr').read_bytes(),'SDK wire stderr nonempty')
    return {'qualified':324,'local_qualified':16,'repeated_wrapper_local':33,'events':len(events),'journal_sha256':digest(run/'sdk-callsite-events.jsonl'),'probe_sha256':digest(run/'sdk-callsite-probe.mjs'),'repeated_sdk_local':39}
command('sdk-callsite-syntax',[node,'--check',run/'sdk-callsite-probe.mjs'],30)
callsite_result=sdk_callsite();write('sdk-callsite-summary.json',callsite_result)
verify_candidate()
print('NNI wrapper wire and guard screen PASS; full preservation follows',flush=True)
physical_all('before');historical('before')
verify_candidate();write('callsite-end.json',inventory(work,'stage_inventory'));write('callsite-tmp-end.json',ns['temp_inventory'](tmp))
physical_all('after');historical('after');verify_original('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'isolated-nni-class-factory-migration','new_runtime_observations':324,'new_local_controls':16,'new_runtime_outcomes':0,'callsite':callsite_result,'conditional_verified_reuses':1944,'fresh_repeated_wrapper_local':33,'fresh_repeated_sdk_local':39,'candidate_identities':identities,'physical_comparisons_per_phase':178,'failed_r1_manifest':CALLSITE_R1_MAN,'limits':['Isolated NNI class/factory migration candidate preserves methods, namespace and schema-derived metadata via mandatory injected trusted binding. Actual SDK request factory and loopback wire tested; no production training-service call-site changes, native SDK send/authenticator, live cluster, deployment configuration or credential bootstrap/persistence proof. StorageClass v1 only; strict JSON remains, empty 204 terminal. Explicit app and experiment selector scope; RBAC and caller trust remain deployment obligations. GET single dispatch in this batch; actual retry/replay policy attachment remains open. Azure ETag and remaining classification/publication gates retained.']})
print('NNI callsite batch COMPLETE; independent review pending',flush=True)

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
    printf 'NNI callsite batch INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'NNI callsite batch COMPLETE; independent review pending.\n'
