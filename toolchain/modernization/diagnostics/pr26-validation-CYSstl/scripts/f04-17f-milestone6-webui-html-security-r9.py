#!/usr/bin/env python3
"""Milestone 6 R9: remove vulnerable HTML toolchain; validate static HTML and confined builds.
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
    ("milestone6-webui-compatibility-r8-5demrk7o", "4db35c2050b95b2553b27a511cda631189048dc5ca858d4654d5f4fa2ef93f7b", 97),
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
RUN = Path(tempfile.mkdtemp(prefix="milestone6-webui-html-security-r9-", dir=ROOT))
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
    pub = json.loads(safe(ROOT / PRIOR[-10][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
    preflight = load(safe(ROOT / PRIOR[-9][0], "evidence/summary.json"))
    need(preflight["status"] == "COLLECTED_NOT_ACCEPTED" and preflight["preservation"] == "PASS" and preflight["stages"]["webui-clean-install"]["status"] == "PASS" and not preflight["errors"], "preflight disposition differs")
    r2 = load(safe(ROOT / PRIOR[-8][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_webui_for_review"] == "webui-standalone-npm" and r2["stages"]["selected-webui-install"]["status"] == "PASS" and not r2["errors"], "R2 disposition differs")
    r3 = load(safe(ROOT / PRIOR[-7][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_webui_for_review"] == "build-major" and r3["stages"]["selected-webui-install"]["status"] == "PASS" and not r3["errors"], "R3 disposition differs")
    r4 = load(safe(ROOT / PRIOR[-6][0], "evidence/summary.json"))
    need(r4["status"] == "COLLECTED_NOT_ACCEPTED" and r4["preservation"] == "PASS" and r4["selected_webui_for_review"] == "workbox-repair" and not r4["errors"], "R4 disposition differs")
    need(r4["stages"]["selected-build"]["checks"]["typecheck"]["status"] == "PASS" and r4["stages"]["selected-build"]["checks"]["release"]["status"] == "FAIL", "R4 build disposition differs")
    r5 = load(safe(ROOT / PRIOR[-5][0], "evidence/summary.json"))
    need(r5["preservation"] == "PASS" and r5["selected_webui_for_review"] == "r4-reference" and not r5["errors"], "R5 diagnostic disposition differs")
    need(r5["stages"]["build-deps"]["status"] == "BLOCKED" and r5["stages"]["r4-reference"]["status"] == "BLOCKED", "R5 blocker disposition differs")
    for name, expected in (("package.json","ede9ed57ee28528b19881f723849fb01113c7efecf781bc04d56c1f2ceb6db40"),("package-lock.json","9f54d756412b34fec7b59580e5f6f55b6db917a62d539eb085db61d838dfe3d8")):
        need(digest(safe(ROOT / PRIOR[-5][0], "evidence/remove-legacy/" + name)) == expected, "R5 uninstall graph identity differs")
    removed_manifest = load(safe(ROOT / PRIOR[-5][0], "evidence/remove-legacy/package.json"))
    removed_lock = load(safe(ROOT / PRIOR[-5][0], "evidence/remove-legacy/package-lock.json"))
    need("@uifabric/react-hooks" not in removed_manifest["dependencies"] and not any(k.endswith("/@uifabric/react-hooks") for k in removed_lock["packages"]), "R5 legacy package remains")
    RESULT["stages"]["r5-uninstall-evidence"] = {"status":"VERIFIED", "audit_accepted":False}
    r6 = load(safe(ROOT / PRIOR[-4][0], "evidence/summary.json"))
    short = load(safe(ROOT / PRIOR[-3][0], "evidence/summary.json"))
    need(r6["status"] == "INCOMPLETE" and r6["preservation"] == "PASS" and
         r6["selected_webui_for_review"] == "react-router" and r6["react_candidates"] == ["react-router"], "R6 disposition differs")
    need(short["status"] == "INCOMPLETE" and short["preservation"] == "PASS" and len(short["commands"]) == 2, "short R6 disposition differs")
    need(r6["stages"]["react-router"]["audits"]["production"]["counts"]["total"] == 0 and
         r6["stages"]["react-router"]["guard_issues"] == [] and
         r6["stages"]["build-deps"]["guard_issues"] == ["lifecycle inventory differs from R4"], "R6 graph receipts differ")
    r7dir=ROOT/PRIOR[-2][0]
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
    r8dir=ROOT/PRIOR[-1][0]
    r8=load(safe(r8dir,"evidence/summary.json"))
    need(r8["status"]=="COLLECTED_NOT_ACCEPTED" and r8["preservation"]=="PASS" and
         r8["selected_webui_for_review"]=="selected-modern" and r8["production_audit_gate"]=="PASS" and
         r8["full_audit_gate"]=="FAIL_OR_BLOCKED" and not r8["errors"] and not r8["incomplete_gates"],"R8 disposition differs")
    for label in ("control-build","selected-build"):
        need(all(r8["stages"][label]["checks"][k]["status"]=="PASS" for k in ("sandbox","sass-prebuilt","typecheck","release")),"R8 build disposition differs")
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


    reference=SCRATCH/"r8-reference"
    reference.mkdir()
    for name,h,oid in (
        ("package.json","726b9587622deedb3781f7b69c891f1ae8b0abe5c2d3429d89a476d72ce12557","3bd852177be6f6b68b0a88e414923a494dbd2f23"),
        ("package-lock.json","03364f55b597bc62fcac0ba77ed5f69586f93cdc12a4816a0c8e3bc8166f3201","3367026aedc3b174aa1bdfd15ea7cc59c5be4c1b")):
        raw=safe(r8dir,"evidence/selected-modern/"+name).read_bytes()
        need(sha(raw)==h and blob(raw)==oid,"R8 candidate identity differs: "+name)
        (reference/name).write_bytes(raw)
    original,old_lock=load(reference/"package.json"),load(reference/"package-lock.json")
    paths={}
    def prod(lock):
        return {k:v for k,v in lock["packages"].items() if k and not v.get("dev")}
    def identity(v):
        return {k:v.get(k) for k in ("version","resolved","integrity")}
    def export_graph(label,p):
        dst=E/label
        dst.mkdir()
        for name in ("package.json","package-lock.json"):
            shutil.copyfile(p/name,dst/name)
        paths[label]=p
    export_graph("r8-reference",reference)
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



    RESULT["stages"]["r8-reference"]={"status":"COLLECTED","audits":audit("r8-reference",reference)}
    # Remove HTML plugin and its now-unused minifier override; do not use
    # npm audit suppressions or the suggested old webpack-incompatible plugin.
    candidate=SCRATCH/"html-static"
    candidate.mkdir()
    for n in ("package.json","package-lock.json"):
        shutil.copyfile(reference/n,candidate/n)
    manifest=json.loads(json.dumps(original))
    del manifest["devDependencies"]["html-webpack-plugin"]
    del manifest["overrides"]["html-minifier-terser@<=8.0.0"]
    (candidate/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
    npm("html-static-resolve",["install","--package-lock-only","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],candidate)
    export_graph("html-static",candidate)
    new_lock=load(candidate/"package-lock.json")
    need(load(candidate/"package.json")==manifest,"unexpected manifest change")
    need(prod(new_lock)==prod(old_lock),"HTML removal changed production projection")
    oldpkgs,newpkgs=old_lock["packages"],new_lock["packages"]
    need(newpkgs[""].get("dependencies")==manifest["dependencies"] and newpkgs[""].get("devDependencies")==manifest["devDependencies"],"root lock differs")
    forbidden={"html-webpack-plugin","html-minifier-terser"}
    need(not any(k.rsplit("node_modules/",1)[-1] in forbidden for k in newpkgs),"vulnerable HTML dependency remains")
    oldhooks={k:v for k,v in oldpkgs.items() if v.get("hasInstallScript")}
    newhooks={k:v for k,v in newpkgs.items() if v.get("hasInstallScript")}
    need(oldhooks==newhooks,"lifecycle inventory changed")
    watcher="node_modules/@parcel/watcher"
    linux="node_modules/@parcel/watcher-linux-x64-glibc"
    need(oldpkgs[linux]==newpkgs[linux],"native watcher changed")
    for sec in ("dependencies","devDependencies"):
        for name in manifest[sec]:
            need(identity(newpkgs["node_modules/"+name])==identity(oldpkgs["node_modules/"+name]),"unrelated direct identity changed: "+name)
    delta=[]
    for k in sorted(set(oldpkgs)|set(newpkgs)):
        ov,nv=oldpkgs.get(k),newpkgs.get(k)
        if ov==nv:
            continue
        delta.append({"path":k,"before":ov,"after":nv})
        if k and nv and (not ov or identity(ov)!=identity(nv)):
            need(not nv.get("inBundle") and str(nv.get("resolved","")).startswith("https://registry.npmjs.org/") and
                 str(nv.get("integrity","")).startswith("sha512-"),"unverified changed identity: "+k)
    write("html-static-delta.json",delta)
    RESULT["stages"]["html-static"]={"status":"COLLECTED","guard":"PASS","production_projection":"EXACT",
        "changed_lock_entries":len(delta),"audits":audit("html-static",candidate),"lifecycle_authorized":False}

    # Keep exact accepted R8 React changes. Only replace HTML generation.
    basic="src/components/experiment/overview/basic/BasicInfo.tsx"
    entry="src/index.tsx"
    appfile="src/App.tsx"
    config="scripts/config/webpack.config.js"
    devconfig="scripts/config/webpack.config.dev.js"
    plugin="scripts/config/static-html-plugin.js"
    source_pins={basic:"61e534b67bafe9b435c679f7b6e002aaff6fb953",entry:"d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af",
                 appfile:"3d331ad9d4e79135d325ac10e2e4b8b83851c146",config:"33e5f814ae8ab140ca403fc0b89b1128b4a7baf0",
                 devconfig:"3bc18ffb790593218ce89bb49db9d280c247a8dd",plugin:None}
    source_changes={}
    for rel,h in ((basic,"7bc2d221307f145f875d86f514fab74b02af090dd577e749127922cc66eb60dd"),
                  (entry,"3d85ad8fa26fd85b01ad57bbff6ae22dd675c9260435e40300c7f152d8ed407c"),
                  (appfile,"e4ef85e90cc1afe8ad311eedae6db8946115539223814dc25656a2b4186e10d6")):
        raw=safe(r8dir,"evidence/proposed-source/"+rel).read_bytes()
        need(sha(raw)==h,"R8 source identity differs: "+rel)
        source_changes[rel]=raw
    def once(text,old,new):
        need(text.count(old)==1,"source context differs: "+old[:100])
        return text.replace(old,new)
    raw=safe(r8dir,"evidence/proposed-common-source/"+config).read_bytes()
    need(sha(raw)=="c2212adf823dd31d181a8ffc391bf83477d334b7941cb2d5f862371897b00b1c","R8 webpack config differs")
    text=raw.decode()
    text=once(text,"const HtmlWebpackPlugin = require('html-webpack-plugin');","const StaticHtmlPlugin = require('./static-html-plugin');")
    for line in ("const InlineChunkHtmlPlugin = require('react-dev-utils/InlineChunkHtmlPlugin');\n",
                 "const InterpolateHtmlPlugin = require('react-dev-utils/InterpolateHtmlPlugin');\n",
                 "const shouldInlineRuntimeChunk = process.env.INLINE_RUNTIME_CHUNK !== 'false';\n"):
        text=once(text,line,"")
    i=text.index("      // Generates an "+chr(96)+"index.html")
    j=text.index("      new MonacoWebpackPlugin(",i)
    text=text[:i]+"      new StaticHtmlPlugin(paths.appHtml),\n"+text[j:]
    i=text.index("      // Inlines the webpack runtime script.")
    j=text.index("      // This gives some necessary context",i)
    text=text[:i]+text[j:]
    source_changes[config]=text.encode()
    raw=git("show",PARENT+":ts/webui/"+devconfig)
    need(blob(raw)==source_pins[devconfig],"dev webpack config differs")
    text=raw.decode()
    text=once(text,"const HtmlWebpackPlugin = require('html-webpack-plugin');","const StaticHtmlPlugin = require('./static-html-plugin');")
    text=once(text,"const InterpolateHtmlPlugin = require('react-dev-utils/InterpolateHtmlPlugin');\n","")
    text=once(text,"new HtmlWebpackPlugin({ inject: true, template: paths.appHtml })","new StaticHtmlPlugin(paths.appHtml)")
    text=once(text,"        new InterpolateHtmlPlugin(HtmlWebpackPlugin, env.raw),\n","")
    source_changes[devconfig]=text.encode()
    # No HTML parser, minification, template evaluation, user-supplied values,
    # URL rewriting or inline executable script. Webpack entrypoint order is
    # retained; only safe relative asset names are injected into fixed slots.
    source_changes[plugin]=b"""'use strict';

