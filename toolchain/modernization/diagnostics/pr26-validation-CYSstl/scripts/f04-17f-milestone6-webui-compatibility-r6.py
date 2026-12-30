#!/usr/bin/env python3
"""Milestone 6 R6: recover registry connectivity and resume exact R5 validation.
Disposable graphs and confined builds only; no publication or security waiver.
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
RUN = Path(tempfile.mkdtemp(prefix="milestone6-webui-compatibility-r6-", dir=ROOT))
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
    pub = json.loads(safe(ROOT / PRIOR[-6][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
    preflight = load(safe(ROOT / PRIOR[-5][0], "evidence/summary.json"))
    need(preflight["status"] == "COLLECTED_NOT_ACCEPTED" and preflight["preservation"] == "PASS" and preflight["stages"]["webui-clean-install"]["status"] == "PASS" and not preflight["errors"], "preflight disposition differs")
    r2 = load(safe(ROOT / PRIOR[-4][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_webui_for_review"] == "webui-standalone-npm" and r2["stages"]["selected-webui-install"]["status"] == "PASS" and not r2["errors"], "R2 disposition differs")
    r3 = load(safe(ROOT / PRIOR[-3][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_webui_for_review"] == "build-major" and r3["stages"]["selected-webui-install"]["status"] == "PASS" and not r3["errors"], "R3 disposition differs")
    r4 = load(safe(ROOT / PRIOR[-2][0], "evidence/summary.json"))
    need(r4["status"] == "COLLECTED_NOT_ACCEPTED" and r4["preservation"] == "PASS" and r4["selected_webui_for_review"] == "workbox-repair" and not r4["errors"], "R4 disposition differs")
    need(r4["stages"]["selected-build"]["checks"]["typecheck"]["status"] == "PASS" and r4["stages"]["selected-build"]["checks"]["release"]["status"] == "FAIL", "R4 build disposition differs")
    r5 = load(safe(ROOT / PRIOR[-1][0], "evidence/summary.json"))
    need(r5["preservation"] == "PASS" and r5["selected_webui_for_review"] == "r4-reference" and not r5["errors"], "R5 diagnostic disposition differs")
    need(r5["stages"]["build-deps"]["status"] == "BLOCKED" and r5["stages"]["r4-reference"]["status"] == "BLOCKED", "R5 blocker disposition differs")
    for name, expected in (("package.json","ede9ed57ee28528b19881f723849fb01113c7efecf781bc04d56c1f2ceb6db40"),("package-lock.json","9f54d756412b34fec7b59580e5f6f55b6db917a62d539eb085db61d838dfe3d8")):
        need(digest(safe(ROOT / PRIOR[-1][0], "evidence/remove-legacy/" + name)) == expected, "R5 uninstall graph identity differs")
    removed_manifest = load(safe(ROOT / PRIOR[-1][0], "evidence/remove-legacy/package.json"))
    removed_lock = load(safe(ROOT / PRIOR[-1][0], "evidence/remove-legacy/package-lock.json"))
    need("@uifabric/react-hooks" not in removed_manifest["dependencies"] and not any(k.endswith("/@uifabric/react-hooks") for k in removed_lock["packages"]), "R5 legacy package remains")
    RESULT["stages"]["r5-uninstall-evidence"] = {"status":"VERIFIED", "audit_accepted":False}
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
    prior = ROOT / PRIOR[-2][0]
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

    def assess(label,path,expected,allow_runtime):
        manifest,lock=load(path/"package.json"),load(path/"package-lock.json")
        export=E/label
        export.mkdir()
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(path/n,export/n)
        issues=[]
        if manifest != expected:
            issues.append("manifest differs from explicit proposed declarations")
        for sec in ("dependencies","devDependencies"):
            if lock["packages"][""].get(sec) != manifest[sec]:
                issues.append("root lock mismatch: "+sec)
        old,new=old_lock["packages"],lock["packages"]
        hooks={k:v["version"] for k,v in new.items() if v.get("hasInstallScript")}
        if hooks!=old_hooks:
            issues.append("lifecycle inventory differs from R4")
        if "npm" in manifest["devDependencies"]:
            issues.append("project npm reintroduced")
        runtime_delta=[k for k in sorted(set(prod(old_lock))|set(prod(lock))) if prod(old_lock).get(k)!=prod(lock).get(k)]
        if runtime_delta and not allow_runtime:
            issues.append("development-only candidate changes production projection")
        for k,v in new.items():
            if k and (k not in old or identity(v)!=identity(old[k])) and not v.get("inBundle"):
                if not (str(v.get("resolved","")).startswith("https://registry.npmjs.org/") and str(v.get("integrity","")).startswith("sha512-")):
                    issues.append("changed package lacks registry SHA512 identity: "+k)
        # Exact registry identities for all explicitly pinned direct upgrades.
        for sec in ("dependencies","devDependencies"):
            for name,version in manifest[sec].items():
                if original[sec].get(name)==version:
                    continue
                matching=[v for v in registry.values() if v["name"]==name and v["version"]==version]
                if not matching or identity(new.get("node_modules/"+name,{}))!={k:matching[0][k] for k in ("version","resolved","integrity")}:
                    issues.append("direct registry identity differs: "+name)
        changed=[{"path":k,"before":old.get(k),"after":new.get(k)} for k in sorted(set(old)|set(new)) if old.get(k)!=new.get(k)]
        write(label+"-delta.json",changed)
        paths[label]=path
        return {"status":"COLLECTED","guard_issues":sorted(set(issues)),
                "runtime_delta":runtime_delta,"changed_lock_entries":len(changed),"hooks":hooks,
                "review_only":True,"audits":audit(label,path)}
    attempt("r4-reference",lambda:assess("r4-reference",reference,original,False))
    need("audits" in RESULT["stages"]["r4-reference"] and not RESULT["stages"]["r4-reference"]["guard_issues"], "reference audit or graph guard incomplete; stop before further registry work")
    def propose(label,parent,updates,overrides,allow_runtime,remove=()):
        p=SCRATCH/label
        copy_graph(parent,p)
        manifest=load(p/"package.json")
        for sec,items in updates.items():
            manifest[sec].update(items)
        for name in remove:
            need(name in manifest["dependencies"],"unknown removed dependency")
            del manifest["dependencies"][name]
        if overrides:
            manifest["overrides"]={**manifest.get("overrides",{}),**overrides}
        (p/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
        write(label+"-proposed-manifest.json",manifest)
        try:
            npm(label+"-resolve",["install",*opts],p)
        except Exception:
            failed=E/(label+"-failed-resolution")
            failed.mkdir()
            for n in ("package.json","package-lock.json"):
                shutil.copyfile(p/n,failed/n)
            raise
        return assess(label,p,manifest,allow_runtime)


    # A single audited legacy hook import prevents strict React 18 resolution.
    # Propose native React useId and createRoot in disposable source, not the PR.
    basic="src/components/experiment/overview/basic/BasicInfo.tsx"
    entry="src/index.tsx"
    source_pins={basic:"61e534b67bafe9b435c679f7b6e002aaff6fb953",entry:"d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af"}
    source_changes={}
    def migration_source():
        result=RESULT["stages"]["webui-source-usage"]
        need(result["legacy_hooks_source_references"]==1,"unexpected legacy hook usage count")
        for path,oid in source_pins.items():
            raw=git("show",PARENT+":ts/webui/"+path)
            need(blob(raw)==oid,"source blob differs: "+path)
            text=raw.decode()
            def replace(a,b):
                nonlocal text
                need(text.count(a)==1,"source context differs: "+path)
                text=text.replace(a,b)
            if path==basic:
                replace("import { useId } from '@uifabric/react-hooks';","")
                replace("useId('callout-label')","'callout-label-' + React.useId()")
                replace("useId('callout-description')","'callout-description-' + React.useId()")
            else:
                replace("import ReactDOM from 'react-dom';","import { createRoot } from 'react-dom/client';")
                replace("ReactDOM.render(","const container = document.getElementById('root');\nif (!container) { throw new Error('Missing WebUI root'); }\ncreateRoot(container).render(")
                replace("    </Suspense>,\n\n    document.getElementById('root')","    </Suspense>")
            source_changes[path]=text.encode()
            dst=E/"proposed-source"/path
            dst.parent.mkdir(parents=True,exist_ok=True)
            dst.write_bytes(source_changes[path])
        return {"status":"COLLECTED","paths":{k:{"before":source_pins[k],"after":blob(v)} for k,v in source_changes.items()}}
    attempt("migration-source",migration_source)

    # Both R4 builds failed because webpack config imports terser-webpack-plugin
    # directly but no installed instance exists. The SCSS loader also has no
    # installed Sass implementation. Add both explicitly with verified registry IDs.
    def build_deps():
        dev={n:get("build-"+n,n,major) for n,major in (("terser-webpack-plugin","5"),("sass","1"))}
        return propose("build-deps",reference,{"devDependencies":dev},{},False)
    attempt("build-deps",build_deps)
    def valid(label):
        row=RESULT["stages"].get(label,{})
        return label in paths and not row.get("guard_issues") and "audits" in row
    # Stage removal on the original React 17 graph first; this lets npm remove
    # legacy peer edges before any React version or type declarations change.
    def remove_legacy(label,parent):
        need(set(source_changes)==set(source_pins),"source migration unavailable")
        p=SCRATCH/label
        copy_graph(parent,p)
        expected=load(p/"package.json")
        del expected["dependencies"]["@uifabric/react-hooks"]
        try:
            npm(label+"-uninstall",["uninstall",*opts,"@uifabric/react-hooks"],p)
        except Exception:
            failed=E/(label+"-failed-resolution")
            failed.mkdir()
            for n in ("package.json","package-lock.json"):
                shutil.copyfile(p/n,failed/n)
            raise
        lock=load(p/"package-lock.json")
        need(not any(k.endswith("/@uifabric/react-hooks") for k in lock["packages"]),
             "legacy hook still reachable after uninstall")
        need("@uifabric/react-hooks" not in lock["packages"][""].get("dependencies",{}),"legacy root edge remains")
        need(not any(k.endswith("/@uifabric/react-hooks") for k in lock.get("dependencies",{})),
             "legacy v2 dependency entry remains")
        return assess(label,p,expected,True)
    base=paths["build-deps"] if valid("build-deps") else reference
    attempt("remove-legacy",lambda:remove_legacy("remove-legacy",base))
    def react_upgrade(label,parent,upgrade_fluent=False,fresh=False):
        dep={n:get("react18-"+n,n,"18") for n in ("react","react-dom")}
        dep["react-router-dom"]=get("router7","react-router-dom","7")
        if upgrade_fluent:
            dep["@fluentui/react"]=get("fluent8","@fluentui/react","8")
        dev={n:get("react18-"+n.replace("@","").replace("/","-"),n,"18") for n in ("@types/react","@types/react-dom")}
        if not fresh:
            return propose(label,parent,{"dependencies":dep,"devDependencies":dev},{},True)
        # Last resort: resolve without stale peer edges, still strict peers.
        # Pin every unrelated direct dependency to the exact R4/base lock
        # version for this exploratory graph; no unrelated broad direct update.
        p=SCRATCH/label
        copy_graph(parent,p)
        manifest,lock=load(p/"package.json"),load(p/"package-lock.json")
        manifest["dependencies"].pop("@uifabric/react-hooks",None)
        for sec,updates in (("dependencies",dep),("devDependencies",dev)):
            for name in manifest[sec]:
                if name not in updates:
                    version=lock["packages"]["node_modules/"+name]["version"]
                    key="fresh-"+name.replace("@","").replace("/","-")
                    need(get(key,name,version)==version,"fresh exact identity differs: "+name)
                    manifest[sec][name]=version
            manifest[sec].update(updates)
        (p/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
        (p/"package-lock.json").unlink()
        write(label+"-proposed-manifest.json",manifest)
        npm(label+"-resolve",["install",*opts],p,seconds=1200)
        return assess(label,p,manifest,True)
    if valid("remove-legacy"):
        attempt("react-router",lambda:react_upgrade("react-router",paths["remove-legacy"]))
        if not valid("react-router"):
            attempt("react-router-fluent",lambda:react_upgrade("react-router-fluent",paths["remove-legacy"],True))
    if not any(valid(x) for x in ("react-router","react-router-fluent")):
        attempt("react-router-fresh",lambda:react_upgrade("react-router-fresh",base,True,True))

    def counts(row):
        return tuple(row["audits"][scope]["counts"][sev] for scope in ("production","full")
                     for sev in ("critical","high","moderate","low","total"))
    # Select only build-repaired candidates (or the reference for diagnosis);
    # removal-only graph is not runnable until React migration is complete.
    routers=[x for x in ("react-router","react-router-fluent","react-router-fresh") if valid(x)]
    options=[x for x in ("build-deps",*routers) if valid(x)]
    selected=min(options,key=lambda x:(counts(RESULT["stages"][x]),RESULT["stages"][x]["changed_lock_entries"])) if options else "r4-reference"
    RESULT["selected_webui_for_review"]=selected
    RESULT["react_candidates"]=routers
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
        need(hashes=={n:digest(app/n) for n in hashes},"build changed locked graph")
        return row
    # Run build-repaired React17 control and best strict React18 candidate.
    if valid("build-deps"):
        attempt("control-build",lambda:build_probe("control-build","build-deps",False))
    if selected!="build-deps" and selected!="r4-reference":
        attempt("selected-build",lambda:build_probe("selected-build",selected,selected in routers))
    if routers and selected not in routers:
        best=min(routers,key=lambda x:counts(RESULT["stages"][x]))
        attempt("react-build",lambda:build_probe("react-build",best,True))
    write("registry-candidate-identities.json",registry)
    # No published secure promzard version in R3; query current metadata rather
    # than invent a patched npm or remove npm functionality.
    def npm_blocker():
        for n in ("promzard","init-package-json"):
            get("npm-residual-"+n,n,"latest")
        return {"status":"COLLECTED","identities":{k:v for k,v in registry.items() if k.startswith("npm-residual-")}}
    attempt("npm-residual-metadata",npm_blocker)
    RESULT["limits"]=["Candidate and isolated build investigation only, no repository source changes or publication.",
                      "No lifecycle execution. Build execution only in verified bubblewrap; unavailable confinement is a blocker.",
                      "No browser, installed wheel or live-service acceptance.",
                      "Remaining HTML minifier and standalone npm advisories require explicit remediation; no suppression.",
                      "Node signed release verification and binary applicability remain open."]
    missing=[]
    if not valid("build-deps"):
        missing.append("build-dependency resolution/audit")
    if not routers:
        missing.append("guarded React18 candidate")
    if not RESULT["stages"].get("control-build",{}).get("build_executed"):
        missing.append("confined React17 control build")
    if not any(RESULT["stages"].get(k,{}).get("build_executed") for k in ("selected-build","react-build")):
        missing.append("confined React18 build")
    RESULT["incomplete_gates"]=missing
    RESULT["status"] = "INCOMPLETE" if missing else "COLLECTED_NOT_ACCEPTED"
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:", str(exc), flush=True)
finally:
    try:
        after_hist = historical()
        after_repo = snapshot()
        write("historical-after.json", after_hist)
        write("repository-after.json", after_repo)
        need(hist is not None and after_hist == hist and before is not None and after_repo == before,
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
