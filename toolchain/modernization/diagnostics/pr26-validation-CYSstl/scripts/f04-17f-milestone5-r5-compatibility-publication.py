#!/usr/bin/env python3
"""Stage the exact reviewed R5 graph; publish to draft PR only on explicit approval.
No working-tree changes, dependency execution, merge, release or waiver.
"""
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import tempfile
import zipfile

os.umask(0o077)
ROOT = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
REPO = Path.home() / "code/nni"
PARENT = "2aacdff98d57d48581b02df48db16210a682c191"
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
)
HOOKS = {"node_modules/cpu-features": "0.0.4", "node_modules/ssh2": "1.11.0"}
DRIFT = {"node_modules/debug", "node_modules/escalade", "node_modules/ms", "node_modules/send/node_modules/ms"}
APPROVED = os.environ.get("NNI_APPROVE_R5_COMPATIBILITY") == "1"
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

def projection(lock):
    return {k: v for k, v in lock["packages"].items() if k and not v.get("dev")}

def network(label, *args):
    p = subprocess.run(["/usr/bin/git", "-C", str(REPO), "-c", "http.version=HTTP/1.1", *args],
                       capture_output=True, env=ENV, timeout=180)
    RESULT.setdefault("network", {})[label] = {"exit": p.returncode, "stdout_sha256": sha(p.stdout),
        "stderr_sha256": sha(p.stderr), "stderr_bytes": len(p.stderr)}
    need(p.returncode == 0, "network " + label + " failed: " + str(p.returncode))
    return p.stdout

need(ROOT.is_dir() and not ROOT.is_symlink(), "missing diagnostics root")
RUN = Path(tempfile.mkdtemp(prefix="milestone5-r5-compatibility-publication-", dir=ROOT))
(RUN / "driver.py").write_bytes(Path(__file__).read_bytes())
RESULT = {"parent": PARENT, "approval": APPROVED, "publication": "NOT_ATTEMPTED",
          "new_runtime_outcomes": 0, "status": "INCOMPLETE", "errors": []}
before = None
hist = None
oom_before = oom()
print("Evidence directory:", RUN, flush=True)

