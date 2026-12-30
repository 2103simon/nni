#!/usr/bin/env python3
"""Milestone 6 R8: repair warning-clean WebUI builds and snapshot variable shadowing.
No lifecycle execution, repository publication or security waiver.
"""
import hashlib
import base64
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
RUN = Path(tempfile.mkdtemp(prefix="milestone6-webui-compatibility-r8-", dir=ROOT))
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
    pub = json.loads(safe(ROOT / PRIOR[-9][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
    preflight = load(safe(ROOT / PRIOR[-8][0], "evidence/summary.json"))
    need(preflight["status"] == "COLLECTED_NOT_ACCEPTED" and preflight["preservation"] == "PASS" and preflight["stages"]["webui-clean-install"]["status"] == "PASS" and not preflight["errors"], "preflight disposition differs")
    r2 = load(safe(ROOT / PRIOR[-7][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_webui_for_review"] == "webui-standalone-npm" and r2["stages"]["selected-webui-install"]["status"] == "PASS" and not r2["errors"], "R2 disposition differs")
    r3 = load(safe(ROOT / PRIOR[-6][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_webui_for_review"] == "build-major" and r3["stages"]["selected-webui-install"]["status"] == "PASS" and not r3["errors"], "R3 disposition differs")
    r4 = load(safe(ROOT / PRIOR[-5][0], "evidence/summary.json"))
    need(r4["status"] == "COLLECTED_NOT_ACCEPTED" and r4["preservation"] == "PASS" and r4["selected_webui_for_review"] == "workbox-repair" and not r4["errors"], "R4 disposition differs")
    need(r4["stages"]["selected-build"]["checks"]["typecheck"]["status"] == "PASS" and r4["stages"]["selected-build"]["checks"]["release"]["status"] == "FAIL", "R4 build disposition differs")
    r5 = load(safe(ROOT / PRIOR[-4][0], "evidence/summary.json"))
    need(r5["preservation"] == "PASS" and r5["selected_webui_for_review"] == "r4-reference" and not r5["errors"], "R5 diagnostic disposition differs")
    need(r5["stages"]["build-deps"]["status"] == "BLOCKED" and r5["stages"]["r4-reference"]["status"] == "BLOCKED", "R5 blocker disposition differs")
    for name, expected in (("package.json","ede9ed57ee28528b19881f723849fb01113c7efecf781bc04d56c1f2ceb6db40"),("package-lock.json","9f54d756412b34fec7b59580e5f6f55b6db917a62d539eb085db61d838dfe3d8")):
        need(digest(safe(ROOT / PRIOR[-4][0], "evidence/remove-legacy/" + name)) == expected, "R5 uninstall graph identity differs")
    removed_manifest = load(safe(ROOT / PRIOR[-4][0], "evidence/remove-legacy/package.json"))
    removed_lock = load(safe(ROOT / PRIOR[-4][0], "evidence/remove-legacy/package-lock.json"))
    need("@uifabric/react-hooks" not in removed_manifest["dependencies"] and not any(k.endswith("/@uifabric/react-hooks") for k in removed_lock["packages"]), "R5 legacy package remains")
    RESULT["stages"]["r5-uninstall-evidence"] = {"status":"VERIFIED", "audit_accepted":False}
    r6 = load(safe(ROOT / PRIOR[-3][0], "evidence/summary.json"))
    short = load(safe(ROOT / PRIOR[-2][0], "evidence/summary.json"))
    need(r6["status"] == "INCOMPLETE" and r6["preservation"] == "PASS" and
         r6["selected_webui_for_review"] == "react-router" and r6["react_candidates"] == ["react-router"], "R6 disposition differs")
    need(short["status"] == "INCOMPLETE" and short["preservation"] == "PASS" and len(short["commands"]) == 2, "short R6 disposition differs")
    need(r6["stages"]["react-router"]["audits"]["production"]["counts"]["total"] == 0 and
         r6["stages"]["react-router"]["guard_issues"] == [] and
         r6["stages"]["build-deps"]["guard_issues"] == ["lifecycle inventory differs from R4"], "R6 graph receipts differ")
    r7dir=ROOT/PRIOR[-1][0]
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
    for archive in (REPO / "toolchain/modernization" / ARCHIVE,
                    Path.home() / "code/nni-build/toolchain/modernization" / ARCHIVE):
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
        readonly = args[0] in ("view", "audit", "ping") and args[:2] != ["audit", "fix"]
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

    # Use the same clean environment and verified npm executable as the
    # actual requests. Abort early rather than collecting cascaded DNS errors.
    rc, ping = npm("registry-preflight-ping", ["ping", "--json"], SCRATCH, seconds=100)
    need(rc == 0 and isinstance(load(ping), dict) and "error" not in load(ping), "registry ping invalid")
    rc, metadata = npm("registry-preflight-view", ["view", "react@18.3.1", "version", "--json"], SCRATCH, seconds=100)
    need(rc == 0 and load(metadata) == "18.3.1", "registry metadata control failed")
    RESULT["stages"]["registry-preflight"] = {"status": "PASS", "same_verified_npm": True}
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

    # Pin the exact R4 selected graph; retain the unmodified accepted manager.
    reference = SCRATCH / "webui-reference"
    reference.mkdir()
    prior = ROOT / PRIOR[-5][0]
    for name, h, oid in (
        ("package.json","e23302315140d58299b243131aaf8c25bbafd9cf0626623ebed16c2f1b7eb1ac","4acce2f639e67e7e7068989e3a2defbe7e82e8bd"),
        ("package-lock.json","dae4efc189787e4e7877efe907b210b146019f29cae9fbd89c6961bece15e87d","5e389d3a19f36692726d804db2dd31527e245c34")):
        b = safe(prior, "evidence/workbox-repair/" + name).read_bytes()
        need(sha(b) == h and blob(b) == oid, "R4 selected graph identity differs: " + name)
        (reference / name).write_bytes(b)
    original, old_lock = load(reference / "package.json"), load(reference / "package-lock.json")
    old_hooks = {k:v["version"] for k,v in old_lock["packages"].items() if v.get("hasInstallScript")}
    opts = ["--package-lock-only","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"]
    paths = {}
    def copy_graph(src,dst):
        dst.mkdir()
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(src/n,dst/n)
    def prod(lock):
        return {k:v for k,v in lock["packages"].items() if k and not v.get("dev")}
    def identity(v):
        return {k:v.get(k) for k in ("version","resolved","integrity")}
    def get(label,name,spec):
        if label not in registry:
            resolve(label,name,spec)
        return registry[label]["version"]
    def collect_usage():
        pattern = r"@uifabric/react-hooks|@fluentui/react-hooks|react-router-dom|ReactDOM[.]render|createRoot|html-minifier-terser|HtmlWebpackPlugin|SVGR|@svgr/webpack|Workbox|GenerateSW|InjectManifest|css-minimizer"
        rc,out = command("webui-source-usage",["/usr/bin/git","-C",REPO,"grep","-n","-I","-E",pattern,PARENT,
            "--","ts/webui/src","ts/webui/scripts"],REPO,ENV,seconds=120,accepted=(0,1))
        lines = out.read_text().splitlines()
        return {"status":"COLLECTED","matching_lines":len(lines),
                "legacy_hooks_source_references":sum("@uifabric/react-hooks" in l for l in lines)}
    attempt("webui-source-usage",collect_usage)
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


    # Construct an exact union of two independently inspected R6 lock deltas.
    # No fresh dependency resolution: all nonroot changes are disjoint in both
    # lockfile v2 representations. npm ci is the independent install validator.
    r6dir=ROOT/PRIOR[-3][0]
    expected={
        "build-deps": {
            "package.json": ("8fe7a5f8be6f0a65f9007bac037cb7f73ec9a668ae1a9c07e8988e68c6740daf","499342d640de1b44969db7dbed559eabc0cb1788"),
            "package-lock.json": ("7a6a81d7da732d4b58b2768c1fd4b2bea685e1ca6cb2644034b1762eef411aff","131afe9bc025266a548cd095cc32c52cf709355f")},
        "react-router": {
            "package.json": ("76fa7f4d8b33ed3b6302c79814804f8d138417dbe70992c4d91faf87ce51d2b3","923af03588ceac2832a802bf59208132821dae64"),
            "package-lock.json": ("9df4be8526606ab0c71b5577b33d67e5d30b4cdc1120a60af732af41e4eea012","b157ec3e6778e8e34800024122a94a1d6b0d3ee5")}}
    def export_graph(label,p):
        dst=E/label
        dst.mkdir()
        for name in ("package.json","package-lock.json"):
            shutil.copyfile(p/name,dst/name)
        paths[label]=p
    for label,files in expected.items():
        p=SCRATCH/label
        p.mkdir()
        for name,(h,oid) in files.items():
            raw=safe(r6dir,"evidence/"+label+"/"+name).read_bytes()
            need(sha(raw)==h and blob(raw)==oid,"R6 graph identity differs: "+label+"/"+name)
            (p/name).write_bytes(raw)
        export_graph(label,p)
    bm,bl=load(paths["build-deps"]/"package.json"),load(paths["build-deps"]/"package-lock.json")
    rm,rl=load(paths["react-router"]/"package.json"),load(paths["react-router"]/"package-lock.json")
    need(all(x["lockfileVersion"]==2 for x in (old_lock,bl,rl)),"unexpected lock schema")
    need(bm["dependencies"]==original["dependencies"] and
         set(bm["devDependencies"])-set(original["devDependencies"])=={"sass","terser-webpack-plugin"} and
         all(bm["devDependencies"][k]==v for k,v in original["devDependencies"].items()),"build declarations drift")
    need(bm["devDependencies"]["sass"]=="1.109.0" and bm["devDependencies"]["terser-webpack-plugin"]=="5.6.1","build tool version differs")
    need(rm["dependencies"]["react"]==rm["dependencies"]["react-dom"]=="18.3.1" and rm["dependencies"]["react-router-dom"]=="7.18.8","React identity differs")
    need(prod(bl)==prod(old_lock),"R6 build-only production projection differs")
    need("@uifabric/react-hooks" not in rm["dependencies"] and not any(k.endswith("/@uifabric/react-hooks") for k in rl["packages"]),"legacy hooks retained")
    combined=json.loads(json.dumps(rm))
    combined["devDependencies"].update({k:bm["devDependencies"][k] for k in ("sass","terser-webpack-plugin")})
    lock=json.loads(json.dumps(rl))
    receipt={}
    for section,expected_counts in (("packages",(29,22)),("dependencies",(18,16))):
        base,build,react=(x[section] for x in (old_lock,bl,rl))
        bd={k for k in set(base)|set(build) if base.get(k)!=build.get(k)}
        rd={k for k in set(base)|set(react) if base.get(k)!=react.get(k)}
        need((len(bd),len(rd))==expected_counts,"unexpected delta count "+section)
        need(bd&rd==({""} if section=="packages" else set()),"nonroot delta collision")
        for key in sorted(bd-{""}):
            if key in build:
                lock[section][key]=build[key]
            else:
                lock[section].pop(key,None)
        receipt[section]={"build_delta":sorted(bd),"react_delta":sorted(rd),"overlap":sorted(bd&rd)}
    lock["packages"][""]["devDependencies"]=combined["devDependencies"]
    need(prod(lock)==prod(rl),"combined graph changes React production projection")
    for section in ("dependencies","devDependencies"):
        need(lock["packages"][""].get(section)==combined[section],"combined root mismatch")
    # Only the exact previously observed optional watcher is admitted to
    # exploratory scripts-disabled installation. Its install hook is NOT authorized.
    watcher="node_modules/@parcel/watcher"
    linux="node_modules/@parcel/watcher-linux-x64-glibc"
    for l in (bl,lock):
        hooks={k:v["version"] for k,v in l["packages"].items() if v.get("hasInstallScript")}
        need(hooks=={"node_modules/fsevents":"2.3.2",watcher:"2.6.0"},"unexpected lifecycle hook")
        w=l["packages"][watcher]
        native=l["packages"][linux]
        need(w==bl["packages"][watcher] and w["dev"] is True and w["optional"] is True and
             w["integrity"]=="sha512-7FNeNl8NCE7aINx7WXiKQrPYZWC/hvrTsmk6zmxbI7LTXE7hVek/n8AfVgpe2y82zl3w0HvCHN0bVKMBoJcC0w==","watcher identity differs")
        need(native==bl["packages"][linux] and native["dev"] is True and native["optional"] is True and
             native["os"]==["linux"] and native["cpu"]==["x64"] and native["libc"]==["glibc"] and
             native["integrity"]=="sha512-ulGE6x6Oz6iAwg75T8YQSoguBWasniIbX+QWpaYPcCnDOpdWX3k+4xbEYPZVLxOuoJI+svJJPD3sEj8G7lrQ3A==","native watcher identity differs")
    p=SCRATCH/"combined-exact"
    p.mkdir()
    (p/"package.json").write_text(json.dumps(combined,indent=2)+"\n")
    (p/"package-lock.json").write_text(json.dumps(lock,indent=2)+"\n")
    need(digest(p/"package.json")=="ddde73bbd568bb5305f70e2d62ce6b7ddb6c0ea566501db4f88289e532aab555" and
         digest(p/"package-lock.json")=="9a51af6f1d045595fcca99aeb3812f623b2cc6b9e8b2a67e6b68b92aa4168010","independently reproduced exact union differs")
    export_graph("combined-exact",p)
    write("exact-union-receipt.json",receipt)
    for label in ("build-deps","react-router","combined-exact"):
        attempt(label,lambda label=label:{"status":"COLLECTED","audits":audit(label,paths[label]),
                "review_only":True,"lifecycle_authorized":False})
    # Reuse the two prior source candidates exactly, and fix only the
    # demonstrated missing React children type in the pinned App source.
    basic="src/components/experiment/overview/basic/BasicInfo.tsx"
    entry="src/index.tsx"
    appfile="src/App.tsx"
    source_pins={basic:"61e534b67bafe9b435c679f7b6e002aaff6fb953",entry:"d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af",
                 appfile:"3d331ad9d4e79135d325ac10e2e4b8b83851c146"}
    source_changes={}
    for rel,h in ((basic,"7bc2d221307f145f875d86f514fab74b02af090dd577e749127922cc66eb60dd"),
                  (entry,"37af0540e56d18a4016745eb312ef6db999bffe6f86d96e5ec8d27f4210c4458")):
        raw=safe(r6dir,"evidence/proposed-source/"+rel).read_bytes()
        need(sha(raw)==h,"R6 source candidate identity differs")
        source_changes[rel]=raw
    raw=git("show",PARENT+":ts/webui/"+appfile)
    need(blob(raw)==source_pins[appfile],"App source identity differs")
    text=raw.decode()
    for old_text,new_text in (("class App extends React.Component<{}, AppState>","class App extends React.Component<React.PropsWithChildren<{}>, AppState>"),
                         ("constructor(props: {})","constructor(props: React.PropsWithChildren<{}>)")):
        need(text.count(old_text)==1,"App source context differs")
        text=text.replace(old_text,new_text)
    source_changes[appfile]=text.encode()
    # Reuse R7 source candidates byte-for-byte before correcting the precise
    # Prettier violation. Neither React runtime logic nor other lint rules change.
    for rel,h in ((basic,"7bc2d221307f145f875d86f514fab74b02af090dd577e749127922cc66eb60dd"),
                  (entry,"37af0540e56d18a4016745eb312ef6db999bffe6f86d96e5ec8d27f4210c4458"),
                  (appfile,"e4ef85e90cc1afe8ad311eedae6db8946115539223814dc25656a2b4186e10d6")):
        old_source=safe(r7dir,"evidence/proposed-source/"+rel).read_bytes()
        need(sha(old_source)==h and source_changes[rel]==old_source,"R7 source differs: "+rel)
    old_line=b"if (!container) { throw new Error('Missing WebUI root'); }"
    new_line=b"if (!container) {\n    throw new Error('Missing WebUI root');\n}"
    need(source_changes[entry].count(old_line)==1,"Prettier context differs")
    source_changes[entry]=source_changes[entry].replace(old_line,new_line)
    for path,raw in source_changes.items():
        dst=E/"proposed-source"/path
        dst.parent.mkdir(parents=True,exist_ok=True)
        dst.write_bytes(raw)
    write("source-receipt.json",{k:{"before":source_pins[k],"after":blob(v)} for k,v in source_changes.items()})
    # Check R7 raw graphs against reconstructed originals, then upgrade ONLY
    # sass-loader to a verified stable 16.x version (modern JS API by default).
    for label in ("build-deps","combined-exact"):
        for n in ("package.json","package-lock.json"):
            need((paths[label]/n).read_bytes()==safe(r7dir,"evidence/"+label+"/"+n).read_bytes(),"R7 exact graph differs: "+label)
    meta=resolve("sass-loader16","sass-loader","16")
    need(meta["version"].split(".")[0]=="16","unexpected sass-loader major")
    write("sass-loader-registry-identity.json",meta)
    def modern_graph(label,parent):
        p=SCRATCH/label
        copy_graph(paths[parent],p)
        original_manifest=load(p/"package.json")
        original_lock=load(p/"package-lock.json")
        proposed=json.loads(json.dumps(original_manifest))
        proposed["devDependencies"]["sass-loader"]=meta["version"]
        (p/"package.json").write_text(json.dumps(proposed,indent=2)+"\n")
        npm(label+"-resolve",["install","--package-lock-only","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],p)
        manifest,new=load(p/"package.json"),load(p/"package-lock.json")
        export_graph(label,p)
        need(manifest==proposed,"unexpected manifest change: "+label)
        need(new["packages"][""].get("dependencies")==manifest["dependencies"] and
             new["packages"][""].get("devDependencies")==manifest["devDependencies"],"root lock differs")
        need(prod(new)==prod(original_lock),"Sass loader upgrade changed production graph")
        oldpkgs,newpkgs=original_lock["packages"],new["packages"]
        oldhooks={k:v["version"] for k,v in oldpkgs.items() if v.get("hasInstallScript")}
        hooks={k:v["version"] for k,v in newpkgs.items() if v.get("hasInstallScript")}
        need(hooks==oldhooks,"lifecycle inventory changed")
        for k in hooks:
            need(newpkgs[k]==oldpkgs[k],"lifecycle package changed: "+k)
        need(newpkgs[linux]==oldpkgs[linux],"prebuilt watcher changed")
        for sec in ("dependencies","devDependencies"):
            for name in manifest[sec]:
                if name=="sass-loader":
                    need(identity(newpkgs["node_modules/"+name])=={k:meta[k] for k in ("version","resolved","integrity")},"loader registry identity differs")
                else:
                    need(identity(newpkgs["node_modules/"+name])==identity(oldpkgs["node_modules/"+name]),"unrelated direct identity changed: "+name)
        delta=[]
        for k in sorted(set(oldpkgs)|set(newpkgs)):
            old_entry,new_entry=oldpkgs.get(k),newpkgs.get(k)
            if old_entry==new_entry:
                continue
            delta.append({"path":k,"before":old_entry,"after":new_entry})
            if k and new_entry and (not old_entry or identity(old_entry)!=identity(new_entry)):
                need(not new_entry.get("inBundle") and str(new_entry.get("resolved","")).startswith("https://registry.npmjs.org/") and
                     str(new_entry.get("integrity","")).startswith("sha512-"),"unverified changed registry identity: "+k)
        write(label+"-delta.json",delta)
        return {"status":"COLLECTED","guard":"PASS","production_projection":"EXACT","changed_lock_entries":len(delta),
                "audits":audit(label,p),"lifecycle_authorized":False}
    attempt("control-modern",lambda:modern_graph("control-modern","build-deps"))
    attempt("selected-modern",lambda:modern_graph("selected-modern","combined-exact"))
    # Explicit bounded change to precache policy, not suppression of warnings.
    # R7 emitted one 4.04 MB chunk; 5 MiB includes it but still warns on larger files.
    config="scripts/config/webpack.config.js"
    config_pin="33e5f814ae8ab140ca403fc0b89b1128b4a7baf0"
    raw=git("show",PARENT+":ts/webui/"+config)
    need(blob(raw)==config_pin,"webpack config differs")
    needle=b"          clientsClaim: true,\n"
    need(raw.count(needle)==1,"Workbox config context differs")
    config_change=raw.replace(needle,needle+b"          maximumFileSizeToCacheInBytes: 5 * 1024 * 1024,\n")
    dst=E/"proposed-common-source"/config
    dst.parent.mkdir(parents=True,exist_ok=True)
    dst.write_bytes(config_change)
    write("workbox-policy.json",{"before_blob":config_pin,"after_blob":blob(config_change),
          "maximumFileSizeToCacheInBytes":5*1024*1024,"reason":"observed 4.04 MB R7 chunk","warnings_suppressed":False})
    RESULT["selected_webui_for_review"]="selected-modern"
    RESULT["lifecycle_authorized"]=False
    RESULT["exact_union"]=True
    # Real compilation is an exploratory runtime gate, not security acceptance.
    # Build only in bubblewrap with private home, network and PID namespaces.
    # Do not fall back to an unrestricted user process if sandbox is unavailable.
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
        if react:
            need(set(source_changes)==set(source_pins),"source migration missing")
            for path,b in source_changes.items():
                target=app/path
                need(blob(target.read_bytes())==source_pins[path],"scratch source differs")
                target.write_bytes(b)
        need(blob((app/config).read_bytes())==config_pin,"scratch webpack config differs")
        (app/config).write_bytes(config_change)
        source_hashes={rel:digest(app/rel) for rel in ([config]+(list(source_changes) if react else []))}
        hashes={n:digest(app/n) for n in ("package.json","package-lock.json")}
        npm(label+"-ci",["ci","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],app,seconds=1200)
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
        need(source_hashes=={rel:digest(app/rel) for rel in source_hashes},"build changed proposed source")
        need(hashes=={n:digest(app/n) for n in hashes},"build changed locked graph")
        return row

    # Keep failed audits distinct from build execution; investigate the exact
    # React17 control and combined React18 candidate without publishing either.
    if RESULT["stages"].get("control-modern",{}).get("guard")=="PASS":
        attempt("control-build",lambda:build_probe("control-build","control-modern",False))
    if RESULT["stages"].get("selected-modern",{}).get("guard")=="PASS":
        attempt("selected-build",lambda:build_probe("selected-build","selected-modern",True))
    RESULT["limits"]=["Exact union is exploratory; optional watcher admission is not lifecycle approval.",
                      "No lifecycle execution, browser, installed wheel or live-service acceptance.",
                      "HTML minifier advisories, standalone npm and Node security remain separate gates."]
    missing=[]
    for label in ("build-deps","react-router","combined-exact","control-modern","selected-modern"):
        if "audits" not in RESULT["stages"].get(label,{}):
            missing.append(label+" audit")
    for label in ("control-build","selected-build"):
        row=RESULT["stages"].get(label,{})
        for check in ("sandbox","sass-prebuilt","typecheck","release"):
            if row.get("checks",{}).get(check,{}).get("status")!="PASS":
                missing.append(label+" "+check)
    a=RESULT["stages"].get("selected-modern",{}).get("audits",{})
    RESULT["production_audit_gate"]="PASS" if a.get("production",{}).get("counts",{}).get("total")==0 else "FAIL_OR_BLOCKED"
    RESULT["full_audit_gate"]="PASS" if a.get("full",{}).get("counts",{}).get("total")==0 else "FAIL_OR_BLOCKED"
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
