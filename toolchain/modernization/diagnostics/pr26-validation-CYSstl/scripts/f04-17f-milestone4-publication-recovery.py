#!/usr/bin/env python3
"""Milestone 4 R2: recover only the network publication boundary."""
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import tempfile
import zipfile

os.umask(0o077)
root = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo = Path.home() / "code/nni"
prior = root / "milestone4-publication-final-ci-tRjNQY"
m3 = root / "milestone3-manager-production-integration-F3umCj"
archive = prior.with_suffix(".zip")
DOCS = "0e959c076bb9a167824af615b8dec7900ba59b72"
SOURCE = "dbb6c465cb70d72b6e309d4c682a68f16242b103"
FINAL = "fb14fc6f8474593ddf89357f29eda14f8ae1a68b"
SOURCE_TREE = "0382727a612f20b33d11d4370437e4c987537f44"
FINAL_TREE = "a24de64e72aa49da1510e4701be3dc5d4f8558d3"
ACCEPTED = "e248faa05589f0a3ec78fadc9c927efed37671de"
BASE = "59d4fa29a4618450255f110c5d5413a3d17e1081"
REF = "refs/heads/fix/critical-http-dependencies"
MAN = "a1dca8086a47e1a8b61772850d9e6aa50e6b8c5a30b21b7dd755a46b53c4ae33"
ZIP = "c8d6d32c90963504083620fdd098b3d3f08b76cb1ca45f447853fe35bac3dc7b"
M3_MAN = "6ca9013468235074677f5409780d3c9a4e6086878d600eb3b9fcecb533e8c235"
PATCH = "89027f9ab10f19d61713bac0f12d116e1c42202ba4c2f5c0df83655c4a9eeab9"
URLS = {"https://github.com/2103simon/nni.git", "https://github.com/2103simon/nni",
        "git@github.com:2103simon/nni.git", "git@github.com:2103simon/nni",
        "ssh://git@github.com/2103simon/nni.git"}
def need(ok, message):
    if not ok:
        raise RuntimeError(message)
def sha(b):
    return hashlib.sha256(b).hexdigest()
