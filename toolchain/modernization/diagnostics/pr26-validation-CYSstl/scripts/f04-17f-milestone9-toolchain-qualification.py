#!/usr/bin/env python3
"""Milestone 9: independent locked installer bootstrap and refreshed standalone toolchain qualification.
No application rebuild or publication. Signed Node candidate requires explicit trusted release keyring.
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
PARENT = "217bb3c9d7189b153cecb346e8c92ebef8b11968"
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
RUN = Path(tempfile.mkdtemp(prefix="milestone9-toolchain-qualification-", dir=ROOT))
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
    browser=ROOT/PRIOR[-1][0]
    pub=ROOT/PRIOR[-2][0]
    r14=ROOT/PRIOR[-3][0]
    need(blob(safe(browser,"driver.py").read_bytes())=="823053f4ded19ab8b62e00223a2a6effc6b137e3","browser driver differs")
    bs=load(safe(browser,"evidence/summary.json"))
    need(bs["head"]==PARENT and bs["status"]=="COLLECTED_NOT_ACCEPTED" and bs["preservation"]=="PASS" and
         not bs["errors"] and bs["stages"]["windows-browser-dom"]["status"]=="PASS" and
         bs["stages"]["windows-browser-dom"]["routes"]==["/oview","/detail","/experiment"] and
         bs["stages"]["installed-hpo"]["metrics"]==[14,15,24,25,34,35] and
         bs["stages"]["installed-hpo"]["shutdown"],"browser receipt differs")
    ps=load(safe(pub,"evidence/summary.json"))
    need(ps["publication"]=="PUBLISHED_FOR_CI" and ps["candidate"]==ps["remote_after"]==PARENT and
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
    toolhome=SCRATCH/"tool-home"
    toolhome.mkdir()
    toolcache=SCRATCH/"node-cache"
    toolcache.mkdir()
    env={"HOME":str(toolhome),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8","PYTHONDONTWRITEBYTECODE":"1"}
    helper=git("show",PARENT+":modernization/environment/node_toolchain.py")
    need(blob(helper)==SOURCE_PINS["modernization/environment/node_toolchain.py"],"toolchain helper differs")
    script=E/"node_toolchain.py"
    script.write_bytes(helper)
    oldarchive=reference(safe(ROOT,"milestone7-integrated-wheel-browser-r3-4yccpjx6/scratch/node-cache/"+ARCHIVE),ARCHIVE_SHA)
    os.link(oldarchive,toolcache/ARCHIVE)
    need(shutil.disk_usage(ROOT).free>=2*1024**3,"less than 2 GiB free")
    command("verified-previous-node",[sys.executable,"-I","-B","-c",
        "import runpy,sys; runpy.run_path(sys.argv[1])['ensure_toolchain'](sys.argv[2])",
        script,toolcache],SCRATCH,env,seconds=300)
    node_root=toolcache/"node-v24.23.0-linux-x64"
    node=node_root/"bin/node"
    cli=node_root/"lib/node_modules/npm/bin/npm-cli.js"
    for n in ("user.npmrc","global.npmrc"):
        (toolhome/n).touch()
    toolenv={**env,"PATH":str(node_root/"bin")+":/usr/bin:/bin",
        "npm_config_registry":"https://registry.npmjs.org/","npm_config_ignore_scripts":"true",
        "npm_config_cache":str(toolhome/"cache"),"npm_config_userconfig":str(toolhome/"user.npmrc"),
        "npm_config_globalconfig":str(toolhome/"global.npmrc"),"npm_config_fund":"false",
        "npm_config_update_notifier":"false","npm_config_fetch_retries":"1","npm_config_fetch_timeout":"30000",
        "npm_config_audit_level":"low","npm_config_strict_peer_deps":"true"}
    for label,args,expected in (("node-version",[node,"--version"],"v24.23.0"),("npm-version",[node,cli,"--version"],"11.21.3")):
        _,out=command(label,args,SCRATCH,toolenv,seconds=30)
        need(out.read_text().strip()==expected,"old verified tool identity differs")
    RESULT["stages"]["verified-previous-toolchain"]={"status":"PASS","archive_sha256":ARCHIVE_SHA}
    def npm(label,args,cwd):
        return command(label,[node,cli,*args],cwd,toolenv,seconds=90)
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
    attempt("bundled-toolchain-audit",lambda:bundled_audit("bundled-toolchain",node_root/"lib/node_modules","11.21.3"))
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
    attempt("node24-release-metadata",node_releases)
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

    for label,spec in (("npm-major11","11"),("npm-latest","latest")):
        attempt(label,lambda label=label,spec=spec:npm_candidate(label,spec))

    # Separate bootstrap from dependency resolution. Every byte comes from
    # the exact audited R9 graph and its retained SHA512/SHA256 tarballs.
    # Python builds the package tree without invoking npm. A fresh offline
    # npm ci control is used solely as an independent comparison.
    def bootstrap():
        graph=SCRATCH/"installer-input"
        graph.mkdir()
        for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                    ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
            raw=safe(r14,"evidence/arborist10-r9-exact/"+n).read_bytes()
            need(sha(raw)==h,"exact installer graph differs")
            (graph/n).write_bytes(raw)
        lock=load(graph/"package-lock.json")
        pkgs=lock["packages"]
        need(lock["lockfileVersion"]==3 and len(pkgs)==114 and
             not any(v.get("hasInstallScript") or v.get("link") or v.get("inBundle") for v in pkgs.values()),"installer lifecycle/link/bundle boundary differs")
        audits={}
        for label,target in (("installer",graph),("manager",SCRATCH/"manager-audit"),("webui",SCRATCH/"webui-audit")):
            if label!="installer":
                target.mkdir()
                prefix=MANAGER if label=="manager" else "ts/webui/"
                for n in PINS:
                    (target/n).write_bytes(git("show",PARENT+":"+prefix+n))
            hashes={n:digest(target/n) for n in PINS}
            for scope in ("production","full"):
                flags=["--omit=dev"] if scope=="production" else []
                rc,out=command(label+"-"+scope+"-audit",[node,cli,"audit","--package-lock-only","--json",*flags],
                               target,toolenv,seconds=120,accepted=(0,1))
                report=load(out)
                need("error" not in report and isinstance(report["vulnerabilities"],dict),"invalid audit")
                counts=report["metadata"]["vulnerabilities"]
                need(counts["total"]==len(report["vulnerabilities"]) and rc==(1 if counts["total"] else 0),"audit counts differ")
                audits[label+"-"+scope]={"exit":rc,"counts":counts}
            need(hashes=={n:digest(target/n) for n in PINS},"audit modified graph")
        write("fresh-graph-audits.json",audits)
        need(all(v["exit"]==0 and all(c==0 for c in v["counts"].values()) for v in audits.values()),"fresh zero audits failed")
        RESULT["stages"]["fresh-application-installer-audits"]={"status":"PASS","audits":audits}
        saved=load(safe(r14,"evidence/installer-tarball-retention.json"))
        expected={base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex() for loc,v in pkgs.items() if loc}
        need(len(saved)==112 and set(saved)==expected,"retained input membership differs")
        archives={}
        cache=toolhome/"cache/_cacache/content-v2"
        for h,row in saved.items():
            need(re.fullmatch(r"[a-f0-9]{128}",h) and row["sha512"]==h,"invalid SRI")
            src=reference(safe(ROOT,row["path"]),row["sha256"])
            with src.open("rb") as f:
                need(hashlib.file_digest(f,"sha512").hexdigest()==h,"retained SRI differs")
            archives[h]=src
            dst=cache/"sha512"/h[:2]/h[2:4]/h[4:]
            dst.parent.mkdir(parents=True,exist_ok=True)
            if dst.exists():
                need(digest(dst)==row["sha256"],"unexpected private cache content")
            else:
                shutil.copyfile(src,dst)
        proposed=SCRATCH/"direct-bootstrap"
        proposed.mkdir()
        control=SCRATCH/"npm-control"
        control.mkdir()
        for target in (proposed,control):
            for n in PINS:
                shutil.copyfile(graph/n,target/n)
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
                        f.chmod(0o600|(m.mode&0o111))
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
                target.chmod(target.stat().st_mode|0o111)
                binlinks.append(str(link.relative_to(proposed)))
        write("direct-bootstrap-bin-links.json",sorted(set(binlinks)))
        # Control: offline and scripts disabled, in a network-unshared
        # sandbox. Use the same immutable compressed input bytes.
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for q in ("/bin","/lib","/lib64","/sbin"):
            if Path(q).exists():
                base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--ro-bind",str(node_root),"/toolchain","--setenv","HOME","/home/runner",
               "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
        private=SCRATCH/"control-cache"
        (private/"_cacache/content-v2").mkdir(parents=True)
        for n in ("user.npmrc","global.npmrc"):
            (private/n).touch()
        command("installer-npm-control",base+["--bind",str(control),"/work","--bind",str(private),"/cache",
                 "--ro-bind",str(cache),"/cache/_cacache/content-v2","--chdir","/work",
                 "/toolchain/bin/node","/toolchain/lib/node_modules/npm/bin/npm-cli.js","ci","--offline",
                 "--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps","--cache=/cache",
                 "--userconfig=/cache/user.npmrc","--globalconfig=/cache/global.npmrc"],control,env,seconds=420)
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
        a,b=fingerprint(proposed),fingerprint(control)
        delta=[{"path":k,"direct":a.get(k),"npm":b.get(k)} for k in sorted(set(a)|set(b)) if a.get(k)!=b.get(k)]
        write("bootstrap-tree-equivalence.json",{"direct_entries":len(a),"control_entries":len(b),
              "direct_sha256":sha(json.dumps(a,sort_keys=True).encode()),"control_sha256":sha(json.dumps(b,sort_keys=True).encode()),
              "difference_count":len(delta),"differences":delta[:1000],"truncated":len(delta)>1000,
              "excluded":["node_modules/.package-lock.json"]})
        need(not delta,"direct bootstrap differs from npm control")
        need(all((target/n).read_bytes()==(graph/n).read_bytes() for target in (proposed,control) for n in PINS),"installer inputs changed")
        RESULT["stages"]["direct-bootstrap-tree"]={"status":"PASS","entries":len(a),"packages":113,"full_npm_cli_used_for_candidate":False}
        # Only after exact tree equality and fresh zero audits, apply the
        # already accepted byte-pinned adapter, then exercise actual
        # Arborist virtual lock loading in the confined direct bootstrap.
        fetcher=proposed/"node_modules/pacote/lib/fetcher.js"
        need(blob(fetcher.read_bytes())=="20c0d67548a7d2d8b1614289c8917ba864f15bb7","Pacote original differs")
        patched=safe(r14,"evidence/pacote-fetcher-patched.js").read_bytes()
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
        return {"status":"PASS","packages":113,"tree_entries":len(a),"fresh_audits":True,
                "candidate_full_npm_cli_used":False,"virtual_graphs":2,"scope":"direct bootstrap and virtual lock loading only"}
    attempt("independent-bootstrap",bootstrap)
    RESULT["limits"]=["Published application, wheel/HPO and Windows browser acceptance preserved; no application rebuild.",
        "Standalone npm inventory is direct installed-instance advisory matching, not full transitive audit or Node binary CVE clearance.",
        "Candidate Node archive requires explicitly trusted maintainer release keyring and signature verification; candidate Node/npm not executed.",
        "Independent bootstrap uses exact retained package inputs; existing npm remains a fresh audit and control tool, not candidate bootstrap.",
        "Production packaging policy, independent audit backend and live service applicability remain open."]
    missing=[]
    n=RESULT["stages"].get("node24-release-metadata",{})
    if not n.get("checksum_signature_verified") or not n.get("archive_verified"):
        missing.append("signed Node candidate")
    npm_labels=("bundled-toolchain-audit","signed-node-bundled-audit","npm-major11","npm-latest")
    if not any(RESULT["stages"].get(k,{}).get("matching_advisory_instances")==0 for k in npm_labels):
        missing.append("standalone npm advisory remediation")
    if RESULT["stages"].get("independent-bootstrap",{}).get("status")!="PASS":
        missing.append("independent locked installer bootstrap")
    missing.extend(["independent audit backend qualification","production packaging policy","live service applicability"])
    RESULT["incomplete_gates"]=missing
    RESULT["status"]="INCOMPLETE"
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
