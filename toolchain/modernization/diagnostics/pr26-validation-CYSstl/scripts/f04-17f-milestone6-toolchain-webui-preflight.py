#!/usr/bin/env python3
"""Milestone 6: exact bundled toolchain and WebUI/packaging preflight.
Read-only source; no new dependency code or lifecycle execution, publication or waiver.
"""
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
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
RUN = Path(tempfile.mkdtemp(prefix="milestone6-toolchain-webui-preflight-", dir=ROOT))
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
    pub = json.loads(safe(ROOT / PRIOR[-1][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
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
           "npm_config_audit_level": "low", "npm_config_fetch_retries": "2",
           "npm_config_fetch_timeout": "60000"}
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
        return command(label, [node, cli, *args], cwd, env, seconds, accepted)
    def bundled_audit():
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
            inventory.append({"path": p.relative_to(node_root).as_posix(), "name": data["name"],
                              "version": data["version"], "manifest_sha256": digest(package)})
            visit_modules(p / "node_modules")
        visit_modules(node_root / "lib/node_modules")
        need(any(x["name"] == "npm" and x["version"] == "11.21.3" for x in inventory), "bundled npm identity missing")
        need(any(x["name"] == "node-gyp" for x in inventory), "bundled node-gyp missing")
        write("bundled-package-inventory.json", inventory)
        names = {}
        for row in inventory:
            names.setdefault(row["name"], set()).add(row["version"])
        body = json.dumps({k: sorted(v) for k, v in sorted(names.items())}).encode()
        (E / "bundled-bulk-request.json").write_bytes(body)
        # Public package names/versions only; no local paths, credentials or user data.
        url = "https://registry.npmjs.org/-/npm/v1/security/advisories/bulk"
        class NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *args, **kwargs):
                raise RuntimeError("unexpected advisory endpoint redirect")
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
        request = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json",
                                         "Accept": "application/json"}, method="POST")
        with opener.open(request, timeout=90) as response:
            need(response.geturl() == url and response.status == 200, "advisory endpoint response differs")
            raw = response.read(32 * 1024 * 1024 + 1)
        need(len(raw) <= 32 * 1024 * 1024, "oversize advisory response")
        (E / "bundled-bulk-response.json").write_bytes(raw)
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
        _, output = command("bundled-advisory-match", [node, script, semver,
            E / "bundled-package-inventory.json", E / "bundled-bulk-response.json"], SCRATCH, env, seconds=60)
        hits = load(output)
        counts = {}
        for hit in hits:
            level = hit["advisory"].get("severity", "unknown")
            counts[level] = counts.get(level, 0) + 1
        return {"status": "COLLECTED", "package_instances": len(inventory), "unique_names": len(names),
                "matching_advisory_instances": len(hits), "severity_counts": counts,
                "affected_package_paths": sorted({x["path"] for x in hits}),
                "scope": "exact installed bundled npm/global package advisories; not Node binary CVEs or npm metavulnerabilities"}
    attempt("bundled-toolchain-audit", bundled_audit)

    webui = SCRATCH / "webui"
    webui.mkdir()
    for name in ("package.json", "package-lock.json"):
        (webui / name).write_bytes(sources["ts/webui/" + name])
    hashes = {n: digest(webui / n) for n in ("package.json", "package-lock.json")}
    lock = load(webui / "package-lock.json")
    hooks = {k: {"version": v.get("version"), "dev": bool(v.get("dev")),
                 "optional": bool(v.get("optional"))}
             for k, v in lock["packages"].items() if v.get("hasInstallScript")}
    write("webui-lifecycle-inventory.json", hooks)
    def webui_audit(scope):
        opts = ["--omit=dev"] if scope == "production" else []
        rc, output = npm("webui-" + scope + "-audit", ["audit", "--package-lock-only", "--json", *opts],
                         webui, accepted=(0, 1))
        report = load(output)
        need("error" not in report and isinstance(report.get("vulnerabilities"), dict), "invalid WebUI audit")
        counts = report["metadata"]["vulnerabilities"]
        observed = {s: 0 for s in ("critical", "high", "moderate", "low", "info")}
        for v in report["vulnerabilities"].values():
            observed[v["severity"]] += 1
        need(all(observed[k] == counts[k] for k in observed) and sum(observed.values()) == counts["total"],
             "WebUI audit counts differ")
        need(rc == (1 if counts["total"] else 0), "WebUI audit exit differs")
        need(hashes == {n: digest(webui / n) for n in hashes}, "WebUI audit changed graph")
        return {"status": "COLLECTED", "counts": counts, "exit": rc,
                "critical": sorted(k for k, v in report["vulnerabilities"].items() if v["severity"] == "critical")}
    for scope in ("production", "full"):
        attempt("webui-" + scope + "-audit", lambda scope=scope: webui_audit(scope))
    def webui_install():
        npm("webui-ci", ["ci", "--ignore-scripts", "--no-audit", "--no-fund", "--strict-peer-deps"], webui, seconds=1200)
        npm("webui-ls", ["ls", "--all", "--json"], webui)
        installed, omitted = [], []
        for k, entry in lock["packages"].items():
            if not k:
                continue
            package = webui / k / "package.json"
            if not package.is_file():
                need(entry.get("optional") or entry.get("devOptional"), "missing nonoptional WebUI package: " + k)
                omitted.append(k)
                continue
            need(load(package).get("version") == entry.get("version"), "WebUI version differs: " + k)
            installed.append(k)
        need(hashes == {n: digest(webui / n) for n in hashes}, "WebUI locked install changed graph")
        return {"status": "PASS", "checked_installed_versions": len(installed), "optional_omissions": omitted,
                "lifecycle_executed": False, "build_executed": False, "lock_hashes": hashes}
    attempt("webui-clean-install", webui_install)
    need(hashes == {n: digest(webui / n) for n in hashes}, "WebUI graph changed")
    RESULT["status"] = "COLLECTED_NOT_ACCEPTED"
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
    RESULT["limits"] = ["Preflight only; individual blocked stages are not accepted.",
                        "No WebUI build, wheel install, native lifecycle or live services executed.",
                        "Bundled advisory matches are not a Node binary security clearance.",
                        "No merge, release, publication or security waiver."]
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
