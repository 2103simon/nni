#!/usr/bin/env python3
"""Milestone 8 R14: exact R13 graph/tree receipts, correct build marker validation, finish wheel and installed runtime.
Fresh audits and full release build; no publication or waiver.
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
PARENT = "53683aa6bd535ec7bc069c559642c3a2f4760d57"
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
RUN = Path(tempfile.mkdtemp(prefix="milestone8-release-packaging-r14-", dir=ROOT))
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
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"pinned source unavailable")
    for name,(h,oid) in PINS.items():
        raw=git("show",PARENT+":"+MANAGER+name)
        need(sha(raw)==h and blob(raw)==oid,"manager identity differs")
    config_src=git("show",PARENT+":nni/runtime/config.py")
    need(blob(config_src)=="10f077cb927250e03515293ed2797f77853e505c","runtime config source differs")
    (E/"runtime-config-source.py").write_bytes(config_src)
    m8r13dir=ROOT/PRIOR[-1][0]
    m8r13=load(safe(m8r13dir,"evidence/summary.json"))
    need(m8r13["status"]=="INCOMPLETE" and m8r13["preservation"]=="PASS" and not m8r13["errors"] and
         m8r13["selected_installer_for_review"]=="arborist10-r9-exact" and
         m8r13["stages"]["wheel-build-install"]["error"]=="release build receipts differ" and
         m8r13["stages"]["pacote-adapter-fixtures"]["status"]=="PASS","R13 disposition differs")
    need(blob(safe(m8r13dir,"driver.py").read_bytes())=="e607a85bd8cf915b4289e35d56bfb654e5b0cd93","R13 driver differs")
    need(load(safe(m8r13dir,"evidence/manager-repair-legacy-residual.json"))==[],"R13 residual manager delta")
    commands13={c["label"]:c for c in m8r13["commands"]}
    for label in ("manager-repair-resolve-repeat","manager-full-renewed-npm-control","manager-production-renewed-npm-control","release-build-ts"):
        need(commands13[label]["exit"]==0,"R13 command failed: "+label)
    for scope in ("production","full"):
        for label in ("arborist10-r9-exact","release-webui","release-manager"):
            report=load(safe(m8r13dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==0 and report["vulnerabilities"]=={},"R13 zero audit differs")
    accepted_trees={"manager-full":[527,20015,"875ddea73a00576f21eb005e72bdbc00acbf11e143f9504e913a74dba1c8cea9"],
                    "manager-production":[193,11361,"8c179e59c62090df6993f8f8843efa53ce553c2a2a79db196bfb24696d7468b2"],
                    "webui-full":[1356,70353,"6de331f06a3c12948d4b5a18c24d37fac6a7b5175714f4b6cd8d24e288ff4716"]}
    need(load(safe(m8r13dir,"evidence/release-tree-pins.json"))==accepted_trees,"R13 tree pins differ")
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
    r13log=safe(m8r13dir,"evidence/release-build-ts.stdout").read_text()
    r13err=safe(m8r13dir,"evidence/release-build-ts.stderr").read_text()
    r13_receipts=verify_build_receipts(r13log,r13err,accepted_trees)
    need(r13log.count("LOCKED_RELEASE_NATIVE_LOAD PASS")==4,"R13 original marker-count failure differs")
    write("accepted-r13-build-receipts.json",{"origin":m8r13dir.name,"receipts":r13_receipts,
          "historical_build_credit":True,"new_execution_credit":False,"old_substring_native_load_count":4})
    m8r12dir=ROOT/PRIOR[-2][0]
    m8r12=load(safe(m8r12dir,"evidence/summary.json"))
    need(m8r12["status"]=="INCOMPLETE" and m8r12["preservation"]=="PASS" and not m8r12["errors"] and
         m8r12["selected_installer_for_review"]=="arborist10-r9-exact" and
         m8r12["stages"]["release-manager-audits"]["error"]=="unapproved legacy dependency metadata changed" and
         m8r12["stages"]["arborist10-r9-exact"]["candidate_executed"] is False,"R12 disposition differs")
    need(blob(safe(m8r12dir,"driver.py").read_bytes())=="be72acbbcdd6af6d26c12523b72a6785cf7a5291","R12 driver differs")
    need(b"MANAGER_ROOT_OVERRIDE_POSITIVE_NEGATIVE PASS" in safe(m8r12dir,"evidence/manager-root-override-preflight.stdout").read_bytes(),"R12 override preflight differs")
    commands12={c["label"]:c for c in m8r12["commands"]}
    need(commands12["manager-repair-resolve"]["exit"]==0 and commands12["manager-root-override-preflight"]["exit"]==0,"R12 resolution receipts differ")
    for scope in ("production","full"):
        for label in ("arborist10-r9-exact","release-webui"):
            report=load(safe(m8r12dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==0 and report["vulnerabilities"]=={},"R12 zero audit differs")
    m8r11dir=ROOT/PRIOR[-3][0]
    m8r11=load(safe(m8r11dir,"evidence/summary.json"))
    need(m8r11["status"]=="INCOMPLETE" and m8r11["preservation"]=="PASS" and not m8r11["errors"] and
         m8r11["selected_installer_for_review"]=="arborist10-r9-exact" and
         m8r11["stages"]["release-manager-audits"]["error"]=="manager-repair-resolve failed (exit 1)" and
         m8r11["stages"]["arborist10-r9-exact"]["candidate_executed"] is False,"R11 disposition differs")
    need(blob(safe(m8r11dir,"driver.py").read_bytes())=="43dc1435a0ab5b395cbdc713edc601f1f3ecd2ad","R11 driver differs")
    r11err=safe(m8r11dir,"evidence/manager-repair-resolve.stderr").read_bytes()
    need(b"EOVERRIDE" in r11err and b"Override for express-ws@^5.0.2 conflicts with direct dependency" in r11err,"R11 override failure differs")
    for scope in ("production","full"):
        for label in ("arborist10-r9-exact","release-webui"):
            report=load(safe(m8r11dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==0 and report["vulnerabilities"]=={},"R11 zero audit differs")
    m8r10dir=ROOT/PRIOR[-4][0]
    m8r10=load(safe(m8r10dir,"evidence/summary.json"))
    need(m8r10["status"]=="INCOMPLETE" and m8r10["preservation"]=="PASS" and not m8r10["errors"] and
         m8r10["selected_installer_for_review"]=="arborist10-r9-exact" and
         m8r10["stages"]["release-manager-audits"]["error"]=="manager repair context differs" and
         m8r10["stages"]["arborist10-r9-exact"]["candidate_executed"] is False,"R10 disposition differs")
    need(blob(safe(m8r10dir,"driver.py").read_bytes())=="7f1489c6f1daea9a98e3b52ce4a156095efa84b1","R10 driver differs")
    for scope in ("production","full"):
        for label in ("arborist10-r9-exact","release-webui"):
            report=load(safe(m8r10dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==0 and report["vulnerabilities"]=={},"R10 zero audit differs")
    m8r9dir=ROOT/PRIOR[-5][0]
    m8r9=load(safe(m8r9dir,"evidence/summary.json"))
    need(m8r9["status"]=="INCOMPLETE" and m8r9["preservation"]=="PASS" and not m8r9["errors"] and
         m8r9["selected_installer_for_review"]=="arborist10-glob-repair" and
         m8r9["zero_audit_installer_candidates"]==["arborist10-glob-repair"] and
         m8r9["stages"]["pacote-adapter-fixtures"]["status"]=="PASS" and
         m8r9["stages"]["wheel-build-install"]["error"]=="fresh application audit not zero: release-manager","R9 disposition differs")
    need(blob(safe(m8r9dir,"driver.py").read_bytes())=="c8e090588c35176229e0fad638b9c5cbe7e8a6fa","R9 driver differs")
    for scope in ("production","full"):
        for label in ("arborist10-glob-repair","release-webui"):
            report=load(safe(m8r9dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==0 and report["vulnerabilities"]=={},"R9 zero audit differs")
        report=load(safe(m8r9dir,"evidence/release-manager-"+scope+"-audit.stdout"))
        need(report["metadata"]["vulnerabilities"]["total"]==report["metadata"]["vulnerabilities"]["high"]==2 and
             set(report["vulnerabilities"])=={"js-yaml","ws"} and
             report["vulnerabilities"]["js-yaml"]["nodes"]==["node_modules/js-yaml"] and
             set(report["vulnerabilities"]["ws"]["nodes"])=={"node_modules/ws","node_modules/express-ws/node_modules/ws"},"R9 manager audit differs")
    m8r8dir=ROOT/PRIOR[-6][0]
    m8r8=load(safe(m8r8dir,"evidence/summary.json"))
    need(m8r8["status"]=="INCOMPLETE" and m8r8["preservation"]=="PASS" and not m8r8["errors"] and
         m8r8["selected_installer_for_review"] is None and m8r8["zero_audit_installer_candidates"]==[] and
         m8r8["stages"]["arborist10-r5-exact"]["candidate_executed"] is False,"R8 disposition differs")
    need(blob(safe(m8r8dir,"driver.py").read_bytes())=="d27ac42cd6dd2ca351e4be224401512fb0b09a41","R8 driver differs")
    for scope in ("production","full"):
        report=load(safe(m8r8dir,"evidence/arborist10-r5-exact-"+scope+"-audit.stdout"))
        counts=report["metadata"]["vulnerabilities"]
        need(counts["total"]==counts["moderate"]==13 and len(report["vulnerabilities"])==13,"R8 audit differs")
        direct={k:v for k,v in report["vulnerabilities"].items() if any(isinstance(x,dict) for x in v["via"])}
        need(set(direct)=={"glob"} and direct["glob"]["nodes"]==["node_modules/glob"] and
             {x["source"] for x in direct["glob"]["via"] if isinstance(x,dict)}=={1255212,1255221},"R8 advisory context differs")
    m8r7dir=ROOT/PRIOR[-7][0]
    m8r7=load(safe(m8r7dir,"evidence/summary.json"))
    need(m8r7["status"]=="INCOMPLETE" and m8r7["preservation"]=="PASS" and not m8r7["errors"] and
         m8r7["selected_installer_for_review"]=="arborist10-r5-exact" and
         m8r7["zero_audit_installer_candidates"]==["arborist10-r5-exact"] and
         "audited narrow installer equivalence" not in m8r7["incomplete_gates"],"R7 disposition differs")
    need(blob(safe(m8r7dir,"driver.py").read_bytes())=="a9213effbac89839ae25b0552aaff2baaf8a831d","R7 driver differs")
    tree_pins={"manager-full":(527,20015,"2aa499090797abe1e28da270c08872d574c6239a1f6729f1ab3856dc1616be3a"),
               "manager-production":(193,11361,"5b76ae233091d96757169e4572fac6a442ae8397123e7d36c0b70e0a852a1c64"),
               "webui-full":(1356,70353,"6de331f06a3c12948d4b5a18c24d37fac6a7b5175714f4b6cd8d24e288ff4716")}
    for label,(count,entries,h) in tree_pins.items():
        row=m8r7["stages"][label]
        receipt=load(safe(m8r7dir,"evidence/"+label+"-tree-equivalence.json"))
        need(row["status"]=="PASS" and row["file_tree_equivalence"] and row["installed_versions"]==count and
             receipt["candidate_entries"]==receipt["control_entries"]==entries and
             receipt["candidate_sha256"]==receipt["control_sha256"]==h and receipt["difference_count"]==0,"R7 equivalence differs: "+label)
    write("accepted-r7-installer.json",{"origin":m8r7dir.name,"trees":tree_pins,"new_execution_credit":False})
    m8r6dir=ROOT/PRIOR[-8][0]
    m8r6=load(safe(m8r6dir,"evidence/summary.json"))
    need(m8r6["status"]=="INCOMPLETE" and m8r6["preservation"]=="PASS" and not m8r6["errors"] and
         m8r6["selected_installer_for_review"]=="arborist10-r5-exact" and
         m8r6["zero_audit_installer_candidates"]==["arborist10-r5-exact"],"R6 disposition differs")
    need(blob(safe(m8r6dir,"driver.py").read_bytes())=="fa2604231a73736b6cffe5684e60928062efd3e5","R6 driver differs")
    for scope in ("production","full"):
        audit=load(safe(m8r6dir,"evidence/arborist10-r5-exact-"+scope+"-audit.stdout"))
        need(audit["vulnerabilities"]=={} and audit["metadata"]["vulnerabilities"]["total"]==0 and "error" not in audit,"R6 zero audit differs")
    need(m8r6["stages"]["pacote-adapter-fixtures"]["status"]=="PASS","R6 fixtures differ")
    for key in ("normal","escape","damaged"):
        need(("PACOTE_FIXTURE_PASS "+key).encode() in safe(m8r6dir,"evidence/pacote-adapter-fixtures.stdout").read_bytes(),"R6 fixture receipt differs")
    for label in ("manager-full","manager-production","webui-full"):
        stderr=safe(m8r6dir,"evidence/"+label+"-reify.stderr").read_bytes()
        need(m8r6["stages"][label]["error"]==label+"-reify failed (exit 1)" and
             b"Cannot read properties of null (reading 'inventory')" in stderr and b"/install.cjs:36:24" in stderr,"R6 wrapper failure differs")
    m8r5dir=ROOT/PRIOR[-9][0]
    m8r5=load(safe(m8r5dir,"evidence/summary.json"))
    need(m8r5["status"]=="INCOMPLETE" and m8r5["preservation"]=="PASS" and not m8r5["errors"] and
         m8r5["selected_installer_for_review"]=="arborist10-global-repair" and
         m8r5["zero_audit_installer_candidates"]==["arborist10-global-repair"],"R5 disposition differs")
    need(blob(safe(m8r5dir,"driver.py").read_bytes())=="4b9ae7a37f4f16a8a0d0a87cbedd200d34787fa3","R5 driver differs")
    for scope in ("production","full"):
        audit=load(safe(m8r5dir,"evidence/arborist10-global-repair-"+scope+"-audit.stdout"))
        need(audit["vulnerabilities"]=={} and audit["metadata"]["vulnerabilities"]["total"]==0 and "error" not in audit,"R5 zero audit differs")
    for label in ("manager-full","manager-production","webui-full"):
        stderr=safe(m8r5dir,"evidence/"+label+"-reify.stderr").read_bytes()
        need(m8r5["stages"][label]["error"]==label+"-reify failed (exit 1)" and
             b"TypeError: extract needs input or file" in stderr and b"/pacote/lib/fetcher.js:389:27" in stderr,"R5 API failure differs")
    m8r4dir=ROOT/PRIOR[-10][0]
    m8r4=load(safe(m8r4dir,"evidence/summary.json"))
    need(m8r4["status"]=="INCOMPLETE" and m8r4["preservation"]=="PASS" and not m8r4["errors"] and
         m8r4["selected_installer_for_review"] is None and m8r4["zero_audit_installer_candidates"]==[] and
         m8r4["stages"]["arborist10-scoped-repair"]["error"]=="residual or unexpected security package: node_modules/pacote/node_modules/tar","R4 disposition differs")
    need(blob(safe(m8r4dir,"driver.py").read_bytes())=="e349a8e2b6c237989623516521d58e6a5c243245","R4 driver differs")
    r4graph={}
    for n,h in (("package.json","fafd47079afb43fd5adb51cc25348e7db3d0b2c97fd769cc3a21ccc15177b8b9"),
                ("package-lock.json","f633f2fec64da65b78b15d557febc98f69ffe11b88a61cc07edbac047f959796")):
        raw=safe(m8r4dir,"evidence/arborist10-scoped-repair/"+n).read_bytes()
        need(sha(raw)==h,"R4 graph differs")
        r4graph[n]=json.loads(raw)
    r4pkgs=r4graph["package-lock.json"]["packages"]
    need(r4pkgs["node_modules/minimatch"]["version"]=="11.0.31" and
         r4pkgs["node_modules/tar"]["version"]=="8.2.3" and
         r4pkgs["node_modules/pacote/node_modules/tar"]["version"]=="7.5.24","R4 residual context differs")
    m8r3dir=ROOT/PRIOR[-11][0]
    m8r3=load(safe(m8r3dir,"evidence/summary.json"))
    need(m8r3["status"]=="INCOMPLETE" and m8r3["preservation"]=="PASS" and not m8r3["errors"] and
         m8r3["selected_installer_for_review"] is None and m8r3["zero_audit_installer_candidates"]==[],"R3 disposition differs")
    need(blob(safe(m8r3dir,"driver.py").read_bytes())=="119edd6cab0858b35cd675800d8ef2be5b5c11ad","R3 driver differs")
    for label,total in (("arborist9",13),("arborist10",3)):
        for scope in ("production","full"):
            report=load(safe(m8r3dir,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need(report["metadata"]["vulnerabilities"]["total"]==total and len(report["vulnerabilities"])==total,"R3 audit differs")
            if label=="arborist10":
                need(set(report["vulnerabilities"])=={"@npmcli/arborist","minimatch","tar"} and
                     report["vulnerabilities"]["minimatch"]["nodes"]==["node_modules/minimatch"] and
                     report["vulnerabilities"]["tar"]["nodes"]==["node_modules/pacote/node_modules/tar"],"R3 residual paths differ")
    m8r2dir=ROOT/PRIOR[-12][0]
    m8r2=load(safe(m8r2dir,"evidence/summary.json"))
    need(m8r2["status"]=="INCOMPLETE" and m8r2["preservation"]=="PASS" and not m8r2["errors"] and
         m8r2["milestone7_incomplete_gates"]==["browser"] and
         m8r2["zero_direct_advisory_npm_candidates"]==[],"M8 R2 disposition differs")
    need(blob(safe(m8r2dir,"driver.py").read_bytes())=="fd53bb29e847145c1a65aef3ad9dc0b062327878","M8 R2 driver differs")
    for label in ("bundled-toolchain-audit","npm-major11","npm-latest"):
        need(m8r2["stages"][label]["matching_advisory_instances"]==40,"prior npm advisory count differs")
    retention=load(safe(m8r2dir,"evidence/storage-retention.json"))
    for row in retention["retained_candidates"]:
        p=safe(ROOT,row["path"])
        need(p.stat().st_size==row["bytes"],"retained archive size differs")
        reference(p,row["sha256"])
    boundary=load(safe(m8r2dir,"evidence/wheel-runtime-toolchain-boundary.json"))
    need(not boundary["standalone_npm_cli_entries"] and not boundary["standalone_npm_package_manifests"],"wheel boundary differs")
    write("accepted-m8r2.json",{"origin":m8r2dir.name,"wheel_boundary":boundary,
          "runtime":m8r2["stages"]["installed-runtime"],"previous_npm_matches":40,
          "node_release":m8r2["stages"]["node24-release-metadata"],"new_execution_credit":False})
    r4dir=ROOT/PRIOR[-13][0]
    r4=load(safe(r4dir,"evidence/summary.json"))
    need(blob(safe(r4dir,"driver.py").read_bytes())=="7dd5e73e366e0022b61ac70458100415a3207f02","R4 driver differs")
    need(r4["status"]=="INCOMPLETE" and r4["preservation"]=="PASS" and
         r4["incomplete_gates"]==["browser"] and not r4["errors"] and
         r4["stages"]["installed-runtime"]["status"]=="PASS" and
         r4["stages"]["installed-runtime"]["installed_hpo"] and r4["stages"]["installed-runtime"]["static_routes"] and
         r4["stages"]["installed-runtime"]["runtime_config_isolated"] and
         r4["stages"]["installed-runtime"]["browser"]["status"]=="BLOCKED","R4 disposition differs")
    r4log=safe(r4dir,"evidence/installed-hpo-browser.stdout").read_text()
    need("WRITABLE_CONFIG_READONLY_VENV PASS" in r4log and "INSTALLED_PROVENANCE PASS" in r4log and
         "INSTALLED_STATIC_ROUTES PASS" in r4log and '"final_metrics": [14, 15, 24, 25, 34, 35]' in r4log and
         "Experiment stopped." in r4log,"R4 runtime evidence differs")
    write("accepted-r4-runtime.json",{"origin":r4dir.name,"installed_runtime":r4["stages"]["installed-runtime"],
          "wheel":r4["stages"]["wheel-build-install"],"new_execution_credit":False})
    prior=ROOT/PRIOR[-14][0]
    prev=load(safe(prior,"evidence/summary.json"))
    need(blob(safe(prior,"driver.py").read_bytes())=="e84245ddc870212530428debc55eff8321b9b58e","R3 driver differs")
    need(prev["status"]=="INCOMPLETE" and prev["preservation"]=="PASS" and not prev["errors"] and
         prev["incomplete_gates"]==["installed-runtime","browser"],"R3 disposition differs")
    need(b"Read-only file system: '/venv/nni'" in safe(prior,"evidence/installed-hpo-browser.stderr").read_bytes() and
         b"INSTALLED_PROVENANCE PASS" in safe(prior,"evidence/installed-hpo-browser.stdout").read_bytes(),"R3 runtime failure differs")
    need(prev["stages"]["manager-integration"]["status"]=="PASS" and
         prev["stages"]["wheel-build-install"]["status"]=="PASS" and
         prev["stages"]["manager-full-compiler"]["status"]=="PASS" and
         prev["stages"]["manager-production-compiler"]["status"]=="PASS","R3 build gates differ")
    for label in ("html-static","cache-ready-webui-audits","manager-audits"):
        row=prev["stages"][label]
        need(row["status"]=="COLLECTED" and all(row["audits"][scope]["counts"]["total"]==0 and
             row["audits"][scope]["exit"]==0 for scope in ("production","full")),"R3 audit differs: "+label)
    for label in ("html-static","cache-ready-webui","manager-exact"):
        for scope in ("production","full"):
            name=label+"-"+scope+"-audit.stdout"
            report=load(safe(prior,"evidence/"+name))
            need(report["vulnerabilities"]=={} and report["metadata"]["vulnerabilities"]["total"]==0 and "error" not in report,"R3 audit report differs")
            shutil.copyfile(safe(prior,"evidence/"+name),E/("prior-"+name))
    write("accepted-prior-gates.json",{"origin":prior.name,"manager":prev["stages"]["manager-integration"],
          "webui":prev["stages"]["selected-build"],"wheel":prev["stages"]["wheel-build-install"],
          "audits":{k:prev["stages"][k] for k in ("html-static","cache-ready-webui-audits","manager-audits")},
          "fresh_audit_this_run":False,"new_build_credit":False})
    runner=SCRATCH/"runner"
    runner.mkdir()
    installed=runner/"installed-python"
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","PIP_CONFIG_FILE":"/dev/null","PIP_NO_INDEX":"1",
         "PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    def reinstall():
        wheel=load(safe(prior,"evidence/wheel-identity.json"))
        need(wheel["sha256"]=="1bcb0370ed5035315fdcf6e7007f3584b694277e1738390699e0b0f9cf6a63cd" and
             wheel["name"]=="nni-999.0.0-py3-none-linux_x86_64.whl" and wheel["bytes"]==77618472 and
             wheel["members"]==11304 and wheel["production_versions"]==193,"wheel receipt differs")
        original=safe(prior,"scratch/runner/wheel-dist/"+wheel["name"])
        need(original.stat().st_size==wheel["bytes"] and digest(original)==wheel["sha256"],"R3 wheel bytes differ")
        whl=reference(original,wheel["sha256"])  # read existing immutable reference; no duplicate wheel
        import csv,io
        lock=json.loads(git("show",PARENT+":"+MANAGER+"package-lock.json"))
        inventory=load(safe(prior,"evidence/selected-build-build-inventory.json"))
        with zipfile.ZipFile(whl) as w:
            names=w.namelist()
            need(len(names)==len(set(names))==11304 and w.testzip() is None,"wheel integrity differs")
            need(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe wheel member")
            record=[n for n in names if n.endswith(".dist-info/RECORD")]
            need(len(record)==1,"wheel RECORD missing")
            rows=list(csv.reader(io.StringIO(w.read(record[0]).decode())))
            need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
            for n,h,size in rows:
                if n==record[0]:
                    need(not h and not size,"RECORD self entry differs")
                    continue
                data=w.read(n)
                need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs: "+n)
            checked=0
            for loc,v in lock["packages"].items():
                if not loc: continue
                n="nni_node/"+loc+"/package.json"
                if v.get("dev"):
                    need(n not in names,"dev package in wheel")
                else:
                    need(json.loads(w.read(n))["version"]==v["version"],"wheel package differs")
                    checked+=1
            need(checked==193 and len(inventory)==84,"wheel component count differs")
            for x in inventory:
                need(sha(w.read("nni_node/static/"+x["path"]))==x["sha256"],"wheel WebUI asset differs")
            node_sha=sha(w.read("nni_node/node"))
            manifests=[]
            for loc,v in lock["packages"].items():
                if not loc or v.get("dev"):
                    continue
                n="nni_node/"+loc+"/package.json"
                obj=json.loads(w.read(n))
                if obj.get("name") in ("npm","promzard","init-package-json"):
                    manifests.append({"path":n,"name":obj["name"],"version":obj.get("version")})
            cli_entries=[n for n in names if n.startswith("nni_node/") and
                         (n.endswith("/npm/bin/npm-cli.js") or n.endswith("/npm/bin/npx-cli.js")
                          or n in ("nni_node/npm","nni_node/npx","nni_node/bin/npm","nni_node/bin/npx"))]
            need(not manifests and not cli_entries,"standalone npm dependency present in wheel")
            write("wheel-runtime-toolchain-boundary.json",{"node_sha256":node_sha,
                "standalone_npm_package_manifests":manifests,"standalone_npm_cli_entries":cli_entries,
                "native_addons":[n for n in names if n.startswith("nni_node/") and n.endswith(".node")],
                "scope":"embedded Node and exact production manager; not Node binary security clearance"})
        # Reinstall exact local wheelhouse, never reuse the old executable venv.
        wheelhouse=prior/"scratch/runner/python-wheelhouse"
        need(wheelhouse.is_dir() and not wheelhouse.is_symlink(),"reference wheelhouse unavailable")
        receipt=load(safe(prior,"evidence/python-wheelhouse-inventory.json"))
        need(receipt and len({x["name"] for x in receipt})==len(receipt),"wheelhouse receipt differs")
        need({p.name for p in wheelhouse.iterdir()}=={x["name"] for x in receipt},"reference wheelhouse membership differs")
        for x in receipt:
            n=x["name"]
            need(Path(n).name==n and n.endswith(".whl"),"unsafe wheelhouse name")
            p=safe(prior,"scratch/runner/python-wheelhouse/"+n)
            need(p.stat().st_size==x["bytes"] and digest(p)==x["sha256"],"wheelhouse bytes differ: "+n)
            reference(p,x["sha256"])
        req=runner/"required.txt"
        raw=git("show",PARENT+":dependencies/required.txt")
        need(blob(raw)=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
        req.write_bytes(raw)
        need(shutil.disk_usage(ROOT).free>=2*1024**3,"less than 2 GiB free before temporary Python environment; free more space")
        command("installed-venv",[sys.executable,"-m","venv",installed],runner,env,seconds=180)
        ip=installed/"bin/python"
        command("installed-python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,"--only-binary=:all:","-r",req],runner,env,seconds=300)
        command("install-wheel",[ip,"-m","pip","install","--no-index","--no-deps",whl],runner,env,seconds=180)
        command("installed-pip-check",[ip,"-m","pip","check"],runner,env)
        _,freeze=command("installed-pip-freeze",[ip,"-m","pip","freeze"],runner,env)
        def canonical(raw):
            # pip freeze direct URL for NNI points to the verified reference wheel.
            lines=raw.decode().splitlines()
            return sorted("nni==999.0.0" if l.startswith("nni @ file://") else l for l in lines)
        need(canonical(freeze.read_bytes())==canonical(safe(prior,"evidence/installed-pip-freeze.stdout").read_bytes()),"installed Python package freeze differs")
        write("reused-wheel-identity.json",{**wheel,"node_sha256":node_sha,"wheelhouse_files":len(receipt),"new_build_credit":False})
        write("python-wheelhouse-inventory.json",receipt)
        return {"status":"PASS","wheel_sha256":wheel["sha256"],"production_versions":checked,
                "webui_bytes_verified":True,"new_build_credit":False,"offline_reinstall":True}
    browser_available=any(shutil.which(n,path="/usr/bin:/bin") for n in ("chromium","chromium-browser","google-chrome","google-chrome-stable"))
    RESULT["stages"]["prior-wheel-build-install"]={**m8r2["stages"]["wheel-build-install"],"prior_evidence":m8r2dir.name,"new_execution_credit":False}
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
        browser=None
        for name in ("chromium","chromium-browser","google-chrome","google-chrome-stable"):
            q=shutil.which(name,path="/usr/bin:/bin")
            if q:
                resolved=Path(q).resolve()
                if resolved.is_relative_to(Path("/usr")):
                    browser=q;break
                if resolved.is_relative_to(Path("/opt/google/chrome")):
                    base+=["--ro-bind","/opt/google/chrome","/opt/google/chrome"]
                    browser=q;break
        if browser:
            base+=["--setenv","NNI_BROWSER",browser]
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
    RESULT["stages"]["prior-installed-runtime"]={**m8r2["stages"]["installed-runtime"],"prior_evidence":m8r2dir.name,"new_execution_credit":False}

    # Separate toolchain investigation from browser availability. Only the
    # already SHA-pinned Node/npm is executed; candidate archives are data.
    toolhome=SCRATCH/"tool-home"
    toolhome.mkdir()
    toolcache=SCRATCH/"node-cache"
    toolcache.mkdir()
    def prepare_toolchain():
        helper=git("show",PARENT+":modernization/environment/node_toolchain.py")
        need(blob(helper)==SOURCE_PINS["modernization/environment/node_toolchain.py"],"toolchain helper differs")
        script=E/"node_toolchain.py"
        script.write_bytes(helper)
        for dirname,_,_ in reversed(PRIOR):
            p=ROOT/dirname/"scratch/node-cache"/ARCHIVE
            if p.is_file() and not p.is_symlink() and digest(p)==ARCHIVE_SHA:
                reference(p,ARCHIVE_SHA)
                os.link(p,toolcache/ARCHIVE)  # same diagnostics filesystem; no archive copy
                break
        need((toolcache/ARCHIVE).is_file(),"verified prior Node archive unavailable")
        need(shutil.disk_usage(ROOT).free>=1024**3,"less than 1 GiB free before temporary Node extraction")
        command("verified-previous-node",[sys.executable,"-I","-B","-c",
            "import runpy,sys; runpy.run_path(sys.argv[1])['ensure_toolchain'](sys.argv[2])",
            script,toolcache],SCRATCH,env,seconds=300)
        return {"status":"PASS","archive_sha256":ARCHIVE_SHA,"node":"24.23.0","npm":"11.21.3"}
    attempt("verified-previous-toolchain",prepare_toolchain)
    node_root=toolcache/"node-v24.23.0-linux-x64"
    node=node_root/"bin/node"
    cli=node_root/"lib/node_modules/npm/bin/npm-cli.js"
    for n in ("user.npmrc","global.npmrc"):
        (toolhome/n).touch()
    toolenv={"HOME":str(toolhome),"PATH":str(node_root/"bin")+":/usr/bin:/bin","LANG":"C.UTF-8",
             "npm_config_registry":"https://registry.npmjs.org/","npm_config_ignore_scripts":"true",
             "npm_config_cache":str(toolhome/"cache"),"npm_config_userconfig":str(toolhome/"user.npmrc"),
             "npm_config_globalconfig":str(toolhome/"global.npmrc"),"npm_config_fund":"false",
             "npm_config_update_notifier":"false","npm_config_fetch_retries":"0","npm_config_fetch_timeout":"20000"}
    def npm(label,args,cwd):
        need(RESULT["stages"]["verified-previous-toolchain"]["status"]=="PASS","verified old toolchain unavailable")
        return command(label,[node,cli,*args],cwd,toolenv,seconds=65)
    def bundled_audit(label, inventory_root, npm_version):
        # Enumerate actual package roots, not arbitrary package.json fixtures in tests.
        inventory = []
        def visit_modules(root):
            if not root.is_dir():
                return
            need(not root.is_symlink(), "symlinked node_modules inventory root")
            for child in sorted(root.iterdir()):
                if child.name.startswith("."):
                    continue
                if child.name.startswith("@"):
                    need(not child.is_symlink(), "symlinked scope")
                    for scoped in sorted(child.iterdir()):
                        visit_package(scoped)
                else:
                    visit_package(child)
        def visit_package(p):
            if not p.is_dir():
                return
            need(not p.is_symlink(), "symlinked bundled package: " + str(p))
            package = p / "package.json"
            need(package.is_file() and not package.is_symlink(), "missing bundled package manifest: " + str(p))
            data = load(package)
            need(isinstance(data.get("name"), str) and isinstance(data.get("version"), str), "invalid bundled package identity")
            inventory.append({"path": p.relative_to(inventory_root).as_posix(), "name": data["name"],
                              "version": data["version"], "manifest_sha256": digest(package)})
            visit_modules(p / "node_modules")
        visit_modules(inventory_root)
        need(any(x["name"] == "npm" and x["version"] == npm_version for x in inventory), "bundled npm identity missing")
        need(any(x["name"] == "node-gyp" for x in inventory), "bundled node-gyp missing")
        write(label + "-inventory.json", inventory)
        names = {}
        for row in inventory:
            names.setdefault(row["name"], set()).add(row["version"])
        body = json.dumps({k: sorted(v) for k, v in sorted(names.items())}).encode()
        (E / (label + "-request.json")).write_bytes(body)
        # Public package names/versions only; no local paths, credentials or user data.
        url = "https://registry.npmjs.org/-/npm/v1/security/advisories/bulk"
        class NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *args, **kwargs):
                raise RuntimeError("unexpected advisory endpoint redirect")
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
        request = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json",
                                         "Accept": "application/json"}, method="POST")
        with opener.open(request, timeout=25) as response:
            need(response.geturl() == url and response.status == 200, "advisory endpoint response differs")
            raw = response.read(32 * 1024 * 1024 + 1)
        need(len(raw) <= 32 * 1024 * 1024, "oversize advisory response")
        (E / (label + "-response.json")).write_bytes(raw)
        reports = json.loads(raw)
        need(isinstance(reports, dict) and set(reports) <= set(names), "invalid bulk advisory response")
        # Use only the bundled, archive-verified semver implementation to match
        # exact installed versions. This is not a transitive meta-vulnerability audit.
        semver = node_root / "lib/node_modules/npm/node_modules/semver"
        need(semver.is_dir() and not semver.is_symlink(), "bundled semver missing")
        script = SCRATCH / "match.cjs"
        script.write_text("""
