#!/usr/bin/env python3
"""Milestone 9 R5: qualify signed replacement Node on accepted CI source and prepare exact pin update.
Explicit trusted keyring required; no fallback to old Node, no publication or release waiver.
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
PARENT = "4e6977804ee4beb1669afb010b1711b2a941950d"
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
RUN = Path(tempfile.mkdtemp(prefix="milestone9-signed-node-r5-", dir=ROOT))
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


try:
    hist=historical()
    write("historical-before.json",hist)
    before=snapshot()
    write("repository-before.json",before)
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"published parent unavailable")
    r3=ROOT/PRIOR[-2][0]
    r4=ROOT/PRIOR[-1][0]
    r3s=load(safe(r3,"evidence/summary.json"))
    r4s=load(safe(r4,"evidence/summary.json"))
    need(blob(safe(r3,"driver.py").read_bytes())=="0614e912efcbd939441a17c13cb8da54f52925a4" and
         r3s["head"]==APP_HEAD and r3s["preservation"]=="PASS" and not r3s["errors"],"R3 disposition differs")
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","locked-build-ts","new-wheel-verified","wheel-build-install","installed-runtime"):
        need(r3s["stages"][label]["status"]=="PASS","R3 mandatory stage differs: "+label)
    need(blob(safe(r4,"driver.py").read_bytes())=="bbdb3b042a3898d70bd3790af5acbd9f64d497ab" and
         r4s["candidate"]==r4s["remote_after"]==ADOPTION_HEAD and r4s["publication"]=="PUBLISHED_FOR_CI" and
         r4s["preservation"]=="PASS" and not r4s["errors"],"R4 publication differs")
    need(r4s["stages"]["cold-source-controlled-prepare"]["status"]=="PASS","R4 cold qualification differs")
    need(git("rev-parse",PARENT+"^").decode().strip()==ADOPTION_HEAD and
         git("diff","--name-only",ADOPTION_HEAD,PARENT).decode().splitlines()==[".github/workflows/modernization-manager.yml"],"CI correction scope differs")
    identities=load(safe(r4,"evidence/candidate-identities.json"))
    need(len(identities)==12,"R4 source coverage differs")
    for path,row in identities.items():
        raw=git("show",ADOPTION_HEAD+":"+path)
        need(sha(raw)==row["sha256"] and blob(raw)==row["blob"],"R4 source differs: "+path)
        if path!=".github/workflows/modernization-manager.yml":
            need(git("show",PARENT+":"+path)==raw,"accepted CI source differs: "+path)
    need(blob(git("show",PARENT+":.github/workflows/modernization-manager.yml"))=="98b7937844da837c062736969c0a1638ee60e2b1","corrected workflow differs")
    write("accepted-ci-boundary.json",{"head":PARENT,"manager_run":52936130877,"core_run":52936130875,
          "manager_jobs":[163890633574,163890633854],"previous_remote_review":"PASS","new_ci_execution_credit":False})
    r2=ROOT/PRIOR[-3][0]
    prev=load(safe(r2,"evidence/summary.json"))
    need(blob(safe(r2,"driver.py").read_bytes())=="5ca5f03ce3dfcff427267facec27ec958a37b88f" and
         prev["head"]==APP_HEAD and prev["preservation"]=="PASS" and not prev["errors"] and
         prev["stages"]["independent-bootstrap"]["status"]=="PASS" and
         prev["stages"]["direct-arborist-audit"]["status"]=="PASS" and
         prev["stages"]["direct-arborist-audit"]["reports"]==8,"R2 disposition differs")
    prior_eq=load(safe(r2,"evidence/bootstrap-tree-equivalence.json"))
    need(prior_eq["direct_entries"]==prior_eq["control_entries"]==2868 and
         prior_eq["direct_sha256"]==prior_eq["control_sha256"]=="3248a1c86a75e16d3f5742479345f41084a08b451659a91a5ef8dd05c84dfedc" and
         prior_eq["difference_count"]==0 and prior_eq["differences"]==[],"R2 bootstrap identity differs")
    prior_comparisons=load(safe(r2,"evidence/direct-audit-comparison.json"))
    need(len(prior_comparisons)==8 and all(x["equal"] and x["direct"]==x["npm"] for x in prior_comparisons.values()),"R2 audit parity differs")
    need(prior_comparisons["baseline-production"]["direct"]["counts"]["total"]==20 and
         prior_comparisons["baseline-full"]["direct"]["counts"]["total"]==67,"R2 positive baseline differs")
    write("accepted-r2-toolchain.json",{"origin":r2.name,"bootstrap":prior_eq,"comparisons":prior_comparisons,"new_execution_credit":False})
    browser=ROOT/PRIOR[-5][0]
    pub=ROOT/PRIOR[-6][0]
    r14=ROOT/PRIOR[-7][0]
    need(blob(safe(browser,"driver.py").read_bytes())=="823053f4ded19ab8b62e00223a2a6effc6b137e3","browser driver differs")
    bs=load(safe(browser,"evidence/summary.json"))
    need(bs["head"]==APP_HEAD and bs["status"]=="COLLECTED_NOT_ACCEPTED" and bs["preservation"]=="PASS" and
         not bs["errors"] and bs["stages"]["windows-browser-dom"]["status"]=="PASS" and
         bs["stages"]["windows-browser-dom"]["routes"]==["/oview","/detail","/experiment"] and
         bs["stages"]["installed-hpo"]["metrics"]==[14,15,24,25,34,35] and
         bs["stages"]["installed-hpo"]["shutdown"],"browser receipt differs")
    ps=load(safe(pub,"evidence/summary.json"))
    need(ps["publication"]=="PUBLISHED_FOR_CI" and ps["candidate"]==ps["remote_after"]==APP_HEAD and
         ps["preservation"]=="PASS" and len(ps["paths"])==10,"publication receipt differs")
    for path,row in ps["paths"].items():
        raw=git("show",PARENT+":"+path)
        need(sha(raw)==row["sha256"] and blob(raw)==row["blob"],"published source differs: "+path)
    need(blob(safe(r14,"driver.py").read_bytes())=="6ae389e24bd5fc12c402d14c6029f4d6041d1388","R14 driver differs")
    rs=load(safe(r14,"evidence/summary.json"))
    need(rs["stages"]["wheel-build-install"]["status"]=="PASS" and rs["stages"]["installed-runtime"]["status"]=="PASS","R14 disposition differs")
    write("accepted-application-boundary.json",{"head":PARENT,"browser":bs["stages"]["windows-browser-dom"],
          "HPO":bs["stages"]["installed-hpo"],"new_execution_credit":False,
          "manager_ci_run":52921578503,"core_ci_run":52921578633,"CI_review":"previously independently verified; not fetched by this driver"})

    runner=SCRATCH/"runner"
    runner.mkdir()
    installed=runner/"installed-python"
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","PIP_CONFIG_FILE":"/dev/null","PIP_NO_INDEX":"1",
         "PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    prior=ROOT/"milestone7-integrated-wheel-browser-r3-4yccpjx6"
    m8r13dir=ROOT/"milestone8-release-packaging-r13-677tatgb"
    accepted_trees={"manager-full":[527,20015,"875ddea73a00576f21eb005e72bdbc00acbf11e143f9504e913a74dba1c8cea9"],
                    "manager-production":[193,11361,"8c179e59c62090df6993f8f8843efa53ce553c2a2a79db196bfb24696d7468b2"],
                    "webui-full":[1356,70353,"6de331f06a3c12948d4b5a18c24d37fac6a7b5175714f4b6cd8d24e288ff4716"]}
    need(load(safe(r14,"evidence/release-tree-pins.json"))==accepted_trees,"R14 release tree identities differ")
    mgr={n:git("show",PARENT+":"+MANAGER+n) for n in PINS}
    web={n:git("show",PARENT+":ts/webui/"+n) for n in PINS}
    for graph,files in (("manager",mgr),("webui",web)):
        for n,raw in files.items():
            path=(MANAGER if graph=="manager" else "ts/webui/")+n
            need(sha(raw)==ps["paths"][path]["sha256"],"published graph differs")
    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self,*args,**kwargs):
            raise RuntimeError("unexpected redirect")
    opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),NoRedirect())
    def fetch(url,limit):
        with opener.open(url,timeout=60) as response:
            need(response.geturl()==url and response.status==200,"unexpected HTTPS response")
            data=response.read(limit+1)
        need(len(data)<=limit,"response exceeds limit")
        return data

    # A maintainer-provided keyring is the sole trust anchor for a replacement
    # Node release. No automatic import or trust-on-first-use. With no keyring,
    # exercise the already accepted binary, not a purported signed upgrade.
    key=os.environ.get("NNI_TRUSTED_NODE_RELEASE_KEYRING")
    need(key,"NNI_TRUSTED_NODE_RELEASE_KEYRING must point to an explicitly trusted release keyring; no unsigned fallback")
    def signed_node():
        releases=json.loads(fetch("https://nodejs.org/dist/index.json",16*1024*1024))
        rows=[x for x in releases if re.fullmatch(r"v24\.\d+\.\d+",x["version"]) and "linux-x64" in x.get("files",[])]
        need(rows,"no stable Node24 Linux x64 releases")
        latest=max(rows,key=lambda x:tuple(map(int,x["version"][1:].split("."))))
        v=latest["version"]
        url="https://nodejs.org/dist/"+v+"/"
        sums=fetch(url+"SHASUMS256.txt",1024*1024)
        sig=fetch(url+"SHASUMS256.txt.sig",1024*1024)
        (E/"node24-latest-checksums.txt").write_bytes(sums)
        (E/"node24-latest-checksums.sig").write_bytes(sig)
        filename="node-"+v+"-linux-x64.tar.xz"
        hits=[line.split()[0] for line in sums.decode().splitlines() if line.split()[-1:]==[filename]]
        need(len(hits)==1 and re.fullmatch(r"[a-f0-9]{64}",hits[0]),"Node checksum entry differs")
        result={"status":"COLLECTED","latest":latest,"archive_sha256":hits[0],"checksum_signature_verified":False,
                "signature_status":"BLOCKED_NO_TRUSTED_KEYRING","archive_verified":False}
        write("node24-release-candidate.json",result)
        if not key:
            return result
        keyfile=Path(key).expanduser().resolve(strict=True)
        need(keyfile.is_file() and keyfile.stat().st_size<=16*1024*1024,"trusted release keyring invalid")
        private=SCRATCH/"gpg-home"
        private.mkdir(mode=0o700)
        keycopy=private/("trusted-release.kbx" if keyfile.suffix==".kbx" else "trusted-release.gpg")
        shutil.copyfile(keyfile,keycopy)
        write("trusted-release-keyring-identity.json",{"sha256":digest(keycopy),"trust_source":"explicit maintainer-provided keyring"})
        _,verification=command("node-release-signature",["/usr/bin/gpgv","--homedir",private,"--keyring",keycopy,
                "--status-fd","1",E/"node24-latest-checksums.sig",E/"node24-latest-checksums.txt"],SCRATCH,env,seconds=45)
        statuses=verification.read_text().splitlines()
        valid=[x.split() for x in statuses if x.startswith("[GNUPG:] VALIDSIG ")]
        need(len(valid)==1 and re.fullmatch(r"[A-F0-9]{40,64}",valid[0][2]) and
             not any(x.startswith(("[GNUPG:] BADSIG ","[GNUPG:] ERRSIG ","[GNUPG:] EXPKEYSIG ","[GNUPG:] REVKEYSIG ","[GNUPG:] EXPSIG ")) for x in statuses),
             "signature receipt missing or invalid")
        need(digest(keyfile)==digest(keycopy),"trusted release keyring changed during verification")
        primary=valid[0][11] if len(valid[0])>11 else valid[0][2]
        need(re.fullmatch(r"[A-F0-9]{40,64}",primary),"primary signing fingerprint differs")
        data=fetch(url+filename,128*1024*1024)
        need(sha(data)==hits[0],"signed archive SHA256 differs")
        archive=SCRATCH/filename
        archive.write_bytes(data)
        archive=retain_archive(archive,hits[0],"signed-node-release","explicit maintainer keyring, valid detached signature and signed SHA256")
        result.update(signature_status="PASS",checksum_signature_verified=True,archive_verified=True,
                      signing_fingerprint=valid[0][2],primary_fingerprint=primary,keyring_sha256=digest(keycopy),
                      retained_archive=archive.relative_to(ROOT).as_posix(),archive_bytes=len(data))
        write("node24-release-candidate.json",result)
        return result
    attempt("node24-release-metadata",signed_node)
    signed=RESULT["stages"]["node24-release-metadata"]
    need(signed.get("checksum_signature_verified") and signed.get("archive_verified"),"signed Node qualification failed; no fallback")
    node_version=signed["latest"]["version"]
    need(tuple(map(int,node_version[1:].split(".")))>(24,23,0),"signed release does not supersede qualification Node")
    node_archive=reference(safe(ROOT,signed["retained_archive"]),signed["archive_sha256"])
    import platform
    need(sys.platform=="linux" and platform.machine()=="x86_64","Linux x86_64 required")
    glibc=re.fullmatch(r"glibc (\d+)\.(\d+)",os.confstr("CS_GNU_LIBC_VERSION") or "")
    need(glibc and tuple(map(int,glibc.groups()))>=(2,28),"unsupported glibc")
    kernel=re.match(r"(\d+)\.(\d+)",platform.release())
    need(kernel and tuple(map(int,kernel.groups()))>=(4,18),"unsupported kernel")
    # Only the Node binary and its ordinary headers are extracted. Neither
    # the bundled npm/npx CLI nor its packages are installed or executed.
    node_root=SCRATCH/"node-minimal"
    node_root.mkdir()
    rootname="node-"+node_version+"-linux-x64"
    inventory=[]
    with tarfile.open(node_archive,"r:xz") as t:
        members=t.getmembers()
        need(len(members)<=100000 and sum(m.size for m in members)<=512*1024*1024,"Node archive bounds exceeded")
        seen=set()
        for m in members:
            q=PurePosixPath(m.name)
            need(q.parts and q.parts[0]==rootname and not q.is_absolute() and ".." not in q.parts and
                 "\\" not in m.name and m.name not in seen,"invalid Node archive path")
            seen.add(m.name)
            rel=PurePosixPath(*q.parts[1:])
            if rel.as_posix()!="bin/node" and not (len(rel.parts)>=2 and rel.parts[:2]==("include","node")):
                continue
            need(m.isfile() or m.isdir(),"nonregular Node subset member")
            target=node_root/rel
            if m.isdir():
                target.mkdir(parents=True,exist_ok=True)
            else:
                target.parent.mkdir(parents=True,exist_ok=True)
                with t.extractfile(m) as source,target.open("xb") as dest:
                    shutil.copyfileobj(source,dest)
                target.chmod(0o700 if rel.as_posix()=="bin/node" else 0o600)
                inventory.append({"path":rel.as_posix(),"bytes":target.stat().st_size,"sha256":digest(target)})
    node=node_root/"bin/node"
    need(node.is_file() and (node_root/"include/node/node.h").is_file() and
         (node_root/"include/node/common.gypi").is_file() and not (node_root/"lib").exists(),"minimal Node subset incomplete")
    write("minimal-node-inventory.json",{"version":node_version,"archive_sha256":digest(node_archive),
          "signed_replacement":bool(key),"files":sorted(inventory,key=lambda x:x["path"]),"bundled_npm_extracted":False})
    RESULT["stages"]["minimal-node"]={"status":"PASS","version":node_version,"node_sha256":digest(node),
          "signed_replacement":bool(key),"bundled_npm_present":False}
    RESULT["stages"]["prior-standalone-npm-investigation"]={k:prev["stages"][k] for k in ("bundled-toolchain-audit","npm-major11","npm-latest")}
    def verify_build_receipts(log,err,trees):
        # A command echo contains the JS probe's string literal. Only a
        # complete output line can establish that the probe actually ran.
        lines=log.splitlines()
        expected=["LOCKED_RELEASE_TREE PASS "+label+" "+" ".join(map(str,trees[label]))
                  for label in ("manager-full","manager-production","webui-full")]
        observed=[line for line in lines if line.startswith("LOCKED_RELEASE_TREE PASS ")]
        need(observed==expected,"release tree receipt differs")
        native=["LOCKED_RELEASE_NATIVE PASS "+target+" "+pkg
                for target in ("nni_manager",".locked-production") for pkg in ("cpu-features","ssh2")]
        need([line for line in lines if line.startswith("LOCKED_RELEASE_NATIVE PASS ")]==native,"release native receipts differ")
        for marker,count in (("LOCKED_RELEASE_COMPILER PASS",2),("LOCKED_RELEASE_NATIVE_LOAD PASS",2),
                             ("LOCKED_RELEASE_SASS PASS",1),("Compiled successfully.",1),
                             ("LOCKED_RELEASE_BUILD_TS PASS",1),("LOCKED_INSTALLER_REIFY PASS",3),
                             ("POST_REIFY_TREE_TRANSITION PASS",3)):
            need(lines.count(marker)==count,"release marker count differs: "+marker)
        need("FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE" not in err and "FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE" not in log,"forbidden npm fallback")
        need(err.count("gyp info using node-gyp@13.2.0")==4 and err.count("gyp info ok")==4,"native tool completion receipts differ")
        return {"trees":observed,"native":native,"compiler":2,"native_load":2,"sass":1,"build_ts":1}
    def installed_runtime():
        need(RESULT["stages"].get("wheel-build-install",{}).get("status")=="PASS","installed wheel unavailable")
        # Exact accepted six-trial HPO test, extended solely with installed
        # provenance and browser observation while the actual manager is alive.
        hp="ts/nni_manager/test/integration/httpMigration/hpo-smoke.py"
        raw=git("show",PARENT+":"+hp)
        need(blob(raw)=="761248eea4c5324512e28246cefe2a22ee102300","HPO smoke identity differs")
        text=raw.decode()
        marker="from nni.experiment import Experiment\n"
        need(text.count(marker)==1,"HPO import context differs")
        text=text.replace(marker,marker+"""