def write(name, value):
    (RUN / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

try:
    hist = historical()
    write("historical-before.json", hist)
    before = snapshot()
    write("repository-before.json", before)
    need(git("status", "--porcelain=v1", "-z", "--untracked-files=all") == b"", "local checkout is not clean")
    need(git("rev-parse", PARENT + "^{commit}").decode().strip() == PARENT, "pinned parent unavailable")
    raw = ROOT / R5
    need(blob(safe(raw, "driver.py").read_bytes()) == DRIVER_BLOB, "R5 driver identity differs")
    summary = json.loads(safe(raw, "evidence/summary.json").read_bytes())
    need(summary["status"] == "COLLECTED_NOT_ACCEPTED" and summary["preservation"] == "PASS" and
         summary["selected_for_review"] == "scoped-major-update" and summary["strict_audit_gate"] == "PASS" and
         summary["frozen_production_gate"] == "FAIL" and not summary["errors"], "R5 disposition differs")
    files = {}
    for name, (h, oid) in PINS.items():
        b = safe(raw, "evidence/scoped-major-update/" + name).read_bytes()
        need(sha(b) == h and blob(b) == oid, "R5 candidate bytes differ: " + name)
        files[MANAGER + name] = b
    for scope in ("full", "production"):
        report = json.loads(safe(raw, "evidence/scoped-major-update-" + scope + "-audit.stdout").read_bytes())
        need("error" not in report and report["vulnerabilities"] == {} and
             all(v == 0 for v in report["metadata"]["vulnerabilities"].values()), "audit not zero: " + scope)
        row = summary["locked_installs"][scope]
        need(row["status"] == "PASS" and row["native_lifecycle_executed"] is False and
             row["hashes"] == {n: h for n, (h, _) in PINS.items()}, "locked installation receipt differs")
    manifest = json.loads(files[MANAGER + "package.json"])
    lock = json.loads(files[MANAGER + "package-lock.json"])
    prev = json.loads(git("show", PARENT + ":" + MANAGER + "package-lock.json"))
    prev_manifest = json.loads(git("show", PARENT + ":" + MANAGER + "package.json"))
    ref = json.loads(safe(raw, "evidence/r4-reference/package-lock.json").read_bytes())
    a, b = projection(prev), projection(lock)
    delta = {k for k in set(a) | set(b) if a.get(k) != b.get(k)}
    need(delta == DRIFT and b == projection(ref) and len(b) == 193, "unexpected production projection")
    need(manifest["dependencies"] == prev_manifest["dependencies"], "direct production declarations changed")
    need("npm" not in manifest["devDependencies"] and
         manifest["devDependencies"]["node-gyp"] == "13.2.0" and
         manifest["devDependencies"]["mocha"] == "12.0.3" and
         manifest["devDependencies"]["nyc"] == "18.0.0", "dev tool disposition differs")
    hooks = {k: v["version"] for k, v in lock["packages"].items() if v.get("hasInstallScript")}
    need(hooks == HOOKS and manifest["allowScripts"] == prev_manifest["allowScripts"], "lifecycle policy differs")
    for k in hooks:
        need(lock["packages"][k] == prev["packages"][k], "native lifecycle package changed: " + k)

    ci = git("show", PARENT + ":" + CI)
    need(blob(ci) == "59806a4cd7235b2c75ec43bcb770c30f8a310a0c", "CI parent identity differs")
    text = ci.decode()
    def replace(old, new):
        global text
        need(text.count(old) == 1, "unexpected CI context: " + old[:80])
        text = text.replace(old, new)
    replace("[['node_modules/cpu-features','0.0.4'],['node_modules/fsevents','2.3.3'],['node_modules/ssh2','1.11.0']]",
            "[['node_modules/cpu-features','0.0.4'],['node_modules/ssh2','1.11.0']]")
    replace("if (!loc || loc==='node_modules/fsevents') continue;", "if (!loc) continue;")
    replace('isolated launcher 90 "$node" --test test/run.test.js || rc=1\n',
'''isolated launcher 90 "$node" --test test/run.test.js || rc=1
# Exercise the upgraded nyc/Mocha integration and real TS coverage, in the same
# loopback-only sandbox. All existing per-file and HPO gates remain mandatory.
echo "STAGE coverage-compatibility"
if isolated coverage 300 "$node" test/run.js nyc --temp-dir "$out/coverage-raw" \\
    --report-dir "$out/coverage" --reporter=json --reporter=cobertura --reporter=text-summary \\
    "$node" node_modules/mocha/bin/mocha.js test/common/execCommand.test.ts; then
    "$python" -I -B - "$out/coverage" <<'PY' || rc=1
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET
root = Path(sys.argv[1])
report = json.loads((root / "coverage-final.json").read_text())
matches = [v for k, v in report.items() if k.endswith("/common/exec_command.ts")]
assert len(matches) == 1 and any(v > 0 for v in matches[0]["s"].values()), "missing executed TS coverage"
xml = ET.parse(root / "cobertura-coverage.xml").getroot()
assert xml.tag == "coverage" and int(xml.attrib["lines-covered"]) > 0, "empty Cobertura coverage"
print("COVERAGE_COMPATIBILITY PASS")
PY
else
    rc=1
fi
''')
    files[CI] = text.encode()
    (RUN / "ci-final.sh").write_bytes(files[CI])
    subprocess.run(["/bin/bash", "-n", str(RUN / "ci-final.sh")], check=True, timeout=30)

    # Stage in a private index; no checkout, no branch mutation, no dependency resolution.
    idx = RUN / "private.index"
    env = dict(ENV, GIT_INDEX_FILE=str(idx))
    git("read-tree", PARENT, env=env)
    identities = {}
    for path, content in files.items():
        oid = git("hash-object", "-w", "--stdin", data=content).decode().strip()
        need(oid == blob(content), "Git object identity differs")
        git("update-index", "--add", "--cacheinfo", "100644," + oid + "," + path, env=env)
        identities[path] = {"blob": oid, "sha256": sha(content), "bytes": len(content)}
    tree = git("write-tree", env=env).decode().strip()
    need(set(git("diff", "--name-only", PARENT, tree).decode().splitlines()) == set(files), "staged scope differs")
    for path, content in files.items():
        need(git("show", tree + ":" + path) == content, "tree readback differs")
    commit = git("commit-tree", tree, "-p", PARENT, "-m",
                 "security: publish exact R5 zero-audit candidate for compatibility CI").decode().strip()
    need(git("rev-parse", commit + "^").decode().strip() == PARENT and
         git("rev-parse", commit + "^{tree}").decode().strip() == tree, "commit identity differs")
    RESULT.update(candidate=commit, tree=tree, paths=identities, production_delta=sorted(delta),
                  publication="STAGED_NOT_PUBLISHED")
    (RUN / "ci.patch").write_bytes(git("diff", PARENT, commit, "--", CI))
    print("Exact staged commit:", commit, flush=True)
    need(snapshot() == before and historical() == hist and oom() == oom_before, "preservation before publication differs")
    if APPROVED:
        url = git("remote", "get-url", "--push", "origin").decode().strip()
        need(url in {"https://github.com/2103simon/nni", "https://github.com/2103simon/nni.git",
                     "git@github.com:2103simon/nni.git", "git@github.com:2103simon/nni",
                     "ssh://git@github.com/2103simon/nni.git", "ssh://git@github.com/2103simon/nni"}, "unexpected push remote")
        def remote_head(label):
            receipt = network(label, "ls-remote", "--refs", url, BRANCH).decode().strip().split()
            need(len(receipt) == 2 and receipt[1] == BRANCH and re.fullmatch(r"[0-9a-f]{40}", receipt[0]), "invalid remote readback")
            return receipt[0]
        observed = remote_head("before")
        RESULT["remote_before"] = observed
        need(observed == PARENT, "topic head changed; refusing publication")
        RESULT["publication"] = "PUSH_ATTEMPTED_NOT_VERIFIED"
        network("push", "push", "--porcelain", url, commit + ":" + BRANCH)
        observed = remote_head("after")
        RESULT["remote_after"] = observed
        need(observed == commit, "remote readback differs")
        RESULT["publication"] = "PUBLISHED_FOR_CI"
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
    RESULT["oom_before"] = oom_before
    RESULT["oom_after"] = oom()
    RESULT["limits"] = ["Approval only covers publication for draft compatibility CI, not merge/release/waiver.",
                        "No new local runtime execution; fresh full CI mandatory.",
                        "Standalone toolchain security, installed wheel, WebUI and live applicability remain open."]
    write("summary.json", RESULT)
    complete = RESULT["status"] == "COLLECTED_NOT_ACCEPTED"
    (RUN / "test-exits.tsv").write_text("controller\t" + ("0" if complete else "1") + "\n")
    members = sorted(p for p in RUN.iterdir() if p.is_file() and p.name != "private.index")
    manifest = RUN / "runtime-evidence.sha256"
    manifest.write_text("".join(digest(p) + "  " + p.name + "\n" for p in members))
    members.append(manifest)
    archive = RUN.with_suffix(".zip")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as z:
        for p in members:
            z.write(p, p.name)
    with zipfile.ZipFile(archive) as z:
        need(set(z.namelist()) == {p.name for p in members}, "archive membership differs")
        for p in members:
            with z.open(p.name) as f:
                need(hashlib.file_digest(f, "sha256").hexdigest() == digest(p), "archive integrity differs")
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete else 1)
