#!/usr/bin/env python3
"""Milestone 10 R2: recover transient acquisition failures and qualify default locked Linux packaging.
Disposable checkout, nonpublished candidate, test version 999.0.1; no legacy automatic npm fallback.
"""
import hashlib
import base64
import concurrent.futures
from urllib.parse import urlsplit
import tarfile
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import time
import sys
import urllib.request
import subprocess
import tempfile
import zipfile

os.umask(0o077)
ROOT = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
REPO = Path.home() / "code/nni"
PARENT = "f97c3c3281b007aee3eb00ee998a3f6233e49a32"
SIGNATURE_HEAD = "4e6977804ee4beb1669afb010b1711b2a941950d"
APP_HEAD = "217bb3c9d7189b153cecb346e8c92ebef8b11968"
ADOPTION_HEAD = "096b99f40c76f6faf3ddef81cef1cdbabce5b7d6"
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
    ("milestone5-r5-compatibility-publication-fmfxnvmx", "5d6a65f7c19016066891562fd1e94a32fde52b9556884d9c89a0313d49493376", 9),
    ("milestone6-toolchain-webui-preflight-4c90nx2p", "a07510951879364fc159bc2b1e80124a5dacd6036a2386382dba82dd8e01b3d9", 31),
    ("milestone6-security-candidates-zxf_gl94", "ef696abc3d1896bcf9c1576da4e98462d4bed607156f99fdb2664006bd7534d5", 105),
    ("milestone6-security-r3-x43j1g09", "62a48fc3b4a89ddd2bd5940393c8dbd4141a36e3e6df7cde9d04c6bc4ee5f9bc", 172),
    ("milestone6-webui-compatibility-r4-x6lvgnlz", "1d7bedd032cfc83377d6522dc0ce17a92e5ece90600f93ba75608c9a50fda9c7", 117),
    ("milestone6-webui-compatibility-r5-evpbz4lk", "8e2341ccf0e5894c47dc747b735cfacd27b72b451dc17b90ff6e4512f5990f80", 40),
    ("milestone6-webui-compatibility-r6-onn0bnn7", "0b268e4c6cbc12914b863ae8b03dd76068dc4c3758225246ccdd6a0a5af46f09", 108),
    ("milestone6-webui-compatibility-r6-j4y1wsmw", "f7479ceab73fa779897b2bc09c0d8855483d76d689b8967e5fec62604428c50f", 21),
    ("milestone6-webui-compatibility-r7-6ub0hevx", "155da4afb7272a078fd221413c762cdb9530c2bc09b3adf8900b98ed8a10c8c8", 70),
    ("milestone6-webui-compatibility-r8-5demrk7o", "4db35c2050b95b2553b27a511cda631189048dc5ca858d4654d5f4fa2ef93f7b", 97),
    ("milestone6-webui-html-security-r9-tfww73pd", "f05aed3a83894b52b98462163fa946c60f15553c9302b78c5092d899893a17e9", 62),
    ("milestone7-integrated-wheel-browser-gh52wc7f", "93b00d048fbb167c0ca46144ed1d72a7329913e2e8bfc7ce8aa77239185b46e5", 41),
    ("milestone7-integrated-wheel-browser-r2-jx9zqybp", "53e4fda57c95d883675c87cf850c6e66a00b9ad881679b1753fa7b3638473601", 90),
    ("milestone7-integrated-wheel-browser-r3-4yccpjx6", "8b588fe9e486b07b84304780eaef4267172db1df26a0b99d72fa716d7218f932", 103),
    ("milestone7-integrated-wheel-browser-r4-eaie1qet", "3a6d02acbdf58a0879e7ec0f02346d20fec2729e23255b71716b93845b283ccf", 31),
    ("milestone8-browser-toolchain-r2-k1bcu5zt", "5c3426fe12cfa9ae42d6ecd00eb7cd699969d4836533486cc0bb74f308d126a6", 66),
    ("milestone8-locked-installer-r3-rfp3q6m5", "c0cf565fce7d8133ea3476b4147a93a31625831dde189ef56694998153d85d34", 43),
    ("milestone8-locked-installer-r4-8jza4arq", "4be69b24b82988a4055973b6d7004a3eab517ba2342ce2bc91e88eb466e48878", 26),
    ("milestone8-locked-installer-r5-nhwom_zi", "d1a0ba42449f8b2ead53d99fb594fe7ed3aa5f462fbeaa06b7879c7afe4b8c73", 52),
    ("milestone8-locked-installer-r6-iwvzchpt", "5a54a119905c9633070350dc55c9f43300753e9a35cf0b211ade2249e14865bf", 56),
    ("milestone8-locked-installer-r7-56hxlr9b", "5dfb1f3352f562c64b824958f35596aee203157eddbd793280b43101346b41bc", 71),
    ("milestone8-release-packaging-r8-ndvq6p3q", "f1b3730c96124c62c5ccb6a1a14ec3ce073af2695758e82e28bd0d6e92aa91ea", 29),
    ("milestone8-release-packaging-r9-ztquzz1h", "577c0ffe0cc5e87bf6af7afbf345b2a37bdc1ca32e5bd77b50147acdd77301a3", 64),
    ("milestone8-release-packaging-r10-5wu01il0", "c24f371a8f3eb75f027b42415c064b43c56570e4ab4ec8574d55fb1843f70a02", 33),
    ("milestone8-release-packaging-r11-4lh1qq64", "80b66f08a01f2a02b8a9d252040042bcb1e2421813b8e37f90264e2d7c3898da", 43),
    ("milestone8-release-packaging-r12-vas_gzjd", "a67ecba0bfa2d85454569b641e908af8d25aeef22eaa462095c94e33031855f5", 45),
    ("milestone8-release-packaging-r13-677tatgb", "f595f093f5802f618f696fedc1096334700204b799988ed12523e6d1e555f9ee", 92),
    ("milestone8-release-packaging-r14-v_to2uzn", "604390dbb17be84163f003c6ace4c93a410836d4002cf5f3f869d7b631da61db", 107),
    ("milestone9-application-publication-qq9tnnmi", "146a5d069d53f741415561c58761bf13809aef5849a5492a860131cb552b527f", 28),
    ("milestone9-wsl-browser-u0i85kuz", "946dc3d12bbd27c81e86fa475735041f063b75151e030fe57bc86f3f7b8a2abf", 25),
    ("milestone9-toolchain-qualification-5eqm52my", "24c5c578cac8104e7e65a701b23874752458f7a30056e21866b2cae8677a2326", 61),
    ("milestone9-toolchain-qualification-r2-_d0cnce_", "920dbf7539afed67e06959737f2251fca56d9c98f3307e6397190fc557adbc7c", 64),
    ("milestone9-integrated-toolchain-r3-2_pwkh_7", "5c93771a217aef517530ba95f967e104523907d7fccd7b134d297f6d87aa0759", 85),
    ("milestone9-ci-adoption-r4-gt9dqjx7", "a3d4cf1da42d7819d3072c731e85e3da991727ac7117da50886bcfe1c11c617e", 60),
    ("milestone9-signed-node-r5-f6fub_m6", "0fa693e7bbf1f9d7efdc083426d7c47344d6f1869078a1b3efc7ec2d157419f5", 95),
    ("milestone10-production-packaging-r1-4r3i97p4", "32dc2af71aca1acca61c2d73dd552f5dfc9fb0d7b4a1738af8fa844f3229d1aa", 72),
)
HOOKS = {"node_modules/cpu-features": "0.0.4", "node_modules/ssh2": "1.11.0"}
DRIFT = {"node_modules/debug", "node_modules/escalade", "node_modules/ms", "node_modules/send/node_modules/ms"}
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


ARCHIVE = "node-v24.23.0-linux-x64.tar.xz"
ARCHIVE_SHA = "2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369"
SOURCE_PINS = {
    "modernization/environment/node_toolchain.py": "a1dfa0ccb8b77318ea09b21eddf3fecf43b68c3a",
    "setup_ts.py": "91f9797bec15e63857fb8d7158b153501866a650",
    "setup.py": "2e53815abfaac08bc821365281c9b009195b4d8e",
    "dependencies/setup.txt": "83d27df4e575012da3eaa7bb7438cebb8b1190ee",
    "ts/webui/package.json": "7dc6d2c3f25f40cd59c716a99a04e78de7789093",
    "ts/webui/package-lock.json": "335c8351b4c8996883ee23db9a6c728c57b544e6",
}
need(ROOT.is_dir() and not ROOT.is_symlink(), "missing diagnostics root")
RUN = Path(tempfile.mkdtemp(prefix="milestone10-production-packaging-r2-", dir=ROOT))
SCRATCH = RUN / "scratch"
SCRATCH.mkdir()
E = RUN / "evidence"
E.mkdir()
(RUN / "driver.py").write_bytes(Path(__file__).read_bytes())
RESULT = {"head": PARENT, "status": "INCOMPLETE", "publication": "NOT_AUTHORIZED",
          "new_runtime_outcomes": 0, "commands": [], "stages": {}, "errors": []}