import nni, nni_node, sysconfig, os
site=Path(sysconfig.get_path('purelib')).resolve()
assert Path(nni.__file__).resolve().is_relative_to(site)
assert Path(nni_node.__file__).resolve().is_relative_to(site)
assert not Path('/source').exists()
assert (Path(nni_node.__file__).parent/'static/index.html').is_file()
from nni.runtime.config import get_config_directory, get_config_file, get_builtin_config_file
assert get_config_directory()==Path('/results/config')
config=get_config_file('training_services.json')
assert config.read_bytes()==get_builtin_config_file('training_services.json').read_bytes()
assert not Path('/venv/nni').exists()
print('WRITABLE_CONFIG_READONLY_VENV PASS',flush=True)
assert {name for _,name in socket.if_nameindex()}=={'lo'}
with socket.socket() as test_socket: test_socket.bind(('127.0.0.1',0))
print('INSTALLED_PROVENANCE PASS', flush=True)
""")
        marker="                      'final_metrics': sorted(row.value for row in exported)}))\n"
        need(text.count(marker)==1,"HPO metrics context differs")
        text=text.replace(marker,marker+"""
    # Real manager routes, not a synthetic HTTP fixture.
    import urllib.request
    from html.parser import HTMLParser
    from urllib.parse import urljoin
    class Assets(HTMLParser):
        def __init__(self):
            super().__init__()
            self.urls=[]
        def handle_starttag(self,tag,attrs):
            d=dict(attrs)
            if tag=='script' and 'src' in d: self.urls.append(d['src'])
            if tag=='link' and d.get('rel')=='stylesheet': self.urls.append(d['href'])
    for route in ('/oview','/detail','/experiment'):
        url='http://127.0.0.1:'+str(port)+route
        with urllib.request.urlopen(url,timeout=15) as response:
            html=response.read().decode()
            assert response.status==200 and 'id="root"' in html
        parser=Assets()
        parser.feed(html)
        assert parser.urls
        for asset in parser.urls:
            assert asset.startswith('./')
            with urllib.request.urlopen(urljoin(url,asset),timeout=15) as response:
                content=response.read()
                relative=asset[2:]
                assert '..' not in Path(relative).parts
                expected=(Path(nni_node.__file__).parent/'static'/relative).read_bytes()
                assert response.status==200 and content==expected and content
                assert 'text/html' not in response.headers.get('Content-Type','').lower()
    print('INSTALLED_STATIC_ROUTES PASS',flush=True)
    browser=os.environ.get('NNI_BROWSER')
    result={'status':'BLOCKED','reason':'no supported local Chromium/Chrome executable'}
    if browser:
        try:
            from html.parser import HTMLParser
            class Visible(HTMLParser):
                def __init__(self):
                    super().__init__(); self.skip=0; self.text=[]
                def handle_starttag(self,tag,attrs):
                    if tag in ('script','style'): self.skip+=1
                def handle_endtag(self,tag):
                    if tag in ('script','style') and self.skip: self.skip-=1
                def handle_data(self,data):
                    if not self.skip: self.text.append(data)
            observations=[]
            for route,expected in (('/oview','http-migration-final-hpo'),('/detail','SUCCEEDED'),('/experiment','All experiments')):
                profile=str(root/('browser-'+route[1:]))
                proc=subprocess.run([browser,'--headless','--disable-background-networking','--disable-dev-shm-usage',
                    '--no-first-run','--no-default-browser-check','--user-data-dir='+profile,
                    '--virtual-time-budget=20000','--dump-dom','http://127.0.0.1:'+str(port)+route],
                    capture_output=True,text=True,timeout=90)
                (root/('browser-'+route[1:]+'.html')).write_text(proc.stdout)
                (root/('browser-'+route[1:]+'.stderr')).write_text(proc.stderr)
                visible=Visible(); visible.feed(proc.stdout)
                content=' '.join(visible.text)
                assert proc.returncode==0 and expected in content,(route,proc.returncode,expected)
                observations.append({'route':route,'expected_visible_text':expected,'exit':proc.returncode})
            result={'status':'PASS','observations':observations}
        except Exception as exc:
            result={'status':'FAIL','reason':str(exc)}
    (root/'browser-result.json').write_text(json.dumps(result,indent=2))
    print('BROWSER_RESULT '+json.dumps(result),flush=True)
