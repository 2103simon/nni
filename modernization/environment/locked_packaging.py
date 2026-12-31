"""Default locked Linux release entrypoint and local staging-integrity guard."""
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import subprocess
import sys

MARKER=".nni-locked-release-stage.json"
PREFIX="modernization/environment/"
POLICY=PREFIX+"locked-inputs/policy.json"

def need(ok,message):
    if not ok:
        raise RuntimeError(message)

def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def release_version(value):
    need(isinstance(value,str) and re.fullmatch(r"(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*))?",value),
         "locked release requires a stable two- or three-component numeric NNI_RELEASE")
    return value if value.count(".")==2 else value+".0"

def supported_host():
    need(sys.platform=="linux" and platform.machine()=="x86_64",
         "locked release supports Linux x86_64 only; no legacy toolchain fallback")
    need(os.getuid()!=0,"locked release must run without root privileges")

def launch(release):
    release_version(release)
    supported_host()
    repo=Path(__file__).resolve().parents[2]
    need(Path.cwd().resolve()==repo,"run setup.py from the source root")
    output=os.environ.get("NNI_LOCKED_OUTPUT")
    need(output and Path(output).is_absolute(),"set NNI_LOCKED_OUTPUT to a fresh absolute directory outside the checkout")
    target=Path(output)
    need(not target.exists() and not target.is_symlink() and not target.resolve().is_relative_to(repo),
         "locked output must be fresh and outside the checkout")
    need(not (repo/MARKER).exists() and not (repo/MARKER).is_symlink(),"stale locked stage receipt; clean first")
    env={"HOME":os.environ["HOME"],"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","GIT_OPTIONAL_LOCKS":"0"}
    status=subprocess.run(["/usr/bin/git","-C",str(repo),"status","--porcelain=v1","-z","--untracked-files=all"],
                          env=env,check=True,capture_output=True,timeout=60).stdout
    need(not status,"locked release requires a clean disposable Git checkout")
    subprocess.run(["/usr/bin/python3","-I","-B",str(repo/PREFIX/"locked_pipeline.py"),
                    "--release",release,"--repo",str(repo),"--output",str(target)],
                   cwd=repo,env=env,check=True,timeout=7200)
    require_stage(release,repo)

def fingerprint(stage):
    need(stage.is_dir() and not stage.is_symlink(),"locked stage missing")
    rows={}
    def visit(directory):
        for p in sorted(directory.iterdir()):
            rel=p.relative_to(stage).as_posix()
            if p.is_symlink():
                link=os.readlink(p)
                need(not Path(link).is_absolute() and p.resolve(strict=True).is_relative_to(stage.resolve()) and
                     p.resolve(strict=True).is_file(),"unsafe staged symlink: "+rel)
                rows[rel]=["link",link]
            elif p.is_dir():
                rows[rel]=["dir"]
                visit(p)
            elif p.is_file():
                rows[rel]=["file",digest(p),p.stat().st_mode&0o111]
            else:
                raise RuntimeError("unexpected staged entry: "+rel)
    visit(stage)
    need(rows,"empty locked stage")
    return {"entries":len(rows),"sha256":hashlib.sha256(json.dumps(rows,sort_keys=True).encode()).hexdigest()}

def stage_identity(repo,release):
    semver=release_version(release)
    stage=repo/"nni_node"
    need(stage.is_dir() and not stage.is_symlink(),"locked stage missing")
    policy_path=repo/POLICY
    policy=json.loads(policy_path.read_bytes())
    need(policy["scope"]=="locked-linux-x86_64-packaging","locked release policy differs")
    for path,h in policy["source_sha256"].items():
        need(digest(repo/path)==h,"locked source changed: "+path)
    for name,h in policy["input_sha256"].items():
        need(digest(repo/PREFIX/"locked-inputs"/name)==h,"locked input changed: "+name)
    need(digest(stage/"node")==policy["node_signature_qualification"]["binary_sha256"],"staged Node identity differs")
    manifest=json.loads((stage/"package.json").read_bytes())
    lock=json.loads((stage/"package-lock.json").read_bytes())
    need(manifest["version"]==lock["version"]==lock["packages"][""]["version"]==semver,"staged release version differs")
    return {"format":1,"release":release,"node_semver":semver,"policy_sha256":digest(policy_path),
            "platform":"linux_x86_64","stage":fingerprint(stage)}

def seal_stage(repo,release):
    supported_host()
    path=repo/MARKER
    need(not path.exists() and not path.is_symlink(),"stale locked stage receipt")
    identity=stage_identity(repo,release)
    # Local integrity receipt, not a signed attestation or release approval.
    with path.open("x",encoding="utf-8") as f:
        json.dump(identity,f,sort_keys=True,indent=2)
        f.write("\n")
    return identity

def require_stage(release,repo=None):
    supported_host()
    release_version(release)
    if repo is None:
        repo=Path(__file__).resolve().parents[2]
    need(Path.cwd().resolve()==repo.resolve(),"wheel packaging must run from source root")
    path=repo/MARKER
    need(path.is_file() and not path.is_symlink(),"locked stage receipt missing; run build_ts first")
    expected=json.loads(path.read_bytes())
    need(expected==stage_identity(repo,release),"locked stage receipt or staged bytes differ")
    return expected
