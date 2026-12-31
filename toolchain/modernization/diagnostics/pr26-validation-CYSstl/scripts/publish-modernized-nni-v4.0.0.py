#!/usr/bin/env python3
"""Publish exact verified NNI 4.0.0 artifacts on the owner's fork only."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import zipfile

REPO = "2103simon/nni"
API = "repos/" + REPO
TAG = "v4.0.0"
SOURCE = "c528c550094bcb78e1d41918c386bf2cce53ae9b"
TREE = "112fa53cd77a0ec155ccd2a6549ecbaa671ebb4a"
OLD_MASTER = "767ed7f22e1e588ce76cbbecb6c6a4a76a309805"
TOPIC = "4800b82f250296a428c21586269ced7d29949529"
CI_CHECKOUT = "6625186fd35c023926b14ccd12bfb4cfe5970e24"
RUN = "52979324958"
WHEEL = "nni-4.0.0-py3-none-linux_x86_64.whl"
PINS = {
    "3.11": ("3.11.18", 77642870, "be6355f7207e470da101641b7636aa284fcadd930db4369b5a8fa3fc1c764253", "6c7abe42948ecaca1c7af2902ce0d65a9a872d5b795b6f5cf8455008bc2554aa", 18335498242, 18336421179),
    "3.12": ("3.12.16", 77642869, "ba8e0ab737b0cacae887a4b9baab0e88241e044de1c4c40549218c5da291514f", "69a36a78e7c0ee99c7832dc7a4747859262fdd89ce20349415edef3402b2f1b7", 18335678252, 18337175213),
    "3.13": ("3.13.18", 77642870, "1fb44488b01b6bec0311333506c9cde9701e282622494dcdedf4cee38977e1a8", "ef27bd3492a5fc2835c2e6ab9a8c91bd5ac2d1e48bead135c0e99bd4d79b820c", 18337035098, 18336830585),
    "3.14": ("3.14.10", 77642869, "378b4935c59dcda491e82dd792d24b526c9ecb41442b6120481468366b845535", "45f3e20168e0f9a2a2cac92fd15062f948306e31181c456729377dbee87669d2", 18336321955, 18335844674),
    "3.15": ("3.15.2", 77642870, "69707e96cdecef0558bbfb3c082f5d427453c3b91fe3b3811bfa4823d8784430", "27ff55047818d8662f7a50edcbe7c56f9134e356ddb6ba7756f52028f1b16444", 18335674874, 18335944081),
}
ENV = dict(os.environ, GH_HOST="github.com", GH_REPO=REPO,
           GH_PROMPT_DISABLED="1", GH_NO_UPDATE_NOTIFIER="1")

def need(condition, message):
    if not condition:
        raise RuntimeError(message)

def gh(*args, capture=True, timeout=600):
    completed = subprocess.run(["gh", *map(str, args)], check=True,
        env=ENV, timeout=timeout, stdout=subprocess.PIPE if capture else None)
    return completed.stdout

def api(endpoint="", *args):
    return json.loads(gh("api", "--hostname", "github.com", API + ("/" + endpoint if endpoint else ""), *args))

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def say(*args):
    print(*args, flush=True)

def ref(name):
    return api("git/ref/" + name)["object"]["sha"]

def check_remote():
    need(ref("heads/modernization/python-compatibility") == SOURCE, "integration head changed")
    need(api("git/commits/" + SOURCE)["tree"]["sha"] == TREE, "release tree differs")
    master = ref("heads/master")
    need(master in (OLD_MASTER, SOURCE), "unexpected master head; no update")
    need(api("compare/" + master + "..." + SOURCE)["status"] in ("ahead", "identical"),
         "master update is not fast-forward")
    return master

def matching_releases():
    # Explicit REST pagination works with older gh releases too.
    matches = []
    seen = set()
    for page in range(1, 1001):
        rows = api(f"releases?per_page=100&page={page}")
        need(isinstance(rows, list) and len(rows) <= 100, "invalid release page")
        for r in rows:
            need(r["id"] not in seen, "duplicate release in paginated listing")
            seen.add(r["id"])
            if r["tag_name"] == TAG:
                matches.append(r)
        if len(rows) < 100:
            return matches
    raise RuntimeError("release listing exceeded pagination bound")

def absent_release():
    tags = api("git/matching-refs/tags/" + TAG)
    need(not any(t["ref"] == "refs/tags/" + TAG for t in tags), "release tag already exists; stop for review")
    need(not matching_releases(), "release or draft already exists; stop for review")

def legacy_state():
    data = api("actions/workflows?per_page=100")
    need(data["total_count"] == len(data["workflows"]), "workflow listing incomplete")
    matches = [w for w in data["workflows"] if w["path"] == ".github/workflows/main.yml"]
    need(len(matches) <= 1, "ambiguous legacy workflow")
    if not matches:
        permissions = api("actions/permissions")
        need(permissions["enabled"] is False,
             "legacy main.yml not registered and Actions enabled; verify/disable legacy sync before continuing")
        return None
    w = matches[0]
    need(w["state"] == "active" or w["state"].startswith("disabled_"),
         "unknown legacy workflow state")
    return w

def disable_legacy():
    w = legacy_state()
    if w and w["state"] == "active":
        need(os.environ.get("NNI_DISABLE_LEGACY_CROWDIN") == "1",
             "explicit legacy Crowdin disable opt-in missing")
        gh("workflow", "disable", str(w["id"]), "--repo", REPO, capture=False)
        w = legacy_state()
        need(w and w["state"].startswith("disabled_"), "legacy workflow not disabled")
        say("Legacy Crowdin sync disabled on fork; left disabled to prevent scheduled upstream contact.")
    else:
        say("Legacy Crowdin sync already disabled, or repository Actions disabled.")

def download(name, dest):
    need(not dest.exists(), "download destination exists")
    gh("run", "download", RUN, "--repo", REPO, "--name", name,
       "--dir", str(dest), capture=False, timeout=1200)

def main():
    need(sys.version_info >= (3, 11), "Python 3.11+ required")
    need(os.environ.get("NNI_PUBLISH_FORK_V4") == "1", "publication opt-in missing")
    need(len(sys.argv) == 2, "provide new output directory")
    out = Path(sys.argv[1]).expanduser().resolve()
    out.mkdir(parents=True, exist_ok=False)
    info = api()
    need(info["full_name"] == REPO and info["default_branch"] == "master"
         and info["owner"]["login"] == "2103simon" and info["fork"] is True,
         "unexpected repository")
    check_remote()
    absent_release()
    w = legacy_state()
    if w and w["state"] == "active":
        need(os.environ.get("NNI_DISABLE_LEGACY_CROWDIN") == "1",
             "legacy Crowdin sync is active; opt in to disabling it on your fork")
    for run_id in (RUN, "52979324979", "52979324957"):
        r = api("actions/runs/" + run_id)
        need(r["head_sha"] == TOPIC and r["run_attempt"] == 1
             and r["status"] == "completed" and r["conclusion"] == "success",
             "qualified CI boundary differs: " + run_id)
    artifacts = api("actions/runs/" + RUN + "/artifacts?per_page=100")
    need(artifacts["total_count"] == len(artifacts["artifacts"]), "artifact listing incomplete")
    by_name = {a["name"]: a for a in artifacts["artifacts"]}
    for minor, (_, _, _, _, wheel_id, audit_id) in PINS.items():
        for name, aid in (("nni-linux-x86_64-py" + minor + "-release-candidate", wheel_id),
                          ("nni-python-audit-py" + minor, audit_id)):
            a = by_name[name]
            need(a["id"] == aid and not a["expired"], "artifact unavailable or changed: " + name)
    a = by_name["nni-release-candidate-verification"]
    need(a["id"] == 18336995628 and not a["expired"], "verification artifact unavailable")
    say("PRECHECK PASS: fork, source/tree, three accepted runs, 11 artifacts; no remote mutation yet.")
    downloads = out / "downloads"
    downloads.mkdir()
    assets = out / "assets"
    assets.mkdir()
    download("nni-release-candidate-verification", downloads / "verification")
    verify_file = downloads / "verification" / "summary.json"
    verify = read(verify_file)
    need(verify["status"] == "PASS" and verify["head"] == CI_CHECKOUT and verify["tree"] == TREE
         and verify["candidate_version"] == "4.0.0" and verify["run"] == RUN
         and verify["attempt"] == "1" and len(verify["reports"]) == len(PINS),
         "independent verification identity mismatch")
    (assets / "verification-summary.json").write_bytes(verify_file.read_bytes())
    for minor, (version, size, wheel_sha, audit_sha, _, _) in PINS.items():
        dest = downloads / minor
        dest.mkdir()
        download("nni-linux-x86_64-py" + minor + "-release-candidate", dest / "wheel")
        download("nni-python-audit-py" + minor, dest / "audit")
        wheel = dest / "wheel" / WHEEL
        receipt_file = dest / "wheel" / "qualification.json"
        audit_file = dest / "audit" / "summary.json"
        receipt, audit = read(receipt_file), read(audit_file)
        wheel_info = {"name": WHEEL, "bytes": size, "sha256": wheel_sha}
        need(wheel.stat().st_size == size and digest(wheel) == wheel_sha, "wheel bytes differ: " + minor)
        need((dest / "wheel" / "SHA256SUMS").read_text() == wheel_sha + "  " + WHEEL + "\n",
             "wheel checksum file differs")
        need(digest(audit_file) == audit_sha, "audit summary bytes differ")
        need(receipt["python"] == audit["python"] == version
             and receipt["head"] == audit["head"] == CI_CHECKOUT
             and receipt["tree"] == audit["tree"] == TREE
             and receipt["candidate_version"] == "4.0.0"
             and receipt["github_run_id"] == RUN and receipt["github_run_attempt"] == "1"
             and receipt["implementation"] == "cpython" and receipt["platform"] == "Linux"
             and receipt["machine"] == "x86_64"
             and receipt["wheel"] == audit["wheel"] == wheel_info
             and audit["status"] == "PASS", "candidate receipt differs")
        reports = {r["scope"]: r for r in audit["reports"]}
        need(len(reports) == len(audit["reports"]) == 5 and reports["positive-control"]["findings"]
             and reports["positive-control"]["exit"] == 1 and "pr30-historical" in reports,
             "audit control differs")
        for scope in ("installed-current", "pep517-frontend", "locked-pipeline-build"):
            need(reports[scope]["exit"] == 0 and not reports[scope]["findings"]
                 and reports[scope]["packages"] > 0, "current audit not clean")
        matched = [r for r in verify["reports"] if r["python"] == version]
        need(len(matched) == 1 and matched[0] == {
            "python": version, "wheel": wheel_info, "members": 11303, "production": 193,
            "assets": 84, "record": "PASS", "audit_summary_sha256": audit_sha},
            "independent verification report differs")
        bundle = assets / ("nni-4.0.0-linux-x86_64-cpython-" + minor + ".zip")
        with zipfile.ZipFile(bundle, "x", compression=zipfile.ZIP_STORED) as z:
            z.write(wheel, WHEEL)
            z.write(receipt_file, "qualification.json")
            z.write(audit_file, "audit-summary.json")
            z.writestr("SHA256SUMS", wheel_sha + "  " + WHEEL + "\n")
            z.writestr("README.txt",
                "NNI 4.0.0, independent modernized fork 2103simon/nni.\n"
                "Use ordinary CPython " + minor + " on Ubuntu 24.04 x86_64.\n"
                "Tested exact interpreter: " + version + ".\n"
                "Extract, verify SHA256SUMS, install the wheel in a new venv.\n"
                "Local CPU HPO only. See release notes for limits.\n")
        with zipfile.ZipFile(bundle) as z:
            need(z.testzip() is None, "release bundle CRC failed")
            with z.open(WHEEL) as stream:
                need(hashlib.file_digest(stream, "sha256").hexdigest() == wheel_sha,
                     "bundled wheel differs")
        say("VERIFIED", minor, wheel_sha, bundle.name)
    files = sorted(assets.iterdir())
    sums = assets / "SHA256SUMS"
    sums.write_text("".join(digest(p) + "  " + p.name + "\n" for p in files))
    files.append(sums)
    expected = {p.name: (p.stat().st_size, digest(p)) for p in files}
    need(len(expected) == 7, "unexpected release asset set")
    notes = out / "RELEASE-NOTES.md"
    notes.write_text("""# NNI 4.0.0 — modernized fork