const fs=require('node:fs');const semver=require(process.argv[2]);
const inv=JSON.parse(fs.readFileSync(process.argv[3],'utf8'));
const reports=JSON.parse(fs.readFileSync(process.argv[4],'utf8'));
const hits=[];
for(const row of inv){
 if(!semver.valid(row.version))throw Error('invalid version: '+row.name);
 const advisories=reports[row.name]||[];
 if(!Array.isArray(advisories))throw Error('invalid advisories: '+row.name);
 for(const a of advisories){
  if(typeof a.vulnerable_versions!=='string'||!semver.validRange(a.vulnerable_versions))throw Error('invalid advisory range: '+row.name);
  if(semver.satisfies(row.version,a.vulnerable_versions,{includePrerelease:true}))hits.push({...row,advisory:a});
 }
}
console.log(JSON.stringify(hits));
""")
        _, output = command(label + "-match", [node, script, semver,
            E / (label + "-inventory.json"), E / (label + "-response.json")], SCRATCH, toolenv, seconds=60)
        hits = load(output)
        counts = {}
        for hit in hits:
            level = hit["advisory"].get("severity", "unknown")
            counts[level] = counts.get(level, 0) + 1
        return {"status": "COLLECTED", "package_instances": len(inventory), "unique_names": len(names),
                "matching_advisory_instances": len(hits), "severity_counts": counts,
                "affected_package_paths": sorted({x["path"] for x in hits}),
                "scope": "exact installed bundled npm/global package advisories; not Node binary CVEs or npm metavulnerabilities"}
    RESULT["stages"]["bundled-toolchain-audit"]={**m8r2["stages"]["bundled-toolchain-audit"],"prior_evidence":m8r2dir.name}


    # Query release metadata only. An official release candidate is not yet a
    # trusted replacement: signed release checksum review is a separate step.
    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, *args, **kwargs):
            raise RuntimeError("unexpected redirect")
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
    def fetch(url, max_bytes):
        with opener.open(url, timeout=30) as response:
            need(response.geturl() == url and response.status == 200, "unexpected response")
            data = response.read(max_bytes + 1)
        need(len(data) <= max_bytes, "response exceeds limit")
        return data
    def node_releases():
        raw = fetch("https://nodejs.org/dist/index.json", 16 * 1024 * 1024)
        releases = json.loads(raw)
        rows = [r for r in releases if re.fullmatch(r"v24\.\d+\.\d+", r["version"])
                and "linux-x64" in r.get("files", [])]
        need(rows, "no official Node 24 releases")
        rows.sort(key=lambda r: tuple(map(int, r["version"][1:].split("."))), reverse=True)
        write("node24-release-index.json", rows)
        latest = rows[0]
        version = latest["version"]
        sums = fetch("https://nodejs.org/dist/" + version + "/SHASUMS256.txt", 1024 * 1024)
        (E / "node24-latest-checksums.txt").write_bytes(sums)
        filename = "node-" + version + "-linux-x64.tar.xz"
        hits = [l.split()[0] for l in sums.decode().splitlines() if l.split()[-1:] == [filename]]
        need(len(hits) == 1 and re.fullmatch(r"[a-f0-9]{64}", hits[0]), "checksum not unique")
        result={"status":"COLLECTED","latest":latest,"archive_sha256":hits[0],
                "checksum_signature_verified":False,"archive_executed":False}
        sig=fetch("https://nodejs.org/dist/"+version+"/SHASUMS256.txt.sig",1024*1024)
        sigfile=E/"node24-latest-checksums.sig"
        sigfile.write_bytes(sig)
        key=os.environ.get("NNI_TRUSTED_NODE_RELEASE_KEYRING")
        if not key:
            result["signature_status"]="BLOCKED_NO_TRUSTED_KEYRING"
            return result
        keyfile=Path(key).expanduser().resolve(strict=True)
        need(keyfile.is_file() and keyfile.stat().st_size<=16*1024*1024,"invalid trusted keyring")
        private=SCRATCH/"gpg-home"
        private.mkdir(mode=0o700)
        keycopy=private/"trusted-release.gpg"
        shutil.copyfile(keyfile,keycopy)
        write("trusted-release-keyring-identity.json",{"sha256":digest(keycopy),"trust_source":"explicit maintainer-provided keyring"})
        _,verification=command("node-release-signature",["/usr/bin/gpgv","--homedir",private,"--keyring",keycopy,
                "--status-fd","1",sigfile,E/"node24-latest-checksums.txt"],SCRATCH,toolenv,seconds=45)
        need("[GNUPG:] VALIDSIG " in verification.read_text(),"valid signature marker missing")
        result["checksum_signature_verified"]=True
        result["signature_status"]="PASS"
        archive=SCRATCH/filename
        raw=fetch("https://nodejs.org/dist/"+version+"/"+filename,128*1024*1024)
        need(sha(raw)==hits[0],"signed release archive checksum differs")
        archive.write_bytes(raw)
        archive=retain_archive(archive,hits[0],"signed-node-release","gpgv trusted keyring and signed SHA-256")
        result["retained_archive"]=archive.relative_to(ROOT).as_posix()
        result["archive_bytes"]=len(raw)
        result["archive_verified"]=True
        extraction=SCRATCH/"new-node-inspection"
        extraction.mkdir()
        rootname=filename.removesuffix(".tar.xz")
        import posixpath
        with tarfile.open(archive,"r:xz") as tar:
            members=tar.getmembers()
            need(len(members)<=100000 and sum(m.size for m in members)<=512*1024*1024,"Node archive extraction bound exceeded")
            seen=set()
            for member in members:
                p=PurePosixPath(member.name)
                need(p.parts and p.parts[0]==rootname and not p.is_absolute() and ".." not in p.parts and member.name not in seen,"unsafe Node archive path")
                seen.add(member.name)
                if member.issym() or member.islnk():
                    q=PurePosixPath(member.linkname)
                    target=posixpath.normpath(posixpath.join(posixpath.dirname(member.name),member.linkname) if member.issym() else member.linkname)
                    need(not q.is_absolute() and (target==rootname or target.startswith(rootname+"/")),"unsafe Node archive link")
                else:
                    need(member.isfile() or member.isdir(),"unsupported Node archive entry")
            tar.extractall(extraction,members=members,filter="data")
        newroot=extraction/rootname
        result["node_binary_sha256"]=digest(newroot/"bin/node")
        result["bundled_npm_version"]=load(newroot/"lib/node_modules/npm/package.json")["version"]
        need(result["bundled_npm_version"]==latest["npm"],"release npm metadata differs")
        if RESULT["stages"]["verified-previous-toolchain"]["status"]=="PASS":
            attempt("signed-node-bundled-audit",lambda:bundled_audit("signed-node-bundled",newroot/"lib/node_modules",latest["npm"]))
        return result
    if os.environ.get("NNI_TRUSTED_NODE_RELEASE_KEYRING"):
        attempt("node24-release-metadata",node_releases)
    else:
        RESULT["stages"]["node24-release-metadata"]={**m8r2["stages"]["node24-release-metadata"],"prior_evidence":m8r2dir.name}

    # Download public npm registry packages with exact integrity verification;
    # unpack only regular files/directories from the expected package/ root.
    # No candidate npm CLI or lifecycle code runs.
    registry = {}
    def resolve(label, name, spec):
        _, out = npm("versions-" + label, ["view", name + "@" + spec, "version", "--json"], SCRATCH)
        versions = load(out)
        if isinstance(versions, str):
            versions = [versions]
        versions = [v for v in versions if isinstance(v, str) and re.fullmatch(r"\d+\.\d+\.\d+", v)]
        need(versions, "no stable version for " + label)
        version = max(versions, key=lambda x: tuple(map(int, x.split("."))))
        _, out = npm("registry-" + label, ["view", name + "@" + version, "version", "dist.integrity",
                    "dist.tarball", "engines", "dependencies", "peerDependencies", "--json"], SCRATCH)
        info = load(out)
        url = info.get("dist.tarball", "")
        integrity = info.get("dist.integrity", "")
        need(info.get("version") == version and url.startswith("https://registry.npmjs.org/")
             and integrity.startswith("sha512-"), "invalid registry identity: " + label)
        registry[label] = {"name": name, "version": version, "resolved": url,
                           "integrity": integrity, "metadata": info}
        return registry[label]
    def npm_candidate(label, spec):
        meta = resolve(label, "npm", spec)
        package_root = SCRATCH / label
        package_root.mkdir()
        archive = package_root / "npm.tgz"
        raw = fetch(meta["resolved"], 64 * 1024 * 1024)
        need("sha512-" + base64.b64encode(hashlib.sha512(raw).digest()).decode() == meta["integrity"],
             "npm archive SRI differs")
        archive.write_bytes(raw)
        archive=retain_archive(archive,sha(raw),"npm-registry-candidate","registry SHA-512 SRI; not security acceptance")
        write(label+"-archive-retention.json",{"version":meta["version"],"registry_integrity":meta["integrity"],"path":archive.relative_to(ROOT).as_posix(),"sha256":sha(raw)})
        extraction = package_root / "unpacked"
        extraction.mkdir()
        with tarfile.open(archive, "r:gz") as tar:
            members = tar.getmembers()
            need(len(members) <= 50000 and sum(m.size for m in members) <= 256 * 1024 * 1024,
                 "npm archive extraction limits exceeded")
            seen = set()
            for m in members:
                rel = PurePosixPath(m.name)
                need(rel.parts and rel.parts[0] == "package" and not rel.is_absolute() and ".." not in rel.parts
                     and (m.isfile() or m.isdir()) and m.name not in seen, "unsafe npm archive member")
                seen.add(m.name)
            tar.extractall(extraction, members=members, filter="data")
        modules = package_root / "node_modules"
        modules.mkdir()
        (extraction / "package").rename(modules / "npm")
        package = load(modules / "npm/package.json")
        need(package["name"] == "npm" and package["version"] == meta["version"], "npm tarball identity differs")
        result = bundled_audit(label, modules, meta["version"])
        result.update({"version": meta["version"], "archive_sha256": sha(raw),
                       "retained_archive":archive.relative_to(ROOT).as_posix(),
                       "registry_integrity": meta["integrity"], "candidate_executed": False,
                       "engines": package.get("engines")})
        return result

    # A full npm CLI is not needed to populate a locked dependency tree.
    # Test the underlying Arborist library as a narrowly scoped alternative.
    # The existing npm CLI is used ONLY to resolve/audit/install the candidate
    # tool graph with scripts disabled. No candidate code executes until both
    # audit projections are zero and the lifecycle inventory is empty.
    for label in ("npm-major11","npm-latest"):
        RESULT["stages"][label]={**m8r2["stages"][label],"prior_evidence":m8r2dir.name}
    toolenv["npm_config_audit_level"]="low"
    toolenv["npm_config_strict_peer_deps"]="true"
    toolenv["npm_config_legacy_peer_deps"]="false"
    toolenv["npm_config_force"]="false"
    toolenv["npm_config_fetch_retries"]="1"
    def audit_graph(label,p):
        hashes={n:digest(p/n) for n in PINS}
        audits={}
        for scope in ("production","full"):
            flags=["--omit=dev"] if scope=="production" else []
            rc,out=command(label+"-"+scope+"-audit",[node,cli,"audit","--package-lock-only","--json",*flags],
                           p,toolenv,seconds=90,accepted=(0,1))
            report=load(out)
            need("error" not in report and isinstance(report["vulnerabilities"],dict),"invalid audit")
            counts=report["metadata"]["vulnerabilities"]
            observed={k:0 for k in ("critical","high","moderate","low","info")}
            for v in report["vulnerabilities"].values():
                observed[v["severity"]]+=1
            need(all(observed[k]==counts[k] for k in observed) and sum(observed.values())==counts["total"] and
                 rc==(1 if counts["total"] else 0),"audit counts/exit differ")
            audits[scope]={"counts":counts,"exit":rc}
        need(hashes=={n:digest(p/n) for n in hashes},"audit changed graph")
        return audits
    def guard_tool(p,manifest):
        need(load(p/"package.json")==manifest,"tool manifest changed")
        lock=load(p/"package-lock.json")
        pkgs=lock["packages"]
        need(pkgs[""].get("dependencies")==manifest["dependencies"],"tool root mismatch")
        need(not any(v.get("hasInstallScript") or v.get("link") for v in pkgs.values()),"tool lifecycle or link not admitted")
        forbidden={"npm","promzard","init-package-json"}
        for k,v in pkgs.items():
            if not k:
                continue
            name=k.rsplit("node_modules/",1)[-1]
            need(name not in forbidden,"full CLI/interactive initializer in tool graph")
            u=urlsplit(v.get("resolved",""))
            need(u.scheme=="https" and u.netloc=="registry.npmjs.org" and not u.query and not u.fragment and
                 u.path.endswith(".tgz") and str(v.get("integrity","")).startswith("sha512-"),"tool package lacks registry identity: "+k)
        return lock
    def export_tool(label,p):
        target=E/label
        target.mkdir()
        for n in PINS:
            shutil.copyfile(p/n,target/n)
    tools={}




    # Independent fresh audits, including minimal manager repair candidate.
    # The published topic and WebUI inputs remain unchanged.
    mgr={n:git("show",PARENT+":"+MANAGER+n) for n in PINS}
    for n,(h,oid) in PINS.items():
        need(sha(mgr[n])==h and blob(mgr[n])==oid,"manager lock identity differs")
    original_mgr=dict(mgr)
    r2dir=ROOT/"milestone7-integrated-wheel-browser-r2-jx9zqybp"
    web={n:safe(r2dir,"evidence/cache-ready-webui/"+n).read_bytes() for n in PINS}
    need(sha(web["package.json"])=="14fe00ff4f1949e025d1f1ffbf9b0c3f3de3b53b518582030ecb1f8f3a19a75a" and
         sha(web["package-lock.json"])=="7fef0af70a85725a3e00c8746cfe8b42a108cfc9c3a8efba57e37b3aa81edd7c","WebUI lock identity differs")
    def audit_application(label,files):
        work=SCRATCH/(label+"-audit-input")
        work.mkdir()
        for n,raw in files.items():
            (work/n).write_bytes(raw)
        audits=audit_graph(label,work)
        need(all((work/n).read_bytes()==raw for n,raw in files.items()),"application audit changed input")
        return {"status":"COLLECTED","audits":audits,"inputs":{n:sha(raw) for n,raw in files.items()}}

    manager_repairs={"node_modules/js-yaml":("js-yaml","4.3.2","4.3.3"),
                     "node_modules/ws":("ws","8.23.1","8.23.4"),
                     "node_modules/express-ws/node_modules/ws":("ws","7.5.14","7.5.16")}
    def repair_manager():
        p=SCRATCH/"manager-security-repair"
        p.mkdir()
        manifest=json.loads(original_mgr["package.json"])
        lock=json.loads(original_mgr["package-lock.json"])
        old=lock["packages"]
        need(lock["lockfileVersion"]==2,"manager lockfile version differs from exact v2 baseline")
        need(isinstance(lock.get("dependencies"),dict),"manager legacy dependency representation missing")
        need(manifest["dependencies"]["js-yaml"]=="4.3.2","manager js-yaml manifest differs")
        need(manifest["dependencies"]["ws"]=="^8.13.0","manager ws manifest differs")
        need(old["node_modules/express-ws"]["version"]=="5.0.2","manager express-ws identity differs")
        def legacy_record(graph,loc):
            segments=loc.removeprefix("node_modules/").split("/node_modules/")
            table=graph["dependencies"]
            for name in segments[:-1]:
                table=table[name]["dependencies"]
            return table,segments[-1]
        for loc,(_,before,_) in manager_repairs.items():
            table,key=legacy_record(lock,loc)
            need(table[key]["version"]==before and all(table[key][k]==old[loc][k] for k in ("version","resolved","integrity")),"legacy lock identity differs: "+loc)
        write("manager-repair-context.json",{"lockfileVersion":2,"dual_representation":True,
              "original_manifest_sha256":sha(original_mgr["package.json"]),
              "original_lock_sha256":sha(original_mgr["package-lock.json"]),
              "repair_paths":list(manager_repairs)})
        manifest["dependencies"]["js-yaml"]="4.3.3"
        manifest["dependencies"]["ws"]="8.23.4"
        need(manifest["dependencies"]["express-ws"]=="^5.0.2","express-ws direct spec differs")
        need(not any(k=="express-ws" or k.startswith("express-ws@") for k in manifest["overrides"]),"existing express-ws override")
        # npm forbids a direct override that changes the raw dependency spec.
        # Match the direct range, preserve the locked parent identity, and
        # override only its nested ws dependency.
        manifest["overrides"]["express-ws@^5.0.2"]={"ws":"7.5.16"}
        identities={}
        prior_seed=load(safe(m8r11dir,"evidence/manager-repair-seed.json"))
        need(prior_seed["source_sha256"]==sha(original_mgr["package-lock.json"]) and
             prior_seed["evicted_in_both_lock_v2_representations"] is True and
             set(prior_seed["identities"])==set(manager_repairs),"R11 metadata receipt differs")
        for i,(loc,(name,before,after)) in enumerate(manager_repairs.items()):
            need(old[loc]["version"]==before,"old manager package differs")
            md=load(safe(m8r11dir,"evidence/manager-repair-metadata-"+str(i)+".stdout"))
            url="https://registry.npmjs.org/"+name+"/-/"+name+"-"+after+".tgz"
            need(md["version"]==after and md["dist.tarball"]==url and md["dist.integrity"].startswith("sha512-"),"registry repair identity differs")
            identities[loc]=(after,url,md["dist.integrity"])
            need(list(identities[loc])==prior_seed["identities"][loc],"R11 registry identity differs")
        write("manager-repair-registry-identities.json",{"origin":m8r11dir.name,"identities":identities,"fresh_metadata_queries":False})

        # R12 completed resolution with the correct override. Reuse its
        # exact output rather than repeating discovery or seed regeneration.
        for n,h in (("package.json","80d7a997587ad2442259319f66fa1e6039e2a9f3c984898a7c7290478a428f0c"),
                    ("package-lock.json","b0a79f91bce4be5525c2557d92b39588d9372341e35f94b636f756a609951cc6")):
            raw=safe(m8r12dir,"evidence/manager-security-repair/"+n).read_bytes()
            need(sha(raw)==h,"exact R12 manager graph differs")
            (p/n).write_bytes(raw)
        need(load(p/"package.json")==manifest,"R12 candidate manifest differs from exact proposal")
        write("manager-repair-reused-resolution.json",{"origin":m8r12dir.name,"inputs":{n:digest(p/n) for n in PINS},
              "initial_resolution_exit":0,"root_override_preflight":"PASS","new_resolution_credit":False})
        export_tool("manager-security-repair",p)
        final=load(p/"package-lock.json")
        new=final["packages"]
        delta=[{"path":k,"before":old.get(k),"after":new.get(k)} for k in sorted(set(old)|set(new)) if old.get(k)!=new.get(k)]
        write("manager-repair-delta.json",delta)
        need(load(p/"package.json")==manifest and set(old)==set(new),"manager package locations changed")
        need({x["path"] for x in delta}=={"",*manager_repairs},"manager repair changed unapproved lock entries")
        for loc,expected in identities.items():
            v=new[loc]
            need((v["version"],v["resolved"],v["integrity"])==expected,"new manager registry identity differs")
            # Permit new archive metadata, not dependency/peer or platform drift.
            for k in ("dependencies","optionalDependencies","peerDependencies","peerDependenciesMeta","dev","optional","devOptional","hasInstallScript","os","cpu","libc","bin"):
                need(v.get(k)==old[loc].get(k),"manager dependency/lifecycle metadata changed: "+loc+" "+k)
        need(new[""].get("dependencies")==manifest["dependencies"] and
             {k:v["version"] for k,v in new.items() if v.get("hasInstallScript")}==HOOKS,"manager root/hook inventory differs")
        need(final["lockfileVersion"]==2,"manager lock format changed")
        need({k:v for k,v in final.items() if k not in ("packages","dependencies")}==
             {k:v for k,v in lock.items() if k not in ("packages","dependencies")},"manager lock top-level metadata changed")
        # Validate the entire legacy tree, including nested locations. Only
        # version, resolved and integrity of the three named records may
        # change, and they must agree with the canonical packages section.
        normalized=json.loads(json.dumps(final))
        legacy_delta=[]
        for loc,expected in identities.items():
            new_table,key=legacy_record(normalized,loc)
            old_table,old_key=legacy_record(lock,loc)
            record=new_table[key]
            need(tuple(record[k] for k in ("version","resolved","integrity"))==expected,"legacy repaired identity differs: "+loc)
            legacy_delta.append({"path":loc,"before":old_table[old_key],"after":json.loads(json.dumps(record))})
            for k in ("version","resolved","integrity"):
                record[k]=old_table[old_key][k]
        write("manager-repair-legacy-delta.json",legacy_delta)
        # npm v2 legacy serialization records the effective overridden
        # requirement, while the canonical packages section preserves the
        # upstream raw spec. R12 changed precisely these two legacy edges:
        # new express-ws nested ws override and existing minimatch override.
        # Prove both are backed by the exact manifest overrides and unchanged
        # parent package identities; normalize only the two known fields.
        edges=(
            ("express-ws","ws","^7.4.6","7.5.16","express-ws@^5.0.2","node_modules/express-ws/node_modules/ws"),
            ("minimatch","brace-expansion","^1.1.7","1.1.22","minimatch@3.1.5","node_modules/brace-expansion"),
        )
        effective_edges=[]
        for parent,child,raw,effective,rule,target in edges:
            parent_loc="node_modules/"+parent
            need(new[parent_loc]==old[parent_loc],"canonical parent changed: "+parent)
            need(new[parent_loc]["dependencies"][child]==raw and
                 manifest["overrides"][rule][child]==effective and new[target]["version"]==effective,
                 "effective override identity differs: "+parent+"/"+child)
            need(lock["dependencies"][parent]["requires"][child]==raw and
                 normalized["dependencies"][parent]["requires"][child]==effective,
                 "legacy override edge differs: "+parent+"/"+child)
            effective_edges.append({"parent":parent,"child":child,"raw":raw,"effective":effective,
                                    "rule":rule,"target":target,"canonical_parent_unchanged":True})
            normalized["dependencies"][parent]["requires"][child]=raw
        write("manager-repair-legacy-effective-edges.json",effective_edges)
        residual=[{"name":k,"before":lock["dependencies"].get(k),"after_normalized":normalized["dependencies"].get(k)}
                  for k in sorted(set(lock["dependencies"])|set(normalized["dependencies"]))
                  if lock["dependencies"].get(k)!=normalized["dependencies"].get(k)]
        write("manager-repair-legacy-residual.json",residual)
        need(not residual and normalized["dependencies"]==lock["dependencies"],"unapproved legacy dependency metadata changed")
        hashes={n:digest(p/n) for n in PINS}
        command("manager-repair-resolve-repeat",[node,cli,"install","--package-lock-only","--lockfile-version=2","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],p,toolenv,seconds=180)
        need(hashes=={n:digest(p/n) for n in hashes},"manager repaired lock not idempotent")
        audits=audit_graph("release-manager",p)
        return {"status":"COLLECTED","audits":audits,"inputs":hashes,"changed_lock_entries":len(delta),"idempotent_resolution":True}
    if RESULT["stages"]["verified-previous-toolchain"]["status"]=="PASS":
        attempt("release-manager-audits",repair_manager)
        attempt("release-webui-audits",lambda:audit_application("release-webui",web))
        if RESULT["stages"]["release-manager-audits"].get("status")=="COLLECTED":
            mgr={n:(E/"manager-security-repair"/n).read_bytes() for n in PINS}
            need({n:sha(raw) for n,raw in mgr.items()}==RESULT["stages"]["release-manager-audits"]["inputs"],"exported manager repair differs")

    # Exact R9 repaired installer, no fresh resolution. Retained tarballs
    # are verified before using old npm for the scripts-disabled bootstrap.
    def exact_installer():
        label="arborist10-r9-exact"
        p=SCRATCH/label
        p.mkdir()
        for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                    ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
            raw=safe(m8r9dir,"evidence/arborist10-glob-repair/"+n).read_bytes()
            need(sha(raw)==h,"R9 installer graph differs")
            (p/n).write_bytes(raw)
        lock=guard_tool(p,load(p/"package.json"))
        need(len(lock["packages"])-1==113 and lock["packages"]["node_modules/glob"]["version"]=="15.0.20" and
             lock["packages"]["node_modules/path-scurry"]["version"]=="4.1.8","R9 repair identity differs")
        saved=load(safe(m8r9dir,"evidence/installer-tarball-retention.json"))
        expected={base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex()
                  for k,v in lock["packages"].items() if k}
        need(len(saved)==112 and set(saved)==expected,"R9 retained tarball coverage differs")
        for h,row in saved.items():
            need(row["sha512"]==h and re.fullmatch(r"[a-f0-9]{128}",h),"invalid retained SRI")
            src=reference(safe(ROOT,row["path"]),row["sha256"])
            with src.open("rb") as f:
                need(hashlib.file_digest(f,"sha512").hexdigest()==h,"retained tool SRI differs")
            dst=toolhome/"cache/_cacache/content-v2"/"sha512"/h[:2]/h[2:4]/h[4:]
            dst.parent.mkdir(parents=True,exist_ok=True)
            if dst.exists():
                need(digest(dst)==row["sha256"],"unexpected private cache content")
            else:
                shutil.copyfile(src,dst)
        export_tool(label,p)
        write("installer-tarball-retention.json",saved)
        audits=audit_graph(label,p)
        tools[label]=p
        return {"status":"COLLECTED","version":"10.0.5","audits":audits,"entries":113,
                "candidate_executed":False,"lifecycle_authorized":False,"offline_seed_tarballs":112}
    if RESULT["stages"]["verified-previous-toolchain"]["status"]=="PASS":
        attempt("arborist10-r9-exact",exact_installer)
    good=[label for label in tools if all(RESULT["stages"].get(label,{}).get("audits",{}).get(k,{}).get("counts",{}).get("total")==0 for k in ("production","full"))]
    RESULT["zero_audit_installer_candidates"]=good
    # Execute only a zero-audit candidate after exact registry/lock checks.
    selected=good[0] if good else None
    applications_clear=all(RESULT["stages"].get(label+"-audits",{}).get("status")=="COLLECTED" and
        all(RESULT["stages"][label+"-audits"]["audits"][k]["counts"]["total"]==0 for k in ("production","full"))
        for label in ("release-manager","release-webui"))
    if selected and applications_clear:
        p=tools[selected]
        lock=guard_tool(p,load(p/"package.json"))
        hashes={n:digest(p/n) for n in PINS}
        need(shutil.disk_usage(ROOT).free>=3*1024**3,"insufficient free space before installer equivalence")
        command("installer-clean-ci",[node,cli,"ci","--offline","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],p,toolenv,seconds=420)
        command("installer-ls",[node,cli,"ls","--all","--json"],p,toolenv,seconds=60)
        for loc,v in lock["packages"].items():
            if loc:
                pkg=p/loc/"package.json"
                need(pkg.is_file() and load(pkg)["version"]==v["version"],"installer package version differs: "+loc)
        need(hashes=={n:digest(p/n) for n in hashes},"installer graph mutated")

        # Explicit source adaptation, not a silently modified dependency.
        # Pacote22's legacy tar.x() writable-stream API no longer exists in
        # tar8. Tar8 accepts an async iterable of bytes as input and returns
        # a promise. Preserve Pacote's entry filter/mode/link/ownership policy
        # and retry return contract; require strict extraction and serial
        # entry processing to avoid altering .gitignore handling order.
        fetcher=p/"node_modules/pacote/lib/fetcher.js"
        original=fetcher.read_bytes()
        need(blob(original)=="20c0d67548a7d2d8b1614289c8917ba864f15bb7","Pacote registry source differs from reviewed upstream v22.0.2")
        text=original.decode()
        start=text.index("  #extract (dest, tarball) {\n")
        end=text.index("  // always ensure that entries",start)
        old=text[start:end]
        need(old.count("tar.x(this.#tarxOptions({ cwd: dest }))")==1 and old.count("tarball.pipe(extractor)")==1,"legacy extraction context differs")
        replacement="""  async #extract (dest, tarball) {
    try {
      await tar.extract({
        ...this.#tarxOptions({ cwd: dest }),
        input: tarball,
        strict: true,
        jobs: 1,
      })
      return {
        resolved: this.resolved,
        integrity: this.integrity && String(this.integrity),
        from: this.from,
      }
    } catch (er) {
      log.warn('tar', er.message)
      log.silly('tar', er)
      throw er
    }
  }