def file_sha(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()
def safe(base, relative):
    p = base
    need(base.is_dir() and not base.is_symlink(), "invalid evidence directory")
    for part in Path(relative).parts:
        need(part not in ("", ".", "..", "/"), "invalid evidence path")
        p = p / part
        need(not p.is_symlink(), "evidence symlink: " + relative)
    need(p.is_file(), "missing evidence: " + relative)
    return p
def manifest(base, pin, count):
    b = safe(base, "runtime-evidence.sha256").read_bytes()
    need(sha(b) == pin, "manifest identity differs")
    rows = {}
    for line in b.decode().splitlines():
        h, name = line.split("  ", 1)
        need(re.fullmatch("[0-9a-f]{64}", h) and name not in rows, "invalid manifest")
        rows[name] = h
    need(len(rows) == count, "manifest count differs")
    return rows
need(root.is_dir() and not root.is_symlink(), "diagnostics directory missing")
run = Path(tempfile.mkdtemp(prefix="milestone4-publication-recovery-", dir=root))
print("Evidence directory:", run, flush=True)
(run / "driver.py").write_bytes(Path(__file__).read_bytes())
receipt = {"status": "INCOMPLETE", "expected_parent": DOCS, "final_commit": FINAL,
           "prior_archive_sha256": ZIP, "prior_manifest_sha256": MAN,
           "new_runtime_outcomes": 0, "network": []}
def write(name, value):
    (run / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")
def verify_prior():
    rows = manifest(prior, MAN, 82)
    need(file_sha(safe(root, archive.name)) == ZIP, "original ZIP identity differs")
    with zipfile.ZipFile(archive) as z:
        infos = z.infolist()
        need(len(infos) == 83 and set(i.filename for i in infos) ==
             set(rows) | {"runtime-evidence.sha256"}, "ZIP membership differs")
        for i in infos:
            need(stat.S_ISREG(i.external_attr >> 16), "nonregular ZIP member")
            expected = MAN if i.filename == "runtime-evidence.sha256" else rows[i.filename]
            need(sha(z.read(i)) == expected, "ZIP member differs: " + i.filename)
    for name, h in rows.items():
        need(file_sha(safe(prior, name)) == h, "original artifact differs: " + name)
    need(safe(prior, "test-exits.tsv").read_bytes() == b"controller\t1\ntee\t0\n",
         "original disposition differs")
    log = safe(prior, "task.log").read_text()
    for line in ("Historical preservation before PASS", "Historical preservation after PASS",
                 "Milestone 3 artifacts and live production tree before PASS",
                 "Milestone 3 artifacts and live production tree after PASS",
                 "RuntimeError: cannot establish remote topic identity"):
        need(line in log, "original checkpoint differs")
    for name, count, key in (("physical-comparisons.jsonl", 376, "match"),
                             ("historical-run-comparisons.jsonl", 366, "artifacts_verified"),
                             ("historical-comparison-receipts.jsonl", 724, "exact")):
        values = [json.loads(l) for l in safe(prior, name).read_text().splitlines()]
        need(len(values) == count and all(v[key] is True for v in values), "prior comparison differs")
    for name in ("repository-recovery", "milestone3-preservation"):
        need(safe(prior, name + "-before.json").read_bytes() ==
             safe(prior, name + "-after.json").read_bytes(), "prior preservation differs")
    return rows
def oom():
    return next(int(l.split()[1]) for l in Path("/proc/vmstat").read_text().splitlines()
                if l.startswith("oom_kill "))
# Retain the checkout's credential helpers, SSH configuration and local Git config;
# discard ambient Git overrides of repository identity and disable trace disclosure.
env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_") or k in
       {"GIT_SSH", "GIT_SSH_COMMAND", "GIT_SSH_VARIANT", "GIT_ASKPASS", "GIT_TERMINAL_PROMPT"}}
env["GIT_OPTIONAL_LOCKS"] = "0"
def git(*args, environment=None):
    return subprocess.check_output(["/usr/bin/git", "-C", str(repo), *args],
                                   env=environment or env, stderr=subprocess.PIPE)
def snapshot():
    status = git("status", "--porcelain=v1", "-z", "--untracked-files=all")
    index = Path(git("rev-parse", "--path-format=absolute", "--git-path", "index").decode().strip())
    return {"head": git("rev-parse", "HEAD").decode().strip(),
            "refs_sha256": sha(git("show-ref")), "status_sha256": sha(status),
            "index_sha256": file_sha(index) if index.exists() else None,
            "clean": not status}
def category(err, rc):
    if rc == 0:
        return "ok"
    s = err.lower()
    if rc == 124:
        return "timeout"
    if b"workflow" in s and (b"refus" in s or b"permission" in s or b"scope" in s):
        return "workflow-write-permission"
    if any(x in s for x in (b"authentication", b"permission denied", b"could not read username",
                            b"terminal prompts disabled", b"publickey", b"403", b"401")):
        return "authentication-or-authorization"
    if any(x in s for x in (b"could not resolve", b"failed to connect", b"timed out",
                            b"connection reset", b"network is unreachable", b"ssl", b"tls")):
        return "network-or-tls"
    if b"non-fast-forward" in s or b"fetch first" in s:
        return "non-fast-forward"
    if b"hook" in s:
        return "hook-rejected"
    return "other-git-error"
def network(label, *args):
    print("Network:", label, flush=True)
    try:
        p = subprocess.run(["/usr/bin/git", "-C", str(repo), "-c", "http.version=HTTP/1.1", *args],
                           env=netenv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=240)
        rc, out, err = p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired as e:
        rc, out, err = 124, e.stdout or b"", e.stderr or b""
    row = {"operation": label, "exit": rc, "category": category(err, rc),
           "stdout_sha256": sha(out), "stderr_sha256": sha(err),
           "stderr_bytes": len(err)}
    receipt["network"].append(row)
    write("remote-publication.json", receipt)
    print(label + ": " + row["category"] + " (exit " + str(rc) + ")", flush=True)
    return rc, out
def remote_head(url, label):
    rc, out = network(label, "ls-remote", "--exit-code", url, REF)
    need(rc == 0, "remote lookup failed; see category in receipt")
    need(re.fullmatch(rb"[0-9a-f]{40}\trefs/heads/fix/critical-http-dependencies\n", out),
         "remote response differs")
    return out.decode().split("\t")[0]
before = None
oom_before = oom()
error = None
try:
    verify_prior()
    print("Original 83-member ZIP, 82 artifacts, all prior comparisons verified", flush=True)
    p = json.loads(safe(prior, "publication-ready.json").read_text())
    need((p["base"], p["docs_parent"], p["source_commit"], p["source_tree"], p["final_commit"],
          p["final_tree"], p["accepted_tree"], p["patch_sha256"], p["production_paths"], p["status"]) ==
         (BASE, DOCS, SOURCE, SOURCE_TREE, FINAL, FINAL_TREE, ACCEPTED, PATCH, 46, "READY_TO_PUSH"),
         "publication-ready receipt differs")
    mrows = manifest(m3, M3_MAN, 236)
    for name, h in mrows.items():
        need(file_sha(safe(m3, name)) == h, "Milestone 3 artifact differs: " + name)
    need(file_sha(safe(m3, "production-candidate.patch")) == PATCH, "production patch differs")
    rows = json.loads(safe(m3, "publication-source-identities.json").read_text())["paths"]
    need(len(rows) == len({r["path"] for r in rows}) == 46, "production scope differs")
    private = prior / "scratch/publication.git"
    for d in (prior / "scratch", private, private / "objects"):
        need(d.is_dir() and not d.is_symlink(), "private Git object store unavailable")
    before = snapshot()
    need(before["clean"], "checkout not clean; no publication")
    write("repository-before.json", before)
    netenv = dict(env, GIT_ALTERNATE_OBJECT_DIRECTORIES=str(private / "objects"))
    def g(*args):
        return git(*args, environment=netenv)
    def rev(ref):
        return g("rev-parse", "--verify", ref).decode().strip()
    need(rev(SOURCE + "^") == DOCS and rev(FINAL + "^") == SOURCE and
         rev(SOURCE + "^{tree}") == SOURCE_TREE and rev(FINAL + "^{tree}") == FINAL_TREE and
         rev(DOCS + "^") == BASE, "commit or tree identities differ")
    need(rev(SOURCE_TREE + ":ts/nni_manager") == rev(ACCEPTED + ":ts/nni_manager"),
         "accepted manager subtree differs")
    def paths(a, b):
        return set(g("diff", "--no-ext-diff", "--no-renames", "--name-only", a, b).decode().splitlines())
    need(paths(DOCS, SOURCE) == {r["path"] for r in rows}, "production commit scope differs")
    for r in rows:
        path = r["path"]
        need(path.startswith("ts/nni_manager/") and
             r["archive"] == "publication-sources/" + path.removeprefix("ts/nni_manager/"),
             "production path differs")
        b = g("show", SOURCE + ":" + path)
        need(rev(SOURCE + ":" + path) == r["blob"] and sha(b) == r["sha256"] and
             len(b) == r["bytes"] and b == safe(m3, r["archive"]).read_bytes(),
             "production blob differs: " + path)
    ci = p["ci_paths"]
    need(len(ci) == 3 and paths(SOURCE, FINAL) == {r["path"] for r in ci}, "CI scope differs")
    for r in ci:
        b = g("show", FINAL + ":" + r["path"])
        need(rev(FINAL + ":" + r["path"]) == r["blob"] and sha(b) == r["sha256"] and
             len(b) == r["bytes"] and b == safe(prior, "ci-registration-sources/" + r["path"]).read_bytes(),
             "CI blob differs: " + r["path"])
    print("Exact original two commits and 46+3 paths verified", flush=True)
    receipt["candidate_verified"] = True
    need(os.environ.get("NNI_PUBLISH_TOPIC") == "1", "publication not explicitly enabled")
    remote = git("remote", "get-url", "origin").decode().strip()
    pushurl = git("remote", "get-url", "--push", "origin").decode().strip()
    need(remote in URLS and pushurl in URLS, "unexpected origin or push URL")
    receipt["before"] = remote_head(remote, "before")
    if receipt["before"] == FINAL:
        receipt["status"] = "PUBLISHED"
        receipt["already_published"] = True
    else:
        need(receipt["before"] == DOCS, "remote topic advanced; no push")
        if pushurl != remote:
            need(remote_head(pushurl, "push-url-before") == DOCS, "push URL head differs")
        rc, _ = network("push", "push", "--porcelain", "--no-follow-tags",
                        "--recurse-submodules=no", pushurl, FINAL + ":" + REF)
        receipt["push_exit"] = rc
        receipt["after"] = remote_head(remote, "after")
        need(receipt["after"] == FINAL, "push not verified")
        receipt["status"] = "PUBLISHED"
    print("Remote publication verified:", FINAL, flush=True)
except Exception as exc:
    # Do not log raw Git stderr or URLs containing credentials.
    error = str(exc) if isinstance(exc, RuntimeError) else type(exc).__name__
    print("INCOMPLETE:", error, flush=True)
finally:
    try:
        verify_prior()
        need(oom() == oom_before, "OOM counter changed")
        if before is not None:
            after = snapshot()
            write("repository-after.json", after)
            need(after == before, "local checkout or refs changed")
        receipt["preservation"] = "PASS"
    except Exception as exc:
        receipt["preservation"] = "FAIL"
        error = str(exc) if isinstance(exc, RuntimeError) else type(exc).__name__
    if error:
        receipt["error"] = error
    accepted = error is None and receipt["status"] == "PUBLISHED"
    write("remote-publication.json", receipt)
    write("summary.json", {"status": "COLLECTED_NOT_ACCEPTED" if accepted else "INCOMPLETE",
          "publication": receipt, "prior_historical_scans": "reused pinned R1 receipts, not rescanned",
          "limits": ["No new runtime credit. Final CI, security audits, wheel, WebUI and live applicability remain open.",
                     "No merge or release."]})
    (run / "test-exits.tsv").write_text("controller\t" + ("0" if accepted else "1") + "\n")
    files = sorted(run.iterdir())
    (run / "runtime-evidence.sha256").write_text("".join(file_sha(p) + "  " + p.name + "\n" for p in files))
    files = sorted(run.iterdir())
    out = run.with_suffix(".zip")
    with zipfile.ZipFile(out, "x", compression=zipfile.ZIP_DEFLATED) as z:
        for p in files:
            z.write(p, p.name)
    with zipfile.ZipFile(out) as z:
        need(set(z.namelist()) == {p.name for p in files} and
             all(sha(z.read(p.name)) == file_sha(p) for p in files), "recovery ZIP differs")
    print("UPLOAD:", out, flush=True)
raise SystemExit(0 if accepted else 1)
