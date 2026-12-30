#!/usr/bin/env python3
"""Milestone 7 R3: recover confined compiler access and integrate verified WebUI release bytes.
Offline exact installs; independent audits and installed wheel/HPO/browser gates.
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
RUN = Path(tempfile.mkdtemp(prefix="milestone7-integrated-wheel-browser-r3-", dir=ROOT))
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

def write(name, value):
    (E / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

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
    hist = historical()
    write("historical-before.json", hist)
    before = snapshot()
    write("repository-before.json", before)
    need(git("rev-parse", PARENT + "^{commit}").decode().strip() == PARENT, "pinned published commit unavailable")
    pub = json.loads(safe(ROOT / PRIOR[-13][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
    preflight = load(safe(ROOT / PRIOR[-12][0], "evidence/summary.json"))
    need(preflight["status"] == "COLLECTED_NOT_ACCEPTED" and preflight["preservation"] == "PASS" and preflight["stages"]["webui-clean-install"]["status"] == "PASS" and not preflight["errors"], "preflight disposition differs")
    r2 = load(safe(ROOT / PRIOR[-11][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_webui_for_review"] == "webui-standalone-npm" and r2["stages"]["selected-webui-install"]["status"] == "PASS" and not r2["errors"], "R2 disposition differs")
    r3 = load(safe(ROOT / PRIOR[-10][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_webui_for_review"] == "build-major" and r3["stages"]["selected-webui-install"]["status"] == "PASS" and not r3["errors"], "R3 disposition differs")
    r4 = load(safe(ROOT / PRIOR[-9][0], "evidence/summary.json"))
    need(r4["status"] == "COLLECTED_NOT_ACCEPTED" and r4["preservation"] == "PASS" and r4["selected_webui_for_review"] == "workbox-repair" and not r4["errors"], "R4 disposition differs")
    need(r4["stages"]["selected-build"]["checks"]["typecheck"]["status"] == "PASS" and r4["stages"]["selected-build"]["checks"]["release"]["status"] == "FAIL", "R4 build disposition differs")
    r5 = load(safe(ROOT / PRIOR[-8][0], "evidence/summary.json"))
    need(r5["preservation"] == "PASS" and r5["selected_webui_for_review"] == "r4-reference" and not r5["errors"], "R5 diagnostic disposition differs")
    need(r5["stages"]["build-deps"]["status"] == "BLOCKED" and r5["stages"]["r4-reference"]["status"] == "BLOCKED", "R5 blocker disposition differs")
    for name, expected in (("package.json","ede9ed57ee28528b19881f723849fb01113c7efecf781bc04d56c1f2ceb6db40"),("package-lock.json","9f54d756412b34fec7b59580e5f6f55b6db917a62d539eb085db61d838dfe3d8")):
        need(digest(safe(ROOT / PRIOR[-8][0], "evidence/remove-legacy/" + name)) == expected, "R5 uninstall graph identity differs")
    removed_manifest = load(safe(ROOT / PRIOR[-8][0], "evidence/remove-legacy/package.json"))
    removed_lock = load(safe(ROOT / PRIOR[-8][0], "evidence/remove-legacy/package-lock.json"))
    need("@uifabric/react-hooks" not in removed_manifest["dependencies"] and not any(k.endswith("/@uifabric/react-hooks") for k in removed_lock["packages"]), "R5 legacy package remains")
    RESULT["stages"]["r5-uninstall-evidence"] = {"status":"VERIFIED", "audit_accepted":False}
    r6 = load(safe(ROOT / PRIOR[-7][0], "evidence/summary.json"))
    short = load(safe(ROOT / PRIOR[-6][0], "evidence/summary.json"))
    need(r6["status"] == "INCOMPLETE" and r6["preservation"] == "PASS" and
         r6["selected_webui_for_review"] == "react-router" and r6["react_candidates"] == ["react-router"], "R6 disposition differs")
    need(short["status"] == "INCOMPLETE" and short["preservation"] == "PASS" and len(short["commands"]) == 2, "short R6 disposition differs")
    need(r6["stages"]["react-router"]["audits"]["production"]["counts"]["total"] == 0 and
         r6["stages"]["react-router"]["guard_issues"] == [] and
         r6["stages"]["build-deps"]["guard_issues"] == ["lifecycle inventory differs from R4"], "R6 graph receipts differ")
    r7dir=ROOT/PRIOR[-5][0]
    r7=load(safe(r7dir,"evidence/summary.json"))
    need(r7["status"]=="INCOMPLETE" and r7["preservation"]=="FAIL" and r7["errors"]==["preservation differs"],"R7 disposition differs")
    for label in ("repository","historical"):
        need(safe(r7dir,"evidence/"+label+"-before.json").read_bytes()==safe(r7dir,"evidence/"+label+"-after.json").read_bytes(),"R7 actual preservation receipts differ: "+label)
    r7driver=safe(r7dir,"driver.py").read_bytes()
    need(blob(r7driver)=="acf2f721b99d9f337903245562eb51f463eb8316" and
         b"for before,after in (" in r7driver,"R7 shadowing cause differs")
    for label in ("control-build","selected-build"):
        row=r7["stages"][label]
        need(all(row["checks"][k]["status"]=="PASS" for k in ("sandbox","sass-prebuilt","typecheck")) and
             row["checks"]["release"]["status"]=="FAIL","R7 build disposition differs")
    RESULT["stages"]["r7-preservation-review"]={"status":"RECEIPTS_MATCH","original_controller":"FAIL",
        "cause":"top-level App patch loop overwrote before snapshot variable","prior_failure_retained":True}
    r8dir=ROOT/PRIOR[-4][0]
    r8=load(safe(r8dir,"evidence/summary.json"))
    need(r8["status"]=="COLLECTED_NOT_ACCEPTED" and r8["preservation"]=="PASS" and
         r8["selected_webui_for_review"]=="selected-modern" and r8["production_audit_gate"]=="PASS" and
         r8["full_audit_gate"]=="FAIL_OR_BLOCKED" and not r8["errors"] and not r8["incomplete_gates"],"R8 disposition differs")
    for label in ("control-build","selected-build"):
        need(all(r8["stages"][label]["checks"][k]["status"]=="PASS" for k in ("sandbox","sass-prebuilt","typecheck","release")),"R8 build disposition differs")
    r9dir=ROOT/PRIOR[-3][0]
    r9=load(safe(r9dir,"evidence/summary.json"))
    need(r9["status"]=="COLLECTED_NOT_ACCEPTED" and r9["preservation"]=="PASS" and
         r9["selected_webui_for_review"]=="html-static" and r9["production_audit_gate"]=="PASS" and
         r9["full_audit_gate"]=="PASS" and not r9["errors"] and not r9["incomplete_gates"],"R9 disposition differs")
    need(all(r9["stages"]["selected-build"]["checks"][k]["status"]=="PASS" for k in
         ("sandbox","sass-prebuilt","renderer","typecheck","release","development")),"R9 build disposition differs")
    for scope in ("production","full"):
        a=load(safe(r9dir,"evidence/html-static-"+scope+"-audit.stdout"))
        need(a["vulnerabilities"]=={} and a["metadata"]["vulnerabilities"]["total"]==0 and "error" not in a,"R9 audit differs")
    r1dir=ROOT/PRIOR[-2][0]
    r1=load(safe(r1dir,"evidence/summary.json"))
    need(r1["status"]=="INCOMPLETE" and r1["preservation"]=="PASS" and
         r1["stages"]["selected-build"]["status"]=="BLOCKED" and
         r1["stages"]["manager-integration"]["status"]=="BLOCKED" and
         r1["stages"]["manager-audits"]["status"]=="BLOCKED" and
         not r1["errors"],"M7 R1 disposition differs")
    for scope in ("production","full"):
        need(r1["stages"]["html-static"]["audits"][scope]["counts"]["total"]==0,"M7 R1 WebUI audit differs")
    need(blob(safe(r1dir,"driver.py").read_bytes())=="644843b1f6f13eec98147d63619af5527c876e45","M7 R1 driver differs")
    m7r2dir=ROOT/PRIOR[-1][0]
    m7r2=load(safe(m7r2dir,"evidence/summary.json"))
    need(m7r2["status"]=="INCOMPLETE" and m7r2["preservation"]=="PASS" and not m7r2["errors"],"M7 R2 disposition differs")
    need(blob(safe(m7r2dir,"driver.py").read_bytes())=="1f54734a085a9df8506e44ae1ea46803b3f1f183","M7 R2 driver differs")
    need(m7r2["stages"]["verified-npm-cache"]["prior_cache_hits"]==1505 and
         m7r2["stages"]["verified-npm-cache"]["registry_fills"]==0 and
         all(v["status"]=="PASS" for v in m7r2["stages"]["verified-npm-cache"]["graphs"].values()),"M7 R2 cache evidence differs")
    need(m7r2["stages"]["manager-integration"]["error"]=="manager-full-native failed (exit 1)" and
         b"Unable to detect compiler type" in safe(m7r2dir,"evidence/manager-full-native.stderr").read_bytes(),"M7 R2 native blocker differs")
    need(all(m7r2["stages"]["selected-build"]["checks"][k]["status"]=="PASS" for k in
         ("sandbox","sass-prebuilt","renderer","typecheck","release","development")),"M7 R2 WebUI disposition differs")
    for name, (h, oid) in PINS.items():
        b = git("show", PARENT + ":" + MANAGER + name)
        need(sha(b) == h and blob(b) == oid, "published manager identity differs: " + name)
    sources = {}
    for path, oid in SOURCE_PINS.items():
        b = git("show", PARENT + ":" + path)
        need(blob(b) == oid, "source identity differs: " + path)
        sources[path] = b
    for path, b in sources.items():
        dst = E / "source" / path
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_bytes(b)
    write("source-identities.json", {p: {"blob": blob(b), "sha256": sha(b)} for p, b in sources.items()})
    setup = sources["setup_ts.py"].decode()
    packaging = {
        "node_version_declarations": re.findall(r"^node_version\s*=\s*['\"]([^'\"]+)['\"]", setup, re.M),
        "manager_install_unlocked": "_npm('ts/nni_manager', 'install')" in setup,
        "webui_install_unlocked": "_npm('ts/webui', 'install')" in setup,
        "production_install_unlocked": "_npm(str(prod_path), 'install', '--omit', 'dev')" in setup,
        "production_lock_renamed": "'nni_node/package-lock.lock'" in setup,
        "legacy_extraction_without_integrity_check": "tarball.extractall('toolchain')" in setup,
        "setup_requirements": sources["dependencies/setup.txt"].decode().splitlines(),
        "status": "SOURCE_PREFLIGHT_ONLY",
    }
    write("packaging-preflight.json", packaging)
    RESULT["stages"]["packaging"] = packaging
    home, temp, cache, node_cache = (SCRATCH / n for n in ("home", "tmp", "npm-cache", "node-cache"))
    for p in (home, temp, cache, node_cache):
        p.mkdir()
    user_rc, global_rc = SCRATCH / "user.npmrc", SCRATCH / "global.npmrc"
    user_rc.touch()
    global_rc.touch()
    env = {"HOME": str(home), "TMPDIR": str(temp), "PATH": "/usr/bin:/bin",
           "LANG": "C.UTF-8", "LC_ALL": "C.UTF-8", "PYTHONDONTWRITEBYTECODE": "1",
           "npm_config_userconfig": str(user_rc), "npm_config_globalconfig": str(global_rc),
           "npm_config_cache": str(cache), "npm_config_registry": "https://registry.npmjs.org/",
           "npm_config_ignore_scripts": "true", "npm_config_strict_peer_deps": "true",
           "npm_config_legacy_peer_deps": "false", "npm_config_force": "false",
           "npm_config_fund": "false", "npm_config_update_notifier": "false",
           "npm_config_audit_level": "low", "npm_config_fetch_retries": "1",
           "npm_config_fetch_timeout": "30000", "npm_config_fetch_retry_mintimeout": "1000",
           "npm_config_fetch_retry_maxtimeout": "5000"}
    node_archives=[ROOT/dirname/"scratch/node-cache"/ARCHIVE for dirname,_,_ in reversed(PRIOR)]
    node_archives += [REPO / "toolchain/modernization" / ARCHIVE,
                      Path.home() / "code/nni-build/toolchain/modernization" / ARCHIVE]
    for archive in node_archives:
        if archive.is_file() and not archive.is_symlink() and digest(archive) == ARCHIVE_SHA:
            shutil.copyfile(archive, node_cache / ARCHIVE)
            break
    helper = E / "source/modernization/environment/node_toolchain.py"
    command("verified-toolchain", [sys.executable, "-I", "-B", "-c",
        "import runpy,sys; runpy.run_path(sys.argv[1])['ensure_toolchain'](sys.argv[2])",
        helper, node_cache], SCRATCH, env)
    node_root = node_cache / "node-v24.23.0-linux-x64"
    node = node_root / "bin/node"
    cli = node_root / "lib/node_modules/npm/bin/npm-cli.js"
    env["PATH"] = str(node_root / "bin") + ":/usr/bin:/bin"
    def npm(label, args, cwd, accepted=(0,), seconds=900):
        # Retry only read-only registry requests; never retry mutations blindly.
        readonly = args[0] in ("view", "ping")  # each fresh audit scope gets a bounded attempt
        for retry in range(3 if readonly else 1):
            attempt_label = label if retry == 0 else label + "-retry" + str(retry)
            rc, out = command(attempt_label, [node, cli, *args], cwd, env, seconds, tuple(range(256)))
            raw = out.read_bytes() + (E / (attempt_label + ".stderr")).read_bytes()
            transient = any(token in raw for token in (b"EAI_AGAIN", b"ENOTFOUND", b"ETIMEDOUT", b"ECONNRESET", b"ECONNREFUSED", b"EHOSTUNREACH", b"ENETUNREACH"))
            if rc and transient and readonly and retry < 2:
                time.sleep(5 * (retry + 1))
                continue
            need(rc in accepted and not (rc and transient), label + " failed (exit " + str(rc) + ")" + ("; registry transport failure" if transient else ""))
            return rc, out
        raise RuntimeError("unreachable retry state")

    # Registry availability is not a prerequisite for offline build recovery.
    # Fresh audit failures remain independent mandatory gate failures.
    RESULT["stages"]["registry-preflight"]={"status":"NOT_REQUIRED_FOR_OFFLINE_BUILD"}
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



    candidate=SCRATCH/"html-static"
    candidate.mkdir()
    for name,h,oid in (
        ("package.json","14fe00ff4f1949e025d1f1ffbf9b0c3f3de3b53b518582030ecb1f8f3a19a75a","d3534fa3aed9c47654fd85cd43b4a63cb51081b2"),
        ("package-lock.json","db9953d1f624ff1feb6dc0a68b5e038791db8c0bd12bfd2d9b76d0f3e73a9e9c","3c947d17fd3b783360fb6df23b49740dc1eaae0f")):
        raw=safe(r9dir,"evidence/html-static/"+name).read_bytes()
        need(sha(raw)==h and blob(raw)==oid,"R9 graph differs: "+name)
        (candidate/name).write_bytes(raw)
    # R9 lock has exactly one historical metadata omission: glob-parent6.0.2.
    # Preserve the accepted bytes for audit; fill ONLY resolved and integrity
    # in the two v2 lock representations, from pinned prior evidence.
    # This is a new review-only lock artifact, not a fresh graph resolution.
    hydrated=SCRATCH/"html-static-cache-ready"
    hydrated.mkdir()
    shutil.copyfile(candidate/"package.json",hydrated/"package.json")
    exact=load(candidate/"package-lock.json")
    repaired=json.loads(json.dumps(exact))
    old_entry=exact["packages"]["node_modules/glob-parent"]
    need(old_entry["version"]=="6.0.2" and old_entry["dev"] is True and
         "integrity" not in old_entry and "resolved" not in old_entry,"R9 missing identity context differs")
    prior_entry=load(safe(ROOT/R5,"evidence/r4-reference/package-lock.json"))["packages"]["node_modules/glob-parent"]
    supplemental={"resolved":"https://registry.npmjs.org/glob-parent/-/glob-parent-6.0.2.tgz",
                  "integrity":"sha512-XxwI8EOhVQgWp6iDL+3b0r86f4d6AX6zSU55HfB4ydCEuXLXc5FcYeOu+nnGftS4TEju/11rt4KJPTMgbfmv4A=="}
    need(prior_entry["version"]=="6.0.2" and all(prior_entry[k]==v for k,v in supplemental.items()),"prior glob-parent identity differs")
    need(exact["dependencies"]["glob-parent"]["version"]=="6.0.2" and
         not set(supplemental)&set(exact["dependencies"]["glob-parent"]),"legacy lock omission differs")
    repaired["packages"]["node_modules/glob-parent"].update(supplemental)
    repaired["dependencies"]["glob-parent"].update(supplemental)
    check=json.loads(json.dumps(repaired))
    for section,key in (("packages","node_modules/glob-parent"),("dependencies","glob-parent")):
        for field in supplemental:
            del check[section][key][field]
    need(check==exact,"cache-ready lock changed graph")
    (hydrated/"package-lock.json").write_text(json.dumps(repaired,indent=2)+"\n")
    dst=E/"cache-ready-webui"
    dst.mkdir()
    for n in ("package.json","package-lock.json"):
        shutil.copyfile(hydrated/n,dst/n)
    write("lock-metadata-supplement.json",{"original_sha256":digest(candidate/"package-lock.json"),
          "supplemented_sha256":digest(hydrated/"package-lock.json"),"package":"glob-parent@6.0.2",
          "fields":supplemental,"source":R5+"/evidence/r4-reference/package-lock.json",
          "dependency_versions_changed":False,"publication_authorized":False})
    need(blob((hydrated/"package-lock.json").read_bytes())=="097ede17e1616b032f10977e27ad6b6bdadd7b83" and
         (hydrated/"package-lock.json").read_bytes()==safe(m7r2dir,"evidence/cache-ready-webui/package-lock.json").read_bytes(),"M7 R2 supplemented lock differs")
    paths={"html-static":hydrated}
    watcher="node_modules/@parcel/watcher"
    linux="node_modules/@parcel/watcher-linux-x64-glibc"
    def audit(label, path):
        hashes = {n: digest(path / n) for n in ("package.json", "package-lock.json")}
        results = {}
        for scope in ("production", "full"):
            flags = ["--omit=dev"] if scope == "production" else []
            rc, output = npm(label + "-" + scope + "-audit", ["audit", "--package-lock-only", "--json", *flags],
                             path, accepted=(0, 1))
            report = load(output)
            need("error" not in report and isinstance(report.get("vulnerabilities"), dict), "invalid audit")
            counts = report["metadata"]["vulnerabilities"]
            observed = {k: 0 for k in ("critical", "high", "moderate", "low", "info")}
            for v in report["vulnerabilities"].values():
                observed[v["severity"]] += 1
            need(all(observed[k] == counts[k] for k in observed) and sum(observed.values()) == counts["total"],
                 "audit counts differ")
            need(rc == (1 if counts["total"] else 0), "audit exit differs")
            results[scope] = {"counts": counts, "exit": rc, "critical": sorted(k for k, v in report["vulnerabilities"].items() if v["severity"] == "critical")}
        need(hashes == {n: digest(path / n) for n in hashes}, "audit changed graph")
        return results




    # Read only exact lock identities. Copy no prior cache metadata, logs,
    # credentials, or installed executable files. Each tarball is validated
    # against its locked SRI before entering a fresh private content store.
    manager_lock=git("show",PARENT+":"+MANAGER+"package-lock.json")
    need(sha(manager_lock)==PINS["package-lock.json"][0],"manager lock identity differs")
    cache_locks={"webui":load(hydrated/"package-lock.json"),"manager":json.loads(manager_lock)}
    omissions=set(r9["stages"]["selected-build"]["optional_omissions"])
    need(all(cache_locks["webui"]["packages"][k].get("optional") or cache_locks["webui"]["packages"][k].get("devOptional") for k in omissions),"R9 omission not optional")
    need(len(cache_locks["webui"]["packages"])-1-len(omissions)==1356,"R9 install scope differs")
    expected_by_graph={}
    by_digest={}
    strength={"sha512":4,"sha384":3,"sha256":2,"sha1":1}
    def sri_token(entry):
        choices=[]
        for token in str(entry.get("integrity","")).split():
            alg,sep,encoded=token.partition("-")
            if sep and alg in strength:
                binary=base64.b64decode(encoded,validate=True)
                need(len(binary)==hashlib.new(alg).digest_size,"malformed lock integrity")
                choices.append((strength[alg],alg,binary.hex()))
        need(choices,"missing supported lock integrity")
        top=max(x[0] for x in choices)
        matches={(a,h) for score,a,h in choices if score==top}
        need(len(matches)==1,"ambiguous strongest lock integrity")
        return next(iter(matches))
    for label,lock in cache_locks.items():
        expected_by_graph[label]=set()
        for loc,entry in lock["packages"].items():
            if not loc or entry.get("inBundle") or (label=="webui" and loc in omissions):
                continue
            need(not entry.get("link"),"unexpected local link in locked graph")
            alg,h=sri_token(entry)
            url=entry.get("resolved","")
            u=urlsplit(url)
            need(u.scheme=="https" and u.netloc=="registry.npmjs.org" and not u.query and not u.fragment
                 and u.path.startswith("/") and u.path.endswith(".tgz"),"nonregistry tarball URL")
            key=(alg,h)
            expected_by_graph[label].add(key)
            row=by_digest.setdefault(key,{"urls":set(),"locations":[]})
            row["urls"].add(url)
            row["locations"].append(label+":"+loc)
    # Search only explicitly pinned historical run scratch cache directories.
    # They are not trusted as evidence; the lock digest authenticates bytes.
    cache_roots=[]
    for dirname,_,_ in reversed(PRIOR):
        scratch=ROOT/dirname/"scratch"
        if scratch.is_dir() and not scratch.is_symlink():
            for content in sorted(scratch.glob("*/_cacache/content-v2")):
                if all(not p.is_symlink() for p in (content,content.parent,content.parent.parent)) and content.is_dir():
                    cache_roots.append(content)
    destroot=cache/"_cacache/content-v2"
    def relpath(key):
        alg,h=key
        return Path(alg,h[:2],h[2:4],h[4:])
    def checked_file(path,key):
        if not path.is_file() or path.is_symlink():
            return False
        with path.open("rb") as f:
            return hashlib.file_digest(f,key[0]).hexdigest()==key[1]
    cache_receipts={}
    missing=[]
    for key in sorted(by_digest):
        rel=relpath(key)
        dst=destroot/rel
        copied=False
        for root in cache_roots:
            src=root/rel
            if any(p.is_symlink() for p in (src,src.parent,src.parent.parent,src.parent.parent.parent)):
                continue
            if checked_file(src,key):
                dst.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(src,dst)
                need(checked_file(dst,key),"copied tarball integrity differs")
                cache_receipts[key]={"source":str(root.relative_to(ROOT)),"bytes":dst.stat().st_size,"status":"VERIFIED_PRIOR_CACHE"}
                copied=True
                break
        if not copied:
            missing.append(key)
    print("LOCKED CACHE: reused",len(cache_receipts),"missing",len(missing),flush=True)
    # Fill only missing tarballs; each curl has a hard time limit, no redirect,
    # no alternative host, no proxy credentials, and no TLS bypass.
    # Stop after a failed batch rather than retry an entire npm ci for 20 min.
    def fetch_missing(key):
        dst=destroot/relpath(key)
        dst.parent.mkdir(parents=True,exist_ok=True)
        url=sorted(by_digest[key]["urls"])[0]
        tmp=dst.with_suffix(".partial")
        args=["/usr/bin/curl","--disable","--proto","=https","--noproxy","*","--fail","--silent","--show-error",
              "--connect-timeout","8","--max-time","25","--max-filesize","104857600","--output",str(tmp),url]
        try:
            p=subprocess.run(args,env=env,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,timeout=30)
            if p.returncode!=0 or not checked_file(tmp,key):
                return {"status":"FETCH_FAILED","exit":p.returncode,"stderr_sha256":sha(p.stderr)}
            tmp.rename(dst)
            need(checked_file(dst,key),"downloaded tarball differs")
            return {"status":"VERIFIED_REGISTRY_TARBALL","bytes":dst.stat().st_size}
        except Exception as exc:
            return {"status":"FETCH_FAILED","error":type(exc).__name__}
        finally:
            tmp.unlink(missing_ok=True)
    deadline=time.monotonic()+480
    for start in range(0,len(missing),8):
        if time.monotonic()>=deadline:
            break
        batch=missing[start:start+8]
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            rows=list(pool.map(fetch_missing,batch))
        cache_receipts.update(zip(batch,rows))
        if any(row["status"]=="FETCH_FAILED" for row in rows):
            break
    cache_status={}
    for label,keys in expected_by_graph.items():
        absent=[k for k in sorted(keys) if not checked_file(destroot/relpath(k),k)]
        cache_status[label]={"status":"PASS" if not absent else "BLOCKED","unique_tarballs":len(keys),
                             "missing":[a+"-"+h for a,h in absent]}
    write("cache-integrity-receipt.json",{"graphs":cache_status,"entries":[
        {"algorithm":k[0],"digest":k[1],"locations":by_digest[k]["locations"],"urls":sorted(by_digest[k]["urls"]),
         **cache_receipts.get(k,{"status":"NOT_FETCHED"})} for k in sorted(by_digest)]})
    RESULT["stages"]["verified-npm-cache"]={"status":"COLLECTED","graphs":cache_status,
         "prior_cache_hits":sum(v["status"]=="VERIFIED_PRIOR_CACHE" for v in cache_receipts.values()),
         "registry_fills":sum(v["status"]=="VERIFIED_REGISTRY_TARBALL" for v in cache_receipts.values()),
         "cache_indexes_reused":False}
    def require_cache(label):
        need(cache_status[label]["status"]=="PASS",label+" locked tarball cache incomplete; see cache-integrity-receipt.json")
    # Offline npm ci validates the graph independently. A failed offline
    # install is reported, not silently retried with unbounded network access.

    source_specs={
        "src/components/experiment/overview/basic/BasicInfo.tsx":("61e534b67bafe9b435c679f7b6e002aaff6fb953","f8cdd6aaa8a9b241047d599874f531a1593799fb"),
        "src/index.tsx":("d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af","d168dbfc0609b8fdf682e5ac67ce1a0364863a4f"),
        "src/App.tsx":("3d331ad9d4e79135d325ac10e2e4b8b83851c146","13fd0626ecfadf0b8f9640747c16d683b177a83d"),
        "scripts/config/webpack.config.js":("33e5f814ae8ab140ca403fc0b89b1128b4a7baf0","4e38775413b79b665622a630d5c5260890d3d9be"),
        "scripts/config/webpack.config.dev.js":("3bc18ffb790593218ce89bb49db9d280c247a8dd","ad35988e81e2b240e051211c8d2aad025fb232be"),
        "scripts/config/static-html-plugin.js":(None,"63ad5bce58b2bb12db150fcecb91d5196b7b01f0")}
    source_pins={k:v[0] for k,v in source_specs.items()}
    source_changes={}
    for rel,(old_oid,new_oid) in source_specs.items():
        raw=safe(r9dir,"evidence/proposed-source/"+rel).read_bytes()
        need(blob(raw)==new_oid,"R9 source differs: "+rel)
        source_changes[rel]=raw
    write("exact-webui-candidate.json",{**{n:{"blob":blob((candidate/n).read_bytes()),"sha256":digest(candidate/n)} for n in ("package.json","package-lock.json")},
        **{rel:{"before":source_pins[rel],"blob":blob(raw),"sha256":sha(raw)} for rel,raw in source_changes.items()}})
    def build_probe(label,graph,react):
        work=SCRATCH/label
        work.mkdir()
        archive=work/"source.tar"
        archive.write_bytes(git("archive","--format=tar",PARENT,"ts/webui",timeout=180))
        with tarfile.open(archive,"r:") as t:
            members=t.getmembers()
            need(len(members)<100000 and sum(m.size for m in members)<512*1024*1024,"source archive exceeds bound")
            for m in members:
                p=PurePosixPath(m.name)
                need(not p.is_absolute() and ".." not in p.parts and p.parts[:2]==("ts","webui") or
                     m.name in ("ts","ts/"),"unexpected source member")
                need(m.isfile() or m.isdir(),"nonregular WebUI source member")
            t.extractall(work,members=members,filter="data")
        archive.unlink()
        app=work/"ts/webui"
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(paths[graph]/n,app/n)
        need(set(source_changes)==set(source_pins),"source proposal missing")
        for rel,raw in source_changes.items():
            target=app/rel
            if source_pins[rel] is None:
                need(not target.exists(),"new plugin path already exists")
            else:
                need(blob(target.read_bytes())==source_pins[rel],"scratch source differs: "+rel)
            target.write_bytes(raw)
        source_hashes={rel:digest(app/rel) for rel in source_changes}
        hashes={n:digest(app/n) for n in ("package.json","package-lock.json")}
        require_cache("webui")
        npm(label+"-ci",["ci","--offline","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],app,seconds=420)
        npm(label+"-ls",["ls","--all","--json"],app)
        lock=load(app/"package-lock.json")
        checked,omitted=0,[]
        for k,v in lock["packages"].items():
            if not k:
                continue
            p=app/k/"package.json"
            if not p.is_file():
                need(v.get("optional") or v.get("devOptional"),"missing nonoptional package: "+k)
                omitted.append(k)
            else:
                need(load(p).get("version")==v.get("version"),"installed version differs: "+k)
                checked+=1
        need(hashes=={n:digest(app/n) for n in hashes},"locked graph changed")
        need((app/linux/"package.json").is_file() and (app/watcher/"package.json").is_file(),"prebuilt watcher missing; no lifecycle fallback")
        row={"status":"COLLECTED","graph":graph,"checked_installed_versions":checked,
             "optional_omissions":omitted,"hashes":hashes,"lifecycle_executed":False,
             "source_migration":react,"build_executed":False,"checks":{}}
        RESULT["stages"][label+"-install"]=row
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        if not bwrap:
            row["checks"]["sandbox"]={"status":"BLOCKED","reason":"bubblewrap not installed; no unrestricted fallback"}
            return row
        # The sandbox can see only the disposable source, verified Node, system
        # libraries, /dev and /proc; no host home, npm cache or credentials.
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv",
              "--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                if Path(p).is_symlink():
                    base+=["--symlink",os.readlink(p),p]
                else:
                    base+=["--ro-bind",p,p]
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home",
               "--dir","/home/runner","--bind",str(app),"/work","--ro-bind",str(node_root),"/toolchain",
               "--chdir","/work","--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
               "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
               "--setenv","CI","true","--setenv","npm_config_ignore_scripts","true",
               "--setenv","npm_config_offline","true","--setenv","BROWSERSLIST_IGNORE_OLD_DATA","1"]
        # Positive process identity + negative external connectivity check.
        probe="const fs=require('node:fs');const net=require('node:net');if(fs.existsSync('/home/"+Path.home().name+"'))process.exit(2);const s=net.connect(1,'192.0.2.1');s.on('connect',()=>process.exit(3));s.on('error',e=>process.exit(['ENETUNREACH','EHOSTUNREACH','ECONNREFUSED'].includes(e.code)?0:4));setTimeout(()=>process.exit(5),2000);"
        rc,_=command(label+"-sandbox",base+["/toolchain/bin/node","-e",probe],app,env,seconds=20,accepted=tuple(range(0,256)))
        row["checks"]["sandbox"]={"status":"PASS" if rc==0 else "BLOCKED","exit":rc}
        if rc!=0:
            return row
        # Confirm Sass uses the installed prebuilt dependency, with no install
        # scripts and no network. Compile a deterministic tiny SCSS fixture.
        prebuilt="const assert=require('node:assert/strict');const w=require('@parcel/watcher');assert.equal(typeof w.subscribe,'function');assert.ok(Object.keys(require.cache).some(p=>p.startsWith('/work/node_modules/@parcel/watcher-linux-x64-glibc/')&&p.endsWith('.node')),'expected prebuilt native addon not loaded');const s=require('sass');assert.match(s.compileString('.probe { color: red; }').css,/color: red/);console.log('PREBUILT_SASS PASS');"
        rc,_=command(label+"-sass-prebuilt",base+["/toolchain/bin/node","-e",prebuilt],app,env,seconds=60,accepted=tuple(range(0,256)))
        row["checks"]["sass-prebuilt"]={"status":"PASS" if rc==0 else "FAIL","exit":rc}
        if rc!=0:
            return row
        # Positive and negative tests of the exact renderer, without browser
        # or template execution. Reject paths, schemes, markup and duplicate slots.
        renderer_test="""const assert=require('node:assert/strict');const {render}=require('./scripts/config/static-html-plugin');const tpl='<html><head><link href="%PUBLIC_URL%/icon.png"></head><body><div id="root"></div></body></html>';const out=render(tpl,['static/js/runtime.js','static/css/main.css','static/js/main.js','static/js/main.js']);assert.match(out,/href=".\\/icon.png"/);assert.match(out,/href=".\\/static\\/css\\/main.css"/);assert.ok(out.indexOf('runtime.js')<out.indexOf('main.js'));assert.equal(out.match(/main[.]js/g).length,1);for(const bad of ['../x.js','/x.js','x/../y.js','https://x/y.js','x"y.js','x<y.js','x.js?foo','x.txt'])assert.throws(()=>render(tpl,[bad]));assert.throws(()=>render(tpl.replace('</body>',''),['x.js']));assert.throws(()=>render(tpl,['x.css']));console.log('STATIC_HTML_RENDERER PASS');"""
        rc,_=command(label+"-renderer",base+["/toolchain/bin/node","-e",renderer_test],app,env,seconds=60,accepted=tuple(range(0,256)))
        row["checks"]["renderer"]={"status":"PASS" if rc==0 else "FAIL","exit":rc}
        if rc!=0:
            return row
        for name,args,seconds in (
            ("typecheck",["node_modules/typescript/bin/tsc","--noEmit","--pretty","false"],420),
            ("release",["--max-old-space-size=3072","scripts/productionBuild.js"],1200)):
            rc,_=command(label+"-"+name,base+["/toolchain/bin/node",*args],app,env,seconds=seconds,accepted=tuple(range(0,256)))
            row["checks"][name]={"status":"PASS" if rc==0 else "FAIL","exit":rc}
        row["build_executed"]=True
        if row["checks"]["release"]["status"]=="PASS":
            build=app/"build"
            need((build/"index.html").is_file() and (build/"asset-manifest.json").is_file(),"missing build outputs")
            files=[{"path":p.relative_to(build).as_posix(),"bytes":p.stat().st_size,"sha256":digest(p)}
                   for p in sorted(build.rglob("*")) if p.is_file() and not p.is_symlink()]
            need(any(x["path"].endswith(".js") and x["bytes"]>0 for x in files),"no JS bundle")
            write(label+"-build-inventory.json",files)
            row["build_files"]=len(files)
            # Verify generated service worker contains all JS assets above the
            # old 2 MiB limit and within the explicitly proposed 5 MiB budget.
            sw=build/"service-worker.js"
            need(sw.is_file() and sw.stat().st_size>0,"missing generated service worker")
            large=[x["path"] for x in files if x["path"].endswith(".js") and x["bytes"]>2*1024*1024 and x["path"].startswith("static/")]
            sw_text=sw.read_text()
            need(all(x in sw_text for x in large),"large JS asset not present in service worker")
            row["large_precached_assets"]=large
            # Parse HTML without executing it, verify relative assets resolve
            # within the emitted tree, require deferred external scripts,
            # root element and Workbox index precache. Then exercise dev build.
            from html.parser import HTMLParser
            class HtmlCheck(HTMLParser):
                def __init__(self):
                    super().__init__()
                    self.scripts=[]
                    self.styles=[]
                    self.roots=0
                def handle_starttag(self,tag,attrs):
                    a=dict(attrs)
                    if tag=="script":
                        need(a.get("src","").startswith("./") and "defer" in a,"inline or non-deferred script")
                        self.scripts.append(a["src"][2:])
                    if tag=="link" and a.get("rel")=="stylesheet":
                        need(a.get("href","").startswith("./"),"nonrelative CSS")
                        self.styles.append(a["href"][2:])
                    if a.get("id")=="root":
                        self.roots+=1
            def check_html(root):
                html=(root/"index.html").read_text()
                need("%PUBLIC_URL%" not in html,"unresolved public URL")
                parser=HtmlCheck()
                parser.feed(html)
                need(parser.roots==1 and parser.scripts and len(parser.scripts)==len(set(parser.scripts)),"invalid HTML root/scripts")
                for name in parser.scripts+parser.styles:
                    need((root/name).is_file() and (root/name).stat().st_size>0,"missing emitted HTML asset: "+name)
                return {"scripts":parser.scripts,"styles":parser.styles,"root_count":parser.roots}
            row["html"]=check_html(build)
            need("index.html" in sw_text,"HTML missing from service worker")
            (E/(label+"-index.html")).write_bytes((build/"index.html").read_bytes())
            release_tree=SCRATCH/"webui-release"
            need(not release_tree.exists(),"duplicate release stage")
            shutil.copytree(build,release_tree,symlinks=False)
            need(all(digest(release_tree/x["path"])==x["sha256"] for x in files),"release copy differs")
            rc,_=command(label+"-development",base+["/toolchain/bin/node","--max-old-space-size=3072","scripts/developmentBuild.js"],app,env,seconds=1200,accepted=tuple(range(0,256)))
            row["checks"]["development"]={"status":"PASS" if rc==0 else "FAIL","exit":rc}
            if rc==0:
                row["development_html"]=check_html(build)
                (E/(label+"-development-index.html")).write_bytes((build/"index.html").read_bytes())
        need(source_hashes=={rel:digest(app/rel) for rel in source_hashes},"build changed proposed source")
        need(hashes=={n:digest(app/n) for n in hashes},"build changed locked graph")
        return row


    def reuse_webui_release():
        # Prior stage receipts are pinned by the historical manifest. Only
        # exact emitted files, never old installed modules, enter this stage.
        need((E/"exact-webui-candidate.json").read_bytes()==safe(m7r2dir,"evidence/exact-webui-candidate.json").read_bytes(),"R2 candidate receipt differs")
        row=json.loads(json.dumps(m7r2["stages"]["selected-build"]))
        need(row["hashes"]=={n:digest(hydrated/n) for n in PINS},"R2 installed graph differs")
        inventory=load(safe(m7r2dir,"evidence/selected-build-build-inventory.json"))
        need(len(inventory)==84 and len({v["path"] for v in inventory})==84,"R2 release inventory differs")
        source=m7r2dir/"scratch/webui-release"
        dest=SCRATCH/"webui-release"
        need(source.is_dir() and not source.is_symlink() and not (m7r2dir/"scratch").is_symlink(),"R2 release tree unavailable")
        found={p.relative_to(source).as_posix() for p in source.rglob("*") if p.is_file()}
        need(not any(p.is_symlink() for p in source.rglob("*")) and found=={v["path"] for v in inventory},"R2 release membership differs")
        for v in inventory:
            p=safe(source,v["path"])
            need(p.stat().st_size==v["bytes"] and digest(p)==v["sha256"],"R2 release bytes differ: "+v["path"])
        shutil.copytree(source,dest,symlinks=False)
        need(all(digest(safe(dest,v["path"]))==v["sha256"] for v in inventory),"copied R2 release bytes differ")
        for n in ("selected-build-build-inventory.json","selected-build-index.html","selected-build-development-index.html"):
            shutil.copyfile(safe(m7r2dir,"evidence/"+n),E/n)
        row["evidence_reused_from"]=m7r2dir.name
        row["build_executed"]=False
        row["build_executed_this_run"]=False
        row["release_reuse"]="EXACT_BYTES_VERIFIED"
        return row
    try:
        RESULT["stages"]["selected-build"]=reuse_webui_release()
    except Exception as exc:
        # A failed reuse must not prevent a clean offline rebuild.
        RESULT["stages"]["webui-reuse"]={"status":"BLOCKED","error":str(exc)}
        dest=SCRATCH/"webui-release"
        if dest.exists():
            shutil.rmtree(dest)
        for n in ("selected-build-build-inventory.json","selected-build-index.html","selected-build-development-index.html"):
            (E/n).unlink(missing_ok=True)
        attempt("selected-build",lambda:build_probe("selected-build","html-static",True))

    # The exact manager source and graph already passed the 49-suite matrix.
    # Rebuild only what packaging needs, with its previously reviewed two-hook
    # allowlist in a filesystem/network sandbox. No sudo or maintainer checkout
    # execution, no duplicate full test suite credit.
    checkout=SCRATCH/"integration-repo"
    runner=SCRATCH/"runner"
    runner.mkdir()
    buildvenv=runner/"build-python"
    output=runner/"manager-results"
    output.mkdir()
    installed=runner/"installed-python"
    pipenv=dict(env,PIP_CONFIG_FILE="/dev/null",PIP_INDEX_URL="https://pypi.org/simple",
                PIP_DISABLE_PIP_VERSION_CHECK="1",PIP_NO_INPUT="1",PIP_CACHE_DIR=str(SCRATCH/"pip-cache"))
    pipenv["PATH"]="/usr/bin:/bin"
    py=sys.executable
    def manager_stage():
        command("integration-clone",["/usr/bin/git","-c","core.hooksPath=/dev/null","clone","--shared","--no-checkout",
                "--",REPO,checkout],SCRATCH,env,seconds=300)
        command("integration-checkout",["/usr/bin/git","-C",checkout,"-c","core.hooksPath=/dev/null","checkout","--detach",PARENT],SCRATCH,env,seconds=300)
        for n,(h,oid) in PINS.items():
            raw=(checkout/MANAGER/n).read_bytes()
            need(sha(raw)==h and blob(raw)==oid,"manager checkout differs")
        harness=checkout/CI
        need(blob(harness.read_bytes())=="1c2fde7616b9c1eeda41e898e5d954e603065f69","CI harness differs")
        need(blob((checkout/"dependencies/required.txt").read_bytes())=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
        native_text=harness.read_text().split('cat > "$out/native-shell" <<\'SH\'\n',1)[1].split("\nSH\n",1)[0]+"\n"
        native=output/"native-shell"
        native.write_text(native_text)
        native.chmod(0o700)
        (E/"manager-native-shell").write_text(native_text)
        subprocess.run(["/bin/bash","-n",native],check=True,timeout=30)
        for n in ("user.npmrc","global.npmrc"):
            (output/n).touch()
        # Synthetic passwd/group entries for build tools, not host account files.
        (output/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
        (output/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                base+=(["--symlink",os.readlink(p),p] if Path(p).is_symlink() else ["--ro-bind",p,p])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--dir","/etc","--ro-bind",str(output/"passwd"),"/etc/passwd","--ro-bind",str(output/"group"),"/etc/group",
               "--ro-bind",str(node_root),"/toolchain","--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
               "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
        # Test the compiler-alternatives hypothesis without mounting host /etc.
        # Select real GCC/G++ paths and synthesize only the two alias links.
        compilers={}
        for name in ("gcc","g++"):
            p=Path("/usr/bin")/name
            real=p.resolve(strict=True)
            need(real.is_relative_to(Path("/usr/bin")) and real.is_file() and os.access(real,os.X_OK),"compiler unavailable: "+name)
            compilers[name]={"path":str(real),"sha256":digest(real)}
        base+=["--dir","/etc/alternatives"]
        aliases={}
        for alias,name in (("cc","gcc"),("c++","g++")):
            p=Path("/usr/bin")/alias
            aliases[alias]={"link":os.readlink(p) if p.is_symlink() else None,"resolved":str(p.resolve(strict=False)),"exists":p.exists()}
            if p.is_symlink() and os.path.abspath(p.parent/os.readlink(p))=="/etc/alternatives/"+alias:
                base+=["--symlink",compilers[name]["path"],"/etc/alternatives/"+alias]
        write("compiler-identity.json",{"compilers":compilers,"host_default_aliases":aliases,"host_etc_bound":False})
        base+=["--setenv","CC",compilers["gcc"]["path"],"--setenv","CXX",compilers["g++"]["path"]]
        work=checkout/MANAGER
        prod=output/"production"
        prod.mkdir()
        for n in PINS:
            shutil.copyfile(work/n,prod/n)
        lock=load(work/"package-lock.json")
        hooks={k:v["version"] for k,v in lock["packages"].items() if v.get("hasInstallScript")}
        need(hooks==HOOKS,"manager hook inventory differs")
        counts={}
        def install_and_native(label,target,production):
            hashes={n:digest(target/n) for n in PINS}
            require_cache("manager")
            args=["ci","--offline","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"]
            if production: args.append("--omit=dev")
            npm(label+"-ci",args,target,seconds=420)
            npm(label+"-ls",["ls","--all","--json"]+(["--omit=dev"] if production else []),target)
            checked=0
            for loc,v in lock["packages"].items():
                if not loc: continue
                pkg=target/loc/"package.json"
                if production and v.get("dev"):
                    need(not pkg.exists(),"dev-only manager package installed: "+loc)
                else:
                    need(pkg.is_file() and load(pkg)["version"]==v["version"],"manager package identity differs: "+loc)
                    checked+=1
            counts[label]=checked
            need(load(target/"node_modules/cpu-features/package.json")["scripts"]["install"]=="node buildcheck.js > buildcheck.gypi && node-gyp rebuild","CPU lifecycle differs")
            need(load(target/"node_modules/ssh2/package.json")["scripts"]["install"]=="node install.js","SSH lifecycle differs")
            # Mount only this manager tree, a small dedicated output dir, and
            # read-only verified Node. No access to parent checkout or host home.
            native_out=output/(label+"-native")
            native_out.mkdir()
            shutil.copyfile(native,native_out/"native-shell")
            (native_out/"native-shell").chmod(0o700)
            for n in ("user.npmrc","global.npmrc"):
                (native_out/n).touch()
            sandbox=base+["--bind",str(target),"/work","--bind",str(native_out),"/out","--chdir","/work"]
            settings={"NNI_NATIVE_WORK":"/work","NNI_NATIVE_NODE":"/toolchain/bin/node","NNI_NATIVE_NODE_ROOT":"/toolchain",
                      "NNI_NATIVE_LOG":"/out/lifecycle.tsv","npm_config_cache":"/out/cache",
                      "npm_config_userconfig":"/out/user.npmrc","npm_config_globalconfig":"/out/global.npmrc",
                      "npm_config_offline":"true","npm_config_audit":"false","npm_config_fund":"false",
                      "npm_config_update_notifier":"false","npm_package_config_node_gyp_nodedir":"/toolchain",
                      "npm_package_config_node_gyp_python":"/usr/bin/python3","CI_CHECK_FAIL":"ssh2"}
            for k,v in settings.items(): sandbox+=["--setenv",k,v]
            probe="const fs=require('node:fs');const net=require('node:net');if(fs.existsSync('/home/"+Path.home().name+"'))process.exit(2);const s=net.connect(1,'192.0.2.1');s.on('connect',()=>process.exit(3));s.on('error',e=>process.exit(['ENETUNREACH','EHOSTUNREACH','ECONNREFUSED'].includes(e.code)?0:4));setTimeout(()=>process.exit(5),2000);"
            command(label+"-sandbox",sandbox+["/toolchain/bin/node","-e",probe],target,env,seconds=30)
            # Compile, link and execute tiny programs before lifecycle code.
            (native_out/"probe.c").write_text('#include <stdio.h>\nint main(void) { puts("C_COMPILER_PASS"); return 0; }\n')
            (native_out/"probe.cc").write_text('#include <iostream>\nint main() { std::cout << "CXX_COMPILER_PASS" << std::endl; return 0; }\n')
            compiler_probe=(
                'set -euo pipefail\n"$CC" --version\n"$CXX" --version\n'
                '/usr/bin/cc --version\n/usr/bin/c++ --version\n/usr/bin/make --version\n'
                '"$CC" /out/probe.c -o /out/probe-c\n"$CXX" /out/probe.cc -o /out/probe-cxx\n'
                '/out/probe-c\n/out/probe-cxx\n')
            _,probe_out=command(label+"-compiler",sandbox+["/bin/bash","-c",compiler_probe],target,env,seconds=90)
            need(b"C_COMPILER_PASS" in probe_out.read_bytes() and b"CXX_COMPILER_PASS" in probe_out.read_bytes(),"compiler smoke output differs")
            # Test the exact dependency's compiler detection, including the
            # same preprocessing macro probe, before permitting lifecycle code.
            bc=target/"node_modules/buildcheck"
            need(load(bc/"package.json")["version"]=="0.0.3","buildcheck version differs")
            write(label+"-buildcheck-identity.json",{"version":"0.0.3","lib_index_sha256":digest(bc/"lib/index.js")})
            discovery=r"""const assert=require('node:assert/strict');