"""
        patched=text[:start]+replacement+text[end:]
        need(patched.count("tar.extract({")==1 and "tarball.pipe(extractor)" not in patched,"adapter context differs")
        import difflib
        (E/"pacote-fetcher-original.js").write_bytes(original)
        (E/"pacote-fetcher-patched.js").write_text(patched)
        (E/"pacote-tar8-adapter.patch").write_text("".join(difflib.unified_diff(text.splitlines(True),patched.splitlines(True),
                     fromfile="a/node_modules/pacote/lib/fetcher.js",tofile="b/node_modules/pacote/lib/fetcher.js")))
        need(sha(patched.encode())=="011b18b367fcdb77183ef23758a9b602cb824651d43f01fcbc887e17131cd44b" and
             patched.encode()==safe(m8r6dir,"evidence/pacote-fetcher-patched.js").read_bytes(),"R6 adapter identity differs")
        fetcher.write_text(patched)
        write("pacote-adapter-identity.json",{"original_blob":blob(original),"original_sha256":sha(original),
              "patched_blob":blob(patched.encode()),"patched_sha256":digest(fetcher),
              "pacote":"22.0.2","tar":"8.2.3","lock_bytes_unchanged":True,
              "security_scope":"fresh dependency audit only; source adaptation separately reviewed"})
        command("pacote-adapter-syntax",[node,"--check",fetcher],p,toolenv,seconds=30)
        need(hashes=={n:digest(p/n) for n in hashes},"adapter changed tool lock")
        RESULT["stages"]["pacote-adapter"]={"status":"PROPOSED","patched_sha256":digest(fetcher),"candidate_execution_authorized_in_sandbox":True}
        # Test the actual patched Pacote entrypoint against tiny locally
        # generated archives. Never fetch fixture names from a registry.
        # Positive extraction, link rejection, path escape rejection and
        # damaged compressed stream rejection must pass before reification.
        def adapter_fixtures():
            import io
            fixture=SCRATCH/"adapter-fixtures"
            fixture.mkdir()
            cache=fixture/"cache"
            records={}
            def make_archive(name,escape=False):
                buf=io.BytesIO()
                with tarfile.open(fileobj=buf,mode="w:gz") as t:
                    def add(path,data,mode=0o644):
                        item=tarfile.TarInfo(path)
                        item.size=len(data)
                        item.mode=mode
                        t.addfile(item,io.BytesIO(data))
                    add("package/package.json",b'{"name":"nni-fixture","version":"1.0.0"}\n')
                    add("package/normal.txt",b"fixture bytes\n")
                    add("package/.gitignore",b"fixture ignore\n")
                    link=tarfile.TarInfo("package/link")
                    link.type=tarfile.SYMTYPE
                    link.linkname="normal.txt"
                    t.addfile(link)
                    if escape:
                        add("package/../../escape.txt",b"must never escape\n")
                raw=buf.getvalue()
                if name=="damaged":
                    raw=raw[:len(raw)//2]
                h=hashlib.sha512(raw).hexdigest()
                dest=cache/"content-v2"/"sha512"/h[:2]/h[2:4]/h[4:]
                dest.parent.mkdir(parents=True,exist_ok=True)
                dest.write_bytes(raw)
                records[name]={"integrity":"sha512-"+base64.b64encode(hashlib.sha512(raw).digest()).decode(),
                               "sha256":sha(raw),"bytes":len(raw)}
            for name in ("normal","escape","damaged"):
                make_archive(name,escape=name=="escape")
            write("pacote-fixture-inputs.json",records)
            (fixture/"fixtures.json").write_text(json.dumps(records))
            js=r"""const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const pacote=require('/installer/node_modules/pacote');