const fs = require('node:fs');
const { Compilation, sources } = require('webpack');

function render(template, files) {
    if (template.split('</head>').length !== 2 || template.split('</body>').length !== 2) {
        throw new Error('Expected exactly one head and body closing tag');
    }
    const styles = [];
    const scripts = [];
    for (const file of new Set(files)) {
        if (typeof file !== 'string' || !/^[A-Za-z0-9_~.-]+(?:\\/[A-Za-z0-9_~.-]+)*$/.test(file)
            || file.split('/').some(part => part === '.' || part === '..')) {
            throw new Error('Unsafe entrypoint asset name');
        }
        if (file.endsWith('.css')) {
            styles.push('<link rel="stylesheet" href="./' + file + '">');
        } else if (file.endsWith('.js')) {
            scripts.push('<script defer src="./' + file + '"></script>');
        } else {
            throw new Error('Unexpected entrypoint asset type: ' + file);
        }
    }
    if (!scripts.length) {
        throw new Error('Missing JavaScript entrypoint');
    }
    return template.replaceAll('%PUBLIC_URL%', '.')
        .replace('</head>', styles.join('\\n') + '\\n</head>')
        .replace('</body>', scripts.join('\\n') + '\\n</body>');
}

class StaticHtmlPlugin {
    constructor(template) {
        this.template = template;
    }

