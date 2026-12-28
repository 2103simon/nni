#!/usr/bin/env bash
# D.2a.9b.3d.2b.4b.2b.2b actual NNI submission and status collector integration.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a9b3d2b4b2b2b-submission-polling-batch.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a9b3d2b4b2b2b-submission-polling-batch-XXXXXX")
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
namespace=namespace.replace(mark,",'sdk-wire-tests-namespace.json','sdk-callsite-tests-namespace.json','sdk-multi-tests-namespace.json','sdk-caller-tests-namespace.json')")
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
# Pin the actual training-service, collector, data and configuration sources.
CALLER_SOURCES={
 'training_service/kubernetes/kubernetesTrainingService.ts':'4a7a552e4fd2550f9c7f621fb49846e3b1b02fc3',
 'training_service/kubernetes/kubeflow/kubeflowTrainingService.ts':'86f009deca3c275649708dc80efc28ec076d2273',
 'training_service/kubernetes/frameworkcontroller/frameworkcontrollerTrainingService.ts':'f21f39e8e6fa8e1b2e3779c3690ee0d1402a5b67',
 'training_service/kubernetes/kubernetesConfig.ts':'e13921a841aef521162bf1f8259e92398a148dac',
 'training_service/kubernetes/kubeflow/kubeflowConfig.ts':'735937f280df48eda66559f9bfb1b1a5e26d4072',
 'training_service/kubernetes/frameworkcontroller/frameworkcontrollerConfig.ts':'839ca2729d4acf486ab9441761319bcd103c9d95',
 'training_service/common/trialConfigMetadataKey.ts':'41c397f98d7d36056fe39bf15d83894e5b42db3d',
 'training_service/kubernetes/kubernetesData.ts':'baa76d514d0402793b3114b5401d1e750c942649',
 'training_service/kubernetes/kubernetesJobInfoCollector.ts':'1a6ade5e31cf8c5b8996a104ba7c4d301724afb6',
 'training_service/kubernetes/kubeflow/kubeflowJobInfoCollector.ts':'85ab91adb3d59e72d724ab1f689c76c72841ab2d',
 'training_service/kubernetes/frameworkcontroller/frameworkcontrollerJobInfoCollector.ts':'44bf05cf47f1383aa77b8892ee5d9730aefccb9d',
}
def exact_replace(text,old,new,count=1):
    need(text.count(old)==count,'actual caller source replacement differs '+old[:100]);return text.replace(old,new)
def caller_candidate(rel,raw):
    text=raw.decode()
    if not rel.endswith('TrainingService.ts'):return raw
    text=exact_replace(text,"import path from 'path';","import path from 'path';\nimport type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';")
    if rel.endswith('/kubernetesTrainingService.ts'):
        text=exact_replace(text,'    constructor() {','    constructor(protected readonly deployment: KubernetesReusableBinding) {')
        text=exact_replace(text,'        this.genericK8sClient = new GeneralK8sClient();',"        if (deployment.binding.app !== this.NNI_KUBERNETES_TRIAL_LABEL || deployment.binding.experiment !== this.experimentId || deployment.snapshot().closed) {\n            throw new Error('Invalid Kubernetes deployment binding');\n        }\n        this.genericK8sClient = new GeneralK8sClient(deployment.binding);")
        text=exact_replace(text,"['expId', getExperimentId()]","['expId', this.experimentId]",2)
        text=exact_replace(text,'    public async cleanUp(): Promise<void> {\n        this.stopping','    public async cleanUp(): Promise<void> {\n        try { await this.cleanUpOwned(); } finally { this.deployment.close(); }\n    }\n\n    private async cleanUpOwned(): Promise<void> {\n        this.stopping')
    else:
        text=exact_replace(text,'    constructor() {\n        super();','    constructor(deployment: KubernetesReusableBinding) {\n        super(deployment);')
        text=exact_replace(text,'        this.experimentId = getExperimentId();\n','')
        if rel.endswith('/kubeflowTrainingService.ts'):
            text=exact_replace(text,'this.kubeflowClusterConfig.operator, this.kubeflowClusterConfig.apiVersion);','this.kubeflowClusterConfig.operator, this.kubeflowClusterConfig.apiVersion, this.deployment.binding);')
        else:
            text=exact_replace(text,'FrameworkControllerClientFactory.createClient(namespace);','FrameworkControllerClientFactory.createClient(namespace, this.deployment.binding);')
        if rel.endswith('/frameworkcontrollerTrainingService.ts'):
            text=exact_replace(text,'        // Set trial job detail until create frameworkcontroller job successfully\n        this.trialJobsMap.set(trialJobId, trialJobDetail);\n\n        if (this.fcTemplate !== undefined) {','        if (this.fcTemplate !== undefined) {')
    return text.encode()