const data=require('/fixtures/fixtures.json');
const resolved='https://registry.npmjs.org/nni-fixture/-/nni-fixture-1.0.0.tgz';
const absent=async p=>{await assert.rejects(fs.lstat(p),{code:'ENOENT'});};
(async()=>{
 for(const name of ['normal','escape','damaged']){
  const dest='/fixtures/'+name;
  const opts={cache:'/fixtures/cache',offline:true,ignoreScripts:true,resolved,integrity:data[name].integrity};
  if(name==='normal'){
   const result=await pacote.extract(resolved,dest,opts);
   assert.equal(result.integrity,data[name].integrity);
   assert.equal(await fs.readFile(dest+'/normal.txt','utf8'),'fixture bytes\n');
   assert.equal(await fs.readFile(dest+'/.npmignore','utf8'),'fixture ignore\n');
   await absent(dest+'/.gitignore');
   await absent(dest+'/link');
  } else {
   await assert.rejects(pacote.extract(resolved,dest,opts));
  }
  await absent('/escape.txt');await absent('/fixtures/escape.txt');
  console.log('PACOTE_FIXTURE_PASS '+name);
 }
})().catch(err=>{console.error(err);process.exitCode=1;});
"""
            script=fixture/"probe.cjs"
            script.write_text(js)
            (E/"pacote-fixture-probe.cjs").write_text(js)
            bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
            need(bwrap,"bubblewrap missing")
            args=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
            for q in ("/bin","/lib","/lib64","/sbin"):
                if Path(q).exists():
                    args+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
            args+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
                   "--ro-bind",str(node_root),"/toolchain","--ro-bind",str(p),"/installer",
                   "--bind",str(fixture),"/fixtures","--chdir","/fixtures","--setenv","HOME","/home/runner",
                   "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
            RESULT["stages"][selected]["candidate_executed"]=True
            _,log=command("pacote-adapter-fixtures",args+["/toolchain/bin/node","/fixtures/probe.cjs"],fixture,env,seconds=120)
            need(all(("PACOTE_FIXTURE_PASS "+k) in log.read_text() for k in records),"fixture receipt differs")
            return {"status":"PASS","controls":list(records),"network_isolated":True}
        attempt("pacote-adapter-fixtures",adapter_fixtures)
        need(RESULT["stages"]["pacote-adapter-fixtures"]["status"]=="PASS","patched extractor fixture gate failed")
        # No npm CLI or lifecycle code runs in the application installer.
        # Compare virtual/ideal inventories, then verify every actual package
        # and both input files independently. No workspace support is claimed.
        install_js=r"""'use strict';
