#!/usr/bin/env python3
"""Milestone 5 R5: final scoped development advisory remediation candidates.
No publication, lifecycle execution, production-drift or tool-removal approval.
"""
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import zipfile

os.umask(0o077)
ROOT = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
REPO = Path.home() / "code/nni"
HEAD = "2aacdff98d57d48581b02df48db16210a682c191"
PUBLISHED = "fb14fc6f8474593ddf89357f29eda14f8ae1a68b"
BASE = "0366684888961b4071fdf80ebf79a4cd91a7502b"
MANAGER = "ts/nni_manager"
CI_ONLY = {".github/workflows/modernization-manager.yml",
           MANAGER + "/test/integration/httpMigration/ci-final.sh"}
FILES = ("package.json", "package-lock.json")
PINS = ("b47face1a0f86d7f014a69481ef5c9ef7b4953e2249a71a9bc0a4d8b62496842",
        "1d0cea9e8e60de59373c58094372444ba8f431ec6ae362921e4d4861a39d125e")
PRIOR = (
    ("milestone3-manager-production-integration-F3umCj",
     "6ca9013468235074677f5409780d3c9a4e6086878d600eb3b9fcecb533e8c235", 236),
    ("milestone4-publication-final-ci-tRjNQY",
     "a1dca8086a47e1a8b61772850d9e6aa50e6b8c5a30b21b7dd755a46b53c4ae33", 82),
    ("milestone4-publication-recovery-onw1kn82",
     "69fce2d11e8c93c813233274cb2677d3c720fe3ddbde38967cd90e93866168ab", 6),
    ("milestone5-security-recovery-2l7by76l",
     "d14e4c7af51a97829d3c195333a662b55e8e29aae447d1f0d228c0e777798a58", 67),
    ("milestone5-dev-security-p1on7pvm",
     "402f255fd182e54f03fc6ccc8427bcdd00cc26541d2e3a2e9400092af711bc18", 87),
    ("milestone5-dev-security-r4-dzuka57t",
     "77be4ee380ad42c468ec88677e37b4f8c64af77534ec88cba07a08b90de4fb19", 113),
)
R4_PINS = ("2a3d60fff194373accdb1ca89d04ed04b635c17e5e8462bebab2170bf254a985",
           "bb7b2f17552cdd15a44de79f00b9041cd224a2ccf0129798158912260840c674")
DRIFT_PATHS = {"node_modules/debug", "node_modules/escalade", "node_modules/ms", "node_modules/send/node_modules/ms"}
DEV_PARENTS = ("mocha", "nyc", "test-exclude")
EXPECTED_OVERRIDES = {}
HOOKS = {"node_modules/cpu-features": "0.0.4",
         "node_modules/fsevents": "2.3.3",
         "node_modules/ssh2": "1.11.0"}
ARCHIVE = "node-v24.23.0-linux-x64.tar.xz"
ARCHIVE_SHA = "2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369"
SEVERITIES = ("critical", "high", "moderate", "low", "info")

def need(ok, message):
    if not ok:
        raise RuntimeError(message)

def sha(b):
    return hashlib.sha256(b).hexdigest()