caller_rows=[]
for rel,pin in CALLER_SOURCES.items():
    full='ts/nni_manager/'+rel;need(ns['gs']('rev-parse',REUSABLE_R3_DOCS+':'+full)==pin,'actual caller blob differs '+full)
    original_raw=ns['git']('show',REUSABLE_R3_DOCS+':'+full)
    need(hashlib.sha1(b'blob '+str(len(original_raw)).encode()+b'\0'+original_raw).hexdigest()==pin,'actual caller source bytes differ')
    candidate=caller_candidate(rel,original_raw);original_archive='caller-original-'+Path(rel).name;archive='caller-candidate-'+Path(rel).name
    (run/original_archive).write_bytes(original_raw);(run/archive).write_bytes(candidate)
    caller_rows.append({'path':full,'original_archive':original_archive,'original_git_blob':pin,'original_sha256':sha(original_raw),'archive':archive,'sha256':sha(candidate),'git_blob':hashlib.sha1(b'blob '+str(len(candidate)).encode()+b'\0'+candidate).hexdigest(),'bytes':len(candidate)})
need(sum(r['original_sha256']!=r['sha256'] for r in caller_rows)==3,'caller source modification coverage differs')
write('caller-source-identities.json',caller_rows)
previous_sources=load(safe(caller_root,'caller-source-identities.json'))
need(len(previous_sources)==7 and len(caller_rows)==11,'caller source count differs')
for r in previous_sources:
    current=next(c for c in caller_rows if c['path']==r['path'])
    previous=safe(caller_root,r['archive']).read_text()
    expected=exact_replace(previous,'        // Set trial job detail until create frameworkcontroller job successfully\n        this.trialJobsMap.set(trialJobId, trialJobDetail);\n\n        if (this.fcTemplate !== undefined) {','        if (this.fcTemplate !== undefined) {') if r['path'].endswith('/frameworkcontrollerTrainingService.ts') else previous
    need(current['original_git_blob']==r['original_git_blob'] and safe(run,current['archive']).read_text()==expected,'accepted caller modification scope differs')