""")
        script=runner/"installed-hpo.py"
        script.write_text(text)
        compile(text,str(script),"exec")
        (E/"installed-hpo.py").write_text(text)
        resultdir=runner/"runtime-results"
        resultdir.mkdir()
        (resultdir/"home").mkdir()
        (resultdir/"config").mkdir()
        # The installed SDK supports NNI_CONFIG_DIR. Keep the venv read-only;
        # use writable private runtime directories and synthetic local identity.
        (resultdir/"hosts").write_text("127.0.0.1 localhost\n::1 localhost ip6-localhost\n")
        (resultdir/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
        (resultdir/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
        (resultdir/"nsswitch.conf").write_text("hosts: files\npasswd: files\ngroup: files\n")
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                base+=(["--symlink",os.readlink(p),p] if Path(p).is_symlink() else ["--ro-bind",p,p])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--bind",str(resultdir),"/results","--ro-bind",str(installed),"/venv",
               "--bind",str(resultdir/"home"),"/home/runner","--dir","/etc",
               "--ro-bind",str(resultdir/"hosts"),"/etc/hosts",
               "--ro-bind",str(resultdir/"passwd"),"/etc/passwd",
               "--ro-bind",str(resultdir/"group"),"/etc/group",
               "--ro-bind",str(resultdir/"nsswitch.conf"),"/etc/nsswitch.conf",
               "--setenv","NNI_CONFIG_DIR","/results/config",
               "--ro-bind",str(script),"/test.py","--chdir","/results",
               "--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
               "--setenv","PATH","/venv/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
               "--setenv","PYTHONDONTWRITEBYTECODE","1"]
        # Chrome's own sandbox is never disabled. A missing executable or
        # unavailable nested sandbox is an explicit browser blocker.
        # Already accepted Windows-host browser smoke; no repeated browser credit.
        # Retain diagnostic output even when runtime fails; do not hide failure.
        rc,_=command("installed-hpo-browser",base+["/venv/bin/python","/test.py","/results/hpo"],resultdir,env,seconds=900,accepted=tuple(range(256)))
        for p in (resultdir/"hpo").glob("browser-*"):
            if p.is_file() and p.stat().st_size<=4*1024*1024:
                shutil.copyfile(p,E/p.name)
        need(rc==0,"installed-hpo-browser failed (exit "+str(rc)+")")
        log=(E/"installed-hpo-browser.stdout").read_text()
        need("INSTALLED_PROVENANCE PASS" in log and "WRITABLE_CONFIG_READONLY_VENV PASS" in log and "INSTALLED_STATIC_ROUTES PASS" in log and
             '"final_metrics": [14, 15, 24, 25, 34, 35]' in log,"installed HPO/static receipt differs")
        browser_result=load(resultdir/"hpo/browser-result.json")
        write("browser-result.json",browser_result)
        return {"status":"PASS","installed_hpo":True,"static_routes":True,"browser":browser_result,"runtime_config_isolated":True}
    def bootstrap():
        graph=SCRATCH/"installer-input"
        graph.mkdir()
        for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                    ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
            raw=safe(r14,"evidence/arborist10-r9-exact/"+n).read_bytes()
            need(raw==git("show",PARENT+":modernization/environment/locked-inputs/"+n),"published installer input differs")
            need(sha(raw)==h,"exact installer graph differs")
            (graph/n).write_bytes(raw)
        lock=load(graph/"package-lock.json")
        pkgs=lock["packages"]
        need(lock["lockfileVersion"]==3 and len(pkgs)==114 and
             not any(v.get("hasInstallScript") or v.get("link") or v.get("inBundle") for v in pkgs.values()),"installer lifecycle/link/bundle boundary differs")
        # Fresh audit target files are exact published bytes. The old npm
        # controls are sealed R2 evidence, not executed again.
        for label,files in (("manager",mgr),("webui",web)):
            target=SCRATCH/(label+"-audit")
            target.mkdir()
            for n,raw in files.items():
                (target/n).write_bytes(raw)
        saved=load(safe(r14,"evidence/installer-tarball-retention.json"))
        expected={base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex() for loc,v in pkgs.items() if loc}
        need(len(saved)==112 and set(saved)==expected,"retained input membership differs")
        archives={}
        for h,row in saved.items():
            need(re.fullmatch(r"[a-f0-9]{128}",h) and row["sha512"]==h,"invalid SRI")
            src=reference(safe(ROOT,row["path"]),row["sha256"])
            with src.open("rb") as f:
                need(hashlib.file_digest(f,"sha512").hexdigest()==h,"retained SRI differs")
            archives[h]=src
        proposed=SCRATCH/"direct-bootstrap"
        proposed.mkdir()
        for n in PINS:
            shutil.copyfile(graph/n,proposed/n)
        # Exact node_modules paths, ordinary archive files/directories only.
        # Reject nested bundled trees, links, special files, traversal,
        # duplicates and package overlays. Do not run any package code.
        def checked_loc(loc):
            parts=PurePosixPath(loc).parts
            need(parts and parts[0]=="node_modules" and ".." not in parts and not PurePosixPath(loc).is_absolute() and
                 all(p not in ("",".","..") for p in parts) and "/".join(parts)==loc,"unsafe installer package path")
            return proposed/loc
        for loc in sorted((k for k in pkgs if k),key=lambda k:(k.count("/"),k)):
            v=pkgs[loc]
            dst=checked_loc(loc)
            need(not dst.exists(),"package overlay: "+loc)
            dst.mkdir(parents=True)
            h=base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex()
            with tarfile.open(archives[h],"r:gz") as t:
                members=t.getmembers()
                need(0<len(members)<=50000 and sum(m.size for m in members)<=256*1024*1024,"tool tarball bounds exceeded")
                roots={PurePosixPath(m.name).parts[0] for m in members if PurePosixPath(m.name).parts}
                need(len(roots)==1,"tool tarball root differs")
                seen=set()
                for m in members:
                    q=PurePosixPath(m.name)
                    need(q.parts and not q.is_absolute() and ".." not in q.parts and "\\" not in m.name and
                         (m.isfile() or m.isdir()) and m.name not in seen,"unsafe tool tarball member: "+m.name)
                    seen.add(m.name)
                npmignores={PurePosixPath(m.name).as_posix() for m in members if m.isfile() and PurePosixPath(m.name).name==".npmignore"}
                mapped=set()
                for m in members:
                    q=PurePosixPath(*PurePosixPath(m.name).parts[1:])
                    if not q.parts:
                        need(m.isdir(),"invalid root entry")
                        continue
                    need("node_modules" not in q.parts,"bundled subtree not admitted: "+loc)
                    if m.isfile() and q.name==".gitignore":
                        q=q.with_name(".npmignore")
                        if next(iter(roots))+"/"+q.as_posix() in npmignores:
                            continue
                    need(q.as_posix() not in mapped,"mapped duplicate: "+loc+"/"+q.as_posix())
                    mapped.add(q.as_posix())
                    f=dst/q
                    if m.isdir():
                        f.mkdir(parents=True,exist_ok=True)
                    else:
                        f.parent.mkdir(parents=True,exist_ok=True)
                        with t.extractfile(m) as source,f.open("xb") as target:
                            shutil.copyfileobj(source,target)
                        # No setuid/setgid or ownership restoration.
                        # The controller and control inherit umask 077.
                        f.chmod(0o600|(m.mode&0o100))
            manifest=load(dst/"package.json")
            need(manifest["version"]==v["version"] and manifest["name"]==loc.rsplit("node_modules/",1)[-1],"tool package identity differs: "+loc)
        # Reproduce only declared package bin symlinks; no bin code runs.
        binlinks=[]
        for loc in sorted(k for k in pkgs if k):
            v=pkgs[loc]
            dst=checked_loc(loc)
            for name,rel in (v.get("bin") or {}).items():
                q=PurePosixPath(rel)
                need(PurePosixPath(name).name==name and name not in ("",".","..") and not q.is_absolute() and ".." not in q.parts,"unsafe bin declaration")
                target=dst/q
                need(target.is_file() and target.resolve().is_relative_to(dst.resolve()),"missing bin target")
                modules=dst.parent.parent if dst.parent.name.startswith("@") else dst.parent
                bindir=modules/".bin"
                bindir.mkdir(exist_ok=True)
                link=bindir/name
                reltarget=os.path.relpath(target,bindir)
                if link.is_symlink():
                    need(os.readlink(link)==reltarget,"bin collision")
                else:
                    need(not link.exists(),"bin collision")
                    link.symlink_to(reltarget)
                target.chmod((target.stat().st_mode&0o700)|0o100)
                binlinks.append(str(link.relative_to(proposed)))
        write("direct-bootstrap-bin-links.json",sorted(set(binlinks)))
        # Execute the accepted tree only in a fresh network-unshared sandbox.
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for q in ("/bin","/lib","/lib64","/sbin"):
            if Path(q).exists():
                base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--ro-bind",str(node_root),"/toolchain","--setenv","HOME","/home/runner",
               "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
        _,out=command("minimal-node-version",base+["--chdir","/tmp","/toolchain/bin/node","--version"],SCRATCH,env,seconds=30)
        need(out.read_text().strip()==node_version,"minimal Node version differs")
        def fingerprint(root):
            records={}
            def visit(directory):
                for child in sorted(directory.iterdir()):
                    rel=child.relative_to(root).as_posix()
                    if rel=="node_modules/.package-lock.json":
                        continue
                    if child.is_symlink():
                        need(child.resolve(strict=True).is_relative_to(root),"escaping or dangling bin")
                        records[rel]=["link",os.readlink(child)]
                    elif child.is_dir():
                        records[rel]=["dir"]
                        visit(child)
                    elif child.is_file():
                        records[rel]=["file",digest(child),child.stat().st_mode&0o111]
                    else:
                        raise RuntimeError("unexpected installed file type")
            visit(root/"node_modules")
            return records
        a=fingerprint(proposed)
        h=sha(json.dumps(a,sort_keys=True).encode())
        need(len(a)==2868 and h==prior_eq["control_sha256"],"R2 accepted bootstrap fingerprint differs")
        need(all((proposed/n).read_bytes()==(graph/n).read_bytes() for n in PINS),"installer inputs changed")
        write("bootstrap-tree-equivalence.json",{"entries":len(a),"sha256":h,"accepted_R2_sha256":prior_eq["control_sha256"],
              "new_npm_control_executed":False})
        RESULT["stages"]["direct-bootstrap-tree"]={"status":"PASS","entries":len(a),"packages":113,"full_npm_cli_used_for_candidate":False}
        # Exact previously audited/accepted code bytes are the bootstrap
        # trust anchor. Its first execution is confined; fresh direct audits
        # must pass before any application installation or build.
        fetcher=proposed/"node_modules/pacote/lib/fetcher.js"
        need(blob(fetcher.read_bytes())=="20c0d67548a7d2d8b1614289c8917ba864f15bb7","Pacote original differs")
        patched=safe(r14,"evidence/pacote-fetcher-patched.js").read_bytes()
        need(patched==git("show",PARENT+":modernization/environment/locked-inputs/pacote-fetcher.js"),"published adapter differs")
        need(sha(patched)=="011b18b367fcdb77183ef23758a9b602cb824651d43f01fcbc887e17131cd44b","Pacote adapter differs")
        fetcher.write_bytes(patched)
        js=r"""const assert=require('node:assert/strict');