def digest(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def load(p):
    return json.loads(p.read_bytes())

def safe(base, relative):
    q = PurePosixPath(relative)
    need(not q.is_absolute() and q.parts and ".." not in q.parts, "invalid path")
    p = base
    need(p.is_dir() and not p.is_symlink(), "invalid evidence root: " + str(base))
    for part in q.parts:
        p = p / part
        need(not p.is_symlink(), "symlink in evidence: " + str(p))
    need(p.is_file(), "missing evidence: " + str(p))
    return p

need(ROOT.is_dir() and not ROOT.is_symlink(), "missing diagnostics root")
RUN = Path(tempfile.mkdtemp(prefix="milestone5-dev-security-r5-", dir=ROOT))
SCRATCH = RUN / "scratch"
SCRATCH.mkdir()
EVIDENCE = RUN / "evidence"
EVIDENCE.mkdir()
(RUN / "driver.py").write_bytes(Path(__file__).read_bytes())
print("Evidence directory:", RUN, flush=True)
RESULT = {"head": HEAD, "base": BASE, "published": PUBLISHED, "commands": [],
          "stages": {}, "new_runtime_outcomes": 0, "publication": "NOT_AUTHORIZED"}
ERRORS = []
REGISTRY = {}
BEFORE = None
HISTORICAL = None

def write(name, value):
    (EVIDENCE / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

def historical():
    receipts = []
    for dirname, expected, count in PRIOR:
        base = ROOT / dirname
        raw = safe(base, "runtime-evidence.sha256").read_bytes()
        need(sha(raw) == expected, "manifest identity mismatch: " + dirname)
        rows = {}
        for line in raw.decode().splitlines():
            h, name = line.split("  ", 1)
            need(re.fullmatch(r"[a-f0-9]{64}", h) and name not in rows,
                 "invalid historical manifest")
            rows[name] = h
        need(len(rows) == count, "historical manifest count mismatch")
        for name, h in rows.items():
            need(digest(safe(base, name)) == h, "historical artifact changed: " + dirname + "/" + name)
        receipts.append({"directory": dirname, "manifest_sha256": expected, "artifacts": count})
    recovery = load(safe(ROOT / PRIOR[2][0], "remote-publication.json"))
    need(recovery.get("status") == "PUBLISHED" and recovery.get("after") == PUBLISHED
         and recovery.get("preservation") == "PASS", "successful publication receipt differs")
    r2 = load(safe(ROOT / PRIOR[3][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_for_review"] == "full-targeted", "R2 disposition changed")
    r3 = load(safe(ROOT / PRIOR[4][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_for_review"] == "targeted-reference", "R3 disposition changed")
    need(r3["strict_audit_gate"] == "FAIL", "R3 audit disposition changed")
    r4 = load(safe(ROOT / PRIOR[5][0], "evidence/summary.json"))
    need(r4["status"] == "COLLECTED_NOT_ACCEPTED" and r4["preservation"] == "PASS" and r4["selected_for_review"] == "npm-repair", "R4 disposition changed")
    need(r4["strict_audit_gate"] == "FAIL" and r4["frozen_production_gate"] == "FAIL", "R4 gate disposition changed")
    return receipts

GIT_ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
GIT_ENV["GIT_OPTIONAL_LOCKS"] = "0"

def git(*args):
    return subprocess.check_output(["/usr/bin/git", "-C", str(REPO), *args],
                                   env=GIT_ENV, stderr=subprocess.PIPE, timeout=120)

def snapshot():
    index = Path(git("rev-parse", "--path-format=absolute", "--git-path", "index").decode().strip())
    return {"head": git("rev-parse", "HEAD").decode().strip(),
            "refs_sha256": sha(git("show-ref")),
            "status_sha256": sha(git("status", "--porcelain=v1", "-z", "--untracked-files=all")),
            "index_sha256": digest(index) if index.exists() else None}

def oom():
    return int(next(l.split()[1] for l in Path("/proc/vmstat").read_text().splitlines()
                    if l.startswith("oom_kill ")))

def command(label, args, cwd, env, seconds=900, accepted=(0,)):
    need(re.fullmatch(r"[a-z0-9-]+", label), "invalid command label")
    out = EVIDENCE / (label + ".stdout")
    err = EVIDENCE / (label + ".stderr")
    need(not out.exists() and not err.exists(), "duplicate command label")
    print("RUN", label, flush=True)
    with out.open("xb") as o, err.open("xb") as e:
        p = subprocess.Popen([str(x) for x in args], cwd=cwd, env=env,
                             stdin=subprocess.DEVNULL, stdout=o, stderr=e, start_new_session=True)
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

def copy_graph(src, dst):
    dst.mkdir()
    for name in FILES:
        shutil.copyfile(safe(src, name), dst / name)

def export_graph(label, path):
    directory = EVIDENCE / label
    directory.mkdir(exist_ok=True)
    for name in FILES:
        b = safe(path, name).read_bytes()
        p = directory / name
        need(not p.exists(), "duplicate graph export")
        p.write_bytes(b)

def read_graph(path):
    return load(safe(path, FILES[0])), load(safe(path, FILES[1]))

def audit(label, path):
    report = {}
    before = [digest(safe(path, n)) for n in FILES]
    for scope in ("production", "full"):
        opts = ["--omit=dev"] if scope == "production" else []
        rc, output = npm(label + "-" + scope + "-audit",
                         ["audit", "--package-lock-only", "--json", *opts],
                         path, accepted=(0, 1))
        data = load(output)
        need("error" not in data and isinstance(data.get("vulnerabilities"), dict),
             "invalid audit report: " + label + "/" + scope)
        counts = data["metadata"]["vulnerabilities"]
        observed = {s: 0 for s in SEVERITIES}
        for v in data["vulnerabilities"].values():
            observed[v["severity"]] += 1
        need(all(observed[s] == counts[s] for s in SEVERITIES) and
             sum(observed.values()) == counts["total"], "audit count inconsistency")
        need(rc == (1 if counts["total"] else 0), "audit exit does not match low threshold")
        report[scope] = {"counts": counts, "exit": rc,
                         "packages": sorted(data["vulnerabilities"]),
                         "critical": sorted(k for k, v in data["vulnerabilities"].items()
                                            if v["severity"] == "critical")}
        print("AUDIT", label, scope, counts, flush=True)
    need(before == [digest(safe(path, n)) for n in FILES], "audit modified graph")
    return report

def identity(entry):
    return {k: entry.get(k) for k in ("version", "resolved", "integrity")}

def graph_guard(label, path):
    manifest, lock = read_graph(path)
    ref_manifest, ref_lock = read_graph(REFERENCE)
    old, new = ref_lock["packages"], lock["packages"]
    issues = []
    def check(ok, why):
        if not ok:
            issues.append(why)
    check(lock.get("lockfileVersion") == ref_lock.get("lockfileVersion"), "lockfile version changed")
    for section in set(ref_manifest) | set(manifest):
        if section != "overrides":
            check(ref_manifest.get(section) == manifest.get(section), "unexpected manifest change: " + section)
    check(manifest.get("overrides") == EXPECTED_OVERRIDES[label], "unexpected override policy")
    check(lock["packages"][""].get("dependencies") == manifest["dependencies"], "runtime root/lock mismatch")
    check(lock["packages"][""].get("devDependencies") == manifest["devDependencies"], "dev root/lock mismatch")
    for name in manifest["devDependencies"]:
        k = "node_modules/" + name
        check(identity(new.get(k, {})) == identity(old.get(k, {})), "direct dev identity changed: " + name)
    a = {k: v for k, v in old.items() if k and not v.get("dev")}
    b = {k: v for k, v in new.items() if k and not v.get("dev")}
    runtime_delta = [k for k in sorted(set(a) | set(b)) if a.get(k) != b.get(k)]
    check(not runtime_delta, "additional production drift beyond exact R4 candidate")
    published = read_graph(CURRENT)[1]["packages"]
    published_prod = {k: v for k, v in published.items() if k and not v.get("dev")}
    baseline_delta = [k for k in sorted(set(published_prod) | set(b)) if published_prod.get(k) != b.get(k)]
    check(set(baseline_delta) == DRIFT_PATHS, "R4 review-only production delta changed")
    hooks = {k: v.get("version") for k, v in new.items() if v.get("hasInstallScript")}
    check(hooks == {k: v for k, v in HOOKS.items() if not k.endswith("/fsevents")}, "unexpected lifecycle inventory")
    for k in hooks:
        check(identity(new[k]) == identity(old.get(k, {})), "lifecycle package identity changed: " + k)
    check(not any("fsevents" in v.get(section, {}) for v in new.values()
                  for section in ("dependencies", "optionalDependencies", "peerDependencies")), "fsevents reintroduced")
    for k, v in new.items():
        if not k:
            continue
        name = k.rsplit("node_modules/", 1)[-1]
        check(name not in {"azure-storage", "kubernetes-client", "request", "swagger-fluent"}, "legacy dependency: " + k)
        if name == "form-data":
            check(k in old and identity(v) == identity(old[k]), "form-data identity changed: " + k)
        if k not in old or identity(v) != identity(old[k]):
            if not v.get("inBundle"):
                check(isinstance(v.get("resolved"), str) and v["resolved"].startswith("https://registry.npmjs.org/")
                      and isinstance(v.get("integrity"), str) and v["integrity"].startswith("sha512-"),
                      "unverified changed package source: " + k)
    changed = [{"path": k, "before": old.get(k), "after": new.get(k)}
               for k in sorted(set(old) | set(new)) if old.get(k) != new.get(k)]
    write(label + "-graph-delta.json", changed)
    return {"issues": sorted(set(issues)), "additional_runtime_delta": runtime_delta,
            "published_runtime_delta": baseline_delta, "frozen_production_gate": "FAIL",
            "changed_lock_entries_from_r4": len(changed), "old_entries": len(old), "new_entries": len(new),
            "hooks": hooks, "override_policy": manifest.get("overrides"),
            "review_flags": ["Exact R4 production drift, npm removal, optional Darwin hook removal and major dev upgrades still require approval",
                             "Transitive overrides require API compatibility and fresh full runtime/coverage tests"]}

def assess(label, path):
    export_graph(label, path)
    result = RESULT["stages"].setdefault(label, {})
    result["guard"] = graph_guard(label, path)
    result["audits"] = audit(label, path)
    result["graph_hashes"] = {n: digest(safe(path, n)) for n in FILES}
    write(label + "-assessment.json", result)

def attempt(label, body):
    RESULT["stages"].setdefault(label, {})
    try:
        body()
    except Exception as exc:
        RESULT["stages"][label]["error"] = str(exc)
        RESULT.setdefault("exploratory_errors", []).append(label + ": " + str(exc))
        print("BLOCKED", label, str(exc), flush=True)

def candidate(label, parent, args):
    p = SCRATCH / label
    copy_graph(parent, p)
    try:
        rc, out = npm(label + "-resolve", args, p, accepted=(0, 1) if args[:2] == ["audit", "fix"] else (0,))
        if args[:2] == ["audit", "fix"]:
            data = load(out)
            need(isinstance(data, dict) and "error" not in data, "audit fix returned an error report")
    except Exception:
        export_graph(label + "-failed-resolution", p)
        raise
    assess(label, p)

def clean_install(label, src, production):
    p = SCRATCH / label
    copy_graph(src, p)
    hashes = [digest(p / n) for n in FILES]
    opts = ["--omit=dev"] if production else []
    npm(label + "-ci", ["ci", "--ignore-scripts", "--no-audit", "--no-fund",
                        "--strict-peer-deps", *opts], p)
    npm(label + "-ls", ["ls", "--all", "--json", *opts], p)
    manifest, lock = read_graph(p)
    checked = 0
    omitted = []
    for k, entry in lock["packages"].items():
        if not k:
            continue
        package = p / k / "package.json"
        if not package.is_file():
            if k == "node_modules/fsevents" or (production and entry.get("dev")):
                omitted.append(k)
                continue
            raise RuntimeError("installed package missing: " + k)
        need(load(package).get("version") == entry.get("version"), "installed version mismatch: " + k)
        need(not (production and entry.get("dev")), "dev-only package present in production: " + k)
        checked += 1
    need(hashes == [digest(p / n) for n in FILES], "locked install modified graph")
    for k, expected in {
        "cpu-features": "node buildcheck.js > buildcheck.gypi && node-gyp rebuild",
        "ssh2": "node install.js",
    }.items():
        need(load(p / "node_modules" / k / "package.json")["scripts"]["install"] == expected,
             "authorized lifecycle source differs: " + k)
    need(not (p / "node_modules/fsevents").exists(), "unexpected fsevents on Linux")
    return {"status": "PASS", "checked_installed_versions": checked, "omitted": omitted,
            "native_lifecycle_executed": False, "hashes": dict(zip(FILES, hashes))}

oom_before = oom()
try:
    HISTORICAL = historical()
    write("historical-before.json", HISTORICAL)
    BEFORE = snapshot()
    write("repository-before.json", BEFORE)
    need(git("rev-parse", HEAD + "^{commit}").decode().strip() == HEAD, "pinned topic commit unavailable")
    need(git("merge-base", "--is-ancestor", PUBLISHED, HEAD) == b"", "publication ancestry differs")
    changed = set(git("diff", "--name-only", PUBLISHED, HEAD).decode().splitlines())
    need(changed == CI_ONLY | {MANAGER + "/" + n for n in FILES}, "unexpected changes since publication")
    CURRENT = SCRATCH / "current"
    CURRENT.mkdir()
    for name in FILES:
        (CURRENT / name).write_bytes(git("show", HEAD + ":" + MANAGER + "/" + name))
    need(tuple(digest(CURRENT / n) for n in FILES) == PINS, "published production graph identity differs")
    old, lock = read_graph(CURRENT)
    need({k: v.get("version") for k, v in lock["packages"].items() if v.get("hasInstallScript")} == HOOKS,
         "published lifecycle inventory differs")
    need(len([k for k, v in lock["packages"].items() if k and not v.get("dev")]) == 194,
         "published production projection count differs")
    export_graph("current", CURRENT)
    # Inventory all tracked references to project-local npm/node-gyp, rather than assuming
    # their removal is harmless. Preserve output for maintainer review; no checkout mutation.
    pattern = r"node-gyp|node_modules/([.]bin/)?npm|npm-cli[.]js|require[(].npm.|from .npm."
    command("toolchain-usage", ["/usr/bin/git", "-C", REPO, "grep", "-n", "-I", "-E", pattern, HEAD,
            "--", ".", ":(exclude)**/package-lock.json", ":(exclude)toolchain/modernization/diagnostics/**"],
            REPO, GIT_ENV, seconds=120, accepted=(0, 1))
    REFERENCE = SCRATCH / "r4-reference"
    copy_graph(ROOT / PRIOR[-1][0] / "evidence/npm-repair", REFERENCE)
    need(tuple(digest(REFERENCE / n) for n in FILES) == R4_PINS, "R4 exact candidate identity differs")
    ref_manifest, ref_lock = read_graph(REFERENCE)
    need("npm" not in ref_manifest["devDependencies"] and ref_manifest["devDependencies"]["node-gyp"] == "13.2.0",
         "R4 development-tool identity differs")
    EXPECTED_OVERRIDES["r4-reference"] = ref_manifest.get("overrides")
    home = SCRATCH / "home"
    temp = SCRATCH / "tmp"
    cache = SCRATCH / "npm-cache"
    node_cache = SCRATCH / "node-cache"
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
    helper = SCRATCH / "node-toolchain.py"
    helper.write_bytes(git("show", HEAD + ":modernization/environment/node_toolchain.py"))
    write("toolchain-source.json", {"sha256": digest(helper), "archive_sha256": ARCHIVE_SHA})
    command("verified-toolchain", [sys.executable, "-I", "-B", "-c",
        "import runpy,sys; runpy.run_path(sys.argv[1])['ensure_toolchain'](sys.argv[2])",
        helper, node_cache], SCRATCH, env, seconds=900)
    node_root = node_cache / "node-v24.23.0-linux-x64"
    node = node_root / "bin/node"
    cli = node_root / "lib/node_modules/npm/bin/npm-cli.js"
    env["PATH"] = str(node_root / "bin") + ":/usr/bin:/bin"
    def npm(label, args, cwd, accepted=(0,)):
        return command(label, [node, cli, *args], cwd, env, accepted=accepted)
    attempt("current", lambda: RESULT["stages"]["current"].update(audits=audit("current", CURRENT)))
    attempt("r4-reference", lambda: assess("r4-reference", REFERENCE))
    need("audits" in RESULT["stages"]["r4-reference"] and not RESULT["stages"]["r4-reference"]["guard"]["issues"],
         "R4 candidate reference verification failed")
    # Fetch stable exact versions and dependency metadata from the actual registry.
    def resolve(name, major):
        key = name + "-" + str(major)
        _, output = npm("versions-" + key, ["view", name + "@" + str(major), "version", "--json"], CURRENT)
        versions = load(output)
        if isinstance(versions, str):
            versions = [versions]
        versions = [v for v in versions if isinstance(v, str) and re.fullmatch(r"\d+\.\d+\.\d+", v)
                    and v.split(".")[0] == str(major)]
        need(versions, "no stable registry version: " + key)
        version = max(versions, key=lambda v: tuple(map(int, v.split("."))))
        _, output = npm("registry-" + key, ["view", name + "@" + version, "version",
                      "dist.integrity", "dist.tarball", "engines", "dependencies", "--json"], CURRENT)
        info = load(output)
        need(info.get("version") == version and info.get("dist.integrity", "").startswith("sha512-")
             and info.get("dist.tarball", "").startswith("https://registry.npmjs.org/"),
             "registry identity missing: " + key)
        REGISTRY[key] = {"version": version, "resolved": info["dist.tarball"], "integrity": info["dist.integrity"]}
        return version
    def registry_stage():
        for name, major in (("brace-expansion", 1), ("glob", 13), ("minimatch", 10),
                            ("glob", 15), ("minimatch", 11)):
            try:
                resolve(name, major)
            except Exception as exc:
                RESULT.setdefault("exploratory_errors", []).append("registry " + name + "@" + str(major) + ": " + str(exc))
        write("registry-candidate-identities.json", REGISTRY)
    attempt("registry", registry_stage)
    opts = ["--package-lock-only", "--ignore-scripts", "--no-audit", "--no-fund", "--strict-peer-deps"]
    def propose(label, glob_major=None, match_major=None, update=False):
        p = SCRATCH / label
        copy_graph(REFERENCE, p)
        manifest, _ = read_graph(p)
        overrides = dict(manifest.get("overrides", {}))
        # One parent-scoped compatible patch for the only vulnerable 1.x brace-expansion.
        need("minimatch@3.1.5" not in overrides, "override collision")
        overrides["minimatch@3.1.5"] = {"brace-expansion": REGISTRY["brace-expansion-1"]["version"]}
        if glob_major is not None:
            glob = REGISTRY["glob-" + str(glob_major)]["version"]
            minimatch = REGISTRY["minimatch-" + str(match_major)]["version"]
            for parent in DEV_PARENTS:
                loc = "node_modules/" + parent
                version = ref_lock["packages"][loc]["version"]
                key = parent + "@" + version
                need(key not in overrides, "override collision: " + key)
                overrides[key] = {"glob": glob, "minimatch": minimatch} if parent != "nyc" else {"glob": glob}
            # Scope the selected glob's minimatch to the same three development owners.
            for parent in DEV_PARENTS:
                key = parent + "@" + ref_lock["packages"]["node_modules/" + parent]["version"]
                overrides[key]["glob"] = {".": glob, "minimatch": minimatch}
        manifest["overrides"] = overrides
        EXPECTED_OVERRIDES[label] = overrides
        (p / "package.json").write_text(json.dumps(manifest, indent=2) + "\n")
        args = ["update", "brace-expansion", "glob", "minimatch", *opts] if update else ["install", *opts]
        try:
            npm(label + "-resolve", args, p)
        except Exception:
            export_graph(label + "-failed-resolution", p)
            raise
        assess(label, p)
        # Exact identity of overridden instances must match registry receipts.
        row = RESULT["stages"][label]
        _, lock = read_graph(p)
        pkgs = lock["packages"]
        def lookup(parent, name):
            while parent:
                k = parent + "/node_modules/" + name
                if k in pkgs:
                    return k, pkgs[k]
                parent = parent.rsplit("/node_modules/", 1)[0] if "/node_modules/" in parent else ""
            k = "node_modules/" + name
            return k, pkgs.get(k, {})
        k, v = lookup("node_modules/minimatch", "brace-expansion")
        if identity(v) != REGISTRY["brace-expansion-1"] or not v.get("dev"):
            row["guard"]["issues"].append("brace-expansion override not applied to exact dev identity: " + k)
        if glob_major is not None:
            for owner in DEV_PARENTS:
                parent = "node_modules/" + owner
                k, v = lookup(parent, "glob")
                if identity(v) != REGISTRY["glob-" + str(glob_major)] or not v.get("dev"):
                    row["guard"]["issues"].append("glob override not applied: " + owner + "/" + k)
                gk, gv = lookup(k, "minimatch")
                if identity(gv) != REGISTRY["minimatch-" + str(match_major)] or not gv.get("dev"):
                    row["guard"]["issues"].append("glob minimatch override not applied: " + owner + "/" + gk)
                if owner != "nyc":
                    mk, mv = lookup(parent, "minimatch")
                    if identity(mv) != REGISTRY["minimatch-" + str(match_major)] or not mv.get("dev"):
                        row["guard"]["issues"].append("direct minimatch override not applied: " + owner + "/" + mk)
        write(label + "-override-verification.json", row["guard"])
    if "brace-expansion-1" in REGISTRY:
        attempt("brace-patch", lambda: propose("brace-patch"))
        if all(k in REGISTRY for k in ("glob-13", "minimatch-10")):
            attempt("compatible", lambda: propose("compatible", 13, 10))
        if all(k in REGISTRY for k in ("glob-15", "minimatch-11")):
            attempt("scoped-major", lambda: propose("scoped-major", 15, 11))
            if RESULT["stages"].get("scoped-major", {}).get("guard", {}).get("issues"):
                attempt("scoped-major-update", lambda: propose("scoped-major-update", 15, 11, update=True))
    def score(row):
        p = row["audits"]["production"]["counts"]
        f = row["audits"]["full"]["counts"]
        return tuple(p[k] for k in (*SEVERITIES, "total")) + tuple(f[k] for k in (*SEVERITIES, "total"))
    reference_audits = RESULT["stages"]["r4-reference"]["audits"]
    options = [(label, row) for label, row in RESULT["stages"].items()
               if "guard" in row and not row["guard"]["issues"] and "audits" in row
               and row["audits"]["production"]["counts"]["total"] == 0
               and score(row) <= score({"audits": reference_audits})]
    need(options, "no structurally valid non-worsening review candidate")
    label, chosen = min(options, key=lambda x: (score(x[1]), x[1]["guard"]["changed_lock_entries_from_r4"]))
    RESULT["selected_for_review"] = label
    RESULT["selection_rule"] = "exact R4 runtime projection; zero production audit records; minimize full severity counts then delta; no approval of drift, overrides or removal"
    RESULT["frozen_production_gate"] = "FAIL"
    RESULT["locked_installs"] = {}
    for scope in ("full", "production"):
        try:
            RESULT["locked_installs"][scope] = clean_install("selected-" + scope, SCRATCH / label, scope == "production")
        except Exception as exc:
            RESULT["locked_installs"][scope] = {"status": "FAIL", "error": str(exc)}
            ERRORS.append("selected-" + scope + ": " + str(exc))
    RESULT["strict_audit_gate"] = ("PASS" if all(chosen["audits"][s]["counts"]["total"] == 0
                                               for s in ("production", "full")) else "FAIL")
    RESULT["candidate_status"] = ("REVIEW_REQUIRED" if all(r["status"] == "PASS" for r in
                                  RESULT["locked_installs"].values()) else "INCOMPLETE")
except Exception as exc:
    ERRORS.append(str(exc))
    print("INCOMPLETE:", str(exc), flush=True)
finally:
    try:
        after = historical()
        write("historical-after.json", after)
        need(HISTORICAL is not None and after == HISTORICAL, "historical preservation differs")
        after_repo = snapshot()
        write("repository-after.json", after_repo)
        need(BEFORE is not None and after_repo == BEFORE, "local checkout or refs changed")
        need(oom() == oom_before, "OOM counter changed")
        RESULT["preservation"] = "PASS"
    except Exception as exc:
        RESULT["preservation"] = "FAIL"
        ERRORS.append(str(exc))
    RESULT["oom_before"] = oom_before
    RESULT["oom_after"] = oom()
    RESULT["errors"] = ERRORS
    RESULT["historical_scope"] = "pinned M3/M4/M5 R2/R3/R4 raw artifact hashes before/after; previous physical scans reused, not repeated; ZIP retention not required"
    RESULT["limits"] = ["No repository publication. No native lifecycle or new package code executed.",
                        "Candidate manifest/lock only; fresh complete CI still mandatory after review.",
                        "Any development tool removal, major upgrade, scoped override, optional hook inventory change or exact R4 production drift requires explicit approval; no automatic adoption.",
                        "Standalone bundled npm/node-gyp security exposure remains a separate gate; no security waiver.",
                        "No acceptance, merge, release or security waiver. Wheel, WebUI and live gates remain open."]
    complete = (RESULT.get("candidate_status") == "REVIEW_REQUIRED" and RESULT.get("preservation") == "PASS"
                and "audits" in RESULT["stages"].get("current", {}) and not ERRORS)
    RESULT["status"] = "COLLECTED_NOT_ACCEPTED" if complete else "INCOMPLETE"
    write("summary.json", RESULT)
    (RUN / "test-exits.tsv").write_text("controller\t" + ("0" if complete else "1") + "\n")
    files = [RUN / "driver.py", RUN / "test-exits.tsv", *sorted(p for p in EVIDENCE.rglob("*") if p.is_file())]
    manifest = RUN / "runtime-evidence.sha256"
    manifest.write_text("".join(digest(p) + "  " + p.relative_to(RUN).as_posix() + "\n" for p in files))
    files.append(manifest)
    archive = RUN.with_suffix(".zip")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as z:
        for p in files:
            z.write(p, p.relative_to(RUN).as_posix())
    with zipfile.ZipFile(archive) as z:
        need(set(z.namelist()) == {p.relative_to(RUN).as_posix() for p in files}, "archive membership differs")
        for p in files:
            with z.open(p.relative_to(RUN).as_posix()) as f:
                need(hashlib.file_digest(f, "sha256").hexdigest() == digest(p), "archive artifact differs")
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete else 1)