raw=safe(reusable_r3_root,'sdk-multi-probe.mjs').read_bytes();need(sha(raw)==reusable_r3_entries['sdk-multi-probe.mjs'],'accepted reusable probe differs')
caller_prefix=raw.decode().split("const {createKubernetesReusableBinding}=common('httpKubernetesReusableBindingCandidate');")
need(len(caller_prefix)==2,'caller probe assembly differs')
caller_tail="const {createKubernetesReusableBinding}=common('httpKubernetesReusableBindingCandidate');\nasync function waitFor(predicate,label){const end=performance.now()+8000;while(!predicate()){assert(performance.now()<end,label);await delay(10);}}\nconst runRoot=path.dirname(journal),callerRoot=path.join(runRoot,'scratch','nni-caller-fixture');\nconst ts=require(path.join(process.cwd(),'node_modules/typescript'));\nconst identities=JSON.parse(fs.readFileSync(path.join(runRoot,'caller-source-identities.json'),'utf8'));\nconst jsPaths=new Set();\nfor(const row of identities){\n const source=fs.readFileSync(path.join(runRoot,row.archive),'utf8');assert.equal(digest(source),row.sha256);\n const compiled=ts.transpileModule(source,{fileName:row.path,compilerOptions:{target:ts.ScriptTarget.ESNext,module:ts.ModuleKind.CommonJS,esModuleInterop:true,strict:true},reportDiagnostics:true});\n assert.deepEqual((compiled.diagnostics??[]).filter(d=>d.category===ts.DiagnosticCategory.Error).map(d=>d.code),[],row.path);\n const rel=row.path.replace(/^ts\\/nni_manager\\//,'').replace(/\\.ts$/,'.js'),dest=path.join(callerRoot,rel);\n fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,compiled.outputText,{flag:'wx',mode:0o600});\n fs.writeFileSync(path.join(runRoot,row.archive.replace(/\\.ts$/,'.js')),compiled.outputText,{flag:'wx',mode:0o600});jsPaths.add(dest);\n}\nconst Module=require('node:module'),originalLoad=Module._load,app='nni-kubernetes-trial',experiment='fixture-exp';\nlet fixture;\nconst hostRoot=path.join(callerRoot,'fixture-host');\nconst logger={info:()=>undefined,error:()=>{assert(fixture);fixture.errors++;}};\nclass MethodNotImplementedError extends Error {}\nclass NNIError extends Error {constructor(_name,message){super(message);}}\nconst hostStubs=new Map([\n ['common/exec_command',{execCommand:async command=>{assert(fixture);assert.equal(command,'sudo umount '+path.join(hostRoot,'trials-nfs-tmp'));fixture.unmount++;return {stdout:'',stderr:''};}}],\n ['common/experimentStartupInfo',{getExperimentId:()=>experiment}],\n ['common/log',{getLogger:()=>logger}],\n ['common/errors',{MethodNotImplementedError,NNIError,NNIErrorNames:{NOT_FOUND:'NOT_FOUND'}}],\n ['common/utils',{getExperimentRootDir:()=>hostRoot,getJobCancelStatus:early=>early?'EARLY_STOPPED':'USER_CANCELED'}],\n ['training_service/common/containerJobData',{}],['training_service/common/util',{}],\n ['./azureStorageClientUtils',{}],['./kubernetesJobRestServer',{}],['../kubernetesJobRestServer',{}],\n ['azure-storage',{}],['js-base64',{}],['typescript-string-operations',{}],['js-yaml',{}]\n]);\nconst allowedBuiltins=new Set(['assert','path','fs','events']);\nconst hostModules=new Set();\nModule._load=function(spec,parent,isMain){\n if(!parent?.filename||!jsPaths.has(parent.filename))return originalLoad.call(this,spec,parent,isMain);\n if(hostStubs.has(spec)){hostModules.add(spec);return hostStubs.get(spec);}\n if(allowedBuiltins.has(spec))return originalLoad.call(this,spec,parent,isMain);\n if(spec==='training_service/common/trialConfigMetadataKey')return originalLoad.call(this,path.join(callerRoot,spec+'.js'),parent,isMain);\n if(spec.startsWith('.')){\n  const rel=path.relative(callerRoot,path.resolve(path.dirname(parent.filename),spec+'.js')),absolute=path.join(callerRoot,rel);\n  if(jsPaths.has(absolute))return originalLoad.call(this,absolute,parent,isMain);\n  if(['training_service/kubernetes/kubernetesApiClient.js','training_service/kubernetes/kubeflow/kubeflowApiClient.js','training_service/kubernetes/frameworkcontroller/frameworkcontrollerApiClient.js'].includes(rel))return originalLoad.call(this,path.join(process.cwd(),'emitted',rel),parent,isMain);\n }\n throw Error('Unexpected caller module '+spec);\n};\nconst {KubeflowTrainingService}=require(path.join(callerRoot,'training_service/kubernetes/kubeflow/kubeflowTrainingService.js'));\nconst {FrameworkControllerTrainingService}=require(path.join(callerRoot,'training_service/kubernetes/frameworkcontroller/frameworkcontrollerTrainingService.js'));\nconst {TrialConfigMetadataKey}=require(path.join(callerRoot,'training_service/common/trialConfigMetadataKey.js'));\nconst modes=['success','create-failure','poll-failure'];\nconst token='fixture-sdk-api-token',proxyAuth='Basic '+Buffer.from('fixture:synthetic-secret').toString('base64');\nasync function callerProof(route,group,version,plural,kind,mode,targetPair,proxyPair,clientPair){\n const label=[route,group,version,plural,mode].join('/'),scoped=route.startsWith('scoped-'),transport=route.replace(/^scoped-/,''),namespace=mode==='poll-failure'?'default':'nni-test',proxied=transport!=='direct';\n const start=performance.now(),event=(type,fields={})=>emit({label,type,ms:performance.now()-start,...fields});\n const gate=new TransportResourceGate({exchanges:1,azureBytes:64,kubeRequestBytes:8*1024*1024,kubeResponseBytes:2*1024*1024});\n const peers=new Set(),owners=[];let peerSeq=0,originServer,proxy,deployment,service,requests=0,received=0,connects=0,warnings=0;\n const track=(socket,role)=>{if(peers.has(socket))return;const peer=++peerSeq;peers.add(socket);event('peer-open',{peer,role});socket.on('error',()=>undefined);socket.once('close',()=>{peers.delete(socket);event('peer-close',{peer,role});});};\n const empty=()=>gate.snapshot().waiting===0&&Object.values(gate.snapshot().reserved).every(x=>x===0);\n const prefix=`/apis/${group}/${version}/namespaces/${namespace}/${plural}`;\n const jobName=group==='kubeflow.org'?'nni-exp-fixture-exp-trial-one':'nniexpfixture-exptrialone';\n const jobBody={apiVersion:group+'/'+version,kind,metadata:{name:jobName,namespace,labels:{app,expId:experiment,trialId:'one'}},spec:{}};\n const timestamp='2026-01-02T03:04:05.000Z';\n const statusBody=state=>group==='kubeflow.org'?{status:{conditions:[{type:state,lastUpdateTime:timestamp}]}}:\n  {status:state==='Running'?{state:'AttemptRunning',startTime:timestamp}:{state:'Completed',completionTime:timestamp,attemptStatus:{completionStatus:{type:{name:state}}}}};\n const cases=[{method:'POST',path:prefix,query:{},status:mode==='create-failure'?503:201,response:{ok:true},body:jobBody}];\n if(mode!=='create-failure'){\n  if(mode==='poll-failure')cases.push({method:'GET',path:prefix+'/'+jobName,query:{},status:503,response:{ok:false}});\n  cases.push({method:'GET',path:prefix+'/'+jobName,query:{},status:200,response:statusBody('Running')},\n    {method:'GET',path:prefix+'/'+jobName,query:{},status:200,response:statusBody(mode==='success'?'Succeeded':'Failed')});\n }\n cases.push({method:'DELETE',path:prefix,query:{labelSelector:`app=${app},expId=${experiment}`,propagationPolicy:'Background'},status:200,response:{ok:true}});\n fixture={mount:0,unmount:0,rest:0,errors:0,prepare:0,upload:0,manifest:0,ports:0};event('start');\n try{\n  originServer=https.createServer(targetPair,(req,res)=>{\n   const index=requests++,e=cases[index],u=new URL(req.url,'https://fixture.invalid');\n   const query=Object.fromEntries(u.searchParams),valid=!!e&&req.method===e.method&&u.pathname===e.path&&u.origin==='https://fixture.invalid'&&!u.hash&&JSON.stringify(Object.entries(query).sort())===JSON.stringify(Object.entries(e.query).sort())&&[...u.searchParams].length===Object.keys(e.query).length&&req.headers.authorization==='Bearer '+token&&req.headers['proxy-authorization']===undefined&&req.headers.cookie===undefined&&req.headers.range===undefined&&req.headers['transfer-encoding']===undefined&&(e.method==='POST'?req.headers['content-type']==='application/json'&&Number(req.headers['content-length'])>0:req.headers['content-type']===undefined&&(req.headers['content-length']===undefined||req.headers['content-length']==='0'))&&!req.socket.getPeerCertificate?.()?.raw;\n   event('origin',{index,method:req.method,path:u.pathname,query,valid,trialMapSize:service?.trialJobsMap.size,gate:gate.snapshot()});if(!valid||(e.method==='POST'&&service?.trialJobsMap.size!==0)){req.socket.destroy();return;}\n   const chunks=[];let bytes=0;req.on('error',()=>undefined);req.on('data',c=>{bytes+=c.length;chunks.push(c);});req.once('end',()=>{received++;const body=Buffer.concat(chunks).toString('utf8');let validBody=false;try{if(e.method==='POST'){assert.deepEqual(JSON.parse(body),e.body);assert.equal(Number(req.headers['content-length']),bytes);}else assert.equal(bytes,0);validBody=true;}catch{}event('body',{index,bytes,status:e.status,body,valid:validBody});if(!validBody){req.socket.destroy();return;}res.writeHead(e.status,{'Content-Type':'application/json'});res.end(JSON.stringify(e.response));});\n  });\n  originServer.on('connection',socket=>track(socket,'target'));\n  const port=await listen(originServer),url='https://127.0.0.1:'+port;let proxyUrl;\n  if(proxied){\n   proxy=transport==='https-connect'?https.createServer({...proxyPair,requestCert:true,rejectUnauthorized:false,ca:clientPair.cert}):http.createServer();\n   proxy.on('connection',socket=>track(socket,'proxy'));proxy.on('request',(req,res)=>{event('unexpected-proxy-http');res.writeHead(400);res.end();});\n   proxy.on('connect',(req,down,head)=>{\n    const index=connects++;track(down,'tunnel-down');const valid=req.url==='127.0.0.1:'+port&&req.headers['proxy-authorization']===proxyAuth&&req.headers.authorization===undefined&&req.headers['content-type']===undefined&&req.headers['content-length']===undefined&&req.headers.cookie===undefined&&!req.socket.getPeerCertificate?.()?.raw;\n    event('connect',{index,valid,gate:gate.snapshot()});if(!valid){down.destroy();return;}\n    const up=net.connect(port,'127.0.0.1');track(up,'tunnel-up');up.once('connect',()=>{if(down.destroyed){up.destroy();return;}down.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');if(head.length)up.write(head);down.pipe(up);up.pipe(down);});down.once('close',()=>up.destroy());up.once('close',()=>down.destroy());\n   });\n   proxyUrl=(transport==='https-connect'?'https':'http')+'://fixture:synthetic-secret@127.0.0.1:'+await listen(proxy);\n  }\n  const kc=selectedConfig({server:url,...(scoped?{'insecure-skip-tls-verify':true}:{'certificate-authority-data':Buffer.from(targetPair.cert).toString('base64')}),...(proxyUrl?{'proxy-url':proxyUrl}:{})},{token},namespace);\n  deployment=createKubernetesReusableBinding(kc,{gate,operationTimeoutMs:20000,app,experiment,environment:{},allowInsecureApi:scoped,proxyCa:transport==='https-connect'?proxyPair.cert:undefined,responseBytes:256,teardownMs:1500,warn:message=>{assert.equal(message,'Kubernetes API TLS certificate verification explicitly disabled');warnings++;event('warning');},observeOwner:f=>owners.push(f)});\n  const Service=group==='kubeflow.org'?KubeflowTrainingService:FrameworkControllerTrainingService;\n  assert.throws(()=>new Service({...deployment,binding:{...deployment.binding,experiment:'other'}}),/Invalid Kubernetes deployment binding/);\n  assert.throws(()=>new Service({...deployment,binding:{...deployment.binding,app:'other'}}),/Invalid Kubernetes deployment binding/);\n  service=new Service(deployment);assert.equal(service.experimentId,experiment);assert.equal(service.deployment,deployment);assert.equal(requests,0);\n  service.createNFSStorage=async (server,mount)=>{assert.equal(server,'fixture.invalid');assert.equal(mount,'/fixture');fixture.mount++;event('mount-fixture');};\n  const metadata={apiVersion:version,storage:'nfs',nfs:{server:'fixture.invalid',path:'/fixture'},...(namespace==='default'?{}:{namespace}),...(group==='kubeflow.org'?{operator:plural==='tfjobs'?'tf-operator':'pytorch-operator'}:{serviceAccountName:'fixture-service'})};\n  await service.setClusterMetadata(group==='kubeflow.org'?TrialConfigMetadataKey.KUBEFLOW_CLUSTER_CONFIG:TrialConfigMetadataKey.FRAMEWORKCONTROLLER_CLUSTER_CONFIG,JSON.stringify(metadata));\n  assert.equal(service.genericK8sClient.getNamespace,namespace);assert.equal(service.kubernetesCRDClient.namespace,namespace);assert.equal(service.kubernetesCRDClient.jobKind,kind);assert.equal(service.kubernetesCRDClient.apiVersion,version);assert.equal(fixture.mount,1);event('metadata',{namespace,kind,version});\n  // Real submission and collector methods; only host scripts/upload and job manifest generation are fixtures.\n  service.prepareRunScript=async (_local,id,working,form)=>{assert.equal(id,'one');assert.equal(working,'/tmp/mount/nni/fixture-exp/one');assert.equal(form.id,'one');fixture.prepare++;event('prepare-fixture');};\n  service.uploadFolder=async (local,dest)=>{assert.equal(local,path.join(hostRoot,'trials','one'));assert.equal(dest,'nni/fixture-exp/one');fixture.upload++;event('upload-fixture');return 'fixture-output';};\n  const makeManifest=async (id,working,name)=>{assert.equal(id,'one');assert.equal(working,'/tmp/mount/nni/fixture-exp/one');assert.equal(name,jobName);fixture.manifest++;event('manifest-fixture');return jobBody;};\n  if(group==='kubeflow.org')service.prepareKubeflowConfig=makeManifest;\n  else{service.fcTrialConfig={taskRoles:[]};service.generateContainerPort=roles=>{assert.deepEqual(roles,[]);fixture.ports++;};service.prepareFrameworkControllerConfig=makeManifest;}\n  service.kubernetesJobRestServer={clusterRestServerPort:12345,stop:async()=>{fixture.rest++;assert.equal(deployment.snapshot().closed,false);assert.equal(requests,cases.length);event('rest-stop');}};\n  const form={id:'one',sequenceId:1,hyperParameters:{value:'{}',index:0}},statuses=[];\n  if(mode==='create-failure'){\n    await assert.rejects(service.submitTrialJob(form),/Kubernetes operation failed \\(HTTP 503\\)/);\n    assert.equal(service.trialJobsMap.size,0);event('submit-result',{accepted:false,mapSize:0});\n  }else{\n    const detail=await service.submitTrialJob(form);assert.equal(detail.status,'WAITING');assert.equal(detail.kubernetesJobName,jobName);assert.equal(detail.url,'fixture-output');assert.equal(await service.getTrialJob('one'),detail);assert.equal(service.trialJobsMap.size,1);event('submit-result',{accepted:true,mapSize:1,status:detail.status,jobName});\n    const collector=group==='kubeflow.org'?service.kubeflowJobInfoCollector:service.fcJobInfoCollector;\n    const poll=async expected=>{await collector.retrieveTrialStatus(service.kubernetesCRDClient);assert.equal(detail.status,expected);statuses.push(expected);event('poll-result',{status:detail.status,startTime:detail.startTime??null,endTime:detail.endTime??null});assert(empty());};\n    if(mode==='poll-failure')await poll('WAITING');\n    await poll('RUNNING');assert.equal(detail.startTime,Date.parse(timestamp));\n    await poll(mode==='success'?'SUCCEEDED':'FAILED');assert.equal(detail.endTime,Date.parse(timestamp));\n    const previous=requests;await collector.retrieveTrialStatus(service.kubernetesCRDClient);assert.equal(requests,previous);event('terminal-poll-skipped');\n  }\n  assert(empty());await service.cleanUp();\n  assert.equal(service.stopping,true);assert.equal(deployment.snapshot().closed,true);assert.equal(fixture.unmount,1);assert.equal(fixture.rest,1);assert.equal(fixture.errors,mode==='poll-failure'?1:0);\n  assert.equal(service.trialJobsMap.size,mode==='create-failure'?0:1);assert.equal(fixture.prepare,1);assert.equal(fixture.upload,1);assert.equal(fixture.manifest,1);assert.equal(fixture.ports,group==='kubeflow.org'?0:1);\n  await assert.rejects(service.genericK8sClient.getStorageClass(),e=>e?.name==='HttpBudgetError'&&e?.code==='closed');\n  assert.throws(()=>new Service(deployment),/Invalid Kubernetes deployment binding/);event('closed-rejected');\n  await waitFor(()=>peers.size===0,label+' peer closure');assert.equal(requests,cases.length);assert.equal(received,cases.length);assert.equal(connects,proxied?cases.length:0);assert.equal(warnings,scoped?cases.length:0);assert.equal(owners.length,cases.length);assert(owners.every(f=>{const o=f();return o.pending===0&&(!proxied||o.allClosed===true);}));assert(empty());assert.equal(deployment.snapshot().active,0);\n  const row={label,route,group,version,plural,kind,mode,namespace,requests,received,connects,warnings,statuses,fixture:{...fixture},gate:gate.snapshot(),binding:deployment.snapshot(),owners:owners.map(f=>f()),peers:peers.size,qualified:true};event('qualified',{row});return row;\n }finally{deployment?.close();for(const socket of peers)socket.destroy();await Promise.all([originServer,proxy].filter(Boolean).map(s=>new Promise(resolve=>s.close(()=>resolve()))));await waitFor(()=>peers.size===0,label+' final peers');event('cleanup-end',{peers:peers.size});fixture=undefined;}\n}\ntry{\n const target=cert('caller-target'),proxy=cert('caller-proxy'),client=cert('caller-client'),results=[];\n for(const route of routes)for(const [g,v,p,k] of crds)for(const mode of modes)results.push(await callerProof(route,g,v,p,k,mode,target,proxy,client));\n assert.equal(results.length,162);assert.equal(sends,0);console.log(JSON.stringify({status:'COLLECTED_NOT_ACCEPTED',rows:results,qualified:results.length,contracts,sdkSendCalls:sends,hostModules:[...hostModules].sort()},null,2));\n}finally{Module._load=originalLoad;fs.rmSync(dir,{recursive:true,force:true});}\n"
caller_raw=(caller_prefix[0]+caller_tail).encode()
need(sha(caller_raw)=='593af923625683c18ab512cf2434b3cd46f3df6410534bb8b24b184b96ec913d','caller probe identity differs');(run/'sdk-caller-probe.mjs').write_bytes(caller_raw)
command('sdk-caller-syntax',[node,'--check',run/'sdk-caller-probe.mjs'],30)
stdout=command('sdk-caller-tests',[node,run/'sdk-caller-probe.mjs',run/'sdk-caller-events.jsonl'],600,True)
report=json.loads(stdout);write('sdk-caller-observations.json',report)
# Independent schema, path, selector, lifecycle and resource qualification against the journal.
def qualify_callers(report,events):
    contracts=load(safe(sdk_root,'sdk-contract-observations.json'))
    need(report['status']=='COLLECTED_NOT_ACCEPTED' and report['contracts']==contracts and report['sdkSendCalls']==0,'submission SDK contract differs')
    modes=('success','create-failure','poll-failure')
    labels=[route+'/'+g+'/'+v+'/'+p+'/'+mode for route in route_names for g,v,p in sdk_crds for mode in modes]
    rows=report['rows'];need(report['qualified']==len(rows)==len(labels)==162 and [r['label'] for r in rows]==labels and {e['label'] for e in events}==set(labels),'submission case coverage differs')
    empty={'reserved':{'exchanges':0,'azureBytes':0,'kubeRequestBytes':0,'kubeResponseBytes':0},'waiting':0}
    total=connects=peers=0
    for row in rows:
        route,g,v,p,mode=row['label'].split('/');scoped=route.startswith('scoped-');proxied=not route.endswith('direct');namespace='default' if mode=='poll-failure' else 'nni-test';kind={'tfjobs':'TFJob','pytorchjobs':'PyTorchJob','frameworks':'Framework'}[p]
        need((row['route'],row['group'],row['version'],row['plural'],row['mode'],row['namespace'],row['kind'])==(route,g,v,p,mode,namespace,kind) and row['qualified'] is True,'submission row identity differs')
        job='nni-exp-fixture-exp-trial-one' if g=='kubeflow.org' else 'nniexpfixture-exptrialone'
        path='/apis/'+g+'/'+v+'/namespaces/'+namespace+'/'+p
        body={'apiVersion':g+'/'+v,'kind':kind,'metadata':{'name':job,'namespace':namespace,'labels':{'app':'nni-kubernetes-trial','expId':'fixture-exp','trialId':'one'}},'spec':{}}
        expected=[('POST',path,{},503 if mode=='create-failure' else 201)]
        statuses=[] if mode=='create-failure' else ['WAITING','RUNNING','FAILED'] if mode=='poll-failure' else ['RUNNING','SUCCEEDED']
        if mode!='create-failure':
            if mode=='poll-failure':expected.append(('GET',path+'/'+job,{},503))
            expected.extend([('GET',path+'/'+job,{},200)]*2)
        expected.append(('DELETE',path,{'labelSelector':'app=nni-kubernetes-trial,expId=fixture-exp','propagationPolicy':'Background'},200))
        count=len(expected);es=[e for e in events if e['label']==row['label']];ec=collections.Counter(e['type'] for e in es);types=[e['type'] for e in es]
        need(all(type(e['ms']) in (int,float) and e['ms']>=0 for e in es) and [e['ms'] for e in es]==sorted(e['ms'] for e in es),'submission timestamps differ')
        need(all(ec[k]==1 for k in ('start','mount-fixture','metadata','prepare-fixture','upload-fixture','manifest-fixture','submit-result','rest-stop','closed-rejected','qualified','cleanup-end')) and ec['origin']==ec['body']==count and ec['connect']==count*int(proxied) and ec['warning']==count*int(scoped) and ec['unexpected-proxy-http']==0 and ec['poll-result']==len(statuses) and ec['terminal-poll-skipped']==int(bool(statuses)),'submission journal counts differ')
        need(types[0]=='start' and types[-2:]==['qualified','cleanup-end'] and next(e for e in es if e['type']=='qualified')['row']==row,'submission terminal record differs')
        order=['mount-fixture','metadata','prepare-fixture','upload-fixture','manifest-fixture','origin','body','submit-result','rest-stop','closed-rejected']
        need([types.index(k) for k in order]==sorted(types.index(k) for k in order),'submission lifecycle order differs')
        meta=next(e for e in es if e['type']=='metadata');need((meta['namespace'],meta['kind'],meta['version'])==(namespace,kind,v),'submission metadata differs')
        submit=next(e for e in es if e['type']=='submit-result')
        need(submit['accepted']==(mode!='create-failure') and submit['mapSize']==int(mode!='create-failure') and (mode=='create-failure' or (submit['status']=='WAITING' and submit['jobName']==job)),'trial publication differs')
        polls=[e for e in es if e['type']=='poll-result'];need([e['status'] for e in polls]==statuses and row['statuses']==statuses,'poll status transition differs')
        stamp=1767323045000
        if polls:
            need(polls[-1]['endTime']==stamp and polls[-1]['startTime']==stamp and next(e for e in polls if e['status']=='RUNNING')['startTime']==stamp,'poll timestamps differ')
            if mode=='poll-failure':need(polls[0]['startTime'] is None and polls[0]['endTime'] is None,'failed poll mutated trial')
            need(types.index('submit-result')<types.index('poll-result')<types.index('terminal-poll-skipped')<types.index('rest-stop'),'poll lifecycle order differs')
        for i,(method,request_path,query,status) in enumerate(expected):
            wire=[e for e in es if e.get('index')==i and e['type'] in ('connect','origin','body')]
            need([e['type'] for e in wire]==(['connect'] if proxied else [])+['origin','body'],'submission wire order differs')
            o,b=wire[-2:];need((o['method'],o['path'],o['query'],b['status'])==(method,request_path,query,status) and b['valid'] is True and b['bytes']==len(b['body'].encode()),'submission wire identity differs')
            need((json.loads(b['body'])==body and b['bytes']>0) if method=='POST' else b['body']=='' and b['bytes']==0,'submission wire body differs')
            for e in wire[:-1]:need(e['valid'] is True and e['gate']=={'reserved':{'exchanges':1,'azureBytes':0,'kubeRequestBytes':b['bytes'],'kubeResponseBytes':256},'waiting':0},'submission wire ownership differs')
            if i==0:need(o['trialMapSize']==0 and es.index(b)<es.index(submit),'trial map published before POST result')
            if method=='GET':need(es.index(submit)<es.index(o)<es.index(b)<es.index(polls[i-1]),'poll response ordering differs')
            if method=='DELETE' and polls:need(es.index(o)>types.index('terminal-poll-skipped'),'cleanup before terminal poll')
        need(row['requests']==row['received']==count and row['connects']==count*int(proxied) and row['warnings']==count*int(scoped) and row['peers']==0 and row['gate']==empty and row['binding']=={'closed':True,'active':0} and len(row['owners'])==count and all(o['pending']==0 and (not proxied or o['allClosed']) for o in row['owners']),'submission final ownership differs')
        need(row['fixture']=={'mount':1,'unmount':1,'rest':1,'errors':int(mode=='poll-failure'),'prepare':1,'upload':1,'manifest':1,'ports':int(g!='kubeflow.org')},'submission side-effect fixture differs')
        opened={};closed=set()
        for e in es:
            if e['type']=='peer-open':need(e['peer'] not in opened,'duplicate submission peer');opened[e['peer']]=e['role']
            if e['type']=='peer-close':need(opened.get(e['peer'])==e['role'] and e['peer'] not in closed,'invalid submission peer close');closed.add(e['peer'])
        need(set(opened)==closed and len(opened)>=count and es[-1]['peers']==0,'submission peer closure differs');total+=count;connects+=count*int(proxied);peers+=len(opened)
    need(total==594 and connects==396,'submission wire totals differ')
    return {'qualified':162,'wire_requests':total,'connects':connects,'peer_pairs':peers,'events':len(events),'journal_sha256':digest(run/'sdk-caller-events.jsonl'),'probe_sha256':digest(run/'sdk-caller-probe.mjs'),'repeated_sdk_local':39}