const fs=require('node:fs');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
(async()=>{
 for(const root of ['/manager','/webui']){
  const lock=JSON.parse(fs.readFileSync(root+'/package-lock.json','utf8'));
  const tree=await new Arborist({path:root,offline:true,ignoreScripts:true,strictPeerDeps:true,cache:'/tmp/cache'}).loadVirtual();
  const actual=new Map([...tree.inventory.values()].map(n=>[n.location,n.version]));
  assert.equal(actual.size,Object.keys(lock.packages).length);
  for(const [loc,pkg] of Object.entries(lock.packages))assert.equal(actual.get(loc),pkg.version,loc);
  console.log('DIRECT_BOOTSTRAP_VIRTUAL PASS '+root+' '+actual.size);
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
"""
        probe=SCRATCH/"bootstrap-probe.cjs"
        probe.write_text(js)
        (E/"bootstrap-probe.cjs").write_text(js)
        _,out=command("direct-bootstrap-probe",base+["--ro-bind",str(proposed),"/installer",
               "--ro-bind",str(SCRATCH/"manager-audit"),"/manager","--ro-bind",str(SCRATCH/"webui-audit"),"/webui",
               "--ro-bind",str(probe),"/probe.cjs","--chdir","/tmp","/toolchain/bin/node","/probe.cjs"],
               SCRATCH,env,seconds=90)
        need(out.read_text().count("DIRECT_BOOTSTRAP_VIRTUAL PASS ")==2,"bootstrap virtual load markers differ")
        # Direct audit qualification is independent of the bootstrap stage.
        # Preserve its success even if registry parity cannot be established.
        def direct_audit():
            import http.client, http.server, socket, socketserver, threading, urllib.parse
            baseline=SCRATCH/"manager-baseline"
            baseline.mkdir()
            base_sha="0366684888961b4071fdf80ebf79a4cd91a7502b"
            for n in PINS:
                (baseline/n).write_bytes(git("show",base_sha+":"+MANAGER+n))
            targets={"installer":graph,"manager":SCRATCH/"manager-audit","webui":SCRATCH/"webui-audit","baseline":baseline}
            historical_reports={}
            for label in targets:
                for scope in ("production","full"):
                    k=label+"-"+scope
                    historical_reports[k]=load(safe(r2,"evidence/"+k+"-direct-audit.stdout"))
            # No candidate external network access. The only bridge is a
            # fixed Unix socket to an HTTPS registry relay outside bwrap.
            # Allow the public advisory POST and package metadata GET only.
            bridge=SCRATCH/"registry-bridge"
            bridge.mkdir()
            fd=os.open(bridge,os.O_RDONLY|os.O_DIRECTORY)
            sockpath="/proc/self/fd/"+str(fd)+"/registry.sock"
            traffic=[]
            lock_traffic=threading.Lock()
            endpoint="/-/npm/v1/security/advisories/bulk"
            class RegistryHandler(http.server.BaseHTTPRequestHandler):
                protocol_version="HTTP/1.0"
                def log_message(self,*args):
                    pass
                def do_POST(self):
                    self.forward()
                def do_GET(self):
                    self.forward()
                def forward(self):
                    status=502
                    try:
                        decoded=urllib.parse.unquote(self.path)
                        if self.command=="POST":
                            need(self.path==endpoint,"registry POST denied")
                            size=int(self.headers.get("Content-Length","0"))
                            need(0<size<=8*1024*1024,"registry request size differs")
                            body=self.rfile.read(size)
                            need(len(body)==size,"truncated request")
                        else:
                            need(re.fullmatch(r"/(?:@[a-zA-Z0-9._-]+/)?[a-zA-Z0-9._-]+",decoded) and
                                 all(x not in (".","..") for x in decoded.split("/")) and
                                 not any(x in self.path for x in ("?","#","\\","//")),"registry metadata GET denied")
                            body=None
                        headers={k:self.headers[k] for k in ("Accept","Content-Type","Content-Encoding") if self.headers.get(k)}
                        request=urllib.request.Request("https://registry.npmjs.org"+self.path,data=body,
                            headers=headers,method=self.command)
                        try:
                            response=opener.open(request,timeout=40)
                        except urllib.error.HTTPError as ex:
                            response=ex
                        with response:
                            status=response.code
                            payload=response.read(64*1024*1024+1)
                            need(len(payload)<=64*1024*1024,"registry response too large")
                            self.send_response(status)
                            for key in ("Content-Type","Content-Encoding"):
                                if response.headers.get(key):
                                    self.send_header(key,response.headers[key])
                            self.send_header("Content-Length",str(len(payload)))
                            self.end_headers()
                            self.wfile.write(payload)
                        with lock_traffic:
                            traffic.append({"method":self.command,"path":self.path,"status":status,
                                "response_sha256":sha(payload),"request_sha256":sha(body) if body is not None else None})
                    except Exception as exc:
                        with lock_traffic:
                            traffic.append({"method":self.command,"path":self.path,"status":502,"error":str(exc)})
                        try:
                            self.send_error(502)
                        except OSError:
                            pass
            class RegistryServer(socketserver.ThreadingUnixStreamServer):
                daemon_threads=True
            # Inside the network-unshared namespace the listener is loopback
            # only. It simply relays HTTP to the fixed Unix socket.
            relay=r'''import http.client,http.server,socket,subprocess,sys,threading
class UnixHTTP(http.client.HTTPConnection):
    def connect(self):
        self.sock=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM)
        self.sock.settimeout(45)
        self.sock.connect('/bridge/registry.sock')
class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_GET(self): self.forward()
    def do_POST(self): self.forward()
    def forward(self):
        conn=UnixHTTP('registry',timeout=50)
        try:
            n=int(self.headers.get('Content-Length','0'))
            if not 0<=n<=8*1024*1024: raise ValueError('invalid length')
            body=self.rfile.read(n) if n else None
            headers={k:self.headers[k] for k in ('Accept','Content-Type','Content-Encoding') if self.headers.get(k)}
            conn.request(self.command,self.path,body=body,headers=headers)
            res=conn.getresponse()
            data=res.read(64*1024*1024+1)
            if len(data)>64*1024*1024: raise ValueError('response too large')
            self.send_response(res.status)
            for k in ('Content-Type','Content-Encoding'):
                if res.getheader(k): self.send_header(k,res.getheader(k))
            self.send_header('Content-Length',str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except Exception:
            self.send_error(502)
        finally:
            conn.close()
assert {n for _,n in socket.if_nameindex()}=={'lo'}
with http.server.ThreadingHTTPServer(('127.0.0.1',18765),Handler) as server:
    t=threading.Thread(target=server.serve_forever,daemon=True)
    t.start()
    try:
        rc=subprocess.run(['/toolchain/bin/node','/audit.cjs',sys.argv[1]],check=False,timeout=240).returncode
    finally:
        server.shutdown()
        t.join(timeout=5)
sys.exit(rc)
'''
            auditjs=r"""const assert=require('node:assert/strict');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
const fs=require('node:fs');
(async()=>{
 const scope=process.argv[2];assert.ok(['production','full'].includes(scope));
 const lock=JSON.parse(fs.readFileSync('/graph/package-lock.json','utf8'));
 const arb=new Arborist({path:'/graph',registry:'http://127.0.0.1:18765/',auditRegistry:'http://127.0.0.1:18765/',
  cache:'/tmp/audit-cache',audit:true,offline:false,packageLock:true,ignoreScripts:true,fix:false,
  workspacesEnabled:true,workspaces:[],omit:scope==='production'?['dev']:[],
  fetchRetries:0,fetchTimeout:45000,allowGit:'none',allowFile:'none',allowDirectory:'none'});
 const report=await arb.audit({fix:false});
 assert.ok(report&&!report.error&&report.report&&typeof report.report==='object'&&!Array.isArray(report.report),'missing real advisory response');
 assert.equal(report.tree.inventory.size,Object.keys(lock.packages).length,'virtual lock inventory differs');
 const data=report.toJSON();
 assert.equal(data.metadata.vulnerabilities.total,Object.keys(data.vulnerabilities).length);
 console.log(JSON.stringify({report:data,bulk:report.prepareBulkData(),registryResponse:report.report}));
})().catch(e=>{console.error(e);process.exitCode=1;});
"""
            relayfile=SCRATCH/"registry-relay.py"
            auditfile=SCRATCH/"direct-audit.cjs"
            relayfile.write_text(relay)
            compile(relay,str(relayfile),"exec")
            auditfile.write_text(auditjs)
            (E/"registry-relay.py").write_text(relay)
            (E/"direct-audit.cjs").write_text(auditjs)
            comparisons={}
            def normalized(obj):
                return {"counts":obj["metadata"]["vulnerabilities"],
                   "packages":{name:{"severity":v["severity"],"nodes":sorted(v["nodes"]),
                       "via":sorted(str(x["source"]) if isinstance(x,dict) else "meta:"+x for x in v["via"])}
                   for name,v in obj["vulnerabilities"].items()}}
            try:
                with RegistryServer(sockpath,RegistryHandler) as server:
                    thread=threading.Thread(target=server.serve_forever,daemon=True)
                    thread.start()
                    try:
                        for label,target in targets.items():
                            hashes={n:digest(target/n) for n in PINS}
                            for scope in ("production","full"):
                                k=label+"-"+scope
                                before_requests=len(traffic)
                                _,out=command(k+"-direct-audit",base+["--ro-bind",str(proposed),"/installer",
                                    "--ro-bind",str(target),"/graph","--ro-bind",str(bridge),"/bridge",
                                    "--ro-bind",str(relayfile),"/relay.py","--ro-bind",str(auditfile),"/audit.cjs",
                                    "--chdir","/tmp","/usr/bin/python3","-I","-B","/relay.py",scope],
                                    SCRATCH,env,seconds=270)
                                obj=load(out)
                                calls=traffic[before_requests:]
                                need(sum(x["method"]=="POST" and x["path"]==endpoint and x["status"]==200 for x in calls)==1 and
                                     not any(x["status"]>=400 for x in calls),"direct audit registry receipt differs")
                                need(isinstance(obj["bulk"],dict) and obj["bulk"],"empty direct audit inventory")
                                aa=normalized(obj["report"])
                                historical_report=historical_reports[k]
                                bb=normalized(historical_report["report"])
                                canon=lambda p:{name:sorted(set(versions)) for name,versions in p.items()}
                                need(canon(obj["bulk"])==canon(historical_report["bulk"]),"exact audit inventory differs: "+k)
                                def direct_ids(v):
                                    return {x for p in v["packages"].values() for x in p["via"] if not x.startswith("meta:")}
                                if label=="baseline":
                                    passed=aa["counts"]["total"]>0 and bool(direct_ids(aa)&direct_ids(bb))
                                else:
                                    passed=not aa["packages"] and all(c==0 for c in aa["counts"].values())
                                comparisons[k]={"fresh":aa,"historical_R2":bb,"pass":passed,
                                    "historical_equal":aa==bb,"registry_requests":len(calls),"inventory_equal":True}
                                write("direct-audit-comparison.json",comparisons)
                            need(hashes=={n:digest(target/n) for n in PINS},"direct audit altered lock")
                    finally:
                        server.shutdown()
                        thread.join(timeout=5)
            finally:
                os.close(fd)
                write("direct-audit-registry-traffic.json",traffic)
            need(len(comparisons)==8 and all(v["pass"] for v in comparisons.values()),"fresh direct audit or positive control gate failed")
            return {"status":"PASS","reports":8,"positive_baseline_scopes":2,"zero_candidate_scopes":6,
                    "full_npm_cli_used_for_candidate_audit":False,"network_namespace_preserved":True,
                    "scope":"fresh direct audit, exact R2 projected inventory and historical positive controls; no fresh npm comparison"}
        attempt("direct-arborist-audit",direct_audit)
        RESULT["stages"]["independent-bootstrap"]={"status":"PASS","packages":113,"tree_entries":len(a),
              "candidate_full_npm_cli_used":False,"virtual_graphs":2,"scope":"direct bootstrap and virtual lock loading"}
        need(RESULT["stages"]["direct-arborist-audit"]["status"]=="PASS","fresh direct audit blocks build")
        return proposed

    p=bootstrap()
    script=E/"locked-installer-proposal.cjs"
    script.write_bytes(safe(r14,"evidence/locked-installer-proposal.cjs").read_bytes())
    need(script.read_bytes()==git("show",PARENT+":modernization/environment/locked-inputs/install.cjs"),"published install wrapper differs")
    # All application cache content and release inputs remain pinned to
    # the already validated and published graph, never re-resolved.
    manager_repairs={"node_modules/js-yaml","node_modules/ws","node_modules/express-ws/node_modules/ws"}
    r3dir=prior
    origin=r3dir/"scratch/npm-cache/_cacache/content-v2"
    need(origin.is_dir() and not origin.is_symlink() and not origin.parent.is_symlink() and
         not origin.parent.parent.is_symlink(),"R3 content cache unavailable")
    content=SCRATCH/"application-content"
    content.mkdir()
    # A private directory of hardlinks to verified compressed inputs;
    # mounted read-only for both installers. No duplicate content cache.
    retained_manager={}
    new_paths=set(manager_repairs)
    prior_manager_tarballs=load(safe(m8r13dir,"evidence/manager-repair-tarball-retention.json"))
    need(set(prior_manager_tarballs)==new_paths,"R13 retained manager coverage differs")
    r2dir=ROOT/"milestone7-integrated-wheel-browser-r2-jx9zqybp"
    need(all(web[n]==safe(r2dir,"evidence/cache-ready-webui/"+n).read_bytes() for n in PINS),"published WebUI inputs differ")
    need(sha(web["package-lock.json"])=="7fef0af70a85725a3e00c8746cfe8b42a108cfc9c3a8efba57e37b3aa81edd7c","WebUI lock differs")
    expected_omissions=set(load(safe(r2dir,"evidence/summary.json"))["stages"]["selected-build"]["optional_omissions"])
    verified_content={}
    for graph,files in (("manager",mgr),("webui",web)):
        for loc,v in json.loads(files["package-lock.json"])["packages"].items():
            if not loc or v.get("inBundle") or (graph=="webui" and loc in expected_omissions):
                continue
            u=urlsplit(v.get("resolved",""))
            need(u.scheme=="https" and u.netloc=="registry.npmjs.org" and not u.query and not u.fragment and u.path.endswith(".tgz"),"nonregistry application tarball URL")
            choices=[]
            for item in v["integrity"].split():
                alg,encoded=item.split("-",1)
                if alg in ("sha512","sha384","sha256","sha1"):
                    choices.append((hashlib.new(alg).digest_size,alg,base64.b64decode(encoded,validate=True).hex()))
            need(choices,"missing lock SRI")
            _,alg,h=max(choices)
            rel=Path(alg,h[:2],h[2:4],h[4:]).as_posix()
            if rel not in verified_content:
                if graph=="manager" and loc in new_paths:
                    need(alg=="sha512","new manager tarball lacks SHA512")
                    row=prior_manager_tarballs[loc]
                    need(row["sha512"]==h,"retained manager SRI differs")
                    file=reference(safe(ROOT,row["path"]),row["sha256"])
                    retained_manager[loc]=row
                else:
                    file=safe(origin,rel)
                with file.open("rb") as f:
                    need(hashlib.file_digest(f,alg).hexdigest()==h,"application cache SRI differs")
                target=content/rel
                target.parent.mkdir(parents=True,exist_ok=True)
                os.link(file,target)
                verified_content[rel]={"algorithm":alg,"digest":h,"bytes":file.stat().st_size}
    need(set(retained_manager)==new_paths,"new manager tarball coverage differs")
    write("manager-repair-tarball-retention.json",retained_manager)
    write("application-cache-integrity.json",verified_content)

    def release_packaging():
        need(shutil.disk_usage(ROOT).free>=5*1024**3,"less than 5 GiB free before release build")
        checkout=SCRATCH/"release-source"
        command("release-clone",["/usr/bin/git","-c","core.hooksPath=/dev/null","clone","--shared","--no-checkout","--",REPO,checkout],SCRATCH,env,seconds=300)
        command("release-checkout",["/usr/bin/git","-C",checkout,"-c","core.hooksPath=/dev/null","checkout","--detach",PARENT],SCRATCH,env,seconds=300)
        for path,row in ps["paths"].items():
            target=checkout/path
            need(digest(target)==row["sha256"] and blob(target.read_bytes())==row["blob"],"published checkout input differs: "+path)
        source_specs={path.removeprefix("ts/webui/"):(None,row["blob"]) for path,row in ps["paths"].items()
                      if path.startswith("ts/webui/") and path.removeprefix("ts/webui/") not in PINS}
        need(len(source_specs)==6,"WebUI source scope differs")
        for target,files in ((checkout/MANAGER,mgr),(checkout/"ts/webui",web)):
            need(all((target/n).read_bytes()==raw for n,raw in files.items()),"published release graph differs")
        write("release-application-inputs.json",{"manager":{n:sha(v) for n,v in mgr.items()},
              "webui":{n:sha(v) for n,v in web.items()},"webui_source":source_specs})
        need(RESULT["stages"]["direct-arborist-audit"]["status"]=="PASS","fresh direct audit gate failed")
        # Use the actual accepted source-controlled setup dispatch/helper.
        # Neither is rewritten; only the signed Node input changes.
        setup=checkout/"setup_ts.py"
        helper=checkout/"modernization/environment/locked_release.py"
        need(setup.read_bytes()==safe(r14,"evidence/setup_ts-proposed.py").read_bytes() and
             helper.read_bytes()==safe(r14,"evidence/locked_release-proposed.py").read_bytes() and
             blob((checkout/"setup.py").read_bytes())==SOURCE_PINS["setup.py"],"accepted release source differs")
        compile(setup.read_bytes(),str(setup),"exec")
        compile(helper.read_bytes(),str(helper),"exec")
        (E/"setup_ts-proposed.py").write_bytes(setup.read_bytes())
        (E/"locked_release-proposed.py").write_bytes(helper.read_bytes())
        write("release-source-identity.json",{"setup_ts":blob(setup.read_bytes()),"helper":blob(helper.read_bytes()),
              "actual_published_source":True,"test_release_only":True})
        # Reuse verified R3 Python wheelhouse in place. Fresh build and
        # runtime venvs, no downloads; exact original dependencies.
        wheelhouse=prior/"scratch/runner/python-wheelhouse"
        receipt=load(safe(prior,"evidence/python-wheelhouse-inventory.json"))
        need({x["name"] for x in receipt}=={q.name for q in wheelhouse.iterdir()},"Python wheelhouse membership differs")
        for x in receipt:
            q=reference(safe(prior,"scratch/runner/python-wheelhouse/"+x["name"]),x["sha256"])
            need(q.stat().st_size==x["bytes"],"Python wheelhouse size differs")
        req=checkout/"dependencies/required.txt"
        need(blob(req.read_bytes())=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
        buildvenv=runner/"build-python"
        command("release-build-venv",[sys.executable,"-m","venv",buildvenv],runner,env,seconds=180)
        command("release-build-python-deps",[buildvenv/"bin/python","-m","pip","install","--no-index","--find-links",wheelhouse,
                "--only-binary=:all:","-r",req,"setuptools","wheel"],runner,env,seconds=300)
        command("release-build-pip-check",[buildvenv/"bin/python","-m","pip","check"],runner,env)
        command("release-build-pip-freeze",[buildvenv/"bin/python","-m","pip","freeze"],runner,env)
        out=runner/"release-out"
        out.mkdir()
        # Release inputs are written after fresh manager control installs.
        (out/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
        (out/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
        cache=runner/"release-cache"
        (cache/"_cacache/content-v2").mkdir(parents=True)
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for q in ("/bin","/lib","/lib64","/sbin"):
            if Path(q).exists():
                base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
            "--dir","/etc","--ro-bind",str(out/"passwd"),"/etc/passwd","--ro-bind",str(out/"group"),"/etc/group",
            "--dir","/etc/alternatives","--ro-bind",str(node_root),"/toolchain","--ro-bind",str(p),"/installer",
            "--ro-bind",str(script),"/install.cjs","--bind",str(checkout),"/source","--bind",str(out),"/out",
            "--bind",str(cache),"/cache","--ro-bind",str(content),"/cache/_cacache/content-v2",
            "--ro-bind",str(buildvenv),"/venv","--chdir","/source","--setenv","HOME","/home/runner",
            "--setenv","TMPDIR","/tmp","--setenv","PATH","/out/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
            "--setenv","NNI_RELEASE","999.0.0","--setenv","NNI_LOCKED_RELEASE","1",
            "--setenv","CI","true","--setenv","BROWSERSLIST_IGNORE_OLD_DATA","1","--setenv","PYTHONDONTWRITEBYTECODE","1"]
        compilers={}
        for name,var in (("gcc","CC"),("g++","CXX")):
            real=(Path("/usr/bin")/name).resolve(strict=True)
            need(real.is_relative_to(Path("/usr/bin")) and real.is_file() and os.access(real,os.X_OK),"compiler unavailable")
            compilers[name]={"path":str(real),"sha256":digest(real)}
            base+=["--setenv",var,str(real)]
        for alias,name in (("cc","gcc"),("c++","g++")):
            q=Path("/usr/bin")/alias
            if q.is_symlink() and os.path.abspath(q.parent/os.readlink(q))=="/etc/alternatives/"+alias:
                base+=["--symlink",compilers[name]["path"],"/etc/alternatives/"+alias]
        write("release-compilers.json",compilers)
        # R13 independently reproduced both repaired manager graphs
        # with npm ci. Reuse those sealed control fingerprints, but
        # require actual new Arborist trees to match before execution.
        release_trees=dict(accepted_trees)
        for label in ("manager-full","manager-production"):
            receipt=load(safe(m8r13dir,"evidence/"+label+"-renewed-control.json"))
            need(receipt["graph"]=={n:sha(raw) for n,raw in mgr.items()} and
                 receipt["lifecycle_executed"] is False and
                 [receipt["installed_versions"],receipt["tree_entries"],receipt["tree_sha256"]]==release_trees[label],
                 "R13 manager control differs: "+label)
        need(release_trees==load(safe(r14,"evidence/release-tree-pins.json")),"accepted R14 fingerprints differ")
        write("release-tree-pins.json",release_trees)
        write("reused-manager-controls.json",{"origin":m8r13dir.name,"trees":release_trees,"new_control_install_credit":False})
        (out/"release-inputs.json").write_text(json.dumps({"trees":release_trees,"manager":{n:sha(v) for n,v in mgr.items()},
             "webui":{n:sha(v) for n,v in web.items()},"node_sha256":digest(node)}))
        # The prototype creates failing npm/npx PATH shims; these guard
        # accidental use, not malicious code with an absolute CLI path.
        command("release-build-ts",base+["/venv/bin/python","setup.py","build_ts"],checkout,env,seconds=4800)
        log=(E/"release-build-ts.stdout").read_text()
        build_receipts=verify_build_receipts(log,(E/"release-build-ts.stderr").read_text(),release_trees)
        write("release-build-receipts.json",build_receipts)
        RESULT["stages"]["locked-build-ts"]={"status":"PASS","three_exact_trees":True,"native_builds":4,
            "native_loads":2,"manager_webui_compiled":True,"actual_entrypoint":True,"stage_verified":False}
        stage=checkout/"nni_node"
        need(stage.is_dir() and not stage.is_symlink(),"release stage missing")
        for target,files in ((checkout/MANAGER,mgr),(checkout/"ts/webui",web)):
            need(all((target/n).read_bytes()==raw for n,raw in files.items()),"source application lock changed")
        for rel,(_,oid) in source_specs.items():
            need(blob((checkout/"ts/webui"/rel).read_bytes())==oid,"source modified during build")
        lock=json.loads(mgr["package-lock.json"])
        staged_lock=load(stage/"package-lock.json")
        staged_lock["version"]=lock["version"]
        staged_lock["packages"][""]["version"]=lock["packages"][""]["version"]
        need(staged_lock==lock,"staged lock changed beyond root release version")
        staged_manifest=load(stage/"package.json")
        staged_manifest["version"]=json.loads(mgr["package.json"])["version"]
        need(staged_manifest==json.loads(mgr["package.json"]),"staged manifest changed beyond release version")
        checked=0
        for loc,v in lock["packages"].items():
            if not loc: continue
            q=stage/loc/"package.json"
            if v.get("dev"):
                need(not q.exists(),"development package in release stage")
            else:
                need(q.is_file() and load(q)["version"]==v["version"],"production version differs")
                checked+=1
        need(checked==193,"production count differs")
        static=stage/"static"
        inventory=[{"path":q.relative_to(static).as_posix(),"sha256":digest(q),"bytes":q.stat().st_size} for q in sorted(static.rglob("*")) if q.is_file() and not q.is_symlink()]
        need(len(inventory)==84,"WebUI output count differs")
        sw=(static/"service-worker.js").read_text()
        large=[x["path"] for x in inventory if x["path"].startswith("static/") and x["path"].endswith(".js") and x["bytes"]>2*1024*1024]
        need(large and all(x in sw for x in large) and "index.html" in sw,"WebUI precache differs")
        write("release-webui-inventory.json",inventory)
        RESULT["stages"]["locked-build-ts"]["stage_verified"]=True
        # Actual wheel packaging from build_ts outputs, not old staged bytes.
        command("release-bdist-wheel",base+["/venv/bin/python","setup.py","bdist_wheel","--plat-name","linux_x86_64","--dist-dir","/out"],checkout,env,seconds=1200)
        wheels=list(out.glob("*.whl"))
        need(len(wheels)==1,"expected one release test wheel")
        whl=wheels[0]
        import csv,io
        with zipfile.ZipFile(whl) as w:
            names=w.namelist()
            need(len(names)==len(set(names)) and w.testzip() is None,"wheel integrity differs")
            need(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe wheel member")
            records=[n for n in names if n.endswith(".dist-info/RECORD")]
            need(len(records)==1,"wheel RECORD missing")
            rows=list(csv.reader(io.StringIO(w.read(records[0]).decode())))
            need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
            for n,h,size in rows:
                if n==records[0]:
                    need(not h and not size,"RECORD self entry differs")
                else:
                    data=w.read(n)
                    need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs: "+n)
            for loc,v in lock["packages"].items():
                if not loc: continue
                n="nni_node/"+loc+"/package.json"
                if v.get("dev"):
                    need(n not in names,"dev package in wheel")
                else:
                    need(json.loads(w.read(n))["version"]==v["version"],"wheel package differs")
            for x in inventory:
                need(sha(w.read("nni_node/static/"+x["path"]))==x["sha256"],"wheel asset bytes differ")
            need(sha(w.read("nni_node/node"))==digest(node),"wheel Node binary differs")
            for rel in ("main.js","package.json","package-lock.json","node_modules/cpu-features/build/Release/cpufeatures.node","node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node"):
                need(sha(w.read("nni_node/"+rel))==digest(stage/rel),"wheel staged file differs: "+rel)
            need(not any(n.endswith("/npm/bin/npm-cli.js") or n.endswith("/npm/bin/npx-cli.js") for n in names),"standalone npm in wheel")
        whash=digest(whl)
        RESULT["stages"]["new-wheel-verified"]={"status":"PASS","wheel_sha256":whash,"members":len(names),"test_only":True}
        # Retain exact new wheel independently, not extracted build trees.
        whl=retain_archive(whl,whash,"release-test-wheel","test-only build_ts prototype; RECORD and input graph verified")
        write("release-wheel-identity.json",{"name":whl.name,"sha256":whash,"bytes":whl.stat().st_size,"members":len(names),
            "production_versions":193,"webui_files":len(inventory),"node_sha256":digest(node),
            "retained_archive":whl.relative_to(ROOT).as_posix(),"test_only":True})
        command("release-installed-venv",[sys.executable,"-m","venv",installed],runner,env,seconds=180)
        ip=installed/"bin/python"
        command("release-installed-python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,
                "--only-binary=:all:","-r",req],runner,env,seconds=300)
        command("release-install-wheel",[ip,"-m","pip","install","--no-index","--no-deps",whl],runner,env,seconds=180)
        command("release-installed-pip-check",[ip,"-m","pip","check"],runner,env)
        _,freeze=command("release-installed-pip-freeze",[ip,"-m","pip","freeze"],runner,env)
        def canonical(raw):
            return sorted("nni==999.0.0" if l.startswith("nni @ file://") else l for l in raw.decode().splitlines())
        need(canonical(freeze.read_bytes())==canonical(safe(r14,"evidence/release-installed-pip-freeze.stdout").read_bytes()),"installed Python freeze differs")
        return {"status":"PASS","wheel_sha256":whash,"actual_build_ts":True,"fresh_manager_webui_builds":True,
            "matched_renewed_manager_trees":2,"matched_R7_webui_tree":True,"production_versions":193,"full_npm_cli_invoked_by_prototype":False,"npm_path_guard":True,"test_only":True}
    attempt("wheel-build-install",release_packaging)
    if RESULT["stages"]["wheel-build-install"]["status"]=="PASS":
        attempt("installed-runtime",installed_runtime)
    def propose_ci_pins():
        need(RESULT["stages"]["wheel-build-install"]["status"]=="PASS" and
             RESULT["stages"].get("installed-runtime",{}).get("status")=="PASS","signed wheel/runtime not qualified")
        prefix="modernization/environment/"
        pipeline_path=prefix+"locked_pipeline.py"
        policy_path=prefix+"locked-inputs/policy.json"
        doc_path=prefix+"LOCKED-TOOLCHAIN.md"
        proposed={}
        oldarchive="2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369"
        oldbinary="20cde0b1c49e2e26eb1807a4db216f18b015dd4c94e7a04fcab6b1bbaed35ec7"
        pipeline=git("show",PARENT+":"+pipeline_path).decode()
        need(blob(pipeline.encode())=="19b5ad896195f54260cf507e890aee5365787778","pipeline pin source differs")
        need(pipeline.count("v24.23.0")==3 and pipeline.count(oldarchive)==1 and pipeline.count(oldbinary)==1,"old Node pin occurrence differs")
        pipeline=pipeline.replace("v24.23.0",node_version).replace(oldarchive,signed["archive_sha256"]).replace(oldbinary,digest(node))
        pipeline=pipeline.replace("binary, NOT a signed replacement or a production release authorization.",
             "binary qualified against signed release bytes; not production release authorization.")
        # CI reacquires exact bytes by hash. Signature was validated during
        # qualification, not automatically repeated on every CI invocation.
        pipeline=pipeline.replace('"signed_replacement":bool(key)', '"signed_replacement":False,"prior_signature_qualification":True')
        compile(pipeline,pipeline_path,"exec")
        proposed[pipeline_path]=pipeline.encode()
        policy=json.loads(git("show",PARENT+":"+policy_path))
        need(policy["node_archive_sha256"]==oldarchive,"prior policy pin differs")
        policy["node_archive_sha256"]=signed["archive_sha256"]
        policy["node_signature_qualification"]={"version":node_version,"archive_sha256":signed["archive_sha256"],
            "binary_sha256":digest(node),"signing_fingerprint":signed["signing_fingerprint"],
            "primary_fingerprint":signed["primary_fingerprint"],"keyring_sha256":signed["keyring_sha256"],
            "checksums_sha256":digest(E/"node24-latest-checksums.txt"),
            "detached_signature_sha256":digest(E/"node24-latest-checksums.sig"),
            "trust":"explicit maintainer-provided release keyring","ci_reverification":"archive SHA256; not a new signature verification"}
        proposed[policy_path]=(json.dumps(policy,sort_keys=True,indent=2)+"\n").encode()
        ci=git("show",PARENT+":"+CI).decode()
        need(ci.count("v24.23.0")==1,"CI version occurrence differs")
        proposed[CI]=ci.replace("v24.23.0",node_version).encode()
        doc=git("show",PARENT+":"+doc_path).decode()
        old="Node 24.23.0, pinned by SHA-256 but not freshly signature-qualified."
        need(doc.count(old)==1,"documentation pin context differs")
        doc=doc.replace(old,"Node "+node_version[1:]+", qualified against a signed release checksum using an explicitly trusted maintainer keyring. CI reacquires the exact archive SHA-256.")
        proposed[doc_path]=doc.encode()
        identities={}
        for path,data in sorted(proposed.items()):
            q=E/"proposed-source"/path
            q.parent.mkdir(parents=True,exist_ok=True)
            q.write_bytes(data)
            identities[path]={"before_blob":blob(git("show",PARENT+":"+path)),"after_blob":blob(data),"sha256":sha(data),"bytes":len(data)}
        command("proposed-ci-shell-syntax",["/bin/bash","-n",E/"proposed-source"/CI],SCRATCH,env,seconds=30)
        write("signed-node-ci-pin-proposal.json",{"parent":PARENT,"paths":identities,"publication_authorized":False})
        return {"status":"PASS","paths":len(proposed),"node_version":node_version,"publication":"NOT_AUTHORIZED"}
    attempt("signed-node-ci-pin-proposal",propose_ci_pins)
    RESULT["limits"]=["Signed Node upgrade candidate only; accepted published setup dispatch and helper unchanged, no npm CLI invoked.",
        "Fresh direct audits and full test wheel/HPO validation; previously accepted Windows browser and CI are historical evidence, not fresh tests of the new binary.",
        "Signature proves archive authenticity relative to the explicit trusted keyring; not a complete binary vulnerability assessment.",
        "Exact CI pin changes are proposals only. Production/default packaging policy, legacy platform exclusion/remediation and live service applicability remain open."]
    missing=["CI pin publication and fresh CI matrix","production packaging policy","legacy platform/standalone npm remediation or enforced exclusion","live service applicability"]
    if RESULT["stages"].get("wheel-build-install",{}).get("status")!="PASS" or RESULT["stages"].get("installed-runtime",{}).get("status")!="PASS":
        missing.append("signed Node wheel and installed runtime")
    RESULT["incomplete_gates"]=missing
    RESULT["status"]="COLLECTED_NOT_ACCEPTED" if RESULT["stages"]["signed-node-ci-pin-proposal"]["status"]=="PASS" else "INCOMPLETE"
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