before = None
hist = None
oom_before = oom()
print("Evidence directory:", RUN, flush=True)
RETAINED = ROOT / "retained-artifacts" / "sha256"
retained_receipts = []
reference_files = {}
keep_scratch = os.environ.get("NNI_KEEP_SCRATCH") == "1"
free_before = shutil.disk_usage(ROOT).free

def write(name, value):
    (E / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

def reference(path, expected):
    need(path.is_file() and not path.is_symlink() and digest(path)==expected,"reference artifact differs")
    reference_files[path]=expected
    return path

def retain_archive(path, expected, kind, trust):
    # Only verified compressed archive bytes enter the shared store. Never
    # retain extracted executables, cache indexes, credentials or profiles.
    need(path.is_file() and not path.is_symlink() and path.is_relative_to(SCRATCH) and
         re.fullmatch(r"[a-f0-9]{64}",expected) and digest(path)==expected,"candidate archive differs")
    for directory in (ROOT/"retained-artifacts",RETAINED,RETAINED/expected):
        directory.mkdir(exist_ok=True)
        need(directory.is_dir() and not directory.is_symlink(),"unsafe retention directory")
    destination=RETAINED/expected/path.name
    if destination.exists() or destination.is_symlink():
        need(destination.is_file() and not destination.is_symlink() and digest(destination)==expected,"existing retained bytes differ")
        path.unlink()
    else:
        # Same filesystem; atomic move, not another full-size copy.
        path.rename(destination)
    need(digest(destination)==expected,"retained archive differs")
    receipt={"kind":kind,"trust":trust,"path":destination.relative_to(ROOT).as_posix(),
             "sha256":expected,"bytes":destination.stat().st_size,"candidate_executed":False}
    retained_receipts.append(receipt)
    return destination

def command(label, args, cwd, env, seconds=900, accepted=(0,)):
    out, err = E / (label + ".stdout"), E / (label + ".stderr")
    need(not out.exists() and not err.exists(), "duplicate command label")
    print("RUN", label, flush=True)
    with out.open("xb") as o, err.open("xb") as e:
        p = subprocess.Popen([str(x) for x in args], cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                             stdout=o, stderr=e, start_new_session=True)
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

def load(p):
    return json.loads(p.read_bytes())

def attempt(label, body):
    try:
        RESULT["stages"][label] = body()
    except Exception as exc:
        RESULT["stages"][label] = {"status": "BLOCKED", "error": str(exc)}
        print("BLOCKED", label, str(exc), flush=True)



PACKAGING_HELPER = "\"\"\"Default locked Linux release entrypoint and local staging-integrity guard.\"\"\"\nimport hashlib\nimport json\nimport os\nfrom pathlib import Path\nimport platform\nimport re\nimport subprocess\nimport sys\n\nMARKER=\".nni-locked-release-stage.json\"\nPREFIX=\"modernization/environment/\"\nPOLICY=PREFIX+\"locked-inputs/policy.json\"\n\ndef need(ok,message):\n    if not ok:\n        raise RuntimeError(message)\n\ndef digest(path):\n    with path.open(\"rb\") as f:\n        return hashlib.file_digest(f,\"sha256\").hexdigest()\n\ndef release_version(value):\n    need(isinstance(value,str) and re.fullmatch(r\"(?:0|[1-9]\\d*)\\.(?:0|[1-9]\\d*)(?:\\.(?:0|[1-9]\\d*))?\",value),\n         \"locked release requires a stable two- or three-component numeric NNI_RELEASE\")\n    return value if value.count(\".\")==2 else value+\".0\"\n\ndef supported_host():\n    need(sys.platform==\"linux\" and platform.machine()==\"x86_64\",\n         \"locked release supports Linux x86_64 only; no legacy toolchain fallback\")\n    need(os.getuid()!=0,\"locked release must run without root privileges\")\n\ndef launch(release):\n    release_version(release)\n    supported_host()\n    repo=Path(__file__).resolve().parents[2]\n    need(Path.cwd().resolve()==repo,\"run setup.py from the source root\")\n    output=os.environ.get(\"NNI_LOCKED_OUTPUT\")\n    need(output and Path(output).is_absolute(),\"set NNI_LOCKED_OUTPUT to a fresh absolute directory outside the checkout\")\n    target=Path(output)\n    need(not target.exists() and not target.is_symlink() and not target.resolve().is_relative_to(repo),\n         \"locked output must be fresh and outside the checkout\")\n    need(not (repo/MARKER).exists() and not (repo/MARKER).is_symlink(),\"stale locked stage receipt; clean first\")\n    env={\"HOME\":os.environ[\"HOME\"],\"PATH\":\"/usr/bin:/bin\",\"LANG\":\"C.UTF-8\",\"LC_ALL\":\"C.UTF-8\",\n         \"PYTHONDONTWRITEBYTECODE\":\"1\",\"GIT_OPTIONAL_LOCKS\":\"0\"}\n    status=subprocess.run([\"/usr/bin/git\",\"-C\",str(repo),\"status\",\"--porcelain=v1\",\"-z\",\"--untracked-files=all\"],\n                          env=env,check=True,capture_output=True,timeout=60).stdout\n    need(not status,\"locked release requires a clean disposable Git checkout\")\n    subprocess.run([\"/usr/bin/python3\",\"-I\",\"-B\",str(repo/PREFIX/\"locked_pipeline.py\"),\n                    \"--release\",release,\"--repo\",str(repo),\"--output\",str(target)],\n                   cwd=repo,env=env,check=True,timeout=7200)\n    require_stage(release,repo)\n\ndef fingerprint(stage):\n    need(stage.is_dir() and not stage.is_symlink(),\"locked stage missing\")\n    rows={}\n    def visit(directory):\n        for p in sorted(directory.iterdir()):\n            rel=p.relative_to(stage).as_posix()\n            if p.is_symlink():\n                link=os.readlink(p)\n                need(not Path(link).is_absolute() and p.resolve(strict=True).is_relative_to(stage.resolve()) and\n                     p.resolve(strict=True).is_file(),\"unsafe staged symlink: \"+rel)\n                rows[rel]=[\"link\",link]\n            elif p.is_dir():\n                rows[rel]=[\"dir\"]\n                visit(p)\n            elif p.is_file():\n                rows[rel]=[\"file\",digest(p),p.stat().st_mode&0o111]\n            else:\n                raise RuntimeError(\"unexpected staged entry: \"+rel)\n    visit(stage)\n    need(rows,\"empty locked stage\")\n    return {\"entries\":len(rows),\"sha256\":hashlib.sha256(json.dumps(rows,sort_keys=True).encode()).hexdigest()}\n\ndef stage_identity(repo,release):\n    semver=release_version(release)\n    stage=repo/\"nni_node\"\n    need(stage.is_dir() and not stage.is_symlink(),\"locked stage missing\")\n    policy_path=repo/POLICY\n    policy=json.loads(policy_path.read_bytes())\n    need(policy[\"scope\"]==\"locked-linux-x86_64-packaging\",\"locked release policy differs\")\n    for path,h in policy[\"source_sha256\"].items():\n        need(digest(repo/path)==h,\"locked source changed: \"+path)\n    for name,h in policy[\"input_sha256\"].items():\n        need(digest(repo/PREFIX/\"locked-inputs\"/name)==h,\"locked input changed: \"+name)\n    need(digest(stage/\"node\")==policy[\"node_signature_qualification\"][\"binary_sha256\"],\"staged Node identity differs\")\n    manifest=json.loads((stage/\"package.json\").read_bytes())\n    lock=json.loads((stage/\"package-lock.json\").read_bytes())\n    need(manifest[\"version\"]==lock[\"version\"]==lock[\"packages\"][\"\"][\"version\"]==semver,\"staged release version differs\")\n    return {\"format\":1,\"release\":release,\"node_semver\":semver,\"policy_sha256\":digest(policy_path),\n            \"platform\":\"linux_x86_64\",\"stage\":fingerprint(stage)}\n\ndef seal_stage(repo,release):\n    supported_host()\n    path=repo/MARKER\n    need(not path.exists() and not path.is_symlink(),\"stale locked stage receipt\")\n    identity=stage_identity(repo,release)\n    # Local integrity receipt, not a signed attestation or release approval.\n    with path.open(\"x\",encoding=\"utf-8\") as f:\n        json.dump(identity,f,sort_keys=True,indent=2)\n        f.write(\"\\n\")\n    return identity\n\ndef require_stage(release,repo=None):\n    supported_host()\n    release_version(release)\n    if repo is None:\n        repo=Path(__file__).resolve().parents[2]\n    need(Path.cwd().resolve()==repo.resolve(),\"wheel packaging must run from source root\")\n    path=repo/MARKER\n    need(path.is_file() and not path.is_symlink(),\"locked stage receipt missing; run build_ts first\")\n    expected=json.loads(path.read_bytes())\n    need(expected==stage_identity(repo,release),\"locked stage receipt or staged bytes differ\")\n    return expected\n"
PACKAGING_DOC = "# Locked Linux release packaging — qualification candidate\n\nThe previously validated independent installer, direct Arborist audit backend and\nsignature-qualified Node 24.24.0 are used for the default Linux x86_64 release\nbuild. This proposal does not authorize distribution of wheels. Until reviewed\nand accepted, execute it only in disposable qualification checkouts.\n\nRequirements: rootless Linux x86_64 with glibc >= 2.28, kernel >= 4.18, Python\n3.11+, bubblewrap, GCC/G++, Python venv and access to the public npm registry,\nnodejs.org and Python package index. The pinned Node archive is reacquired by\nSHA-256 after prior signature qualification. Build Python dependencies are\nversion-pinned by the pipeline, not a fully hash-locked Python supply chain.\n\nFor a clean disposable Git checkout and a suitably prepared Python packaging\nenvironment (setuptools/wheel/requests), the default release command is:\n\n    NNI_RELEASE=999.0.1 NNI_LOCKED_OUTPUT=/absolute/fresh/output python setup.py build_ts\n    NNI_RELEASE=999.0.1 python setup.py bdist_wheel\n\nThe first command launches the source-controlled pipeline and verifies the exact\naudited application trees and native/WebUI build in a rootless network-isolated\nsandbox. NNI_LOCKED_OUTPUT must be fresh and outside the checkout; keep its\nevidence. The second requires a matching local staged-tree integrity receipt,\nrejects skip-build and non-linux_x86_64 tags, and defaults to linux_x86_64\n(not a manylinux compatibility claim). Stable numeric two-/three-component\nrelease versions only; two-component versions are normalized for Node metadata.\nThis receipt detects accidental stale or altered staging, not malicious forgery\nor a complete signed source/build attestation.\n\nAutomatic TypeScript development builds and unsupported-platform release builds\nare intentionally rejected by this candidate, including GLOBAL_TOOLCHAIN legacy\nfallback. Python-only develop --skip-ts remains available; it is not a validated\nTypeScript development workflow. Existing low-level legacy helpers remain in\nsource but are not reached by the supported build dispatch. Re-enable any\nunsupported build route only after separate compatibility and security review.\nDo not infer Windows/macOS/Linux arm64 or old glibc compatibility from this test.\n\nExisting manager CI still uses --qualification and the test version 999.0.0.\nThe pipeline's application/cache/source pins remain exact. Use setup.py clean\nto remove generated staging and the local receipt; the external evidence/output\ndirectory is deliberately not deleted. No live Kubernetes/provider coverage,\nrelease publication or security waiver is implied.\n"

TEST_VERSION="999.0.1"
try:
    hist=historical()
    write("historical-before.json",hist)
    before=snapshot()
    write("repository-before.json",before)
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"signed CI parent unavailable")
    need(git("status","--porcelain=v1","-z","--untracked-files=all")==b"","local checkout is not clean")
    r1=ROOT/PRIOR[-1][0]
    failure=load(safe(r1,"evidence/summary.json"))
    child=load(safe(r1,"evidence/cold-release/summary.json"))
    need(blob(safe(r1,"driver.py").read_bytes())=="a444a0084a7087804c09944f624117de119e8f6d" and
         failure["head"]==PARENT and failure["status"]=="INCOMPLETE" and failure["preservation"]=="PASS" and
         failure["errors"]==["default release build failed (exit 1)"] and
         child["errors"]==["<urlopen error [Errno -3] Temporary failure in name resolution>"],
         "R1 failure receipt differs")
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit"):
        need(child["stages"][label]["status"]=="PASS","R1 completed stage differs")
    need(child["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6 and "cold-cache" not in child["stages"],
         "R1 acquisition boundary differs")
    for cmd in child["commands"]:
        need(cmd["exit"]==0 and all(digest(safe(r1,"evidence/cold-release/"+cmd["label"]+"."+st))==cmd[st+"_sha256"]
            for st in ("stdout","stderr")),"R1 child receipt differs")
    write("r1-failure-review.json",{"origin":r1.name,"error":child["errors"][0],
          "accepted_partial_stages":list(child["stages"]),"new_execution_credit":False})
    raw=ROOT/PRIOR[-2][0]
    prev=load(safe(raw,"evidence/summary.json"))
    need(blob(safe(raw,"driver.py").read_bytes())=="1a993d4a306f4c501cf58cbae07accbfe9f7808f" and
         prev["head"]==SIGNATURE_HEAD and prev["status"]=="COLLECTED_NOT_ACCEPTED" and prev["preservation"]=="PASS" and
         not prev["errors"],"R5 disposition differs")
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","locked-build-ts","new-wheel-verified",
                  "wheel-build-install","installed-runtime","signed-node-ci-pin-proposal"):
        need(prev["stages"][label]["status"]=="PASS","R5 stage differs: "+label)
    signed=prev["stages"]["node24-release-metadata"]
    need(signed["checksum_signature_verified"] and signed["archive_verified"] and signed["latest"]["version"]=="v24.24.0" and
         signed["archive_sha256"]=="e18f625c59096773a08eabc889e41a9b44a265478ca3ad36441b66f8216dde17","R5 signature receipt differs")
    reference(safe(ROOT,signed["retained_archive"]),signed["archive_sha256"])
    oldwheel=load(safe(raw,"evidence/release-wheel-identity.json"))
    need(oldwheel["sha256"]=="3591ef73a4ca02c66dccc3dd65b3ebcaeca6c6524676f46d328223025fe48a7d","R5 wheel receipt differs")
    reference(safe(ROOT,oldwheel["retained_archive"]),oldwheel["sha256"])
    pins=load(safe(raw,"evidence/signed-node-ci-pin-proposal.json"))
    need(pins["parent"]==SIGNATURE_HEAD and len(pins["paths"])==4 and git("rev-parse",PARENT+"^").decode().strip()==SIGNATURE_HEAD,
         "R5 publication boundary differs")
    need(set(git("diff","--name-only",SIGNATURE_HEAD,PARENT).decode().splitlines())==set(pins["paths"]),"signed CI publication scope differs")
    for path,row in pins["paths"].items():
        data=git("show",PARENT+":"+path)
        need(sha(data)==row["sha256"] and blob(data)==row["after_blob"] and
             data==safe(raw,"evidence/proposed-source/"+path).read_bytes(),"published R5 source differs: "+path)
    write("accepted-ci-boundary.json",{"head":PARENT,"manager_run":52939797182,"core_run":52939797213,
          "manager_jobs":[163902878929,163902879223],"prior_remote_review":"PASS","new_ci_execution_credit":False})
    runner=SCRATCH/"runner"
    runner.mkdir()
    installed=runner/"installed-python"
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8","PYTHONDONTWRITEBYTECODE":"1",
         "PIP_CONFIG_FILE":"/dev/null","PIP_NO_INDEX":"1","PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    prior=ROOT/"milestone7-integrated-wheel-browser-r3-4yccpjx6"
    wheelhouse=prior/"scratch/runner/python-wheelhouse"
    receipt=load(safe(prior,"evidence/python-wheelhouse-inventory.json"))
    need({x["name"] for x in receipt}=={q.name for q in wheelhouse.iterdir()},"Python wheelhouse membership differs")
    for x in receipt:
        q=reference(safe(prior,"scratch/runner/python-wheelhouse/"+x["name"]),x["sha256"])
        need(q.stat().st_size==x["bytes"],"Python wheelhouse size differs")
    need(shutil.disk_usage(ROOT).free>=7*1024**3,"less than 7 GiB free before qualification")
    prefix="modernization/environment/"
    pipelinepath=prefix+"locked_pipeline.py"
    helperpath=prefix+"locked_release.py"
    packagingpath=prefix+"locked_packaging.py"
    policypath=prefix+"locked-inputs/policy.json"
    files={}
    def src(path):
        return git("show",PARENT+":"+path).decode()
    def replace(text,old,new):
        need(text.count(old)==1,"source context differs: "+old[:100])
        return text.replace(old,new)
    # Preserve the CI qualification mode, add an actual release-mode
    # entrypoint, and make unsupported automatic build paths fail closed.
    setup=src("setup_ts.py")
    a=setup.index("    if os.environ.get('NNI_LOCKED_RELEASE') == '1':")
    b=setup.index("\ndef clean():",a)
    setup=setup[:a]+'''    if os.environ.get('NNI_LOCKED_RELEASE') == '1':
        from modernization.environment.locked_release import build as locked_build
        return locked_build(release)
    from modernization.environment.locked_packaging import launch
    if not release:
        raise RuntimeError("automatic TypeScript development build is not qualified; no legacy npm fallback")
    return launch(release)

'''+setup[b:]
    setup=replace(setup,"    shutil.rmtree('toolchain', ignore_errors=True)\n","    shutil.rmtree('toolchain', ignore_errors=True)\n    shutil.rmtree('.locked-production', ignore_errors=True)\n    Path('.nni-locked-release-stage.json').unlink(missing_ok=True)\n")
    setup=replace(setup,"You can set environment \x60GLOBAL_TOOLCHAIN=1\x60 to use global node and npm, if you know what you are doing.",
        "Automatic legacy Node/npm fallback is disabled; see modernization/environment/LOCKED-TOOLCHAIN.md.")
    files["setup_ts.py"]=setup.encode()
    py=src("setup.py")
    # Use the wheel command only for an actual wheel invocation so ordinary
    # metadata/core test imports do not introduce a new wheel dependency.
    py=replace(py,"def _setup():\n    setuptools.setup(","""def _setup():
    wheel_commands = {}
    if 'bdist_wheel' in sys.argv:
        try:
            from setuptools.command.bdist_wheel import bdist_wheel
        except ImportError:
            from wheel.bdist_wheel import bdist_wheel
        from modernization.environment.locked_packaging import require_stage

        class LockedWheel(bdist_wheel):
            def finalize_options(self):
                if self.plat_name not in (None, 'linux_x86_64'):
                    raise RuntimeError('locked wheel requires linux_x86_64; no manylinux or other platform claim')
                self.plat_name = 'linux_x86_64'
                super().finalize_options()

            def run(self):
                if self.skip_build:
                    raise RuntimeError('locked wheel does not support skip-build')
                require_stage(release)
                if self.get_tag() != ('py3', 'none', 'linux_x86_64'):
                    raise RuntimeError('unexpected locked wheel tag')
                super().run()

        wheel_commands['bdist_wheel'] = LockedWheel
    setuptools.setup(""")
    py=replace(py,"            'develop': Develop,\n","            'develop': Develop,\n            **wheel_commands,\n")
    py=replace(py,"        open('nni/version.py', 'w').write(f\"__version__ = '{release}'\")","        from modernization.environment.locked_packaging import require_stage\n        require_stage(release)\n        open('nni/version.py', 'w').write(f\"__version__ = '{release}'\")")
    a=py.index("## Release ##\n")
    b=py.index('"""',a)
    py=py[:a]+"""## Release ##

For the supported Linux x86_64 locked release workflow, use a clean
disposable Git checkout, a prepared Python packaging environment, and:

  $ NNI_RELEASE=999.0.1 NNI_LOCKED_OUTPUT=/absolute/fresh/output python setup.py build_ts
  $ NNI_RELEASE=999.0.1 python setup.py bdist_wheel

999.0.1 is a test version, not release authorization. No manylinux or
unsupported-platform compatibility is claimed. See
modernization/environment/LOCKED-TOOLCHAIN.md for prerequisites and policy.

"""+py[b:]
    # The existing CI build_ts qualification mode remains available.
    files["setup.py"]=py.encode()
    helper=src(helperpath)
    helper=replace(helper,'    need(release=="999.0.0" and sys.platform=="linux" and platform.machine()=="x86_64" and Path.cwd()==ROOT,"prototype only supports confined Linux x86_64 test release")',
        '    from modernization.environment.locked_packaging import release_version, supported_host\n    supported_host()\n    semver=release_version(release)\n    need(Path.cwd()==ROOT,"locked release requires confined source root")')
    helper=replace(helper,'    need(digest(NODE)==policy["node_sha256"],"Node identity differs")','    need(policy["release"]==release,"confined release version differs")\n    need(digest(NODE)==policy["node_sha256"],"Node identity differs")')
    helper=replace(helper,'    manifest["version"]=release\n    lock["version"]=release\n    lock["packages"][""]["version"]=release','    manifest["version"]=semver\n    lock["version"]=semver\n    lock["packages"][""]["version"]=semver')
    files[helperpath]=helper.encode()
    pipeline=src(pipelinepath)
    pipeline=replace(pipeline,"import concurrent.futures\n","import concurrent.futures\nimport errno\nimport http.client\nimport socket\nimport threading\nimport urllib.error\n")
    pipeline=replace(pipeline,"try:\n    policy=load(INPUTS/\"policy.json\")","acquisition_events=[]\nacquisition_lock=threading.Lock()\n\ntry:\n    policy=load(INPUTS/\"policy.json\")")
    pipeline=replace(pipeline,"    def acquire(url,expected,algorithm,dst,limit):\n        dst.parent.mkdir(parents=True,exist_ok=True)\n        for i in range(3):\n            try:\n                raw=fetch(url,limit)\n                need(hashlib.new(algorithm,raw).hexdigest()==expected,\"download digest differs: \"+url)\n                with dst.open(\"xb\") as f:\n                    f.write(raw)\n                return dst\n            except Exception:\n                if i==2:\n                    raise\n                time.sleep(i+1)\n","    def is_transient(exc):\n        if isinstance(exc,urllib.error.HTTPError):\n            return exc.code in (408,429,500,502,503,504)\n        reason=exc.reason if isinstance(exc,urllib.error.URLError) else exc\n        if isinstance(reason,socket.gaierror):\n            return reason.errno==socket.EAI_AGAIN\n        if isinstance(reason,(TimeoutError,ConnectionError,http.client.IncompleteRead)):\n            return True\n        return isinstance(reason,OSError) and reason.errno in (\n            errno.ETIMEDOUT,errno.ECONNRESET,errno.ECONNABORTED,errno.EPIPE,\n            errno.ECONNREFUSED,errno.EHOSTUNREACH,errno.ENETUNREACH)\n    def acquire(url,expected,algorithm,dst,limit):\n        dst.parent.mkdir(parents=True,exist_ok=True)\n        for i in range(6):\n            try:\n                raw=fetch(url,limit)\n            except Exception as exc:\n                retry=is_transient(exc) and i<5\n                delay=min(2**(i+1),32)+int(expected[:2],16)/255 if retry else 0\n                event={\"url\":url,\"attempt\":i+1,\"error_type\":type(exc).__name__,\n                       \"error\":str(exc),\"retry\":retry,\"delay_seconds\":delay}\n                with acquisition_lock:\n                    acquisition_events.append(event)\n                if not retry:\n                    raise RuntimeError(\"acquisition failed: \"+url+\" (attempt \"+str(i+1)+\"): \"+str(exc)) from exc\n                time.sleep(delay)\n                continue\n            # Integrity and local write failures are terminal, not network retries.\n            need(hashlib.new(algorithm,raw).hexdigest()==expected,\"download digest differs: \"+url)\n            with dst.open(\"xb\") as f:\n                f.write(raw)\n            return dst\n")
    pipeline=replace(pipeline,"max_workers=8","max_workers=6")
    pipeline=replace(pipeline,"max_workers=12","max_workers=6")
    pipeline=replace(pipeline,"            for future in concurrent.futures.as_completed(jobs):\n                archives[jobs[future]]=future.result()","            try:\n                for future in concurrent.futures.as_completed(jobs):\n                    archives[jobs[future]]=future.result()\n            except BaseException:\n                for future in jobs:\n                    future.cancel()\n                raise")
    pipeline=replace(pipeline,"        for future in concurrent.futures.as_completed(jobs):\n            rel=jobs[future]\n            q=future.result()\n            verified[rel]={\"algorithm\":\"sha512\",\"digest\":requests[rel][0],\"bytes\":q.stat().st_size}","        try:\n            for future in concurrent.futures.as_completed(jobs):\n                rel=jobs[future]\n                q=future.result()\n                verified[rel]={\"algorithm\":\"sha512\",\"digest\":requests[rel][0],\"bytes\":q.stat().st_size}\n        except BaseException:\n            for future in jobs:\n                future.cancel()\n            raise")
    pipeline=replace(pipeline,"finally:\n    write(\"summary.json\",RESULT)","finally:\n    write(\"acquisition-recovery.json\",{\"max_attempts\":6,\"workers\":6,\"events\":acquisition_events})\n    write(\"summary.json\",RESULT)")
    pipeline=replace(pipeline,'parser.add_argument("--qualification",action="store_true",required=True)',
        'mode=parser.add_mutually_exclusive_group(required=True)\nmode.add_argument("--qualification",action="store_true")\nmode.add_argument("--release")')
    pipeline=replace(pipeline,'    policy=load(INPUTS/"policy.json")\n    need(policy["scope"]=="qualification-only-linux-x86_64","invalid policy")',
        '    import runpy\n    packaging=runpy.run_path(str(REPO/"modernization/environment/locked_packaging.py"))\n    release="999.0.0" if args.qualification else args.release\n    packaging["release_version"](release)\n    packaging["supported_host"]()\n    need(args.qualification or not args.prepare_only,"release mode cannot skip build")\n    policy=load(INPUTS/"policy.json")\n    need(policy["scope"]=="locked-linux-x86_64-packaging","invalid policy")')
    pipeline=replace(pipeline,'"--setenv","NNI_RELEASE","999.0.0","--setenv","NNI_LOCKED_RELEASE","1",',
        '"--setenv","NNI_RELEASE",release,"--setenv","NNI_LOCKED_RELEASE","1",')
    pipeline=replace(pipeline,'"webui":{n:sha(v) for n,v in web.items()},"node_sha256":digest(node)}))',
        '"webui":{n:sha(v) for n,v in web.items()},"node_sha256":digest(node),"release":release}))')
    pipeline=replace(pipeline,'        RESULT["stages"]["locked-release"]=release_packaging()\n    RESULT["status"]="PASS"',
        '        RESULT["stages"]["locked-release"]=release_packaging()\n        if not args.qualification:\n            identity=packaging["seal_stage"](REPO,release)\n            write("locked-stage-receipt.json",identity)\n            RESULT["stages"]["locked-stage-sealed"]={"status":"PASS",**identity}\n    RESULT["status"]="PASS"')
    files[pipelinepath]=pipeline.encode()
    files[packagingpath]=PACKAGING_HELPER.encode()
    files[prefix+"LOCKED-TOOLCHAIN.md"]=PACKAGING_DOC.encode()
    policy=json.loads(git("show",PARENT+":"+policypath))
    need(policy["node_signature_qualification"]["binary_sha256"]=="33a44002e9325102d5c6b62ded489d780fa5de598991538bc3c83187718ce48f","signed Node policy differs")
    policy["scope"]="locked-linux-x86_64-packaging"
    for path in ("setup.py","setup_ts.py",helperpath,pipelinepath,packagingpath):
        policy["source_sha256"][path]=sha(files[path])
    files[policypath]=(json.dumps(policy,sort_keys=True,indent=2)+"\n").encode()
    need(len(files)==7,"proposal scope differs")
    for path,data in files.items():
        prior_data=safe(r1,"evidence/proposed-source/"+path).read_bytes()
        if path not in (pipelinepath,policypath):
            need(data==prior_data,"R1 unrelated source changed: "+path)
    prior_policy=json.loads(safe(r1,"evidence/proposed-source/"+policypath).read_bytes())
    prior_policy["source_sha256"][pipelinepath]=policy["source_sha256"][pipelinepath]
    need(prior_policy==policy,"R1 policy changed beyond pipeline identity")
    identities={}
    index=SCRATCH/"private.index"
    private=dict(ENV,GIT_INDEX_FILE=str(index))
    git("read-tree",PARENT,env=private)
    for path,data in sorted(files.items()):
        q=E/"proposed-source"/path
        q.parent.mkdir(parents=True,exist_ok=True)
        q.write_bytes(data)
        if path.endswith(".py"):
            compile(data,path,"exec")
        elif path.endswith(".json"):
            json.loads(data)
        existing=git("ls-tree",PARENT,"--",path).decode().strip()
        before_oid=existing.split()[2] if existing else None
        mode=existing.split()[0] if existing else "100644"
        need(mode in ("100644","100755"),"unexpected source mode")
        oid=git("hash-object","-w","--stdin",data=data).decode().strip()
        need(oid==blob(data),"candidate blob differs")
        git("update-index","--add","--cacheinfo",mode+","+oid+","+path,env=private)
        identities[path]={"before_blob":before_oid,"after_blob":oid,"sha256":sha(data),"bytes":len(data),"mode":mode}
    tree=git("write-tree",env=private).decode().strip()
    need(set(git("diff","--name-only",PARENT,tree).decode().splitlines())==set(files),"staged paths differ")
    for path,data in files.items():
        need(git("show",tree+":"+path)==data,"candidate tree readback differs")
    commit=git("commit-tree",tree,"-p",PARENT,"-m","packaging: qualify default locked Linux release build and stage guard").decode().strip()
    need(git("rev-parse",commit+"^").decode().strip()==PARENT,"candidate parent differs")
    write("candidate-identities.json",identities)
    RESULT.update(candidate=commit,tree=tree,publication="NOT_AUTHORIZED")
    checkout=SCRATCH/"release-source"
    command("candidate-clone",["/usr/bin/git","-c","core.hooksPath=/dev/null","clone","--shared","--no-checkout","--",REPO,checkout],SCRATCH,env,seconds=300)
    command("candidate-checkout",["/usr/bin/git","-C",checkout,"-c","core.hooksPath=/dev/null","checkout","--detach",commit],SCRATCH,env,seconds=300)
    req=checkout/"dependencies/required.txt"
    need(blob(req.read_bytes())=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
    buildvenv=runner/"build-python"
    command("release-build-venv",[sys.executable,"-m","venv",buildvenv],runner,env,seconds=180)
    command("release-build-python-deps",[buildvenv/"bin/python","-m","pip","install","--no-index","--find-links",wheelhouse,
             "--only-binary=:all:","-r",req,"setuptools","wheel"],runner,env,seconds=300)
    command("release-build-pip-check",[buildvenv/"bin/python","-m","pip","check"],runner,env)
    command("release-build-pip-freeze",[buildvenv/"bin/python","-m","pip","freeze"],runner,env)
    bp=buildvenv/"bin/python"
    def rejects(label,args,expected,extra=None):
        rc,out=command(label,args,checkout,dict(env,**(extra or {})),seconds=90,accepted=tuple(range(256)))
        need(rc!=0 and rc!=124 and expected in (E/(label+".stderr")).read_text()+out.read_text(),"negative gate differs: "+label)
    rejects("reject-automatic-development",[bp,"-c","import setup_ts; setup_ts.build(None)"],"automatic TypeScript development build is not qualified",{"GLOBAL_TOOLCHAIN":"1"})
    rejects("reject-invalid-version",[bp,"-c","import setup_ts; setup_ts.build('2.0rc1')"],"stable two- or three-component")
    rejects("reject-missing-output",[bp,"-c","import setup_ts; setup_ts.build('999.0.1')"],"set NNI_LOCKED_OUTPUT")
    rejects("reject-unsupported-platform",[bp,"-c","from unittest.mock import patch; from modernization.environment.locked_packaging import launch; p=patch('platform.machine',return_value='aarch64'); p.start(); launch('999.0.1')"],"Linux x86_64 only")
    rejects("reject-unsealed-stage",[bp,"-c","from modernization.environment.locked_packaging import require_stage; require_stage('999.0.1')"],"locked stage receipt missing")
    command("release-version-normalization",[bp,"-c","from modernization.environment.locked_packaging import release_version; assert release_version('2.0')=='2.0.0'; assert release_version('999.0.1')=='999.0.1'"],checkout,env,seconds=30)
    need(not (checkout/"nni_node").exists(),"negative test staged files")
    fixture=E/"acquisition-recovery-fixture.py"
    fixture.write_text("import ast,errno,hashlib,http.client,socket,ssl,sys,tempfile,threading,urllib.error\nfrom pathlib import Path\nfrom types import SimpleNamespace\nsource=Path(sys.argv[1]).read_text()\nnodes=[n for n in ast.walk(ast.parse(source)) if isinstance(n,ast.FunctionDef) and n.name in (\"acquire\",\"is_transient\")]\nassert {n.name for n in nodes}=={\"acquire\",\"is_transient\"}\ndef need(ok,message):\n    if not ok:\n        raise RuntimeError(message)\npayload=b\"verified locked archive bytes\"\nh=hashlib.sha256(payload).hexdigest()\nurl=\"https://registry.npmjs.org/example/-/example-1.0.0.tgz\"\nevents=[]\nsleeps=[]\ncalls=[]\npending=[]\ndef fetch(url,limit):\n    calls.append(url)\n    v=pending.pop(0)\n    if isinstance(v,Exception):\n        raise v\n    return v\nns=globals().copy()\nns.update(acquisition_events=events,acquisition_lock=threading.Lock(),time=SimpleNamespace(sleep=sleeps.append))\nexec(compile(ast.Module(body=nodes,type_ignores=[]),\"<acquisition-functions>\",\"exec\"),ns)\nwith tempfile.TemporaryDirectory() as tmp:\n    root=Path(tmp)\n    def run(name,sequence,success,attempts,expected=None):\n        events.clear();sleeps.clear();calls.clear();pending[:]=sequence\n        dest=root/name\n        try:\n            ns[\"acquire\"](url,h,\"sha256\",dest,1024)\n        except Exception as exc:\n            assert not success,(name,str(exc))\n            assert expected is None or expected in str(exc),(name,str(exc))\n        else:\n            assert success and dest.read_bytes()==payload,name\n        assert len(calls)==attempts,name\n        if not success:\n            assert not dest.exists(),name\n        print(\"ACQUISITION_FIXTURE PASS\",name)\n    dns=lambda:urllib.error.URLError(socket.gaierror(socket.EAI_AGAIN,\"Temporary failure in name resolution\"))\n    run(\"dns-recovery\",[dns(),dns(),payload],True,3)\n    assert len(sleeps)==2 and sleeps[1]>sleeps[0] and all(x[\"retry\"] for x in events)\n    run(\"dns-exhaustion\",[dns() for _ in range(6)],False,6,\"acquisition failed\")\n    assert len(sleeps)==5 and events[-1][\"retry\"] is False\n    run(\"http-transient\",[urllib.error.HTTPError(url,503,\"unavailable\",{},None),payload],True,2)\n    run(\"http-permanent\",[urllib.error.HTTPError(url,404,\"missing\",{},None)],False,1,\"acquisition failed\")\n    run(\"permanent-dns\",[urllib.error.URLError(socket.gaierror(socket.EAI_NONAME,\"unknown\"))],False,1,\"acquisition failed\")\n    run(\"tls-failure\",[urllib.error.URLError(ssl.SSLCertVerificationError(1,\"certificate rejected\"))],False,1,\"acquisition failed\")\n    run(\"digest-mismatch\",[b\"incorrect\"],False,1,\"download digest differs\")\n    assert not events and not sleeps\n")
    command("acquisition-recovery-fixtures",[bp,"-I","-B",fixture,checkout/pipelinepath],checkout,env,seconds=60)
    need((E/"acquisition-recovery-fixtures.stdout").read_text().count("ACQUISITION_FIXTURE PASS ")==7,"acquisition fixture receipts differ")
    output=SCRATCH/"cold-release"
    rc,_=command("default-build-ts",[bp,"setup.py","build_ts"],checkout,dict(env,NNI_RELEASE=TEST_VERSION,NNI_LOCKED_OUTPUT=str(output)),
                 seconds=7200,accepted=tuple(range(256)))
    if (output/"evidence").is_dir():
        shutil.copytree(output/"evidence",E/"cold-release")
    need(rc==0,"default release build failed (exit "+str(rc)+")")
    cold=load(output/"evidence/summary.json")
    recovery=load(output/"evidence/acquisition-recovery.json")
    need(recovery["max_attempts"]==6 and recovery["workers"]==6 and all(0<e["attempt"]<=5 and e["retry"] for e in recovery["events"]),"successful acquisition receipt differs")
    need(cold["status"]=="PASS" and not cold["errors"],"default release pipeline did not pass")
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","cold-cache","locked-build-ts","locked-release","locked-stage-sealed"):
        need(cold["stages"][label]["status"]=="PASS","default release stage differs: "+label)
    need(cold["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6 and cold["stages"]["locked-build-ts"]["stage_verified"] and
         cold["stages"]["minimal-node"]["version"]=="v24.24.0" and not cold["stages"]["minimal-node"]["bundled_npm_present"],
         "default release receipts differ")
    for c in cold["commands"]:
        need(c["exit"]==0 and all(digest(output/"evidence"/(c["label"]+"."+stream))==c[stream+"_sha256"] for stream in ("stdout","stderr")),"cold child command receipt differs")
    stage=checkout/"nni_node"
    node=stage/"node"
    identity=load(checkout/".nni-locked-release-stage.json")
    need(identity==load(output/"evidence/locked-stage-receipt.json") and identity["release"]==TEST_VERSION,"stage receipt differs")
    write("locked-stage-receipt.json",identity)
    need(digest(node)==policy["node_signature_qualification"]["binary_sha256"],"staged signed Node differs")
    for path,data in files.items():
        need((checkout/path).read_bytes()==data,"candidate source modified during default build: "+path)
    # Actual default bdist_wheel dispatch must reject stale or unqualified
    # staging, wrong versions, false platform tags and skip-build.
    rejects("reject-wrong-stage-version",[bp,"-c","from modernization.environment.locked_packaging import require_stage; require_stage('999.0.2')"],"staged release version differs")
    rejects("reject-manylinux-tag",[bp,"setup.py","bdist_wheel","--plat-name","manylinux1_x86_64"],"locked wheel requires linux_x86_64",{"NNI_RELEASE":TEST_VERSION})
    rejects("reject-skip-build",[bp,"setup.py","bdist_wheel","--skip-build"],"locked wheel does not support skip-build",{"NNI_RELEASE":TEST_VERSION})
    main=stage/"main.js"
    original=main.read_bytes()
    try:
        main.write_bytes(original+b"\n// local negative staging probe\n")
        rejects("reject-tampered-stage",[bp,"-c","from modernization.environment.locked_packaging import require_stage; require_stage('999.0.1')"],"locked stage receipt or staged bytes differ")
    finally:
        main.write_bytes(original)
    command("verify-restored-stage",[bp,"-c","from modernization.environment.locked_packaging import require_stage; print(require_stage('999.0.1'))"],checkout,env,seconds=90)
    RESULT["stages"]["default-release-and-policy"]={"status":"PASS","version":TEST_VERSION,"negative_checks":9,
         "default_build_ts":True,"fresh_candidate_audits":6,"no_legacy_automatic_fallback":True}
    out=runner/"wheel-out"
    out.mkdir()
    # Wheel assembly remains network-isolated and uses the verified
    # offline Python build environment, not the host packaging tools.
    (out/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
    (out/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
    bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
    need(bwrap,"bubblewrap missing")
    base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
    for q in ("/bin","/lib","/lib64","/sbin"):
        if Path(q).exists():
            base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
    base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
           "--dir","/etc","--ro-bind",str(out/"passwd"),"/etc/passwd","--ro-bind",str(out/"group"),"/etc/group",
           "--bind",str(checkout),"/source","--bind",str(out),"/out","--ro-bind",str(buildvenv),"/venv",
           "--chdir","/source","--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
           "--setenv","PATH","/venv/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
           "--setenv","NNI_RELEASE",TEST_VERSION,"--setenv","PYTHONDONTWRITEBYTECODE","1"]
    # No --plat-name override: test the candidate's actual default tag.
    command("default-bdist-wheel",base+["/venv/bin/python","setup.py","bdist_wheel","--dist-dir","/out"],checkout,env,seconds=1200)
    wheels=list(out.glob("*.whl"))
    need(len(wheels)==1 and wheels[0].name=="nni-999.0.1-py3-none-linux_x86_64.whl","default wheel platform/version differs")
    whl=wheels[0]
    lock=load(checkout/MANAGER/"package-lock.json")
    inventory=load(output/"evidence/release-webui-inventory.json")
    need(len(inventory)==84,"WebUI inventory differs")
    import csv,io,email
    with zipfile.ZipFile(whl) as w:
        names=w.namelist()
        need(len(names)==len(set(names)) and w.testzip() is None,"wheel integrity differs")
        need(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe wheel member")
        records=[n for n in names if n.endswith(".dist-info/RECORD")]
        need(len(records)==1,"wheel RECORD missing")
        rows=list(csv.reader(io.StringIO(w.read(records[0]).decode())))
        need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
        for n,h,size in rows:
            if n==records[0]:
                need(not h and not size,"RECORD self entry differs")
            else:
                data=w.read(n)
                need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs: "+n)
        need(email.message_from_bytes(w.read("nni-999.0.1.dist-info/METADATA"))["Version"]==TEST_VERSION and
             email.message_from_bytes(w.read("nni-999.0.1.dist-info/WHEEL")).get_all("Tag")==["py3-none-linux_x86_64"],"wheel metadata differs")
        count=0
        for loc,v in lock["packages"].items():
            if not loc:
                continue
            n="nni_node/"+loc+"/package.json"
            if v.get("dev"):
                need(n not in names,"dev package in wheel")
            else:
                need(json.loads(w.read(n))["version"]==v["version"],"wheel package differs")
                count+=1
        need(count==193,"wheel production count differs")
        for x in inventory:
            need(sha(w.read("nni_node/static/"+x["path"]))==x["sha256"],"wheel asset bytes differ")
        need(sha(w.read("nni_node/node"))==digest(node),"wheel Node binary differs")
        for rel in ("main.js","package.json","package-lock.json","node_modules/cpu-features/build/Release/cpufeatures.node","node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node"):
            need(sha(w.read("nni_node/"+rel))==digest(stage/rel),"wheel staged file differs: "+rel)
        need(json.loads(w.read("nni_node/package.json"))["version"]==TEST_VERSION and
             json.loads(w.read("nni_node/package-lock.json"))["version"]==TEST_VERSION,"wheel Node version metadata differs")
        need(not any(n.endswith("/npm/bin/npm-cli.js") or n.endswith("/npm/bin/npx-cli.js") for n in names),"standalone npm in wheel")
        need(not any(".nni-locked-release-stage.json" in n for n in names),"local stage receipt leaked into wheel")
    whash=digest(whl)
    whl=retain_archive(whl,whash,"release-test-wheel","default packaging candidate; RECORD, locked graph and tag verified")
    write("release-wheel-identity.json",{"name":whl.name,"sha256":whash,"bytes":whl.stat().st_size,"members":len(names),
          "production_versions":count,"webui_files":len(inventory),"node_sha256":digest(node),
          "retained_archive":whl.relative_to(ROOT).as_posix(),"test_only":True})
    RESULT["stages"]["new-wheel-verified"]={"status":"PASS","wheel_sha256":whash,"members":len(names),"test_only":True}
    command("release-installed-venv",[sys.executable,"-m","venv",installed],runner,env,seconds=180)
    ip=installed/"bin/python"
    command("release-installed-python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,
             "--only-binary=:all:","-r",req],runner,env,seconds=300)
    command("release-install-wheel",[ip,"-m","pip","install","--no-index","--no-deps",whl],runner,env,seconds=180)
    command("release-installed-pip-check",[ip,"-m","pip","check"],runner,env)
    _,freeze=command("release-installed-pip-freeze",[ip,"-m","pip","freeze"],runner,env)
    def canonical(raw):
        return sorted("nni==qualified-test" if l.startswith(("nni @ file://","nni==999.0.")) else l for l in raw.decode().splitlines())
    need(canonical(freeze.read_bytes())==canonical(safe(raw,"evidence/release-installed-pip-freeze.stdout").read_bytes()),"installed Python freeze differs")
    RESULT["stages"]["wheel-build-install"]={"status":"PASS","wheel_sha256":whash,"default_tag":"linux_x86_64","production_versions":193}
    def installed_runtime():
        need(RESULT["stages"].get("wheel-build-install",{}).get("status")=="PASS","installed wheel unavailable")
        # Exact accepted six-trial HPO test, extended solely with installed
        # provenance and browser observation while the actual manager is alive.
        hp="ts/nni_manager/test/integration/httpMigration/hpo-smoke.py"
        raw=git("show",PARENT+":"+hp)
        need(blob(raw)=="761248eea4c5324512e28246cefe2a22ee102300","HPO smoke identity differs")
        text=raw.decode()
        marker="from nni.experiment import Experiment\n"
        need(text.count(marker)==1,"HPO import context differs")
        text=text.replace(marker,marker+"""
import nni, nni_node, sysconfig, os
site=Path(sysconfig.get_path('purelib')).resolve()
assert Path(nni.__file__).resolve().is_relative_to(site)
assert Path(nni_node.__file__).resolve().is_relative_to(site)
assert not Path('/source').exists()
assert (Path(nni_node.__file__).parent/'static/index.html').is_file()
from nni.runtime.config import get_config_directory, get_config_file, get_builtin_config_file
assert get_config_directory()==Path('/results/config')
config=get_config_file('training_services.json')
assert config.read_bytes()==get_builtin_config_file('training_services.json').read_bytes()
assert not Path('/venv/nni').exists()
print('WRITABLE_CONFIG_READONLY_VENV PASS',flush=True)
assert {name for _,name in socket.if_nameindex()}=={'lo'}
with socket.socket() as test_socket: test_socket.bind(('127.0.0.1',0))
print('INSTALLED_PROVENANCE PASS', flush=True)
""")
        marker="                      'final_metrics': sorted(row.value for row in exported)}))\n"
        need(text.count(marker)==1,"HPO metrics context differs")
        text=text.replace(marker,marker+"""
    # Real manager routes, not a synthetic HTTP fixture.
    import urllib.request
    from html.parser import HTMLParser
    from urllib.parse import urljoin
    class Assets(HTMLParser):
        def __init__(self):
            super().__init__()
            self.urls=[]
        def handle_starttag(self,tag,attrs):
            d=dict(attrs)
            if tag=='script' and 'src' in d: self.urls.append(d['src'])
            if tag=='link' and d.get('rel')=='stylesheet': self.urls.append(d['href'])
    for route in ('/oview','/detail','/experiment'):
        url='http://127.0.0.1:'+str(port)+route
        with urllib.request.urlopen(url,timeout=15) as response:
            html=response.read().decode()
            assert response.status==200 and 'id="root"' in html
        parser=Assets()
        parser.feed(html)
        assert parser.urls
        for asset in parser.urls:
            assert asset.startswith('./')
            with urllib.request.urlopen(urljoin(url,asset),timeout=15) as response:
                content=response.read()
                relative=asset[2:]
                assert '..' not in Path(relative).parts
                expected=(Path(nni_node.__file__).parent/'static'/relative).read_bytes()
                assert response.status==200 and content==expected and content
                assert 'text/html' not in response.headers.get('Content-Type','').lower()
    print('INSTALLED_STATIC_ROUTES PASS',flush=True)
    browser=os.environ.get('NNI_BROWSER')
    result={'status':'BLOCKED','reason':'no supported local Chromium/Chrome executable'}
    if browser:
        try:
            from html.parser import HTMLParser
            class Visible(HTMLParser):
                def __init__(self):
                    super().__init__(); self.skip=0; self.text=[]
                def handle_starttag(self,tag,attrs):
                    if tag in ('script','style'): self.skip+=1
                def handle_endtag(self,tag):
                    if tag in ('script','style') and self.skip: self.skip-=1
                def handle_data(self,data):
                    if not self.skip: self.text.append(data)
            observations=[]
            for route,expected in (('/oview','http-migration-final-hpo'),('/detail','SUCCEEDED'),('/experiment','All experiments')):
                profile=str(root/('browser-'+route[1:]))
                proc=subprocess.run([browser,'--headless','--disable-background-networking','--disable-dev-shm-usage',
                    '--no-first-run','--no-default-browser-check','--user-data-dir='+profile,
                    '--virtual-time-budget=20000','--dump-dom','http://127.0.0.1:'+str(port)+route],
                    capture_output=True,text=True,timeout=90)
                (root/('browser-'+route[1:]+'.html')).write_text(proc.stdout)
                (root/('browser-'+route[1:]+'.stderr')).write_text(proc.stderr)
                visible=Visible(); visible.feed(proc.stdout)
                content=' '.join(visible.text)
                assert proc.returncode==0 and expected in content,(route,proc.returncode,expected)
                observations.append({'route':route,'expected_visible_text':expected,'exit':proc.returncode})
            result={'status':'PASS','observations':observations}
        except Exception as exc:
            result={'status':'FAIL','reason':str(exc)}
    (root/'browser-result.json').write_text(json.dumps(result,indent=2))
    print('BROWSER_RESULT '+json.dumps(result),flush=True)
""")
        script=runner/"installed-hpo.py"
        script.write_text(text)
        compile(text,str(script),"exec")
        (E/"installed-hpo.py").write_text(text)
        resultdir=runner/"runtime-results"
        resultdir.mkdir()
        (resultdir/"home").mkdir()
        (resultdir/"config").mkdir()
        # The installed SDK supports NNI_CONFIG_DIR. Keep the venv read-only;
        # use writable private runtime directories and synthetic local identity.
        (resultdir/"hosts").write_text("127.0.0.1 localhost\n::1 localhost ip6-localhost\n")
        (resultdir/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
        (resultdir/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
        (resultdir/"nsswitch.conf").write_text("hosts: files\npasswd: files\ngroup: files\n")
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for p in ("/bin","/lib","/lib64","/sbin"):
            if Path(p).exists():
                base+=(["--symlink",os.readlink(p),p] if Path(p).is_symlink() else ["--ro-bind",p,p])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--bind",str(resultdir),"/results","--ro-bind",str(installed),"/venv",
               "--bind",str(resultdir/"home"),"/home/runner","--dir","/etc",
               "--ro-bind",str(resultdir/"hosts"),"/etc/hosts",
               "--ro-bind",str(resultdir/"passwd"),"/etc/passwd",
               "--ro-bind",str(resultdir/"group"),"/etc/group",
               "--ro-bind",str(resultdir/"nsswitch.conf"),"/etc/nsswitch.conf",
               "--setenv","NNI_CONFIG_DIR","/results/config",
               "--ro-bind",str(script),"/test.py","--chdir","/results",
               "--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
               "--setenv","PATH","/venv/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
               "--setenv","PYTHONDONTWRITEBYTECODE","1"]
        # Chrome's own sandbox is never disabled. A missing executable or
        # unavailable nested sandbox is an explicit browser blocker.
        # Already accepted Windows-host browser smoke; no repeated browser credit.
        # Retain diagnostic output even when runtime fails; do not hide failure.
        rc,_=command("installed-hpo-browser",base+["/venv/bin/python","/test.py","/results/hpo"],resultdir,env,seconds=900,accepted=tuple(range(256)))
        for p in (resultdir/"hpo").glob("browser-*"):
            if p.is_file() and p.stat().st_size<=4*1024*1024:
                shutil.copyfile(p,E/p.name)
        need(rc==0,"installed-hpo-browser failed (exit "+str(rc)+")")
        log=(E/"installed-hpo-browser.stdout").read_text()
        need("INSTALLED_PROVENANCE PASS" in log and "WRITABLE_CONFIG_READONLY_VENV PASS" in log and "INSTALLED_STATIC_ROUTES PASS" in log and
             '"final_metrics": [14, 15, 24, 25, 34, 35]' in log,"installed HPO/static receipt differs")
        browser_result=load(resultdir/"hpo/browser-result.json")
        write("browser-result.json",browser_result)
        return {"status":"PASS","installed_hpo":True,"static_routes":True,"browser":browser_result,"runtime_config_isolated":True}

    attempt("installed-runtime",installed_runtime)
    need(RESULT["stages"]["installed-runtime"]["status"]=="PASS","installed runtime not qualified")
    RESULT["status"]="COLLECTED_NOT_ACCEPTED"
    RESULT["limits"]=["Candidate only: seven proposed source paths, no topic publication.",
         "Cold acquisition uses six concurrent workers, bounded transport retries and recorded recovery events; permanent transport, integrity and local write errors fail closed.",
         "Default stable numeric Linux x86_64 release path; automatic TS development and unsupported platform paths fail closed. Explicit policy approval needed before adoption.",
         "No manylinux compatibility claim. Local stage receipt detects stale or modified staged content, not malicious forgery.",
         "Prior signature-qualified Node bytes reacquired by SHA256; no fresh signature claimed. Python build dependencies are version-pinned, not fully hash-locked.",
         "Fresh CI on any published candidate, live-service applicability and release authorization remain open."]
    RESULT["incomplete_gates"]=["review and approve packaging/platform policy","publish exact candidate for CI","fresh manager/core CI","live service applicability"]
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:", str(exc), flush=True)
finally:
    try:
        after_hist = historical()
        after_repo = snapshot()
        write("historical-after.json", after_hist)
        write("repository-after.json", after_repo)
        need(hist is not None and after_hist == hist and isinstance(before,dict) and after_repo == before,
             "preservation differs")
        need(oom() == oom_before, "OOM counter changed")
        for p,h in reference_files.items():
            need(p.is_file() and not p.is_symlink() and digest(p)==h,"reference file changed: "+p.name)
        for row in retained_receipts:
            p=safe(ROOT,row["path"])
            need(p.stat().st_size==row["bytes"] and digest(p)==row["sha256"],"retained candidate changed")
        RESULT["preservation"] = "PASS"
    except Exception as exc:
        RESULT["preservation"] = "FAIL"
        RESULT["errors"].append(str(exc))
        RESULT["status"] = "INCOMPLETE"
    RESULT["oom_before"], RESULT["oom_after"] = oom_before, oom()
    RESULT.setdefault("limits", ["Incomplete candidate exploration; blocked stages are not accepted.",
                        "No candidate code, build, wheel install, lifecycle or live services executed."])
    RESULT["limits"].append("No merge, release, publication or security waiver.")
    write("storage-retention.json",{"policy_version":1,"free_bytes_at_start":free_before,
          "free_bytes_before_cleanup":shutil.disk_usage(ROOT).free,"reference_files":[
              {"path":p.relative_to(ROOT).as_posix(),"sha256":h} for p,h in sorted(reference_files.items())],
          "retained_candidates":retained_receipts,
          "cleanup_planned":RESULT["preservation"]=="PASS" and not keep_scratch,
          "cleanup_scope":"only this run scratch after raw evidence and ZIP verification",
          "keep_scratch_override":keep_scratch,"older_runs_deleted":False})
    RESULT["storage_policy"]="EVIDENCE_FIRST_RETENTION_V1"
    write("summary.json", RESULT)
    complete = RESULT["status"] == "COLLECTED_NOT_ACCEPTED"
    (RUN / "test-exits.tsv").write_text("controller\t" + ("0" if complete else "1") + "\n")
    members = [RUN / "driver.py", RUN / "test-exits.tsv", *sorted(p for p in E.rglob("*") if p.is_file())]
    manifest = RUN / "runtime-evidence.sha256"
    manifest.write_text("".join(digest(p) + "  " + p.relative_to(RUN).as_posix() + "\n" for p in members))
    members.append(manifest)
    archive = RUN.with_suffix(".zip")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as z:
        for p in members:
            z.write(p, p.relative_to(RUN).as_posix())
    with zipfile.ZipFile(archive) as z:
        need(set(z.namelist()) == {p.relative_to(RUN).as_posix() for p in members}, "archive membership differs")
        for p in members:
            with z.open(p.relative_to(RUN).as_posix()) as f:
                need(hashlib.file_digest(f, "sha256").hexdigest() == digest(p), "archive integrity differs")
    # Finalize the evidence before deleting anything. Never touch prior runs
    # or the retained store. A failed evidence check or interruption leaves
    # scratch in place for investigation. The post-finalization receipt is
    # explicitly separate from the sealed evidence archive.
    with zipfile.ZipFile(archive) as z:
        need(z.testzip() is None,"archive CRC verification failed")
    cleanup={"status":"RETAINED","reason":"explicit debug retention or preservation failure",
             "free_bytes_before":shutil.disk_usage(ROOT).free}
    if RESULT["preservation"]=="PASS" and not keep_scratch:
        try:
            need(SCRATCH.parent==RUN and SCRATCH.name=="scratch" and SCRATCH.is_dir() and
                 not SCRATCH.is_symlink() and not RUN.is_symlink(),"unsafe cleanup target")
            shutil.rmtree(SCRATCH)
            need(not SCRATCH.exists(),"scratch cleanup incomplete")
            cleanup={"status":"DELETED","scope":"this run scratch only","free_bytes_before":cleanup["free_bytes_before"]}
        except Exception as exc:
            cleanup={"status":"FAILED","reason":str(exc),"free_bytes_before":cleanup["free_bytes_before"]}
    cleanup["free_bytes_after"]=shutil.disk_usage(ROOT).free
    cleanup["free_bytes_change"]=cleanup["free_bytes_after"]-cleanup["free_bytes_before"]
    (RUN/"storage-cleanup.json").write_text(json.dumps(cleanup,indent=2)+"\n")
    print("STORAGE",json.dumps(cleanup),flush=True)
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete and cleanup["status"]!="FAILED" else 1)