events=[json.loads(l) for l in (run/'sdk-caller-events.jsonl').read_bytes().splitlines()]
caller_result=qualify_callers(report,events)
for raw in (stdout,(run/'sdk-caller-events.jsonl').read_bytes()):need(not any(x in raw for x in (b'fixture-sdk-api-token',b'synthetic-secret')),'credential material in caller evidence')
need(not (run/'sdk-caller-tests.stderr').read_bytes(),'caller stderr nonempty')
write('sdk-caller-summary.json',caller_result)
caller_tree=checked(scratch,'nni-caller-fixture');caller_inventory=inventory(caller_tree,'stage_inventory')
expected_js={r['path'].removeprefix('ts/nni_manager/').removesuffix('.ts')+'.js' for r in caller_rows}
need({p for p,v in caller_inventory.items() if v['kind']=='file'}==expected_js and all(v['kind'] in ('file','directory') for v in caller_inventory.values()),'caller emitted fixture inventory differs')
for r in caller_rows:
    rel=r['path'].removeprefix('ts/nni_manager/').removesuffix('.ts')+'.js';need(digest(safe(caller_tree,rel))==digest(safe(run,r['archive'].removesuffix('.ts')+'.js')),'caller emitted source receipt differs')
write('caller-inventory-before.json',caller_inventory)
verify_candidate()
print('Actual NNI submission/status collector wire screen PASS; full preservation follows',flush=True)
physical_all('before');historical('before')
verify_candidate();write('callsite-end.json',inventory(work,'stage_inventory'));write('callsite-tmp-end.json',ns['temp_inventory'](tmp))
physical_all('after');historical('after');need(inventory(caller_tree,'stage_inventory')==caller_inventory,'caller emitted fixture changed');write('caller-inventory-after.json',caller_inventory);failed_deployment_scratch('after');failed_reusable_scratch('after');failed_reusable_r2_scratch('after');verify_original('after');write('repository-recovery-after.json',state_check());ns['toolchain']()
aftermem=memory('after');need(aftermem['vmstat']==mem['vmstat'],'OOM kill counter changed during validation')
need(digest(Path('/usr/bin/openssl'))==load(safe(old,'openssl-identity.json'))['sha256'],'OpenSSL changed')
write('summary.json',{'status':'COLLECTED_NOT_ACCEPTED','classification':'isolated-actual-training-submission-status-collection','new_runtime_observations':162,'new_runtime_outcomes':0,'caller':caller_result,'accepted_reusable':multi_result,'conditional_verified_reuses':2595,'accepted_caller_manifest':CALLER_MAN,'accepted_caller':prior_caller,'fresh_repeated_sdk_local':39,'candidate_identities':identities,'physical_comparisons_per_phase':187,'accepted_deployment_manifest':DEPLOYMENT_MAN,'failed_deployment_r1_manifest':DEPLOYMENT_R1_MAN,'failed_reusable_r1_manifest':REUSABLE_R1_MAN,'failed_reusable_r1_scratch':'INCOMPLETE_LIVE_PRESERVATION_ONLY','failed_reusable_r2_manifest':REUSABLE_R2_MAN,'failed_reusable_r2_compiled_sha256':REUSABLE_R2_CAND,'caller_source_identities':caller_rows,'accepted_reusable_r3_manifest':REUSABLE_R3_MAN,'limits':['Actual pinned NNI submission methods and status collectors, narrow FrameworkController map publication correction, bounded owned SDK POST/GET/DELETE wire; host script/upload and manifest-generation fixtures, isolated transpile-only caller fixture. No full caller strict typecheck, actual job manifest generation, production run loop/composition root, file/in-cluster/provider auth, retry/replay, discovery/persistence, RBAC or live cluster claim. Azure ETag and final gates remain.']})
print('NNI actual submission/status collection batch COMPLETE; independent review pending',flush=True)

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
    printf 'NNI training caller batch INCOMPLETE; retained evidence ZIP.\n' >&2; exit 1
fi
printf 'NNI training caller batch COMPLETE; independent review pending.\n'