const fs=require('node:fs');
const assert=require('node:assert/strict');
const path=require('node:path');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
const app=process.argv[3] || '/work';
assert.ok(['/work','/source/ts/nni_manager','/source/ts/webui','/source/.locked-production'].includes(app));
const mode=process.argv[2];
assert.ok(['full','production'].includes(mode));
assert.ok(!fs.existsSync(app+'/node_modules'));
const manifest=JSON.parse(fs.readFileSync(app+'/package.json'));
assert.ok(!manifest.workspaces);
assert.ok(!manifest.overrides || typeof manifest.overrides==='object');
const lock=JSON.parse(fs.readFileSync(app+'/package-lock.json'));
const opts={path:app,cache:'/cache/_cacache',registry:'https://registry.npmjs.org/',
  offline:true,ignoreScripts:true,strictPeerDeps:true,legacyPeerDeps:false,
  force:false,audit:false,fund:false,save:false,packageLock:true,
  installStrategy:'hoisted',omit:mode==='production'?['dev']:[],
  allowGit:'none',allowRemote:'all',allowFile:'none',allowDirectory:'none'};
// Locked registry tarball URLs are allowed; the verified cache is mounted
// read-only and the process has no external network. The host verifies URLs.
(async()=>{
 const virtual=new Arborist(opts);
 await virtual.loadVirtual();
 const arb=new Arborist(opts);
 await arb.buildIdealTree();
 for(const [loc,pkg] of arb.idealTree.inventory){
   if(!loc) continue;
   const before=virtual.virtualTree.inventory.get(loc);
   assert.ok(before,'new ideal location '+loc);
   assert.equal(pkg.version,before.version,'ideal version '+loc);
   assert.equal(pkg.resolved,before.resolved,'ideal resolution '+loc);
   assert.equal(pkg.integrity,before.integrity,'ideal integrity '+loc);
 }
 // Arborist 10.0.5 promotes idealTree to actualTree during reify
 // and clears idealTree. Capture the count before the transition.
 const virtualCount=virtual.virtualTree.inventory.size;
 const idealCount=arb.idealTree.inventory.size;
 const result=await arb.reify(opts);
 console.log('REIFY_RESOLVED');
 assert.ok(result && result.inventory,'reify did not return an installed tree');
 assert.equal(result,arb.actualTree,'returned tree differs from actualTree');
 assert.equal(arb.idealTree,null,'unexpected post-reify tree state');
 // Read the actual installed tree through a fresh Arborist instance;
 // host-side file walk and byte comparison are still mandatory.
 const verifier=new Arborist(opts);
 const loaded=await verifier.loadActual();
 assert.ok(loaded && loaded.inventory,'fresh actual tree unavailable');
 console.log(JSON.stringify({mode,virtual:virtualCount,ideal:idealCount,
   actual:result.inventory.size,reloaded:loaded.inventory.size,
   ignoreScripts:true,offline:true}));
 console.log('POST_REIFY_TREE_TRANSITION PASS');
 console.log('LOCKED_INSTALLER_REIFY PASS');
})().catch(err=>{console.error(err);process.exitCode=1;});
"""
        script=E/"locked-installer-proposal.cjs"
        script.write_text(install_js)
        # Reuse the exact R3 application cache read-only; only cache indexes
        # and disposable work directories are writable. No global cache.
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
        web={n:safe(r2dir,"evidence/cache-ready-webui/"+n).read_bytes() for n in PINS}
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

        # The accepted exact R7 tree digests replace redundant old npm ci
        # controls. The real build_ts invocation must recreate all three
        # trees and match those digests BEFORE build or native code runs.
        def release_packaging():
            need(shutil.disk_usage(ROOT).free>=5*1024**3,"less than 5 GiB free before release build")
            checkout=SCRATCH/"release-source"
            command("release-clone",["/usr/bin/git","-c","core.hooksPath=/dev/null","clone","--shared","--no-checkout","--",REPO,checkout],SCRATCH,env,seconds=300)
            command("release-checkout",["/usr/bin/git","-C",checkout,"-c","core.hooksPath=/dev/null","checkout","--detach",PARENT],SCRATCH,env,seconds=300)
            for n,raw in mgr.items():
                target=checkout/MANAGER/n
                need(target.read_bytes()==original_mgr[n],"manager original source lock differs")
                target.write_bytes(raw)
            r9dir=ROOT/"milestone6-webui-html-security-r9-tfww73pd"
            source_specs={
                "src/components/experiment/overview/basic/BasicInfo.tsx":("61e534b67bafe9b435c679f7b6e002aaff6fb953","f8cdd6aaa8a9b241047d599874f531a1593799fb"),
                "src/index.tsx":("d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af","d168dbfc0609b8fdf682e5ac67ce1a0364863a4f"),
                "src/App.tsx":("3d331ad9d4e79135d325ac10e2e4b8b83851c146","13fd0626ecfadf0b8f9640747c16d683b177a83d"),
                "scripts/config/webpack.config.js":("33e5f814ae8ab140ca403fc0b89b1128b4a7baf0","4e38775413b79b665622a630d5c5260890d3d9be"),
                "scripts/config/webpack.config.dev.js":("3bc18ffb790593218ce89bb49db9d280c247a8dd","ad35988e81e2b240e051211c8d2aad025fb232be"),
                "scripts/config/static-html-plugin.js":(None,"63ad5bce58b2bb12db150fcecb91d5196b7b01f0")}
            for rel,(old_oid,new_oid) in source_specs.items():
                target=checkout/"ts/webui"/rel
                need((not target.exists()) if old_oid is None else blob(target.read_bytes())==old_oid,"WebUI source differs: "+rel)
                raw=safe(r9dir,"evidence/proposed-source/"+rel).read_bytes()
                need(blob(raw)==new_oid,"R9 proposed source differs: "+rel)
                target.write_bytes(raw)
            for n,raw in web.items():
                target=checkout/"ts/webui"/n
                need(blob(target.read_bytes())==SOURCE_PINS["ts/webui/"+n],"WebUI original lock differs")
                target.write_bytes(raw)
            write("release-application-inputs.json",{"manager":{n:sha(v) for n,v in mgr.items()},
                  "webui":{n:sha(v) for n,v in web.items()},"webui_source":source_specs})
            # Match the exact independently audited inputs from this run.
            # Do not overwrite command receipts by running the same label twice.
            for label,target in (("release-manager",checkout/MANAGER),("release-webui",checkout/"ts/webui")):
                row=RESULT["stages"].get(label+"-audits",{})
                need(row.get("status")=="COLLECTED" and all(row["audits"][k]["counts"]["total"]==0 for k in ("production","full")),"fresh application audit not zero: "+label)
                need({n:digest(target/n) for n in PINS}==row["inputs"],"release graph differs from fresh audit")
            # Real setup.py entrypoint dispatches to a narrowly scoped Linux
            # prototype. No change to development/non-Linux paths. It must
            # fail closed outside the explicit isolated release environment.
            setup=checkout/"setup_ts.py"
            raw=setup.read_bytes()
            need(blob(raw)==SOURCE_PINS["setup_ts.py"] and blob((checkout/"setup.py").read_bytes())==SOURCE_PINS["setup.py"],"setup source differs")
            old=raw.decode()
            marker="    if release or not os.environ.get('GLOBAL_TOOLCHAIN'):\n"
            need(old.count(marker)==1,"setup_ts dispatch context differs")
            new=old.replace(marker,"    if os.environ.get('NNI_LOCKED_RELEASE') == '1':\n        from modernization.environment.locked_release import build as locked_build\n        return locked_build(release)\n"+marker)
            setup.write_text(new)
            compile(new,str(setup),"exec")
            (E/"setup_ts-proposed.py").write_text(new)
            import difflib
            (E/"setup_ts-release-dispatch.patch").write_text("".join(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile="a/setup_ts.py",tofile="b/setup_ts.py")))
            helper=checkout/"modernization/environment/locked_release.py"
            need(not helper.exists(),"prototype helper path already exists")
            helper_text=r'''"""Confined Linux x86_64 locked release prototype. Not a general host installer."""
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys

ROOT=Path("/source")
OUT=Path("/out")
NODE=Path("/toolchain/bin/node")
MANAGER=ROOT/"ts/nni_manager"
WEBUI=ROOT/"ts/webui"
PROD=ROOT/".locked-production"

def need(ok,message):
    if not ok:
        raise RuntimeError(message)

def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def run(args,cwd,seconds=1200,env=None):
    print("LOCKED_RELEASE_COMMAND",cwd,*(str(x) for x in args),flush=True)
    subprocess.run([str(x) for x in args],cwd=cwd,check=True,timeout=seconds,env=env)

def fingerprint(root):
    records={}
    def visit(directory):
        for child in sorted(directory.iterdir()):
            rel=child.relative_to(root).as_posix()
            if rel=="node_modules/.package-lock.json":
                continue
            if child.is_symlink():
                need(child.resolve(strict=True).is_relative_to(root),"escaping or dangling link: "+rel)
                records[rel]=["link",os.readlink(child)]
            elif child.is_dir():
                records[rel]=["dir"]
                visit(child)
            elif child.is_file():
                records[rel]=["file",digest(child),child.stat().st_mode&0o111]
            else:
                raise RuntimeError("unexpected installed file type: "+rel)
    visit(root/"node_modules")
    return len(records),hashlib.sha256(json.dumps(records,sort_keys=True).encode()).hexdigest()

def install(label,target,mode,expected,locks):
    need(not (target/"node_modules").exists(),"not a clean install")
    need({n:digest(target/n) for n in locks}==locks,"input lock differs")
    run([NODE,"/install.cjs",mode,target],target,420)
    need({n:digest(target/n) for n in locks}==locks,"input lock changed")
    entries,h=fingerprint(target)
    need((entries,h)==tuple(expected[1:]),"accepted/renewed complete tree differs: "+label)
    print("LOCKED_RELEASE_TREE PASS",label,expected[0],entries,h,flush=True)

def native(target):
    # Only the two accepted package lifecycle commands. No npm CLI or
    # project .bin PATH lookup. The fully audited manager graph supplies
    # node-gyp13.2.0 and the pinned Node archive supplies local headers.
    gyp=MANAGER/"node_modules/node-gyp/bin/node-gyp.js"
    need(json.loads((gyp.parent.parent/"package.json").read_text())["version"]=="13.2.0","node-gyp identity differs")
    shim=OUT/"bin/node-gyp"
    shim.parent.mkdir(exist_ok=True)
    script='#!/bin/sh\nexec /toolchain/bin/node /source/ts/nni_manager/node_modules/node-gyp/bin/node-gyp.js "$@" --nodedir=/toolchain --python=/usr/bin/python3\n'
    if shim.exists():
        need(shim.read_text()==script,"native shim changed")
    else:
        shim.write_text(script)
        shim.chmod(0o700)
    env=dict(os.environ,PATH=str(shim.parent)+":/usr/bin:/bin",
             npm_config_offline="true",npm_package_config_node_gyp_nodedir="/toolchain",
             npm_package_config_node_gyp_python="/usr/bin/python3",CI_CHECK_FAIL="ssh2")
    for name,version,hook in (("cpu-features","0.0.4","node buildcheck.js > buildcheck.gypi && node-gyp rebuild"),
                              ("ssh2","1.11.0","node install.js")):
        pkg=target/"node_modules"/name
        manifest=json.loads((pkg/"package.json").read_text())
        need(manifest["version"]==version and manifest["scripts"]["install"]==hook,"native hook identity differs")
        need(Path(shutil.which("node",path=env["PATH"])).resolve()==NODE.resolve() and shutil.which("node-gyp",path=env["PATH"])==str(shim),"native PATH differs")
        if name=="cpu-features":
            run([NODE,"-e","const a=require('node:assert/strict');const B=require('buildcheck');const b=new B();a.equal(b.tryCompile('c','int main(){return 0;}'),true);a.equal(b.checkHeader('c','stdio.h'),true);console.log('LOCKED_RELEASE_COMPILER PASS')"],pkg,120,env)
        run(["/bin/sh","-c",hook],pkg,900,env)
        print("LOCKED_RELEASE_NATIVE PASS",target.name,name,flush=True)
    run([NODE,"-e","const a=require('node:assert/strict');a.ok(require('cpu-features')());require('ssh2');for(const p of ['./node_modules/cpu-features/build/Release/cpufeatures.node','./node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node']){const f=require.resolve(p);require(f);a.ok(require.cache[f]);}console.log('LOCKED_RELEASE_NATIVE_LOAD PASS')"],target,60,env)

def build(release):
    need(release=="999.0.0" and sys.platform=="linux" and platform.machine()=="x86_64" and Path.cwd()==ROOT,"prototype only supports confined Linux x86_64 test release")
    need(os.environ.get("NNI_LOCKED_RELEASE")=="1" and not (ROOT/"nni_node").exists() and not PROD.exists(),"invalid release state")
    import socket
    need({name for _,name in socket.if_nameindex()}=={"lo"},"network isolation differs")
    policy=json.loads((OUT/"release-inputs.json").read_text())
    need(digest(NODE)==policy["node_sha256"],"Node identity differs")
    # Disallow accidental npm/npx use even if the host has global versions.
    # Node itself and project node-gyp are invoked by exact paths.
    bindir=OUT/"bin"
    bindir.mkdir()
    (bindir/"node").symlink_to(NODE)
    for name in ("npm","npx"):
        denied=bindir/name
        denied.write_text("#!/bin/sh\nprintf '%s\\n' 'FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE' >&2\nexit 99\n")
        denied.chmod(0o700)
    need(os.environ["PATH"].split(":")[0]==str(bindir),"release PATH differs")
    hooks={k:v["version"] for k,v in json.loads((MANAGER/"package-lock.json").read_text())["packages"].items() if v.get("hasInstallScript")}
    need(hooks=={"node_modules/cpu-features":"0.0.4","node_modules/ssh2":"1.11.0"},"native hook inventory differs")
    PROD.mkdir()
    for n in policy["manager"]:
        shutil.copyfile(MANAGER/n,PROD/n)
    install("manager-full",MANAGER,"full",policy["trees"]["manager-full"],policy["manager"])
    install("manager-production",PROD,"production",policy["trees"]["manager-production"],policy["manager"])
    install("webui-full",WEBUI,"full",policy["trees"]["webui-full"],policy["webui"])
    native(MANAGER)
    native(PROD)
    run([NODE,"node_modules/typescript/bin/tsc","--project","tsconfig.json","--noEmitOnError","--incremental","false","--pretty","false"],MANAGER,420)
    run([NODE,"-e","const a=require('node:assert/strict');const w=require('@parcel/watcher');a.equal(typeof w.subscribe,'function');a.ok(Object.keys(require.cache).some(p=>p.endsWith('.node')&&p.includes('@parcel/watcher-linux-x64-glibc')));a.match(require('sass').compileString('.probe { color: red; }').css,/color: red/);console.log('LOCKED_RELEASE_SASS PASS')"],WEBUI,60)
    run([NODE,"node_modules/typescript/bin/tsc","--noEmit","--pretty","false"],WEBUI,420)
    run([NODE,"--max-old-space-size=3072","scripts/productionBuild.js"],WEBUI,1200)
    need((WEBUI/"build/index.html").is_file() and (WEBUI/"build/service-worker.js").is_file(),"WebUI release output missing")
    # Keep production install separate until compilation succeeds. Stage the
    # exact production graph and fresh compiled JS/static assets. No npm
    # install, no unlocked dependency resolution, no copying old build output.
    shutil.copytree(MANAGER/"dist",PROD,dirs_exist_ok=True)
    shutil.copytree(MANAGER/"config",PROD/"config")
    shutil.copyfile(NODE,PROD/"node")
    (PROD/"node").chmod(0o755)
    (PROD/"__init__.py").write_text('"""NNI node.js modules."""\n')
    shutil.copytree(WEBUI/"build",PROD/"static")
    # Match the legacy release package.json version behavior, while keeping
    # the source lock byte-identical. Update only the staged root version.
    manifest=json.loads((PROD/"package.json").read_text())
    lock=json.loads((PROD/"package-lock.json").read_text())
    manifest["version"]=release
    lock["version"]=release
    lock["packages"][""]["version"]=release
    (PROD/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
    (PROD/"package-lock.json").write_text(json.dumps(lock,indent=2)+"\n")
    for n in ("nni_manager.tsbuildinfo","node_modules/.package-lock.json"):
        (PROD/n).unlink(missing_ok=True)
    need((PROD/"main.js").is_file(),"manager output missing")
    PROD.rename(ROOT/"nni_node")
    print("LOCKED_RELEASE_BUILD_TS PASS",flush=True)
'''
            helper.write_text(helper_text)
            compile(helper_text,str(helper),"exec")
            (E/"locked_release-proposed.py").write_text(helper_text)
            write("release-source-proposal.json",{"setup_ts":{"before":blob(raw),"after":blob(new.encode())},
                  "modernization/environment/locked_release.py":{"before":None,"after":blob(helper_text.encode())},
                  "prototype":True,"platform":"Linux x86_64","publication_authorized":False})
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
            need(list(tree_pins["webui-full"])==release_trees["webui-full"],"accepted WebUI fingerprint differs")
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
            need(canonical(freeze.read_bytes())==canonical(safe(prior,"evidence/installed-pip-freeze.stdout").read_bytes()),"installed Python freeze differs")
            return {"status":"PASS","wheel_sha256":whash,"actual_build_ts":True,"fresh_manager_webui_builds":True,
                "matched_renewed_manager_trees":2,"matched_R7_webui_tree":True,"production_versions":193,"full_npm_cli_invoked_by_prototype":False,"npm_path_guard":True,"test_only":True}
        attempt("wheel-build-install",release_packaging)
        attempt("installed-runtime",installed_runtime)
        RESULT["selected_installer_for_review"]=selected
    else:
        RESULT["selected_installer_for_review"]=selected
    RESULT["limits"]=["Real opt-in Linux x86_64 build_ts release prototype; fresh native, manager and WebUI builds and test-wheel installation/HPO attempted.",
        "R3 six zero audits are retained as previously completed exact-graph gates; final publication requires fresh audits.",
        "NNI_CONFIG_DIR points to a dedicated writable sandbox directory; installed venv remains read-only.",
        "Browser sandbox must remain enabled; unavailable supported browser remains an explicit blocker.",
        "Standalone release signatures require an explicitly trusted maintainer keyring; no candidate Node/npm code executed.",
        "Registry bundled advisory reports are direct instance matches, not a binary CVE or complete transitive audit.",
        "Exact R9 repaired installer graph, fresh audits, exact R6 Pacote adapter. Exact R12 manager graph reused; v2 legacy projection admits only three repaired identities and two proven effective override edge serializations; no topic publication.",
        "Arborist narrow installer is not a patched full npm CLI. R13 sealed manager controls and R7 WebUI fingerprints verified again before native/build code. Existing npm used for bootstrap and audits.",
        "Direct native hooks use the exact audited manager node-gyp13.2.0 instead of the bundled npm node-gyp. New native/build/runtime gates must pass.",
        "Opt-in prototype is not a default production release path; Linux scope only. Signed Node, bootstrap/audit npm replacement, final packaging design and live-service applicability remain open."]
    missing=[]
    for label in ("wheel-build-install","installed-runtime"):
        if RESULT["stages"].get(label,{}).get("status")!="PASS":
            missing.append(label)
    if RESULT["stages"].get("installed-runtime",{}).get("browser",{}).get("status")!="PASS":
        missing.append("browser")
    RESULT["milestone7_incomplete_gates"]=[] if RESULT["stages"].get("installed-runtime",{}).get("browser",{}).get("status")=="PASS" else ["browser"]
    for label in ("verified-previous-toolchain","bundled-toolchain-audit","node24-release-metadata","npm-major11","npm-latest"):
        if RESULT["stages"].get(label,{}).get("status") not in ("PASS","COLLECTED"):
            missing.append(label)
    n=RESULT["stages"].get("node24-release-metadata",{})
    if not n.get("checksum_signature_verified") or not n.get("archive_verified"):
        missing.append("signed Node candidate")
    npm_candidates=[label for label in ("npm-major11","npm-latest","signed-node-bundled-audit")
                    if RESULT["stages"].get(label,{}).get("matching_advisory_instances")==0]
    RESULT["zero_direct_advisory_npm_candidates"]=npm_candidates
    if not npm_candidates:
        missing.append("standalone npm direct advisory remediation")
    if not RESULT["zero_audit_installer_candidates"] or RESULT["stages"].get("pacote-adapter-fixtures",{}).get("status")!="PASS":
        missing.append("audited narrow installer reconstruction")
    for label in ("release-manager","release-webui"):
        row=RESULT["stages"].get(label+"-audits",{})
        if row.get("status")!="COLLECTED" or not all(row["audits"][k]["counts"]["total"]==0 for k in ("production","full")):
            missing.append(label+" fresh zero audits")
    if RESULT["stages"].get("wheel-build-install",{}).get("status")!="PASS":
        missing.append("actual locked release build_ts and wheel")
    missing.append("production release packaging policy, signed replacement Node and bootstrap/audit toolchain closure")
    RESULT["incomplete_gates"]=missing
    RESULT["status"]="INCOMPLETE" if missing else "COLLECTED_NOT_ACCEPTED"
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
