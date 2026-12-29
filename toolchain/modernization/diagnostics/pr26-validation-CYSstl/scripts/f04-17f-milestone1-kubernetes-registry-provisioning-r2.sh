#!/usr/bin/env bash
# Milestone 1: registry provisioning fixture correction; reuse exact R1 passing groups.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-milestone1-kubernetes-registry-provisioning-r2.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/milestone1-kubernetes-registry-provisioning-r2-XXXXXX")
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
MIGRATION_DOCS='c7f80d534143bdab5277ad1f2a4492c67398ad2b'
DEPLOYMENT_R1_DOCS='393ba32662006a0a99855c84221f5d916aff7829'
DEPLOYMENT_R1='step-d2a9b3d2b4b2a-deployment-binding-batch-tZlIxK'
DEPLOYMENT_R1_ZIP='b8fd95a277520c5656bbe316cee46f589a24d161cd4e4c55355497b0cedccbd4'
DEPLOYMENT_R1_MAN='559922f102f066f6cd9c2fae6a636edcec2e8b86c01932f5620442a0961de0b1'
DEPLOYMENT_R1_DRIVER='ac9bb5cc9caa3040e8278ab6246ea25815780a8982f3effe61dcb01d01c2f8cb'
DEPLOYMENT_DOCS='8409de16685a6a4e98da5eefddf5cdbdbdf40976'
DEPLOYMENT_RUN='step-d2a9b3d2b4b2a-deployment-binding-batch-r2-HmWQwi'
DEPLOYMENT_ZIP='62243845110d6771d65a45dad2a13efa65f87ac081b207bc8abca12c8c036cb7'
DEPLOYMENT_MAN='23df9a77b6e2f4745366cb50cdba6c55ac3b2b1957200a72a6d682b8eed4e465'
DEPLOYMENT_DRIVER='ce146352c1cb32473506ef84da56b5af600585911d6306054191527f726b4897'
DEPLOYMENT_CAND='e63bc5be606af35f5b8312b1354a7a528219705e7952ac2f18cb15219896087e'
REUSABLE_R1_DOCS='2d7b0f40ef60178cb332a39fc5a17ae67979f7f2'
REUSABLE_R1='step-d2a9b3d2b4b2b1-reusable-binding-batch-ph4zmn'
REUSABLE_R1_ZIP='63cc6aef6476d71ced7307c95c4ce2acca1017367421b7e448fdd25872a77014'
REUSABLE_R1_MAN='9c6aa3e5f881594e94fbc2484ba2f875d5fbc7ce5781c9af7c8f8368ea775ee4'
REUSABLE_R1_DRIVER='390d2e015b384eb5d0321541704c886bee9c35306cd34d0ed791357fb47d1ac4'
REUSABLE_R2_DOCS='8269daf94e1313e1aed8afb986b6960e934ffe3b'
REUSABLE_R2='step-d2a9b3d2b4b2b1-reusable-binding-batch-r2-33rtrG'
REUSABLE_R2_ZIP='7d9cc9018fc0b929219043df88de497d1ae20e54ee92757e3f0a1df3ec20f2a7'
REUSABLE_R2_MAN='de3bfa75e2b48c95000dc055df8c1fe6f8fa4e61baec57245fcce2e772e03f9f'
REUSABLE_R2_DRIVER='cdd217a693404fc1996f5e408da0f5a5af8be356144b2fdc750e1cb92d6f7d16'
REUSABLE_R2_CAND='05a2fe17036793c2ba643b01ad2d5f3736c1f839828d0e4d7d4fbcf26a202f3b'
REUSABLE_R3_DOCS='aa09f10437ed73dcb13d1928294c700c18f10cba'
REUSABLE_R3='step-d2a9b3d2b4b2b1-reusable-binding-batch-r3-iNM548'
REUSABLE_R3_ZIP='af6e14073dbb5add9dcea2f9f558fd83066a7b6c94ad9650f261d0c0e044316f'
REUSABLE_R3_MAN='3c25d29d79e27b3d41a8042e48ed1cac725b5488f80a6dfae22755a00f57f431'
REUSABLE_R3_DRIVER='28666db5205245ee2aeb60dda3ae49193fc94911c6dd2b517e9f6350181c21f8'
REUSABLE_R3_CAND=REUSABLE_R2_CAND
CALLER_DOCS='135ee64c9188c5c7c389d0a7d366257b5454eea4'
CALLER_RUN='step-d2a9b3d2b4b2b2a-training-caller-batch-fA9sol'
CALLER_ZIP='2b0f91494d4fe8da4c61a1c8d420b8f74c01778d776f651249f010fba76285e1'
CALLER_MAN='7deef979f5c2c5a89be3f571cef715dd6f044a0edf4d8e37f784bed07c5b5d4b'
CALLER_DRIVER='2ebbd3145f6687cd641479319cdf878704d3282482c3857b79e7e552a59cd6ff'
CALLER_FIXTURE='25bbb82b9c276d28ae3bf60f47289b0d6849c43e09911c7c07e11bc6cb642d7c'
MIGRATION_RUN='step-d2a9b3d2b4b1-nni-class-factory-batch-2z9dHK'
MIGRATION_ZIP='54fc1853cff1434aad567909bc574e5d083c90e429fc1f2104e2ab5f9ebedd8f'
MIGRATION_MAN='ed4134b0477cd3d5cb8bea950a3a732c17de7c31ed9465a09bb8f3394bc912b8'
MIGRATION_DRIVER='babac042664fe7b08e1e4b0149d8ad1a8fe8ca68ba8e7be4acfdd6fdd7ebe280'
MIGRATION_CAND='de789f34233cc75a9606de482d8d778a5ae7d9704c69a59912d5962a3d7e9a12'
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

migration_root=checked(root,MIGRATION_RUN)
migration_entries=pinned_manifest(migration_root,'runtime-evidence.sha256',MIGRATION_MAN,66)
need(migration_entries['driver.sh']==MIGRATION_DRIVER and migration_entries['callsite-compiled.json']==migration_entries['callsite-end.json']==MIGRATION_CAND,'accepted migration identities differ')

deployment_root=checked(root,DEPLOYMENT_RUN)
deployment_entries=pinned_manifest(deployment_root,'runtime-evidence.sha256',DEPLOYMENT_MAN,76)
need(deployment_entries['driver.sh']==DEPLOYMENT_DRIVER and deployment_entries['callsite-compiled.json']==deployment_entries['callsite-end.json']==DEPLOYMENT_CAND,'accepted deployment identities differ')
deployment_r1_root=checked(root,DEPLOYMENT_R1)
deployment_r1_entries=pinned_manifest(deployment_r1_root,'runtime-evidence.sha256',DEPLOYMENT_R1_MAN,44)
need(deployment_r1_entries['driver.sh']==DEPLOYMENT_R1_DRIVER and all(n not in deployment_r1_entries for n in ('callsite-compiled.json','callsite-end.json','summary.json','memory-after.json')),'failed deployment R1 identities differ')

reusable_r1_root=checked(root,REUSABLE_R1)
reusable_r1_entries=pinned_manifest(reusable_r1_root,'runtime-evidence.sha256',REUSABLE_R1_MAN,45)
need(reusable_r1_entries['driver.sh']==REUSABLE_R1_DRIVER and all(n not in reusable_r1_entries for n in ('callsite-compiled.json','callsite-end.json','summary.json','memory-after.json')),'failed reusable R1 identities differ')
need(reusable_r1_entries['deployment-httpKubernetesReusableBindingCandidate.ts']=='a4868c03874a2eb5bd8d45c0c11967162a3d7953acf874386b7f58c07d47f25d','failed reusable R1 source identity differs')

reusable_r2_root=checked(root,REUSABLE_R2)
reusable_r2_entries=pinned_manifest(reusable_r2_root,'runtime-evidence.sha256',REUSABLE_R2_MAN,61)
need(reusable_r2_entries['driver.sh']==REUSABLE_R2_DRIVER and reusable_r2_entries['callsite-compiled.json']==REUSABLE_R2_CAND and all(n not in reusable_r2_entries for n in ('callsite-end.json','summary.json','memory-after.json')),'failed reusable R2 identities differ')
need(reusable_r2_entries['sdk-multi-probe.mjs']=='5bb0454ef5127c619d2cfc80946438694a83e3087d123ea06c66269126d52be5' and reusable_r2_entries['sdk-multi-events.jsonl']=='8c1656b21b5a94407e08d5710c4056e86df06b281982517f8504dfd64d3a3ab0','failed reusable R2 runtime identities differ')

reusable_r3_root=checked(root,REUSABLE_R3)
reusable_r3_entries=pinned_manifest(reusable_r3_root,'runtime-evidence.sha256',REUSABLE_R3_MAN,84)
need(reusable_r3_entries['driver.sh']==REUSABLE_R3_DRIVER and reusable_r3_entries['callsite-compiled.json']==reusable_r3_entries['callsite-end.json']==REUSABLE_R3_CAND,'accepted reusable R3 identities differ')
need(reusable_r3_entries['sdk-multi-events.jsonl']=='c7933a7cab5b8247c66a33f03ff75a29167e1c816270615334bd66f7fb2fd011','accepted reusable R3 journal differs')

caller_root=checked(root,CALLER_RUN)
caller_entries=pinned_manifest(caller_root,'runtime-evidence.sha256',CALLER_MAN,112)
need(caller_entries['driver.sh']==CALLER_DRIVER and caller_entries['callsite-compiled.json']==caller_entries['callsite-end.json']==REUSABLE_R3_CAND and caller_entries['caller-inventory-before.json']==caller_entries['caller-inventory-after.json']==CALLER_FIXTURE,'accepted caller identities differ')
need(caller_entries['sdk-caller-events.jsonl']=='c286339f6e9f6fa562be1f41706ba168dae9a85475b31096424b7af2724def2f' and caller_entries['sdk-caller-probe.mjs']=='f4b6fac3187874c987249989300f1a3eaf925a736aa0219feaaec4f8fc3ab137','accepted caller runtime identities differ')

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
    need(safe(migration_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted migration controller differs')
    check_artifacts(migration_root,migration_entries,{'runtime-evidence.sha256':MIGRATION_MAN})
    write('accepted-migration-'+label+'.json',{'manifest_sha256':MIGRATION_MAN,'artifacts':66,'archive':optional_zip(MIGRATION_RUN+'.zip',MIGRATION_ZIP),'compiled_sha256':MIGRATION_CAND})
    need(safe(deployment_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted deployment controller differs')
    check_artifacts(deployment_root,deployment_entries,{'runtime-evidence.sha256':DEPLOYMENT_MAN})
    write('accepted-deployment-'+label+'.json',{'manifest_sha256':DEPLOYMENT_MAN,'artifacts':76,'archive':optional_zip(DEPLOYMENT_RUN+'.zip',DEPLOYMENT_ZIP),'compiled_sha256':DEPLOYMENT_CAND})
    need(safe(deployment_r1_root,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n','deployment R1 failed controller differs')
    check_artifacts(deployment_r1_root,deployment_r1_entries,{'runtime-evidence.sha256':DEPLOYMENT_R1_MAN})
    write('failed-deployment-r1-'+label+'.json',{'manifest_sha256':DEPLOYMENT_R1_MAN,'artifacts':44,'archive':optional_zip(DEPLOYMENT_R1+'.zip',DEPLOYMENT_R1_ZIP),'status':'INCOMPLETE_NOT_ACCEPTED','compiled_inventory_available':False})
    need(safe(reusable_r1_root,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n','reusable R1 failed controller differs')
    check_artifacts(reusable_r1_root,reusable_r1_entries,{'runtime-evidence.sha256':REUSABLE_R1_MAN})
    write('failed-reusable-r1-'+label+'.json',{'manifest_sha256':REUSABLE_R1_MAN,'artifacts':45,'archive':optional_zip(REUSABLE_R1+'.zip',REUSABLE_R1_ZIP),'status':'INCOMPLETE_NOT_ACCEPTED','compiled_inventory_available':False})
    need(safe(reusable_r2_root,'test-exits.tsv').read_bytes()==b'controller\t1\ntee\t0\n','reusable R2 failed controller differs')
    check_artifacts(reusable_r2_root,reusable_r2_entries,{'runtime-evidence.sha256':REUSABLE_R2_MAN})
    write('failed-reusable-r2-'+label+'.json',{'manifest_sha256':REUSABLE_R2_MAN,'artifacts':61,'archive':optional_zip(REUSABLE_R2+'.zip',REUSABLE_R2_ZIP),'status':'INCOMPLETE_NOT_ACCEPTED','compiled_sha256':REUSABLE_R2_CAND})
    need(safe(reusable_r3_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted reusable R3 controller differs')
    check_artifacts(reusable_r3_root,reusable_r3_entries,{'runtime-evidence.sha256':REUSABLE_R3_MAN})
    write('accepted-reusable-r3-'+label+'.json',{'manifest_sha256':REUSABLE_R3_MAN,'artifacts':84,'archive':optional_zip(REUSABLE_R3+'.zip',REUSABLE_R3_ZIP),'compiled_sha256':REUSABLE_R3_CAND})
    need(safe(caller_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted caller controller differs')
    check_artifacts(caller_root,caller_entries,{'runtime-evidence.sha256':CALLER_MAN})
    write('accepted-caller-'+label+'.json',{'manifest_sha256':CALLER_MAN,'artifacts':112,'archive':optional_zip(CALLER_RUN+'.zip',CALLER_ZIP),'fixture_sha256':CALLER_FIXTURE})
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
    need(gs('rev-parse',MIGRATION_DOCS+'^')==CALLSITE_DOCS and set(gs('diff','--name-only',CALLSITE_DOCS,MIGRATION_DOCS).splitlines())==ns['docs'],'accepted migration documentation scope differs')
    need(gs('rev-parse',DEPLOYMENT_R1_DOCS+'^')==MIGRATION_DOCS and set(gs('diff','--name-only',MIGRATION_DOCS,DEPLOYMENT_R1_DOCS).splitlines())==ns['docs'],'failed deployment R1 documentation scope differs')
    need(gs('rev-parse',DEPLOYMENT_DOCS+'^')==DEPLOYMENT_R1_DOCS and set(gs('diff','--name-only',DEPLOYMENT_R1_DOCS,DEPLOYMENT_DOCS).splitlines())==ns['docs'],'accepted deployment documentation scope differs')
    need(gs('rev-parse',REUSABLE_R1_DOCS+'^')==DEPLOYMENT_DOCS and set(gs('diff','--name-only',DEPLOYMENT_DOCS,REUSABLE_R1_DOCS).splitlines())==ns['docs'],'failed reusable R1 documentation scope differs')
    need(gs('rev-parse',REUSABLE_R2_DOCS+'^')==REUSABLE_R1_DOCS and set(gs('diff','--name-only',REUSABLE_R1_DOCS,REUSABLE_R2_DOCS).splitlines())==ns['docs'],'failed reusable R2 documentation scope differs')
    need(gs('rev-parse',REUSABLE_R3_DOCS+'^')==REUSABLE_R2_DOCS and set(gs('diff','--name-only',REUSABLE_R2_DOCS,REUSABLE_R3_DOCS).splitlines())==ns['docs'],'accepted reusable R3 documentation scope differs')
    need(gs('rev-parse',CALLER_DOCS+'^')==REUSABLE_R3_DOCS and set(gs('diff','--name-only',REUSABLE_R3_DOCS,CALLER_DOCS).splitlines())==ns['docs'],'accepted caller documentation scope differs')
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
# Independently revalidate the accepted migration baseline before reuse.
migration_source=safe(migration_root,'driver.sh').read_text();need(sha(migration_source.encode())==MIGRATION_DRIVER,'migration source differs')
migration_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",migration_source,re.M|re.S);need(len(migration_blocks)==2,'migration controller count differs')
migration_tree=ast.parse(migration_blocks[0]);migration_receipts=[json.loads(l) for l in safe(migration_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(migration_receipts)==len({r['name'] for r in migration_receipts})==4 and all(r['exit']==0 for r in migration_receipts),'migration receipts differ')
for r in migration_receipts:
    for stream in ('stdout','stderr'):need(migration_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'migration output differs')
    network=load(safe(migration_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'migration namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in migration_entries:
        a=load(safe(migration_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'migration active namespace differs')
def archived_migration_command(label,*args):
    need(label=='sdk-callsite-tests','unexpected archived command');return safe(migration_root,label+'.stdout').read_bytes()
def archived_migration_write(name,value):need(value==load(safe(migration_root,name)),'migration report projection differs')
from urllib.parse import urlsplit,parse_qsl
migration_scope={**globals(),'run':migration_root,'command':archived_migration_command,'write':archived_migration_write}
exec(compile_nodes([next(n for n in migration_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),migration_scope)
accepted_migration=migration_scope['sdk_callsite']();need(accepted_migration==load(safe(migration_root,'sdk-callsite-summary.json')) and accepted_migration['qualified']==324 and accepted_migration['local_qualified']==16 and accepted_migration['events']==6222,'migration qualification differs')
write('accepted-migration-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':MIGRATION_MAN,'compiled_sha256':MIGRATION_CAND,'report':accepted_migration})
# One inventory at a time; hash canonical serialization, compare exact pinned original bytes.
# Write full observed inventory only on mismatch, with a durable receipt per comparison.
deployment_source=safe(deployment_root,'driver.sh').read_text();need(sha(deployment_source.encode())==DEPLOYMENT_DRIVER,'deployment source differs')
deployment_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",deployment_source,re.M|re.S);need(len(deployment_blocks)==2,'deployment controller count differs')
deployment_tree=ast.parse(deployment_blocks[0]);deployment_receipts=[json.loads(l) for l in safe(deployment_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(deployment_receipts)==len({r['name'] for r in deployment_receipts})==4 and all(r['exit']==0 for r in deployment_receipts),'deployment receipts differ')
for r in deployment_receipts:
    for stream in ('stdout','stderr'):need(deployment_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'deployment output differs')
    network=load(safe(deployment_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'deployment namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in deployment_entries:
        a=load(safe(deployment_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'deployment active namespace differs')
def archived_deployment_command(label,*args):
    need(label=='sdk-callsite-tests','unexpected archived deployment command');return safe(deployment_root,label+'.stdout').read_bytes()
def archived_deployment_write(name,value):need(value==load(safe(deployment_root,name)),'deployment report projection differs')
from urllib.parse import urlsplit,parse_qsl
deployment_scope={**globals(),'run':deployment_root,'command':archived_deployment_command,'write':archived_deployment_write}
exec(compile_nodes([next(n for n in deployment_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),deployment_scope)
accepted_deployment=deployment_scope['sdk_callsite']();need(accepted_deployment==load(safe(deployment_root,'sdk-callsite-summary.json')) and accepted_deployment['qualified']==342 and accepted_deployment['local_qualified']==26 and accepted_deployment['repeated_migration_local']==16 and accepted_deployment['repeated_wrapper_local']==33 and accepted_deployment['repeated_sdk_local']==39,'deployment baseline qualification differs')
write('accepted-deployment-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':DEPLOYMENT_MAN,'compiled_sha256':DEPLOYMENT_CAND,'report':accepted_deployment})
print('Accepted deployment runtime baseline PASS',flush=True)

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

# R1 stopped before compiling, so no pinned end-stage inventory exists. Preserve the
# live incomplete scratch exactly across R2; do not treat it as accepted evidence.
def failed_deployment_scratch(label):
    partial=checked(deployment_r1_root,'scratch/nni-deployment-binding-candidate')
    partial_tmp=checked(deployment_r1_root,'scratch/tmp')
    for row in load(safe(deployment_r1_root,'callsite-candidate-identities.json')):
        rel=row['path'].removeprefix('ts/nni_manager/')
        need(row['path']=='ts/nni_manager/'+rel and digest(safe(partial,rel))==row['sha256']==deployment_r1_entries[row['archive']],'failed deployment R1 source copy differs '+rel)
    observed=[]
    for name,p,kind in (('candidate',partial,'stage_inventory'),('tmp',partial_tmp,'temp_inventory')):
        data=inventory(p,kind);observed.append({'name':name,'entries':len(data),'sha256':sha(canonical(data))});del data
    row={'status':'INCOMPLETE_LIVE_PRESERVATION_ONLY','inventories':observed}
    need(row==load(safe(deployment_root,'failed-deployment-r1-scratch-before.json'))==load(safe(deployment_root,'failed-deployment-r1-scratch-after.json')),'failed R1 live scratch differs from accepted R2 preservation receipt')
    write('failed-deployment-r1-scratch-'+label+'.json',row)
    if label=='after':need(row==load(safe(run,'failed-deployment-r1-scratch-before.json')),'failed deployment R1 live scratch changed')
failed_deployment_scratch('before')

# R1 stopped at lint. Preserve its live partial scratch without crediting it as a
# historical compiled baseline. The archived source is pinned by its manifest.
def failed_reusable_scratch(label):
    partial=checked(reusable_r1_root,'scratch/nni-reusable-binding-candidate')
    partial_tmp=checked(reusable_r1_root,'scratch/tmp')
    rows=load(safe(reusable_r1_root,'callsite-candidate-identities.json'))
    need(len(rows)==1 and rows[0]['path']=='ts/nni_manager/common/httpKubernetesReusableBindingCandidate.ts' and rows[0]['archive']=='deployment-httpKubernetesReusableBindingCandidate.ts','failed reusable R1 source inventory differs')
    row=rows[0]
    need(digest(safe(partial,'common/httpKubernetesReusableBindingCandidate.ts'))==row['sha256']==reusable_r1_entries[row['archive']],'failed reusable R1 source copy differs')
    observed=[]
    for name,p,kind in (('candidate',partial,'stage_inventory'),('tmp',partial_tmp,'temp_inventory')):
        data=inventory(p,kind);observed.append({'name':name,'entries':len(data),'sha256':sha(canonical(data))});del data
    receipt={'status':'INCOMPLETE_LIVE_PRESERVATION_ONLY','inventories':observed}
    need(receipt==load(safe(reusable_r2_root,'failed-reusable-r1-scratch-before.json')),'failed reusable R1 scratch differs from R2 receipt')
    write('failed-reusable-r1-scratch-'+label+'.json',receipt)
    if label=='after':need(receipt==load(safe(run,'failed-reusable-r1-scratch-before.json')),'failed reusable R1 live scratch changed')
failed_reusable_scratch('before')

# R2 reached compile/runtime but not the final preservation traversal.
# Pin the compiled inventory; preserve its unpinned tmp as live incomplete evidence.
def failed_reusable_r2_scratch(label):
    partial=checked(reusable_r2_root,'scratch/nni-reusable-binding-candidate')
    data=inventory(partial,'stage_inventory')
    need(len(data)==21984 and sha(canonical(data))==REUSABLE_R2_CAND,'failed reusable R2 compiled inventory differs')
    del data
    temp=inventory(checked(reusable_r2_root,'scratch/tmp'),'temp_inventory')
    receipt={'status':'INCOMPLETE_NOT_ACCEPTED','compiled_sha256':REUSABLE_R2_CAND,'compiled_entries':21984,'tmp_entries':len(temp),'tmp_sha256':sha(canonical(temp))}
    need(receipt==load(safe(reusable_r3_root,'failed-reusable-r2-scratch-before.json')),'failed reusable R2 scratch differs from accepted R3 receipt')
    write('failed-reusable-r2-scratch-'+label+'.json',receipt)
    if label=='after':need(receipt==load(safe(run,'failed-reusable-r2-scratch-before.json')),'failed reusable R2 live scratch changed')
failed_reusable_r2_scratch('before')

def physical(path,kind,baseline,label):
    data=inventory(path,kind);actual=sha(canonical(data));wanted=caller_entries[baseline.removeprefix('accepted-caller/')] if baseline.startswith('accepted-caller/') else reusable_r3_entries[baseline.removeprefix('accepted-reusable/')] if baseline.startswith('accepted-reusable/') else deployment_entries[baseline.removeprefix('accepted-deployment/')] if baseline.startswith('accepted-deployment/') else migration_entries[baseline.removeprefix('accepted-migration/')] if baseline.startswith('accepted-migration/') else callsite_entries[baseline.removeprefix('accepted-callsite/')] if baseline.startswith('accepted-callsite/') else callsite_r1_entries[baseline.removeprefix('failed-callsite-r1/')] if baseline.startswith('failed-callsite-r1/') else methods_entries[baseline.removeprefix('accepted-methods/')] if baseline.startswith('accepted-methods/') else sdk_entries[baseline.removeprefix('accepted-sdk/')] if baseline.startswith('accepted-sdk/') else identity_entries[baseline.removeprefix('accepted-identity/')] if baseline.startswith('accepted-identity/') else mutation_entries[baseline.removeprefix('accepted-mutation/')] if baseline.startswith('accepted-mutation/') else oidc_entries[baseline.removeprefix('accepted-oidc/')] if baseline.startswith('accepted-oidc/') else decoded_entries[baseline.removeprefix('accepted-decoded/')] if baseline.startswith('accepted-decoded/') else original[baseline];match=actual==wanted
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
PLAN += [['accepted-migration/callsite-compiled.json','stage_inventory','root',MIGRATION_RUN+'/scratch/nni-class-factory-candidate'],['accepted-migration/callsite-tmp-end.json','temp_inventory','root',MIGRATION_RUN+'/scratch/tmp']]
PLAN += [['accepted-deployment/callsite-compiled.json','stage_inventory','root',DEPLOYMENT_RUN+'/scratch/nni-deployment-binding-candidate'],['accepted-deployment/callsite-tmp-end.json','temp_inventory','root',DEPLOYMENT_RUN+'/scratch/tmp']]
PLAN += [['accepted-reusable/callsite-compiled.json','stage_inventory','root',REUSABLE_R3+'/scratch/nni-reusable-binding-candidate'],['accepted-reusable/callsite-tmp-end.json','temp_inventory','root',REUSABLE_R3+'/scratch/tmp']]
PLAN += [['accepted-caller/callsite-compiled.json','stage_inventory','root',CALLER_RUN+'/scratch/nni-reusable-binding-candidate'],['accepted-caller/callsite-tmp-end.json','temp_inventory','root',CALLER_RUN+'/scratch/tmp'],['accepted-caller/caller-inventory-after.json','stage_inventory','root',CALLER_RUN+'/scratch/nni-caller-fixture']]
need(len(PLAN)==187 and len({(x[2],x[3]) for x in PLAN})==187,'physical plan coverage differs')
# First verify R3 compiled candidate and tmp before using it. One disposable isolated copy only.
prior_work=checked(deployment_root,'scratch/nni-deployment-binding-candidate');prior_tmp=checked(deployment_root,'scratch/tmp')
need(original['outbound-post-compiled.json']==original['outbound-post-end.json']==CAND,'R3 compiled/end identity differs')
need(physical(prior_work,'stage_inventory','accepted-deployment/callsite-compiled.json','accepted-source-before')==21982,'decoded candidate entry count differs')
need(physical(prior_tmp,'temp_inventory','accepted-deployment/callsite-tmp-end.json','accepted-source-tmp-before')==0,'decoded tmp nonempty')
def memory(label):
    info={k:int(v.split()[0]) for k,v in (l.split(':',1) for l in Path('/proc/meminfo').read_text().splitlines()) if k in ('MemTotal','MemAvailable','SwapTotal','SwapFree')}
    vm={k:int(v) for k,v in (l.split() for l in Path('/proc/vmstat').read_text().splitlines()) if k=='oom_kill'}
    need(set(vm)=={'oom_kill'},'kernel OOM counter unavailable')
    row={'meminfo_kib':info,'vmstat':vm};write('memory-'+label+'.json',row);return row
mem=memory('before');need(mem['meminfo_kib']['MemAvailable']>=2*1024*1024 and mem['meminfo_kib']['SwapFree']>=1024*1024,'insufficient available RAM/swap; close other WSL workloads')
scratch=run/'scratch';scratch.mkdir();work=scratch/'nni-reusable-binding-candidate';home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir()
shutil.copytree(prior_work,work,symlinks=True,copy_function=shutil.copy2)
need(physical(work,'stage_inventory','accepted-deployment/callsite-compiled.json','candidate-copy-before')==21982,'OIDC copy differs')
# All candidate symlinks must stay within the isolated copy.
for parent,dirs,files in os.walk(work,followlinks=False,onerror=failwalk):
    for n in dirs+files:
        p=Path(parent)/n
        if p.is_symlink():need(not Path(os.readlink(p)).is_absolute() and p.resolve(strict=True).is_relative_to(work),'provider copy symlink escapes '+str(p))
env=load(safe(deployment_root,'candidate-environment.json'));env={k:v.replace(str(deployment_root),str(run)) for k,v in env.items()};need(env['HOME']==str(home) and env['TMPDIR']==str(tmp) and env['PATH']==str(node.parent)+':/usr/bin:/bin','isolated env differs')
for n in ('user.npmrc','global.npmrc'):(scratch/n).touch(exist_ok=False)
write('candidate-environment.json',env)
namespace=safe(methods_root,'namespace-controller.py').read_text()
mark=",'sdk-wire-tests-namespace.json')";need(namespace.count(mark)==1,'namespace loopback allowlist differs')
namespace=namespace.replace(mark,",'sdk-wire-tests-namespace.json','sdk-callsite-tests-namespace.json','sdk-multi-tests-namespace.json','sdk-caller-tests-namespace.json','integration-tests-namespace.json','application-tests-namespace.json','provider-tests-namespace.json','oidc-integrated-tests-namespace.json','oidc-compat-tests-namespace.json','registry-tests-namespace.json')")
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
modules={'common/httpKubernetesReusableBindingCandidate.ts': b"// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { AdditionalDispatchBudget, HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';\nimport { createKubernetesDeploymentBinding } from './httpKubernetesDeploymentBindingCandidate';\nimport type { LoadedKubernetesConfig, KubernetesDeploymentScope, KubernetesDeploymentBinding } from './httpKubernetesDeploymentBindingCandidate';\nimport type { KubernetesRequestPlan, KubernetesOwnedRequest } from './httpKubernetesCallsiteCandidate';\nimport type { KubernetesClientBinding } from './httpKubernetesClientMigrationCandidate';\n\nexport interface KubernetesReusableScope extends Omit<KubernetesDeploymentScope, 'budget'> {\n    readonly operationTimeoutMs: number;\n}\nexport interface KubernetesReusableBinding extends KubernetesDeploymentBinding {\n    close(): void;\n    snapshot(): { active: number; closed: boolean };\n}\n\n/** Static selected configuration; independently owned dispatch budgets, shared resource gate.\n * Closing the binding aborts queued and active sends; only the transport can release its lease.\n * No retry or native SDK send. Budget begins at owned send, not at SDK request construction. */\nexport function createKubernetesReusableBinding(config: LoadedKubernetesConfig, scope: KubernetesReusableScope): KubernetesReusableBinding {\n    const current = config.getCurrentContext();\n    const contexts = config.getContexts().filter(c => c.name === current);\n    const cluster = config.getCurrentCluster(), user = config.getCurrentUser();\n    if (!cluster || !user || contexts.length !== 1) { throw new HttpBudgetError('invalid'); }\n    const c = Object.freeze({ ...cluster }), u = Object.freeze({ ...user }), ctx = Object.freeze({ ...contexts[0] });\n    const selected: LoadedKubernetesConfig = {\n        getCurrentContext: () => current, getCurrentCluster: () => c, getCurrentUser: () => u, getContexts: () => [ctx]\n    };\n    const settings = Object.freeze({ ...scope, environment: Object.freeze({ ...scope.environment }) });\n    const controller = new AbortController();\n    const newBudget = (): HttpOperationBudget => new HttpOperationBudget(settings.operationTimeoutMs, new AdditionalDispatchBudget(0), controller.signal);\n    const preflight = newBudget();\n    let validated: KubernetesDeploymentBinding;\n    try {\n        // Preflight constructs factories but never dispatches. Actual scoped sends retain their warning.\n        validated = createKubernetesDeploymentBinding(selected, { ...settings, budget: preflight, warn: () => undefined });\n    } finally { preflight.close(); }\n    let active = 0;\n    const ensureOpen = (): void => { if (controller.signal.aborted) { throw new HttpBudgetError('closed'); } };\n    const binding: KubernetesClientBinding = Object.freeze({\n        origin: validated.binding.origin, app: validated.binding.app, experiment: validated.binding.experiment,\n        build: async (plan: KubernetesRequestPlan) => { ensureOpen(); return validated.binding.build(plan); },\n        send: async (request: KubernetesOwnedRequest) => {\n            ensureOpen();\n            const budget = newBudget();\n            active++;\n            try {\n                const operation = createKubernetesDeploymentBinding(selected, { ...settings, budget });\n                return await operation.binding.send(request);\n            } finally { budget.close(); active--; }\n        }\n    });\n    return Object.freeze({ ...validated, binding, close: (): void => controller.abort(),\n        snapshot: () => ({ active, closed: controller.signal.aborted }) });\n}\n"}
module_pins={'common/httpKubernetesReusableBindingCandidate.ts': '26e64a56552cb84a25c193734e819ebd594db020db42c6b7fecc53f4adb0eb13'}
identities=[]
for rel,raw in modules.items():
    need(absent(work/rel) and sha(raw)==module_pins[rel],'deployment module identity differs '+rel)
    (work/rel).parent.mkdir(parents=True,exist_ok=True);(work/rel).write_bytes(raw)
    archive='deployment-'+Path(rel).name;(run/archive).write_bytes(raw)
    identities.append({'path':'ts/nni_manager/'+rel,'archive':archive,'sha256':sha(raw),'bytes':len(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
write('callsite-candidate-identities.json',identities)
raw=safe(deployment_root,'sdk-callsite-probe.mjs').read_bytes();need(sha(raw)==deployment_entries['sdk-callsite-probe.mjs']=='6411c0d0036a312fbf0dcdabd139b34295a3f529daee2b7c26bc3690f0d907ea','accepted deployment probe differs')
text=raw.decode()
tail='const {createKubernetesReusableBinding}=common(\'httpKubernetesReusableBindingCandidate\');\nasync function waitFor(predicate,label){const end=performance.now()+8000;while(!predicate()){assert(performance.now()<end,label);await delay(10);}}\nconst capture=async p=>{try{return {ok:true,value:await p};}catch(e){return {ok:false,error:{name:e?.name,primary:e?.primary??null,code:e?.code??null,failedOwners:e?.failedOwners??null}};}};\nasync function multiProof(route,group,mode,targetPair,proxyPair,clientPair){\n const label=route+\'/\'+group+\'/\'+mode,scoped=route.startsWith(\'scoped-\'),transport=route.replace(/^scoped-/,\'\'),mtls=group===\'general\'&&mode===\'sequence\';\n const start=performance.now(),event=(type,fields={})=>emit({label,type,ms:performance.now()-start,...fields});\n const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});\n const token=\'fixture-sdk-api-token\',proxyAuth=\'Basic \'+Buffer.from(\'fixture:synthetic-secret\').toString(\'base64\');\n const peers=new Set(),owners=[],jobs=[],expected=[],results=[];let peerSeq=0,originServer,proxy,deployment,requests=0,received=0,connects=0,targets=0,proxies=0,warnings=0,held;\n const track=(socket,role)=>{if(peers.has(socket))return;const peer=++peerSeq;peers.add(socket);event(\'peer-open\',{peer,role});socket.on(\'error\',()=>{});socket.once(\'close\',()=>{peers.delete(socket);event(\'peer-close\',{peer,role});});};\n const state=()=>({gate:gate.snapshot(),active:deployment?.snapshot().active??0,closed:deployment?.snapshot().closed??false,requests,received,connects,targets,proxies,warnings,peers:peers.size,owners:owners.map(f=>f())});\n const storage=wireCases.find(c=>c.label===\'storage-list\');\n const specs=mode===\'sequence\'?wireCases.filter(c=>group===\'general\'?c.family!==\'custom\':c.label.startsWith(group+\'/\')):Array(mode===\'close\'?1:4).fill(storage);\n const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(x=>x===0);\n const respond=(res,e)=>{res.writeHead(e.status,{\'Content-Type\':\'application/json\',...(e.status===503?{\'Retry-After\':\'0\'}:{})});res.end(JSON.stringify(e.response));};\n event(\'start\');\n try{\n  originServer=https.createServer(mtls?{...targetPair,requestCert:true,rejectUnauthorized:true,ca:clientPair.cert}:targetPair,(req,res)=>{\n   const index=requests++,e=expected[index];\n   const valid=!!e&&req.method===e.method&&req.url===e.path&&req.headers.authorization===\'Bearer \'+token&&req.headers[\'proxy-authorization\']===undefined&&req.headers.cookie===undefined&&req.headers.range===undefined&&req.headers[\'transfer-encoding\']===undefined&&req.headers[\'content-type\']===(e.method===\'POST\'?\'application/json\':undefined)&&(e.method===\'POST\'?req.headers[\'content-length\']===String(e.bytes):req.headers[\'content-length\']===undefined||req.headers[\'content-length\']===\'0\')&&(!mtls||(req.socket.authorized&&req.socket.getPeerCertificate().fingerprint256===new crypto.X509Certificate(clientPair.cert).fingerprint256));\n   event(\'origin\',{index,method:req.method,path:req.url,valid,clientCertificate:mtls&&req.socket.authorized===true,state:state()});\n   if(!valid){req.socket.destroy();return;}\n   const chunks=[];req.on(\'error\',()=>{});req.on(\'data\',c=>chunks.push(c));req.once(\'end\',()=>{\n    const body=Buffer.concat(chunks),hash=digest(body);let semantic=null;try{if(e.method===\'POST\')semantic=semanticHash(JSON.parse(body.toString(\'utf8\')));}catch{semantic=\'invalid\';}const ok=body.length===e.bytes&&hash===e.hash&&semantic===e.semantic;received++;event(\'body-received\',{index,bytes:body.length,hash,semantic,valid:ok,state:state()});\n    if(!ok){req.socket.destroy();return;}\n    if(index===0&&mode===\'concurrent\'){held=()=>respond(res,e);return;}\n    if(index===0&&mode===\'close\'){res.writeHead(200,{\'Content-Type\':\'application/json\'});res.write(\'{"items":\');return;}\n    respond(res,e);\n   });\n  });\n  originServer.on(\'connection\',socket=>{targets++;track(socket,\'target\');});\n  const port=await listen(originServer),url=\'https://127.0.0.1:\'+port;\n  let proxyUrl;\n  if(transport!==\'direct\'){\n   proxy=transport===\'https-connect\'?https.createServer({...proxyPair,requestCert:true,rejectUnauthorized:false,ca:clientPair.cert}):http.createServer();\n   proxy.on(\'connection\',socket=>{proxies++;track(socket,\'proxy\');});\n   proxy.on(\'request\',(req,res)=>{event(\'unexpected-proxy-http\');res.writeHead(400);res.end();});\n   proxy.on(\'connect\',(req,down,head)=>{\n    const index=connects++;track(down,\'tunnel-down\');\n    const valid=req.url===\'127.0.0.1:\'+port&&req.headers[\'proxy-authorization\']===proxyAuth&&req.headers.authorization===undefined&&req.headers[\'content-type\']===undefined&&req.headers[\'content-length\']===undefined&&req.headers.cookie===undefined&&!req.socket.getPeerCertificate?.()?.raw;\n    event(\'connect\',{index,valid,clientCertificate:!!req.socket.getPeerCertificate?.()?.raw,state:state()});if(!valid){down.destroy();return;}\n    const up=net.connect(port,\'127.0.0.1\');track(up,\'tunnel-up\');up.once(\'connect\',()=>{if(down.destroyed){up.destroy();return;}down.write(\'HTTP/1.1 200 Connection Established\\r\\n\\r\\n\');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once(\'close\',()=>up.destroy());up.once(\'close\',()=>down.destroy());\n   });\n   proxyUrl=(transport===\'https-connect\'?\'https\':\'http\')+\'://fixture:synthetic-secret@127.0.0.1:\'+await listen(proxy);\n  }\n  for(const [index,original] of specs.entries()){\n   let c=original;\n   if(c.label.endsWith(\'/delete-collection\')){const labelSelector=\'app=nni,expId=fixture-exp,trialId=one\';c={...c,fields:{...c.fields,labelSelector},query:{...c.query,labelSelector}};}\n   const actual=await request(c.label,c.family,c.method,c.fields,c.verb,c.path,c.body,c.query,url,true);\n   const response=c.label===\'storage-list\'?{items:[{provisioner:\'microk8s.io/hostpath\',metadata:{name:\'fixture-storage\'}}]}:c.label===\'deployment-create\'?{metadata:{uid:\'fixture-uid\'}}:c.label.endsWith(\'/get\')?{metadata:{name:\'nni-job\'},status:{phase:\'Running\'}}:{ok:true};\n   const status=mode===\'concurrent\'&&index===2?503:c.verb===\'POST\'?201:200;\n   expected.push({op:c.label,method:c.verb,path:actual.path,bytes:Buffer.byteLength(actual.body),hash:digest(actual.body),semantic:c.body===undefined?null:semanticHash(c.body),status,response,value:c.label===\'storage-list\'?\'fixture-storage\':c.label===\'deployment-create\'?\'fixture-uid\':c.label.endsWith(\'/get\')?response:true});\n  }\n  const cluster={server:url,...(scoped?{\'insecure-skip-tls-verify\':true}:{\'certificate-authority-data\':Buffer.from(targetPair.cert).toString(\'base64\')}),...(proxyUrl?{\'proxy-url\':proxyUrl}:{})};\n  const user={token,...(mtls?{\'client-certificate-data\':Buffer.from(clientPair.cert).toString(\'base64\'),\'client-key-data\':Buffer.from(clientPair.key).toString(\'base64\')}:{})};\n  const kc=selectedConfig(cluster,user,ns);\n  deployment=createKubernetesReusableBinding(kc,{gate,operationTimeoutMs:20000,app:\'nni\',experiment:\'fixture-exp\',environment:{},allowInsecureApi:scoped,proxyCa:transport===\'https-connect\'?proxyPair.cert:undefined,responseBytes:256,teardownMs:1500,warn:message=>{assert.equal(message,\'Kubernetes API TLS certificate verification explicitly disabled\');warnings++;event(\'warning\');},observeOwner:f=>owners.push(f)});\n  assert.equal(deployment.namespace,ns);assert.equal(deployment.route,transport);assert.equal(deployment.scoped,scoped);assert.equal(deployment.clientCertificate,mtls);\n  event(\'binding\',{namespace:deployment.namespace,route:deployment.route,scoped:deployment.scoped,clientCertificate:deployment.clientCertificate,state:state()});\n  kc.getCurrentUser().token=\'changed-fixture\';kc.getCurrentCluster().server=\'https://other.invalid\';kc.setCurrentContext(\'other\');\n  let client;\n  if(group===\'general\'){client=new GeneralK8sClient(deployment.binding);client.setNamespace=ns;}\n  else{const [g,v,p]=group.split(\'/\');client=g===\'kubeflow.org\'?KubeflowOperatorClientFactory.createClient(p===\'tfjobs\'?\'tf-operator\':\'pytorch-operator\',v,deployment.binding):FrameworkControllerClientFactory.createClient(ns,deployment.binding);client.namespace=ns;}\n  function invoke(c){const general={\'storage-list\':()=>client.getStorageClass(),\'deployment-create\':()=>client.createDeployment(c.body),\'deployment-delete\':()=>client.deleteDeployment(name),\'configmap-create\':()=>client.createConfigMap(c.body),\'pvc-create\':()=>client.createPersistentVolumeClaim(c.body),\'secret-create\':()=>client.createSecret(c.body)};return (general[c.label]??(c.label.endsWith(\'/create\')?()=>client.createKubernetesJob(c.body):c.label.endsWith(\'/get\')?()=>client.getKubernetesJob(name):()=>client.deleteKubernetesJob(new Map([[\'app\',\'nni\'],[\'expId\',\'fixture-exp\'],[\'trialId\',\'one\']]))))();}\n  function launch(c,index){event(\'launch\',{index,op:c.label});const job=capture(invoke(c));jobs.push(job);return job;}\n  if(mode===\'sequence\'){\n   for(const [i,c] of specs.entries()){const result=await launch(c,i);assert.deepEqual(result,{ok:true,value:expected[i].value},label);results.push(result);event(\'settled\',{index:i,result,state:state()});assert(empty());}\n  }else{\n   const first=launch(storage,0);await waitFor(()=>received===1&&(mode===\'close\'||!!held),label+\' first body\');\n   const second=launch(storage,1);await waitFor(()=>gate.snapshot().waiting===1,label+\' queued\');\n   assert.equal(deployment.snapshot().active,2);assert.equal(requests,1);event(\'queued\',{state:state()});\n   if(mode===\'close\'){deployment.close();deployment.close();event(\'close\',{state:state()});for(const [i,job] of [first,second].entries()){const result=await job;assert.deepEqual(result,{ok:false,error:{name:\'HttpOperationFailure\',primary:\'cancelled\',code:null,failedOwners:0}},label);results.push(result);event(\'settled\',{index:i,result,state:state()});}}\n   else{held();for(const [i,job] of [first,second].entries()){const result=await job;assert.deepEqual(result,{ok:true,value:\'fixture-storage\'});results.push(result);event(\'settled\',{index:i,result,state:state()});}assert(empty());\n    for(const i of [2,3]){const result=await launch(storage,i);assert.deepEqual(result,i===2?{ok:false,error:{name:\'Error\',primary:null,code:null,failedOwners:null}}:{ok:true,value:\'fixture-storage\'});results.push(result);event(\'settled\',{index:i,result,state:state()});assert(empty());}}\n  }\n  if(mode!==\'close\'){deployment.close();deployment.close();event(\'close\',{state:state()});}\n  const rejected=await capture(invoke(specs[0]));assert.deepEqual(rejected,{ok:false,error:{name:\'HttpBudgetError\',primary:null,code:\'closed\',failedOwners:null}});event(\'post-close-rejected\',{result:rejected,state:state()});\n  await waitFor(()=>peers.size===0,label+\' peer closure\');const after=state();event(\'before-cleanup\',{state:after});\n  const count=specs.length,dispatches=mode===\'close\'?2:count;\n  assert.equal(requests,count);assert.equal(received,count);assert.equal(targets,count);assert.equal(connects,transport===\'direct\'?0:count);assert.equal(proxies,connects);assert.equal(warnings,scoped?dispatches:0);assert(empty());assert.equal(after.active,0);assert(after.closed);assert.equal(owners.length,count);assert(after.owners.every(o=>o.pending===0&&(transport===\'direct\'||o.allClosed===true)));assert.equal(sends,0);\n  return {label,route,group,mode,expected,results,rejected,after,qualified:true};\n }finally{\n  deployment?.close();for(const socket of peers)socket.destroy();await Promise.allSettled(jobs);await Promise.all([originServer,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));await waitFor(()=>peers.size===0,label+\' final peers\');event(\'cleanup-end\',{peers:peers.size});\n }\n}\ntry{\n const target=cert(\'target\'),proxy=cert(\'proxy\'),client=cert(\'client\'),out=[];\n for(const route of routes){for(const group of [\'general\',...crds.map(([g,v,p])=>g+\'/\'+v+\'/\'+p)]){const row=await multiProof(route,group,\'sequence\',target,proxy,client);out.push(row);emit({label:row.label,type:\'result\',row});}\n  for(const mode of [\'concurrent\',\'close\']){const row=await multiProof(route,\'general\',mode,target,proxy,client);out.push(row);emit({label:row.label,type:\'result\',row});}}\n assert.equal(out.length,72);console.log(JSON.stringify({status:\'COLLECTED_NOT_ACCEPTED\',contracts,sdkSendCalls:sends,rows:out,qualified:out.length},null,2));\n}finally{fs.rmSync(dir,{recursive:true,force:true});}\n'
raw=(text[:text.index('async function proof(')]+text[text.index('function selectedConfig('):text.index('async function deploymentControls(')]+tail).encode()
need(sha(raw)=='5bb0454ef5127c619d2cfc80946438694a83e3087d123ea06c66269126d52be5','multi-operation probe differs');(run/'sdk-multi-probe.mjs').write_bytes(raw)
args={x['name']:x['argv'][15:] for x in deployment_receipts}
def compile_args(label):
    a=args[label];need(a[0]==str(node),'archived command executable differs '+label)
    return [x.replace(str(prior_work),str(work)).replace(str(deployment_root),str(run)) for x in a]+list(modules)
command('route-entry-lint',compile_args('route-entry-lint'),120)
shutil.rmtree(checked(work,'emitted'))
command('route-entry-compile',compile_args('route-entry-compile'),180)
baseline=load(safe(deployment_root,'callsite-compiled.json'));compiled=inventory(work,'stage_inventory')
changed={k for k in baseline.keys()&compiled.keys() if baseline[k]!=compiled[k]}
added=set(compiled)-set(baseline)
expected_added=set(modules)|{'emitted/'+x[:-3]+'.js' for x in modules}
need(len(baseline)==21982 and len(compiled)==21984 and not changed and not set(baseline)-set(compiled) and added==expected_added,'unexpected compiled candidate delta; reuse forbidden')
write('callsite-compiled-delta.json',{'changed':[],'added':sorted(added),'removed':[],'entries':len(compiled)})
write('callsite-compiled.json',compiled);compiled_sha=sha(canonical(compiled));need(compiled_sha==REUSABLE_R3_CAND,'accepted reusable compiled identity differs; reuse forbidden');del compiled,baseline
def verify_candidate():
    observed=inventory(work,'stage_inventory');need(sha(canonical(observed))==compiled_sha and not ns['temp_inventory'](tmp),'candidate or tmp changed')

# Validate the actual SDK wire sequence and lifetime evidence independently.
from urllib.parse import urlsplit,parse_qsl
def sdk_multi():
    stdout=command('sdk-multi-tests',[node,run/'sdk-multi-probe.mjs',run/'sdk-multi-events.jsonl'],600,True)
    report=json.loads(stdout);write('sdk-multi-observations.json',report)
    contracts=load(safe(sdk_root,'sdk-contract-observations.json'));need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['contracts']==contracts and report['sdkSendCalls']==0,'SDK contract rerun differs')
    rows=report['rows'];events=[json.loads(l) for l in (run/'sdk-multi-events.jsonl').read_bytes().splitlines()]
    groups=['general']+[g+'/'+v+'/'+p for g,v,p in sdk_crds]
    labels=[route+'/'+group+'/'+mode for route in route_names for group,mode in [(g,'sequence') for g in groups]+[('general','concurrent'),('general','close')]]
    need(report['qualified']==len(rows)==len(labels)==72 and [r['label'] for r in rows]==labels and {e['label'] for e in events}==set(labels),'multi-operation coverage differs')
    by_label={r['label']:r for r in contracts['rows']};meta={'name':'nni-job','namespace':'nni-test'}
    bodies={
      'deployment-create':{'apiVersion':'apps/v1','kind':'Deployment','metadata':meta,'spec':{'selector':{'matchLabels':{'app':'nni'}},'template':{'metadata':{'labels':{'app':'nni'}},'spec':{'containers':[{'name':'runner','image':'fixture.invalid/runner:1'}]}}}},
      'configmap-create':{'apiVersion':'v1','kind':'ConfigMap','metadata':meta,'data':{'setting':'fixture'}},
      'pvc-create':{'apiVersion':'v1','kind':'PersistentVolumeClaim','metadata':meta,'spec':{'accessModes':['ReadWriteMany'],'resources':{'requests':{'storage':'1Gi'}}}},
      'secret-create':{'apiVersion':'v1','kind':'Secret','metadata':meta,'type':'Opaque','data':{'sample':'Zml4dHVyZQ=='}}
    }
    for g,v,p in sdk_crds:bodies[g+'/'+v+'/'+p+'/create']={'apiVersion':g+'/'+v,'kind':{'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[p],'metadata':meta,'spec':{'fixture':'value'}}
    empty={'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}
    cancelled={'ok':False,'error':{'name':'HttpOperationFailure','primary':'cancelled','code':None,'failedOwners':0}}
    rejected={'ok':False,'error':{'name':'HttpBudgetError','primary':None,'code':'closed','failedOwners':None}}
    terminal={'ok':False,'error':{'name':'Error','primary':None,'code':None,'failedOwners':None}}
    total=0;connect_total=0;peer_total=0
    for row in rows:
        route,group,mode=row['route'],row['group'],row['mode'];label=row['label'];scoped=route.startswith('scoped-');proxied=not route.endswith('direct');mtls=group=='general' and mode=='sequence'
        need(label==route+'/'+group+'/'+mode and row['qualified'] is True,'multi-operation label differs')
        ops=[r['label'] for r in contracts['rows'] if (r['label'].count('/')==0 if group=='general' else r['label'].startswith(group+'/'))] if mode=='sequence' else ['storage-list']*(1 if mode=='close' else 4)
        n=len(ops);launches=2 if mode=='close' else n;expected=row['expected'];need([x['op'] for x in expected]==ops,'operation order differs')
        es=[e for e in events if e['label']==label];ec=collections.Counter(e['type'] for e in es);types=[e['type'] for e in es]
        timed=es[:-1];need(all('ms' in e and type(e['ms']) in (int,float) and e['ms']>=0 for e in timed) and [e['ms'] for e in timed]==sorted(e['ms'] for e in timed) and es[-1]['type']=='result' and 'ms' not in es[-1],'journal time order differs')
        need(ec['start']==ec['binding']==ec['close']==ec['post-close-rejected']==ec['before-cleanup']==ec['cleanup-end']==ec['result']==1 and ec['origin']==ec['body-received']==n and ec['launch']==ec['settled']==launches and ec['connect']==n*int(proxied) and ec['queued']==int(mode!='sequence') and ec['warning']==launches*int(scoped) and ec['unexpected-proxy-http']==0,'journal counts differ '+label)
        need(types[0]=='start' and types[-2:]==['cleanup-end','result'] and next(e for e in es if e['type']=='result')['row']==row,'journal result differs')
        binding=next(e for e in es if e['type']=='binding');need({k:binding[k] for k in ('namespace','route','scoped','clientCertificate')}=={'namespace':'nni-test','route':route.removeprefix('scoped-'),'scoped':scoped,'clientCertificate':mtls} and binding['state']['active']==0 and binding['state']['gate']=={'reserved':empty,'waiting':0},'initial binding differs')
        opened={};closed=set()
        for e in es:
            if e['type']=='peer-open':need(e['peer'] not in opened,'duplicate peer');opened[e['peer']]=e['role']
            if e['type']=='peer-close':need(opened.get(e['peer'])==e['role'] and e['peer'] not in closed,'invalid peer close');closed.add(e['peer'])
        need(set(opened)==closed and len(opened)>=n,'peer closure differs');peer_total+=len(opened)
        for i,x in enumerate(expected):
            op=ops[i];c=by_label[op];method=c['method'];p=urlsplit(x['path']);query=c['query'].copy()
            if op.endswith('/delete-collection'):query['labelSelector']='app=nni,expId=fixture-exp,trialId=one'
            need(x['method']==method and not p.scheme and not p.netloc and not p.fragment and p.path==c['path'] and len(parse_qsl(p.query,keep_blank_values=True))==len(query) and dict(parse_qsl(p.query,keep_blank_values=True))==query,'SDK operation path differs '+op)
            sem=sha(json.dumps(bodies[op],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()) if method=='POST' else None
            need(x['semantic']==sem and re.fullmatch('[0-9a-f]{64}',x['hash']) and (0<x['bytes']<=8*1024*1024 if method=='POST' else x['bytes']==0 and x['hash']==sha(b'')),'SDK body differs')
            status=503 if mode=='concurrent' and i==2 else 201 if method=='POST' else 200
            response={'items':[{'provisioner':'microk8s.io/hostpath','metadata':{'name':'fixture-storage'}}]} if op=='storage-list' else {'metadata':{'uid':'fixture-uid'}} if op=='deployment-create' else {'metadata':{'name':'nni-job'},'status':{'phase':'Running'}} if op.endswith('/get') else {'ok':True}
            value='fixture-storage' if op=='storage-list' else 'fixture-uid' if op=='deployment-create' else response if op.endswith('/get') else True
            need(x['status']==status and x['response']==response and x['value']==value,'fixture response differs')
            wire=[e for e in es if e.get('index')==i and e['type'] in ('connect','origin','body-received')];need([e['type'] for e in wire]==(['connect'] if proxied else [])+['origin','body-received'],'wire ordering differs')
            reserve={'exchanges':1,'azureBytes':0,'kubeRequestBytes':x['bytes'],'kubeResponseBytes':256}
            for e in wire:need(e['valid'] is True and e['state']['gate']['reserved']==reserve,'wire lease differs')
            o=wire[-2];b=wire[-1];need(o['method']==method and o['path']==x['path'] and o['clientCertificate']==mtls and b['bytes']==x['bytes'] and b['hash']==x['hash'] and b['semantic']==sem,'wire identity differs')
            if proxied:need(wire[0]['clientCertificate'] is False,'destination certificate leaked to proxy')
        wanted=[cancelled,cancelled] if mode=='close' else [terminal if mode=='concurrent' and i==2 else {'ok':True,'value':x['value']} for i,x in enumerate(expected)]
        need(row['results']==wanted and row['rejected']==rejected and [e['result'] for e in es if e['type']=='settled']==wanted and [e['index'] for e in es if e['type']=='settled']==list(range(launches)),'multi-operation result differs')
        need([e['index'] for e in es if e['type']=='launch']==list(range(launches)),'operation launch indices differ')
        if mode!='sequence':
            q=next(e for e in es if e['type']=='queued')['state'];need(q['active']==2 and q['requests']==1 and q['received']==1 and q['gate']['waiting']==1 and q['gate']['reserved']['exchanges']==1,'queue ownership differs')
            need(types.index('body-received')<types.index('queued') and (types.index('queued')<types.index('close')<types.index('settled') if mode=='close' else types.index('queued')<types.index('settled')<types.index('close')),'queue/close order differs')
        after=row['after'];need(after==next(e for e in es if e['type']=='before-cleanup')['state'] and after['gate']=={'reserved':empty,'waiting':0} and after['active']==0 and after['closed'] is True and after['peers']==0 and after['requests']==after['received']==after['targets']==n and after['connects']==after['proxies']==n*int(proxied) and after['warnings']==launches*int(scoped) and len(after['owners'])==n and all(o['pending']==0 and (not proxied or o['allClosed']) for o in after['owners']),'final multi-operation ownership differs')
        need(next(e for e in es if e['type']=='post-close-rejected')['result']==rejected and next(e for e in es if e['type']=='cleanup-end')['peers']==0,'closed binding differs')
        total+=n;connect_total+=n*int(proxied)
    need(total==228 and connect_total==152,'wire totals differ')
    for raw in (stdout,(run/'sdk-multi-events.jsonl').read_bytes()):need(not any(x in raw for x in (b'fixture-sdk-api-token',b'synthetic-secret',b'changed-fixture')),'credential material in multi-operation evidence')
    need(not (run/'sdk-multi-tests.stderr').read_bytes(),'multi-operation stderr nonempty')
    return {'qualified':72,'wire_requests':total,'connects':connect_total,'peer_pairs':peer_total,'events':len(events),'journal_sha256':digest(run/'sdk-multi-events.jsonl'),'probe_sha256':digest(run/'sdk-multi-probe.mjs'),'repeated_sdk_local':39}
reusable_source=safe(reusable_r3_root,'driver.sh').read_text();need(sha(reusable_source.encode())==REUSABLE_R3_DRIVER,'accepted reusable driver differs')
reusable_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",reusable_source,re.M|re.S);need(len(reusable_blocks)==2,'accepted reusable controller count differs')
reusable_tree=ast.parse(reusable_blocks[0]);reusable_receipts=[json.loads(l) for l in safe(reusable_r3_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(reusable_receipts)==len({r['name'] for r in reusable_receipts})==4 and all(r['exit']==0 for r in reusable_receipts),'accepted reusable receipts differ')
for r in reusable_receipts:
    for stream in ('stdout','stderr'):need(reusable_r3_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'accepted reusable output differs')
    network=load(safe(reusable_r3_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'accepted reusable namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in reusable_r3_entries:
        a=load(safe(reusable_r3_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'accepted reusable active namespace differs')
def archived_reusable_command(label,*args):
    need(label=='sdk-multi-tests','unexpected archived reusable command');return safe(reusable_r3_root,label+'.stdout').read_bytes()
def archived_reusable_write(name,value):need(value==load(safe(reusable_r3_root,name)),'accepted reusable report projection differs')
reusable_scope={**globals(),'run':reusable_r3_root,'command':archived_reusable_command,'write':archived_reusable_write}
exec(compile_nodes([next(n for n in reusable_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_multi')]),reusable_scope)
multi_result=reusable_scope['sdk_multi']();need(multi_result==load(safe(reusable_r3_root,'sdk-multi-summary.json')) and multi_result['qualified']==72 and multi_result['repeated_sdk_local']==39,'accepted reusable qualification differs')
write('accepted-reusable-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':REUSABLE_R3_MAN,'compiled_sha256':REUSABLE_R3_CAND,'report':multi_result})
# Revalidate the earlier caller constructor/metadata/cleanup proof, without rerunning it.
caller_source=safe(caller_root,'driver.sh').read_text();need(sha(caller_source.encode())==CALLER_DRIVER,'accepted caller driver differs')
caller_blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",caller_source,re.M|re.S);need(len(caller_blocks)==2,'accepted caller controller count differs')
caller_ast=ast.parse(caller_blocks[0])
caller_receipts=[json.loads(l) for l in safe(caller_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(caller_receipts)==len({r['name'] for r in caller_receipts})==4 and all(r['exit']==0 for r in caller_receipts),'accepted caller receipts differ')
for r in caller_receipts:
    for stream in ('stdout','stderr'):need(caller_entries[r['name']+'.'+stream]==r[stream+'_sha256'],'accepted caller output differs')
    network=load(safe(caller_root,r['name']+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'accepted caller namespace differs')
    active=r['name']+'-loopback-active.json'
    if active in caller_entries:
        a=load(safe(caller_root,active));need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in a['routes4']+a['routes6']),'accepted caller active namespace differs')
caller_scope={**globals(),'run':caller_root}
exec(compile_nodes([next(n for n in caller_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),caller_scope)
prior_report=load(safe(caller_root,'sdk-caller-observations.json'))
prior_events=[json.loads(l) for l in safe(caller_root,'sdk-caller-events.jsonl').read_bytes().splitlines()]
prior_caller=caller_scope['qualify_callers'](prior_report,prior_events);need(prior_caller==load(safe(caller_root,'sdk-caller-summary.json')) and prior_caller['qualified']==162,'accepted caller qualification differs')
write('accepted-caller-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','manifest_sha256':CALLER_MAN,'report':prior_caller})
del prior_report,prior_events,caller_scope
# Consolidated milestone 1: integrated source, build, credential/configuration and wire groups.
# Isolated candidate only: unresolved compatibility obligations remain blocking.
import io,tarfile
SUBMISSION_RUN='step-d2a9b3d2b4b2b2b-submission-polling-batch-OCQ1m9'
SUBMISSION_MAN='4d7565f00e477e2858dd609a5b00522dac10e74398e092e71f2f53730a0cdf64'
SUBMISSION_ZIP='a4926dcbf6da640ee6e176a8b0cf3521149cb0bea27e7a5b7050a48c6fe54166'
SUBMISSION_DRIVER='f89045b0118c19fdd6828799c624f7bf214c40b5e5307f0c68a8536481873bbd'
INTEGRATION_DOCS='62c1cd8f89c5f24a231fe555a90aff71ef338256'
submission_root=checked(root,SUBMISSION_RUN)
submission_entries=pinned_manifest(submission_root,'runtime-evidence.sha256',SUBMISSION_MAN,127)
need(submission_entries['driver.sh']==SUBMISSION_DRIVER and safe(submission_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','accepted submission identity differs')
need(ns['gs']('rev-parse',INTEGRATION_DOCS+'^')==CALLER_DOCS and set(ns['gs']('diff','--name-only',CALLER_DOCS,INTEGRATION_DOCS).splitlines())==ns['docs'],'integration docs ancestry differs')

def submission_preserve(label):
    check_artifacts(submission_root,submission_entries,{'runtime-evidence.sha256':SUBMISSION_MAN})
    rows=[]
    for rel,kind,artifact in [('scratch/nni-reusable-binding-candidate','stage_inventory','callsite-compiled.json'),('scratch/tmp','temp_inventory','callsite-tmp-end.json'),('scratch/nni-caller-fixture','stage_inventory','caller-inventory-after.json')]:
        data=inventory(checked(submission_root,rel),kind);actual=sha(canonical(data));need(actual==submission_entries[artifact],'accepted submission physical tree differs '+rel)
        rows.append({'relative':rel,'entries':len(data),'sha256':actual});del data
    write('accepted-submission-'+label+'.json',{'manifest':SUBMISSION_MAN,'artifacts':127,'archive':optional_zip(SUBMISSION_RUN+'.zip',SUBMISSION_ZIP),'inventories':rows})
submission_preserve('before')
MILESTONE_R1_DOCS='377f6ea173914d154a400c5d2aa999509c6d338d'
MILESTONE_R1='milestone1-kubernetes-integration-Xlscy9'
MILESTONE_R1_MAN='1decfc293fa29bdee26ff47acf44bce12ff650c5f858e4f2a6925978e58f165c'
MILESTONE_R1_ZIP='7386260de93dc3c3a4521259bf47f543d075c872f2dfbbeea4b560e8852e8b57'
MILESTONE_R1_DRIVER='df6bb89951ba7a5b3867925adb35b9096d88ed0abf97ebf5d69c2832c1763041'
MILESTONE_R1_TREE='88c7197768d5b38badbe0a3dd1f91327b58e46259921d74d4793d4dcafbd87ff'
r1_root=checked(root,MILESTONE_R1)
r1_entries=pinned_manifest(r1_root,'runtime-evidence.sha256',MILESTONE_R1_MAN,196)
need(r1_entries['driver.sh']==MILESTONE_R1_DRIVER and r1_entries['integrated-inventory-before.json']==r1_entries['integrated-inventory-after.json']==MILESTONE_R1_TREE,'R1 identities differ')
need(ns['gs']('rev-parse',MILESTONE_R1_DOCS+'^')==INTEGRATION_DOCS and set(ns['gs']('diff','--name-only',INTEGRATION_DOCS,MILESTONE_R1_DOCS).splitlines())==ns['docs'],'R1 documentation scope differs')
def milestone_r1_preserve(label):
    check_artifacts(r1_root,r1_entries,{'runtime-evidence.sha256':MILESTONE_R1_MAN})
    need(safe(r1_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','R1 controller differs')
    observed=inventory(checked(r1_root,'scratch/nni-reusable-binding-candidate'),'stage_inventory')
    need(len(observed)==22244 and sha(canonical(observed))==MILESTONE_R1_TREE,'R1 physical candidate differs')
    del observed
    temp=inventory(checked(r1_root,'scratch/tmp'),'temp_inventory');need(not temp,'R1 tmp not empty')
    need(absent(r1_root/'scratch/nni-caller-fixture'),'R1 unexpected caller fixture')
    write('milestone-r1-'+label+'.json',{'manifest':MILESTONE_R1_MAN,'artifacts':196,'archive':optional_zip(MILESTONE_R1+'.zip',MILESTONE_R1_ZIP),'candidate_entries':22244,'candidate_sha256':MILESTONE_R1_TREE,'tmp_entries':0,'status':'INCOMPLETE_NOT_ACCEPTED'})
milestone_r1_preserve('before')
MILESTONE_R2_DOCS='ff12f6f54ca658ef82677d7800fefa20c220b587'
MILESTONE_R2='milestone1-kubernetes-integration-r2-5WRdnr'
MILESTONE_R2_MAN='1d16224f54cae963514e815900f5f9d2f1cb870284214e76565a62396d40ac07'
MILESTONE_R2_ZIP='c5b5e7a456f8e7d44b864fe2b8d1603aa35984cf74cc79cb636c423fbdcd3a4c'
MILESTONE_R2_DRIVER='a12fd14dce2a71f63cee64d890e8200e5871196f9d78dd81087ae6df55b44468'
MILESTONE_R2_TREE='57c89b3b2efe9aacad49805311dc88b8815a36d9b36ad50c45eb288945941c16'
MILESTONE_R2_FIXTURE='df360a2f99d736915ebeb419a35d09d0f133295d6cb1068a3e2229995b8e63ab'
r2_root=checked(root,MILESTONE_R2)
r2_entries=pinned_manifest(r2_root,'runtime-evidence.sha256',MILESTONE_R2_MAN,195)
need(r2_entries['driver.sh']==MILESTONE_R2_DRIVER and r2_entries['integrated-inventory-before.json']==r2_entries['integrated-inventory-after.json']==MILESTONE_R2_TREE and r2_entries['integrated-caller-fixture-before.json']==r2_entries['integrated-caller-fixture-after.json']==MILESTONE_R2_FIXTURE,'R2 identities differ')
need(ns['gs']('rev-parse',MILESTONE_R2_DOCS+'^')==MILESTONE_R1_DOCS and set(ns['gs']('diff','--name-only',MILESTONE_R1_DOCS,MILESTONE_R2_DOCS).splitlines())==ns['docs'],'R2 documentation scope differs')
def milestone_r2_preserve(label):
    check_artifacts(r2_root,r2_entries,{'runtime-evidence.sha256':MILESTONE_R2_MAN})
    need(safe(r2_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','R2 controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22244,MILESTONE_R2_TREE),('scratch/nni-caller-fixture',16,MILESTONE_R2_FIXTURE)]:
        data=inventory(checked(r2_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'R2 physical inventory differs '+rel);del data
    need(not inventory(checked(r2_root,'scratch/tmp'),'temp_inventory'),'R2 tmp not empty')
    write('milestone-r2-'+label+'.json',{'manifest':MILESTONE_R2_MAN,'artifacts':195,'archive':optional_zip(MILESTONE_R2+'.zip',MILESTONE_R2_ZIP),'candidate_sha256':MILESTONE_R2_TREE,'caller_fixture_sha256':MILESTONE_R2_FIXTURE,'status':'CORRECTIVE_CHECKPOINT_PASSED_MILESTONE_INCOMPLETE'})
milestone_r2_preserve('before')
CREDENTIAL_R1_DOCS='0588350ac16d6d34688c7f01ad5d63846ea305d0'
CREDENTIAL_R1='milestone1-kubernetes-credentials-lifecycle-sZI2b8'
CREDENTIAL_R1_MAN='9d784a386b518b75d8a4603231bb7185a7d1e1246f0eaafbebb947f064d67365'
CREDENTIAL_R1_ZIP='f5b8944ca16c5fca839d51ad7b0154863627f9bcf2563db513238e01f974a1de'
CREDENTIAL_R1_DRIVER='e0a9c5147dbdf905c204c8711a75692fd0895e401d26ca9b5a7960f1aaa94af0'
CREDENTIAL_R1_TREE='a457584f8f9fac7d2843f29cfdbef86db8fd5a0baf0e1a81ea6128dc219b681d'
CREDENTIAL_R1_FIXTURE=MILESTONE_R2_FIXTURE
credential_root=checked(root,CREDENTIAL_R1)
credential_entries=pinned_manifest(credential_root,'runtime-evidence.sha256',CREDENTIAL_R1_MAN,233)
need(credential_entries['driver.sh']==CREDENTIAL_R1_DRIVER and credential_entries['integrated-inventory-before.json']==credential_entries['integrated-inventory-after.json']==CREDENTIAL_R1_TREE and credential_entries['integrated-caller-fixture-before.json']==credential_entries['integrated-caller-fixture-after.json']==CREDENTIAL_R1_FIXTURE,'credential R1 identities differ')
def credential_preserve(label):
    need(ns['gs']('rev-parse',CREDENTIAL_R1_DOCS+'^')==MILESTONE_R2_DOCS and set(ns['gs']('diff','--name-only',MILESTONE_R2_DOCS,CREDENTIAL_R1_DOCS).splitlines())==ns['docs'],'credential R1 documentation scope differs')
    check_artifacts(credential_root,credential_entries,{'runtime-evidence.sha256':CREDENTIAL_R1_MAN})
    need(safe(credential_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','credential R1 controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22244,CREDENTIAL_R1_TREE),('scratch/nni-caller-fixture',16,CREDENTIAL_R1_FIXTURE)]:
        data=inventory(checked(credential_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'credential R1 physical tree differs '+rel);del data
    need(not inventory(checked(credential_root,'scratch/tmp'),'temp_inventory'),'credential R1 tmp not empty')
    write('credential-r1-'+label+'.json',{'manifest':CREDENTIAL_R1_MAN,'artifacts':233,'archive':optional_zip(CREDENTIAL_R1+'.zip',CREDENTIAL_R1_ZIP),'candidate_sha256':CREDENTIAL_R1_TREE,'caller_fixture_sha256':CREDENTIAL_R1_FIXTURE,'status':'INCOMPLETE_NOT_ACCEPTED'})
credential_preserve('before')
CREDENTIAL_R2_DOCS='7325dbb241b9e09b754f128752532782be83b665'
CREDENTIAL_R2_RUN='milestone1-kubernetes-credentials-lifecycle-r2-jFz7IM'
CREDENTIAL_R2_MAN='cf99377afa5178463c4e6e3c8b9cbc6e8dd74cf286152363b8421de2c7bbeb71'
CREDENTIAL_R2_ZIP='a1c07c8f0da81e6215db2cf8d3ad38084c4a996496a7186298be559945c7e4e9'
CREDENTIAL_R2_DRIVER='acb2bc272013f53e74232bbd9635c854b1f455202153087150efcfec35b3ba87'
CREDENTIAL_R2_TREE='95ed0c7450bb6efc12882e07aa88fe9a04ea1596f5a6509cbc1fa9995005c8c5'
credential_r2_root=checked(root,CREDENTIAL_R2_RUN)
credential_r2_entries=pinned_manifest(credential_r2_root,'runtime-evidence.sha256',CREDENTIAL_R2_MAN,190)
need(credential_r2_entries['driver.sh']==CREDENTIAL_R2_DRIVER and credential_r2_entries['integrated-inventory-before.json']==credential_r2_entries['integrated-inventory-after.json']==CREDENTIAL_R2_TREE,'accepted credential R2 identities differ')
def credential_r2_preserve(label):
    need(ns['gs']('rev-parse',CREDENTIAL_R2_DOCS+'^')==CREDENTIAL_R1_DOCS and set(ns['gs']('diff','--name-only',CREDENTIAL_R1_DOCS,CREDENTIAL_R2_DOCS).splitlines())==ns['docs'],'credential R2 documentation scope differs')
    check_artifacts(credential_r2_root,credential_r2_entries,{'runtime-evidence.sha256':CREDENTIAL_R2_MAN})
    need(safe(credential_r2_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','credential R2 controller differs')
    data=inventory(checked(credential_r2_root,'scratch/nni-reusable-binding-candidate'),'stage_inventory');need(len(data)==22244 and sha(canonical(data))==CREDENTIAL_R2_TREE,'credential R2 physical candidate differs');del data
    need(absent(credential_r2_root/'scratch/nni-caller-fixture') and load(safe(credential_r2_root,'integrated-caller-fixture-before.json')) is None and load(safe(credential_r2_root,'integrated-caller-fixture-after.json')) is None,'credential R2 unexpected caller fixture')
    need(not inventory(checked(credential_r2_root,'scratch/tmp'),'temp_inventory'),'credential R2 tmp not empty')
    write('credential-r2-'+label+'.json',{'manifest':CREDENTIAL_R2_MAN,'artifacts':190,'archive':optional_zip(CREDENTIAL_R2_RUN+'.zip',CREDENTIAL_R2_ZIP),'candidate_sha256':CREDENTIAL_R2_TREE,'status':'ACCEPTED_DEFINED_SCOPE'})
credential_r2_preserve('before')
# Retain the complete basic/exec R1 collection; its lint failures are not waived.
BASIC_EXEC_R1_DOCS='1ec4c3c8690066f86fd7d8316bf9ca2eacce2f4f'
BASIC_EXEC_R1='milestone1-kubernetes-basic-exec-batch-iUptzl'
BASIC_EXEC_R1_MAN='cc5a88cfaf8c11e8fd1fb700b83ecac98dd79f9a93ac159772ff46410ca74362'
BASIC_EXEC_R1_ZIP='1795d264605fcee70835aabc4b5ca33faaadfe1a5edb31896b2a3d0c6792239f'
BASIC_EXEC_R1_DRIVER='591b5c399b9d1fcbfe1903df831e4fdd4a735fae23fd364141f2ee9d48abc1ee'
BASIC_EXEC_R1_TREE='c600d099a68bf2f86b197d5365c73bcc885d2ef4494b8ca4bb9ea25624e25393'
basic_exec_root=checked(root,BASIC_EXEC_R1)
basic_exec_entries=pinned_manifest(basic_exec_root,'runtime-evidence.sha256',BASIC_EXEC_R1_MAN,252)
need(basic_exec_entries['driver.sh']==BASIC_EXEC_R1_DRIVER and basic_exec_entries['integrated-inventory-before.json']==basic_exec_entries['integrated-inventory-after.json']==BASIC_EXEC_R1_TREE,'basic exec R1 identities differ')
def basic_exec_preserve(label):
    need(ns['gs']('rev-parse',BASIC_EXEC_R1_DOCS+'^')==CREDENTIAL_R2_DOCS and set(ns['gs']('diff','--name-only',CREDENTIAL_R2_DOCS,BASIC_EXEC_R1_DOCS).splitlines())==ns['docs'],'basic exec R1 documentation scope differs')
    check_artifacts(basic_exec_root,basic_exec_entries,{'runtime-evidence.sha256':BASIC_EXEC_R1_MAN})
    need(safe(basic_exec_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','basic exec R1 controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22246,BASIC_EXEC_R1_TREE),('scratch/nni-caller-fixture',16,MILESTONE_R2_FIXTURE)]:
        data=inventory(checked(basic_exec_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'basic exec R1 physical tree differs '+rel);del data
    need(basic_exec_entries['integrated-caller-fixture-before.json']==basic_exec_entries['integrated-caller-fixture-after.json']==MILESTONE_R2_FIXTURE,'basic exec R1 fixture receipt differs')
    need(not inventory(checked(basic_exec_root,'scratch/tmp'),'temp_inventory'),'basic exec R1 tmp not empty')
    write('basic-exec-r1-'+label+'.json',{'manifest':BASIC_EXEC_R1_MAN,'artifacts':252,'archive':optional_zip(BASIC_EXEC_R1+'.zip',BASIC_EXEC_R1_ZIP),'candidate_sha256':BASIC_EXEC_R1_TREE,'caller_fixture_sha256':MILESTONE_R2_FIXTURE,'status':'INCOMPLETE_RETAINED'})
basic_exec_preserve('before')
BASIC_EXEC_R2_DOCS='334b41a502d3b8f1a91dae1712102ecd18f72640'
BASIC_EXEC_R2='milestone1-kubernetes-basic-exec-batch-r2-Utx7NY'
BASIC_EXEC_R2_MAN='208e4f9f8e80b63a1889d93cfce89cdf3f8df40c93aa0f293645a6d157ef7ce6'
BASIC_EXEC_R2_ZIP='43ec5ae04f76b970cbe797283a41f86c232eb6808550f20c74fb3a58d027d07e'
BASIC_EXEC_R2_DRIVER='a70c0a01cee1851ad4c5aa9fe0a84474c987f9b26008f5aeadf2d89c19e1339b'
BASIC_EXEC_R2_TREE='df54b70e63d44d551b8518ac1e53f553d524196536bf28c7734e68e4188d5f0e'
basic_exec_r2_root=checked(root,BASIC_EXEC_R2)
basic_exec_r2_entries=pinned_manifest(basic_exec_r2_root,'runtime-evidence.sha256',BASIC_EXEC_R2_MAN,255)
need(basic_exec_r2_entries['driver.sh']==BASIC_EXEC_R2_DRIVER and basic_exec_r2_entries['integrated-inventory-before.json']==basic_exec_r2_entries['integrated-inventory-after.json']==BASIC_EXEC_R2_TREE,'basic exec R2 identities differ')
def basic_exec_r2_preserve(label):
    need(ns['gs']('rev-parse',BASIC_EXEC_R2_DOCS+'^')==BASIC_EXEC_R1_DOCS and set(ns['gs']('diff','--name-only',BASIC_EXEC_R1_DOCS,BASIC_EXEC_R2_DOCS).splitlines())==ns['docs'],'basic exec R2 documentation scope differs')
    check_artifacts(basic_exec_r2_root,basic_exec_r2_entries,{'runtime-evidence.sha256':BASIC_EXEC_R2_MAN})
    need(safe(basic_exec_r2_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','basic exec R2 controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22246,BASIC_EXEC_R2_TREE),('scratch/nni-caller-fixture',16,MILESTONE_R2_FIXTURE)]:
        data=inventory(checked(basic_exec_r2_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'basic exec R2 physical tree differs '+rel);del data
    need(basic_exec_r2_entries['integrated-caller-fixture-before.json']==basic_exec_r2_entries['integrated-caller-fixture-after.json']==MILESTONE_R2_FIXTURE,'basic exec R2 fixture receipt differs')
    need(not inventory(checked(basic_exec_r2_root,'scratch/tmp'),'temp_inventory'),'basic exec R2 tmp not empty')
    write('basic-exec-r2-'+label+'.json',{'manifest':BASIC_EXEC_R2_MAN,'artifacts':255,'archive':optional_zip(BASIC_EXEC_R2+'.zip',BASIC_EXEC_R2_ZIP),'candidate_sha256':BASIC_EXEC_R2_TREE,'caller_fixture_sha256':MILESTONE_R2_FIXTURE,'status':'ACCEPTED_DEFINED_SCOPE'})
basic_exec_r2_preserve('before')
basic_exec_r2_summary=load(safe(basic_exec_r2_root,'summary.json'))
need(basic_exec_r2_summary['typecheck_diagnosis']['azure_only'] is True and all(v['status']=='PASS' for k,v in basic_exec_r2_summary['groups'].items() if k!='full-manager-typecheck') and basic_exec_r2_summary['groups']['full-manager-typecheck']['status']=='BLOCKED','basic exec R2 accepted groups differ')
basic_exec_r2_receipts=[json.loads(line) for line in safe(basic_exec_r2_root,'command-receipts.jsonl').read_bytes().splitlines()]
basic_exec_r2_exits={'route-entry-lint': 0, 'route-entry-compile': 0, 'integrated-affected-lint': 0, 'full-manager-typecheck': 2, 'full-manager-lint': 0, 'integrated-transport-compile': 0, 'provider-syntax': 0, 'provider-tests': 0, 'sdk-callsite-syntax': 0, 'sdk-callsite-tests': 0, 'sdk-multi-tests': 0, 'sdk-caller-syntax': 0, 'sdk-caller-tests': 0, 'integration-syntax': 0, 'integration-tests': 0, 'application-syntax': 0, 'application-tests': 0}
need(len(basic_exec_r2_receipts)==len(basic_exec_r2_exits) and {r['name']:r['exit'] for r in basic_exec_r2_receipts}==basic_exec_r2_exits,'basic exec R2 command exits differ')
for receipt in basic_exec_r2_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(basic_exec_r2_entries[label+'.'+stream]==receipt[stream+'_sha256'],'basic exec R2 output differs '+label)
    network=load(safe(basic_exec_r2_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'basic exec R2 namespace differs '+label)
    if label.endswith('-tests'):
        active=load(safe(basic_exec_r2_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'basic exec R2 active namespace differs')
need(load(safe(basic_exec_r2_root,'memory-before.json'))['vmstat']==load(safe(basic_exec_r2_root,'memory-after.json'))['vmstat']=={'oom_kill':0},'basic exec R2 OOM differs')

OIDC_INTEGRATED_DOCS='da30fcb714ee9b16a014ee54c07547897d6de06a'
OIDC_INTEGRATED_RUN='milestone1-kubernetes-oidc-batch-X6vbxI'
OIDC_INTEGRATED_MAN='35d7ee95c2dbf625cf727a4e526636546298a0626f0def13a9c7f6b1d6ff480e'
OIDC_INTEGRATED_ZIP='5598e0ebd9ef5ef663e8d293b08c0d22c45d3c4d77e1a5bde1dd6365e5eadf9d'
OIDC_INTEGRATED_DRIVER='4ce1f690e404fa0aaee70c8f9d9db23d48a0eebf7d8445d2229c635c17dc8046'
OIDC_INTEGRATED_TREE='7b863c7906fa5a5bf699d0d97902193216607861eb1945206abf2c0dc21167d8'
oidc_integrated_root=checked(root,OIDC_INTEGRATED_RUN)
oidc_integrated_entries=pinned_manifest(oidc_integrated_root,'runtime-evidence.sha256',OIDC_INTEGRATED_MAN,269)
need(oidc_integrated_entries['driver.sh']==OIDC_INTEGRATED_DRIVER and oidc_integrated_entries['integrated-inventory-before.json']==oidc_integrated_entries['integrated-inventory-after.json']==OIDC_INTEGRATED_TREE,'OIDC original identities differ')
def oidc_integrated_preserve(label):
    need(ns['gs']('rev-parse',OIDC_INTEGRATED_DOCS+'^')==BASIC_EXEC_R2_DOCS and set(ns['gs']('diff','--name-only',BASIC_EXEC_R2_DOCS,OIDC_INTEGRATED_DOCS).splitlines())==ns['docs'],'OIDC acceptance documentation scope differs')
    check_artifacts(oidc_integrated_root,oidc_integrated_entries,{'runtime-evidence.sha256':OIDC_INTEGRATED_MAN})
    need(safe(oidc_integrated_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','OIDC controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22248,OIDC_INTEGRATED_TREE),('scratch/nni-caller-fixture',16,MILESTONE_R2_FIXTURE)]:
        data=inventory(checked(oidc_integrated_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'OIDC physical tree differs '+rel);del data
    need(oidc_integrated_entries['integrated-caller-fixture-before.json']==oidc_integrated_entries['integrated-caller-fixture-after.json']==MILESTONE_R2_FIXTURE,'OIDC caller fixture receipts differ')
    need(not inventory(checked(oidc_integrated_root,'scratch/tmp'),'temp_inventory'),'OIDC tmp not empty')
    write('oidc-original-'+label+'.json',{'manifest':OIDC_INTEGRATED_MAN,'artifacts':269,'archive':optional_zip(OIDC_INTEGRATED_RUN+'.zip',OIDC_INTEGRATED_ZIP),'candidate_sha256':OIDC_INTEGRATED_TREE,'caller_fixture_sha256':MILESTONE_R2_FIXTURE,'status':'ORIGINAL_BLOCKED_RETAINED_INDEPENDENT_QUALIFICATION_ACCEPTED'})
oidc_integrated_preserve('before')
oidc_summary=load(safe(oidc_integrated_root,'summary.json'))
need(oidc_summary['typecheck_diagnosis']['azure_only'] is True and oidc_summary['groups']['oidc-provider-integration']=={'reason':'OIDC route coverage differs','status':'BLOCKED'} and all(v['status']=='PASS' for k,v in oidc_summary['groups'].items() if k not in ('full-manager-typecheck','oidc-provider-integration')) and oidc_summary['groups']['full-manager-typecheck']['status']=='BLOCKED','OIDC original groups differ')
oidc_receipts=[json.loads(line) for line in safe(oidc_integrated_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(oidc_receipts)==len(basic_exec_r2_exits)+2 and {r['name']:r['exit'] for r in oidc_receipts}=={**basic_exec_r2_exits,'oidc-integrated-syntax':0,'oidc-integrated-tests':0},'OIDC original command exits differ')
for receipt in oidc_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(oidc_integrated_entries[label+'.'+stream]==receipt[stream+'_sha256'],'OIDC output differs '+label)
    network=load(safe(oidc_integrated_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'OIDC original namespace differs '+label)
    if label.endswith('-tests'):
        active=load(safe(oidc_integrated_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'OIDC original active namespace differs')
need(load(safe(oidc_integrated_root,'memory-before.json'))['vmstat']==load(safe(oidc_integrated_root,'memory-after.json'))['vmstat']=={'oom_kill':0},'OIDC original OOM differs')

OIDC_COMPAT_DOCS='af28ef7aabc0d9cbc83df8f9f976b294c71be182'
OIDC_COMPAT_RUN='milestone1-kubernetes-oidc-compatibility-x6jkZP'
OIDC_COMPAT_MAN='409435279d12af265ef7891dee55964f8fb6a6e88f2e6d6de9764239fa8ca2df'
OIDC_COMPAT_ZIP='88aa1f160344592ffdbda09c1f78145f3ffda99468e6177354d46dbf9a0f5517'
OIDC_COMPAT_DRIVER='354cb631a6cf67e437b118ef7e5e628a06ad7f50bfa417daee940f9f24ff8148'
OIDC_COMPAT_TREE='ecb434be161bc22708e0da4d74ba1b8ef15dccd53892e92a0e0f24908cd0025a'
oidc_compat_root=checked(root,OIDC_COMPAT_RUN)
oidc_compat_entries=pinned_manifest(oidc_compat_root,'runtime-evidence.sha256',OIDC_COMPAT_MAN,284)
need(oidc_compat_entries['driver.sh']==OIDC_COMPAT_DRIVER and oidc_compat_entries['integrated-inventory-before.json']==oidc_compat_entries['integrated-inventory-after.json']==OIDC_COMPAT_TREE,'OIDC original identities differ')
def oidc_compat_preserve(label):
    need(ns['gs']('rev-parse',OIDC_COMPAT_DOCS+'^')==OIDC_INTEGRATED_DOCS and set(ns['gs']('diff','--name-only',OIDC_INTEGRATED_DOCS,OIDC_COMPAT_DOCS).splitlines())==ns['docs'],'OIDC acceptance documentation scope differs')
    check_artifacts(oidc_compat_root,oidc_compat_entries,{'runtime-evidence.sha256':OIDC_COMPAT_MAN})
    need(safe(oidc_compat_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','OIDC controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22248,OIDC_COMPAT_TREE),('scratch/nni-caller-fixture',16,MILESTONE_R2_FIXTURE)]:
        data=inventory(checked(oidc_compat_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'OIDC physical tree differs '+rel);del data
    need(oidc_compat_entries['integrated-caller-fixture-before.json']==oidc_compat_entries['integrated-caller-fixture-after.json']==MILESTONE_R2_FIXTURE,'OIDC caller fixture receipts differ')
    need(not inventory(checked(oidc_compat_root,'scratch/tmp'),'temp_inventory'),'OIDC tmp not empty')
    write('oidc-compat-accepted-'+label+'.json',{'manifest':OIDC_COMPAT_MAN,'artifacts':284,'archive':optional_zip(OIDC_COMPAT_RUN+'.zip',OIDC_COMPAT_ZIP),'candidate_sha256':OIDC_COMPAT_TREE,'caller_fixture_sha256':MILESTONE_R2_FIXTURE,'status':'ACCEPTED_DEFINED_SCOPE'})
oidc_compat_preserve('before')
oidc_compat_summary=load(safe(oidc_compat_root,'summary.json'))
need(oidc_compat_summary['typecheck_diagnosis']['azure_only'] is True and all(v['status']=='PASS' for k,v in oidc_compat_summary['groups'].items() if k!='full-manager-typecheck') and oidc_compat_summary['groups']['full-manager-typecheck']['status']=='BLOCKED','accepted OIDC compatibility groups differ')
oidc_compat_receipts=[json.loads(line) for line in safe(oidc_compat_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(oidc_compat_receipts)==len(basic_exec_r2_exits)+4 and {r['name']:r['exit'] for r in oidc_compat_receipts}=={**basic_exec_r2_exits,'oidc-integrated-syntax':0,'oidc-integrated-tests':0,'oidc-compat-syntax':0,'oidc-compat-tests':0},'OIDC compatibility command exits differ')
for receipt in oidc_compat_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(oidc_compat_entries[label+'.'+stream]==receipt[stream+'_sha256'],'OIDC compatibility output differs '+label)
    network=load(safe(oidc_compat_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'OIDC compatibility namespace differs '+label)
    if label.endswith('-tests'):
        active=load(safe(oidc_compat_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'OIDC compatibility active namespace differs')
need(load(safe(oidc_compat_root,'memory-before.json'))['vmstat']==load(safe(oidc_compat_root,'memory-after.json'))['vmstat']=={'oom_kill':0},'OIDC compatibility OOM differs')

REGISTRY_R1_DOCS='07e3efc6dacaec58e2bb70b6c06393ea64f0d2b6'
REGISTRY_R1_RUN='milestone1-kubernetes-registry-provisioning-DNrEAH'
REGISTRY_R1_MAN='e845888d4761ca782368db49da0eac22c304e5e73a069882f778686426dae96a'
REGISTRY_R1_ZIP='a457cb4ee541ae47792ff1bd3c73856dc7fdc581e50a518017d2e89dad7a3c74'
REGISTRY_R1_DRIVER='14d91d7080015bab9496eaace3a9cba75259dc785bed31746d27521d9e187cd8'
REGISTRY_R1_TREE='c1392143a264e7457da08b0b7302346c142cfa5e7663c5532818bdb00263ee50'
REGISTRY_R1_FIXTURE='151a412e0dfb84e525498cd82cd6dd95125756723a99fab70fc821f083b91a43'
registry_r1_root=checked(root,REGISTRY_R1_RUN)
registry_r1_entries=pinned_manifest(registry_r1_root,'runtime-evidence.sha256',REGISTRY_R1_MAN,245)
need(registry_r1_entries['driver.sh']==REGISTRY_R1_DRIVER and registry_r1_entries['integrated-inventory-before.json']==registry_r1_entries['integrated-inventory-after.json']==REGISTRY_R1_TREE,'registry R1 candidate receipts differ')
need(registry_r1_entries['integrated-caller-fixture-before.json']==registry_r1_entries['integrated-caller-fixture-after.json']==REGISTRY_R1_FIXTURE,'registry R1 caller fixture receipts differ')
def registry_r1_preserve(label):
    need(ns['gs']('rev-parse',REGISTRY_R1_DOCS+'^')==OIDC_COMPAT_DOCS and set(ns['gs']('diff','--name-only',OIDC_COMPAT_DOCS,REGISTRY_R1_DOCS).splitlines())==ns['docs'],'registry R1 documentation scope differs')
    check_artifacts(registry_r1_root,registry_r1_entries,{'runtime-evidence.sha256':REGISTRY_R1_MAN})
    need(safe(registry_r1_root,'test-exits.tsv').read_bytes()==b'controller\t0\ntee\t0\n','registry R1 controller differs')
    for rel,count,expected in [('scratch/nni-reusable-binding-candidate',22250,REGISTRY_R1_TREE),('scratch/nni-caller-fixture',16,REGISTRY_R1_FIXTURE)]:
        data=inventory(checked(registry_r1_root,rel),'stage_inventory');need(len(data)==count and sha(canonical(data))==expected,'registry R1 physical tree differs '+rel);del data
    need(not inventory(checked(registry_r1_root,'scratch/tmp'),'temp_inventory'),'registry R1 tmp not empty')
    write('registry-r1-'+label+'.json',{'manifest':REGISTRY_R1_MAN,'artifacts':245,'archive':optional_zip(REGISTRY_R1_RUN+'.zip',REGISTRY_R1_ZIP),'candidate_sha256':REGISTRY_R1_TREE,'caller_fixture_sha256':REGISTRY_R1_FIXTURE,'status':'INCOMPLETE_RETAINED'})
registry_r1_preserve('before')
registry_r1_summary=load(safe(registry_r1_root,'summary.json'))
need(registry_r1_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and registry_r1_summary['new_runtime_outcomes']==0 and registry_r1_summary['typecheck_diagnosis']['azure_only'] is True,'registry R1 disposition differs')
need(registry_r1_summary['groups']['registry-provisioning']['status']=='BLOCKED' and all(registry_r1_summary['groups'][k]['status']=='PASS' for k in ('legacy-caller-wire','reusable-application-credential-lifecycle','affected-lint','full-manager-lint','transport-compile')),'registry R1 groups differ')
registry_r1_receipts=[json.loads(line) for line in safe(registry_r1_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(registry_r1_receipts)==12 and {r['name']:r['exit'] for r in registry_r1_receipts}=={'route-entry-lint':0,'route-entry-compile':0,'integrated-affected-lint':0,'full-manager-typecheck':2,'full-manager-lint':0,'integrated-transport-compile':0,'sdk-caller-syntax':0,'sdk-caller-tests':0,'application-syntax':0,'application-tests':0,'registry-syntax':0,'registry-tests':1},'registry R1 command exits differ')
for receipt in registry_r1_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(registry_r1_entries[label+'.'+stream]==receipt[stream+'_sha256'],'registry R1 output differs '+label)
    network=load(safe(registry_r1_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'registry R1 namespace differs '+label)
    if label.endswith('-tests'):
        active=load(safe(registry_r1_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'registry R1 active namespace differs')
need(load(safe(registry_r1_root,'memory-before.json'))['vmstat']==load(safe(registry_r1_root,'memory-after.json'))['vmstat']=={'oom_kill':0},'registry R1 OOM differs')

basic_exec_summary=load(safe(basic_exec_root,'summary.json'))
need(basic_exec_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and basic_exec_summary['new_runtime_outcomes']==0 and basic_exec_summary['typecheck_diagnosis']['azure_only'] is True,'basic exec R1 disposition differs')
need({k:v['status'] for k,v in basic_exec_summary['groups'].items()}=={'affected-lint':'BLOCKED','basic-exec-provider-integration':'PASS','configuration-retry-selector':'PASS','deployment-wire':'PASS','full-manager-lint':'BLOCKED','full-manager-typecheck':'BLOCKED','legacy-caller-wire':'PASS','reusable-application-credential-lifecycle':'PASS','reusable-wire':'PASS','transport-compile':'PASS'},'basic exec R1 group status differs')
basic_exec_receipts=[json.loads(line) for line in safe(basic_exec_root,'command-receipts.jsonl').read_bytes().splitlines()]
basic_exec_exits={'route-entry-lint':0,'route-entry-compile':0,'integrated-affected-lint':1,'full-manager-typecheck':2,'full-manager-lint':1,'integrated-transport-compile':0,'provider-syntax':0,'provider-tests':0,'sdk-callsite-syntax':0,'sdk-callsite-tests':0,'sdk-multi-tests':0,'sdk-caller-syntax':0,'sdk-caller-tests':0,'integration-syntax':0,'integration-tests':0,'application-syntax':0,'application-tests':0}
need(len(basic_exec_receipts)==len(basic_exec_exits) and {r['name']:r['exit'] for r in basic_exec_receipts}==basic_exec_exits,'basic exec R1 receipt coverage differs')
for receipt in basic_exec_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(basic_exec_entries[label+'.'+stream]==receipt[stream+'_sha256'],'basic exec R1 output differs '+label)
    network=load(safe(basic_exec_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'basic exec R1 namespace differs '+label)
    if label in ('provider-tests','sdk-callsite-tests','sdk-multi-tests','sdk-caller-tests','integration-tests','application-tests'):
        active=load(safe(basic_exec_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'basic exec R1 active namespace differs')
need(load(safe(basic_exec_root,'memory-before.json'))['vmstat']==load(safe(basic_exec_root,'memory-after.json'))['vmstat'],'basic exec R1 OOM differs')
credential_r2_summary=load(safe(credential_r2_root,'summary.json'))
need(credential_r2_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and credential_r2_summary['typecheck_diagnosis']['azure_only'] is True and credential_r2_summary['groups']['reusable-application-credential-lifecycle']['status']=='PASS','credential R2 accepted scope differs')
credential_r2_receipts=[json.loads(line) for line in safe(credential_r2_root,'command-receipts.jsonl').read_bytes().splitlines()]
credential_r2_exits={'route-entry-lint':0,'route-entry-compile':0,'integrated-affected-lint':0,'full-manager-typecheck':2,'full-manager-lint':0,'integrated-transport-compile':0,'application-syntax':0,'application-tests':0}
need(len(credential_r2_receipts)==len(credential_r2_exits) and {r['name']:r['exit'] for r in credential_r2_receipts}==credential_r2_exits,'credential R2 receipts differ')
for receipt in credential_r2_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(credential_r2_entries[label+'.'+stream]==receipt[stream+'_sha256'],'credential R2 output differs '+label)
    network=load(safe(credential_r2_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'credential R2 namespace differs '+label)
    if label=='application-tests':
        active=load(safe(credential_r2_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'credential R2 active namespace differs')
need(load(safe(credential_r2_root,'memory-before.json'))['vmstat']==load(safe(credential_r2_root,'memory-after.json'))['vmstat'],'credential R2 OOM differs')
credential_summary=load(safe(credential_root,'summary.json'));credential_groups=credential_summary['groups']
need(credential_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and credential_summary['new_runtime_outcomes']==0 and credential_summary['typecheck_diagnosis']['azure_only'] is True and not credential_summary['typecheck_diagnosis']['other_diagnostics'],'credential R1 disposition differs')
need({k:v['status'] for k,v in credential_groups.items()}=={'affected-lint':'BLOCKED','configuration-retry-selector':'PASS','deployment-wire':'PASS','full-manager-lint':'BLOCKED','full-manager-typecheck':'BLOCKED','legacy-caller-wire':'PASS','reusable-application-credential-lifecycle':'BLOCKED','reusable-wire':'PASS','transport-compile':'PASS'},'credential R1 group status differs')
credential_receipts=[json.loads(line) for line in safe(credential_root,'command-receipts.jsonl').read_bytes().splitlines()]
credential_exits={'route-entry-lint':0,'route-entry-compile':0,'integrated-affected-lint':1,'full-manager-typecheck':2,'full-manager-lint':1,'integrated-transport-compile':0,'sdk-callsite-syntax':0,'sdk-callsite-tests':0,'sdk-multi-tests':0,'sdk-caller-syntax':0,'sdk-caller-tests':0,'integration-syntax':0,'integration-tests':0,'application-syntax':0,'application-tests':1}
need(len(credential_receipts)==len(credential_exits) and {r['name']:r['exit'] for r in credential_receipts}==credential_exits,'credential R1 receipts differ')
for receipt in credential_receipts:
    label=receipt['name']
    for stream in ('stdout','stderr'):need(credential_entries[label+'.'+stream]==receipt[stream+'_sha256'],'credential R1 output differs '+label)
    network=load(safe(credential_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'credential R1 namespace differs '+label)
    if label in ('sdk-callsite-tests','sdk-multi-tests','sdk-caller-tests','integration-tests','application-tests'):
        active=load(safe(credential_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'credential R1 active namespace differs '+label)
need(load(safe(credential_root,'memory-before.json'))['vmstat']==load(safe(credential_root,'memory-after.json'))['vmstat'],'credential R1 OOM differs')
r2_summary=load(safe(r2_root,'summary.json'));need(r2_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and r2_summary['new_runtime_outcomes']==0 and r2_summary['typecheck_diagnosis']['azure_only'] is True and not r2_summary['typecheck_diagnosis']['other_diagnostics'],'R2 disposition differs')
need({k:v['status'] for k,v in r2_summary['groups'].items()}=={'affected-lint':'PASS','configuration-retry-selector':'REUSED_VERIFIED_R1_NOT_EXECUTED','deployment-wire':'REUSED_VERIFIED_R1_NOT_EXECUTED','full-manager-lint':'PASS','full-manager-typecheck':'BLOCKED','legacy-caller-wire':'PASS','reusable-wire':'REUSED_VERIFIED_R1_NOT_EXECUTED','transport-compile':'PASS'},'R2 group statuses differ')
r2_receipts=[json.loads(line) for line in safe(r2_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(r2_receipts)==len({r['name'] for r in r2_receipts})==8,'R2 receipt coverage differs')
for receipt in r2_receipts:
    label=receipt['name'];need(receipt['exit']==(2 if label=='full-manager-typecheck' else 0),'R2 command exit differs '+label)
    for stream in ('stdout','stderr'):need(r2_entries[label+'.'+stream]==receipt[stream+'_sha256'],'R2 output digest differs '+label)
    network=load(safe(r2_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'R2 namespace differs '+label)
    if label=='sdk-caller-tests':
        active=load(safe(r2_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'R2 active namespace differs')
r1_summary=load(safe(r1_root,'summary.json'));need(r1_summary['status']=='INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED' and r1_summary['new_runtime_outcomes']==0,'R1 status differs')
r1_groups=r1_summary['groups']
need({k:v['status'] for k,v in r1_groups.items()}=={'affected-lint':'PASS','configuration-retry-selector':'PASS','deployment-wire':'PASS','full-manager-lint':'PASS','full-manager-typecheck':'BLOCKED','legacy-caller-wire':'BLOCKED','reusable-wire':'PASS','transport-compile':'PASS'},'R1 group statuses differ')
r1_receipts=[json.loads(line) for line in safe(r1_root,'command-receipts.jsonl').read_bytes().splitlines()]
need(len(r1_receipts)==len({r['name'] for r in r1_receipts})==12,'R1 command receipt coverage differs')
for receipt in r1_receipts:
    label=receipt['name'];need(receipt['exit']==({'full-manager-typecheck':2,'sdk-caller-syntax':1}.get(label,0)),'R1 exit differs '+label)
    for stream in ('stdout','stderr'):need(r1_entries[label+'.'+stream]==receipt[stream+'_sha256'],'R1 output digest differs '+label)
    network=load(safe(r1_root,label+'-namespace.json'));need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'R1 namespace differs '+label)
    if label in ('sdk-callsite-tests','sdk-multi-tests','integration-tests'):
        active=load(safe(r1_root,label+'-loopback-active.json'));need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in active['routes4']+active['routes6']),'R1 active namespace differs '+label)
verify_candidate()
source=safe(submission_root,'driver.sh').read_text();blocks=re.findall(r"^python3[^\n]*<<'PY'[^\n]*\n(.*?)^PY$",source,re.M|re.S);need(len(blocks)==2,'submission controller count differs')
submission_ast=ast.parse(blocks[0]);scope={**globals(),'run':submission_root}
exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),scope)
report=load(safe(submission_root,'sdk-caller-observations.json'));events=[json.loads(l) for l in safe(submission_root,'sdk-caller-events.jsonl').read_bytes().splitlines()]
result=scope['qualify_callers'](report,events);need(result==load(safe(submission_root,'sdk-caller-summary.json')) and result['qualified']==162,'submission replay differs')
write('accepted-submission-baseline.json',{'status':'HISTORICAL_BASELINE_REVALIDATED_NOT_CURRENT_CREDIT','report':result});del scope,report,events
r2_scope={**globals(),'run':r2_root};exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),r2_scope)
r2_result=r2_scope['qualify_callers'](load(safe(r2_root,'sdk-caller-observations.json')),[json.loads(l) for l in safe(r2_root,'sdk-caller-events.jsonl').read_bytes().splitlines()]);need(r2_result==load(safe(r2_root,'sdk-caller-summary.json'))==r2_summary['groups']['legacy-caller-wire']['result'],'R2 caller replay differs')
write('milestone-r2-caller-baseline.json',{'status':'VERIFIED_R2_NOT_EXECUTED','result':r2_result});del r2_scope
# The actual production tree is reconstructed in this invocation's scratch, never
# in the integration checkout or any historical candidate. Keep exact source receipts.
accepted=load(safe(submission_root,'callsite-compiled.json'))
accepted_src={k:safe(work,k).read_bytes() for k,v in accepted.items() if v['kind']=='file' and k.endswith('.ts') and not k.startswith(('node_modules/','emitted/'))}
need(len(accepted_src)==35,'accepted source count differs')
tracked={}
for entry in ns['git']('ls-tree','-r','-z',INTEGRATION_DOCS,'--','ts/nni_manager').split(b'\0'):
    if not entry:continue
    meta,full=entry.split(b'\t',1);mode,kind,blob=meta.decode().split();rel=full.decode().removeprefix('ts/nni_manager/')
    need(mode in ('100644','100755') and kind=='blob' and rel not in tracked and not PurePosixPath(rel).is_absolute() and '..' not in PurePosixPath(rel).parts and not rel.startswith(('node_modules/','dist/','emitted/')),'unexpected tracked manager path '+rel)
    tracked[rel]=blob
seen=set()
with tarfile.open(fileobj=io.BytesIO(ns['git']('archive',INTEGRATION_DOCS,'ts/nni_manager')),mode='r:') as tar:
    for member in tar:
        if member.isdir():continue
        need(member.isfile() and member.name.startswith('ts/nni_manager/'),'nonregular manager archive path')
        rel=member.name.removeprefix('ts/nni_manager/');need(rel in tracked and rel not in seen,'unexpected manager archive member '+rel);seen.add(rel)
        raw=tar.extractfile(member).read();need(hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()==tracked[rel],'manager blob differs '+rel)
        dest=work/rel;dest.parent.mkdir(parents=True,exist_ok=True);need(not dest.is_symlink() and dest.parent.resolve().is_relative_to(work),'manager overlay escapes')
        if rel in ('package.json','package-lock.json'):need(dest.read_bytes()==raw,'approved graph differs '+rel)
        else:dest.write_bytes(raw)
need(seen==set(tracked),'manager tree coverage differs')
for rel,raw in accepted_src.items():
    dest=work/rel;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(raw)
# Use the exact accepted training-service callers (not the generated JS fixtures).
caller_rows=load(safe(submission_root,'caller-source-identities.json'));need(len(caller_rows)==11,'accepted caller source count differs')
for row in caller_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');raw=safe(submission_root,row['archive']).read_bytes()
    need(sha(raw)==row['sha256']==submission_entries[row['archive']] and tracked[rel]==row['original_git_blob'],'accepted caller source differs '+rel)
    (work/rel).write_bytes(raw)

# Public generated SDK request capture: no private SDK imports and no native HTTP.
# Per-call capture has no shared mutable request state. The public httpApi seam
# terminates with a private sentinel before any network transport can run.
public_builder='''type FactoryMethod = (fields: Readonly<Record<string, unknown>>) => Promise<unknown>;
type Factory = Record<string, FactoryMethod>;
type Constructor = new (configuration: unknown) => Factory;
const sdkRequire = createRequire(__filename);
function invalid(): never { throw new HttpBudgetError('invalid'); }
function createSdkBuilder(origin: string): KubernetesRequestBuilder {
    const pkg = sdkRequire('@kubernetes/client-node/package.json') as { version: string };
    if (pkg.version !== '2.0.2') { return invalid(); }
    const sdk = sdkRequire('@kubernetes/client-node') as {
        createConfiguration: (options: unknown) => unknown;
        ServerConfiguration: new (origin: string, variables: object) => unknown;
        AppsV1Api: Constructor; CoreV1Api: Constructor; StorageV1Api: Constructor; CustomObjectsApi: Constructor;
    };
    const families = { apps: sdk.AppsV1Api, core: sdk.CoreV1Api, storage: sdk.StorageV1Api, custom: sdk.CustomObjectsApi };
    const allowed = new Set(['storage/listStorageClass', 'apps/createNamespacedDeployment', 'apps/deleteNamespacedDeployment',
        'core/createNamespacedConfigMap', 'core/createNamespacedPersistentVolumeClaim', 'core/createNamespacedSecret',
        'custom/createNamespacedCustomObject', 'custom/getNamespacedCustomObject', 'custom/deleteCollectionNamespacedCustomObject']);
    return async (plan: KubernetesRequestPlan): Promise<KubernetesRequestContext> => {
        if (!allowed.has(plan.family + '/' + plan.operation)) { return invalid(); }
        const stop = new Error('NNI request projection');
        let captured: KubernetesRequestContext | undefined;
        let calls = 0;
        const configuration = sdk.createConfiguration({ baseServer: new sdk.ServerConfiguration(origin, {}), authMethods: {}, middleware: [],
            httpApi: { send(context: KubernetesRequestContext): never { calls++; captured = context; throw stop; } } });
        const factory = new families[plan.family](configuration);
        try { await factory[plan.operation](plan.fields); }
        catch (error) { if (error === stop && calls === 1 && captured !== undefined) { return captured; } throw error; }
        return invalid();
    };
}

'''
changed=set(accepted_src)|{r['path'].removeprefix('ts/nni_manager/') for r in caller_rows if r['sha256']!=r['original_sha256']}
def change(rel,fn):
    p=safe(work,rel);before=p.read_text();after=fn(before);need(before!=after,'integration patch had no effect '+rel);p.write_text(after);changed.add(rel)
def rep(s,a,b,count=1):
    need(s.count(a)==count,'integration replacement differs '+a[:120]);return s.replace(a,b)
rel='common/httpKubernetesDeploymentBindingCandidate.ts'
def public_patch(s):
    start=s.index('type FactoryMethod =');end=s.index('// Only the selected, already-loaded KubeConfig projection')
    return (s[:start]+public_builder+s[end:]).replace('// Internal SDK 2.0.2 request factories: never call makeApiClient or a native SDK authenticator.\n// Explicit positional contracts; no source-code parsing, arbitrary method dispatch or native HTTP.', '// Public generated API capture; no native SDK network or authentication dispatch.')
change(rel,public_patch)
# Attach the accepted read-only retry loop only when the manager supplies the
# bounded policy. Historical static fixture bindings retain their zero budget.
def retry_patch(s):
    s=rep(s,'import type { OwnedJsonResponse }', "import { ownedAuthorizedReadOnlyJsonGetWithRetry } from './httpOwnedJsonGet';\nimport type { OwnedJsonResponse }")
    s=rep(s,'    readonly teardownMs: number;', "    readonly teardownMs: number;\n    readonly retry?: { readonly statuses: readonly number[]; readonly baseMs: number; readonly capMs: number };")
    return rep(s,"            return direct !== undefined ? ownedPhasedKubernetesApiJsonGet(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, false, token) :\n                ownedPhasedKubernetesApiProxyJsonGet(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, false, token);", """            const attempt = (additional: boolean, bearer?: string): Promise<OwnedJsonResponse> =>
                direct !== undefined ? ownedPhasedKubernetesApiJsonGet(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, additional, bearer) :
                    ownedPhasedKubernetesApiProxyJsonGet(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, additional, bearer);
            if (scope.retry === undefined) { return attempt(false, token); }
            return ownedAuthorizedReadOnlyJsonGetWithRetry(budget, attempt, { baseMs: scope.retry.baseMs, capMs: scope.retry.capMs },
                { transientStatuses: scope.retry.statuses }, token);""")
change(rel,retry_patch)
change('common/httpKubernetesReusableBindingCandidate.ts',lambda s:rep(rep(s,'    readonly operationTimeoutMs: number;', '    readonly operationTimeoutMs: number;\n    readonly additionalDispatches?: number;'),'new AdditionalDispatchBudget(0)','new AdditionalDispatchBudget(settings.additionalDispatches ?? 0)'))
change('common/httpKubernetesReusableBindingCandidate.ts',lambda s:rep(s,'const settings = Object.freeze({ ...scope, environment: Object.freeze({ ...scope.environment }) });','const settings = Object.freeze({ ...scope, environment: Object.freeze({ ...scope.environment }), retry: scope.retry === undefined ? undefined : Object.freeze({ ...scope.retry, statuses: Object.freeze([...scope.retry.statuses]) }) });'))
# Isolate reusable environment deletion authorization from trial deletion. A
# binding can authorize exactly one child selector kind, never both or an empty map.
change('common/httpKubernetesCallsiteCandidate.ts',lambda s:rep(rep(s,'private readonly app: string, private readonly experiment: string, route?: KubernetesCrdRoute)',"private readonly app: string, private readonly experiment: string, route?: KubernetesCrdRoute,\n        private readonly selectorKind: 'trialId' | 'envId' = 'trialId')"),"!['app', 'expId', 'trialId'].includes(key)","!['app', 'expId', this.selectorKind].includes(key)"))
change('common/httpKubernetesCallsiteCandidate.ts',lambda s:rep(s,'labels.size < 2 || labels.size > 3 ||','labels.size < 2 || labels.size > 3 || (this.selectorKind === \'envId\' && labels.size !== 3) ||'))
change('common/httpKubernetesClientMigrationCandidate.ts',lambda s:rep(rep(s,'    readonly experiment: string;','    readonly experiment: string;\n    readonly selectorKind?: \'trialId\' | \'envId\';'),'b.app, b.experiment, this.route);','b.app, b.experiment, this.route, b.selectorKind);'))
# Compose actual callers through one manager-scoped gate. This is a static
# loaded-config integration draft; dynamic credential owners must be integrated
# before this source is eligible for publication. Never silently fall back.
bootstrap="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { homedir } from 'node:os';\nimport { getLogger } from './log';\nimport { TransportResourceGate } from './httpResourceGate';\nimport { createKubernetesReusableBinding, KubernetesReusableBinding } from './httpKubernetesReusableBindingCandidate';\nimport { loadOwnedKubernetesConfig } from './httpKubernetesConfigCandidate';\n\nexport const managerTransportGate = new TransportResourceGate();\n\nexport function createManagerKubernetesBinding(experiment: string, selectorKind: 'trialId' | 'envId'): KubernetesReusableBinding {\n    const config = loadOwnedKubernetesConfig(process.env, homedir());\n    const logger = getLogger('KubernetesTransport');\n    let warned = false;\n    const deployment = createKubernetesReusableBinding(config, { gate: managerTransportGate, app: 'nni-kubernetes-trial', experiment,\n        environment: { ...process.env }, allowInsecureApi: config.getCurrentCluster()?.skipTLSVerify === true, operationTimeoutMs: 120000,\n        responseBytes: 32 * 1024 * 1024, teardownMs: 10000, additionalDispatches: 2,\n        retry: { statuses: [408, 429, 500, 502, 503, 504], baseMs: 250, capMs: 5000 },\n        warn: message => { if (!warned) { warned = true; logger.warning(message); } } });\n    return Object.freeze({ ...deployment, binding: Object.freeze({ ...deployment.binding, selectorKind }) });\n}\n"
rel='common/httpKubernetesManagerBinding.ts';need(absent(work/rel),'manager binding already exists');(work/rel).write_text(bootstrap);changed.add(rel)
raw_loader="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { closeSync, constants, fstatSync, openSync, readSync } from 'node:fs';\nimport { isIP } from 'node:net';\nimport { delimiter, dirname, resolve } from 'node:path';\nimport { TextDecoder } from 'node:util';\nimport { load } from 'js-yaml';\nimport { bearerAuthorizationHeaders } from './httpBearerAuthorization';\nimport { HttpBudgetError } from './httpOperationBudget';\nimport type { LoadedKubernetesConfig } from './httpKubernetesDeploymentBindingCandidate';\n\ntype Row = Record<string, unknown>;\ntype Named = { value: Row; directory: string };\nconst limit = 1024 * 1024;\nfunction invalid(): never { throw new HttpBudgetError('invalid'); }\nfunction object(value: unknown): Row {\n    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }\n    return value as Row;\n}\nfunction text(value: unknown): string {\n    if (typeof value !== 'string' || value.length === 0 || value.length > limit || value.includes('\\0')) { return invalid(); }\n    return value;\n}\nfunction optional(value: unknown): string | undefined { return value === undefined ? undefined : text(value); }\nfunction file(path: string): Buffer {\n    let fd: number | undefined;\n    try {\n        fd = openSync(path, constants.O_RDONLY | constants.O_NONBLOCK);\n        const info = fstatSync(fd);\n        if (!info.isFile() || info.size > limit) { return invalid(); }\n        const buffer = Buffer.alloc(limit + 1);\n        let offset = 0;\n        while (offset < buffer.length) {\n            const count = readSync(fd, buffer, offset, buffer.length - offset, null);\n            if (count === 0) { break; }\n            offset += count;\n        }\n        if (offset > limit || offset === 0) { return invalid(); }\n        return buffer.subarray(0, offset);\n    } catch { return invalid(); }\n    finally { if (fd !== undefined) { closeSync(fd); } }\n}\nfunction utf8(bytes: Buffer): string {\n    try { return new TextDecoder('utf-8', { fatal: true }).decode(bytes); } catch { return invalid(); }\n}\nfunction terminalNewline(value: string): string {\n    return value.endsWith('\\r\\n') ? value.slice(0, -2) : value.endsWith('\\n') ? value.slice(0, -1) : value;\n}\nfunction tokenFile(path: string): string {\n    const value = terminalNewline(utf8(file(path)));\n    bearerAuthorizationHeaders(value);\n    return value;\n}\nfunction data(row: Named, inline: string, local: string): string | undefined {\n    const a = optional(row.value[inline]), b = optional(row.value[local]);\n    if (a !== undefined && b !== undefined) { return invalid(); }\n    return b === undefined ? a : file(resolve(row.directory, b)).toString('base64');\n}\nfunction selected(cluster: NonNullable<ReturnType<LoadedKubernetesConfig['getCurrentCluster']>>,\n    user: NonNullable<ReturnType<LoadedKubernetesConfig['getCurrentUser']>>,\n    namespace: string | undefined): LoadedKubernetesConfig {\n    const c = Object.freeze(cluster), u = Object.freeze(user);\n    const ctx = Object.freeze({ name: 'selected', cluster: c.name, user: u.name, namespace });\n    return Object.freeze({ getCurrentCluster: () => c, getCurrentUser: () => u,\n        getCurrentContext: () => ctx.name, getContexts: () => [ctx] });\n}\n/** Raw selected configuration, never call SDK loading/authentication or read unselected credentials.\n * Explicit unsupported providers remain blocking until their owned integration is implemented. */\nexport function loadOwnedKubernetesConfig(environment: NodeJS.ProcessEnv, home: string): LoadedKubernetesConfig {\n    if (environment['KUBERNETES_SERVICE_HOST'] !== undefined) {\n        const host = text(environment['KUBERNETES_SERVICE_HOST']), port = text(environment['KUBERNETES_SERVICE_PORT']);\n        if (!(isIP(host) || /^[A-Za-z0-9.-]+$/.test(host)) || !/^[0-9]+$/.test(port) || Number(port) < 1 || Number(port) > 65535) { return invalid(); }\n        const root = resolve(environment['KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT'] ?? '/var/run/secrets/kubernetes.io/serviceaccount');\n        return selected({ name: 'cluster', server: 'https://' + (isIP(host) === 6 ? '[' + host + ']' : host) + ':' + port,\n            caData: file(resolve(root, 'ca.crt')).toString('base64') },\n            { name: 'user', token: tokenFile(resolve(root, 'token')) }, terminalNewline(utf8(file(resolve(root, 'namespace')))));\n    }\n    const explicit = environment['KUBECONFIG'];\n    const paths = explicit === undefined || explicit === '' ? [resolve(home, '.kube/config')] : explicit.split(delimiter).filter(Boolean).map(p => resolve(p));\n    if (paths.length === 0 || paths.length > 32) { return invalid(); }\n    const maps = { clusters: new Map<string, Named>(), users: new Map<string, Named>(), contexts: new Map<string, Named>() };\n    let current: string | undefined;\n    for (const path of paths) {\n        let raw: Row;\n        try { raw = object(load(utf8(file(path)))); } catch { return invalid(); }\n        if (raw['kind'] !== 'Config' || raw['apiVersion'] !== 'v1') { return invalid(); }\n        const name = raw['current-context'];\n        if (name !== undefined && name !== '' && current === undefined) { current = text(name); }\n        for (const [group, field] of [['clusters', 'cluster'], ['users', 'user'], ['contexts', 'context']] as const) {\n            const entries = raw[group] ?? [];\n            if (!Array.isArray(entries) || entries.length > 1024) { return invalid(); }\n            const seen = new Set<string>();\n            for (const entry of entries) {\n                const row = object(entry), key = text(row['name']);\n                if (seen.has(key)) { return invalid(); }\n                seen.add(key);\n                const value = object(row[field]);\n                if (!maps[group].has(key)) { maps[group].set(key, { value, directory: dirname(path) }); }\n            }\n        }\n    }\n    const ctx = current === undefined ? undefined : maps.contexts.get(current);\n    if (!ctx) { return invalid(); }\n    const cn = text(ctx.value['cluster']), un = text(ctx.value['user']);\n    const cluster = maps.clusters.get(cn), user = maps.users.get(un);\n    if (!cluster || !user) { return invalid(); }\n    const u = user.value, c = cluster.value;\n    // Reject before resolving any selected credential file. Do not invoke native SDK auth.\n    if (['exec', 'auth-provider', 'username', 'password', 'as', 'as-uid', 'as-groups', 'as-user-extra'].some(key => u[key] !== undefined) ||\n        c['tls-server-name'] !== undefined || u['token-file'] !== undefined ||\n        (u['token'] !== undefined && u['tokenFile'] !== undefined)) { return invalid(); }\n    const skip = c['insecure-skip-tls-verify'];\n    if (skip !== undefined && typeof skip !== 'boolean') { return invalid(); }\n    const server = text(c['server']);\n    let url: URL;\n    try { url = new URL(server); } catch { return invalid(); }\n    if (url.protocol !== 'https:' || url.username || url.password || url.pathname !== '/' || url.search || url.hash) { return invalid(); }\n    const token = u['tokenFile'] === undefined ? optional(u['token']) : tokenFile(resolve(user.directory, text(u['tokenFile'])));\n    if (token !== undefined) { bearerAuthorizationHeaders(token); }\n    return selected({ name: cn, server, skipTLSVerify: skip, proxyUrl: optional(c['proxy-url']),\n        caData: data(cluster, 'certificate-authority-data', 'certificate-authority') },\n        { name: un, token, certData: data(user, 'client-certificate-data', 'client-certificate'),\n            keyData: data(user, 'client-key-data', 'client-key') }, optional(ctx.value['namespace']));\n}\n"
rel='common/httpKubernetesConfigCandidate.ts';need(absent(work/rel),'raw configuration helper already exists');(work/rel).write_text(raw_loader);changed.add(rel)
# Router/factory composition: allocate only for the selected Kubernetes service,
# close a newly constructed binding if the actual service constructor throws.
change('training_service/reusable/routerTrainingService.ts',lambda s:rep(rep(rep(s,"import { delay } from 'common/utils';","import { delay } from 'common/utils';\nimport { getExperimentId } from 'common/experimentStartupInfo';\nimport { createManagerKubernetesBinding } from 'common/httpKubernetesManagerBinding';"),'instance.internalTrainingService = new KubeflowTrainingService();',"const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n            try { instance.internalTrainingService = new KubeflowTrainingService(binding); } catch (error) { binding.close(); throw error; }"),'instance.internalTrainingService = new FrameworkControllerTrainingService();',"const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n            try { instance.internalTrainingService = new FrameworkControllerTrainingService(binding); } catch (error) { binding.close(); throw error; }"))
change('training_service/reusable/environments/environmentServiceFactory.ts',lambda s:rep(rep(rep(s,'export async function createEnvironmentService',"import { createManagerKubernetesBinding } from 'common/httpKubernetesManagerBinding';\n\nexport async function createEnvironmentService"),"case 'kubeflow':\n            return new KubeflowEnvironmentService(configAsAny, info);","case 'kubeflow': {\n            const binding = createManagerKubernetesBinding(info.experimentId, 'envId');\n            try { return new KubeflowEnvironmentService(configAsAny, info, binding); } catch (error) { binding.close(); throw error; }\n        }"),"case 'frameworkcontroller':\n            return new FrameworkControllerEnvironmentService(configAsAny, info);","case 'frameworkcontroller': {\n            const binding = createManagerKubernetesBinding(info.experimentId, 'envId');\n            try { return new FrameworkControllerEnvironmentService(configAsAny, info, binding); } catch (error) { binding.close(); throw error; }\n        }"))
base='training_service/reusable/environments/kubernetes/'
change(base+'kubernetesEnvironmentService.ts',lambda s:rep(rep(rep(s,"import path from 'path';","import path from 'path';\nimport type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';"),'constructor(_config: any, info: ExperimentStartupInfo) {','constructor(_config: any, info: ExperimentStartupInfo, protected readonly deployment: KubernetesReusableBinding) {'),'this.genericK8sClient = new GeneralK8sClient();',"if (deployment.binding.app !== this.NNI_KUBERNETES_TRIAL_LABEL || deployment.binding.experiment !== info.experimentId || deployment.binding.selectorKind !== 'envId' || deployment.snapshot().closed) {\n            throw new Error('Invalid Kubernetes environment binding');\n        }\n        this.genericK8sClient = new GeneralK8sClient(deployment.binding);\n        this.genericK8sClient.setNamespace = _config.namespace ?? deployment.namespace;"))
for name,config in [('kubeflow','KubeflowConfig'),('frameworkcontroller','FrameworkControllerConfig')]:
    rel=base+name+'EnvironmentService.ts'
    def adapt(s):
        s=rep(s,"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';")
        s=rep(s,'constructor(config: '+config+', info: ExperimentStartupInfo) {\n        super(config, info);','constructor(config: '+config+', info: ExperimentStartupInfo, deployment: KubernetesReusableBinding) {\n        super(config, info, deployment);')
        if name=='kubeflow':s=rep(s,'this.config.operator, this.config.apiVersion);','this.config.operator, this.config.apiVersion, this.deployment.binding);')
        else:s=rep(s,'FrameworkControllerClientFactory.createClient(this.config.namespace);','FrameworkControllerClientFactory.createClient(this.config.namespace ?? deployment.namespace, this.deployment.binding);')
        s=s.replace('this.config.namespace ?? "default"','this.config.namespace ?? deployment.namespace')
        # Do not publish a workload after an unsuccessful storage upload.
        s=rep(s,'        environment.trackingUrl = trialJobOutputUrl;',"        if (!trialJobOutputUrl) { throw new Error('Environment upload failed'); }\n        environment.trackingUrl = trialJobOutputUrl;")
        return s
    change(rel,adapt)
# Await all reusable poll operations, preserve terminal states, and reject malformed
# status without dereferencing an untrusted JSON object.
status_helper="""// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

type JobStatus = 'WAITING' | 'RUNNING' | 'FAILED' | 'SUCCEEDED';
function record(value: unknown): Record<string, unknown> | undefined {
    return value !== null && typeof value === 'object' && !Array.isArray(value) ? value as Record<string, unknown> : undefined;
}
export function readKubernetesEnvironmentStatus(job: unknown, framework: boolean): JobStatus | undefined {
    const root = record(job);
    if (!root) { throw new Error('Invalid Kubernetes job response'); }
    if (root['status'] === undefined) { return undefined; }
    const status = record(root['status']);
    if (!status) { throw new Error('Invalid Kubernetes job status'); }
    if (framework) {
        switch (status['state']) {
            case 'AttemptCreationPending': case 'AttemptCreationRequested': case 'AttemptPreparing': return 'WAITING';
            case 'AttemptRunning': return 'RUNNING';
            case 'Completed': {
                const completion = record(record(record(status['attemptStatus'])?.['completionStatus'])?.['type']);
                if (completion?.['name'] === 'Succeeded') { return 'SUCCEEDED'; }
                if (completion?.['name'] === 'Failed') { return 'FAILED'; }
                throw new Error('Invalid FrameworkController completion status');
            }
            default: return undefined;
        }
    }
    if (status['conditions'] === undefined) { return undefined; }
    if (!Array.isArray(status['conditions'])) { throw new Error('Invalid Kubernetes job conditions'); }
    const conditions = status['conditions'] as unknown[];
    if (conditions.length === 0) { return undefined; }
    const latest = record(conditions[conditions.length - 1]);
    if (!latest || typeof latest['type'] !== 'string') { throw new Error('Invalid Kubernetes job condition'); }
    switch (latest['type']) {
        case 'Created': return 'WAITING';
        case 'Running': return 'RUNNING';
        case 'Failed': return 'FAILED';
        case 'Succeeded': return 'SUCCEEDED';
        default: return undefined;
    }
}
"""
rel='common/httpKubernetesEnvironmentStatus.ts';need(absent(work/rel),'status helper already exists');(work/rel).write_text(status_helper);changed.add(rel)
for name,framework in [('kubernetes',False),('frameworkcontroller',True)]:
    rel=base+name+'EnvironmentService.ts'
    def adapt_poll(s):
        start=s.index('    public async refreshEnvironmentsStatus(environments: EnvironmentInformation[]): Promise<void> {')
        end=s.index('\n    }',start)+len('\n    }')
        method="""    public async refreshEnvironmentsStatus(environments: EnvironmentInformation[]): Promise<void> {
        const client = this.kubernetesCRDClient;
        if (!client) { throw new Error('Kubernetes CRD client not initialized'); }
        const pending = environments.filter(environment => !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status));
        const outcomes = await Promise.allSettled(pending.map(async environment => {
            const name = ('nniexp' + this.experimentId + 'env' + environment.id).toLowerCase();
            const status = readKubernetesEnvironmentStatus(await client.getKubernetesJob(name), FRAMEWORK);
            if (status !== undefined && !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status)) {
                environment.setStatus(status);
            }
        }));
        if (outcomes.some(outcome => outcome.status === 'rejected')) { throw new Error('Kubernetes environment status collection failed'); }
    }""".replace('FRAMEWORK','true' if framework else 'false')
        s=s[:start]+method+s[end:]
        if framework:s=s.replace('import { FrameworkControllerJobStatus, FrameworkControllerTrialConfigTemplate,\n     FrameworkControllerJobCompleteStatus }', 'import { FrameworkControllerTrialConfigTemplate }')
        else:s=s.replace("import { KubeflowJobStatus } from 'training_service/kubernetes/kubeflow/kubeflowConfig';\n",'')
        return rep(s,"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport { readKubernetesEnvironmentStatus } from 'common/httpKubernetesEnvironmentStatus';")
    change(rel,adapt_poll)
# Explicit reusable lifecycle closure through the real dispatcher; all existing
# non-Kubernetes services keep their existing behavior through the default method.
change('training_service/reusable/environment.ts',lambda s:rep(s,'export abstract class EnvironmentService {','export abstract class EnvironmentService {\n\n    public closeTransport(): void { return; }'))
change(base+'kubernetesEnvironmentService.ts',lambda s:rep(s,'    public get environmentMaintenceLoopInterval(): number {','    public override closeTransport(): void { this.deployment.close(); }\n\n    public get environmentMaintenceLoopInterval(): number {'))
change('training_service/reusable/trialDispatcher.ts',lambda s:rep(s,'    public async cleanUp(): Promise<void> {\n        if (this.commandEmitter',"    public async cleanUp(): Promise<void> {\n        try { await this.cleanUpOwned(); } finally {\n            for (const service of this.environmentServiceList) { service.closeTransport(); }\n        }\n    }\n\n    private async cleanUpOwned(): Promise<void> {\n        if (this.commandEmitter"))
# Avoid early Promise.all rejection abandoning a constructed sibling service.
change('training_service/reusable/trialDispatcher.ts',lambda s:rep(s,'        this.environmentServiceList = await Promise.all(servicePromises);',"""        const constructed = await Promise.allSettled(servicePromises);
        if (constructed.some(result => result.status === 'rejected')) {
            for (const result of constructed) { if (result.status === 'fulfilled') { result.value.closeTransport(); } }
            throw new Error('Environment service construction failed');
        }
        this.environmentServiceList = constructed.flatMap(result => result.status === 'fulfilled' ? [result.value] : []);"""))
# Retain a selected context namespace when no NNI-specific namespace is supplied.
for rel in ('training_service/kubernetes/kubeflow/kubeflowTrainingService.ts','training_service/kubernetes/frameworkcontroller/frameworkcontrollerTrainingService.ts'):
    def selected_namespace(s):
        return s.replace('?? "default"', '?? this.deployment.namespace').replace('namespace = namespace ? namespace : "default";','namespace = namespace ?? this.deployment.namespace;')
    change(rel,selected_namespace)

# R2: actual NNIManager legacy start/resume and metadata constructors must own
# a trial binding. The same binding is closed if service construction fails.
rel='core/nnimanager.ts';need(tracked[rel]=='c84736036311fdaa071b3e2b3f7d599cf3880271','manager source identity differs')
def manager_composition(s):
    s=rep(s,"import { getExperimentId } from '../common/experimentStartupInfo';","import { getExperimentId } from '../common/experimentStartupInfo';\nimport { createManagerKubernetesBinding } from 'common/httpKubernetesManagerBinding';")
    for expr in ('kubeflowModule.KubeflowTrainingService','fcModule.FrameworkControllerTrainingService'):
        s=rep(s,'                    this.trainingService = new '+expr+'();',"                    const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n                    try { this.trainingService = new "+expr+"(binding); } catch (error) { binding.close(); throw error; }")
    for expr in ('module_.KubeflowTrainingService','module_.FrameworkControllerTrainingService'):
        s=rep(s,'            return new '+expr+'();',"            const binding = createManagerKubernetesBinding(getExperimentId(), 'trialId');\n            try { return new "+expr+"(binding); } catch (error) { binding.close(); throw error; }")
    return s
change(rel,manager_composition)
change(base+'frameworkcontrollerEnvironmentService.ts',lambda s:rep(s,'namespace: this.config.namespace ?? deployment.namespace,','namespace: this.config.namespace ?? this.deployment.namespace,'))

# Reconstruct the exact R2 source identities before changing any credential behavior.
prior_r2_rows=load(safe(r2_root,'integrated-source-identities.json'))
need(len(prior_r2_rows)==len(changed)==49 and {r['path'].removeprefix('ts/nni_manager/') for r in prior_r2_rows}==changed,'R2 source overlay set differs')
for row in prior_r2_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(r2_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'R2 reconstructed source differs '+rel)
credential_patches={'common/httpKubernetesConfigCandidate.ts': [('    namespace: string | undefined): LoadedKubernetesConfig {', '    namespace: string | undefined, readBearer?: () => string): LoadedKubernetesConfig {'), ('        getCurrentContext: () => ctx.name, getContexts: () => [ctx] });', '        getCurrentContext: () => ctx.name, getContexts: () => [ctx], readBearer });'), ("        return selected({ name: 'cluster', server:", "        const readBearer = (): string => tokenFile(resolve(root, 'token'));\n        return selected({ name: 'cluster', server:"), ("            { name: 'user', token: tokenFile(resolve(root, 'token')) }, terminalNewline(utf8(file(resolve(root, 'namespace')))));", "            { name: 'user', token: readBearer() }, terminalNewline(utf8(file(resolve(root, 'namespace')))), readBearer);"), ("    const token = u['tokenFile'] === undefined ? optional(u['token']) : tokenFile(resolve(user.directory, text(u['tokenFile'])));", "    const tokenPath = u['tokenFile'] === undefined ? undefined : resolve(user.directory, text(u['tokenFile']));\n    const readBearer = tokenPath === undefined ? undefined : (): string => tokenFile(tokenPath);\n    const token = readBearer === undefined ? optional(u['token']) : readBearer();"), ("            keyData: data(user, 'client-key-data', 'client-key') }, optional(ctx.value['namespace']));", "            keyData: data(user, 'client-key-data', 'client-key') }, optional(ctx.value['namespace']), readBearer);")], 'common/httpKubernetesDeploymentBindingCandidate.ts': [('    getContexts(): SelectedContext[];', '    getContexts(): SelectedContext[];\n    readonly readBearer?: () => string;'), ('    readonly retry?: { readonly statuses: readonly number[]; readonly baseMs: number; readonly capMs: number };', '    readonly retry?: { readonly statuses: readonly number[]; readonly baseMs: number; readonly capMs: number };\n    readonly refreshBearer?: (budget: HttpOperationBudget) => Promise<string>;'), ('{ transientStatuses: scope.retry.statuses }, token);', '{ transientStatuses: scope.retry.statuses, refreshBearer: scope.refreshBearer }, token);')], 'common/httpKubernetesReusableBindingCandidate.ts': [('    const c = Object.freeze({ ...cluster }), u = Object.freeze({ ...user }), ctx = Object.freeze({ ...contexts[0] });', "    const c = Object.freeze({ ...cluster }), u = Object.freeze({ ...user }), ctx = Object.freeze({ ...contexts[0] });\n    const reader = config.readBearer;\n    if (reader !== undefined && typeof reader !== 'function') { throw new HttpBudgetError('invalid'); }"), ('                const operation = createKubernetesDeploymentBinding(selected, { ...settings, budget });', "                // Resolve the selected credential before each independent send; never fall back to the initial snapshot.\n                const readCurrent = (owner: HttpOperationBudget): string => {\n                    owner.remainingMs();\n                    if (reader === undefined) { throw new HttpBudgetError('invalid'); }\n                    const value = reader();\n                    owner.remainingMs();\n                    return value;\n                };\n                const currentBearer = reader === undefined ? undefined : readCurrent(budget);\n                const operationConfig: LoadedKubernetesConfig = reader === undefined ? selected : {\n                    ...selected, getCurrentUser: () => Object.freeze({ ...u, token: currentBearer })\n                };\n                const operation = createKubernetesDeploymentBinding(operationConfig, { ...settings, budget,\n                    refreshBearer: reader === undefined ? undefined : async owner => readCurrent(owner) });")]}
for rel,operations in credential_patches.items():
    def apply_credential_patch(source):
        for a,b in operations:source=rep(source,a,b)
        return source
    change(rel,apply_credential_patch)

credential_rows=load(safe(credential_root,'integrated-source-identities.json'))
need(len(credential_rows)==len(changed)==49 and {r['path'].removeprefix('ts/nni_manager/') for r in credential_rows}==changed,'credential R1 source overlay set differs')
for row in credential_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(credential_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'credential R1 source reconstruction differs '+rel)
# Type-only lint correction. Do not change runtime control flow or weaken lint.
change('common/httpKubernetesReusableBindingCandidate.ts',lambda s:rep(s,'async owner => readCurrent(owner)','async (owner): Promise<string> => readCurrent(owner)'))

credential_r2_rows=load(safe(credential_r2_root,'integrated-source-identities.json'))
need(len(credential_r2_rows)==len(changed)==49 and {r['path'].removeprefix('ts/nni_manager/') for r in credential_r2_rows}==changed,'credential R2 source overlay set differs')
for row in credential_r2_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(credential_r2_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'credential R2 reconstructed source differs '+rel)
provider_patches={'common/httpBearerAuthorization.ts': [[565, 565, "\n/** Explicit origin-only basic credentials; cannot express arbitrary headers. */\nexport interface BasicAuthorization {\n    readonly kind: 'basic';\n    readonly username: string;\n    readonly password: string;\n}\nexport type OriginCredential = string | BasicAuthorization;\nexport function originAuthorizationHeaders(value: OriginCredential): Record<string, string> {\n    if (typeof value === 'string') { return bearerAuthorizationHeaders(value); }\n    if (value === null || typeof value !== 'object' || value.kind !== 'basic' ||\n        Object.keys(value).some(key => !['kind', 'username', 'password'].includes(key)) ||\n        typeof value.username !== 'string' || value.username.length === 0 || value.username.includes(':') ||\n        typeof value.password !== 'string' || /[\\x00-\\x1f\\x7f]/.test(value.username + value.password)) { throw new HttpBudgetError('invalid'); }\n    const raw = value.username + ':' + value.password, bytes = Buffer.from(raw, 'utf8');\n    if (bytes.length > 8192 || bytes.toString('utf8') !== raw) { throw new HttpBudgetError('invalid'); }\n    return { authorization: 'Basic ' + bytes.toString('base64') };\n}\n"]], 'common/httpJsonPost.ts': [[115, 187, "import { originAuthorizationHeaders, OriginCredential } from './httpBearerAuthorization';\n"], [611, 739, 'export function prepareJsonPost(request: JsonPostRequest, bearerToken?: OriginCredential): JsonPostRequest & { readonly bytes: number } {\n'], [1349, 1398, '        originAuthorizationHeaders(bearerToken);\n'], [1463, 1569, 'export function jsonPostHeaders(request: JsonPostRequest, bearerToken?: OriginCredential): Record<string, string> {\n'], [1680, 1769, '        ...(bearerToken === undefined ? {} : originAuthorizationHeaders(bearerToken)) };\n']], 'common/httpKubernetesConfigCandidate.ts': [[318, 390, "import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization } from './httpBearerAuthorization';\nimport { createExecCredentialProvider, KubernetesCredentialProvider } from './httpKubernetesExecCredential';\n"], [2861, 2949, '    namespace: string | undefined, readBearer?: () => string, basicAuthorization?: BasicAuthorization,\n    credentialProvider?: KubernetesCredentialProvider): LoadedKubernetesConfig {\n'], [3187, 3271, '        getCurrentContext: () => ctx.name, getContexts: () => [ctx], readBearer, basicAuthorization, credentialProvider });\n'], [6395, 6536, "    if (['auth-provider', 'as', 'as-uid', 'as-groups', 'as-user-extra'].some(key => u[key] !== undefined) ||\n"], [7090, 7090, "    const basicSelected = u['username'] !== undefined || u['password'] !== undefined;\n    const execSelected = u['exec'] !== undefined;\n    if ((basicSelected || execSelected) && (u['token'] !== undefined || u['tokenFile'] !== undefined ||\n        ['client-certificate', 'client-certificate-data', 'client-key', 'client-key-data'].some(key => u[key] !== undefined) ||\n        (basicSelected && execSelected))) { return invalid(); }\n    let basic: BasicAuthorization | undefined;\n    if (basicSelected) {\n        if (typeof u['password'] !== 'string') { return invalid(); }\n        basic = Object.freeze({ kind: 'basic', username: text(u['username']), password: u['password'] });\n        originAuthorizationHeaders(basic);\n    }\n"], [7449, 7847, "    const chosenCluster = { name: cn, server, skipTLSVerify: skip, proxyUrl: optional(c['proxy-url']),\n        caData: data(cluster, 'certificate-authority-data', 'certificate-authority') };\n    const provider = execSelected ? createExecCredentialProvider(u['exec'], user.directory, environment, chosenCluster) : undefined;\n    return selected(chosenCluster, { name: un, token, certData: data(user, 'client-certificate-data', 'client-certificate'),\n        keyData: data(user, 'client-key-data', 'client-key') }, optional(ctx.value['namespace']), readBearer, basic, provider);\n"]], 'common/httpKubernetesDeploymentBindingCandidate.ts': [[169, 241, "import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization, OriginCredential } from './httpBearerAuthorization';\nimport type { KubernetesCredentialProvider } from './httpKubernetesExecCredential';\n"], [4670, 4670, '    readonly basicAuthorization?: BasicAuthorization;\n    readonly credentialProvider?: KubernetesCredentialProvider;\n'], [8322, 8395, '    const basic = config.basicAuthorization;\n    if (config.credentialProvider !== undefined || (basic !== undefined && (token !== undefined || cert !== undefined)) ||\n        (token === undefined && cert === undefined && basic === undefined)) { return invalid(); }\n'], [8463, 8463, '    if (basic !== undefined) { originAuthorizationHeaders(basic); }\n    const credential: OriginCredential | undefined = basic ?? token;\n'], [10371, 10698, '                return direct !== undefined ? ownedPhasedKubernetesApiJsonPost(gate, budget, directFactory, request.path, body, responseBytes, teardownMs, undefined, credential) :\n                    ownedPhasedKubernetesApiProxyJsonPost(gate, budget, proxyFactory, request.path, body, responseBytes, teardownMs, undefined, credential);\n'], [10818, 11124, '                return direct !== undefined ? ownedPhasedKubernetesApiJsonDelete(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, credential) :\n                    ownedPhasedProxyJsonDelete(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, credential);\n'], [11300, 11632, '                direct !== undefined ? ownedPhasedKubernetesApiJsonGet(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, additional, basic ?? bearer) :\n                    ownedPhasedKubernetesApiProxyJsonGet(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, additional, basic ?? bearer);\n']], 'common/httpKubernetesReusableBindingCandidate.ts': [[1797, 1835, "    const reader = config.readBearer, provider = config.credentialProvider, basic = config.basicAuthorization;\n    if (provider !== undefined && (reader !== undefined || basic !== undefined || u.token != null || u.certData != null || u.keyData != null)) { throw new HttpBudgetError('invalid'); }\n"], [1986, 2106, '        getCurrentContext: () => current, getCurrentCluster: () => c, getCurrentUser: () => u, getContexts: () => [ctx], basicAuthorization: basic\n'], [2784, 2908, "        validated = createKubernetesDeploymentBinding(provider === undefined ? selected : { ...selected,\n            getCurrentUser: () => Object.freeze({ ...u, token: 'nni-exec-preflight-only' }) }, { ...settings, budget: preflight, warn: () => undefined });\n"], [3993, 4187, '                const currentBearer = provider !== undefined ? await provider.read(budget, settings.gate) : reader === undefined ? undefined : readCurrent(budget);\n                const operationConfig: LoadedKubernetesConfig = reader === undefined && provider === undefined ? selected : {\n'], [4415, 4542, '                    refreshBearer: provider !== undefined ? async (owner): Promise<string> => provider.read(owner, settings.gate, currentBearer) :\n                        reader === undefined ? undefined : async (owner): Promise<string> => readCurrent(owner) });\n']], 'common/httpOwnedJsonGet.ts': [[130, 202, "import { bearerAuthorizationHeaders, originAuthorizationHeaders, OriginCredential } from './httpBearerAuthorization';\n"], [3370, 3415, '    bearerToken?: OriginCredential, wireLimit?: number\n'], [3697, 3789, '            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> =>\n'], [3897, 4000, '                    ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) }) }),\n'], [4835, 4880, '    bearerToken?: OriginCredential, wireLimit?: number\n'], [5131, 5223, '            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> =>\n'], [5331, 5434, '                    ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) }) }),\n'], [5745, 5824, '    get(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;\n'], [7192, 7237, '    bearerToken?: OriginCredential, wireLimit?: number\n'], [8079, 8124, '    bearerToken?: OriginCredential, wireLimit?: number\n'], [9175, 9281, '    post(path: string, request: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;\n'], [10156, 10242, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number\n'], [10967, 11053, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number\n'], [11847, 11933, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number\n'], [12519, 12605, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number\n'], [13605, 13696, '            ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) })\n'], [14172, 14238, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential\n'], [14951, 15017, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential\n'], [15684, 15750, '    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential\n'], [16033, 16162, '            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> => exchange.delete(requestPath, token),\n'], [16680, 16706, '    bearerToken?: OriginCredential,\n'], [17329, 17378, '        originAuthorizationHeaders(bearerToken);\n']], 'common/httpProxyHttps.ts': [[273, 345, "import { originAuthorizationHeaders, OriginCredential } from './httpBearerAuthorization';\n"], [936, 1203, '    get(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;\n    post(path: string, request: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;\n    delete(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;\n'], [12240, 12327, '    async function request(path: string, bearerToken?: OriginCredential, post?: JsonPostRequest,\n'], [13100, 13196, '            (bearerToken === undefined ? undefined : originAuthorizationHeaders(bearerToken)) :\n'], [14024, 14423, "        get: (path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken),\n        post: (path: string, body: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken, body),\n        delete: (path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken, undefined, 'DELETE'),\n"]]}
provider_source_hashes={'common/httpBearerAuthorization.ts': '67ab1d6a06c6a3df6d19174cb82cc31ede37415e9776a03558958f1bbd3512a9', 'common/httpJsonPost.ts': 'e3ebccfabdf58613fb06a2992a6b1d2f4dec2591fdc8e1f490c535084eac362b', 'common/httpKubernetesConfigCandidate.ts': '7836d5848012c99e1d30d2c276dbede797b1959a2543143f8ec83823d5f56081', 'common/httpKubernetesDeploymentBindingCandidate.ts': 'c213122c501d3501cf6b22a13e7d3689cfd80020d3046e6140f99d6fb4232d03', 'common/httpKubernetesReusableBindingCandidate.ts': 'ec8af4a7f506c89beebb4124886302877ab8ae8bb38311a5fd31a8ae8829a050', 'common/httpOwnedJsonGet.ts': '61d291be3b77eb91bc6e63e1143db0885cfdf0d16c13f7a455e27a088abc5dd7', 'common/httpProxyHttps.ts': 'a0adf07f6568d554bb6eaa57bcbe3f7b46ca39bee77f9baef5612ff73dee7c26'}
for rel,operations in provider_patches.items():
    def apply_provider_patch(source):
        for start,end,addition in reversed(operations):
            need(0<=start<=end<=len(source),'provider patch range differs');source=source[:start]+addition+source[end:]
        return source
    change(rel,apply_provider_patch);need(digest(safe(work,rel))==provider_source_hashes[rel],'provider source identity differs '+rel)
exec_source='// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { spawn } from \'node:child_process\';\nimport { resolve } from \'node:path\';\nimport { TextDecoder } from \'node:util\';\nimport { bearerAuthorizationHeaders } from \'./httpBearerAuthorization\';\nimport { HttpBudgetError, HttpOperationBudget, operationTimeouts } from \'./httpOperationBudget\';\nimport type { TransportResourceGate } from \'./httpResourceGate\';\n\nexport interface KubernetesCredentialProvider {\n    read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string>;\n}\ntype Row = Record<string, unknown>;\nconst limit = 1024 * 1024;\nfunction invalid(): never { throw new HttpBudgetError(\'invalid\'); }\nfunction object(value: unknown): Row {\n    if (value === null || typeof value !== \'object\' || Array.isArray(value)) { return invalid(); }\n    return value as Row;\n}\nfunction text(value: unknown, empty = false): string {\n    if (typeof value !== \'string\' || (!empty && value.length === 0) || value.length > 8192 || value.includes(\'\\0\')) { return invalid(); }\n    return value;\n}\nfunction parse(bytes: Buffer): Row {\n    // Duplicate JSON member names, including escaped aliases, are ambiguous.\n    const raw = new TextDecoder(\'utf-8\', { fatal: true }).decode(bytes);\n    const parsed: unknown = JSON.parse(raw);\n    const stack: (Set<string> | null)[] = [];\n    const tokens = /"(?:[^"\\\\]|\\\\.)*"|[{}\\[\\]:,]/gs;\n    let match: RegExpExecArray | null;\n    while ((match = tokens.exec(raw)) !== null) {\n        const token = match[0];\n        if (token === \'{\') { stack.push(new Set()); }\n        else if (token === \'[\') { stack.push(null); }\n        else if (token === \'}\' || token === \']\') { stack.pop(); }\n        else if (token.startsWith(\'"\') && /^\\s*:/.test(raw.slice(tokens.lastIndex))) {\n            const keys = stack[stack.length - 1], key: string = JSON.parse(token);\n            if (!keys || keys.has(key)) { return invalid(); }\n            keys.add(key);\n        }\n    }\n    return object(parsed);\n}\nasync function waitFor(pending: Promise<void>, budget: HttpOperationBudget): Promise<void> {\n    budget.remainingMs();\n    let abort: (() => void) | undefined;\n    try {\n        await Promise.race([pending, new Promise<void>((_resolve, reject) => {\n            abort = (): void => reject(new HttpBudgetError(\'cancelled\'));\n            budget.signal.addEventListener(\'abort\', abort, { once: true });\n            if (budget.signal.aborted) { abort(); }\n        })]);\n    } catch { budget.remainingMs(); return invalid(); }\n    finally { if (abort) { budget.signal.removeEventListener(\'abort\', abort); } }\n    budget.remainingMs();\n}\n/** Selected kubeconfig exec provider. No shell, no native SDK auth, no raw output.\n * POSIX child process group is killed on failure/cancellation, then reaped.\n * A failed owner does not poison an unrelated waiting operation. */\nexport function createExecCredentialProvider(raw: unknown, directory: string, environment: NodeJS.ProcessEnv,\n    cluster: { server: string; caData?: string; skipTLSVerify?: boolean; proxyUrl?: string }): KubernetesCredentialProvider {\n    const config = object(raw), version = text(config[\'apiVersion\']);\n    if (![\'client.authentication.k8s.io/v1\', \'client.authentication.k8s.io/v1beta1\'].includes(version) ||\n        (config[\'interactiveMode\'] !== \'Never\' && config[\'interactiveMode\'] !== \'IfAvailable\' &&\n            !(version.endsWith(\'/v1beta1\') && config[\'interactiveMode\'] === undefined)) ||\n        (config[\'provideClusterInfo\'] !== undefined && typeof config[\'provideClusterInfo\'] !== \'boolean\') || process.platform === \'win32\') { return invalid(); }\n    const configured = text(config[\'command\']);\n    const command = configured.includes(\'/\') ? resolve(directory, configured) : configured;\n    const args = config[\'args\'] ?? [];\n    if (!Array.isArray(args) || args.length > 128) { return invalid(); }\n    const argv = Object.freeze(args.map(a => text(a, true)));\n    const env: NodeJS.ProcessEnv = { ...environment };\n    const entries = config[\'env\'] ?? [];\n    if (!Array.isArray(entries) || entries.length > 128) { return invalid(); }\n    const seen = new Set<string>();\n    for (const item of entries) {\n        const row = object(item), name = text(row[\'name\']);\n        if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name) || seen.has(name) || name === \'KUBERNETES_EXEC_INFO\') { return invalid(); }\n        seen.add(name); env[name] = text(row[\'value\'], true);\n    }\n    let proxyUrl: string | undefined;\n    if (cluster.proxyUrl !== undefined) {\n        try { const url = new URL(cluster.proxyUrl); url.username = \'\'; url.password = \'\'; proxyUrl = url.toString(); } catch { return invalid(); }\n    }\n    env[\'KUBERNETES_EXEC_INFO\'] = JSON.stringify({ apiVersion: version, kind: \'ExecCredential\', spec: { interactive: false,\n        ...(config[\'provideClusterInfo\'] === true ? { cluster: { server: cluster.server,\n            \'certificate-authority-data\': cluster.caData, \'insecure-skip-tls-verify\': cluster.skipTLSVerify,\n            // Do not hand proxy userinfo to the helper.\n            \'proxy-url\': proxyUrl } } : {}) } });\n    if (Buffer.byteLength(env[\'KUBERNETES_EXEC_INFO\'], \'utf8\') > 65536) { return invalid(); }\n    let cached: { token: string; expiration: number } | undefined;\n    let pending: Promise<void> | undefined;\n    async function execute(parent: HttpOperationBudget, gate: TransportResourceGate): Promise<void> {\n        const budget = new HttpOperationBudget(operationTimeouts.exec, undefined, parent);\n        let lease: Awaited<ReturnType<TransportResourceGate[\'acquire\']>> | undefined;\n        try {\n            lease = await gate.acquire({ exchanges: 1, kubeResponseBytes: 2 * limit }, budget.signal);\n            budget.remainingMs();\n            const result = await new Promise<Buffer>((resolveResult, reject) => {\n                const child = spawn(command, [...argv], { cwd: directory, env, shell: false, detached: true, stdio: [\'ignore\', \'pipe\', \'pipe\'] });\n                let size = 0, errorSize = 0, failed = false;\n                const chunks: Buffer[] = [];\n                const stop = (): void => {\n                    failed = true;\n                    if (child.pid !== undefined) {\n                        try { process.kill(-child.pid, \'SIGKILL\'); } catch { /* child already exited */ }\n                    }\n                };\n                child.stdout.on(\'data\', (data: Buffer) => { size += data.length; if (size > limit) { stop(); } else if (!failed) { chunks.push(data); } });\n                child.stderr.on(\'data\', (data: Buffer) => { errorSize += data.length; if (errorSize > limit) { stop(); } });\n                child.once(\'error\', stop);\n                child.once(\'close\', (code, signal) => {\n                    budget.signal.removeEventListener(\'abort\', stop);\n                    if (failed || code !== 0 || signal !== null) { reject(new HttpBudgetError(\'invalid\')); }\n                    else { resolveResult(Buffer.concat(chunks, size)); }\n                });\n                budget.signal.addEventListener(\'abort\', stop, { once: true });\n                if (budget.signal.aborted) { stop(); }\n            });\n            budget.remainingMs();\n            const response = parse(result), status = object(response[\'status\']);\n            if (response[\'kind\'] !== \'ExecCredential\' || response[\'apiVersion\'] !== version ||\n                status[\'clientCertificateData\'] !== undefined || status[\'clientKeyData\'] !== undefined) { return invalid(); }\n            const token = text(status[\'token\']); bearerAuthorizationHeaders(token);\n            const stamp = status[\'expirationTimestamp\'] === undefined ? undefined : text(status[\'expirationTimestamp\']);\n            if (stamp !== undefined && !/^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(?:\\.\\d+)?Z$/.test(stamp)) { return invalid(); }\n            const expiration = stamp === undefined ? Infinity : Date.parse(stamp);\n            if (status[\'expirationTimestamp\'] !== undefined && (!Number.isFinite(expiration) || expiration <= Date.now())) { return invalid(); }\n            cached = { token, expiration };\n        } catch { parent.remainingMs(); budget.remainingMs(); return invalid(); }\n        finally { lease?.release(); budget.close(); }\n    }\n    return Object.freeze({ async read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string> {\n        for (;;) {\n            budget.remainingMs();\n            if (cached && cached.expiration > Date.now() && cached.token !== rejected) { return cached.token; }\n            if (pending) { await waitFor(pending, budget); continue; }\n            cached = undefined;\n            const owner = execute(budget, gate);\n            // Waiting callers observe settlement without inheriting the owner\'s error/cancellation.\n            const done = owner.then(() => undefined, () => undefined);\n            pending = done;\n            try { await owner; budget.remainingMs(); if (!cached) { return invalid(); } return (cached as { token: string }).token; }\n            finally { if (pending === done) { pending = undefined; } }\n        }\n    } });\n}\n'
rel='common/httpKubernetesExecCredential.ts';need(absent(work/rel),'exec provider already exists');(work/rel).write_text(exec_source);changed.add(rel)
need(digest(safe(work,rel))=='939b0522953be61f871ded82a153442599c3e197e86d89508b35598c26149863','exec provider identity differs')

# Reconstruct all 50 R1 candidate sources exactly before applying lint corrections.
basic_exec_rows=load(safe(basic_exec_root,'integrated-source-identities.json'))
need(len(basic_exec_rows)==len(changed)==50 and {r['path'].removeprefix('ts/nni_manager/') for r in basic_exec_rows}==changed,'basic exec R1 source overlay set differs')
for row in basic_exec_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(basic_exec_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'basic exec R1 source differs '+rel)
lint_corrections={'common/httpBearerAuthorization.ts': [('export function originAuthorizationHeaders(value: OriginCredential): Record<string, string> {', 'function containsBasicControl(value: string): boolean {\n    for (let i = 0; i < value.length; i++) {\n        const code = value.charCodeAt(i);\n        if (code < 32 || code === 127) { return true; }\n    }\n    return false;\n}\nexport function originAuthorizationHeaders(value: OriginCredential): Record<string, string> {'), ('/[\\x00-\\x1f\\x7f]/.test(value.username + value.password)', 'containsBasicControl(value.username + value.password)')], 'common/httpKubernetesExecCredential.ts': [('[{}\\[\\]:,]', '[{}[\\]:,]')], 'common/httpKubernetesReusableBindingCandidate.ts': [("getCurrentUser: () => Object.freeze({ ...u, token: 'nni-exec-preflight-only' })", "getCurrentUser: (): typeof u => Object.freeze({ ...u, token: 'nni-exec-preflight-only' })")]}
lint_correction_hashes={'common/httpBearerAuthorization.ts': '8197e04b2f7ac3911e270ca8d4395dcd11c75b95297152dec03facb8a4c00a84', 'common/httpKubernetesExecCredential.ts': 'b1d6d754adc37c2d032a49bfb03b5e7381fb3dde3156d56a5450b6c4b4905894', 'common/httpKubernetesReusableBindingCandidate.ts': '86e505c5a2d0f706ec719fe0154f5e81509c061cc4f41142c6f4a142c038a531'}
for rel,operations in lint_corrections.items():
    def correct_lint(source):
        for old_text,new_text in operations:
            need(source.count(old_text)==1,'lint correction anchor differs '+rel);source=source.replace(old_text,new_text)
        return source
    change(rel,correct_lint);need(digest(safe(work,rel))==lint_correction_hashes[rel],'corrected source identity differs '+rel)

# Verify all 50 accepted R2 overlays before applying the three OIDC source changes.
prior_rows=load(safe(basic_exec_r2_root,'integrated-source-identities.json'))
need(len(prior_rows)==len(changed)==50 and {r['path'].removeprefix('ts/nni_manager/') for r in prior_rows}==changed,'basic exec R2 overlay set differs')
for row in prior_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(basic_exec_r2_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'basic exec R2 source differs '+rel)
rel='common/httpOidcIdentityCandidate.ts';source=safe(work,rel).read_text();need(sha(source.encode())=='edd4c88bf687ae86d3a6db6339e2cb9e54a1aacf76661762b143e35601d72ea1','OIDC source base differs '+rel)
for a,b,replacement in reversed([(2206, 2206, "/** Parse only key selection/identity hints. These are untrusted until signature verification. */\nexport function readOidcIdentity(token: string): { keyId: string; subject: string; expiration: number } {\n    if (typeof token !== 'string' || token.length > 8192) { return invalid(); }\n    bearerAuthorizationHeaders(token);\n    const parts = token.split('.');\n    if (parts.length !== 3) { return invalid(); }\n    const header = object(segment(parts[0])), claims = object(segment(parts[1]));\n    const keyId = header['kid'], subject = claims['sub'], expiration = claims['exp'];\n    if (header['alg'] !== 'RS256' || typeof keyId !== 'string' || !keyId || typeof subject !== 'string' || !subject ||\n        typeof expiration !== 'number' || !Number.isSafeInteger(expiration)) { return invalid(); }\n    return { keyId, subject, expiration };\n}\n\n"), (2376, 2491, 'export function verifyRefreshedOidcIdentity(token: string, policy: OidcIdentityPolicy, nowSeconds: number, allowExpired = false): void {\n'), (4026, 4100, '        (!allowExpired && exp <= nowSeconds) || iat < 0 || iat > nowSeconds || exp <= iat ||\n')]): source=source[:a]+replacement+source[b:]
need(sha(source.encode())=='87bba98aff68d278c474685d15d6756e34323f57b6bb6015d24696a10a50dd68','OIDC source patch differs '+rel);(work/rel).write_text(source)
rel='common/httpKubernetesConfigCandidate.ts';source=safe(work,rel).read_text();need(sha(source.encode())=='7836d5848012c99e1d30d2c276dbede797b1959a2543143f8ec83823d5f56081','OIDC source base differs '+rel)
for a,b,replacement in reversed([(547, 547, "import { createOidcCredentialProvider } from './httpKubernetesOidcCredential';\n"), (6688, 6797, "    if (['as', 'as-uid', 'as-groups', 'as-user-extra'].some(key => u[key] !== undefined) ||\n"), (7487, 7591, "    const oidcSelected = u['auth-provider'] !== undefined;\n    if ((basicSelected || execSelected || oidcSelected) && (u['token'] !== undefined || u['tokenFile'] !== undefined ||\n"), (7719, 7783, '        (Number(basicSelected) + Number(execSelected) + Number(oidcSelected) > 1))) { return invalid(); }\n'), (8629, 8762, "    let provider = execSelected ? createExecCredentialProvider(u['exec'], user.directory, environment, chosenCluster) : undefined;\n    if (oidcSelected) {\n        const auth = object(u['auth-provider']);\n        if (auth['name'] !== 'oidc') { return invalid(); }\n        const config = object(auth['config']);\n        const encoded = data({ value: config, directory: user.directory }, 'idp-certificate-authority-data', 'idp-certificate-authority');\n        let ca: string | undefined;\n        if (encoded !== undefined) {\n            const bytes = Buffer.from(encoded, 'base64');\n            if (bytes.length === 0 || bytes.toString('base64') !== encoded) { return invalid(); }\n            ca = utf8(bytes);\n        }\n        provider = createOidcCredentialProvider(config, ca);\n    }\n")]): source=source[:a]+replacement+source[b:]
need(sha(source.encode())=='7ef86690e2305cd84b42f8362db466f988f945a158dfa553cb50daa7d261057a','OIDC source patch differs '+rel);(work/rel).write_text(source)
rel='common/httpKubernetesOidcCredential.ts';need(absent(work/rel),'OIDC provider already exists');(work/rel).write_text("// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { createPublicKey } from 'node:crypto';\nimport { createSecureContext } from 'node:tls';\nimport { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';\nimport { decodedJsonLimits } from './httpBoundedJson';\nimport { ownedPhasedDirectJsonGet } from './httpOwnedJsonGet';\nimport { ownedOidcRefresh, OidcRefreshInput, prepareOidcRefreshForm } from './httpOidcRefreshCandidate';\nimport { readOidcIdentity, verifyRefreshedOidcIdentity } from './httpOidcIdentityCandidate';\nimport type { KubernetesCredentialProvider } from './httpKubernetesExecCredential';\nimport type { TransportResourceGate } from './httpResourceGate';\n\ntype Row = Record<string, unknown>;\nfunction invalid(): never { throw new HttpBudgetError('invalid'); }\nfunction object(value: unknown): Row {\n    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }\n    return value as Row;\n}\nfunction text(value: unknown): string {\n    if (typeof value !== 'string' || value.length === 0 || value.length > 8192) { return invalid(); }\n    return value;\n}\nfunction url(value: unknown): URL {\n    try {\n        const u = new URL(text(value));\n        if (u.protocol !== 'https:' || u.username || u.password || u.hash) { return invalid(); }\n        return u;\n    } catch { return invalid(); }\n}\nfunction now(): number { return Math.floor(Date.now() / 1000); }\ninterface Flight { readonly controller: AbortController; readonly done: Promise<void>; waiters: number; }\n\n/** Selected provider, distinct explicit trust origins, no SDK network or disk mutation.\n * Issuer traffic uses the owned verified direct transport only; API TLS exceptions cannot propagate.\n * Shared refresh continues for other waiters but stops when its last consumer leaves. */\nexport function createOidcCredentialProvider(raw: unknown, ca?: string): KubernetesCredentialProvider {\n    const config = object(raw);\n    const issuer = text(config['idp-issuer-url']), issuerUrl = url(issuer);\n    if (issuerUrl.search || (issuerUrl.href !== issuer && issuerUrl.href !== issuer + '/')) { return invalid(); }\n    const clientId = text(config['client-id']), initialToken = text(config['id-token']);\n    const clientSecret = config['client-secret'] === undefined ? undefined : text(config['client-secret']);\n    let input: OidcRefreshInput = Object.freeze({ clientId, refreshToken: text(config['refresh-token']),\n        authentication: clientSecret === undefined ? 'none' : 'client_secret_post', clientSecret });\n    prepareOidcRefreshForm(input);\n    const allowed = new Set([issuerUrl.origin]);\n    const extra = config['nni-trusted-endpoint-origins'] ?? [];\n    if (!Array.isArray(extra) || extra.length > 8) { return invalid(); }\n    for (const value of extra) {\n        const endpoint = url(value);\n        if (endpoint.origin !== value || allowed.has(endpoint.origin)) { return invalid(); }\n        allowed.add(endpoint.origin);\n    }\n    const trust = Object.freeze(ca === undefined ? {} : { ca });\n    try { createSecureContext(trust); } catch { return invalid(); }\n    function endpoint(value: unknown): URL {\n        const u = url(value);\n        if (!allowed.has(u.origin)) { return invalid(); }\n        return u;\n    }\n    let cached: { token: string; expiration: number; subject: string } | undefined;\n    let poisoned = false, flight: Flight | undefined;\n    async function acquire(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<void> {\n        const get = async (target: URL): Promise<Row> => {\n            const response = await ownedPhasedDirectJsonGet(gate, budget, target.origin, trust,\n                target.pathname + target.search, decodedJsonLimits.oidcResponse, 10000);\n            if (response.statusCode !== 200) { return invalid(); }\n            return object(response.value);\n        };\n        const metadata = await get(endpoint(issuer.replace(/\\/$/, '') + '/.well-known/openid-configuration'));\n        if (metadata['issuer'] !== issuer) { return invalid(); }\n        const jwks = endpoint(metadata['jwks_uri']), tokenEndpoint = endpoint(metadata['token_endpoint']);\n        const methods = metadata['token_endpoint_auth_methods_supported'];\n        if (!Array.isArray(methods) || !methods.includes(input.authentication)) { return invalid(); }\n        const verify = async (token: string, subject?: string, expired = false): Promise<{ token: string; expiration: number; subject: string }> => {\n            const claims = readOidcIdentity(token);\n            const keys = (await get(jwks))['keys'];\n            if (!Array.isArray(keys) || keys.length === 0 || keys.length > 64) { return invalid(); }\n            const matches = keys.map(object).filter(key => key['kid'] === claims.keyId);\n            if (matches.length !== 1) { return invalid(); }\n            const key = matches[0];\n            if (key['kty'] !== 'RSA' || (key['alg'] !== undefined && key['alg'] !== 'RS256') ||\n                (key['use'] !== undefined && key['use'] !== 'sig') ||\n                (key['key_ops'] !== undefined && (!Array.isArray(key['key_ops']) || !key['key_ops'].includes('verify')))) { return invalid(); }\n            const n = text(key['n']), e = text(key['e']);\n            if (!/^[A-Za-z0-9_-]+$/.test(n) || !/^[A-Za-z0-9_-]+$/.test(e) || n.length > 684 || e.length > 8) { return invalid(); }\n            const publicKey = createPublicKey({ format: 'jwk', key: { kty: 'RSA', n, e } });\n            verifyRefreshedOidcIdentity(token, { issuer, clientId, subject: subject ?? claims.subject, keyId: claims.keyId, publicKey }, now(), expired);\n            return { token, expiration: claims.expiration, subject: claims.subject };\n        };\n        if (cached === undefined) {\n            // An expired but cryptographically valid configured token may establish identity, never an API bearer.\n            cached = await verify(initialToken, undefined, true);\n        }\n        if (cached.expiration > now() && cached.token !== rejected) { return; }\n        try {\n            const result = await ownedOidcRefresh(gate, budget, tokenEndpoint.origin, trust,\n                tokenEndpoint.pathname + tokenEndpoint.search, input, decodedJsonLimits.oidcResponse, 10000);\n            const next = await verify(result.idToken, cached.subject);\n            const nextInput = Object.freeze({ ...input, refreshToken: result.refreshToken ?? input.refreshToken });\n            prepareOidcRefreshForm(nextInput);\n            // Commit only validated identity and refresh rotation together; never rewrite kubeconfig.\n            input = nextInput;\n            cached = next;\n        } catch { poisoned = true; return invalid(); }\n    }\n    return Object.freeze({ async read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string> {\n        for (;;) {\n            budget.remainingMs();\n            if (poisoned) { return invalid(); }\n            if (cached && cached.expiration > now() && cached.token !== rejected && !flight) { return cached.token; }\n            if (!flight) {\n                const controller = new AbortController();\n                const shared = new HttpOperationBudget(operationTimeouts.oidcRefresh, undefined, controller.signal);\n                const done = acquire(shared, gate, rejected).catch(() => {\n                    if (cached !== undefined) { poisoned = true; }\n                    return invalid();\n                }).finally(() => shared.close());\n                const owner: Flight = { controller, done, waiters: 0 };\n                flight = owner;\n                // Observe both outcomes, so a detached last consumer cannot leave an unhandled rejection.\n                void done.then(() => { if (flight === owner) { flight = undefined; } }, () => { if (flight === owner) { flight = undefined; } });\n            }\n            const owner = flight;\n            owner.waiters++;\n            let abort: (() => void) | undefined;\n            try {\n                await Promise.race([owner.done, new Promise<void>((_resolve, reject) => {\n                    abort = (): void => reject(new HttpBudgetError('cancelled'));\n                    budget.signal.addEventListener('abort', abort, { once: true });\n                    if (budget.signal.aborted) { abort(); }\n                })]);\n                budget.remainingMs();\n                if (!cached || cached.expiration <= now()) { return invalid(); }\n                // Return the same validated generation even if the issuer deliberately reused the token;\n                // the read-only operation itself allows at most one replay.\n                return cached.token;\n            } catch { budget.remainingMs(); return invalid(); }\n            finally {\n                if (abort) { budget.signal.removeEventListener('abort', abort); }\n                owner.waiters--;\n                if (owner.waiters === 0 && flight === owner) {\n                    owner.controller.abort();\n                    await owner.done.catch(() => undefined);\n                }\n            }\n        }\n    } });\n}\n");changed.add(rel);need(digest(safe(work,rel))=='ab5c2b0b2253025ba3800f413aa95a90f99b37095cf97c113aa188977496f04b','OIDC provider source differs')

# Verify all 51 accepted OIDC source overlays before compatibility changes.
oidc_rows=load(safe(oidc_integrated_root,'integrated-source-identities.json'))
need(len(oidc_rows)==len(changed)==51 and {r['path'].removeprefix('ts/nni_manager/') for r in oidc_rows}==changed,'OIDC overlay set differs')
for row in oidc_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(oidc_integrated_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'OIDC original source differs '+rel)
rel='common/httpJsonPost.ts';need(digest(safe(work,rel))=='e3ebccfabdf58613fb06a2992a6b1d2f4dec2591fdc8e1f490c535084eac362b','compatibility base differs '+rel)
source=safe(work,rel).read_text()
for a,b,replacement in reversed([(115, 205, "import { originAuthorizationHeaders, OriginCredential, BasicAuthorization } from './httpBearerAuthorization';\n"), (464, 464, '    readonly oidcClientBasic?: BasicAuthorization;\n'), (839, 882, '    const { body, contentType, oidcClientBasic } = request;\n'), (1021, 1115, "        (contentType === 'application/x-www-form-urlencoded' && bearerToken !== undefined) ||\n        (oidcClientBasic !== undefined && (contentType !== 'application/x-www-form-urlencoded' || oidcClientBasic === null || oidcClientBasic.kind !== 'basic'))) {\n"), (1432, 1488, '    if (oidcClientBasic !== undefined) { originAuthorizationHeaders(oidcClientBasic); }\n    return Object.freeze({ body, contentType, bytes, ...(oidcClientBasic === undefined ? {} : { oidcClientBasic: Object.freeze({ ...oidcClientBasic }) }) });\n'), (1667, 1667, '    const authorization = prepared.oidcClientBasic ?? bearerToken;\n'), (1718, 1807, '        ...(authorization === undefined ? {} : originAuthorizationHeaders(authorization)) };\n')]):source=source[:a]+replacement+source[b:]
(work/rel).write_text(source);need(digest(safe(work,rel))=='7b48bdbfb83277a02cbb8aea995f3465eb0dbe9635bd0bc50c057b0b7dcb9ada','compatibility patch differs '+rel)
rel='common/httpOidcRefreshCandidate.ts';need(digest(safe(work,rel))=='65a2e31f29a410bfe6df709b0b0653e5c7b178dfbfe7283c4a0ad52e0510598d','compatibility base differs '+rel)
source=safe(work,rel).read_text()
for a,b,replacement in reversed([(114, 186, "import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization } from './httpBearerAuthorization';\n"), (423, 487, "import { ownedPhasedDirectJsonPost, ownedPhasedProxyJsonPost } from './httpOwnedJsonGet';\nimport { createProxyHttpsExchange } from './httpProxyHttps';\n"), (650, 710, "    readonly authentication: 'none' | 'client_secret_post' | 'client_secret_basic';\n"), (1588, 1650, "    if ((auth !== 'none' && auth !== 'client_secret_post' && auth !== 'client_secret_basic') ||\n"), (1767, 2057, "    const secret = auth !== 'none' ? field(input.clientSecret) : undefined;\n    const params = new URLSearchParams({ grant_type: 'refresh_token', refresh_token: refreshToken });\n    let oidcClientBasic: BasicAuthorization | undefined;\n    if (auth === 'client_secret_basic') {\n        const encode = (value: string): string => new URLSearchParams({ v: value }).toString().slice(2);\n        oidcClientBasic = Object.freeze({ kind: 'basic', username: encode(clientId), password: encode(field(secret)) });\n        originAuthorizationHeaders(oidcClientBasic);\n    } else {\n        params.set('client_id', clientId);\n        if (secret !== undefined) { params.set('client_secret', secret); }\n"), (2206, 2292, "    return Object.freeze({ body, contentType: 'application/x-www-form-urlencoded', ...(oidcClientBasic === undefined ? {} : { oidcClientBasic }) });\n"), (2295, 2374, "/** Verified HTTPS refresh, once, within the caller's budget. No\n"), (2737, 2822, '    path: string, input: OidcRefreshInput, responseLimit: number, teardownMs: number,\n    proxy?: { readonly url: string; readonly ca?: string }\n'), (3103, 3228, '    const response = proxy === undefined ? await ownedPhasedDirectJsonPost(gate, budget, origin, trust, path, request, responseLimit, teardownMs) :\n        await ownedPhasedProxyJsonPost(gate, budget, (parent, phase) => createProxyHttpsExchange(origin, proxy.url,\n            { targetCa: trust.ca, proxyCa: proxy.ca }, parent, phase), path, request, responseLimit, teardownMs);\n')]):source=source[:a]+replacement+source[b:]
(work/rel).write_text(source);need(digest(safe(work,rel))=='09849775ccb9b1d40bd9e1597a3c6100237079b7d94d0b512fd916cb040c0841','compatibility patch differs '+rel)
rel='common/httpKubernetesOidcCredential.ts';need(digest(safe(work,rel))=='ab5c2b0b2253025ba3800f413aa95a90f99b37095cf97c113aa188977496f04b','compatibility base differs '+rel)
source=safe(work,rel).read_text()
for a,b,replacement in reversed([(323, 386, "import { ownedPhasedDirectJsonGet, ownedPhasedProxyJsonGet } from './httpOwnedJsonGet';\nimport { createProxyHttpsExchange } from './httpProxyHttps';\nimport { selectHttpsProxy, ProxyEnvironment } from './httpProxySelection';\n"), (1663, 1765, ' * Issuer traffic uses separately verified HTTPS transport; API TLS exceptions cannot propagate.\n'), (1855, 1959, 'export function createOidcCredentialProvider(raw: unknown, ca?: string, environment: ProxyEnvironment = {}, proxyCa?: string): KubernetesCredentialProvider {\n'), (2378, 2378, "    const method = config['nni-token-endpoint-auth-method'];\n    if (method !== undefined && (clientSecret === undefined ? method !== 'none' : method !== 'client_secret_post' && method !== 'client_secret_basic')) { return invalid(); }\n"), (2483, 2584, "        authentication: clientSecret === undefined ? 'none' : method === 'client_secret_basic' ? method : 'client_secret_post', clientSecret });\n"), (3077, 3145, "    const configuredProxy = config['nni-idp-proxy-url'];\n    if (configuredProxy !== undefined && configuredProxy !== null && typeof configuredProxy !== 'string') { return invalid(); }\n    const explicit: string | null | undefined = configuredProxy;\n    const env = Object.freeze({ ...environment });\n    function proxyFor(target: URL): { readonly url: string; readonly ca?: string } | undefined {\n        const route = selectHttpsProxy(target.origin, explicit, env);\n        if (route.kind === 'direct') { return undefined; }\n        return Object.freeze({ url: route.proxyUrl, ca: new URL(route.proxyUrl).protocol === 'https:' ? proxyCa : undefined });\n    }\n    try { createSecureContext(trust); if (proxyCa !== undefined) { createSecureContext({ ca: proxyCa }); } proxyFor(issuerUrl); } catch { return invalid(); }\n"), (3620, 3805, '            const route = proxyFor(target);\n            const response = route === undefined ? await ownedPhasedDirectJsonGet(gate, budget, target.origin, trust,\n                target.pathname + target.search, decodedJsonLimits.oidcResponse, 10000) :\n                await ownedPhasedProxyJsonGet(gate, budget, (parent, phase) => createProxyHttpsExchange(target.origin, route.url,\n                    { targetCa: ca, proxyCa: route.ca }, parent, phase), target.pathname + target.search, decodedJsonLimits.oidcResponse, 10000);\n'), (4209, 4386, "        const methods = metadata['token_endpoint_auth_methods_supported'] ?? ['client_secret_basic'];\n        if (!Array.isArray(methods) || !methods.every(value => typeof value === 'string')) { return invalid(); }\n        const authentication = method === 'none' || method === 'client_secret_basic' || method === 'client_secret_post' ? method :\n            clientSecret === undefined ? 'none' : methods.includes('client_secret_post') ? 'client_secret_post' : 'client_secret_basic';\n        if (!methods.includes(authentication)) { return invalid(); }\n        const selectedInput = Object.freeze({ ...input, authentication });\n        prepareOidcRefreshForm(selectedInput);\n"), (6185, 6295, '                tokenEndpoint.pathname + tokenEndpoint.search, selectedInput, decodedJsonLimits.oidcResponse, 10000, proxyFor(tokenEndpoint));\n'), (6366, 6482, '            const nextInput = Object.freeze({ ...selectedInput, refreshToken: result.refreshToken ?? input.refreshToken });\n')]):source=source[:a]+replacement+source[b:]
(work/rel).write_text(source);need(digest(safe(work,rel))=='0b7b95fe17b8863bb1887ea00b2705cc49f7ef613f78623b75bccc1a0959a38e','compatibility patch differs '+rel)
rel='common/httpKubernetesConfigCandidate.ts';need(digest(safe(work,rel))=='7ef86690e2305cd84b42f8362db466f988f945a158dfa553cb50daa7d261057a','compatibility base differs '+rel)
source=safe(work,rel).read_text()
for a,b,replacement in reversed([(9526, 9587, "        const proxyEncoded = data({ value: config, directory: user.directory }, 'nni-idp-proxy-ca-data', 'nni-idp-proxy-ca');\n        let proxyCa: string | undefined;\n        if (proxyEncoded !== undefined) {\n            const bytes = Buffer.from(proxyEncoded, 'base64');\n            if (bytes.length === 0 || bytes.toString('base64') !== proxyEncoded) { return invalid(); }\n            proxyCa = utf8(bytes);\n        }\n        provider = createOidcCredentialProvider(config, ca, { http_proxy: environment['http_proxy'], HTTP_PROXY: environment['HTTP_PROXY'],\n            https_proxy: environment['https_proxy'], HTTPS_PROXY: environment['HTTPS_PROXY'], no_proxy: environment['no_proxy'], NO_PROXY: environment['NO_PROXY'] }, proxyCa);\n")]):source=source[:a]+replacement+source[b:]
(work/rel).write_text(source);need(digest(safe(work,rel))=='8376add8799d5d7d0043f0270e49c808acceed51228a252ef9a390a31659e64b','compatibility patch differs '+rel)

# Verify all 51 accepted compatibility source overlays before registry changes.
compat_rows=load(safe(oidc_compat_root,'integrated-source-identities.json'))
need(len(compat_rows)==51 and {row['path'].removeprefix('ts/nni_manager/') for row in compat_rows}==changed,'OIDC compatibility source set differs')
for row in compat_rows:
    rel=row['path'].removeprefix('ts/nni_manager/');need(safe(work,rel).read_bytes()==safe(oidc_compat_root,row['archive']).read_bytes() and digest(safe(work,rel))==row['sha256'],'OIDC compatibility source differs '+rel)
rel='training_service/kubernetes/kubernetesTrainingService.ts';need(digest(safe(work,rel))=='c4bb805fb06d35d37aaa0f1a9157db658c195b5c62a3b88c2ed88fa791f5d3ab','registry source base differs '+rel)
change(rel,lambda s:rep(rep(rep(s,"const fs = require('fs');\n",''),"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport { readKubernetesRegistryCredential } from 'common/httpKubernetesRegistryCredential';"),"const body = fs.readFileSync(filePath).toString('base64');","const body = readKubernetesRegistryCredential(filePath);"))
need(digest(safe(work,rel))=='603a495d52ad982a9b89863d2be3ffdbc490fa7f5c22ecd5bb9bec1227191d4a','registry patch differs '+rel)
rel='training_service/reusable/environments/kubernetes/kubernetesEnvironmentService.ts';need(digest(safe(work,rel))=='e2938f5ddddb18bdfaaa3833701f75aefe5ae476f218512a81d103eb5e0b18d3','registry source base differs '+rel)
change(rel,lambda s:rep(rep(rep(s,"const fs = require('fs');\n",''),"import { execCommand } from 'common/exec_command';","import { execCommand } from 'common/exec_command';\nimport { readKubernetesRegistryCredential } from 'common/httpKubernetesRegistryCredential';"),"const body = fs.readFileSync(filePath).toString('base64');","const body = readKubernetesRegistryCredential(filePath);"))
need(digest(safe(work,rel))=='98c0a03eb394f398e44df5ec2225dceaa26153326173c2fa841b45f8458f057b','registry patch differs '+rel)
registry_helper="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { closeSync, constants, fstatSync, openSync, readSync } from 'node:fs';\nimport { TextDecoder } from 'node:util';\nimport { HttpBudgetError } from './httpOperationBudget';\n\n// A Kubernetes Secret is limited to 1 MiB of decoded data. Read at most\n// one additional byte, reject non-regular files, and never log the contents.\nconst limit = 1024 * 1024;\nexport function readKubernetesRegistryCredential(path: string): string {\n    let fd: number | undefined;\n    try {\n        fd = openSync(path, constants.O_RDONLY | constants.O_NONBLOCK);\n        const info = fstatSync(fd);\n        if (!info.isFile() || info.size === 0 || info.size > limit) { throw new HttpBudgetError('invalid'); }\n        const buffer = Buffer.alloc(limit + 1);\n        let offset = 0;\n        while (offset < buffer.length) {\n            const count = readSync(fd, buffer, offset, buffer.length - offset, null);\n            if (count === 0) { break; }\n            offset += count;\n        }\n        if (offset === 0 || offset > limit) { throw new HttpBudgetError('invalid'); }\n        const bytes = buffer.subarray(0, offset);\n        const parsed: unknown = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(bytes));\n        if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) { throw new HttpBudgetError('invalid'); }\n        return bytes.toString('base64');\n    } catch { throw new HttpBudgetError('invalid'); }\n    finally { if (fd !== undefined) { closeSync(fd); } }\n}\n"
rel='common/httpKubernetesRegistryCredential.ts';need(absent(work/rel),'registry helper already exists');(work/rel).write_text(registry_helper);changed.add(rel);need(digest(safe(work,rel))=='b62cf41d16161a066d7c647770338e407d103e24feaf03c7485a1d0b24da1c64','registry helper differs')

# Capture complete source receipts before running the build; include source
# bytes for every candidate path, not machine-local files or node_modules.
rows=[]
for rel in sorted(changed):
    raw=safe(work,rel).read_bytes();archive='integrated-'+rel.replace('/','--');need(absent(run/archive),'duplicate integrated archive path');(run/archive).write_bytes(raw)
    rows.append({'path':'ts/nni_manager/'+rel,'previous_git_blob':tracked.get(rel),'archive':archive,'bytes':len(raw),'sha256':sha(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
write('integrated-source-identities.json',rows)
legacy_imports=[]
for rel in sorted(set(tracked)|changed):
    if not rel.endswith(('.ts','.js')):continue
    for i,line in enumerate(safe(work,rel).read_text().splitlines(),1):
        for package in ('kubernetes-client','azure-storage','request','@types/request','form-data'):
            if re.search(r"""(?:from\s*|require\s*\(\s*|import\s*\(\s*)['"]"""+re.escape(package)+r"""(?:/[^'"]*)?['"]""",line):
                legacy_imports.append({'path':rel,'line':i,'package':package})
        if rel in changed and not rel.startswith('test/'):
            need(not re.search(r"""['"]@kubernetes/client-node/(?!package\.json['"])[^'"]+['"]""",line),'private SDK import in integrated candidate '+rel)
need(not any(r['package']=='kubernetes-client' and not r['path'].startswith('test/') for r in legacy_imports),'legacy Kubernetes production SDK import remains')
write('integrated-legacy-imports.json',legacy_imports)
# Record all independent integration groups; fail closed on infrastructure
# failures, and distinguish build/test blockers from successful observations.
groups={}
def group(name,fn):
    try:
        value=fn()
        groups[name]={'status':'PASS','result':value}
    except RuntimeError as error:
        # Only known command/assertion failures are retained as incomplete.
        # Verify isolation even for a nonzero command; never mask OOM/timeouts.
        message=str(error)
        if message.startswith('candidate command failed '):
            label=message.removeprefix('candidate command failed ')
            receipt=newreceipts[-1]
            need(receipt['name']==label and receipt['exit'] in (1,2),'unexpected command exit '+label)
            network=load(safe(run,label+'-namespace.json'))
            need(set(network)=={'before','after'} and all([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'] for b in network.values()),'failed command namespace differs')
            active=run/(label+'-loopback-active.json')
            if active.exists():
                snapshot=load(safe(run,active.name));need([x['ifname'] for x in snapshot['links']]==['lo'] and 'UP' in snapshot['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('type') in ('local','broadcast') for x in snapshot['routes4']+snapshot['routes6']),'failed command active namespace differs')
            need(not ns['temp_inventory'](tmp),'failed command tmp not empty')
        groups[name]={'status':'BLOCKED','reason':message[:500]}
    write('integration-group-'+name+'.json',groups[name])
    return groups[name]['status']=='PASS'
def simple(label,argv,timeout):
    command(label,argv,timeout)
    return {'receipt':newreceipts[-1]}
print('Integrated actual manager source assembled; strict build and affected lint',flush=True)
affected=sorted(x for x in changed if x.endswith('.ts') and not x.startswith('test/'))
group('affected-lint',lambda:simple('integrated-affected-lint',[node,work/'node_modules/eslint/bin/eslint.js','--max-warnings=0','--no-ignore',*affected],180))
group('full-manager-typecheck',lambda:simple('full-manager-typecheck',[node,work/'node_modules/typescript/bin/tsc','--project',work/'tsconfig.json','--noEmit','--incremental','false','--pretty','false'],300))
# Report known Azure-only compiler failures distinctly; never turn a failed
# full typecheck into PASS. Any new diagnostic remains an explicit blocker.
expected_azure={'training_service/kubernetes/azureStorageClientUtils.ts','training_service/kubernetes/kubernetesTrainingService.ts','training_service/reusable/environments/kubernetes/kubernetesEnvironmentService.ts'}
lines=(run/'full-manager-typecheck.stdout').read_text().splitlines()+(run/'full-manager-typecheck.stderr').read_text().splitlines()
azure=[];other=[]
for line in lines:
    if not line.strip():continue
    match=re.fullmatch(r"(.+)\(\d+,\d+\): error TS2307: Cannot find module 'azure-storage' or its corresponding type declarations\.",line)
    if match and match.group(1) in expected_azure:azure.append(match.group(1))
    else:other.append(line)
write('integrated-typecheck-diagnosis.json',{'full_typecheck':groups['full-manager-typecheck']['status'],'known_azure_imports':sorted(azure),'other_diagnostics':other,'azure_only':len(azure)==len(expected_azure) and set(azure)==expected_azure and not other})
group('full-manager-lint',lambda:simple('full-manager-lint',[node,work/'node_modules/eslint/bin/eslint.js','.','--ext','.ts','--max-warnings=0'],300))
# The full source typecheck includes outstanding Azure imports and is never
# waived. Focused transport emit permits independent wire groups to execute.
shutil.rmtree(checked(work,'emitted'))
transport_args=compile_args('route-entry-compile')+['common/httpKubernetesConfigCandidate.ts','common/httpKubernetesEnvironmentStatus.ts','common/httpKubernetesRegistryCredential.ts']
transport_ok=group('transport-compile',lambda:simple('integrated-transport-compile',transport_args,180))
new_tree=inventory(work,'stage_inventory');write('integrated-inventory-before.json',new_tree)
need(all(new_tree.get(k)==v for k,v in accepted.items() if k.startswith('node_modules/')),'integrated dependency inventory differs')
# R1 of this credential batch executed four successful affected runtime groups.
# Only a type annotation changes. Require exact full inventory comparison, including
# emitted JS and dependencies, before reusing their independently replayed evidence.
credential_tree=load(safe(credential_root,'integrated-inventory-before.json'))
changed_inputs=sorted(k for k in credential_tree.keys()&new_tree.keys() if credential_tree[k]!=new_tree[k])
added_inputs=sorted(set(new_tree)-set(credential_tree));removed_inputs=sorted(set(credential_tree)-set(new_tree))
reuse_eligible=False  # runtime authorization and provider sources changed; all affected groups must execute fresh
write('integrated-credential-r1-reuse-eligibility.json',{'eligible':reuse_eligible,'prior_manifest':CREDENTIAL_R1_MAN,'prior_tree':CREDENTIAL_R1_TREE,'changed':changed_inputs,'added':added_inputs,'removed':removed_inputs})
del credential_tree

compat_tree=load(safe(oidc_compat_root,'integrated-inventory-before.json'))
compat_changed=sorted(k for k in compat_tree.keys()&new_tree.keys() if compat_tree[k]!=new_tree[k])
compat_added=sorted(set(new_tree)-set(compat_tree));compat_removed=sorted(set(compat_tree)-set(new_tree))
compat_reuse_eligible=transport_ok and set(compat_changed)=={'training_service/kubernetes/kubernetesTrainingService.ts','training_service/reusable/environments/kubernetes/kubernetesEnvironmentService.ts'} and set(compat_added)=={'common/httpKubernetesRegistryCredential.ts','emitted/common/httpKubernetesRegistryCredential.js'} and not compat_removed
write('registry-transport-reuse-eligibility.json',{'eligible':compat_reuse_eligible,'prior_manifest':OIDC_COMPAT_MAN,'prior_tree':OIDC_COMPAT_TREE,'changed':compat_changed,'added':compat_added,'removed':compat_removed})
del compat_tree
registry_r1_reuse_eligible=transport_ok and new_tree==load(safe(registry_r1_root,'integrated-inventory-before.json'))
write('registry-r1-reuse-eligibility.json',{'eligible':registry_r1_reuse_eligible,'prior_manifest':REGISTRY_R1_MAN,'prior_tree':REGISTRY_R1_TREE,'current_tree':sha(canonical(new_tree))})
def registry_r1_reuse(name,probe_name,replay):
    if not registry_r1_reuse_eligible or digest(safe(run,probe_name))!=registry_r1_entries[probe_name]:return False
    result=replay();need(result==registry_r1_summary['groups'][name]['result'],'registry R1 replay differs '+name)
    groups[name]={'status':'REUSED_VERIFIED_REGISTRY_R1_NOT_EXECUTED','prior_run':REGISTRY_R1_RUN,'manifest_sha256':REGISTRY_R1_MAN,'probe_sha256':registry_r1_entries[probe_name],'result':result}
    write('integration-group-'+name+'.json',groups[name]);print(name+' reused exact registry R1 group evidence',flush=True)
    return True
def compat_reuse(name,probe_name,probe_bytes,replay):
    if not compat_reuse_eligible or sha(probe_bytes)!=oidc_compat_entries[probe_name]:return False
    result=replay();need(result==oidc_compat_summary['groups'][name]['result'],'compatibility group replay differs '+name)
    groups[name]={'status':'REUSED_VERIFIED_OIDC_COMPAT_NOT_EXECUTED','prior_run':OIDC_COMPAT_RUN,'manifest_sha256':OIDC_COMPAT_MAN,'probe_sha256':oidc_compat_entries[probe_name],'result':result}
    write('integration-group-'+name+'.json',groups[name]);print(name+' reused exact compatibility group evidence',flush=True)
    return True
def compat_command(label,*args):
    need(label in ('sdk-callsite-tests','sdk-multi-tests'),'unexpected compatibility replay command')
    return safe(oidc_compat_root,label+'.stdout').read_bytes()
def compat_write(name,value):
    need(value==load(safe(oidc_compat_root,name)),'compatibility replay projection differs '+name)
def compat_report(label,qualifier):
    report=load(safe(oidc_compat_root,label+'-observations.json'))
    need(report==load(safe(oidc_compat_root,label+'-tests.stdout')) and not safe(oidc_compat_root,label+'-tests.stderr').read_bytes(),'compatibility report/stdout differs '+label)
    result=qualifier(report)
    need(result==load(safe(oidc_compat_root,label+'-summary.json')),'compatibility summary differs '+label)
    return result

provider_probe = 'import assert from \'node:assert/strict\';\nimport fs from \'node:fs\';\nimport path from \'node:path\';\nimport os from \'node:os\';\nimport https from \'node:https\';\nimport http from \'node:http\';\nimport net from \'node:net\';\nimport { execFileSync } from \'node:child_process\';\nimport { createRequire } from \'node:module\';\nimport { setTimeout as sleep } from \'node:timers/promises\';\nconst require=createRequire(import.meta.url),cwd=process.cwd();\nconst common=n=>require(path.join(cwd,\'emitted/common\',n+\'.js\'));\nconst {loadOwnedKubernetesConfig:load}=common(\'httpKubernetesConfigCandidate\');\nconst {HttpOperationBudget}=common(\'httpOperationBudget\');\nconst {createExecCredentialProvider}=common(\'httpKubernetesExecCredential\');\nconst {createKubernetesReusableBinding:createBinding}=common(\'httpKubernetesReusableBindingCandidate\');\nconst {TransportResourceGate}=common(\'httpResourceGate\');\nconst {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,\'emitted/common/httpKubernetesClientMigrationCandidate.js\'));\nconst tmp=fs.mkdtempSync(path.join(os.tmpdir(),\'integrated-kube-\'));\nconst results=[],wire=[];\nconst checks=(label,fn)=>{fn();results.push(label);};\nconst token=\'fixture-raw-token\';\nconst invalid=e=>e?.name===\'HttpBudgetError\'&&e?.code===\'invalid\';\nfunction cert(name){\n const key=path.join(tmp,name+\'.key\'),crt=path.join(tmp,name+\'.crt\');\n execFileSync(\'/usr/bin/openssl\',[\'req\',\'-x509\',\'-newkey\',\'rsa:2048\',\'-nodes\',\'-days\',\'1\',\'-subj\',\'/CN=127.0.0.1\',\'-addext\',\'subjectAltName=IP:127.0.0.1\',\'-keyout\',key,\'-out\',crt],{stdio:\'ignore\'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,\'utf8\')};\n}\nfunction write(file,value){fs.writeFileSync(file,typeof value===\'string\'?value:JSON.stringify(value),{mode:0o600});}\nconst home=path.join(tmp,\'home\'),a=path.join(tmp,\'a\'),b=path.join(tmp,\'b\');\nfor(const d of [home,path.join(home,\'.kube\'),a,b])fs.mkdirSync(d);\nconst kube=(cluster,user,namespace=\'fixture-ns\')=>({apiVersion:\'v1\',kind:\'Config\',\'current-context\':\'selected\',clusters:[{name:\'cluster\',cluster}],users:[{name:\'user\',user}],contexts:[{name:\'selected\',context:{cluster:\'cluster\',user:\'user\',namespace}}]});\nconst context=c=>c.getContexts()[0];\nconst endpoint=\'https://127.0.0.1:9443\';\nconst defaultFile=path.join(home,\'.kube\',\'config\'),fileA=path.join(a,\'config\'),fileB=path.join(b,\'config\');\nconst routes=[\'direct\',\'http-connect\',\'https-connect\',\'scoped-direct\',\'scoped-http-connect\',\'scoped-https-connect\'];\nconst listen=server=>new Promise((resolve,reject)=>{server.once(\'error\',reject);server.listen(0,\'127.0.0.1\',()=>resolve(server.address().port));});\nasync function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,\'socket reconciliation deadline\');await sleep(10);}}\nconst helper=path.join(a,\'credential helper.cjs\'),count=path.join(a,\'counter\');\nwrite(helper,`const fs=require(\'node:fs\');\nconst [counter,mode,literal]=process.argv.slice(2);\nconst info=JSON.parse(process.env.KUBERNETES_EXEC_INFO);\nif(literal!==\'spaces ; $()\' || process.env.FIXTURE_EXEC_ENV!==\'fixture value\' || info.spec.interactive!==false || info.kind!==\'ExecCredential\'||!info.spec.cluster?.server.startsWith(\'https://\')||String(info.spec.cluster[\'proxy-url\']??\'\').includes(\'@\'))process.exit(9);\nconst generation=fs.existsSync(counter)?Number(fs.readFileSync(counter,\'utf8\'))+1:1;\nfs.writeFileSync(counter,String(generation));\nconst data={apiVersion:info.apiVersion,kind:\'ExecCredential\',status:{token:\'fixture-exec-\'+generation}};\nif(mode===\'nonzero\'||(mode===\'fail-after-three\'&&generation>3)){console.log(JSON.stringify(data));process.exit(7);}\nif(mode===\'malformed\'){console.log(\'not json\');process.exit(0);}\nif(mode===\'missing\'){delete data.status;}\nif(mode===\'expired\'){data.status.expirationTimestamp=\'2000-01-01T00:00:00Z\';}\nif(mode===\'wrong-version\'){data.apiVersion=\'client.authentication.k8s.io/v1beta1\';}\nif(mode===\'certificate\'){data.status.clientCertificateData=\'fixture\';data.status.clientKeyData=\'fixture\';}\nif(mode===\'duplicate\'){console.log(JSON.stringify(data).replace(\'"token":\',\'"token":"bad","token":\'));process.exit(0);}\nif(mode===\'stdout-cap\'){process.stdout.write(\'x\'.repeat(1024*1024+1));process.exit(0);}\nif(mode===\'stderr-cap\'){process.stderr.write(\'x\'.repeat(1024*1024+1));process.exit(0);}\nif(mode===\'stall\'){setInterval(()=>{},1000);return;}\nif(mode===\'expiring\'){data.status.expirationTimestamp=new Date(Date.now()+1800).toISOString();}\nconsole.log(JSON.stringify(data));`);\nconst execConfig=(mode=\'normal\',version=\'client.authentication.k8s.io/v1\')=>({apiVersion:version,interactiveMode:\'Never\',provideClusterInfo:true,command:process.execPath,args:[helper,count,mode,\'spaces ; $()\'],env:[{name:\'FIXTURE_EXEC_ENV\',value:\'fixture value\'}]});\nconst countNow=()=>fs.existsSync(count)?Number(fs.readFileSync(count,\'utf8\')):0;\nconst clearCount=()=>fs.rmSync(count,{force:true});\nconst empty=gate=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);\nconst storage=\'/apis/storage.k8s.io/v1/storageclasses\',post=\'/api/v1/namespaces/fixture-ns/configmaps\',del=\'/apis/apps/v1/namespaces/fixture-ns/deployments/one\';\nconst manifest={apiVersion:\'v1\',kind:\'ConfigMap\',metadata:{name:\'one\',namespace:\'fixture-ns\'},data:{fixture:\'value\'}};\nconst value={items:[{provisioner:\'microk8s.io/hostpath\',metadata:{name:\'fixture-class\'}}]};\nasync function localTests(){\n const file=path.join(a,\'config\'),cluster={server:\'https://127.0.0.1:9443\'};\n const invalidUsers=[[\'basic-missing-password\',{username:\'fixture\'}],[\'basic-colon\',{username:\'a:b\',password:\'x\'}],[\'basic-control\',{username:\'a\',password:\'x\\n\'}],[\'basic-token\',{username:\'a\',password:\'x\',token:\'abc\'}],[\'exec-token\',{exec:execConfig(),token:\'abc\'}],[\'exec-basic\',{exec:execConfig(),username:\'a\',password:\'x\'}],[\'exec-interactive\',{exec:{...execConfig(),interactiveMode:\'Always\'}}],[\'exec-env-override\',{exec:{...execConfig(),env:[{name:\'KUBERNETES_EXEC_INFO\',value:\'x\'}]}}],[\'oidc-still-explicitly-blocked\',{\'auth-provider\':{name:\'oidc\'}}]];\n for(const [label,user] of invalidUsers){write(file,kube(cluster,user));assert.throws(()=>load({KUBECONFIG:file},home),invalid);results.push(label);}\n const make=mode=>createExecCredentialProvider(execConfig(mode),a,{},cluster);\n for(const mode of [\'nonzero\',\'malformed\',\'missing\',\'expired\',\'wrong-version\',\'certificate\',\'duplicate\',\'stdout-cap\',\'stderr-cap\']){\n  clearCount();const gate=new TransportResourceGate(),budget=new HttpOperationBudget(10000);\n  try{await assert.rejects(make(mode).read(budget,gate),invalid);assert.equal(countNow(),1);assert(empty(gate));results.push(\'exec-\'+mode);}finally{budget.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000);\n  try{const p=createExecCredentialProvider({...execConfig(),command:path.join(a,\'missing-helper\')},a,{},cluster);await assert.rejects(p.read(budget,gate),invalid);assert.equal(countNow(),0);assert(empty(gate));results.push(\'exec-command-notfound\');}finally{budget.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000);\n  try{const p=createExecCredentialProvider(execConfig(\'normal\',\'client.authentication.k8s.io/v1beta1\'),a,{},cluster);assert((await p.read(budget,gate))===\'fixture-exec-1\');assert.equal(countNow(),1);assert(empty(gate));results.push(\'exec-v1beta1\');}finally{budget.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(900),provider=make(\'stall\');\n  try{await assert.rejects(provider.read(budget,gate),e=>e?.name===\'HttpBudgetError\'&&(e.code===\'deadline\'||e.code===\'cancelled\'));assert(empty(gate));results.push(\'exec-deadline\');}finally{budget.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(5000),controller=new AbortController(),waiter=new HttpOperationBudget(5000,undefined,controller.signal),provider=make(\'normal\');\n  try{const first=provider.read(budget,gate);const second=provider.read(waiter,gate);controller.abort();await assert.rejects(second);assert((await first)===\'fixture-exec-1\');assert.equal(countNow(),1);assert(empty(gate));results.push(\'exec-cancelled-waiter\');}finally{budget.close();waiter.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),aBudget=new HttpOperationBudget(5000),bBudget=new HttpOperationBudget(5000),provider=make(\'normal\');\n  try{const both=await Promise.all([provider.read(aBudget,gate),provider.read(bBudget,gate)]);assert(both.every(x=>x===\'fixture-exec-1\'));assert.equal(countNow(),1);assert(empty(gate));const next=await Promise.all([provider.read(aBudget,gate,both[0]),provider.read(bBudget,gate,both[1])]);assert(next.every(x=>x===\'fixture-exec-2\'));assert.equal(countNow(),2);assert(empty(gate));results.push(\'exec-single-flight\');}finally{aBudget.close();bBudget.close();}\n }\n clearCount();{\n  const gate=new TransportResourceGate(),budget=new HttpOperationBudget(7000),provider=make(\'expiring\');\n  try{assert((await provider.read(budget,gate))===\'fixture-exec-1\');await sleep(1900);assert((await provider.read(budget,gate))===\'fixture-exec-2\');assert.equal(countNow(),2);assert(empty(gate));results.push(\'exec-proactive-expiry\');}finally{budget.close();}\n }\n}\nasync function routeProof(route,pair,proxyPair,mode){\n clearCount();const scoped=route.startsWith(\'scoped-\'),transport=route.replace(/^scoped-/,\'\'),proxied=transport!==\'direct\';\n const gate=new TransportResourceGate(),peers=new Set(),owners=[],expected=[],events=[];let server,proxy,binding,connects=0,warnings=0,opens=0,closes=0;\n const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on(\'error\',()=>undefined);s.once(\'close\',()=>{peers.delete(s);closes++;});};\n const basic=\'Basic \'+Buffer.from(\'fixture-basic-user:fixture-basic-pass\').toString(\'base64\');\n const push=(method,url,status,generation)=>expected.push({method,url,status,generation});\n try{\n  server=https.createServer(pair,(req,res)=>{\n   const e=expected[events.length];assert(e,\'unexpected origin request\');assert.equal(req.method,e.method);assert.equal(req.url,e.url);\n   assert(req.headers.authorization===(mode===\'basic\'?basic:\'Bearer fixture-exec-\'+e.generation),\'origin credential differs\');\n   assert.equal(req.headers[\'proxy-authorization\'],undefined);assert.equal(req.headers.cookie,undefined);\n   const chunks=[];let bytes=0;req.on(\'data\',chunk=>{bytes+=chunk.length;assert(bytes<=8192);chunks.push(chunk);});\n   req.on(\'end\',()=>{if(e.method===\'POST\')assert.deepEqual(JSON.parse(Buffer.concat(chunks).toString()),manifest);else assert.equal(bytes,0);\n    events.push({method:e.method,url:e.url,status:e.status,generation:e.generation,bytes});\n    res.writeHead(e.status,{\'Content-Type\':\'application/json\',...(e.status===503?{\'Retry-After\':\'0\'}:{})});res.end(JSON.stringify(e.status===200&&e.method===\'GET\'?value:{kind:\'Status\'}));});\n  });server.on(\'connection\',track);\n  const port=await listen(server),origin=\'https://127.0.0.1:\'+port;let proxyUrl;\n  if(proxied){\n   proxy=transport===\'https-connect\'?https.createServer(proxyPair):http.createServer();proxy.on(\'connection\',track);\n   proxy.on(\'request\',(_req,res)=>{res.writeHead(400);res.end();throw Error(\'unexpected proxy HTTP\');});\n   proxy.on(\'connect\',(req,down,head)=>{\n    connects++;track(down);assert.equal(req.url,\'127.0.0.1:\'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);\n    assert(req.headers[\'proxy-authorization\']===\'Basic \'+Buffer.from(\'fixture:synthetic-secret\').toString(\'base64\'),\'proxy authorization differs\');\n    const up=net.connect(port,\'127.0.0.1\');track(up);up.once(\'connect\',()=>{if(down.destroyed){up.destroy();return;}down.write(\'HTTP/1.1 200 Connection Established\\r\\n\\r\\n\');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once(\'close\',()=>up.destroy());up.once(\'close\',()=>down.destroy());\n   });proxyUrl=(transport===\'https-connect\'?\'https\':\'http\')+\'://fixture:synthetic-secret@127.0.0.1:\'+await listen(proxy);\n  }\n  const file=path.join(a,\'config\');write(file,kube({server:origin,...(scoped?{\'insecure-skip-tls-verify\':true}:{\'certificate-authority-data\':Buffer.from(pair.cert).toString(\'base64\')}),...(proxyUrl?{\'proxy-url\':proxyUrl}:{})},mode===\'basic\'?{username:\'fixture-basic-user\',password:\'fixture-basic-pass\'}:{exec:execConfig(\'fail-after-three\')}));\n  const config=load({KUBECONFIG:file},home);assert.equal(countNow(),0);\n  binding=createBinding(config,{gate,app:\'nni-kubernetes-trial\',experiment:\'fixture-exp\',environment:{},allowInsecureApi:scoped,proxyCa:transport===\'https-connect\'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});\n  assert.equal(countNow(),0);const general=new GeneralK8sClient(binding.binding);general.setNamespace=\'fixture-ns\';\n  const get=async()=>{assert.equal(await general.getStorageClass(),\'fixture-class\');assert(empty(gate));};\n  const reject=async(fn,status)=>{await assert.rejects(fn(),new RegExp(\'HTTP \'+status));assert(empty(gate));};\n  if(mode===\'basic\'){\n   push(\'GET\',storage,503,0);push(\'GET\',storage,200,0);await get();\n   push(\'GET\',storage,401,0);await reject(()=>general.getStorageClass(),401);\n   push(\'POST\',post,201,0);assert.equal(await general.createConfigMap(manifest),true);assert(empty(gate));\n   push(\'DELETE\',del,401,0);await reject(()=>general.deleteDeployment(\'one\'),401);\n   push(\'DELETE\',del,200,0);assert.equal(await general.deleteDeployment(\'one\'),true);\n  }else{\n   push(\'GET\',storage,200,1);await get();push(\'GET\',storage,200,1);await get();assert.equal(countNow(),1);\n   push(\'GET\',storage,401,1);push(\'GET\',storage,200,2);await get();assert.equal(countNow(),2);\n   push(\'GET\',storage,401,2);push(\'GET\',storage,401,3);await reject(()=>general.getStorageClass(),401);assert.equal(countNow(),3);\n   push(\'GET\',storage,403,3);await reject(()=>general.getStorageClass(),403);\n   push(\'POST\',post,401,3);await reject(()=>general.createConfigMap(manifest),401);\n   push(\'DELETE\',del,401,3);await reject(()=>general.deleteDeployment(\'one\'),401);\n   push(\'DELETE\',del,200,3);assert.equal(await general.deleteDeployment(\'one\'),true);assert.equal(countNow(),3);\n   push(\'GET\',storage,401,3);await assert.rejects(general.getStorageClass(),invalid);assert.equal(countNow(),4);assert(empty(gate));\n   await assert.rejects(general.getStorageClass(),invalid);assert.equal(countNow(),5);assert(empty(gate));\n  }\n  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.name===\'HttpBudgetError\'&&e?.code===\'closed\');await waitFor(()=>peers.size===0);\n  assert(empty(gate));assert.equal(binding.snapshot().active,0);assert.equal(events.length,expected.length);assert.equal(connects,proxied?expected.length:0);assert.equal(opens,closes);assert.equal(owners.length,expected.length);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));assert(scoped?warnings>0:warnings===0);\n  wire.push({route,mode,events,connects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:binding.snapshot(),warnings,helperCalls:countNow()});\n }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}\n}\ntry{await localTests();const target=cert(\'target\'),proxy=cert(\'proxy\');for(const route of routes)for(const mode of [\'basic\',\'exec\'])await routeProof(route,target,proxy,mode);console.log(JSON.stringify({status:\'COLLECTED_NOT_ACCEPTED\',local:results,wire},null,2));}\nfinally{fs.rmSync(tmp,{recursive:true,force:true});}\n'
(run/'provider-probe.mjs').write_text(provider_probe)
def qualify_provider(report):
    labels=['basic-missing-password','basic-colon','basic-control','basic-token','exec-token','exec-basic','exec-interactive','exec-env-override','oidc-still-explicitly-blocked','exec-nonzero','exec-malformed','exec-missing','exec-expired','exec-wrong-version','exec-certificate','exec-duplicate','exec-stdout-cap','exec-stderr-cap','exec-command-notfound','exec-v1beta1','exec-deadline','exec-cancelled-waiter','exec-single-flight','exec-proactive-expiry']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==labels,'provider local coverage differs')
    need([(r['route'],r['mode']) for r in report['wire']]==[(route,mode) for route in route_names for mode in ('basic','exec')],'provider wire coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses';post='/api/v1/namespaces/fixture-ns/configmaps';delete='/apis/apps/v1/namespaces/fixture-ns/deployments/one'
    expected_basic=[('GET',storage,503,0),('GET',storage,200,0),('GET',storage,401,0),('POST',post,201,0),('DELETE',delete,401,0),('DELETE',delete,200,0)]
    expected_exec=[('GET',storage,200,1),('GET',storage,200,1),('GET',storage,401,1),('GET',storage,200,2),('GET',storage,401,2),('GET',storage,401,3),('GET',storage,403,3),('POST',post,401,3),('DELETE',delete,401,3),('DELETE',delete,200,3),('GET',storage,401,3)]
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=0
    for row in report['wire']:
        route,mode=row['route'],row['mode'];expected=expected_basic if mode=='basic' else expected_exec;proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need([(e['method'],e['url'],e['status'],e['generation']) for e in row['events']]==expected,'provider origin sequence differs '+route+' '+mode)
        need(all((e['bytes']>0 if e['method']=='POST' else e['bytes']==0) for e in row['events']),'provider body ownership differs')
        need(row['helperCalls']==(0 if mode=='basic' else 5) and row['owners']==len(expected) and row['peers']==0 and row['opens']==row['closes'] and row['opens']>=len(expected),'provider lifecycle differs')
        need(row['connects']==(len(expected) if proxied else 0) and row['gate']==empty and row['binding']=={'closed':True,'active':0} and (row['warnings']>0 if scoped else row['warnings']==0),'provider closure or trust scope differs')
        origins+=len(expected);connects+=row['connects'];peers+=row['opens']
    need(origins==102 and connects==68,'provider wire totals differ')
    return {'local':len(labels),'wire_scenarios':12,'origins':origins,'connects':connects,'peer_pairs':peers,'probe_sha256':digest(run/'provider-probe.mjs')}
prior_provider_report=load(safe(basic_exec_root,'provider-observations.json'))
need(prior_provider_report==load(safe(basic_exec_root,'provider-tests.stdout')),'basic exec R1 report/stdout differs')
need(basic_exec_entries['provider-probe.mjs']==digest(run/'provider-probe.mjs'),'basic exec R1 provider probe differs')
prior_provider=type(qualify_provider)(qualify_provider.__code__,{**globals(),'run':basic_exec_root})(prior_provider_report)
need(prior_provider==load(safe(basic_exec_root,'provider-summary.json'))==basic_exec_summary['groups']['basic-exec-provider-integration']['result'],'basic exec R1 provider replay differs')
write('basic-exec-r1-provider-replay.json',prior_provider)
def current_provider():
    command('provider-syntax',[node,'--check',run/'provider-probe.mjs'],30)
    raw=command('provider-tests',[node,run/'provider-probe.mjs'],300,True)
    need(not any(x in raw for x in (b'fixture-exec-',b'fixture-basic-pass',b'synthetic-secret')) and not (run/'provider-tests.stderr').read_bytes(),'provider credential leak or stderr')
    report=json.loads(raw);write('provider-observations.json',report);result=qualify_provider(report);write('provider-summary.json',result);return result
if transport_ok:
    if not compat_reuse('basic-exec-provider-integration','provider-probe.mjs',safe(run,'provider-probe.mjs').read_bytes(),lambda:compat_report('provider',qualify_provider)):
        group('basic-exec-provider-integration',current_provider)
else:
    groups['basic-exec-provider-integration']={'status':'NOT_EXECUTED','reason':'focused compile failed'};write('integration-group-basic-exec-provider-integration.json',groups['basic-exec-provider-integration'])

def prior_command(label,*args):
    need(label in ('sdk-callsite-tests','sdk-multi-tests'),'unexpected credential R1 replay command')
    return safe(credential_root,label+'.stdout').read_bytes()
def prior_write(name,value):
    need(value==load(safe(credential_root,name)),'credential R1 replay projection differs '+name)
def prior_reuse(name,probe_name,probe_bytes,replay):
    if not reuse_eligible or sha(probe_bytes)!=credential_entries[probe_name]:return False
    result=replay();need(result==credential_groups[name]['result'],'credential R1 group replay differs '+name)
    groups[name]={'status':'REUSED_VERIFIED_CREDENTIAL_R1_NOT_EXECUTED','prior_run':CREDENTIAL_R1,'manifest_sha256':CREDENTIAL_R1_MAN,'probe_sha256':credential_entries[probe_name],'result':result}
    write('integration-group-'+name+'.json',groups[name]);print(name+' reused exact credential R1 group evidence',flush=True)
    return True
def replay_deployment():
    scope={**deployment_scope,'run':credential_root,'command':prior_command,'write':prior_write}
    exec(compile_nodes([next(n for n in deployment_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),scope)
    result=scope['sdk_callsite']();need(result==load(safe(credential_root,'sdk-callsite-summary.json')),'credential deployment summary differs');return result
def replay_multi():
    scope={**globals(),'run':credential_root,'command':prior_command,'write':prior_write}
    return type(sdk_multi)(sdk_multi.__code__,scope)()
def current_deployment():
    raw=safe(deployment_root,'sdk-callsite-probe.mjs').read_bytes()
    need(sha(raw)==deployment_entries['sdk-callsite-probe.mjs']=='6411c0d0036a312fbf0dcdabd139b34295a3f529daee2b7c26bc3690f0d907ea','deployment probe differs')
    (run/'sdk-callsite-probe.mjs').write_bytes(raw)
    command('sdk-callsite-syntax',[node,'--check',run/'sdk-callsite-probe.mjs'],30)
    scope={**deployment_scope,'run':run,'command':command,'write':write}
    exec(compile_nodes([next(n for n in deployment_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),scope)
    result=scope['sdk_callsite']()
    need(result['qualified']==342 and result['local_qualified']==26 and result['repeated_migration_local']==16 and result['repeated_wrapper_local']==33 and result['repeated_sdk_local']==39,'fresh deployment coverage differs')
    write('sdk-callsite-summary.json',result)
    return result
def replay_compat_deployment():
    scope={**deployment_scope,'run':oidc_compat_root,'command':compat_command,'write':compat_write}
    exec(compile_nodes([next(n for n in deployment_tree.body if isinstance(n,ast.FunctionDef) and n.name=='sdk_callsite')]),scope)
    result=scope['sdk_callsite']();need(result==load(safe(oidc_compat_root,'sdk-callsite-summary.json')),'compatibility deployment summary differs');return result
def replay_compat_multi():
    scope={**globals(),'run':oidc_compat_root,'command':compat_command,'write':compat_write}
    return type(sdk_multi)(sdk_multi.__code__,scope)()
if transport_ok:
    if not compat_reuse('deployment-wire','sdk-callsite-probe.mjs',safe(deployment_root,'sdk-callsite-probe.mjs').read_bytes(),replay_compat_deployment):
        group('deployment-wire',current_deployment)
    if not compat_reuse('reusable-wire','sdk-multi-probe.mjs',safe(run,'sdk-multi-probe.mjs').read_bytes(),replay_compat_multi):
        group('reusable-wire',sdk_multi)
else:
    for label in ('deployment-wire','reusable-wire'):
        groups[label]={'status':'NOT_EXECUTED','reason':'focused compile failed'}
        write('integration-group-'+label+'.json',groups[label])
# Replay the actual affected legacy caller wire proof against the new public
# request-capture implementation. Keep the archived accepted caller source bytes
# and original validator exactly; the changed transport is genuinely executed.
raw=safe(submission_root,'sdk-caller-probe.mjs').read_bytes();need(sha(raw)==submission_entries['sdk-caller-probe.mjs']=='593af923625683c18ab512cf2434b3cd46f3df6410534bb8b24b184b96ec913d','submission probe differs');raw=rep(raw.decode(),' if(hostStubs.has(spec)){hostModules.add(spec);return hostStubs.get(spec);}'," if(spec==='common/httpKubernetesRegistryCredential')return common('httpKubernetesRegistryCredential');\n if(hostStubs.has(spec)){hostModules.add(spec);return hostStubs.get(spec);}").encode();need(sha(raw)=='e80e5882f24ae97405d88dfaabff72e55ff9a2be5200aedaaccf16df212b9f34','registry caller fixture patch differs');(run/'sdk-caller-probe.mjs').write_bytes(raw)
current_caller_rows=[]
for row in caller_rows:
    rel=row['path'].removeprefix('ts/nni_manager/')
    raw=safe(work,rel).read_bytes()
    (run/row['archive']).write_bytes(raw)
    current_caller_rows.append({**row,'bytes':len(raw),'sha256':sha(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()})
write('caller-source-identities.json',current_caller_rows)
def current_callers():
    command('sdk-caller-syntax',[node,'--check',run/'sdk-caller-probe.mjs'],30)
    stdout=command('sdk-caller-tests',[node,run/'sdk-caller-probe.mjs',run/'sdk-caller-events.jsonl'],600,True)
    report=json.loads(stdout);write('sdk-caller-observations.json',report)
    sc={**globals(),'run':run};exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),sc)
    result=sc['qualify_callers'](report,[json.loads(l) for l in (run/'sdk-caller-events.jsonl').read_bytes().splitlines()])
    need(result['qualified']==162,'integrated caller regressions differ')
    need(not (run/'sdk-caller-tests.stderr').read_bytes(),'caller stderr nonempty')
    need(not any(x in stdout+(run/'sdk-caller-events.jsonl').read_bytes() for x in (b'fixture-sdk-api-token',b'synthetic-secret')),'credential material in caller evidence')
    write('sdk-caller-summary.json',result)
    return result
def replay_callers():
    sc={**globals(),'run':credential_root};exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),sc)
    report=load(safe(credential_root,'sdk-caller-observations.json'));need(report==load(safe(credential_root,'sdk-caller-tests.stdout')),'credential caller stdout differs')
    result=sc['qualify_callers'](report,[json.loads(l) for l in safe(credential_root,'sdk-caller-events.jsonl').read_bytes().splitlines()])
    need(result==load(safe(credential_root,'sdk-caller-summary.json')),'credential caller summary differs');return result
def replay_registry_r1_callers():
    sc={**globals(),'run':registry_r1_root};exec(compile_nodes([next(n for n in submission_ast.body if isinstance(n,ast.FunctionDef) and n.name=='qualify_callers')]),sc)
    report=load(safe(registry_r1_root,'sdk-caller-observations.json'));need(report==load(safe(registry_r1_root,'sdk-caller-tests.stdout')) and not safe(registry_r1_root,'sdk-caller-tests.stderr').read_bytes(),'registry R1 caller stdout/stderr differs')
    result=sc['qualify_callers'](report,[json.loads(l) for l in safe(registry_r1_root,'sdk-caller-events.jsonl').read_bytes().splitlines()]);need(result==load(safe(registry_r1_root,'sdk-caller-summary.json')) and result['qualified']==162,'registry R1 caller summary differs')
    # The registry probe loads the same transpiled caller fixture. Copy only its
    # pinned exact regular files into this run, never execute the old tree in place.
    source=checked(registry_r1_root,'scratch/nni-caller-fixture');dest=run/'scratch/nni-caller-fixture'
    need(absent(dest),'registry R2 caller fixture already exists');shutil.copytree(source,dest,copy_function=shutil.copy2)
    need(sha(canonical(inventory(dest,'stage_inventory')))==REGISTRY_R1_FIXTURE,'copied registry caller fixture differs')
    return result
if transport_ok:
    if not registry_r1_reuse('legacy-caller-wire','sdk-caller-probe.mjs',replay_registry_r1_callers):
        if not prior_reuse('legacy-caller-wire','sdk-caller-probe.mjs',safe(run,'sdk-caller-probe.mjs').read_bytes(),replay_callers):
            group('legacy-caller-wire',current_callers)
else:
    for name in ('legacy-caller-wire',):
        groups[name]={'status':'NOT_EXECUTED','reason':'focused compile failed'}
        write('integration-group-'+name+'.json',groups[name])
# Fresh controls for the newly integrated raw configuration and retry/selector
# paths; all six routes use actual public SDK construction and owned transport.
integration_probe = "import assert from 'node:assert/strict';\nimport fs from 'node:fs';\nimport path from 'node:path';\nimport os from 'node:os';\nimport https from 'node:https';\nimport http from 'node:http';\nimport net from 'node:net';\nimport { execFileSync } from 'node:child_process';\nimport { createRequire } from 'node:module';\nimport { setTimeout as sleep } from 'node:timers/promises';\nconst require=createRequire(import.meta.url),cwd=process.cwd();\nconst common=n=>require(path.join(cwd,'emitted/common',n+'.js'));\nconst {loadOwnedKubernetesConfig:load}=common('httpKubernetesConfigCandidate');\nconst {readKubernetesEnvironmentStatus:readStatus}=common('httpKubernetesEnvironmentStatus');\nconst {createKubernetesReusableBinding:createBinding}=common('httpKubernetesReusableBindingCandidate');\nconst {TransportResourceGate}=common('httpResourceGate');\nconst {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,'emitted/common/httpKubernetesClientMigrationCandidate.js'));\nconst tmp=fs.mkdtempSync(path.join(os.tmpdir(),'integrated-kube-'));\nconst results=[],wire=[];\nconst checks=(label,fn)=>{fn();results.push(label);};\nconst token='fixture-raw-token';\nconst invalid=e=>e?.name==='HttpBudgetError'&&e?.code==='invalid';\nfunction cert(name){\n const key=path.join(tmp,name+'.key'),crt=path.join(tmp,name+'.crt');\n execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',key,'-out',crt],{stdio:'ignore'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,'utf8')};\n}\nfunction write(file,value){fs.writeFileSync(file,typeof value==='string'?value:JSON.stringify(value),{mode:0o600});}\nconst home=path.join(tmp,'home'),a=path.join(tmp,'a'),b=path.join(tmp,'b');\nfor(const d of [home,path.join(home,'.kube'),a,b])fs.mkdirSync(d);\nconst kube=(cluster,user,namespace='fixture-ns')=>({apiVersion:'v1',kind:'Config','current-context':'selected',clusters:[{name:'cluster',cluster}],users:[{name:'user',user}],contexts:[{name:'selected',context:{cluster:'cluster',user:'user',namespace}}]});\nconst context=c=>c.getContexts()[0];\nconst endpoint='https://127.0.0.1:9443';\nconst defaultFile=path.join(home,'.kube','config'),fileA=path.join(a,'config'),fileB=path.join(b,'config');\nfunction testConfigs(pair){\n const ca=path.join(a,'ca.crt'),tokenPath=path.join(b,'token');\n write(ca,pair.cert);write(tokenPath,token+'\\r\\n');\n write(defaultFile,kube({server:endpoint,'certificate-authority-data':Buffer.from(pair.cert).toString('base64')},{token}));\n checks('default-config',()=>{const c=load({},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const first=kube({server:endpoint,'certificate-authority':'ca.crt'},{token:'unused'});first.users=[];\n write(fileA,first);\n write(fileB,{apiVersion:'v1',kind:'Config',users:[{name:'user',user:{tokenFile:'token'}},{name:'unused',user:{tokenFile:'missing'}}]});\n checks('merged-relative-token-ca',()=>{const c=load({KUBECONFIG:fileA+path.delimiter+fileB},home);assert.equal(c.getCurrentUser().token,token);assert.equal(Buffer.from(c.getCurrentCluster().caData,'base64').toString(),pair.cert);});\n const inCluster=path.join(tmp,'serviceaccount');fs.mkdirSync(inCluster);\n write(path.join(inCluster,'ca.crt'),pair.cert);write(path.join(inCluster,'token'),token+'\\n');write(path.join(inCluster,'namespace'),'fixture-ns\\n');\n checks('incluster-precedence',()=>{const c=load({KUBERNETES_SERVICE_HOST:'127.0.0.1',KUBERNETES_SERVICE_PORT:'9443',KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT:inCluster,KUBECONFIG:'/missing-fixture'},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const negatives=[\n  ['token-ambiguity',{token,tokenFile:'missing'}],\n  ['unsupported-exec',{exec:{command:'fixture-must-not-run'},tokenFile:'missing'}],\n  ['unsupported-oidc',{'auth-provider':{name:'oidc'},tokenFile:'missing'}],\n  ['unsupported-basic',{username:'fixture',password:'fixture',tokenFile:'missing'}],\n  ['missing-token-file',{tokenFile:'missing'}],\n  ['invalid-inline-token',{token:token+'\\n'}]\n ];\n for(const [label,user] of negatives){write(fileA,kube({server:endpoint},user));checks(label,()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));}\n write(fileA,kube({server:'http://127.0.0.1:9443'},{token}));\n checks('plaintext-rejected',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n const duplicate=kube({server:endpoint},{token});duplicate.users.push(duplicate.users[0]);write(fileA,duplicate);\n checks('duplicate-selected-name',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n write(fileA,'a: 1\\na: 2\\n');\n checks('duplicate-yaml-key',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n checks('kubeflow-empty-condition',()=>assert.equal(readStatus({status:{conditions:[]}},false),undefined));\n checks('kubeflow-running',()=>assert.equal(readStatus({status:{conditions:[{type:'Created'},{type:'Running'}]}},false),'RUNNING'));\n checks('framework-complete',()=>assert.equal(readStatus({status:{state:'Completed',attemptStatus:{completionStatus:{type:{name:'Succeeded'}}}}},true),'SUCCEEDED'));\n checks('framework-malformed',()=>assert.throws(()=>readStatus({status:{state:'Completed'}},true)));\n}\nconst routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];\nconst crds=[];\nfor(const plural of ['tfjobs','pytorchjobs'])for(const version of ['v1alpha2','v1beta1','v1beta2','v1'])crds.push(['kubeflow.org',version,plural,plural==='tfjobs'?'TFJob':'PyTorchJob']);\ncrds.push(['frameworkcontroller.microsoft.com','v1','frameworks','Framework']);\nconst listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});\nasync function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}\nasync function routeProof(route,pair,proxyPair){\n const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';\n const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});\n const peers=new Set(),owners=[],expected=[],events=[];let server,proxy,binding,connects=0,warnings=0,opens=0,closes=0;\n const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};\n const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);\n try{\n  server=https.createServer(pair,(req,res)=>{\n   const e=expected[events.length];assert(e,'unexpected origin request');\n   const u=new URL(req.url,'https://fixture.invalid');\n   assert.equal(req.method,e.method);assert.equal(u.pathname,e.path);assert.deepEqual(Object.fromEntries(u.searchParams),e.query??{});\n   assert.equal(req.headers.authorization,'Bearer '+token);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);\n   let bytes=0;req.on('data',chunk=>{bytes+=chunk.length;assert(bytes<=8192);});\n   req.on('end',()=>{assert.equal(bytes,0);events.push({method:req.method,path:u.pathname,query:Object.fromEntries(u.searchParams),status:e.status,bytes});\n    res.writeHead(e.status,{'Content-Type':'application/json',...(e.status===503?{'Retry-After':'0'}:{})});res.end(JSON.stringify(e.body));});\n  });server.on('connection',track);\n  const port=await listen(server),origin='https://127.0.0.1:'+port;\n  let proxyUrl;\n  if(proxied){\n   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();proxy.on('connection',track);\n   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});\n   proxy.on('connect',(req,down,head)=>{\n    connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);\n    assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'));\n    const up=net.connect(port,'127.0.0.1');track(up);\n    up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});\n    down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());\n   });\n   proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);\n  }\n  write(fileA,kube({server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})},{token}));\n  const config=load({KUBECONFIG:fileA},home);\n  binding=createBinding(config,{gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,\n    proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,\n    additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});\n  const owned=Object.freeze({...binding.binding,selectorKind:'envId'}),general=new GeneralK8sClient(owned);\n  const storage='/apis/storage.k8s.io/v1/storageclasses';\n  expected.push({method:'GET',path:storage,status:503,body:{kind:'Status'}},{method:'GET',path:storage,status:200,body:{items:[{provisioner:'microk8s.io/hostpath',metadata:{name:'fixture-class'}}]}});\n  assert.equal(await general.getStorageClass(),'fixture-class');assert(empty());\n  expected.push({method:'GET',path:storage,status:403,body:{kind:'Status'}});\n  await assert.rejects(general.getStorageClass(),/HTTP 403/);assert(empty());\n  for(const [g,v,p,k] of crds){\n   const client=new KubernetesCRDClient(owned,{group:g,version:v,plural:p},k,v,'fixture','fixture-ns');\n   const labels=new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp'],['envId','one']]);\n   const before=events.length;\n   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp']])),invalid);\n   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','fixture-exp'],['trialId','one']])),invalid);\n   await assert.rejects(client.deleteKubernetesJob(new Map([['app','nni-kubernetes-trial'],['expId','other'],['envId','one']])),invalid);\n   assert.equal(events.length,before);\n   const endpoint='/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p;\n   expected.push({method:'DELETE',path:endpoint,query:{labelSelector:'app=nni-kubernetes-trial,expId=fixture-exp,envId=one',propagationPolicy:'Background'},status:200,body:{kind:'Status'}});\n   assert.equal(await client.deleteKubernetesJob(labels),true);assert(empty());\n  }\n  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');\n  await waitFor(()=>peers.size===0);assert(empty());assert.equal(binding.snapshot().active,0);\n  assert.equal(events.length,12);assert.equal(connects,proxied?12:0);assert.equal(opens,closes);\n  assert.equal(owners.length,12);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));\n  assert(scoped?warnings>0:warnings===0);\n  wire.push({route,events,connects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),closed:binding.snapshot().closed,warnings});\n }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}\n}\ntry{const target=cert('target'),proxy=cert('proxy');testConfigs(target);for(const route of routes)await routeProof(route,target,proxy);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',local:results,wire},null,2));}\nfinally{fs.rmSync(tmp,{recursive:true,force:true});}\n"
(run/'integration-probe.mjs').write_text(integration_probe)
def qualify_integration(report):
    labels=['default-config','merged-relative-token-ca','incluster-precedence','token-ambiguity','unsupported-exec','unsupported-oidc','unsupported-basic','missing-token-file','invalid-inline-token','plaintext-rejected','duplicate-selected-name','duplicate-yaml-key','kubeflow-empty-condition','kubeflow-running','framework-complete','framework-malformed']
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==labels,'integrated configuration/local coverage differs')
    routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect']
    need([r['route'] for r in report['wire']]==routes,'integrated route coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses'
    expected=[{'method':'GET','path':storage,'query':{},'status':s,'bytes':0} for s in (503,200,403)]
    for g,v,p in sdk_crds:
        expected.append({'method':'DELETE','path':'/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p,'query':{'labelSelector':'app=nni-kubernetes-trial,expId=fixture-exp,envId=one','propagationPolicy':'Background'},'status':200,'bytes':0})
    need(len(expected)==12,'integrated expected path coverage differs')
    for row in report['wire']:
        route=row['route'];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need(row['events']==expected and row['connects']==(12 if proxied else 0),'integrated wire sequence differs '+route)
        need(row['owners']==12 and row['opens']==row['closes'] and row['opens']>0 and row['peers']==0 and row['closed'] is True,'integrated ownership differs '+route)
        need(row['gate']=={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}},'integrated final gate differs '+route)
        need((row['warnings']>0 if scoped else row['warnings']==0),'integrated scoped warning differs '+route)
    return {'local':len(labels),'wire_routes':len(routes),'origins':sum(len(r['events']) for r in report['wire']),'connects':sum(r['connects'] for r in report['wire']),'peer_pairs':sum(r['opens'] for r in report['wire'])}
def current_integration():
    command('integration-syntax',[node,'--check',run/'integration-probe.mjs'],30)
    raw=command('integration-tests',[node,run/'integration-probe.mjs'],300,True)
    need(not any(x in raw for x in (b'fixture-raw-token',b'synthetic-secret')) and not (run/'integration-tests.stderr').read_bytes(),'integrated credential leak or stderr')
    report=json.loads(raw);write('integration-observations.json',report);result=qualify_integration(report);write('integration-summary.json',result);return result
if transport_ok:
    if not compat_reuse('configuration-retry-selector','integration-probe.mjs',safe(run,'integration-probe.mjs').read_bytes(),lambda:compat_report('integration',qualify_integration)):
        group('configuration-retry-selector',current_integration)
else:
    groups['configuration-retry-selector']={'status':'NOT_EXECUTED','reason':'focused compile failed'}
    write('integration-group-configuration-retry-selector.json',groups['configuration-retry-selector'])

# Actual reusable environment classes (host mount/copy and unrelated imports are fixtures).
application_probe = "import assert from 'node:assert/strict';\nimport fs from 'node:fs';\nimport path from 'node:path';\nimport os from 'node:os';\nimport https from 'node:https';\nimport http from 'node:http';\nimport net from 'node:net';\nimport { execFileSync } from 'node:child_process';\nimport { createRequire } from 'node:module';\nimport { setTimeout as sleep } from 'node:timers/promises';\nconst require=createRequire(import.meta.url),cwd=process.cwd();\nconst common=n=>require(path.join(cwd,'emitted/common',n+'.js'));\nconst {loadOwnedKubernetesConfig:load}=common('httpKubernetesConfigCandidate');\nconst {readKubernetesEnvironmentStatus:readStatus}=common('httpKubernetesEnvironmentStatus');\nconst {createKubernetesReusableBinding:createBinding}=common('httpKubernetesReusableBindingCandidate');\nconst {TransportResourceGate}=common('httpResourceGate');\nconst {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,'emitted/common/httpKubernetesClientMigrationCandidate.js'));\nconst tmp=fs.mkdtempSync(path.join(os.tmpdir(),'integrated-kube-'));\nconst results=[],wire=[];\nconst checks=(label,fn)=>{fn();results.push(label);};\nconst token='fixture-raw-token';\nconst invalid=e=>e?.name==='HttpBudgetError'&&e?.code==='invalid';\nfunction cert(name){\n const key=path.join(tmp,name+'.key'),crt=path.join(tmp,name+'.crt');\n execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',key,'-out',crt],{stdio:'ignore'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,'utf8')};\n}\nfunction write(file,value){fs.writeFileSync(file,typeof value==='string'?value:JSON.stringify(value),{mode:0o600});}\nconst home=path.join(tmp,'home'),a=path.join(tmp,'a'),b=path.join(tmp,'b');\nfor(const d of [home,path.join(home,'.kube'),a,b])fs.mkdirSync(d);\nconst kube=(cluster,user,namespace='fixture-ns')=>({apiVersion:'v1',kind:'Config','current-context':'selected',clusters:[{name:'cluster',cluster}],users:[{name:'user',user}],contexts:[{name:'selected',context:{cluster:'cluster',user:'user',namespace}}]});\nconst context=c=>c.getContexts()[0];\nconst endpoint='https://127.0.0.1:9443';\nconst defaultFile=path.join(home,'.kube','config'),fileA=path.join(a,'config'),fileB=path.join(b,'config');\nfunction testConfigs(pair){\n const ca=path.join(a,'ca.crt'),tokenPath=path.join(b,'token');\n write(ca,pair.cert);write(tokenPath,token+'\\r\\n');\n write(defaultFile,kube({server:endpoint,'certificate-authority-data':Buffer.from(pair.cert).toString('base64')},{token}));\n checks('default-config',()=>{const c=load({},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const first=kube({server:endpoint,'certificate-authority':'ca.crt'},{token:'unused'});first.users=[];\n write(fileA,first);\n write(fileB,{apiVersion:'v1',kind:'Config',users:[{name:'user',user:{tokenFile:'token'}},{name:'unused',user:{tokenFile:'missing'}}]});\n checks('merged-relative-token-ca',()=>{const c=load({KUBECONFIG:fileA+path.delimiter+fileB},home);assert.equal(c.getCurrentUser().token,token);assert.equal(Buffer.from(c.getCurrentCluster().caData,'base64').toString(),pair.cert);});\n const inCluster=path.join(tmp,'serviceaccount');fs.mkdirSync(inCluster);\n write(path.join(inCluster,'ca.crt'),pair.cert);write(path.join(inCluster,'token'),token+'\\n');write(path.join(inCluster,'namespace'),'fixture-ns\\n');\n checks('incluster-precedence',()=>{const c=load({KUBERNETES_SERVICE_HOST:'127.0.0.1',KUBERNETES_SERVICE_PORT:'9443',KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT:inCluster,KUBECONFIG:'/missing-fixture'},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const negatives=[\n  ['token-ambiguity',{token,tokenFile:'missing'}],\n  ['unsupported-exec',{exec:{command:'fixture-must-not-run'},tokenFile:'missing'}],\n  ['unsupported-oidc',{'auth-provider':{name:'oidc'},tokenFile:'missing'}],\n  ['unsupported-basic',{username:'fixture',password:'fixture',tokenFile:'missing'}],\n  ['missing-token-file',{tokenFile:'missing'}],\n  ['invalid-inline-token',{token:token+'\\n'}]\n ];\n for(const [label,user] of negatives){write(fileA,kube({server:endpoint},user));checks(label,()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));}\n write(fileA,kube({server:'http://127.0.0.1:9443'},{token}));\n checks('plaintext-rejected',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n const duplicate=kube({server:endpoint},{token});duplicate.users.push(duplicate.users[0]);write(fileA,duplicate);\n checks('duplicate-selected-name',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n write(fileA,'a: 1\\na: 2\\n');\n checks('duplicate-yaml-key',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n checks('kubeflow-empty-condition',()=>assert.equal(readStatus({status:{conditions:[]}},false),undefined));\n checks('kubeflow-running',()=>assert.equal(readStatus({status:{conditions:[{type:'Created'},{type:'Running'}]}},false),'RUNNING'));\n checks('framework-complete',()=>assert.equal(readStatus({status:{state:'Completed',attemptStatus:{completionStatus:{type:{name:'Succeeded'}}}}},true),'SUCCEEDED'));\n checks('framework-malformed',()=>assert.throws(()=>readStatus({status:{state:'Completed'}},true)));\n}\nconst routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];\nconst crds=[];\nfor(const plural of ['tfjobs','pytorchjobs'])for(const version of ['v1alpha2','v1beta1','v1beta2','v1'])crds.push(['kubeflow.org',version,plural,plural==='tfjobs'?'TFJob':'PyTorchJob']);\ncrds.push(['frameworkcontroller.microsoft.com','v1','frameworks','Framework']);\nconst listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});\nasync function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}\n// Uses exact candidate sources via local transpile; no host command is executed.\nconst Module=require('node:module'), ts=require(path.join(cwd,'node_modules/typescript'));\nconst envBase='training_service/reusable/';\nconst envFiles=[envBase+'environment.ts',...['kubernetes','kubeflow','frameworkcontroller'].map(n=>envBase+'environments/kubernetes/'+n+'EnvironmentService.ts')];\nlet hostCommands=[];\nconst logger={info:()=>undefined,debug:()=>undefined,error:()=>undefined,warning:()=>undefined,trace:()=>undefined};\nconst modules=new Map(),origLoad=Module._load;\nconst fakeAzure=new Proxy({}, {get(){throw Error('Azure fixture access forbidden');}});\nconst sdkModule=rel=>require(path.join(cwd,'emitted',rel+'.js'));\nfunction compileEnvironments(){\n const stub={\n  'common/log':{getLogger:()=>logger},\n  'common/exec_command':{execCommand:async command=>{hostCommands.push(command);assert(/^(mkdir -p |sudo mount |cp -r )/.test(command));return {stdout:'',stderr:''};}},\n  'common/experimentConfig':{toMegaBytes:value=>{assert.equal(value,'1024mb');return 1024;}},\n  'common/utils':{uniqueString:()=>{throw Error('Unexpected secret allocation');},delay:()=>{throw Error('Unexpected delay');}},\n  'azure-storage':{__esModule:true,default:fakeAzure},\n  'training_service/kubernetes/azureStorageClientUtils':{AzureStorageClientUtility:fakeAzure},\n  'training_service/kubernetes/kubernetesApiClient':sdkModule('training_service/kubernetes/kubernetesApiClient'),\n  'training_service/kubernetes/kubeflow/kubeflowApiClient':sdkModule('training_service/kubernetes/kubeflow/kubeflowApiClient'),\n  '../../../kubernetes/frameworkcontroller/frameworkcontrollerApiClient':sdkModule('training_service/kubernetes/frameworkcontroller/frameworkcontrollerApiClient'),\n  'training_service/kubernetes/kubeflow/kubeflowConfig':{},\n  'training_service/kubernetes/kubernetesConfig':{},\n  'common/httpKubernetesEnvironmentStatus':common('httpKubernetesEnvironmentStatus'),\n  './channels/webCommandChannel':{WebCommandChannel:{getInstance:()=>{throw Error('No command channel in fixture');}}},\n  './commandChannel':{},\n  'js-base64':{Base64:{encode:()=>{throw Error('Unexpected Azure secret');}}},\n  'typescript-string-operations':{String:{Format:()=>{throw Error('Unexpected secret name');}}}\n };\n const parents=new Set(envFiles.map(f=>path.join(cwd,f)));\n Module._load=function(spec,parent,isMain){\n  if(parents.has(parent?.filename)){\n   if(spec==='training_service/reusable/environment'||spec==='../../environment')return modules.get(envFiles[0]);\n   if(spec==='./kubernetesEnvironmentService')return modules.get(envFiles[1]);\n   if(spec==='../../../../common/experimentConfig' && parent.filename===path.join(cwd,envFiles[3]))return stub['common/experimentConfig'];\n   if(Object.hasOwn(stub,spec))return stub[spec];\n   assert(['path','fs','events'].includes(spec),'unexpected environment dependency '+spec);\n  }\n  return origLoad.call(this,spec,parent,isMain);\n };\n try {\n  for(const rel of envFiles){\n   const file=path.join(cwd,rel),raw=fs.readFileSync(file,'utf8');\n   const c=ts.transpileModule(raw,{fileName:file,compilerOptions:{target:ts.ScriptTarget.ESNext,module:ts.ModuleKind.CommonJS,esModuleInterop:true,strict:true},reportDiagnostics:true});\n   assert(!c.diagnostics.some(x=>x.category===ts.DiagnosticCategory.Error));\n   const m=new Module(file);m.filename=file;m.paths=Module._nodeModulePaths(path.dirname(file));m._compile(c.outputText,file);modules.set(rel,m.exports);\n  }\n } finally {Module._load=origLoad;}\n}\nconst rows=[];\nconst tokens=['fixture-rotation-initial','fixture-rotation-fresh','fixture-rotation-replay','fixture-rotation-later'];\nfunction statusBody(framework,complete){return framework?{status:complete?{state:'Completed',attemptStatus:{completionStatus:{type:{name:'Succeeded'}}}}:{state:'AttemptRunning'}}:{status:{conditions:[{type:complete?'Succeeded':'Running'}]}};}\nasync function applicationRoute(route,pair,proxyPair){\n const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';\n const peers=new Set();let server,proxy,active,connects=0,opens=0,closes=0;\n const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};\n try{\n  server=https.createServer(pair,(req,res)=>{\n   const e=active.expected[active.events.length];assert(e,'unexpected origin request');\n   const u=new URL(req.url,'https://fixture.invalid');assert.equal(req.method,e.method);assert.equal(u.pathname,e.path);assert.deepEqual(Object.fromEntries(u.searchParams),e.query??{});\n   assert.equal(req.headers.authorization,'Bearer '+tokens[e.token]);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);\n   const chunks=[];let size=0;req.on('data',chunk=>{size+=chunk.length;assert(size<=65536);chunks.push(chunk);});\n   req.on('end',()=>{\n    const raw=Buffer.concat(chunks).toString('utf8');let manifest;\n    if(e.method==='POST'){\n     manifest=JSON.parse(raw);assert.deepEqual(manifest.metadata,e.metadata);assert.equal(manifest.apiVersion,e.apiVersion);assert.equal(manifest.kind,e.kind);\n     const framework=e.kind==='Framework';let pod;\n     if(framework){assert.equal(manifest.spec.executionType,'Start');assert.equal(manifest.spec.taskRoles.length,1);const role=manifest.spec.taskRoles[0];assert.equal(role.name,'worker');assert.equal(role.taskNumber,1);assert.deepEqual(role.frameworkAttemptCompletionPolicy,{minFailedTaskCount:1,minSucceededTaskCount:1});pod=role.task.pod.spec;assert.equal(pod.containers[0].name,'framework');assert.equal(pod.containers[0].ports[0].containerPort,4000);assert.equal(pod.initContainers[0].name,'frameworkbarrier');assert.equal(pod.serviceAccountName,'fixture-service');}\n     else {const spec=manifest.spec[e.kind==='TFJob'?'tfReplicaSpecs':'pytorchReplicaSpecs'];assert.equal(spec.Worker.replicas,1);pod=spec.Worker.template.spec;assert.equal(pod.containers[0].name,e.kind==='TFJob'?'tensorflow':'pytorch');}\n     const c=pod.containers[0];assert.equal(c.image,'fixture.invalid/runner:1');assert.deepEqual(c.resources,{requests:{memory:'1024Mi',cpu:'1'},limits:{memory:'1024Mi',cpu:'1'}});assert.deepEqual(pod.volumes[0],{name:'nni-vol',nfs:{server:'fixture-nfs',path:'/fixture'}});assert.deepEqual(c.volumeMounts[0],{name:'nni-vol',mountPath:'/tmp/mount'});assert.deepEqual(c.args??c.command,['sh','/tmp/mount/nni/fixture-exp/one_run.sh']);\n    } else assert.equal(size,0);\n    active.events.push({method:req.method,path:u.pathname,query:Object.fromEntries(u.searchParams),status:e.status,credential:e.token,bytes:size,...(manifest?{manifest}:{})});\n    if(e.rotate!==undefined)write(active.tokenFile,tokens[e.rotate]+'\\n');\n    if(e.remove)fs.unlinkSync(active.tokenFile);\n    res.writeHead(e.status,{'Content-Type':'application/json'});res.end(JSON.stringify(e.body??{kind:'Status'}));\n   });\n  });server.on('connection',track);\n  const port=await listen(server),origin='https://127.0.0.1:'+port;let proxyUrl;\n  if(proxied){\n   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();proxy.on('connection',track);\n   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});\n   proxy.on('connect',(req,down,head)=>{connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'));const up=net.connect(port,'127.0.0.1');track(up);up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());});\n   proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);\n  }\n  for(const [g,v,p,k] of crds){\n   const dir=fs.mkdtempSync(path.join(tmp,'environment-'));const tokenPath=path.join(dir,'token');write(tokenPath,tokens[0]+'\\r\\n');\n   let config,environment={};\n   if(scoped){const file=path.join(dir,'config');write(file,kube({server:origin,'insecure-skip-tls-verify':true,...(proxyUrl?{'proxy-url':proxyUrl}:{})},{tokenFile:'token'}));config=load({KUBECONFIG:file},home);}\n   else {write(path.join(dir,'ca.crt'),pair.cert);write(path.join(dir,'namespace'),'fixture-ns\\n');config=load({KUBERNETES_SERVICE_HOST:'127.0.0.1',KUBERNETES_SERVICE_PORT:String(port),KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT:dir},home);if(proxyUrl)environment={HTTPS_PROXY:proxyUrl};}\n   const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});let warnings=0;const owners=[];\n   const binding=createBinding(config,{gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment,allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});\n   const owned=Object.freeze({...binding,binding:Object.freeze({...binding.binding,selectorKind:'envId'})});\n   const role={memorySize:'1024mb',cpuNumber:1,gpuNumber:0,dockerImage:'fixture.invalid/runner:1',replicas:1,name:'worker',taskNumber:1,frameworkAttemptCompletionPolicy:{minFailedTaskCount:1,minSucceedTaskCount:1}};\n   const cfg={operator:p==='tfjobs'?'tf-operator':'pytorch-operator',apiVersion:v,worker:role,taskRoles:[role],serviceAccountName:'fixture-service',maxTrialNumberPerGpu:1,storage:{storageType:'nfs',server:'fixture-nfs',path:'/fixture'}};\n   const framework=k==='Framework',Ctor=framework?modules.get(envFiles[3]).FrameworkControllerEnvironmentService:modules.get(envFiles[2]).KubeflowEnvironmentService;\n   fs.mkdirSync(path.join(dir,'environment-temp'));hostCommands=[];\n   const startConnects=connects,startOpens=opens,startCloses=closes;\n   const job='nniexpfixture-expenvone',endpoint='/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p,metadata={name:job,namespace:'fixture-ns',labels:{app:'nni-kubernetes-trial',expId:'fixture-exp',envId:'one'}};\n   active={tokenFile:tokenPath,events:[],expected:[\n    {method:'POST',path:endpoint,status:201,token:1,metadata,apiVersion:g+'/'+v,kind:k},\n    {method:'GET',path:endpoint+'/'+job,status:401,token:1,rotate:2},\n    {method:'GET',path:endpoint+'/'+job,status:200,token:2,body:statusBody(framework,false)},\n    {method:'GET',path:endpoint+'/'+job,status:401,token:3,rotate:2},\n    {method:'GET',path:endpoint+'/'+job,status:401,token:2},\n    {method:'GET',path:endpoint+'/'+job,status:401,token:2,remove:true},\n    {method:'GET',path:endpoint+'/'+job,status:200,token:3,body:statusBody(framework,true)},\n    {method:'DELETE',path:endpoint,status:401,token:3,query:{labelSelector:'app=nni-kubernetes-trial,expId=fixture-exp,envId=one',propagationPolicy:'Background'}},\n    {method:'DELETE',path:endpoint,status:200,token:3,query:{labelSelector:'app=nni-kubernetes-trial,expId=fixture-exp,envId=one',propagationPolicy:'Background'}}]};\n   const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(x=>x===0);\n   let service;\n   try{\n    // Rotate after binding construction, before first dispatch. No cached fallback.\n    write(tokenPath,tokens[1]+'\\n');service=new Ctor(cfg,{experimentId:'fixture-exp',logDir:dir},owned);const env=service.createEnvironmentInformation('one','one');env.command='fixture-run';env.setStatus('WAITING');\n    await service.startEnvironment(env);assert.equal(env.trackingUrl,'nfs://fixture-nfs:nni/fixture-exp');assert.equal(env.status,'WAITING');assert.equal(active.events.length,1);assert(empty());\n    const script=fs.readFileSync(path.join(dir,'environment-temp','one_run.sh'),'utf8');assert(script.includes('fixture-run')&&script.includes('trialrunner_stdout'));if(framework)assert(script.includes('FB_WORKER_PORT=4000'));\n    await service.refreshEnvironmentsStatus([env]);assert.equal(env.status,'RUNNING');assert.equal(active.events.length,3);assert(empty());\n    write(tokenPath,tokens[3]);await assert.rejects(service.refreshEnvironmentsStatus([env]));assert.equal(env.status,'RUNNING');assert.equal(active.events.length,5);assert(empty());\n    await assert.rejects(service.refreshEnvironmentsStatus([env]));assert.equal(active.events.length,6);assert(empty());assert.equal(env.status,'RUNNING');\n    await assert.rejects(service.refreshEnvironmentsStatus([env]));assert.equal(active.events.length,6);assert(empty());\n    write(tokenPath,tokens[3]);await service.refreshEnvironmentsStatus([env]);assert.equal(env.status,'SUCCEEDED');await service.refreshEnvironmentsStatus([env]);assert.equal(active.events.length,7);assert(empty());\n    await assert.rejects(service.stopEnvironment(env));assert.equal(active.events.length,8);assert(empty());await service.stopEnvironment(env);assert.equal(active.events.length,9);assert(empty());\n    service.closeTransport();await assert.rejects(new GeneralK8sClient(owned.binding).getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');await waitFor(()=>peers.size===0);\n    assert.equal(owners.length,9);assert(owners.every(f=>{const x=f();return x.pending===0&&(!proxied||x.allClosed===true);}));assert.equal(connects-startConnects,proxied?9:0);assert.equal(opens-startOpens,closes-startCloses);assert(scoped?warnings>0:warnings===0);assert.equal(hostCommands.length,4);assert.deepEqual(hostCommands.map(x=>x.split(' ').slice(0,2).join(' ')),['mkdir -p','sudo mount','mkdir -p','cp -r']);\n    rows.push({route,g,v,p,k,credentialSource:scoped?'relative-file':'in-cluster',events:active.events,status:env.status,scriptChecked:true,terminalPollSkipped:true,missingFileNoDispatch:true,closedRejected:true,hostCommands:hostCommands.length,connects:connects-startConnects,opens:opens-startOpens,closes:closes-startCloses,owners:owners.length,gate:gate.snapshot(),binding:owned.snapshot(),warnings});\n   }finally{owned.close();for(const peer of peers)peer.destroy();fs.rmSync(dir,{recursive:true,force:true});}\n  }\n }finally{for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}\n}\ntry{compileEnvironments();const target=cert('target'),proxy=cert('proxy');for(const route of routes)await applicationRoute(route,target,proxy);assert.equal(rows.length,54);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',rows},null,2));}\nfinally{fs.rmSync(tmp,{recursive:true,force:true});}\n"
need(sha(application_probe.encode())=='d61b64d3fbb16b55554eb9e976e2f6f8bbf1f427f86985284544c988237b1760','application probe base differs');application_probe=rep(application_probe,"  'common/httpKubernetesEnvironmentStatus':common('httpKubernetesEnvironmentStatus'),","  'common/httpKubernetesEnvironmentStatus':common('httpKubernetesEnvironmentStatus'),\n  'common/httpKubernetesRegistryCredential':common('httpKubernetesRegistryCredential'),");need(sha(application_probe.encode())=='bab6fd18e77d775858162e62ead6440c2773d51fcac43101d459d0b19429b56b','registry application fixture patch differs');(run/'application-probe.mjs').write_text(application_probe)
def qualify_application(report):
    need(report['status']=='COLLECTED_NOT_ACCEPTED','application report status differs')
    expected_cases=[(route,g,v,p) for route in route_names for g,v,p in sdk_crds]
    need([(row['route'],row['g'],row['v'],row['p']) for row in report['rows']]==expected_cases and len(expected_cases)==54,'application route/CRD coverage differs')
    total=connects=peers=0
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    for row in report['rows']:
        route,g,v,p=(row[x] for x in ('route','g','v','p'));kind={'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[p];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        endpoint='/apis/'+g+'/'+v+'/namespaces/fixture-ns/'+p;job='nniexpfixture-expenvone';get=endpoint+'/'+job;query={'labelSelector':'app=nni-kubernetes-trial,expId=fixture-exp,envId=one','propagationPolicy':'Background'}
        expected=[('POST',endpoint,{},201,1),('GET',get,{},401,1),('GET',get,{},200,2),('GET',get,{},401,3),('GET',get,{},401,2),('GET',get,{},401,2),('GET',get,{},200,3),('DELETE',endpoint,query,401,3),('DELETE',endpoint,query,200,3)]
        need([(e['method'],e['path'],e['query'],e['status'],e['credential']) for e in row['events']]==expected,'application wire or credential sequence differs')
        need(row['k']==kind and row['credentialSource']==('relative-file' if scoped else 'in-cluster'),'application identity differs')
        post=row['events'][0];manifest=post['manifest'];need(post['bytes']>0 and manifest['apiVersion']==g+'/'+v and manifest['kind']==kind and manifest['metadata']=={'name':job,'namespace':'fixture-ns','labels':{'app':'nni-kubernetes-trial','expId':'fixture-exp','envId':'one'}},'application manifest scope differs')
        if kind=='Framework':
            spec=manifest['spec'];need(spec['executionType']=='Start' and len(spec['taskRoles'])==1,'framework manifest differs');role=spec['taskRoles'][0];need(role['name']=='worker' and role['taskNumber']==1 and role['frameworkAttemptCompletionPolicy']=={'minFailedTaskCount':1,'minSucceededTaskCount':1},'framework role differs');pod=role['task']['pod']['spec'];need(pod['serviceAccountName']=='fixture-service' and pod['initContainers'][0]['name']=='frameworkbarrier','framework service or barrier differs')
        else:
            worker=manifest['spec']['tfReplicaSpecs' if kind=='TFJob' else 'pytorchReplicaSpecs']['Worker'];need(worker['replicas']==1,'replica count differs');pod=worker['template']['spec']
        c=pod['containers'][0];need(c['image']=='fixture.invalid/runner:1' and c['name']=={'TFJob':'tensorflow','PyTorchJob':'pytorch','Framework':'framework'}[kind] and c['resources']=={'requests':{'memory':'1024Mi','cpu':'1'},'limits':{'memory':'1024Mi','cpu':'1'}} and pod['volumes'][0]=={'name':'nni-vol','nfs':{'server':'fixture-nfs','path':'/fixture'}} and c['volumeMounts'][0]=={'name':'nni-vol','mountPath':'/tmp/mount'} and c.get('args',c.get('command'))==['sh','/tmp/mount/nni/fixture-exp/one_run.sh'],'application manifest content differs')
        need(all(e['bytes']==0 and 'manifest' not in e for e in row['events'][1:]) and row['status']=='SUCCEEDED' and all(row[x] is True for x in ('scriptChecked','terminalPollSkipped','missingFileNoDispatch','closedRejected')) and row['hostCommands']==4,'application lifecycle differs')
        need(row['gate']==empty and row['binding']=={'closed':True,'active':0} and row['owners']==9 and row['connects']==(9 if proxied else 0) and row['opens']==row['closes'] and row['opens']>=9 and (row['warnings']>0 if scoped else row['warnings']==0),'application ownership differs')
        total+=len(row['events']);connects+=row['connects'];peers+=row['opens']
    need(total==486 and connects==324,'application wire totals differ')
    return {'qualified':54,'origins':total,'connects':connects,'peer_pairs':peers,'probe_sha256':digest(run/'application-probe.mjs')}
accepted_application_report=load(safe(credential_r2_root,'application-observations.json'))
need(accepted_application_report==load(safe(credential_r2_root,'application-tests.stdout')),'accepted application report/stdout differs')
accepted_application=type(qualify_application)(qualify_application.__code__,{**globals(),'run':credential_r2_root})(accepted_application_report)
need(accepted_application==load(safe(credential_r2_root,'application-summary.json')) and accepted_application['qualified']==54,'accepted application replay differs')
write('accepted-credential-r2-application-replay.json',accepted_application)
def current_application():
    command('application-syntax',[node,'--check',run/'application-probe.mjs'],30)
    raw=command('application-tests',[node,run/'application-probe.mjs'],600,True)
    need(not any(x in raw for x in (b'fixture-rotation-',b'synthetic-secret')) and not (run/'application-tests.stderr').read_bytes(),'application credential leak or stderr')
    report=json.loads(raw);write('application-observations.json',report);result=qualify_application(report);write('application-summary.json',result);return result
def replay_registry_r1_application():
    report=load(safe(registry_r1_root,'application-observations.json'));need(report==load(safe(registry_r1_root,'application-tests.stdout')) and not safe(registry_r1_root,'application-tests.stderr').read_bytes(),'registry R1 application stdout/stderr differs')
    result=type(qualify_application)(qualify_application.__code__,{**globals(),'run':registry_r1_root})(report)
    need(result==load(safe(registry_r1_root,'application-summary.json')) and result['qualified']==54,'registry R1 application summary differs');return result
if transport_ok:
    if not registry_r1_reuse('reusable-application-credential-lifecycle','application-probe.mjs',replay_registry_r1_application):group('reusable-application-credential-lifecycle',current_application)
else:
    groups['reusable-application-credential-lifecycle']={'status':'NOT_EXECUTED','reason':'focused compile failed'};write('integration-group-reusable-application-credential-lifecycle.json',groups['reusable-application-credential-lifecycle'])

oidc_integrated_probe = "import assert from 'node:assert/strict';\nimport { generateKeyPairSync, sign } from 'node:crypto';\nimport fs from 'node:fs';\nimport path from 'node:path';\nimport os from 'node:os';\nimport https from 'node:https';\nimport http from 'node:http';\nimport net from 'node:net';\nimport { execFileSync } from 'node:child_process';\nimport { createRequire } from 'node:module';\nimport { setTimeout as sleep } from 'node:timers/promises';\nconst require=createRequire(import.meta.url),cwd=process.cwd();\nconst common=n=>require(path.join(cwd,'emitted/common',n+'.js'));\nconst {loadOwnedKubernetesConfig:load}=common('httpKubernetesConfigCandidate');\nconst {HttpOperationBudget}=common('httpOperationBudget');\nconst {createExecCredentialProvider}=common('httpKubernetesExecCredential');\nconst {createKubernetesReusableBinding:createBinding}=common('httpKubernetesReusableBindingCandidate');\nconst {TransportResourceGate}=common('httpResourceGate');\nconst {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,'emitted/common/httpKubernetesClientMigrationCandidate.js'));\nconst tmp=fs.mkdtempSync(path.join(os.tmpdir(),'integrated-kube-'));\nconst results=[],wire=[],faults=[];\nconst checks=(label,fn)=>{fn();results.push(label);};\nconst token='fixture-raw-token';\nconst invalid=e=>e?.name==='HttpBudgetError'&&e?.code==='invalid';\nfunction cert(name){\n const key=path.join(tmp,name+'.key'),crt=path.join(tmp,name+'.crt');\n execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',key,'-out',crt],{stdio:'ignore'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,'utf8')};\n}\nfunction write(file,value){fs.writeFileSync(file,typeof value==='string'?value:JSON.stringify(value),{mode:0o600});}\nconst home=path.join(tmp,'home'),a=path.join(tmp,'a'),b=path.join(tmp,'b');\nfor(const d of [home,path.join(home,'.kube'),a,b])fs.mkdirSync(d);\nconst kube=(cluster,user,namespace='fixture-ns')=>({apiVersion:'v1',kind:'Config','current-context':'selected',clusters:[{name:'cluster',cluster}],users:[{name:'user',user}],contexts:[{name:'selected',context:{cluster:'cluster',user:'user',namespace}}]});\nconst context=c=>c.getContexts()[0];\nconst endpoint='https://127.0.0.1:9443';\nconst defaultFile=path.join(home,'.kube','config'),fileA=path.join(a,'config'),fileB=path.join(b,'config');\nconst routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];\nconst listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});\nasync function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}\nconst storage='/apis/storage.k8s.io/v1/storageclasses',post='/api/v1/namespaces/fixture-ns/configmaps',del='/apis/apps/v1/namespaces/fixture-ns/deployments/one';\nconst manifest={apiVersion:'v1',kind:'ConfigMap',metadata:{name:'one',namespace:'fixture-ns'},data:{fixture:'value'}};\nconst value={items:[{provisioner:'microk8s.io/hostpath',metadata:{name:'fixture-class'}}]};\nconst empty=gate=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(v=>v===0);\nconst keys=[generateKeyPairSync('rsa',{modulusLength:2048}),generateKeyPairSync('rsa',{modulusLength:2048})];\nconst jwk=i=>({...keys[i].publicKey.export({format:'jwk'}),kid:'key-'+i,alg:'RS256',use:'sig'});\nfunction jwt(issuer,generation,options={}){\n const key=options.key??(generation===1?0:1),now=Math.floor(Date.now()/1000);\n const claims={iss:issuer,sub:'fixture-subject',aud:'fixture-client',iat:now-120,exp:now+600,generation,...options.claims};\n const header={alg:'RS256',typ:'JWT',kid:'key-'+key,...options.header};\n const data=[header,claims].map(x=>Buffer.from(JSON.stringify(x)).toString('base64url')).join('.');\n return data+'.'+sign('RSA-SHA256',Buffer.from(data),keys[options.signKey??key].privateKey).toString('base64url');\n}\nfunction reply(res,status,data){res.writeHead(status,{'Content-Type':'application/json'});res.end(JSON.stringify(data));}\nasync function routeProof(route,pair,proxyPair,issuerPair){\n const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';\n const gate=new TransportResourceGate(),peers=new Set(),owners=[],expected=[],events=[],identity=[];\n let server,proxy,discovery,jwks,tokenServer,binding,connects=0,warnings=0,opens=0,closes=0,issuer,jwksUrl,tokenUrl,refreshes=0,mode='normal',initial,barrier;\n const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};\n const servers=[];const serve=async fn=>{const s=https.createServer(issuerPair,fn);servers.push(s);s.on('connection',track);return [s,'https://127.0.0.1:'+await listen(s)];};\n const noAuth=req=>{assert.equal(req.headers.authorization,undefined);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);};\n const push=(method,url,status,generation)=>expected.push({method,url,status,generation});\n const issued=new Map();\n const issue=(g,options)=>{const t=jwt(issuer,g,options);issued.set(g,t);return t;};\n try{\n  [discovery,issuer]=await serve((req,res)=>{\n   noAuth(req);assert.equal(req.method,'GET');assert.equal(req.url,'/.well-known/openid-configuration');identity.push('discovery');\n   const send=()=>{if(mode==='redirect'){res.setHeader('Location',tokenUrl+'/token');reply(res,302,{});return;}reply(res,200,{issuer:mode==='wrong-issuer'?issuer+'/wrong':issuer,jwks_uri:mode==='forbidden-endpoint'?'https://127.0.0.1:1/jwks':jwksUrl+'/jwks',token_endpoint:tokenUrl+'/token',token_endpoint_auth_methods_supported:['client_secret_post','none']});};\n   if(barrier){const b=barrier;barrier=undefined;b.enter();void b.release.then(send);}else send();\n  });\n  [jwks,jwksUrl]=await serve((req,res)=>{\n   noAuth(req);assert.equal(req.method,'GET');assert.equal(req.url,'/jwks');identity.push('jwks');\n   reply(res,200,{keys:mode==='duplicate-key'?[jwk(0),jwk(0)]:refreshes===0?[jwk(0)]:[jwk(1)]});\n  });\n  [tokenServer,tokenUrl]=await serve((req,res)=>{\n   noAuth(req);assert.equal(req.method,'POST');assert.equal(req.url,'/token');assert.equal(req.headers['content-type'],'application/x-www-form-urlencoded');\n   const chunks=[];req.on('data',x=>chunks.push(x));req.on('end',()=>{\n    const form=new URLSearchParams(Buffer.concat(chunks).toString());\n    assert.equal(form.get('grant_type'),'refresh_token');assert.equal(form.get('client_id'),'fixture-client');assert(form.get('client_secret')===(mode==='public-client'?null:'fixture-oidc-secret'),'client secret differs');\n    assert(form.get('refresh_token')===(refreshes===0?'fixture-refresh-initial':'fixture-refresh-rotated'),'refresh rotation differs');\n    refreshes++;identity.push('token');\n    const g=refreshes+1;reply(res,200,{token_type:'Bearer',access_token:'fixture-access',id_token:issue(g,mode==='wrong-subject'?{claims:{sub:'wrong'}}:undefined),...(refreshes===1?{refresh_token:'fixture-refresh-rotated'}:{})});\n   });\n  });\n  server=https.createServer(pair,(req,res)=>{\n   const e=expected[events.length];assert(e,'unexpected origin request');assert.equal(req.method,e.method);assert.equal(req.url,e.url);\n   assert(req.headers.authorization==='Bearer '+issued.get(e.generation),'API identity differs');assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);\n   const chunks=[];let bytes=0;req.on('data',chunk=>{bytes+=chunk.length;assert(bytes<=8192);chunks.push(chunk);});\n   req.on('end',()=>{if(e.method==='POST')assert.deepEqual(JSON.parse(Buffer.concat(chunks).toString()),manifest);else assert.equal(bytes,0);events.push({...e,bytes});reply(res,e.status,e.status===200&&e.method==='GET'?value:{kind:'Status'});});\n  });servers.push(server);server.on('connection',track);\n  const port=await listen(server),origin='https://127.0.0.1:'+port;let proxyUrl;\n  if(proxied){\n   proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();servers.push(proxy);proxy.on('connection',track);\n   proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});\n   proxy.on('connect',(req,down,head)=>{\n    connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);\n    assert(req.headers['proxy-authorization']==='Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'),'proxy authorization differs');\n    const up=net.connect(port,'127.0.0.1');track(up);up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());\n   });proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);\n  }\n  initial=issue(1);const configPath=path.join(a,'oidc-config');\n  const cluster={server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})};\n  const caPath=path.join(a,'issuer.crt');write(caPath,issuerPair.cert);\n  const authConfig={'idp-issuer-url':issuer,'client-id':'fixture-client','client-secret':'fixture-oidc-secret','id-token':initial,'refresh-token':'fixture-refresh-initial','nni-trusted-endpoint-origins':[jwksUrl,tokenUrl],...(scoped?{'idp-certificate-authority':'issuer.crt'}:{'idp-certificate-authority-data':Buffer.from(issuerPair.cert).toString('base64')})};\n  function config(overrides={},userExtra={}){write(configPath,kube(cluster,{'auth-provider':{name:'oidc',config:{...authConfig,...overrides}},...userExtra}));return load({KUBECONFIG:configPath},home);}\n  const c=config();const original=fs.readFileSync(configPath);const settings={gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)};\n  binding=createBinding(c,settings);assert.equal(identity.length,0);assert.equal(events.length,0);\n  let enter,release;const entered=new Promise(r=>{enter=r;}),released=new Promise(r=>{release=r;});barrier={enter,release:released};\n  const cancel=new AbortController(),firstBudget=new HttpOperationBudget(10000,undefined,cancel.signal),secondBudget=new HttpOperationBudget(10000);\n  try{\n   const first=c.credentialProvider.read(firstBudget,gate);void first.catch(()=>undefined);await entered;\n   const second=c.credentialProvider.read(secondBudget,gate);cancel.abort();await assert.rejects(first,e=>e?.name==='HttpBudgetError');release();\n   assert(await second===initial,'single-flight token differs');assert.deepEqual(identity,['discovery','jwks']);assert(empty(gate));\n  }finally{release();firstBudget.close();secondBudget.close();}\n  const general=new GeneralK8sClient(binding.binding);general.setNamespace='fixture-ns';\n  const get=async()=>{assert.equal(await general.getStorageClass(),'fixture-class');assert(empty(gate));};\n  const reject=async(fn,status)=>{await assert.rejects(fn(),new RegExp('HTTP '+status));assert(empty(gate));};\n  push('GET',storage,200,1);await get();push('GET',storage,200,1);await get();assert.equal(identity.length,2);\n  push('GET',storage,401,1);push('GET',storage,200,2);await get();assert.equal(refreshes,1);\n  push('GET',storage,401,2);push('GET',storage,401,3);await reject(()=>general.getStorageClass(),401);assert.equal(refreshes,2);\n  push('GET',storage,401,3);push('GET',storage,200,4);await get();assert.equal(refreshes,3);\n  push('GET',storage,403,4);await reject(()=>general.getStorageClass(),403);\n  push('POST',post,401,4);await reject(()=>general.createConfigMap(manifest),401);\n  push('DELETE',del,401,4);await reject(()=>general.deleteDeployment('one'),401);\n  push('DELETE',del,200,4);assert.equal(await general.deleteDeployment('one'),true);\n  assert.equal(refreshes,3);assert(fs.readFileSync(configPath).equals(original),'kubeconfig modified');\n  binding.close();await assert.rejects(general.getStorageClass(),e=>e?.code==='closed');await waitFor(()=>peers.size===0);\n  assert(empty(gate));assert.equal(binding.snapshot().active,0);assert.equal(events.length,12);assert.equal(connects,proxied?12:0);assert.equal(opens,closes);assert.equal(owners.length,12);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));assert(scoped?warnings>0:warnings===0);\n  const identityExpected=['discovery','jwks',...Array.from({length:3},()=>['discovery','token','jwks']).flat()];assert.deepEqual(identity,identityExpected);\n  wire.push({route,events,identity:[...identity],refreshes,connects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:binding.snapshot(),warnings,waiterCancellation:true,configUnchanged:true});\n  if(route==='direct'){\n   const cases=[['wrong-issuer',{},1],['forbidden-endpoint',{},1],['redirect',{},1],['duplicate-key',{},2],['bad-signature',{'id-token':jwt(issuer,1,{signKey:1})},2],['wrong-audience',{'id-token':jwt(issuer,1,{claims:{aud:'other'}})},2],['untrusted-issuer',{'idp-certificate-authority-data':Buffer.from(pair.cert).toString('base64')},0]];\n   for(const [label,overrides,count] of cases){\n    mode=label;refreshes=0;const start=identity.length,api=events.length;const testConfig=config(overrides);const b=new HttpOperationBudget(10000);\n    try{await assert.rejects(testConfig.credentialProvider.read(b,gate),invalid);}finally{b.close();}\n    await waitFor(()=>peers.size===0);assert.equal(identity.length-start,count);assert.equal(events.length,api);assert(empty(gate));faults.push({label,identity:identity.slice(start),api:0,peers:0,gate:gate.snapshot()});\n   }\n   for(const [label,overrides,extra] of [['ambiguous-token',{}, {token:'fixture-other'}],['missing-id-token',{'id-token':undefined},{}],['untrusted-plain-origin',{'nni-trusted-endpoint-origins':['http://127.0.0.1:1']},{}]]){\n    assert.throws(()=>config(overrides,extra),invalid);results.push(label);\n   }\n   mode='normal';refreshes=0;const start=identity.length;const expired=config({'id-token':jwt(issuer,1,{claims:{exp:Math.floor(Date.now()/1000)-1}})});const b=new HttpOperationBudget(10000);\n   try{assert(await expired.credentialProvider.read(b,gate)===issued.get(2),'expired credential did not refresh');}finally{b.close();}\n   await waitFor(()=>peers.size===0);assert.equal(refreshes,1);assert(empty(gate));faults.push({label:'expired-bootstrap',identity:identity.slice(start),api:0,peers:0,gate:gate.snapshot()});\n   for(const label of ['public-client','wrong-subject']){\n    mode=label;refreshes=0;const offset=identity.length,api=events.length;\n    const testConfig=config({'id-token':jwt(issuer,1,{claims:{exp:Math.floor(Date.now()/1000)-1}}),...(label==='public-client'?{'client-secret':undefined}:{})});const budget=new HttpOperationBudget(10000);\n    try{if(label==='public-client'){assert(await testConfig.credentialProvider.read(budget,gate)===issued.get(2));}else{await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);}}finally{budget.close();}\n    await waitFor(()=>peers.size===0);assert.equal(refreshes,1);assert.equal(events.length,api);assert(empty(gate));faults.push({label,identity:identity.slice(offset),api:0,peers:0,gate:gate.snapshot()});\n   }\n  }\n }finally{binding?.close();for(const peer of peers)peer.destroy();await Promise.all(servers.map(s=>new Promise(resolve=>s.close(()=>resolve()))));}\n}\ntry{const target=cert('target'),proxy=cert('proxy'),issuer=cert('issuer');for(const route of routes)await routeProof(route,target,proxy,issuer);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',local:results,wire,faults},null,2));}\nfinally{fs.rmSync(tmp,{recursive:true,force:true});}\n"
(run/'oidc-integrated-probe.mjs').write_text(oidc_integrated_probe)
accepted_provider_report=load(safe(basic_exec_r2_root,'provider-observations.json'))
need(accepted_provider_report==json.loads(safe(basic_exec_r2_root,'provider-tests.stdout').read_bytes()),'accepted R2 provider observation differs')
need(basic_exec_r2_entries['provider-probe.mjs']==digest(run/'provider-probe.mjs'),'accepted R2 provider probe differs')
need(qualify_provider(accepted_provider_report)==load(safe(basic_exec_r2_root,'provider-summary.json')),'accepted R2 provider qualification differs')
write('accepted-basic-exec-r2-provider-replay.json',qualify_provider(accepted_provider_report))
def qualify_oidc_integrated(report):
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['local']==['ambiguous-token','missing-id-token','untrusted-plain-origin'],'OIDC local controls differ')
    need([r['route'] for r in report['wire']]==list(route_names),'OIDC route coverage differs')
    storage='/apis/storage.k8s.io/v1/storageclasses';post='/api/v1/namespaces/fixture-ns/configmaps';delete='/apis/apps/v1/namespaces/fixture-ns/deployments/one'
    expected=[('GET',storage,200,1),('GET',storage,200,1),('GET',storage,401,1),('GET',storage,200,2),('GET',storage,401,2),('GET',storage,401,3),('GET',storage,401,3),('GET',storage,200,4),('GET',storage,403,4),('POST',post,401,4),('DELETE',delete,401,4),('DELETE',delete,200,4)]
    issuer_expected=['discovery','jwks']+['discovery','token','jwks']*3
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=issuer_requests=0
    for row in report['wire']:
        route=row['route'];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        need([(e['method'],e['url'],e['status'],e['generation']) for e in row['events']]==expected,'OIDC API sequence differs '+route)
        need(all((e['bytes']>0 if e['method']=='POST' else e['bytes']==0) for e in row['events']),'OIDC API body ownership differs')
        need(row['identity']==issuer_expected and row['refreshes']==3 and row['owners']==12,'OIDC identity sequence differs '+route)
        need(row['connects']==(12 if proxied else 0) and row['opens']==row['closes'] and row['opens']>0 and row['peers']==0,'OIDC socket ownership differs '+route)
        need(row['gate']==empty and row['binding']=={'closed':True,'active':0} and (row['warnings']>0 if scoped else row['warnings']==0) and row['waiterCancellation'] is True and row['configUnchanged'] is True,'OIDC resource/config ownership differs '+route)
        origins+=len(row['events']);connects+=row['connects'];peers+=row['opens'];issuer_requests+=len(row['identity'])
    faults=[('wrong-issuer',['discovery']),('forbidden-endpoint',['discovery']),('redirect',['discovery']),('duplicate-key',['discovery','jwks']),('bad-signature',['discovery','jwks']),('wrong-audience',['discovery','jwks']),('untrusted-issuer',[]),('expired-bootstrap',['discovery','jwks','token','jwks']),('public-client',['discovery','jwks','token','jwks']),('wrong-subject',['discovery','jwks','token','jwks'])]
    need([(r['label'],r['identity']) for r in report['faults']]==faults and all(r['api']==0 and r['peers']==0 and r['gate']==empty for r in report['faults']),'OIDC fault coverage differs')
    need(origins==72 and connects==48 and issuer_requests==66,'OIDC wire totals differ')
    return {'local':len(report['local']),'wire_routes':len(report['wire']),'fault_and_bootstrap_controls':len(faults),'origins':origins,'connects':connects,'issuer_requests':issuer_requests+sum(len(e) for _,e in faults),'wire_peer_pairs':peers,'probe_sha256':digest(run/'oidc-integrated-probe.mjs')}
# Requalify exact R1 evidence with only the list/tuple comparison correction.
archived_oidc_report=load(safe(oidc_integrated_root,'oidc-integrated-observations.json'))
need(archived_oidc_report==load(safe(oidc_integrated_root,'oidc-integrated-tests.stdout')) and not safe(oidc_integrated_root,'oidc-integrated-tests.stderr').read_bytes(),'OIDC archived stdout differs')
need(oidc_integrated_entries['oidc-integrated-probe.mjs']==digest(run/'oidc-integrated-probe.mjs'),'OIDC archived probe differs')
archived_oidc_result=qualify_oidc_integrated(archived_oidc_report)
need(archived_oidc_result=={'local':3,'wire_routes':6,'fault_and_bootstrap_controls':10,'origins':72,'connects':48,'issuer_requests':87,'wire_peer_pairs':258,'probe_sha256':'1a5d1e09ec4a10d0521b1ab56ed3309e06389ec743920d34da33f64a3ed54c6e'},'OIDC archived qualification differs')
write('accepted-oidc-corrected-replay.json',archived_oidc_result)

def current_oidc_integrated():
    command('oidc-integrated-syntax',[node,'--check',run/'oidc-integrated-probe.mjs'],30)
    raw=command('oidc-integrated-tests',[node,run/'oidc-integrated-probe.mjs'],300,True)
    need(not any(x in raw for x in (b'fixture-refresh-',b'fixture-oidc-secret',b'synthetic-secret',b'fixture-access')) and not (run/'oidc-integrated-tests.stderr').read_bytes(),'OIDC credentials leaked or stderr nonempty')
    report=json.loads(raw);write('oidc-integrated-observations.json',report);result=qualify_oidc_integrated(report);write('oidc-integrated-summary.json',result);return result
if transport_ok:
    if not compat_reuse('oidc-provider-integration','oidc-integrated-probe.mjs',safe(run,'oidc-integrated-probe.mjs').read_bytes(),lambda:compat_report('oidc-integrated',qualify_oidc_integrated)):
        group('oidc-provider-integration',current_oidc_integrated)
else:
    groups['oidc-provider-integration']={'status':'NOT_EXECUTED','reason':'focused compile failed'};write('integration-group-oidc-provider-integration.json',groups['oidc-provider-integration'])


oidc_compat_probe=oidc_integrated_probe
for a,b,replacement in reversed([(3611, 3735, " const claims={iss:issuer,sub:'fixture-subject',aud:'fixture-client +:',iat:now-120,exp:now+600,generation,...options.claims};\n"), (4418, 4577, " let server,proxy,discovery,jwks,tokenServer,binding,connects=0,issuerConnects=0,warnings=0,opens=0,closes=0,issuer,jwksUrl,tokenUrl,refreshes=0,mode='normal',initial,barrier,idpProxyUrl;\n"), (5452, 5816, "   const send=()=>{if(mode==='redirect'){res.setHeader('Location',tokenUrl+'/token');reply(res,302,{});return;}reply(res,200,{issuer:mode==='wrong-issuer'?issuer+'/wrong':issuer,jwks_uri:mode==='forbidden-endpoint'?'https://127.0.0.1:1/jwks':jwksUrl+'/jwks',token_endpoint:tokenUrl+'/token',...(route==='scoped-direct'?{}:{token_endpoint_auth_methods_supported:['client_secret_basic','none']})});};\n"), (6215, 6372, "   assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);\n   const encode=x=>new URLSearchParams({v:x}).toString().slice(2);\n   assert.equal(req.headers.authorization,mode==='public-client'?undefined:'Basic '+Buffer.from(encode('fixture-client +:')+':'+encode('fixture-oidc-secret +:%')).toString('base64'));\n   assert.equal(req.method,'POST');assert.equal(req.url,'/token');assert.equal(req.headers['content-type'],'application/x-www-form-urlencoded');\n"), (6513, 6736, "    assert.equal(form.get('grant_type'),'refresh_token');assert.equal(form.get('client_id'),mode==='public-client'?'fixture-client +:':null);assert.equal(form.get('client_secret'),null);assert.equal([...form.keys()].length,mode==='public-client'?3:2);\n"), (9078, 9078, "  if(proxied){\n   const idpProxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();servers.push(idpProxy);idpProxy.on('connection',track);\n   const targets=new Set([issuer,jwksUrl,tokenUrl].map(x=>new URL(x).host));\n   idpProxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected issuer proxy HTTP');});\n   idpProxy.on('connect',(req,down,head)=>{\n    issuerConnects++;track(down);assert(targets.has(req.url),'unexpected issuer CONNECT target');assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);\n    assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('issuer-proxy:fixture-proxy-secret').toString('base64'));\n    if(mode==='proxy-denied'){down.end('HTTP/1.1 407 Proxy Authentication Required\\r\\nContent-Length: 0\\r\\nConnection: close\\r\\n\\r\\n');return;}\n    const up=net.connect(Number(req.url.split(':').at(-1)),'127.0.0.1');track(up);\n    up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());\n   });idpProxyUrl=(transport==='https-connect'?'https':'http')+'://issuer-proxy:fixture-proxy-secret@127.0.0.1:'+await listen(idpProxy);\n  }\n"), (9406, 9970, "  const authConfig={'idp-issuer-url':issuer,'client-id':'fixture-client +:','client-secret':'fixture-oidc-secret +:%','id-token':initial,'refresh-token':'fixture-refresh-initial','nni-trusted-endpoint-origins':[jwksUrl,tokenUrl],...(scoped?{'idp-certificate-authority':'issuer.crt'}:{'idp-certificate-authority-data':Buffer.from(issuerPair.cert).toString('base64')})};\n  if(!scoped){authConfig['nni-token-endpoint-auth-method']='client_secret_basic';if(idpProxyUrl)authConfig['nni-idp-proxy-url']=idpProxyUrl;}\n  if(route==='scoped-direct')authConfig['nni-idp-proxy-url']=null;\n  if(transport==='https-connect'){\n   if(scoped){write(path.join(a,'issuer-proxy.crt'),proxyPair.cert);authConfig['nni-idp-proxy-ca']='issuer-proxy.crt';}\n   else authConfig['nni-idp-proxy-ca-data']=Buffer.from(proxyPair.cert).toString('base64');\n  }\n  const env={KUBECONFIG:configPath,...(scoped&&idpProxyUrl?{HTTPS_PROXY:idpProxyUrl}:route==='scoped-direct'?{HTTPS_PROXY:'http://127.0.0.1:1'}:{})};\n  function config(overrides={},userExtra={}){write(configPath,kube(cluster,{'auth-provider':{name:'oidc',config:{...authConfig,...overrides}},...userExtra}));return load(env,home);}\n"), (13019, 13243, "  assert.equal(issuerConnects,proxied?11:0);\n  wire.push({route,events,identity:[...identity],refreshes,connects,issuerConnects,opens,closes,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:binding.snapshot(),warnings,waiterCancellation:true,configUnchanged:true});\n  if(route==='http-connect'||route==='https-connect'){\n   mode=route==='http-connect'?'proxy-denied':'untrusted-proxy';const start=identity.length,api=events.length,connectStart=issuerConnects;\n   const testConfig=config(route==='https-connect'?{'nni-idp-proxy-ca-data':Buffer.from(pair.cert).toString('base64')}:{}),budget=new HttpOperationBudget(10000);\n   try{await assert.rejects(testConfig.credentialProvider.read(budget,gate),invalid);}finally{budget.close();}\n   await waitFor(()=>peers.size===0);assert.equal(identity.length,start);assert.equal(events.length,api);assert.equal(issuerConnects-connectStart,route==='http-connect'?1:0);assert(empty(gate));\n   faults.push({label:mode,identity:[],api:0,peers:0,gate:gate.snapshot(),issuerConnects:issuerConnects-connectStart});\n  }\n"), (13267, 13606, "   const cases=[['wrong-issuer',{},1],['forbidden-endpoint',{},1],['redirect',{},1],['duplicate-key',{},2],['bad-signature',{'id-token':jwt(issuer,1,{signKey:1})},2],['wrong-audience',{'id-token':jwt(issuer,1,{claims:{aud:'other'}})},2],['untrusted-issuer',{'idp-certificate-authority-data':Buffer.from(pair.cert).toString('base64')},0],['unsupported-method',{'nni-token-endpoint-auth-method':'client_secret_post'},1]];\n"), (14129, 14354, "   for(const [label,overrides,extra] of [['ambiguous-token',{}, {token:'fixture-other'}],['missing-id-token',{'id-token':undefined},{}],['untrusted-plain-origin',{'nni-trusted-endpoint-origins':['http://127.0.0.1:1']},{}],['invalid-auth-method',{'nni-token-endpoint-auth-method':'unsupported'},{}],['invalid-issuer-proxy',{'nni-idp-proxy-url':'socks5://127.0.0.1:1'},{}]]){\n"), (15085, 15291, "    const testConfig=config({'id-token':jwt(issuer,1,{claims:{exp:Math.floor(Date.now()/1000)-1}}),...(label==='public-client'?{'client-secret':undefined,'nni-token-endpoint-auth-method':'none'}:{})});const budget=new HttpOperationBudget(10000);\n")]):oidc_compat_probe=oidc_compat_probe[:a]+replacement+oidc_compat_probe[b:]
need(sha(oidc_compat_probe.encode())=='8073e79435c9318078e17812fffd447103b0677dc24abd48d219a5c6a6b1e108','OIDC compatibility probe identity differs')
(run/'oidc-compat-probe.mjs').write_text(oidc_compat_probe)
def qualify_oidc_compat(report):
    need(report['local']==['ambiguous-token','missing-id-token','untrusted-plain-origin','invalid-auth-method','invalid-issuer-proxy'],'OIDC compatibility local coverage differs')
    need([r['label'] for r in report['faults']]==['wrong-issuer','forbidden-endpoint','redirect','duplicate-key','bad-signature','wrong-audience','untrusted-issuer','unsupported-method','expired-bootstrap','public-client','wrong-subject','proxy-denied','untrusted-proxy'],'OIDC compatibility faults differ')
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    extra={'unsupported-method':['discovery'],'proxy-denied':[],'untrusted-proxy':[]}
    for r in report['faults']:
        if r['label'] in extra:
            need(r['identity']==extra[r['label']] and r['api']==0 and r['peers']==0 and r['gate']==empty and r.get('issuerConnects',0)==int(r['label']=='proxy-denied'),'OIDC compatibility fault differs '+r['label'])
    for row in report['wire']:
        need(row['issuerConnects']==(0 if row['route'].endswith('direct') else 11),'OIDC issuer CONNECT coverage differs '+row['route'])
    base={**report,'local':report['local'][:3],'faults':[r for r in report['faults'] if r['label'] not in extra]}
    result=qualify_oidc_integrated(base)
    need(sum(r['issuerConnects'] for r in report['wire'])==44,'OIDC compatibility issuer CONNECT total differs')
    return {**result,'local':5,'fault_and_bootstrap_controls':13,'issuer_requests':88,'issuer_connects':45,'probe_sha256':digest(run/'oidc-compat-probe.mjs')}
need(compat_report('oidc-compat',qualify_oidc_compat)==oidc_compat_summary['groups']['oidc-provider-compatibility']['result'],'accepted compatibility qualification differs');write('accepted-oidc-compat-replay.json',compat_report('oidc-compat',qualify_oidc_compat))
def current_oidc_compat():
    command('oidc-compat-syntax',[node,'--check',run/'oidc-compat-probe.mjs'],30)
    raw=command('oidc-compat-tests',[node,run/'oidc-compat-probe.mjs'],420,True)
    need(not any(x in raw for x in (b'fixture-refresh-',b'fixture-oidc-secret',b'synthetic-secret',b'fixture-access',b'fixture-proxy-secret')) and not (run/'oidc-compat-tests.stderr').read_bytes(),'OIDC compatibility credential leak or stderr')
    report=json.loads(raw);write('oidc-compat-observations.json',report);result=qualify_oidc_compat(report);write('oidc-compat-summary.json',result);return result
if transport_ok:
    if not compat_reuse('oidc-provider-compatibility','oidc-compat-probe.mjs',safe(run,'oidc-compat-probe.mjs').read_bytes(),lambda:compat_report('oidc-compat',qualify_oidc_compat)):
        group('oidc-provider-compatibility',current_oidc_compat)
else:
    groups['oidc-provider-compatibility']={'status':'NOT_EXECUTED','reason':'focused compile failed'};write('integration-group-oidc-provider-compatibility.json',groups['oidc-provider-compatibility'])

registry_probe="import assert from 'node:assert/strict';\nimport fs from 'node:fs';\nimport path from 'node:path';\nimport os from 'node:os';\nimport https from 'node:https';\nimport http from 'node:http';\nimport net from 'node:net';\nimport { execFileSync } from 'node:child_process';\nimport { createRequire } from 'node:module';\nimport { setTimeout as sleep } from 'node:timers/promises';\nconst require=createRequire(import.meta.url),cwd=process.cwd();\nconst common=n=>require(path.join(cwd,'emitted/common',n+'.js'));\nconst {loadOwnedKubernetesConfig:load}=common('httpKubernetesConfigCandidate');\nconst {readKubernetesEnvironmentStatus:readStatus}=common('httpKubernetesEnvironmentStatus');\nconst {createKubernetesReusableBinding:createBinding}=common('httpKubernetesReusableBindingCandidate');\nconst {TransportResourceGate}=common('httpResourceGate');\nconst {GeneralK8sClient,KubernetesCRDClient}=require(path.join(cwd,'emitted/common/httpKubernetesClientMigrationCandidate.js'));\nconst tmp=fs.mkdtempSync(path.join(os.tmpdir(),'integrated-kube-'));\nconst results=[],wire=[];\nconst checks=(label,fn)=>{fn();results.push(label);};\nconst token='fixture-raw-token';\nconst invalid=e=>e?.name==='HttpBudgetError'&&e?.code==='invalid';\nfunction cert(name){\n const key=path.join(tmp,name+'.key'),crt=path.join(tmp,name+'.crt');\n execFileSync('/usr/bin/openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=127.0.0.1','-addext','subjectAltName=IP:127.0.0.1','-keyout',key,'-out',crt],{stdio:'ignore'});\n return {key:fs.readFileSync(key),cert:fs.readFileSync(crt,'utf8')};\n}\nfunction write(file,value){fs.writeFileSync(file,typeof value==='string'?value:JSON.stringify(value),{mode:0o600});}\nconst home=path.join(tmp,'home'),a=path.join(tmp,'a'),b=path.join(tmp,'b');\nfor(const d of [home,path.join(home,'.kube'),a,b])fs.mkdirSync(d);\nconst kube=(cluster,user,namespace='fixture-ns')=>({apiVersion:'v1',kind:'Config','current-context':'selected',clusters:[{name:'cluster',cluster}],users:[{name:'user',user}],contexts:[{name:'selected',context:{cluster:'cluster',user:'user',namespace}}]});\nconst context=c=>c.getContexts()[0];\nconst endpoint='https://127.0.0.1:9443';\nconst defaultFile=path.join(home,'.kube','config'),fileA=path.join(a,'config'),fileB=path.join(b,'config');\nfunction testConfigs(pair){\n const ca=path.join(a,'ca.crt'),tokenPath=path.join(b,'token');\n write(ca,pair.cert);write(tokenPath,token+'\\r\\n');\n write(defaultFile,kube({server:endpoint,'certificate-authority-data':Buffer.from(pair.cert).toString('base64')},{token}));\n checks('default-config',()=>{const c=load({},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const first=kube({server:endpoint,'certificate-authority':'ca.crt'},{token:'unused'});first.users=[];\n write(fileA,first);\n write(fileB,{apiVersion:'v1',kind:'Config',users:[{name:'user',user:{tokenFile:'token'}},{name:'unused',user:{tokenFile:'missing'}}]});\n checks('merged-relative-token-ca',()=>{const c=load({KUBECONFIG:fileA+path.delimiter+fileB},home);assert.equal(c.getCurrentUser().token,token);assert.equal(Buffer.from(c.getCurrentCluster().caData,'base64').toString(),pair.cert);});\n const inCluster=path.join(tmp,'serviceaccount');fs.mkdirSync(inCluster);\n write(path.join(inCluster,'ca.crt'),pair.cert);write(path.join(inCluster,'token'),token+'\\n');write(path.join(inCluster,'namespace'),'fixture-ns\\n');\n checks('incluster-precedence',()=>{const c=load({KUBERNETES_SERVICE_HOST:'127.0.0.1',KUBERNETES_SERVICE_PORT:'9443',KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT:inCluster,KUBECONFIG:'/missing-fixture'},home);assert.equal(c.getCurrentUser().token,token);assert.equal(context(c).namespace,'fixture-ns');});\n const negatives=[\n  ['token-ambiguity',{token,tokenFile:'missing'}],\n  ['unsupported-exec',{exec:{command:'fixture-must-not-run'},tokenFile:'missing'}],\n  ['unsupported-oidc',{'auth-provider':{name:'oidc'},tokenFile:'missing'}],\n  ['unsupported-basic',{username:'fixture',password:'fixture',tokenFile:'missing'}],\n  ['missing-token-file',{tokenFile:'missing'}],\n  ['invalid-inline-token',{token:token+'\\n'}]\n ];\n for(const [label,user] of negatives){write(fileA,kube({server:endpoint},user));checks(label,()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));}\n write(fileA,kube({server:'http://127.0.0.1:9443'},{token}));\n checks('plaintext-rejected',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n const duplicate=kube({server:endpoint},{token});duplicate.users.push(duplicate.users[0]);write(fileA,duplicate);\n checks('duplicate-selected-name',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n write(fileA,'a: 1\\na: 2\\n');\n checks('duplicate-yaml-key',()=>assert.throws(()=>load({KUBECONFIG:fileA},home),invalid));\n checks('kubeflow-empty-condition',()=>assert.equal(readStatus({status:{conditions:[]}},false),undefined));\n checks('kubeflow-running',()=>assert.equal(readStatus({status:{conditions:[{type:'Created'},{type:'Running'}]}},false),'RUNNING'));\n checks('framework-complete',()=>assert.equal(readStatus({status:{state:'Completed',attemptStatus:{completionStatus:{type:{name:'Succeeded'}}}}},true),'SUCCEEDED'));\n checks('framework-malformed',()=>assert.throws(()=>readStatus({status:{state:'Completed'}},true)));\n}\nconst routes=['direct','http-connect','https-connect','scoped-direct','scoped-http-connect','scoped-https-connect'];\nconst crds=[];\nfor(const plural of ['tfjobs','pytorchjobs'])for(const version of ['v1alpha2','v1beta1','v1beta2','v1'])crds.push(['kubeflow.org',version,plural,plural==='tfjobs'?'TFJob':'PyTorchJob']);\ncrds.push(['frameworkcontroller.microsoft.com','v1','frameworks','Framework']);\nconst listen=server=>new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve(server.address().port));});\nasync function waitFor(fn){const end=performance.now()+8000;while(!fn()){assert(performance.now()<end,'socket reconciliation deadline');await sleep(10);}}\n// Uses exact candidate sources via local transpile; no host command is executed.\nconst Module=require('node:module'), ts=require(path.join(cwd,'node_modules/typescript'));\nconst envBase='training_service/reusable/';\nconst envFiles=[envBase+'environment.ts',...['kubernetes','kubeflow','frameworkcontroller'].map(n=>envBase+'environments/kubernetes/'+n+'EnvironmentService.ts')];\nlet hostCommands=[];\nconst logger={info:()=>undefined,debug:()=>undefined,error:()=>undefined,warning:()=>undefined,trace:()=>undefined};\nconst modules=new Map(),origLoad=Module._load;\nconst fakeAzure=new Proxy({}, {get(){throw Error('Azure fixture access forbidden');}});\nconst sdkModule=rel=>require(path.join(cwd,'emitted',rel+'.js'));\nfunction compileEnvironments(){\n const stub={\n  'common/log':{getLogger:()=>logger},\n  'common/exec_command':{execCommand:async command=>{hostCommands.push(command);assert(/^(mkdir -p |sudo mount |cp -r )/.test(command));return {stdout:'',stderr:''};}},\n  'common/experimentConfig':{toMegaBytes:value=>{assert.equal(value,'1024mb');return 1024;}},\n  'common/utils':{uniqueString:()=> (++allocated).toString(16).padStart(8,'0'),delay:()=>{throw Error('Unexpected delay');}},\n  'azure-storage':{__esModule:true,default:fakeAzure},\n  'training_service/kubernetes/azureStorageClientUtils':{AzureStorageClientUtility:fakeAzure},\n  'training_service/kubernetes/kubernetesApiClient':sdkModule('training_service/kubernetes/kubernetesApiClient'),\n  'training_service/kubernetes/kubeflow/kubeflowApiClient':sdkModule('training_service/kubernetes/kubeflow/kubeflowApiClient'),\n  '../../../kubernetes/frameworkcontroller/frameworkcontrollerApiClient':sdkModule('training_service/kubernetes/frameworkcontroller/frameworkcontrollerApiClient'),\n  'training_service/kubernetes/kubeflow/kubeflowConfig':{},\n  'training_service/kubernetes/kubernetesConfig':{},\n  'common/httpKubernetesEnvironmentStatus':common('httpKubernetesEnvironmentStatus'),\n  'common/httpKubernetesRegistryCredential':common('httpKubernetesRegistryCredential'),\n  './channels/webCommandChannel':{WebCommandChannel:{getInstance:()=>{throw Error('No command channel in fixture');}}},\n  './commandChannel':{},\n  'js-base64':{Base64:{encode:()=>{throw Error('Unexpected Azure secret');}}},\n  'typescript-string-operations':{String:{Format:(s,x)=>{assert.equal(s,'nni-secret-{0}');return 'nni-secret-'+x;}}}\n };\n const parents=new Set(envFiles.map(f=>path.join(cwd,f)));\n Module._load=function(spec,parent,isMain){\n  if(parents.has(parent?.filename)){\n   if(spec==='training_service/reusable/environment'||spec==='../../environment')return modules.get(envFiles[0]);\n   if(spec==='./kubernetesEnvironmentService')return modules.get(envFiles[1]);\n   if(spec==='../../../../common/experimentConfig' && parent.filename===path.join(cwd,envFiles[3]))return stub['common/experimentConfig'];\n   if(Object.hasOwn(stub,spec))return stub[spec];\n   assert(['path','fs','events'].includes(spec),'unexpected environment dependency '+spec);\n  }\n  return origLoad.call(this,spec,parent,isMain);\n };\n try {\n  for(const rel of envFiles){\n   const file=path.join(cwd,rel),raw=fs.readFileSync(file,'utf8');\n   const c=ts.transpileModule(raw,{fileName:file,compilerOptions:{target:ts.ScriptTarget.ESNext,module:ts.ModuleKind.CommonJS,esModuleInterop:true,strict:true},reportDiagnostics:true});\n   assert(!c.diagnostics.some(x=>x.category===ts.DiagnosticCategory.Error));\n   const m=new Module(file);m.filename=file;m.paths=Module._nodeModulePaths(path.dirname(file));m._compile(c.outputText,file);modules.set(rel,m.exports);\n  }\n } finally {Module._load=origLoad;}\n}\n// Real generated SDK projection and owned wire; only unrelated host modules are stubbed.\nconst runRoot=path.dirname(new URL(import.meta.url).pathname),callerRoot=path.join(runRoot,'scratch','nni-caller-fixture');\nfunction loadTraditional(){\n const stub={\n  'common/exec_command':{execCommand:async()=>{throw Error('Host execution forbidden');}},\n  'common/experimentStartupInfo':{getExperimentId:()=> 'fixture-exp'},\n  'common/log':{getLogger:()=>logger},'common/errors':{MethodNotImplementedError:Error,NNIError:Error,NNIErrorNames:{NOT_FOUND:'NOT_FOUND'}},\n  'common/utils':{getExperimentRootDir:()=>tmp,uniqueString:()=> (++allocated).toString(16).padStart(8,'0'),getJobCancelStatus:()=> 'USER_CANCELED'},\n  'common/httpKubernetesRegistryCredential':common('httpKubernetesRegistryCredential'),\n  'training_service/common/containerJobData':{},'training_service/common/util':{},'./azureStorageClientUtils':{},'./kubernetesJobRestServer':{},'../kubernetesJobRestServer':{},\n  'azure-storage':{},'js-base64':{},'typescript-string-operations':{String:{Format:(s,x)=>{assert.equal(s,'nni-secret-{0}');return 'nni-secret-'+x;}}},'js-yaml':{}\n };\n Module._load=function(spec,parent,isMain){\n  if(!parent?.filename?.startsWith(callerRoot+path.sep))return origLoad.call(this,spec,parent,isMain);\n  if(Object.hasOwn(stub,spec))return stub[spec];\n  if(['assert','path','fs','events'].includes(spec))return origLoad.call(this,spec,parent,isMain);\n  if(spec==='training_service/common/trialConfigMetadataKey')return origLoad.call(this,path.join(callerRoot,spec+'.js'),parent,isMain);\n  if(spec.startsWith('.')){\n   const rel=path.relative(callerRoot,path.resolve(path.dirname(parent.filename),spec+'.js')),absolute=path.join(callerRoot,rel);\n   assert(!rel.startsWith('..'));\n   if(fs.existsSync(absolute))return origLoad.call(this,absolute,parent,isMain);\n   if(['training_service/kubernetes/kubernetesApiClient.js','training_service/kubernetes/kubeflow/kubeflowApiClient.js','training_service/kubernetes/frameworkcontroller/frameworkcontrollerApiClient.js'].includes(rel))return origLoad.call(this,path.join(cwd,'emitted',rel),parent,isMain);\n  }\n  throw Error('Unexpected registry traditional dependency '+spec);\n };\n try{return [require(path.join(callerRoot,'training_service/kubernetes/kubeflow/kubeflowTrainingService.js')).KubeflowTrainingService,require(path.join(callerRoot,'training_service/kubernetes/frameworkcontroller/frameworkcontrollerTrainingService.js')).FrameworkControllerTrainingService];}\n finally{Module._load=origLoad;}\n}\nlet allocated=0;\nconst nextName=()=> 'nni-secret-'+(allocated+1).toString(16).padStart(8,'0');\nconst rows=[],secretRaw=JSON.stringify({auths:{'fixture.invalid':{auth:Buffer.from('fixture:registry-synthetic-credential').toString('base64')}}})+'\\n';\nconst secret64=Buffer.from(secretRaw).toString('base64'),roleName='worker';\nconst emptyGate={waiting:0,reserved:{exchanges:0,azureBytes:0,kubeRequestBytes:0,kubeResponseBytes:0}};\nfunction makeGenerator(kind,service,namespace,g,v,p,file){\n const framework=p==='frameworks',traditional=kind==='traditional';\n const role={memorySize:'1024mb',cpuNumber:1,gpuNumber:0,dockerImage:'fixture.invalid/runner:1',image:'fixture.invalid/runner:1',replicas:1,name:roleName,taskNumber:1,taskNum:1,privateRegistryAuthPath:file,frameworkAttemptCompletionPolicy:{minFailedTaskCount:1,minSucceedTaskCount:1}};\n const resources={requests:{memory:'1024Mi',cpu:'1'},limits:{memory:'1024Mi',cpu:'1'}};\n if(traditional){\n  if(framework){service.fcClusterConfig={namespace,serviceAccountName:'fixture-service',storage:'nfs',nfs:{server:'fixture-nfs',path:'/fixture'}};service.fcTrialConfig={taskRoles:[role],nfs:{server:'fixture-nfs',path:'/fixture'}};service.fcContainerPortMap.set(roleName,4000);return ()=>service.generateFrameworkControllerJobConfig('one','/tmp/mount/nni/fixture-exp/one','fixture-job',[resources]);}\n  service.kubeflowClusterConfig={namespace,storage:'nfs',nfs:{server:'fixture-nfs',path:'/fixture'}};\n  service.kubeflowTrialConfig={operatorType:p==='tfjobs'?'tf-operator':'pytorch-operator',...(p==='tfjobs'?{worker:role}:{master:role}),nfs:{server:'fixture-nfs',path:'/fixture'}};\n  return ()=>service.generateKubeflowJobConfig('one','/tmp/mount/nni/fixture-exp/one','fixture-job',resources,resources);\n }\n service.config.worker=role;service.config.taskRoles=[role];\n if(framework){service.fcContainerPortMap.set(roleName,4000);return ()=>service.generateFrameworkControllerJobConfig('one','/tmp/mount/nni/fixture-exp','fixture-job',[resources]);}\n return ()=>service.generateKubeflowJobConfig('one','fixture-job',resources,resources);\n}\nfunction podOf(manifest,p,kind){\n if(p==='frameworks')return manifest.spec.taskRoles[0].task.pod.spec;\n return (p==='tfjobs'?manifest.spec.tfReplicaSpecs.Worker:manifest.spec.pytorchReplicaSpecs[kind==='traditional'?'Master':'Worker']).template.spec;\n}\nasync function registryRoute(route,pair,proxyPair,traditionalClasses){\n const scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),proxied=transport!=='direct';\n const peers=new Set();let server,proxy,active,connects=0,opens=0,closes=0;\n const track=s=>{if(peers.has(s))return;peers.add(s);opens++;s.on('error',()=>undefined);s.once('close',()=>{peers.delete(s);closes++;});};\n try{\n  server=https.createServer(pair,(req,res)=>{\n   const e=active.expected[active.events.length];assert(e,'unexpected origin request');assert.equal(req.method,'POST');assert.equal(req.url,e.path);assert.equal(req.headers.authorization,'Bearer '+token);assert.equal(req.headers['proxy-authorization'],undefined);assert.equal(req.headers.cookie,undefined);assert.equal(req.headers['content-type'],'application/json');\n   const chunks=[];let size=0;req.on('data',c=>{size+=c.length;assert(size<2*1024*1024);chunks.push(c);});\n   req.on('end',()=>{const body=JSON.parse(Buffer.concat(chunks).toString());assert.equal(Number(req.headers['content-length']),size);\n    if(e.kind==='Secret'){assert.deepEqual(body,{apiVersion:'v1',kind:'Secret',metadata:{name:e.name,namespace:active.namespace,labels:{app:'nni-kubernetes-trial',expId:'fixture-exp'}},type:'kubernetes.io/dockerconfigjson',data:{'.dockerconfigjson':secret64}});}\n    else{assert.equal(body.kind,active.k);assert.equal(body.apiVersion,active.g+'/'+active.v);assert.deepEqual(body.metadata,{name:'fixture-job',namespace:active.namespace,labels:{app:'nni-kubernetes-trial',expId:'fixture-exp',[active.caller==='traditional'?'trialId':'envId']:'one'}});const pod=podOf(body,active.p,active.caller);assert.deepEqual(pod.imagePullSecrets,e.withSecret?[{name:e.name}]:undefined);assert.equal(pod.containers[0].image,'fixture.invalid/runner:1');assert(!JSON.stringify(body).includes(secret64));}\n    active.events.push({kind:e.kind,path:req.url,status:e.status,bytes:size,withSecret:e.withSecret??null,name:e.name??null});res.writeHead(e.status,{'Content-Type':'application/json','Retry-After':'0'});res.end(JSON.stringify({kind:'Status'}));});\n  });server.on('connection',track);const port=await listen(server),origin='https://127.0.0.1:'+port;let proxyUrl;\n  if(proxied){proxy=transport==='https-connect'?https.createServer(proxyPair):http.createServer();proxy.on('connection',track);proxy.on('request',(_req,res)=>{res.writeHead(400);res.end();throw Error('unexpected proxy HTTP');});\n   proxy.on('connect',(req,down,head)=>{connects++;track(down);assert.equal(req.url,'127.0.0.1:'+port);assert.equal(req.headers.authorization,undefined);assert.equal(req.headers.cookie,undefined);assert.equal(req.headers['proxy-authorization'],'Basic '+Buffer.from('fixture:synthetic-secret').toString('base64'));const up=net.connect(port,'127.0.0.1');track(up);up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());});proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);}\n  for(const [g,v,p,k] of crds)for(const caller of ['traditional','reusable']){\n   const dir=fs.mkdtempSync(path.join(tmp,'registry-')),namespace=caller==='traditional'?'nni-test':'fixture-ns',file=path.join(dir,'docker.json'),missing=path.join(dir,'missing'),bad=path.join(dir,'malformed'),large=path.join(dir,'large'),zero=path.join(dir,'empty'),array=path.join(dir,'array'),nonUtf8=path.join(dir,'invalid-utf8');\n   write(file,secretRaw);write(bad,'{');write(large,'x'.repeat(1024*1024+1));write(zero,'');write(array,'[]');fs.writeFileSync(nonUtf8,Buffer.from([0xff]));\n   const configFile=path.join(dir,'config');write(configFile,kube({server:origin,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(pair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})},{token},namespace));\n   const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2048}),owners=[];let warnings=0;\n   const binding=createBinding(load({KUBECONFIG:configFile},home),{gate,app:'nni-kubernetes-trial',experiment:'fixture-exp',environment:{},allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:2048,teardownMs:1500,operationTimeoutMs:20000,additionalDispatches:2,retry:{statuses:[408,429,500,502,503,504],baseMs:1,capMs:1},warn:()=>{warnings++;},observeOwner:f=>owners.push(f)});\n   const owned=Object.freeze({...binding,binding:Object.freeze({...binding.binding,selectorKind:caller==='traditional'?'trialId':'envId'})});\n   const framework=k==='Framework',Ctor=caller==='traditional'?traditionalClasses[framework?1:0]:framework?modules.get(envFiles[3]).FrameworkControllerEnvironmentService:modules.get(envFiles[2]).KubeflowEnvironmentService;\n   const cfg={operator:p==='tfjobs'?'tf-operator':'pytorch-operator',apiVersion:v,worker:{},taskRoles:[],namespace,serviceAccountName:'fixture-service',maxTrialNumberPerGpu:1,storage:{storageType:'nfs',server:'fixture-nfs',path:'/fixture'}};\n   const startConnects=connects,startOpens=opens,startCloses=closes;\n   const secretPath='/api/v1/namespaces/'+namespace+'/secrets',jobPath='/apis/'+g+'/'+v+'/namespaces/'+namespace+'/'+p;\n   active={g,v,p,k,caller,namespace,events:[],expected:[]};let service;\n   const empty=()=>assert.deepEqual(gate.snapshot(),emptyGate);\n   try{\n    // Construct with controlled role config; actual manifest builders and Secret methods remain unmodified except bounded reader.\n    if(caller==='traditional')service=new Ctor(owned);else {const role={memorySize:'1024mb',cpuNumber:1,gpuNumber:0,dockerImage:'fixture.invalid/runner:1',replicas:1,name:roleName,taskNumber:1,frameworkAttemptCompletionPolicy:{minFailedTaskCount:1,minSucceedTaskCount:1}};cfg.worker=role;cfg.taskRoles=[role];service=new Ctor(cfg,{experimentId:'fixture-exp',logDir:dir},owned);}\n    service.genericK8sClient.setNamespace=namespace;\n    if(caller==='traditional')service.kubernetesCRDClient=new KubernetesCRDClient(owned.binding,{group:g,version:v,plural:p},k,v,p==='tfjobs'?'tensorflow':p==='pytorchjobs'?'pytorch':'framework',namespace);\n    const generate=f=>makeGenerator(caller,service,namespace,g,v,p,f)();\n    const submit=async f=>{const manifest=await generate(f);assert.equal(await service.kubernetesCRDClient.createKubernetesJob(manifest),true);};\n    const local=[],allocationStart=allocated;\n    for(const [label,f] of [['missing',missing],['directory',dir],['malformed',bad],['oversized',large],['empty',zero],['array',array],['invalid-utf8',nonUtf8]]){await assert.rejects(generate(f),e=>e?.name==='HttpBudgetError'&&e?.code==='invalid');assert.equal(active.events.length,0);assert.equal(allocated,allocationStart);empty();local.push(label);}\n    active.expected.push({kind:k,path:jobPath,status:201,withSecret:false});await submit(undefined);assert.equal(active.events.length,1);empty();\n    for(const status of [403,409,503]){active.expected.push({kind:'Secret',path:secretPath,status,name:nextName()});await assert.rejects(submit(file),new RegExp('HTTP '+status));assert.equal(active.events.length,active.expected.length);empty();}\n    {const name=nextName();active.expected.push({kind:'Secret',path:secretPath,status:201,name},{kind:k,path:jobPath,status:201,withSecret:true,name});}await submit(file);assert.equal(active.events.length,6);empty();\n    {const name=nextName();active.expected.push({kind:'Secret',path:secretPath,status:201,name},{kind:k,path:jobPath,status:403,withSecret:true,name});}await assert.rejects(submit(file),/HTTP 403/);assert.equal(active.events.length,8);empty();\n    // No implicit deletion or replay after partial provisioning; the retained Secret is an explicit obligation.\n    owned.close();await assert.rejects(service.genericK8sClient.getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');await waitFor(()=>peers.size===0);empty();\n    assert.equal(allocated-allocationStart,5);assert.equal(owners.length,8);assert(owners.every(f=>{const state=f();return state.pending===0&&(!proxied||state.allClosed===true);}));assert.equal(connects-startConnects,proxied?8:0);assert.equal(opens-startOpens,closes-startCloses);assert(scoped?warnings>0:warnings===0);\n    rows.push({route,g,v,p,k,caller,namespace,local,events:active.events,allocations:allocated-allocationStart,connects:connects-startConnects,opens:opens-startOpens,closes:closes-startCloses,owners:owners.length,peers:peers.size,gate:gate.snapshot(),binding:owned.snapshot(),warnings,closedRejected:true,retainedOnJobFailure:true});\n   }finally{owned.close();for(const peer of peers)peer.destroy();fs.rmSync(dir,{recursive:true,force:true});}\n  }\n }finally{for(const peer of peers)peer.destroy();await Promise.all([server,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));}\n}\ntry{compileEnvironments();const classes=loadTraditional(),target=cert('registry-target'),proxy=cert('registry-proxy');for(const route of routes)await registryRoute(route,target,proxy,classes);assert.equal(rows.length,108);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',rows},null,2));}\nfinally{fs.rmSync(tmp,{recursive:true,force:true});}\n"
need(sha(registry_probe.encode())=='792ce76dbd1b36d82f54c7fddb7feb75e64f1303382c91cc9104a98e4d9947e3','registry R1 probe identity differs')
for old_text,new_text,count in [('privateRegistryAuthPath:file,frameworkAttemptCompletionPolicy:{minFailedTaskCount:1,minSucceedTaskCount:1}', "privateRegistryAuthPath:file,frameworkAttemptCompletionPolicy:{minFailedTaskCount:1,[traditional?'minSucceededTaskCount':'minSucceedTaskCount']:1}", 1), ('active={g,v,p,k,caller,namespace,events:[],expected:[]};let service;', "active={g,v,p,k,caller,namespace,events:[],expected:[]};let service;\n   fs.appendFileSync(path.join(runRoot,'registry-progress.jsonl'),JSON.stringify({route,g,v,p,caller,phase:'start'})+'\\n');", 1), ('const submit=async f=>{const manifest=await generate(f);assert.equal(await service.kubernetesCRDClient.createKubernetesJob(manifest),true);};', 'const submit=async f=>{const manifest=await generate(f);if(framework)assert.deepEqual(manifest.spec.taskRoles[0].frameworkAttemptCompletionPolicy,{minFailedTaskCount:1,minSucceededTaskCount:1});assert.equal(await service.kubernetesCRDClient.createKubernetesJob(manifest),true);};', 1), ('retainedOnJobFailure:true});', "retainedOnJobFailure:true});\n    fs.appendFileSync(path.join(runRoot,'registry-progress.jsonl'),JSON.stringify({route,g,v,p,caller,phase:'qualified'})+'\\n');", 1)]:
    registry_probe=rep(registry_probe,old_text,new_text,count)
need(sha(registry_probe.encode())=='cd7ec7d843b1adc1c7b2303c07c634e1b5d896e3391e83b93a2e4866169d1f72','corrected registry probe identity differs');(run/'registry-probe.mjs').write_text(registry_probe)
def qualify_registry(report):
    need(report['status']=='COLLECTED_NOT_ACCEPTED','registry status differs')
    expected_cases=[(route,g,v,p,caller) for route in route_names for g,v,p in sdk_crds for caller in ('traditional','reusable')]
    need([(r['route'],r['g'],r['v'],r['p'],r['caller']) for r in report['rows']]==expected_cases and len(expected_cases)==108,'registry case coverage differs')
    empty={'waiting':0,'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0}}
    origins=connects=peers=allocations=0
    for row in report['rows']:
        route,g,v,p,caller=row['route'],row['g'],row['v'],row['p'],row['caller'];proxied=not route.endswith('direct');scoped=route.startswith('scoped-')
        namespace='nni-test' if caller=='traditional' else 'fixture-ns';kind={'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[p]
        job='/apis/'+g+'/'+v+'/namespaces/'+namespace+'/'+p;secret='/api/v1/namespaces/'+namespace+'/secrets'
        names=['nni-secret-'+format(allocations+i,'08x') for i in range(1,6)]
        expected=[(kind,job,201,False,None),('Secret',secret,403,None,names[0]),('Secret',secret,409,None,names[1]),('Secret',secret,503,None,names[2]),('Secret',secret,201,None,names[3]),(kind,job,201,True,names[3]),('Secret',secret,201,None,names[4]),(kind,job,403,True,names[4])]
        need(row['namespace']==namespace and row['k']==kind and row['local']==['missing','directory','malformed','oversized','empty','array','invalid-utf8'],'registry local coverage differs')
        need([(e['kind'],e['path'],e['status'],e['withSecret'],e['name']) for e in row['events']]==expected and all(0<e['bytes']<2*1024*1024 for e in row['events']),'registry wire sequence differs')
        need(row['allocations']==5 and row['owners']==8 and row['connects']==(8 if proxied else 0) and row['opens']==row['closes'] and row['opens']>=8 and row['peers']==0,'registry socket ownership differs')
        need(row['gate']==empty and row['binding']=={'closed':True,'active':0} and (row['warnings']>0 if scoped else row['warnings']==0) and row['closedRejected'] is True and row['retainedOnJobFailure'] is True,'registry closure differs')
        allocations+=row['allocations'];origins+=len(row['events']);connects+=row['connects'];peers+=row['opens']
    need(origins==864 and connects==576 and allocations==540,'registry totals differ')
    return {'qualified':108,'origins':origins,'connects':connects,'peer_pairs':peers,'local_rejections':756,'secret_attempts':allocations,'probe_sha256':digest(run/'registry-probe.mjs')}
def current_registry():
    command('registry-syntax',[node,'--check',run/'registry-probe.mjs'],30)
    raw=command('registry-tests',[node,run/'registry-probe.mjs'],600,True)
    need(not any(x in raw for x in (b'registry-synthetic-credential',b'fixture-raw-token',b'synthetic-secret')) and not (run/'registry-tests.stderr').read_bytes(),'registry credential leak or stderr')
    report=json.loads(raw);write('registry-observations.json',report);result=qualify_registry(report)
    progress=[json.loads(l) for l in safe(run,'registry-progress.jsonl').read_bytes().splitlines()]
    expected_progress=[{**{k:r[k] for k in ('route','g','v','p','caller')},'phase':phase} for r in report['rows'] for phase in ('start','qualified')]
    need(progress==expected_progress,'registry progress differs');write('registry-summary.json',result);return result
if transport_ok and groups['legacy-caller-wire']['status'] in ('PASS','REUSED_VERIFIED_REGISTRY_R1_NOT_EXECUTED'):group('registry-provisioning',current_registry)
else:
    groups['registry-provisioning']={'status':'NOT_EXECUTED','reason':'focused compile or caller fixture failed'};write('integration-group-registry-provisioning.json',groups['registry-provisioning'])

# Complete all historical preservation gates even when the full-manager build
# identifies pending integration errors. No reuse is counted as a fresh test.
need(inventory(work,'stage_inventory')==new_tree,'integrated candidate changed during runtime groups')
fixture_path=run/'scratch/nni-caller-fixture'
fixture_before=None if absent(fixture_path) else inventory(checked(run,'scratch/nni-caller-fixture'),'stage_inventory')
if groups['legacy-caller-wire']['status'] in ('PASS','REUSED_VERIFIED_REGISTRY_R1_NOT_EXECUTED'):need(fixture_before is not None,'missing successful caller fixture')
if groups['legacy-caller-wire']['status']=='REUSED_VERIFIED_CREDENTIAL_R1_NOT_EXECUTED':need(fixture_before is None,'unexpected caller fixture for reused group')
write('integrated-caller-fixture-before.json',fixture_before)
physical_all('before');historical('before');physical_all('after');historical('after')
need(inventory(work,'stage_inventory')==new_tree,'integrated candidate changed during preservation');write('integrated-inventory-after.json',new_tree)
failed_deployment_scratch('after');failed_reusable_scratch('after');failed_reusable_r2_scratch('after');verify_original('after');submission_preserve('after');milestone_r1_preserve('after');milestone_r2_preserve('after');credential_preserve('after');credential_r2_preserve('after');basic_exec_preserve('after');basic_exec_r2_preserve('after');oidc_integrated_preserve('after');oidc_compat_preserve('after');registry_r1_preserve('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
fixture_after=None if absent(fixture_path) else inventory(checked(run,'scratch/nni-caller-fixture'),'stage_inventory')
need(fixture_after==fixture_before,'integrated caller fixture changed during preservation');write('integrated-caller-fixture-after.json',fixture_after)
need(not ns['temp_inventory'](tmp),'final integrated tmp not empty')
need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
write('summary.json',{'status':'INCOMPLETE_PRODUCTION_INTEGRATION_NOT_ACCEPTED','classification':'consolidated-kubernetes-milestone-integration-build','candidate_sources':rows,'groups':groups,'new_runtime_outcomes':0,'accepted_submission_manifest':SUBMISSION_MAN,'incomplete_milestone_r1_manifest':MILESTONE_R1_MAN,'milestone_r2_manifest':MILESTONE_R2_MAN,'credential_r1_manifest':CREDENTIAL_R1_MAN,'credential_r1_reuse_eligible':reuse_eligible,'accepted_credential_r2_manifest':CREDENTIAL_R2_MAN,'incomplete_basic_exec_r1_manifest':BASIC_EXEC_R1_MAN,'accepted_basic_exec_r2_manifest':BASIC_EXEC_R2_MAN,'accepted_oidc_manifest':OIDC_INTEGRATED_MAN,'accepted_oidc_compat_manifest':OIDC_COMPAT_MAN,'registry_transport_reuse_eligible':compat_reuse_eligible,'registry_r1_manifest':REGISTRY_R1_MAN,'registry_r1_reuse_eligible':registry_r1_reuse_eligible,'lint_correction_source_hashes':lint_correction_hashes,'typecheck_diagnosis':load(safe(run,'integrated-typecheck-diagnosis.json')),'limits':['Public SDK capture, raw selected config/file/in-cluster and bounded read-only retry candidate, scoped reusable selector and actual caller composition; File-backed per-operation read and bounded read-only 401 replay plus actual reusable NFS-fixture start/manifest/status/stop/close. Basic and noninteractive POSIX token-producing exec provider integration candidate; OIDC selected provider, direct verified discovery/JWKS/token with explicit trusted endpoint origins, RS256 identity bootstrap, in-memory refresh rotation and waiter ownership candidate. OIDC client_secret_basic and separately verified issuer proxy compatibility candidate. Bounded registry config read, actual traditional and reusable manifest builders and Secret/CRD dispatch; no automatic deletion after partial provisioning. Real registry access and multi-role partial provisioning/rollback policy remain open; broader provider compatibility and explicit endpoint/proxy policy review, restart/persistence disposition, exec certificate output and Windows process ownership, actual dispatcher run-loop/storage/registry provisioning and remaining response/RBAC compatibility, full manager build, Azure and REST migration remain mandatory. No production publication.']})
print('Kubernetes integration candidate evidence collected; milestone remains OPEN',flush=True)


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
    printf 'Kubernetes integration collection INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'Kubernetes integration evidence collected; milestone remains OPEN.\n'