    apply(compiler) {
        compiler.hooks.thisCompilation.tap('StaticHtmlPlugin', compilation => {
            compilation.fileDependencies.add(this.template);
            compilation.hooks.processAssets.tap({
                name: 'StaticHtmlPlugin',
                stage: Compilation.PROCESS_ASSETS_STAGE_OPTIMIZE_INLINE
            }, () => {
                const files = [...compilation.entrypoints.values()].flatMap(entry => entry.getFiles());
                for (const file of files) {
                    if (!compilation.getAsset(file)) {
                        throw new Error('Entrypoint asset missing: ' + file);
                    }
                }
                const template = fs.readFileSync(this.template, 'utf8');
                if (compilation.getAsset('index.html')) {
                    throw new Error('Duplicate index.html output');
                }
                compilation.emitAsset('index.html', new sources.RawSource(render(template, files)));
            });
        });
    }
}
module.exports = StaticHtmlPlugin;
module.exports.render = render;
"""
    template=git("show",PARENT+":ts/webui/public/index.html")
    need(blob(template)=="6db36357d0dc13cf2f15698b324b0435a8d730ed","static template identity differs")
    for rel,raw in source_changes.items():
        dest=E/"proposed-source"/rel
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(raw)
    write("source-receipt.json",{k:{"before":source_pins[k],"after":blob(v)} for k,v in source_changes.items()})
    RESULT["selected_webui_for_review"]="html-static"
    RESULT["lifecycle_authorized"]=False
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
            rc,_=command(label+"-development",base+["/toolchain/bin/node","--max-old-space-size=3072","scripts/developmentBuild.js"],app,env,seconds=1200,accepted=tuple(range(0,256)))
            row["checks"]["development"]={"status":"PASS" if rc==0 else "FAIL","exit":rc}
            if rc==0:
                row["development_html"]=check_html(build)
                (E/(label+"-development-index.html")).write_bytes((build/"index.html").read_bytes())
        need(source_hashes=={rel:digest(app/rel) for rel in source_hashes},"build changed proposed source")
        need(hashes=={n:digest(app/n) for n in hashes},"build changed locked graph")
        return row

    attempt("selected-build",lambda:build_probe("selected-build","html-static",True))
    RESULT["limits"]=["Candidate static HTML generation, no publication or lifecycle authorization.",
        "Runtime chunk now external, HTML unminified; review both compatibility changes.",
        "No browser, wheel or live acceptance; standalone npm and Node security remain open."]
    missing=[]
    for check in ("sandbox","sass-prebuilt","renderer","typecheck","release","development"):
        if RESULT["stages"].get("selected-build",{}).get("checks",{}).get(check,{}).get("status")!="PASS":
            missing.append("selected-build "+check)
    audits=RESULT["stages"]["html-static"]["audits"]
    for scope in ("production","full"):
        RESULT[scope+"_audit_gate"]="PASS" if audits[scope]["counts"]["total"]==0 else "FAIL"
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