const fs=require('node:fs');
const {spawnSync}=require('node:child_process');
const crypto=require('node:crypto');
console.log(JSON.stringify({defaultCC:fs.existsSync('/usr/bin/cc'),defaultCXX:fs.existsSync('/usr/bin/c++'),CC:process.env.CC,CXX:process.env.CXX}));
for(const [variable,lang] of [['CC','c'],['CXX','c++']]){
    const compiler=process.env[variable];
    assert.ok(compiler.startsWith('/usr/bin/'));
    console.log(JSON.stringify({compiler,sha256:crypto.createHash('sha256').update(fs.readFileSync(compiler)).digest('hex')}));
    const args=['-E','-P','-x',lang,'-'];
    const r=spawnSync(compiler,args,{encoding:'utf8',input:'__clang__ __GNUC__ __GNUC_MINOR__ __GNUC_PATCHLEVEL__ __clang_major__ __clang_minor__ __clang_patchlevel__',timeout:30000,maxBuffer:1048576});
    console.log(JSON.stringify({compiler,args,status:r.status,error:r.error?String(r.error):null,stdout:r.stdout,stderr:r.stderr}));
    assert.equal(r.error,undefined);
    assert.equal(r.status,0);
    const values=r.stdout.trim().split(/\s+/);
    assert.equal(values.length,7);
    assert.ok(values.slice(1,4).every(v=>/^\d+$/.test(v)));
}
const BuildEnvironment=require('buildcheck');
const build=new BuildEnvironment({debug:line=>console.log('BUILDCHECK '+line)});
for(const lang of ['c','c++']){
    const r=build.tryCompile(lang,'int main() { return 0; }');
    if(r!==true) console.error(r);
    assert.equal(r,true);
}
assert.equal(build.checkHeader('c','stdio.h'),true);
console.log('CONFINED_COMPILER_AND_BUILDCHECK PASS');
"""
            _,discovery_out=command(label+"-buildcheck",sandbox+["/toolchain/bin/node","-e",discovery],target,env,seconds=180)
            proof=discovery_out.read_text()
            need("CONFINED_COMPILER_AND_BUILDCHECK PASS" in proof and
                 all(v["sha256"] in proof for v in compilers.values()),"compiler identity or discovery marker differs")
            RESULT["stages"][label+"-compiler"]={"status":"PASS","explicit_CC_CXX":True,"buildcheck":"0.0.3"}
            command(label+"-native",sandbox+["/toolchain/bin/node","/toolchain/lib/node_modules/npm/bin/npm-cli.js",
                "rebuild","cpu-features","ssh2","--offline","--foreground-scripts","--ignore-scripts=false","--no-audit","--no-fund",
                "--script-shell=/out/native-shell"],target,env,seconds=900)
            log=(native_out/"lifecycle.tsv").read_text().splitlines()
            need(sorted(x.split("\t")[0] for x in log)==["cpu-features","ssh2"] and len(log)==2,"native lifecycle invocation count differs")
            (E/(label+"-lifecycle.tsv")).write_text("\n".join(log)+"\n")
            js="""const assert=require('node:assert/strict');assert.ok(require('cpu-features')());require('ssh2');for(const p of ['./node_modules/cpu-features/build/Release/cpufeatures.node','./node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node']){const f=require.resolve(p);require(f);assert.ok(require.cache[f]);}console.log('MANAGER_NATIVE PASS');"""
            command(label+"-native-load",sandbox+["/toolchain/bin/node","-e",js],target,env,seconds=60)
            need(hashes=={n:digest(target/n) for n in PINS},"manager graph changed")
            if not production:
                command("manager-typescript",sandbox+["/toolchain/bin/node","node_modules/typescript/bin/tsc",
                    "--project","tsconfig.json","--noEmitOnError","--incremental","false","--pretty","false"],target,env,seconds=420)
        install_and_native("manager-full",work,False)
        install_and_native("manager-production",prod,True)
        need(counts["manager-production"]==193,"production package count differs")
        shutil.copytree(work/"dist",prod,dirs_exist_ok=True)
        shutil.copytree(work/"config",prod/"config")
        shutil.copyfile(node,prod/"node")
        (prod/"node").chmod(0o755)
        need((prod/"main.js").is_file(),"manager output missing")
        return {"status":"PASS","native_hooks":["cpu-features@0.0.4","ssh2@1.11.0"],
                "installed_versions":counts,"manager_typescript":"PASS",
                "prior_matrix_ci":52797524327,"new_suite_credit":0}
    attempt("manager-integration",manager_stage)
    # Independent fresh audit of the exact accepted manager graph, regardless
    # of whether its local runtime stage could execute.
    manager_audit=SCRATCH/"manager-audit"
    manager_audit.mkdir()
    for n,(h,oid) in PINS.items():
        raw=git("show",PARENT+":"+MANAGER+n)
        need(sha(raw)==h and blob(raw)==oid,"manager audit input differs")
        (manager_audit/n).write_bytes(raw)
    # Audits are deliberately deferred until after offline integration/runtime.

    def wheel_build():
        need(RESULT["stages"].get("manager-integration",{}).get("status")=="PASS","manager stage not accepted")
        need(all(RESULT["stages"].get("selected-build",{}).get("checks",{}).get(k,{}).get("status")=="PASS" for k in
                 ("sandbox","sass-prebuilt","renderer","typecheck","release","development")),"WebUI build incomplete")
        stage=checkout/"nni_node"
        need(not stage.exists() and not stage.is_symlink(),"unexpected existing manager stage")
        shutil.copytree(output/"production",stage,symlinks=False)
        (stage/"__init__.py").write_text('"""NNI node.js modules."""\n')
        shutil.copytree(SCRATCH/"webui-release",stage/"static")
        # Ensure exact production graph and no dev-only installed packages.
        lock=load(manager_audit/"package-lock.json")
        checked=0
        for loc,v in lock["packages"].items():
            if not loc:
                continue
            pkg=stage/loc/"package.json"
            if v.get("dev"):
                need(not pkg.exists(),"development package in wheel stage: "+loc)
            else:
                need(pkg.is_file() and load(pkg)["version"]==v["version"],"wheel stage package differs: "+loc)
                checked+=1
        need(checked==193,"manager production count differs")
        # Actual setuptools wheel packaging, using pre-staged exact bytes.
        # This deliberately does not invoke legacy unlocked build_ts.
        command("manager-venv",[py,"-m","venv",buildvenv],SCRATCH,pipenv,seconds=180)
        bp=buildvenv/"bin/python"
        wheelhouse=runner/"python-wheelhouse"
        wheelhouse.mkdir()
        command("python-wheel-download",[bp,"-m","pip","download","--only-binary=:all:","--retries","1","--timeout","15",
                "--dest",wheelhouse,"-r",checkout/"dependencies/required.txt","setuptools","wheel"],SCRATCH,pipenv,seconds=600)
        write("python-wheelhouse-inventory.json",[{"name":p.name,"sha256":digest(p),"bytes":p.stat().st_size}
              for p in sorted(wheelhouse.glob("*.whl"))])
        command("manager-python-deps",[bp,"-m","pip","install","--no-index","--find-links",wheelhouse,
                "--only-binary=:all:","-r",checkout/"dependencies/required.txt","setuptools","wheel"],SCRATCH,pipenv,seconds=300)
        command("manager-pip-check",[bp,"-m","pip","check"],SCRATCH,pipenv)
        command("manager-pip-freeze",[bp,"-m","pip","freeze"],SCRATCH,pipenv)
        setup=checkout/"setup.py"
        need(blob(setup.read_bytes())=="2e53815abfaac08bc821365281c9b009195b4d8e","setup.py identity differs")
        dist=runner/"wheel-dist"
        dist.mkdir()
        # Run setup.py in a private filesystem/network namespace.
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        common=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                common+=(["--symlink",os.readlink(p),p] if Path(p).is_symlink() else ["--ro-bind",p,p])
        common+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
                 "--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp","--setenv","LANG","C.UTF-8",
                 "--setenv","PYTHONDONTWRITEBYTECODE","1","--setenv","PATH","/usr/bin:/bin"]
        command("wheel-build",common+["--bind",str(checkout),"/source","--ro-bind",str(buildvenv),"/venv",
            "--bind",str(dist),"/dist","--chdir","/source","--setenv","NNI_RELEASE","999.0.0",
            "/venv/bin/python","setup.py","bdist_wheel","--plat-name","linux_x86_64","--dist-dir","/dist"],
            checkout,env,seconds=1200)
        wheels=list(dist.glob("*.whl"))
        need(len(wheels)==1,"expected one wheel")
        whl=wheels[0]
        import csv,io
        with zipfile.ZipFile(whl) as w:
            names=w.namelist()
            need(len(names)==len(set(names)) and w.testzip() is None,"wheel archive integrity differs")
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
            for loc,v in lock["packages"].items():
                if not loc: continue
                n="nni_node/"+loc+"/package.json"
                if v.get("dev"):
                    need(n not in names,"dev package in wheel")
                else:
                    need(json.loads(w.read(n))["version"]==v["version"],"wheel package differs")
            for x in load(E/"selected-build-build-inventory.json"):
                need(sha(w.read("nni_node/static/"+x["path"]))==x["sha256"],"wheel WebUI byte mismatch: "+x["path"])
            need(sha(w.read("nni_node/node"))==digest(node),"wheel Node binary differs")
            wheelmeta=[n for n in names if n.endswith(".dist-info/WHEEL")]
            need(len(wheelmeta)==1 and "linux_x86_64" in w.read(wheelmeta[0]).decode(),"wheel platform tag differs")
        write("wheel-identity.json",{"name":whl.name,"sha256":digest(whl),"bytes":whl.stat().st_size,
              "members":len(names),"production_versions":checked,"test_version":"999.0.0","release":False})
        command("installed-venv",[py,"-m","venv",installed],SCRATCH,pipenv,seconds=180)
        ip=installed/"bin/python"
        command("installed-python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,"--only-binary=:all:","-r",checkout/"dependencies/required.txt"],SCRATCH,pipenv,seconds=300)
        command("install-wheel",[ip,"-m","pip","install","--no-index","--no-deps",whl],SCRATCH,pipenv)
        command("installed-pip-check",[ip,"-m","pip","check"],SCRATCH,pipenv)
        command("installed-pip-freeze",[ip,"-m","pip","freeze"],SCRATCH,pipenv)
        return {"status":"PASS","wheel_sha256":digest(whl),"members":len(names),"production_versions":checked,
                "webui_bytes_verified":True,"legacy_build_ts_invoked":False}
    attempt("wheel-build-install",wheel_build)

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
                assert response.status==200 and len(response.read())>0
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
        resultdir=runner/"runtime-results"
        resultdir.mkdir()
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                base+=(["--symlink",os.readlink(p),p] if Path(p).is_symlink() else ["--ro-bind",p,p])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--bind",str(resultdir),"/results","--ro-bind",str(installed),"/venv",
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
        command("installed-hpo-browser",base+["/venv/bin/python","/test.py","/results/hpo"],resultdir,env,seconds=900)
        log=(E/"installed-hpo-browser.stdout").read_text()
        need("INSTALLED_PROVENANCE PASS" in log and "INSTALLED_STATIC_ROUTES PASS" in log and
             '"final_metrics": [14, 15, 24, 25, 34, 35]' in log,"installed HPO/static receipt differs")
        browser_result=load(resultdir/"hpo/browser-result.json")
        write("browser-result.json",browser_result)
        for p in (resultdir/"hpo").glob("browser-*"):
            if p.is_file() and p.stat().st_size<=4*1024*1024:
                shutil.copyfile(p,E/p.name)
        return {"status":"PASS","installed_hpo":True,"static_routes":True,"browser":browser_result}
    attempt("installed-runtime",installed_runtime)
    # Audit each scope independently so an outage in one request does not
    # erase a successful report for another. Never treat historical zero
    # audits or cache integrity as a fresh security gate pass.
    def fresh_audits(label,path):
        hashes={n:digest(path/n) for n in PINS}
        audits={}
        for scope in ("production","full"):
            try:
                opts=["--omit=dev"] if scope=="production" else []
                rc,out=npm(label+"-"+scope+"-audit",["audit","--package-lock-only","--json",*opts],path,accepted=(0,1),seconds=65)
                report=load(out)
                need("error" not in report and isinstance(report["vulnerabilities"],dict),"invalid audit report")
                counts=report["metadata"]["vulnerabilities"]
                observed={k:0 for k in ("critical","high","moderate","low","info")}
                for v in report["vulnerabilities"].values():
                    observed[v["severity"]]+=1
                need(all(observed[k]==counts[k] for k in observed) and sum(observed.values())==counts["total"],"audit count differs")
                need(rc==(1 if counts["total"] else 0),"audit exit differs")
                audits[scope]={"status":"COLLECTED","counts":counts,"exit":rc}
            except Exception as exc:
                audits[scope]={"status":"BLOCKED","error":str(exc)}
        need(hashes=={n:digest(path/n) for n in hashes},"audit changed locked graph")
        return {"status":"COLLECTED" if all(v["status"]=="COLLECTED" for v in audits.values()) else "BLOCKED","audits":audits}
    attempt("html-static",lambda:fresh_audits("html-static",candidate))
    attempt("cache-ready-webui-audits",lambda:fresh_audits("cache-ready-webui",hydrated))
    attempt("manager-audits",lambda:fresh_audits("manager-exact",manager_audit))
    RESULT["limits"]=["Exact R9 graph pinned; offline installs use integrity-verified tarballs, never old installed node_modules.",
        "Review-only glob-parent resolution/integrity metadata supplement from pinned historical lock; no version changes; both locks freshly audited.",
        "Registry failures cannot erase independent build results; fresh audit gates remain mandatory.",
        "R2 emitted WebUI bytes may be reused only against the pinned full inventory; no new WebUI build credit on reuse.",
        "Compiler paths and synthetic aliases are exploratory; C/C++ compilation, linking, execution and actual buildcheck discovery must pass before native hooks.",
        "Wheel built from exact pre-staged manager/WebUI, not legacy build_ts; release packaging migration still requires review.",
        "Manager full suite not repeated: previously accepted exact matrix, new native and build gates only.",
        "Local Python dependency resolution recorded, not a lockfile or cross-platform acceptance.",
        "Standalone npm bundled advisories and signed Node update remain unresolved, no security waiver.",
        "Live external providers/clusters/storage remain untested."]
    missing=[]
    for label in ("manager-integration","wheel-build-install","installed-runtime"):
        if RESULT["stages"].get(label,{}).get("status")!="PASS":
            missing.append(label)
    if RESULT["stages"].get("installed-runtime",{}).get("browser",{}).get("status")!="PASS":
        missing.append("browser")
    for label in ("html-static","cache-ready-webui-audits","manager-audits"):
        audits=RESULT["stages"].get(label,{}).get("audits",{})
        if not all(audits.get(k,{}).get("counts",{}).get("total")==0 for k in ("production","full")):
            missing.append(label+" zero audit")
    for check in ("sandbox","sass-prebuilt","renderer","typecheck","release","development"):
        if RESULT["stages"].get("selected-build",{}).get("checks",{}).get(check,{}).get("status")!="PASS":
            missing.append("WebUI "+check)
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
        RESULT["preservation"] = "PASS"
    except Exception as exc:
        RESULT["preservation"] = "FAIL"
        RESULT["errors"].append(str(exc))
        RESULT["status"] = "INCOMPLETE"
    RESULT["oom_before"], RESULT["oom_after"] = oom_before, oom()
    RESULT.setdefault("limits", ["Incomplete candidate exploration; blocked stages are not accepted.",
                        "No candidate code, build, wheel install, lifecycle or live services executed."])
    RESULT["limits"].append("No merge, release, publication or security waiver.")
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
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete else 1)
