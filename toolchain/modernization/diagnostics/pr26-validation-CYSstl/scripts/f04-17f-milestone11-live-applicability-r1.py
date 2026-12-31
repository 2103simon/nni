#!/usr/bin/env python3
"""Milestone 11 R1: inventory disposable live-service prerequisites and optional read-only installed-wheel probes.
No automatic cloud or cluster access, no resource creation or deletion, no publication.
"""
import hashlib
import base64
import concurrent.futures
from urllib.parse import urlsplit
import tarfile
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import time
import sys
import urllib.request
import subprocess
import tempfile
import zipfile

os.umask(0o077)
ROOT = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
REPO = Path.home() / "code/nni"
PARENT = "9a2b28139b03ad72bd8247d75281acb641ae4bcf"
PACKAGING_PARENT = "f97c3c3281b007aee3eb00ee998a3f6233e49a32"
SIGNATURE_HEAD = "4e6977804ee4beb1669afb010b1711b2a941950d"
APP_HEAD = "217bb3c9d7189b153cecb346e8c92ebef8b11968"
ADOPTION_HEAD = "096b99f40c76f6faf3ddef81cef1cdbabce5b7d6"
BRANCH = "refs/heads/fix/critical-http-dependencies"
MANAGER = "ts/nni_manager/"
CI = MANAGER + "test/integration/httpMigration/ci-final.sh"
R5 = "milestone5-dev-security-r5-motfaes7"
DRIVER_BLOB = "3846ad4513f8a50c710ba733aad3f49373cbb114"
PINS = {
    "package.json": ("429ba2b7d028d4bf1292d1f89b655384baebd1b9d16d1b9b709e5145db22de04", "548e4f0cc4ffb87e4a611b303979c2274a7ba6e8"),
    "package-lock.json": ("1c3016df0fe41f664d2dc849e06079e59b8101ed16d5f4a35ff6773769167f8d", "a02d090fd74c93e6bd53ee558f8231d599b2fbe3"),
}
PRIOR = (
    ("milestone3-manager-production-integration-F3umCj", "6ca9013468235074677f5409780d3c9a4e6086878d600eb3b9fcecb533e8c235", 236),
    ("milestone4-publication-final-ci-tRjNQY", "a1dca8086a47e1a8b61772850d9e6aa50e6b8c5a30b21b7dd755a46b53c4ae33", 82),
    ("milestone4-publication-recovery-onw1kn82", "69fce2d11e8c93c813233274cb2677d3c720fe3ddbde38967cd90e93866168ab", 6),
    ("milestone5-security-recovery-2l7by76l", "d14e4c7af51a97829d3c195333a662b55e8e29aae447d1f0d228c0e777798a58", 67),
    ("milestone5-dev-security-p1on7pvm", "402f255fd182e54f03fc6ccc8427bcdd00cc26541d2e3a2e9400092af711bc18", 87),
    ("milestone5-dev-security-r4-dzuka57t", "77be4ee380ad42c468ec88677e37b4f8c64af77534ec88cba07a08b90de4fb19", 113),
    (R5, "fd87d93d5944283a6c1360e400498607637e48e036ddb3c45ef2e9aa411b2eaf", 99),
    ("milestone5-r5-compatibility-publication-fmfxnvmx", "5d6a65f7c19016066891562fd1e94a32fde52b9556884d9c89a0313d49493376", 9),
    ("milestone6-toolchain-webui-preflight-4c90nx2p", "a07510951879364fc159bc2b1e80124a5dacd6036a2386382dba82dd8e01b3d9", 31),
    ("milestone6-security-candidates-zxf_gl94", "ef696abc3d1896bcf9c1576da4e98462d4bed607156f99fdb2664006bd7534d5", 105),
    ("milestone6-security-r3-x43j1g09", "62a48fc3b4a89ddd2bd5940393c8dbd4141a36e3e6df7cde9d04c6bc4ee5f9bc", 172),
    ("milestone6-webui-compatibility-r4-x6lvgnlz", "1d7bedd032cfc83377d6522dc0ce17a92e5ece90600f93ba75608c9a50fda9c7", 117),
    ("milestone6-webui-compatibility-r5-evpbz4lk", "8e2341ccf0e5894c47dc747b735cfacd27b72b451dc17b90ff6e4512f5990f80", 40),
    ("milestone6-webui-compatibility-r6-onn0bnn7", "0b268e4c6cbc12914b863ae8b03dd76068dc4c3758225246ccdd6a0a5af46f09", 108),
    ("milestone6-webui-compatibility-r6-j4y1wsmw", "f7479ceab73fa779897b2bc09c0d8855483d76d689b8967e5fec62604428c50f", 21),
    ("milestone6-webui-compatibility-r7-6ub0hevx", "155da4afb7272a078fd221413c762cdb9530c2bc09b3adf8900b98ed8a10c8c8", 70),
    ("milestone6-webui-compatibility-r8-5demrk7o", "4db35c2050b95b2553b27a511cda631189048dc5ca858d4654d5f4fa2ef93f7b", 97),
    ("milestone6-webui-html-security-r9-tfww73pd", "f05aed3a83894b52b98462163fa946c60f15553c9302b78c5092d899893a17e9", 62),
    ("milestone7-integrated-wheel-browser-gh52wc7f", "93b00d048fbb167c0ca46144ed1d72a7329913e2e8bfc7ce8aa77239185b46e5", 41),
    ("milestone7-integrated-wheel-browser-r2-jx9zqybp", "53e4fda57c95d883675c87cf850c6e66a00b9ad881679b1753fa7b3638473601", 90),
    ("milestone7-integrated-wheel-browser-r3-4yccpjx6", "8b588fe9e486b07b84304780eaef4267172db1df26a0b99d72fa716d7218f932", 103),
    ("milestone7-integrated-wheel-browser-r4-eaie1qet", "3a6d02acbdf58a0879e7ec0f02346d20fec2729e23255b71716b93845b283ccf", 31),
    ("milestone8-browser-toolchain-r2-k1bcu5zt", "5c3426fe12cfa9ae42d6ecd00eb7cd699969d4836533486cc0bb74f308d126a6", 66),
    ("milestone8-locked-installer-r3-rfp3q6m5", "c0cf565fce7d8133ea3476b4147a93a31625831dde189ef56694998153d85d34", 43),
    ("milestone8-locked-installer-r4-8jza4arq", "4be69b24b82988a4055973b6d7004a3eab517ba2342ce2bc91e88eb466e48878", 26),
    ("milestone8-locked-installer-r5-nhwom_zi", "d1a0ba42449f8b2ead53d99fb594fe7ed3aa5f462fbeaa06b7879c7afe4b8c73", 52),
    ("milestone8-locked-installer-r6-iwvzchpt", "5a54a119905c9633070350dc55c9f43300753e9a35cf0b211ade2249e14865bf", 56),
    ("milestone8-locked-installer-r7-56hxlr9b", "5dfb1f3352f562c64b824958f35596aee203157eddbd793280b43101346b41bc", 71),
    ("milestone8-release-packaging-r8-ndvq6p3q", "f1b3730c96124c62c5ccb6a1a14ec3ce073af2695758e82e28bd0d6e92aa91ea", 29),
    ("milestone8-release-packaging-r9-ztquzz1h", "577c0ffe0cc5e87bf6af7afbf345b2a37bdc1ca32e5bd77b50147acdd77301a3", 64),
    ("milestone8-release-packaging-r10-5wu01il0", "c24f371a8f3eb75f027b42415c064b43c56570e4ab4ec8574d55fb1843f70a02", 33),
    ("milestone8-release-packaging-r11-4lh1qq64", "80b66f08a01f2a02b8a9d252040042bcb1e2421813b8e37f90264e2d7c3898da", 43),
    ("milestone8-release-packaging-r12-vas_gzjd", "a67ecba0bfa2d85454569b641e908af8d25aeef22eaa462095c94e33031855f5", 45),
    ("milestone8-release-packaging-r13-677tatgb", "f595f093f5802f618f696fedc1096334700204b799988ed12523e6d1e555f9ee", 92),
    ("milestone8-release-packaging-r14-v_to2uzn", "604390dbb17be84163f003c6ace4c93a410836d4002cf5f3f869d7b631da61db", 107),
    ("milestone9-application-publication-qq9tnnmi", "146a5d069d53f741415561c58761bf13809aef5849a5492a860131cb552b527f", 28),
    ("milestone9-wsl-browser-u0i85kuz", "946dc3d12bbd27c81e86fa475735041f063b75151e030fe57bc86f3f7b8a2abf", 25),
    ("milestone9-toolchain-qualification-5eqm52my", "24c5c578cac8104e7e65a701b23874752458f7a30056e21866b2cae8677a2326", 61),
    ("milestone9-toolchain-qualification-r2-_d0cnce_", "920dbf7539afed67e06959737f2251fca56d9c98f3307e6397190fc557adbc7c", 64),
    ("milestone9-integrated-toolchain-r3-2_pwkh_7", "5c93771a217aef517530ba95f967e104523907d7fccd7b134d297f6d87aa0759", 85),
    ("milestone9-ci-adoption-r4-gt9dqjx7", "a3d4cf1da42d7819d3072c731e85e3da991727ac7117da50886bcfe1c11c617e", 60),
    ("milestone9-signed-node-r5-f6fub_m6", "0fa693e7bbf1f9d7efdc083426d7c47344d6f1869078a1b3efc7ec2d157419f5", 95),
    ("milestone10-production-packaging-r1-4r3i97p4", "32dc2af71aca1acca61c2d73dd552f5dfc9fb0d7b4a1738af8fa844f3229d1aa", 72),
    ("milestone10-production-packaging-r2-mm4v5sim", "0afbd6f7caf0bde5b369fbcfcee81d210bb652322fa9ab528719317b4e4c78d3", 121),
)
HOOKS = {"node_modules/cpu-features": "0.0.4", "node_modules/ssh2": "1.11.0"}
DRIFT = {"node_modules/debug", "node_modules/escalade", "node_modules/ms", "node_modules/send/node_modules/ms"}
ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
ENV["GIT_OPTIONAL_LOCKS"] = "0"

