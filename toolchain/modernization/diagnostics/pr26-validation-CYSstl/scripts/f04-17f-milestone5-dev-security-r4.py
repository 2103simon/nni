#!/usr/bin/env python3
"""Milestone 5 R4: focused residual development security and bounded graph drift review.
No publication, lifecycle execution or authorization of production drift or tool removal.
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
)
DEV = ("npm", "node-gyp", "mocha", "nyc", "tmp")
REMOVALS = {"standalone-npm": {"npm"}, "standalone-tools": {"npm", "node-gyp"}}
R3_HASHES = {
    "targeted-reference": ("8cf41dc135b798046e7d5a0a581ba8e430e0e0b75709a9370d80e0083765204d", "26493e5b3b7895f6578ded2b5176e19ffc16a06e2a038aaa7023342269474770"),
    "retained-tools": ("15f25db2d24aeddb701a491f5fa79c562951c22fc56c46acff3c917b6f6e99f1", "56a057a63318eec51c0cb4dbfaf9ec27c709895751c33d31e41bc021563b5fc9"),
    "standalone-npm": ("2a3d60fff194373accdb1ca89d04ed04b635c17e5e8462bebab2170bf254a985", "2aa9789eca12ce39d231179c085c0b4fda5533ccb190dfd3e947394d6bae85d0"),
    "standalone-tools": ("512fa53d7469821ffa806bf0c5515c06a7f8d79ffc0926075c84b873b3edffd0", "0d02b696c785e06033a00790500be7e55d90385c7d9a79b19d24e237b80f328b"),
}
FAMILIES = {k: k for k in R3_HASHES}
FAMILIES.update({"npm-focused": "standalone-npm", "npm-repair": "standalone-npm",
                 "npm-focused-repair": "standalone-npm", "npm-alternative": "standalone-npm",
                 "npm-alternative-update": "standalone-npm", "retained-focused": "retained-tools",
                 "targeted-focused": "targeted-reference"})
ALTERNATIVE = {"mocha": "11.4.0", "nyc": "17.1.0"}
FOCUS = ("ajv", "brace-expansion", "diff", "get-func-name", "js-yaml", "minimatch", "semver", "glob", "test-exclude")
DRIFT_PATHS = {"node_modules/debug", "node_modules/escalade", "node_modules/ms", "node_modules/send/node_modules/ms"}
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
RUN = Path(tempfile.mkdtemp(prefix="milestone5-dev-security-r4-", dir=ROOT))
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
    r2 = load(safe(ROOT / PRIOR[-2][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_for_review"] == "full-targeted", "R2 disposition changed")
    r3 = load(safe(ROOT / PRIOR[-1][0], "evidence/summary.json"))
    need(r3["status"] == "COLLECTED_NOT_ACCEPTED" and r3["preservation"] == "PASS" and r3["selected_for_review"] == "targeted-reference", "R3 disposition changed")
    need(r3["strict_audit_gate"] == "FAIL", "R3 audit disposition changed")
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
    original, old_lock = read_graph(CURRENT)
    old, new = old_lock["packages"], lock["packages"]
    issues, review = [], []
    def check(ok, why):
        if not ok:
            issues.append(why)
    check(lock.get("lockfileVersion") == old_lock.get("lockfileVersion"), "lockfile version changed")
    for section in set(original) | set(manifest):
        if section != "devDependencies":
            check(original.get(section) == manifest.get(section), "manifest field changed: " + section)
    family = FAMILIES[label]
    reference_manifest, reference_lock = read_graph(SCRATCH / family)
    expected_dev = dict(reference_manifest["devDependencies"])
    if label.startswith("npm-alternative"):
        expected_dev.update(ALTERNATIVE)
    removed = REMOVALS.get(family, set())
    check(manifest["devDependencies"] == expected_dev, "unexpected dev declaration change")
    check(set(expected_dev) == set(original["devDependencies"]) - removed, "unexpected dev set")
    check(lock["packages"][""].get("dependencies") == manifest["dependencies"], "runtime root/lock mismatch")
    check(lock["packages"][""].get("devDependencies") == manifest["devDependencies"], "dev root/lock mismatch")
    for name in DEV:
        if name in removed:
            continue
        loc = "node_modules/" + name
        if label.startswith("npm-alternative") and name in ALTERNATIVE:
            check(identity(new.get(loc, {})) == REGISTRY[name], "alternative direct registry identity differs: " + name)
        else:
            check(identity(new.get(loc, {})) == identity(reference_lock["packages"].get(loc, {})),
                  "unexpected direct tool identity changed: " + name)
    # Strictly distinguish the original frozen graph from bounded, review-only drift.
    # Only complete exact R3 projection or complete original projection qualifies.
    a = {k: v for k, v in old.items() if k and not v.get("dev")}
    b = {k: v for k, v in new.items() if k and not v.get("dev")}
    reference_prod = {k: v for k, v in reference_lock["packages"].items() if k and not v.get("dev")}
    runtime_delta = [k for k in sorted(set(a) | set(b)) if a.get(k) != b.get(k)]
    frozen = not runtime_delta
    bounded = bool(runtime_delta) and set(runtime_delta) <= DRIFT_PATHS and b == reference_prod
    check(frozen or bounded, "production drift outside exact R3 review boundary")
    if bounded:
        review.append("Exact previously rejected R3 production delta, requires explicit approval and fresh runtime validation; frozen graph gate remains failed")
    hooks = {k: v.get("version") for k, v in new.items() if v.get("hasInstallScript")}
    expected = dict(HOOKS)
    fse = "node_modules/fsevents"
    if fse not in new:
        expected.pop(fse)
        check(old[fse].get("optional") and old[fse].get("os") == ["darwin"] and old[fse].get("dev"),
              "old optional hook scope differs")
        check(not any("fsevents" in v.get(section, {}) for v in new.values()
                      for section in ("dependencies", "optionalDependencies", "peerDependencies")),
              "removed fsevents still referenced")
        review.append("Darwin-only optional fsevents removed: review updated CI inventory; platform applicability remains open")
    else:
        check(new[fse] == old[fse], "optional hook identity changed")
    check(hooks == expected, "unapproved install hook set")
    for k in set(hooks) & set(old):
        check(identity(new[k]) == identity(old[k]), "authorized lifecycle package identity changed: " + k)
    forbidden = {"azure-storage", "kubernetes-client", "request", "swagger-fluent"}
    for k, v in new.items():
        if not k:
            continue
        name = k.rsplit("node_modules/", 1)[-1]
        check(name not in forbidden, "legacy package reintroduced: " + k)
        if name == "form-data":
            check(k in old and identity(v) == identity(old[k]), "form-data identity changed: " + k)
        if k not in old or identity(v) != identity(old[k]):
            if not v.get("inBundle"):
                check(isinstance(v.get("resolved"), str) and
                      v["resolved"].startswith("https://registry.npmjs.org/") and
                      isinstance(v.get("integrity"), str) and v["integrity"].startswith("sha512-"),
                      "unverified changed package source: " + k)
    changed = [{"path": k, "before": old.get(k), "after": new.get(k)}
               for k in sorted(set(old) | set(new)) if old.get(k) != new.get(k)]
    direct_dev = []
    for name in sorted(original["devDependencies"]):
        k = "node_modules/" + name
        before, after = old.get(k, {}).get("version"), new.get(k, {}).get("version")
        if before != after:
            direct_dev.append({"name": name, "before": before, "after": after,
                               "major_changed": bool(before and after and before.split(".")[0] != after.split(".")[0])})
    if removed:
        review.append("Exploratory removal of project-local " + ", ".join(sorted(removed)) +
                      "; requires explicit maintainer approval and compatibility review, not a feature-removal decision")
    write(label + "-graph-delta.json", changed)
    return {"issues": sorted(set(issues)), "review_flags": review, "runtime_delta": runtime_delta,
            "frozen_production_gate": "PASS" if frozen else "FAIL",
            "bounded_drift_review_only": bounded,
            "changed_lock_entries": len(changed), "old_entries": len(old), "new_entries": len(new),
            "direct_dev_version_changes": direct_dev, "hooks": hooks}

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
    refs = ROOT / PRIOR[-1][0] / "evidence"
    for label, hashes in R3_HASHES.items():
        path = SCRATCH / label
        copy_graph(refs / label, path)
        need(tuple(digest(path / n) for n in FILES) == hashes, "R3 exact graph differs: " + label)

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
    for label in R3_HASHES:
        attempt(label, lambda label=label: assess(label, SCRATCH / label))
    # Exact audit-suggested alternatives, rather than latest-major upgrades.
    def alternatives():
        for name, version in ALTERNATIVE.items():
            _, out = npm("registry-" + name, ["view", name + "@" + version, "version",
                "dist.integrity", "dist.tarball", "engines", "--json"], CURRENT)
            info = load(out)
            need(info.get("version") == version and info.get("dist.integrity", "").startswith("sha512-")
                 and info.get("dist.tarball", "").startswith("https://registry.npmjs.org/"),
                 "alternative registry identity missing: " + name)
            REGISTRY[name] = {"version": version, "resolved": info["dist.tarball"],
                              "integrity": info["dist.integrity"]}
        write("registry-candidate-identities.json", REGISTRY)
    opts = ["--package-lock-only", "--ignore-scripts", "--no-audit", "--no-fund", "--strict-peer-deps"]
    repair = ["audit", "fix", "--package-lock-only", "--ignore-scripts", "--strict-peer-deps", "--no-fund", "--json"]
    update = ["update", *FOCUS, *opts]
    def propose(label, source, args):
        attempt(label, lambda: candidate(label, SCRATCH / source, args))
    propose("npm-focused", "standalone-npm", update)
    propose("npm-repair", "standalone-npm", repair)
    if "audits" in RESULT["stages"].get("npm-focused", {}) and not RESULT["stages"]["npm-focused"]["guard"]["issues"]:
        propose("npm-focused-repair", "npm-focused", repair)
    propose("retained-focused", "retained-tools", update)
    propose("targeted-focused", "targeted-reference", update)
    attempt("alternative-registry", alternatives)
    if len(REGISTRY) == len(ALTERNATIVE):
        propose("npm-alternative", "standalone-npm",
                ["install", "--save-dev", "--save-exact", *opts,
                 *[name + "@" + version for name, version in ALTERNATIVE.items()]])
        if "audits" in RESULT["stages"].get("npm-alternative", {}) and not RESULT["stages"]["npm-alternative"]["guard"]["issues"]:
            propose("npm-alternative-update", "npm-alternative", update)

    def score(row):
        p = row["audits"]["production"]["counts"]
        f = row["audits"]["full"]["counts"]
        return tuple(p[k] for k in (*SEVERITIES, "total")) + tuple(f[k] for k in (*SEVERITIES, "total"))
    current_audits = RESULT["stages"]["current"].get("audits")
    need(current_audits is not None, "fresh published audit missing")
    options = [(label, row) for label, row in RESULT["stages"].items()
               if "guard" in row and not row["guard"]["issues"] and "audits" in row
               and row["audits"]["production"]["counts"]["total"] == 0
               and score(row) <= score({"audits": current_audits})]
    need(options, "no structurally valid non-worsening review candidate")
    def ranking(item):
        label, row = item
        return (score(row), len(REMOVALS.get(FAMILIES[label], set())),
                len(row["guard"]["runtime_delta"]), row["guard"]["changed_lock_entries"])
    frozen_options = [x for x in options if x[1]["guard"]["frozen_production_gate"] == "PASS"]
    RESULT["best_frozen"] = min(frozen_options, key=ranking)[0] if frozen_options else None
    label, chosen = min(options, key=ranking)
    RESULT["selected_for_review"] = label
    RESULT["selection_rule"] = "zero production audit records; exact frozen or exact R3 projection for review only; minimize full severity counts then removals and delta; never authorizes removal, drift or publication"
    RESULT["frozen_production_gate"] = chosen["guard"]["frozen_production_gate"]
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
    RESULT["historical_scope"] = "pinned M3/M4/M5 R2/R3 raw artifact hashes before/after; previous physical scans reused, not repeated; ZIP retention not required"
    RESULT["limits"] = ["No repository publication. No native lifecycle or new package code executed.",
                        "Candidate manifest/lock only; fresh complete CI still mandatory after review.",
                        "Any development tool removal, optional hook inventory change or exact R3 production drift requires explicit approval; no automatic adoption.",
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
