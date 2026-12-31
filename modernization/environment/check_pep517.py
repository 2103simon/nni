#!/usr/bin/env python3
"""Check metadata, stage protection and the actual PEP 517 wheel in existing CI."""
import base64
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import zipfile
from email.parser import BytesParser

from packaging.requirements import Requirement

repo = Path(__file__).resolve().parents[2]
mode, output = sys.argv[1:]
release = os.environ.get("NNI_CANDIDATE_VERSION", "999.0.0")
from packaging.version import Version
assert str(Version(release)) == release and len(Version(release).release) == 3 and not Version(release).is_prerelease and not Version(release).is_postrelease and not Version(release).local
out = Path(output).resolve()
assert out.is_dir() and not out.is_relative_to(repo)
assert Path.cwd() == repo
def digest(data):
    return hashlib.sha256(data).hexdigest()
def normalized(rows):
    return sorted(str(Requirement(row)) for row in rows)
def metadata_expected():
    import setuptools
    from unittest.mock import patch
    original = subprocess.check_output(
        ["git", "show", "ccb51d138c699171a7887c64bd2c340109b9b166:setup.py"], cwd=repo)
    seen = {}
    sys.path.insert(0, str(repo))
    with patch.object(setuptools, "setup", side_effect=lambda **kw: seen.update(kw)):
        ns = {"__name__": "__main__", "__file__": str(repo / "setup.py")}
        exec(compile(original, "original-setup.py", "exec"), ns)
    return seen

if mode == "metadata":
    assert not (repo / "nni_node").exists(), "metadata check must precede staging"
    original = metadata_expected()
    # The historical setup.py reads the current requirements file. Independently
    # compare that file to the accepted PR30 bytes: only filelock may change.
    prior = subprocess.check_output(["git", "show", "35ff9f0b2c94458992df1f0979b4faee0c3554d6:dependencies/required.txt"], cwd=repo)
    assert prior.count(b"filelock < 3.12\n") == 1
    assert (repo / "dependencies/required.txt").read_bytes() == prior.replace(b"filelock < 3.12\n", b"filelock == 4.3.0\n")
    assert sum(Requirement(r).name.lower() == "filelock" and str(Requirement(r).specifier) == "==4.3.0" for r in original["install_requires"]) == 1
    for version, filename in (("999.dev0", "dev-metadata.json"), (release, "release-metadata.json")):
        report = json.loads((out / filename).read_text())
        assert len(report["install"]) == 1
        meta = report["install"][0]["metadata"]
        assert meta["name"] == original["name"] and meta["version"] == version
        assert original["python_requires"] == ">=3.7"
        from packaging.specifiers import SpecifierSet
        assert SpecifierSet(meta["requires_python"]) == SpecifierSet(">=3.11,<3.16")
        expected = list(original["install_requires"])
        for extra, rows in original["extras_require"].items():
            for row in rows:
                req = Requirement(row)
                marker = str(req.marker) if req.marker else None
                req.marker = None
                expected.append(str(req) + "; " + (f"({marker}) and " if marker else "") +
                                f'extra == "{extra.lower()}"')
        assert normalized(meta["requires_dist"]) == normalized(expected), "requirements/extras drift"
    print("PEP517_METADATA PASS both versions, approved requirements/extras (filelock repair only); Python 3.11-3.15 range")
elif mode == "wheel":
    files = list(out.glob("nni-*.whl"))
    assert len(files) == 1 and files[0].name == f"nni-{release}-py3-none-linux_x86_64.whl"
    stage = repo / "nni_node"
    lock = json.loads((repo / "ts/nni_manager/package-lock.json").read_text())
    with zipfile.ZipFile(files[0]) as z:
        names = z.namelist()
        assert len(names) == len(set(names)) and z.testzip() is None
        record, = [n for n in names if n.endswith(".dist-info/RECORD")]
        rows = list(csv.reader(io.StringIO(z.read(record).decode())))
        assert len(rows) == len(names) and {r[0] for r in rows} == set(names)
        for name, h, size in rows:
            if name == record:
                assert not h and not size
            else:
                data = z.read(name)
                assert h == "sha256=" + base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=")
                assert int(size) == len(data)
        meta = BytesParser().parsebytes(z.read(f"nni-{release}.dist-info/METADATA"))
        assert meta["Version"] == release
        assert meta["Name"] == "nni"
        assert json.loads(z.read("nni_node/package.json"))["version"] == release
        node_lock = json.loads(z.read("nni_node/package-lock.json"))
        assert node_lock["version"] == node_lock["packages"][""]["version"] == release
        lock_req = [Requirement(r) for r in meta.get_all("Requires-Dist", []) if Requirement(r).name.lower() == "filelock"]
        assert len(lock_req) == 1 and str(lock_req[0].specifier) == "==4.3.0"
        from packaging.specifiers import SpecifierSet
        assert SpecifierSet(meta["Requires-Python"]) == SpecifierSet(">=3.11,<3.16")
        tags = BytesParser().parsebytes(z.read(f"nni-{release}.dist-info/WHEEL"))
        assert tags.get_all("Tag") == ["py3-none-linux_x86_64"]
        assert b"nnictl = nni.tools.nnictl.nnictl:parse_args" in z.read(f"nni-{release}.dist-info/entry_points.txt")
        production = 0
        for loc, entry in lock["packages"].items():
            if not loc:
                continue
            name = "nni_node/" + loc + "/package.json"
            if entry.get("dev"):
                assert name not in names
            else:
                assert json.loads(z.read(name))["version"] == entry["version"]
                production += 1
        assert production == 193
        assets = [p for p in (stage / "static").rglob("*") if p.is_file()]
        assert len(assets) == 84
        for p in assets:
            assert digest(z.read("nni_node/" + p.relative_to(stage).as_posix())) == digest(p.read_bytes())
        assert digest(z.read("nni_node/node")) == "33a44002e9325102d5c6b62ded489d780fa5de598991538bc3c83187718ce48f"
        assert not any(n.endswith("/npm/bin/npm-cli.js") or ".nni-locked-release-stage.json" in n for n in names)
    print("PEP517_WHEEL PASS", json.dumps({"sha256":digest(files[0].read_bytes()),"members":len(names),"production":production,"assets":len(assets)}))
else:
    raise RuntimeError("unknown mode")