def need(ok, message):
    if not ok:
        raise RuntimeError(message)

def sha(b):
    return hashlib.sha256(b).hexdigest()

def digest(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def blob(b):
    return hashlib.sha1(b"blob " + str(len(b)).encode() + b"\0" + b).hexdigest()

def safe(base, name):
    rel = PurePosixPath(name)
    need(rel.parts and not rel.is_absolute() and ".." not in rel.parts, "invalid artifact path")
    p = base
    need(p.is_dir() and not p.is_symlink(), "invalid evidence directory: " + str(p))
    for part in rel.parts:
        p = p / part
        need(not p.is_symlink(), "symlink in artifact path: " + str(p))
    need(p.is_file(), "missing artifact: " + str(p))
    return p

def historical():
    receipts = []
    for dirname, expected, count in PRIOR:
        base = ROOT / dirname
        raw = safe(base, "runtime-evidence.sha256").read_bytes()
        need(sha(raw) == expected, "manifest identity differs: " + dirname)
        entries = {}
        for line in raw.decode().splitlines():
            h, name = line.split("  ", 1)
            need(re.fullmatch(r"[a-f0-9]{64}", h) and name not in entries, "invalid manifest entry")
            entries[name] = h
        need(len(entries) == count, "artifact count differs: " + dirname)
        for name, h in entries.items():
            need(digest(safe(base, name)) == h, "artifact identity differs: " + dirname + "/" + name)
        receipts.append({"directory": dirname, "manifest": expected, "artifacts": count})
    return receipts

def git(*args, data=None, env=None, timeout=120):
    p = subprocess.run(["/usr/bin/git", "-C", str(REPO), *args], input=data, capture_output=True,
                       env=ENV if env is None else env, timeout=timeout)
    if p.returncode:
        raise RuntimeError("git " + args[0] + " failed: " + str(p.returncode) +
                           "; stderr SHA-256 " + sha(p.stderr))
    return p.stdout

def snapshot():
    index = Path(git("rev-parse", "--path-format=absolute", "--git-path", "index").decode().strip())
    return {"head": git("rev-parse", "HEAD").decode().strip(),
            "refs_sha256": sha(git("show-ref")),
            "status_sha256": sha(git("status", "--porcelain=v1", "-z", "--untracked-files=all")),
            "index_sha256": digest(index) if index.exists() else None}

def oom():
    return int(next(l.split()[1] for l in Path("/proc/vmstat").read_text().splitlines() if l.startswith("oom_kill ")))


ARCHIVE = "node-v24.23.0-linux-x64.tar.xz"
ARCHIVE_SHA = "2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369"
SOURCE_PINS = {
    "modernization/environment/node_toolchain.py": "a1dfa0ccb8b77318ea09b21eddf3fecf43b68c3a",
    "setup_ts.py": "91f9797bec15e63857fb8d7158b153501866a650",
    "setup.py": "2e53815abfaac08bc821365281c9b009195b4d8e",
    "dependencies/setup.txt": "83d27df4e575012da3eaa7bb7438cebb8b1190ee",
    "ts/webui/package.json": "7dc6d2c3f25f40cd59c716a99a04e78de7789093",
    "ts/webui/package-lock.json": "335c8351b4c8996883ee23db9a6c728c57b544e6",
}
need(ROOT.is_dir() and not ROOT.is_symlink(), "missing diagnostics root")
RUN = Path(tempfile.mkdtemp(prefix="milestone11-live-applicability-r1-", dir=ROOT))
SCRATCH = RUN / "scratch"
SCRATCH.mkdir()
E = RUN / "evidence"
E.mkdir()
(RUN / "driver.py").write_bytes(Path(__file__).read_bytes())
RESULT = {"head": PARENT, "status": "INCOMPLETE", "publication": "NOT_AUTHORIZED",
          "new_runtime_outcomes": 0, "commands": [], "stages": {}, "errors": []}
before = None
hist = None
oom_before = oom()
print("Evidence directory:", RUN, flush=True)
RETAINED = ROOT / "retained-artifacts" / "sha256"
retained_receipts = []
reference_files = {}
keep_scratch = os.environ.get("NNI_KEEP_SCRATCH") == "1"
free_before = shutil.disk_usage(ROOT).free

def write(name, value):
    (E / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

def reference(path, expected):
    need(path.is_file() and not path.is_symlink() and digest(path)==expected,"reference artifact differs")
    reference_files[path]=expected
    return path

def retain_archive(path, expected, kind, trust):
    # Only verified compressed archive bytes enter the shared store. Never
    # retain extracted executables, cache indexes, credentials or profiles.
    need(path.is_file() and not path.is_symlink() and path.is_relative_to(SCRATCH) and
         re.fullmatch(r"[a-f0-9]{64}",expected) and digest(path)==expected,"candidate archive differs")
    for directory in (ROOT/"retained-artifacts",RETAINED,RETAINED/expected):
        directory.mkdir(exist_ok=True)
        need(directory.is_dir() and not directory.is_symlink(),"unsafe retention directory")
    destination=RETAINED/expected/path.name
    if destination.exists() or destination.is_symlink():
        need(destination.is_file() and not destination.is_symlink() and digest(destination)==expected,"existing retained bytes differ")
        path.unlink()
    else:
        # Same filesystem; atomic move, not another full-size copy.
        path.rename(destination)
    need(digest(destination)==expected,"retained archive differs")
    receipt={"kind":kind,"trust":trust,"path":destination.relative_to(ROOT).as_posix(),
             "sha256":expected,"bytes":destination.stat().st_size,"candidate_executed":False}
    retained_receipts.append(receipt)
    return destination

def command(label, args, cwd, env, seconds=900, accepted=(0,)):
    out, err = E / (label + ".stdout"), E / (label + ".stderr")
    need(not out.exists() and not err.exists(), "duplicate command label")
    print("RUN", label, flush=True)
    with out.open("xb") as o, err.open("xb") as e:
        p = subprocess.Popen([str(x) for x in args], cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                             stdout=o, stderr=e, start_new_session=True)
        try:
            rc = p.wait(timeout=seconds)
        except subprocess.TimeoutExpired:
            os.killpg(p.pid, signal.SIGTERM)
            try:
                p.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(p.pid, signal.SIGKILL)
                p.wait()
            rc = 124
    RESULT["commands"].append({"label": label, "exit": rc, "allowed_exits": list(accepted),
                               "stdout_sha256": digest(out), "stderr_sha256": digest(err)})
    print("EXIT", label, rc, flush=True)
    need(rc in accepted, label + " failed (exit " + str(rc) + ")")
    return rc, out

def load(p):
    return json.loads(p.read_bytes())

def attempt(label, body):
    try:
        RESULT["stages"][label] = body()
    except Exception as exc:
        RESULT["stages"][label] = {"status": "BLOCKED", "error": str(exc)}
        print("BLOCKED", label, str(exc), flush=True)




PROBE = "'use strict';\nconst fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');\nconst crypto=require('node:crypto'),Module=require('node:module');\nconst stage=process.argv[2],lane=process.argv[3],temp=process.argv[4];\nprocess.env.NODE_PATH=stage;Module._initPaths();\nglobal.nniUnitTest=true;\nconst report={lane,status:'FAIL',checks:{},error:null};\nconst empty={waiting:0,reserved:{exchanges:0,azureBytes:0,kubeRequestBytes:0,kubeResponseBytes:0}};\nlet binding;\nasync function run(){\n require(path.join(stage,'common/globals/unittest.js'));\n const {managerTransportGate,createManagerKubernetesBinding}=require(path.join(stage,'common/httpKubernetesManagerBinding.js'));\n if(lane==='module-load'){\n   const k=require(path.join(stage,'training_service/kubernetes/kubernetesApiClient.js'));\n   const a=require(path.join(stage,'training_service/kubernetes/azureStorageClientUtils.js'));\n   assert.equal(typeof k.GeneralK8sClient,'function');\n   assert.equal(typeof a.OwnedAzureFiles,'function');\n   report.checks.manager_exports=true;\n }else if(lane==='kubernetes'){\n   const {GeneralK8sClient}=require(path.join(stage,'training_service/kubernetes/kubernetesApiClient.js'));\n   const {loadOwnedKubernetesConfig}=require(path.join(stage,'common/httpKubernetesConfigCandidate.js'));\n   const cfg=loadOwnedKubernetesConfig(process.env,require('node:os').homedir());\n   const cluster=cfg.getCurrentCluster();\n   assert.ok(cluster&&!cluster.skipTLSVerify);\n   const endpoint=new URL(cluster.server);\n   assert.equal(endpoint.protocol,'https:');\n   binding=createManagerKubernetesBinding('nni-live-readonly','trialId');\n   // Exact owned transport, actual API GET. No list bodies or endpoints are emitted.\n   const response=await binding.binding.send({method:'GET',path:'/apis/storage.k8s.io/v1/storageclasses',body:''});\n   assert.equal(response.statusCode,200);\n   assert.ok(Array.isArray(response.value.items));\n   report.checks.api_authenticated_read=true;\n   const supports=response.value.items.some(x=>typeof x.provisioner==='string'&&[/microk8s\\.io\\/hostpath/,/.*cephfs\\.csi\\.ceph\\.com/,/.*azure.*/,/\\befs\\b/].some(r=>r.test(x.provisioner)));\n   report.checks.supported_storage_class_present=supports;\n   const client=new GeneralK8sClient(binding.binding);\n   if(supports){\n     const result=await client.getStorageClass();\n     assert.ok(response.value.items.some(x=>x.metadata?.name===result));\n     report.checks.wrapper_storage_class_selection=true;\n   }\n   binding.close();\n   assert.deepEqual(binding.snapshot(),{active:0,closed:true});\n   report.checks.binding_closed=true;\n }else if(lane==='azure'){\n   const {OwnedAzureFiles}=require(path.join(stage,'training_service/kubernetes/azureStorageClientUtils.js'));\n   const account=process.env.NNI_LIVE_AZURE_ACCOUNT,share=process.env.NNI_LIVE_AZURE_SHARE,dir=process.env.NNI_LIVE_AZURE_DIRECTORY;\n   const key=process.env.NNI_LIVE_AZURE_KEY;\n   assert.match(account,/^[a-z0-9]{3,24}$/);\n   assert.match(share,/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/);\n   assert.match(dir,/^[a-zA-Z0-9_-]{1,64}$/);\n   assert.match(process.env.NNI_LIVE_AZURE_FIXTURE_SHA256,/^[a-f0-9]{64}$/);\n   const dst=path.join(temp,'download');fs.mkdirSync(dst);\n   const client=new OwnedAzureFiles(account,key,{environment:{},timeoutMs:45000});\n   // Only the explicitly designated pre-existing small fixture directory.\n   // Do not create a share or remote file, or delete anything remotely.\n   await client.downloadDirectory(share,dir,dst,0);\n   assert.deepEqual(fs.readdirSync(dst),['fixture.bin']);\n   const file=path.join(dst,'fixture.bin');\n   assert.ok(fs.statSync(file).isFile()&&fs.statSync(file).size<=1024*1024);\n   assert.equal(crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex'),process.env.NNI_LIVE_AZURE_FIXTURE_SHA256);\n   report.checks.fixture_download_verified=true;\n }else throw Error('unknown lane');\n assert.deepEqual(managerTransportGate.snapshot(),empty);\n report.checks.resource_gate_empty=true;\n report.status='PASS';\n}\nrun().catch(()=>{report.error='probe failed; raw provider output intentionally not retained';}).finally(()=>{\n if(binding){try{binding.close();}catch{}}\n // Sole report is fixed-schema and does not include credentials, resource IDs, endpoint or raw provider errors.\n fs.writeFileSync(path.join(temp,'report.json'),JSON.stringify(report));\n process.exitCode=report.status==='PASS'?0:1;\n});\n"

try:
    hist=historical()
    before=snapshot()
    write("historical-before.json",hist)
    write("repository-before.json",before)
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"accepted head unavailable")
    raw=ROOT/PRIOR[-1][0]
    prev=load(safe(raw,"evidence/summary.json"))
    need(blob(safe(raw,"driver.py").read_bytes())=="54ea681bbfcfc96ec5d523bd13efb748a6dfa4ca" and
         prev["head"]==PACKAGING_PARENT and prev["status"]=="COLLECTED_NOT_ACCEPTED" and
         prev["preservation"]=="PASS" and not prev["errors"],"R2 disposition differs")
    for label in ("default-release-and-policy","new-wheel-verified","wheel-build-install","installed-runtime"):
        need(prev["stages"][label]["status"]=="PASS","R2 acceptance differs: "+label)
    need(git("rev-parse",PARENT+"^").decode().strip()==PACKAGING_PARENT and
         git("rev-parse",PARENT+"^{tree}").decode().strip()=="1eabc365a5d440ea9a2e7e6496f776fc1b949901","published tree differs")
    identities=load(safe(raw,"evidence/candidate-identities.json"))
    need(len(identities)==7 and set(identities)==set(git("diff","--name-only",PACKAGING_PARENT,PARENT).decode().splitlines()),"publication scope differs")
    for path,row in identities.items():
        data=git("show",PARENT+":"+path)
        need(sha(data)==row["sha256"] and blob(data)==row["after_blob"] and
             data==safe(raw,"evidence/proposed-source/"+path).read_bytes(),"published source differs: "+path)
    write("accepted-ci-boundary.json",{"head":PARENT,"manager_run":52948466633,"core_run":52948466671,
         "manager_jobs":[163931879813,163931880174],"previous_remote_review":"PASS","new_ci_execution_credit":False})
    wheel=load(safe(raw,"evidence/release-wheel-identity.json"))
    whash="980c3705096c0edbd8182d981e125158e5177cd961365004d1f1c94eda650d5d"
    need(wheel["sha256"]==whash and wheel["test_only"] and wheel["members"]==11303 and wheel["bytes"]==77642129,"R2 wheel receipt differs")
    whl=reference(safe(ROOT,wheel["retained_archive"]),whash)
    need(whl.stat().st_size==77642129,"retained wheel size differs")
    need(shutil.disk_usage(ROOT).free>=2*1024**3,"less than 2 GiB free")
    import csv,io,platform,stat
    stage=SCRATCH/"nni_node"
    stage.mkdir()
    with zipfile.ZipFile(whl) as w:
        names=w.namelist()
        need(len(names)==len(set(names))==11303 and w.testzip() is None,"wheel integrity differs")
        records=[n for n in names if n.endswith(".dist-info/RECORD")]
        need(len(records)==1,"wheel RECORD missing")
        rows=list(csv.reader(io.StringIO(w.read(records[0]).decode())))
        need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD membership differs")
        count=0
        for n,h,size in rows:
            rel=PurePosixPath(n)
            need(not rel.is_absolute() and ".." not in rel.parts and "\\" not in n,"unsafe wheel member")
            if n==records[0]:
                need(not h and not size,"RECORD self entry differs")
                continue
            data=w.read(n)
            need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs")
            if rel.parts[0]=="nni_node":
                need(len(rel.parts)>1,"invalid node member")
                # Wheel packages are ordinary files; no extracted symlinks.
                mode=w.getinfo(n).external_attr>>16
                need(stat.S_IFMT(mode) in (0,stat.S_IFREG),"nonregular staged wheel file")
                q=stage.joinpath(*rel.parts[1:])
                q.parent.mkdir(parents=True,exist_ok=True)
                with q.open("xb") as f:
                    f.write(data)
                q.chmod(0o600|(mode&0o100))
                count+=1
    node=stage/"node"
    need(digest(node)=="33a44002e9325102d5c6b62ded489d780fa5de598991538bc3c83187718ce48f","signed Node differs")
    node.chmod(0o700)
    write("retained-wheel-reverification.json",{"sha256":whash,"members":len(names),"record":"PASS","node_files":count,"node_sha256":digest(node)})
    RESULT["stages"]["retained-wheel"]={"status":"PASS","sha256":whash,"record":"PASS"}
    # Inventory availability, not contents. Never read or print default
    # credentials, kubeconfig contexts, account names, mount source paths
    # or proxy URLs. No CLI calls to cloud accounts or clusters by default.
    tools={name:shutil.which(name) is not None for name in
           ("kubectl","kind","k3d","minikube","microk8s","docker","podman","az","helm","mount.nfs","rpcinfo","openssl")}
    paths={"default_kubeconfig":(Path.home()/".kube/config").is_file(),
           "docker_socket":Path("/var/run/docker.sock").exists(),
           "azure_cli_profile_directory":(Path.home()/".azure").is_dir(),
           "incluster_serviceaccount":Path("/var/run/secrets/kubernetes.io/serviceaccount/token").is_file()}
    env_presence={k:bool(os.environ.get(k)) for k in ("KUBECONFIG","AZURE_STORAGE_ACCOUNT","AZURE_STORAGE_KEY","AZURE_STORAGE_CONNECTION_STRING",
                  "HTTP_PROXY","HTTPS_PROXY","NO_PROXY","http_proxy","https_proxy","no_proxy",
                  "NNI_LIVE_KUBE_CONFIG","NNI_LIVE_AZURE_ACCOUNT","NNI_LIVE_AZURE_SHARE","NNI_LIVE_AZURE_DIRECTORY",
                  "NNI_LIVE_AZURE_KEY","NNI_LIVE_AZURE_FIXTURE_SHA256")}
    fs_types=set()
    for line in Path("/proc/self/mountinfo").read_text().splitlines():
        if " - " in line:
            fs_types.add(line.split(" - ",1)[1].split()[0])
    inventory={"platform":sys.platform,"architecture":platform.machine(),"wsl":"microsoft" in platform.release().lower(),
         "tool_present":tools,"path_present":paths,"environment_variable_present":env_presence,
         "existing_nfs_mount":bool(fs_types&{"nfs","nfs4"}),"existing_smb_mount":bool(fs_types&{"cifs","smb3"}),
         "no_credentials_or_endpoint_values_recorded":True}
    write("live-prerequisites.json",inventory)
    RESULT["stages"]["local-prerequisites"]={"status":"PASS","inventory_only":True}
    probe=SCRATCH/"probe.cjs"
    probe.write_text(PROBE)
    (E/"live-readonly-probe.cjs").write_text(PROBE)
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "NODE_PATH":str(stage)}
    # Local module loading stays in a network-unshared namespace.
    bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
    need(bwrap,"bubblewrap missing")
    base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
    for q in ("/bin","/lib","/lib64","/sbin"):
        if Path(q).exists():
            base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
    base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
           "--ro-bind",str(stage),"/stage","--ro-bind",str(probe),"/probe.cjs",
           "--setenv","HOME","/home/runner","--setenv","PATH","/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
    local=SCRATCH/"module-load"
    local.mkdir()
    command("verified-wheel-module-load",base+["--bind",str(local),"/result","--chdir","/tmp",
            "/stage/node","/probe.cjs","/stage","module-load","/result"],SCRATCH,env,seconds=60)
    result=load(local/"report.json")
    need(result=={"lane":"module-load","status":"PASS","checks":{"manager_exports":True,"resource_gate_empty":True},"error":None},"module load receipt differs")
    write("module-load.json",result)
    RESULT["stages"]["wheel-module-load"]={"status":"PASS","network_isolated":True}
    def live(lane,config,keys,limit):
        # Raw stdout/stderr can contain credential/provider diagnostics.
        # Discard both; only validate and retain a strictly allowlisted
        # boolean report from the probe. No secret values in argv or ZIP.
        temp=SCRATCH/lane
        temp.mkdir()
        proc=subprocess.Popen([str(node),str(probe),str(stage),lane,str(temp)],cwd=temp,
             env=dict(env,**config),stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True)
        try:
            rc=proc.wait(timeout=limit)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid,signal.SIGKILL)
            proc.wait()
            rc=124
        if not (temp/"report.json").is_file():
            report={"lane":lane,"status":"FAIL","checks":{},"error":"no sanitized result; provider output suppressed"}
        else:
            report=load(temp/"report.json")
        need(set(report)=={"lane","status","checks","error"} and report["lane"]==lane and
             report["status"] in ("PASS","FAIL") and set(report["checks"])<=set(keys) and
             all(type(v) is bool for v in report["checks"].values()) and
             report["error"] in (None,"probe failed; raw provider output intentionally not retained","no sanitized result; provider output suppressed"),"unsafe live report")
        write(lane+"-readonly.json",report)
        return {"status":"PASS" if rc==0 and report["status"]=="PASS" else "BLOCKED","exit":rc,
                "checks":report["checks"],"scope":"read-only explicit disposable service"}
    # Opt-in requires a dedicated test resource. No implicit default
    # KUBECONFIG, Azure CLI account, or ambient credentials are used.
    approved=os.environ.get("NNI_APPROVE_LIVE_READONLY")=="1"
    if approved and os.environ.get("NNI_LIVE_KUBE_CONFIG"):
        cfg=Path(os.environ["NNI_LIVE_KUBE_CONFIG"]).expanduser()
        need(cfg.is_absolute() and cfg.is_file() and not cfg.is_symlink() and cfg.stat().st_mode&0o077==0,
             "dedicated kubeconfig must be an absolute private regular file")
        # Require explicit single config. No host proxy env or cloud CLI
        # profile is inherited; user-supplied exec credentials are not
        # qualified by this lane.
        need(":" not in str(cfg),"single dedicated kubeconfig required")
        RESULT["stages"]["kubernetes-readonly"]=live("kubernetes",{"KUBECONFIG":str(cfg)},
             ("api_authenticated_read","supported_storage_class_present","wrapper_storage_class_selection","binding_closed","resource_gate_empty"),240)
    else:
        RESULT["stages"]["kubernetes-readonly"]={"status":"NOT_RUN","reason":"explicit dedicated test kubeconfig and approval required"}
    azkeys=("NNI_LIVE_AZURE_ACCOUNT","NNI_LIVE_AZURE_SHARE","NNI_LIVE_AZURE_DIRECTORY","NNI_LIVE_AZURE_KEY","NNI_LIVE_AZURE_FIXTURE_SHA256")
    if approved and all(os.environ.get(k) for k in azkeys):
        RESULT["stages"]["azure-readonly"]=live("azure",{k:os.environ[k] for k in azkeys},
              ("fixture_download_verified","resource_gate_empty"),180)
    else:
        RESULT["stages"]["azure-readonly"]={"status":"NOT_RUN","reason":"explicit dedicated test share, small fixture and approval required"}
    RESULT["stages"]["remaining-live"]={k:"OPEN" for k in ("kubernetes_crd_create_status_delete_and_rbac","training_service_lifecycle",
       "azure_create_upload_etag_cleanup","oidc_real_provider","exec_real_provider","nfs_mount_io","registry_pull_and_secret","real_proxy")}
    RESULT["limits"]=["Inventory and exact retained wheel verification only unless explicit read-only opt-in is supplied.",
       "Optional Kubernetes and Azure lanes use real compiled manager adapters, but read-only access is not live mutation/lifecycle/cleanup qualification.",
       "No resource creation, deletion, cloud provisioning, credential logging, host account discovery or production service access authorized.",
       "Azure opt-in requires a dedicated existing directory containing only a small fixture.bin; it is not an arbitrary production directory.",
       "No new builds, application changes or final live-service acceptance."]
    RESULT["status"]="COLLECTED_NOT_ACCEPTED"
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:", str(exc), flush=True)
finally:
    try:
        after_hist = historical()
        after_repo = snapshot()
        write("historical-after.json", after_hist)
        write("repository-after.json", after_repo)
        need(hist is not None and after_hist == hist and isinstance(before,dict) and after_repo == before,
             "preservation differs")
        need(oom() == oom_before, "OOM counter changed")
        for p,h in reference_files.items():
            need(p.is_file() and not p.is_symlink() and digest(p)==h,"reference file changed: "+p.name)
        for row in retained_receipts:
            p=safe(ROOT,row["path"])
            need(p.stat().st_size==row["bytes"] and digest(p)==row["sha256"],"retained candidate changed")
        RESULT["preservation"] = "PASS"
    except Exception as exc:
        RESULT["preservation"] = "FAIL"
        RESULT["errors"].append(str(exc))
        RESULT["status"] = "INCOMPLETE"
    RESULT["oom_before"], RESULT["oom_after"] = oom_before, oom()
    RESULT.setdefault("limits", ["Incomplete candidate exploration; blocked stages are not accepted.",
                        "No candidate code, build, wheel install, lifecycle or live services executed."])
    RESULT["limits"].append("No merge, release, publication or security waiver.")
    write("storage-retention.json",{"policy_version":1,"free_bytes_at_start":free_before,
          "free_bytes_before_cleanup":shutil.disk_usage(ROOT).free,"reference_files":[
              {"path":p.relative_to(ROOT).as_posix(),"sha256":h} for p,h in sorted(reference_files.items())],
          "retained_candidates":retained_receipts,
          "cleanup_planned":RESULT["preservation"]=="PASS" and not keep_scratch,
          "cleanup_scope":"only this run scratch after raw evidence and ZIP verification",
          "keep_scratch_override":keep_scratch,"older_runs_deleted":False})
    RESULT["storage_policy"]="EVIDENCE_FIRST_RETENTION_V1"
    write("summary.json", RESULT)
    complete = RESULT["status"] == "COLLECTED_NOT_ACCEPTED"
    (RUN / "test-exits.tsv").write_text("controller\t" + ("0" if complete else "1") + "\n")
    members = [RUN / "driver.py", RUN / "test-exits.tsv", *sorted(p for p in E.rglob("*") if p.is_file())]
    manifest = RUN / "runtime-evidence.sha256"
    manifest.write_text("".join(digest(p) + "  " + p.relative_to(RUN).as_posix() + "\n" for p in members))
    members.append(manifest)
    archive = RUN.with_suffix(".zip")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as z:
        for p in members:
            z.write(p, p.relative_to(RUN).as_posix())
    with zipfile.ZipFile(archive) as z:
        need(set(z.namelist()) == {p.relative_to(RUN).as_posix() for p in members}, "archive membership differs")
        for p in members:
            with z.open(p.relative_to(RUN).as_posix()) as f:
                need(hashlib.file_digest(f, "sha256").hexdigest() == digest(p), "archive integrity differs")
    # Finalize the evidence before deleting anything. Never touch prior runs
    # or the retained store. A failed evidence check or interruption leaves
    # scratch in place for investigation. The post-finalization receipt is
    # explicitly separate from the sealed evidence archive.
    with zipfile.ZipFile(archive) as z:
        need(z.testzip() is None,"archive CRC verification failed")
    cleanup={"status":"RETAINED","reason":"explicit debug retention or preservation failure",
             "free_bytes_before":shutil.disk_usage(ROOT).free}
    if RESULT["preservation"]=="PASS" and not keep_scratch:
        try:
            need(SCRATCH.parent==RUN and SCRATCH.name=="scratch" and SCRATCH.is_dir() and
                 not SCRATCH.is_symlink() and not RUN.is_symlink(),"unsafe cleanup target")
            shutil.rmtree(SCRATCH)
            need(not SCRATCH.exists(),"scratch cleanup incomplete")
            cleanup={"status":"DELETED","scope":"this run scratch only","free_bytes_before":cleanup["free_bytes_before"]}
        except Exception as exc:
            cleanup={"status":"FAILED","reason":str(exc),"free_bytes_before":cleanup["free_bytes_before"]}
    cleanup["free_bytes_after"]=shutil.disk_usage(ROOT).free
    cleanup["free_bytes_change"]=cleanup["free_bytes_after"]-cleanup["free_bytes_before"]
    (RUN/"storage-cleanup.json").write_text(json.dumps(cleanup,indent=2)+"\n")
    print("STORAGE",json.dumps(cleanup),flush=True)
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete and cleanup["status"]!="FAILED" else 1)