Independent release of [2103simon/nni](https://github.com/2103simon/nni), derived from Microsoft's NNI project. This is not an official Microsoft NNI release. No PyPI publication is made.

**Supported initial scope:** ordinary CPython 3.11–3.15, Ubuntu 24.04 Linux x86-64 (glibc 2.39 tested), local CPU hyperparameter optimization. Other platforms, Python versions, GPU/NAS/remote and optional integrations are not newly qualified.

## Highlights
- Modernized manager and WebUI, signed-qualified Node 24.24.0, removal of critical legacy HTTP dependency chain, locked npm-CLI-free release build and isolated PEP 517 wheel packaging.
- Installed GridSearch, Random and TPE lifecycle, intermediate/final metrics, failure and cancellation, checkpoint recovery/view and process cleanup on all five interpreter versions.
- Modern numerical API compatibility for GP and Metis acquisition; focused Evolution, RegularizedEvolution, Medianstop and Hyperband bracket tests.
- Python dependency security remediation: filelock 4.3.0, pip 26.2.2, setuptools 84.2.1 in the qualified environments.

## Installation
Download the ZIP for your Python minor version (3.11, 3.12, 3.13, 3.14 or 3.15). Do not use a different minor's bundle merely because the wheel filenames are identical. These are five separately qualified wheel byte sequences, not bitwise-identical builds. Verify the outer ZIP against the release SHA256SUMS, then extract it and verify its inner SHA256SUMS. For example, from a new directory with Python 3.14:

    unzip nni-4.0.0-linux-x86_64-cpython-3.14.zip -d nni-4.0.0
    cd nni-4.0.0
    sha256sum -c SHA256SUMS
    python3.14 -m venv .venv
    source .venv/bin/activate
    python -m pip install ./nni-4.0.0-py3-none-linux_x86_64.whl
    python -m pip check
    nnictl --help

Use a new environment; retain old experiment backups and load only trusted serialized data. The wheel is Linux x86_64, not manylinux. No native Windows/macOS or Linux arm64 claim. Fresh dependency resolution can differ from qualified environments. See [support](https://github.com/2103simon/nni/blob/v4.0.0/modernization/SUPPORT.md) and [local HPO quickstart](https://github.com/2103simon/nni/blob/v4.0.0/modernization/QUICKSTART.md). Candidate-era wording in those source documents is historical; this release notice records the actual approved publication.

## Qualification and provenance
[PR #32](https://github.com/2103simon/nni/pull/32) documents the exact accepted results: 12/12 CI jobs, all five actual 4.0.0 installed wheels and independent downloaded-byte/RECORD verification, 15 clean current Python audit scopes, zero candidate JS audit findings, and real Kubernetes API/local CONNECT tests. Each bundle contains its exact qualification and audit summary receipts. See the attached verification-summary.json and SHA256SUMS.

Release source commit: """ + SOURCE + """
CI checkout: """ + CI_CHECKOUT + """
Identical source tree: """ + TREE + """

[Manager and artifact CI](https://github.com/2103simon/nni/actions/runs/52979324958) · [Core CI](https://github.com/2103simon/nni/actions/runs/52979324979) · [Real API CI](https://github.com/2103simon/nni/actions/runs/52979324957).

Provenance receipts and tag are unsigned; Python inputs are not fully hash-locked. Advisory results are scoped snapshots, not universal security clearance. Actual controller-managed training, Azure Files, external identity providers, provisioned storage/NFS, registry pull and external proxy remain [tracked](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641) and unqualified for affected deployments. No security waiver or claim of full upstream feature compatibility.
""", encoding="utf-8")
    say("ASSETS READY", str(assets))
    # Finish all local validation before any remote mutation.
    check_remote()
    absent_release()
    disable_legacy()
    master = check_remote()
    if master != SOURCE:
        api("git/refs/heads/master", "--method", "PATCH", "-f", "sha=" + SOURCE, "-F", "force=false")
    need(ref("heads/master") == SOURCE, "master readback differs")
    say("MASTER PASS", SOURCE)
    absent_release()
    api("git/refs", "--method", "POST", "-f", "ref=refs/tags/" + TAG, "-f", "sha=" + SOURCE)
    need(ref("tags/" + TAG) == SOURCE, "tag readback differs")
    say("TAG PASS", TAG)
    # Use stable REST fields instead of newer gh release-create flags.
    created = api("releases", "--method", "POST", "-f", "tag_name=" + TAG,
                  "-f", "target_commitish=" + SOURCE,
                  "-f", "name=NNI 4.0.0 — modernized fork",
                  "-f", "body=" + notes.read_text(encoding="utf-8"),
                  "-F", "draft=true", "-F", "prerelease=false")
    need(created["tag_name"] == TAG and created["draft"] is True
         and not created["prerelease"] and not created["assets"], "new draft differs")
    need(ref("tags/" + TAG) == SOURCE, "tag changed during draft creation")
    gh("release", "upload", TAG, *map(str, files), "--repo", REPO,
       capture=False, timeout=1800)
    def release_snapshot(draft):
        found = matching_releases()
        need(len(found) == 1, "release lookup differs")
        r = found[0]
        need(r["tag_name"] == TAG and r["draft"] is draft and not r["prerelease"],
             "release state differs")
        actual = {a["name"]: a for a in r["assets"]}
        need(len(actual) == len(r["assets"]) and set(actual) == set(expected), "uploaded asset membership differs")
        for name, (size, sha) in expected.items():
            a = actual[name]
            need(a["size"] == size and a["state"] == "uploaded", "uploaded asset size/state differs: " + name)
            if a.get("digest"):
                need(a["digest"] == "sha256:" + sha, "uploaded asset digest differs: " + name)
        return r
    draft = release_snapshot(True)
    need(draft["id"] == created["id"], "draft ID changed during upload")
    if any(not a.get("digest") for a in draft["assets"]):
        copied = out / "uploaded-readback"
        copied.mkdir()
        gh("release", "download", TAG, "--repo", REPO, "--pattern", "*", "--dir", str(copied),
           capture=False, timeout=1800)
        need({p.name for p in copied.iterdir()} == set(expected), "readback membership differs")
        for name, (size, sha) in expected.items():
            p = copied / name
            need(p.stat().st_size == size and digest(p) == sha, "uploaded readback differs")
    need(ref("heads/master") == ref("tags/" + TAG) == SOURCE, "source boundary changed")
    say("DRAFT ASSET VERIFICATION PASS")
    # Explicitly publish the verified draft by ID, no modern gh edit flags.
    edited = api("releases/" + str(draft["id"]), "--method", "PATCH",
                 "-F", "draft=false", "-F", "prerelease=false", "-f", "make_latest=true")
    need(edited["id"] == draft["id"] and edited["draft"] is False,
         "publication response differs")
    published = release_snapshot(False)
    need(published["id"] == draft["id"], "release ID changed")
    report = {"status": "PUBLISHED", "repository": REPO, "tag": TAG, "source": SOURCE, "tree": TREE,
              "release_id": published["id"], "url": published["html_url"],
              "assets": {name: {"bytes": size, "sha256": sha} for name, (size, sha) in expected.items()}}
    (out / "publication-receipt.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    say("PUBLICATION PASS", published["html_url"])
    say("Receipt:", out / "publication-receipt.json")

if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        say("STOP:", str(error))
        say("Local files retained. If a tag or draft already exists, do not delete, overwrite or rerun blindly; review remote state first.")
        sys.exit(1)
