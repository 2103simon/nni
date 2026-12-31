#!/usr/bin/env python3
"""Retain only a validated test wheel and allowlisted qualification metadata."""
import hashlib
import importlib.metadata
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys

root = Path(os.environ["RUNNER_TEMP"]).resolve()
assert os.environ.get("GITHUB_ACTIONS") == "true"
assert sys.platform == "linux" and platform.machine() == "x86_64"
assert sys.implementation.name == "cpython" and (3, 11) <= sys.version_info[:2] < (3, 16)
repo = Path(__file__).resolve().parents[2]
head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=repo, text=True).strip()
tree = subprocess.check_output(["git", "rev-parse", "HEAD^{tree}"], cwd=repo, text=True).strip()
wheel, = (root / "nni-pep517/wheels").glob("nni-*.whl")
assert wheel.name == "nni-999.0.0-py3-none-linux_x86_64.whl"
assert importlib.metadata.version("nni") == "999.0.0"
def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()
dest = root / "nni-qualification-artifact"
dest.mkdir()
shutil.copyfile(wheel, dest / wheel.name)
assert digest(dest / wheel.name) == digest(wheel)
# Distribution names and versions only; do not capture raw environment,
# credentials, provider output, config files or pip direct-URL metadata.
report = {
    "purpose": "CI qualification only; not a release",
    "head": head, "tree": tree,
    "python": platform.python_version(),
    "implementation": sys.implementation.name,
    "platform": platform.system(), "machine": platform.machine(),
    "libc": list(platform.libc_ver()),
    "wheel": {"name": wheel.name, "sha256": digest(wheel), "bytes": wheel.stat().st_size},
    "installed_distributions": sorted(
        [{"name": d.metadata["Name"], "version": d.version} for d in importlib.metadata.distributions()],
        key=lambda d: (d["name"].lower(), d["version"])),
    "scope": "preceding required CI steps passed; exact version-resolved Python environment, not hash-locked"
}
(dest / "qualification.json").write_text(json.dumps(report, sort_keys=True, indent=2) + "\n")
(dest / "SHA256SUMS").write_text(digest(wheel) + "  " + wheel.name + "\n")
print("QUALIFICATION_ARTIFACT PASS", json.dumps(report, sort_keys=True))
