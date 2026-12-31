#!/usr/bin/env python3
"""Verify downloaded artifacts independently; never import or execute wheel code."""
import base64
import csv
from email.parser import BytesParser
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import subprocess
import sys
import zipfile

root, out = map(Path, sys.argv[1:])
repo = Path(__file__).resolve().parents[2]
assert os.environ["GITHUB_ACTIONS"] == "true"
release = os.environ["NNI_CANDIDATE_VERSION"]
head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=repo, text=True).strip()
tree = subprocess.check_output(["git", "rev-parse", "HEAD^{tree}"], cwd=repo, text=True).strip()
lock = json.loads((repo / "ts/nni_manager/package-lock.json").read_text())
policy = json.loads((repo / "modernization/environment/locked-inputs/policy.json").read_text())
def sha(data):
    return hashlib.sha256(data).hexdigest()
def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()
reports = []
for py in ("3.11", "3.12", "3.13", "3.14", "3.15"):
    directory = root / py
    wheel_dir, audit_dir = directory / "wheel", directory / "audit"
    receipt = json.loads((wheel_dir / "qualification.json").read_text())
    audit = json.loads((audit_dir / "summary.json").read_text())
    assert receipt["python"].rsplit(".", 1)[0] == py
    assert receipt["candidate_version"] == release
    assert receipt["head"] == audit["head"] == head
    assert receipt["tree"] == audit["tree"] == tree
    assert receipt["github_run_id"] == os.environ["GITHUB_RUN_ID"]
    assert receipt["github_run_attempt"] == os.environ["GITHUB_RUN_ATTEMPT"]
    assert receipt["implementation"] == "cpython" and receipt["machine"] == "x86_64"
    assert receipt["platform"] == "Linux"
    wheel, = wheel_dir.glob("*.whl")
    assert wheel.name == f"nni-{release}-py3-none-linux_x86_64.whl"
    assert receipt["wheel"] == audit["wheel"] == {"name":wheel.name,"bytes":wheel.stat().st_size,"sha256":digest(wheel)}
    assert (wheel_dir / "SHA256SUMS").read_text() == digest(wheel) + "  " + wheel.name + "\n"
    assert audit["status"] == "PASS"
    scopes = {r["scope"]:r for r in audit["reports"]}
    assert len(scopes) == len(audit["reports"]) == 5
    assert scopes["positive-control"]["findings"] and scopes["positive-control"]["exit"] == 1
    assert "pr30-historical" in scopes
    for name in ("installed-current","pep517-frontend","locked-pipeline-build"):
        assert scopes[name]["exit"] == 0 and not scopes[name]["findings"] and scopes[name]["packages"] > 0
        raw = json.loads((audit_dir / (name + ".json")).read_text())["dependencies"]
        assert len(raw) == scopes[name]["packages"]
        assert all("version" in d and "skip_reason" not in d and not d["vulns"] for d in raw)
    with zipfile.ZipFile(wheel) as z:
        names = z.namelist()
        assert len(names) == len(set(names)) and z.testzip() is None
        assert all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts and "\\" not in n for n in names)
        base = f"nni-{release}.dist-info/"
        rows = list(csv.reader(io.StringIO(z.read(base+"RECORD").decode())))
        assert len(rows) == len(names) and {r[0] for r in rows} == set(names)
        for n,h,size in rows:
            if n == base+"RECORD":
                assert not h and not size
            else:
                data = z.read(n)
                assert h == "sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=")
                assert int(size) == len(data)
        meta = BytesParser().parsebytes(z.read(base+"METADATA"))
        assert meta["Name"] == "nni" and meta["Version"] == release
        assert set(meta["Requires-Python"].split(",")) == {">=3.11","<3.16"}
        assert BytesParser().parsebytes(z.read(base+"WHEEL")).get_all("Tag") == ["py3-none-linux_x86_64"]
        assert b"nnictl = nni.tools.nnictl.nnictl:parse_args" in z.read(base+"entry_points.txt")
        assert sha(z.read("nni_node/node")) == policy["node_signature_qualification"]["binary_sha256"]
        assert json.loads(z.read("nni_node/package.json"))["version"] == release
        staged_lock = json.loads(z.read("nni_node/package-lock.json"))
        assert staged_lock["version"] == staged_lock["packages"][""]["version"] == release
        staged_lock["version"] = lock["version"]
        staged_lock["packages"][""]["version"] = lock["packages"][""]["version"]
        assert staged_lock == lock
        prod = 0
        for loc, entry in lock["packages"].items():
            if not loc:
                continue
            path = "nni_node/"+loc+"/package.json"
            if entry.get("dev"):
                assert path not in names
            else:
                assert json.loads(z.read(path))["version"] == entry["version"]
                prod += 1
        assets = [n for n in names if n.startswith("nni_node/static/")]
        assert prod == 193 and len(assets) == 84
        assert not any(n.endswith("/npm/bin/npm-cli.js") or ".nni-locked-release-stage.json" in n for n in names)
    reports.append({"python":receipt["python"],"wheel":receipt["wheel"],"members":len(names),"production":prod,
                    "assets":len(assets),"record":"PASS","audit_summary_sha256":digest(audit_dir/"summary.json")})
    print("DOWNLOADED_CANDIDATE PASS", json.dumps(reports[-1],sort_keys=True),flush=True)
out.mkdir()
summary = {"status":"PASS","candidate_version":release,"head":head,"tree":tree,"run":os.environ["GITHUB_RUN_ID"],
           "attempt":os.environ["GITHUB_RUN_ATTEMPT"],"reports":reports,
           "scope":"Independent downloaded wheel and receipt verification; unsigned, not a release"}
(out/"summary.json").write_text(json.dumps(summary,indent=2,sort_keys=True)+"\n")
print("RELEASE_CANDIDATE_VERIFICATION PASS",json.dumps(summary,sort_keys=True))
