#!/usr/bin/env python3
"""Audit exact public Python distribution identities, not re-resolved graphs."""
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

from packaging.version import Version

repo = Path(__file__).resolve().parents[2]
root = Path(os.environ["RUNNER_TEMP"]).resolve()
out = root / "nni-python-audit"
out.mkdir()
auditor = root / "nni-audit-tool/bin/python"

def normalize(name):
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", name):
        raise ValueError("invalid distribution name")
    return re.sub(r"[-_.]+", "-", name).lower()

def identities(rows, exclude_local=False, local_version="999.0.0"):
    result = {}
    local = []
    for row in rows:
        name, version = normalize(row["name"]), row["version"]
        if str(Version(version)) != version:
            raise ValueError("noncanonical version for " + name)
        if name == "nni" and exclude_local:
            if version != local_version:
                raise ValueError("unexpected NNI version")
            local.append(version)
            continue
        if name in result:
            raise ValueError("duplicate distribution " + name)
        result[name] = version
    if exclude_local and local != [local_version]:
        raise ValueError("local qualification wheel missing")
    if not result:
        raise ValueError("empty inventory")
    return result

def inventory(python):
    raw = subprocess.check_output([str(python), "-I", "-B", "-c",
        "import importlib.metadata as m,json;print(json.dumps([{'name':d.metadata['Name'],'version':d.version} for d in m.distributions()]))"],
        text=True, timeout=30)
    return json.loads(raw)

def audit(label, packages):
    req = out / (label + ".txt")
    req.write_text("".join(f"{n}=={v}\n" for n,v in sorted(packages.items())))
    report = out / (label + ".json")
    proc = subprocess.run([str(auditor), "-I", "-m", "pip_audit", "--strict",
        "--no-deps", "--disable-pip", "--vulnerability-service", "pypi",
        "--progress-spinner", "off", "--format", "json", "-r", str(req), "-o", str(report)],
        check=False, timeout=240, stdout=subprocess.DEVNULL)
    if proc.returncode not in (0,1) or not report.is_file():
        raise RuntimeError(label + ": audit execution failed")
    data = json.loads(report.read_text())
    actual = {}
    findings = []
    for row in data["dependencies"]:
        name = normalize(row["name"])
        if "skip_reason" in row or "version" not in row or name in actual:
            raise RuntimeError(label + ": skipped or duplicate distribution " + name)
        actual[name] = str(Version(row["version"]))
        for v in row["vulns"]:
            findings.append({"name":name,"version":row["version"],"id":v["id"],
                             "aliases":v.get("aliases",[]),"fix_versions":v.get("fix_versions",[])})
    if actual != packages or bool(findings) != (proc.returncode == 1):
        raise RuntimeError(label + ": incomplete inventory or inconsistent exit status")
    print("PYTHON_AUDIT_RESULT",json.dumps({"scope":label,"packages":len(actual),
        "findings":findings,"exit":proc.returncode},sort_keys=True),flush=True)
    return {"scope":label,"packages":len(actual),"findings":findings,"exit":proc.returncode}

summary = {"status":"INCOMPLETE","service":"PyPI","auditor":"pip-audit 2.10.1",
           "utc":datetime.datetime.now(datetime.timezone.utc).isoformat(),"reports":[]}
try:
    historical = json.loads((repo/"modernization/security/pr30-python-inventories.json").read_text())
    minor = ".".join(map(str,sys.version_info[:2]))
    previous, = [x for x in historical["inventories"] if x["python"].rsplit(".",1)[0] == minor]
    live = json.loads((root/"nni-qualification-artifact/qualification.json").read_text())
    release = os.environ.get("NNI_CANDIDATE_VERSION", "999.0.0")
    if live["candidate_version"] != release:
        raise RuntimeError("candidate version mismatch")
    if live["python"].rsplit(".",1)[0] != minor:
        raise RuntimeError("interpreter inventory mismatch")
    wheel = root/"nni-qualification-artifact"/live["wheel"]["name"]
    with wheel.open("rb") as f:
        if hashlib.file_digest(f,"sha256").hexdigest() != live["wheel"]["sha256"]:
            raise RuntimeError("qualification wheel identity differs")
    scopes = {
        "positive-control":{"pip":"19.0"},
        "pr30-historical":identities(previous["installed_distributions"],True),
        "installed-current":identities(inventory(root/"nni-manager-python/bin/python"),True,release),
        "pep517-frontend":identities(inventory(root/"nni-pep517/venv/bin/python")),
        "locked-pipeline-build":identities(inventory(root/"nni-locked-pipeline/work/runner/build-python/bin/python")),
    }
    if scopes["installed-current"] != identities(live["installed_distributions"],True,release):
        raise RuntimeError("installed qualification inventory changed")
    summary.update({"python":live["python"],"head":live["head"],"tree":live["tree"],"wheel":live["wheel"],
        "historical_job":previous["job"],"excluded_local_project":f"nni=={release}; local source qualification separate"})
    for name, packages in scopes.items():
        summary["reports"].append(audit(name,packages))
    if not summary["reports"][0]["findings"]:
        raise RuntimeError("known-vulnerable positive control failed")
    current = [r for r in summary["reports"] if r["scope"] in
               ("installed-current","pep517-frontend","locked-pipeline-build")]
    summary["status"]="FINDINGS" if any(r["findings"] for r in current) else "PASS"
finally:
    (out/"summary.json").write_text(json.dumps(summary,indent=2,sort_keys=True)+"\n")
    print("PYTHON_AUDIT_SUMMARY",json.dumps(summary,sort_keys=True),flush=True)
if summary["status"]!="PASS":
    sys.exit(1)
