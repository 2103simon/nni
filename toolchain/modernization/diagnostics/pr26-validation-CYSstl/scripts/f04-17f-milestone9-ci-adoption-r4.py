#!/usr/bin/env python3
"""Milestone 9 R4: source-controlled cold-cache CI adoption candidate.
Validate independent acquisition and direct audits before optional draft PR publication. Qualification only; no release or waiver.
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
PARENT = "217bb3c9d7189b153cecb346e8c92ebef8b11968"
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
RUN = Path(tempfile.mkdtemp(prefix="milestone9-ci-adoption-r4-", dir=ROOT))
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



PIPELINE = "#!/usr/bin/env python3\n\"\"\"Source-controlled Linux x86_64 locked toolchain CI qualification.\n\nNo full npm CLI. Exact input policy, public registry acquisition with SRI,\nconfined bootstrap/audit/install/build. The pinned Node is a qualification\nbinary, NOT a signed replacement or a production release authorization.\n\"\"\"\nimport argparse\nimport base64\nimport concurrent.futures\nimport hashlib\nimport json\nimport os\nfrom pathlib import Path, PurePosixPath\nimport re\nimport shutil\nimport signal\nimport subprocess\nimport sys\nimport tarfile\nimport time\nimport urllib.request\nfrom urllib.parse import urlsplit\n\nos.umask(0o077)\nparser=argparse.ArgumentParser(description=__doc__)\nparser.add_argument(\"--repo\",required=True,type=Path)\nparser.add_argument(\"--output\",required=True,type=Path)\nparser.add_argument(\"--qualification\",action=\"store_true\",required=True)\nparser.add_argument(\"--prepare-only\",action=\"store_true\")\nargs=parser.parse_args()\nREPO=args.repo.resolve(strict=True)\nROOT=args.output.resolve()\nif ROOT.is_relative_to(REPO) or ROOT.exists() or args.output.is_symlink():\n    raise RuntimeError(\"fresh output outside source checkout required\")\nROOT.mkdir(parents=True)\nE=ROOT/\"evidence\"\nE.mkdir()\nSCRATCH=ROOT/\"work\"\nSCRATCH.mkdir()\nINPUTS=REPO/\"modernization/environment/locked-inputs\"\nMANAGER=\"ts/nni_manager/\"\nPINS=(\"package.json\",\"package-lock.json\")\nRESULT={\"status\":\"INCOMPLETE\",\"stages\":{},\"commands\":[],\"errors\":[]}\nENV={k:v for k,v in os.environ.items() if not k.startswith(\"GIT_\")}\nENV[\"GIT_OPTIONAL_LOCKS\"]=\"0\"\n\ndef need(ok,message):\n    if not ok:\n        raise RuntimeError(message)\ndef sha(b):\n    return hashlib.sha256(b).hexdigest()\ndef digest(p):\n    with p.open(\"rb\") as f:\n        return hashlib.file_digest(f,\"sha256\").hexdigest()\ndef blob(b):\n    return hashlib.sha1(b\"blob \"+str(len(b)).encode()+b\"\\0\"+b).hexdigest()\ndef write(name,value):\n    (E/name).write_text(json.dumps(value,sort_keys=True,indent=2)+\"\\n\")\ndef git(*args):\n    return subprocess.run([\"/usr/bin/git\",\"-C\",str(REPO),*args],check=True,capture_output=True,env=ENV,timeout=120).stdout\ndef command(label, args, cwd, env, seconds=900, accepted=(0,)):\n    out, err = E / (label + \".stdout\"), E / (label + \".stderr\")\n    need(not out.exists() and not err.exists(), \"duplicate command label\")\n    print(\"RUN\", label, flush=True)\n    with out.open(\"xb\") as o, err.open(\"xb\") as e:\n        p = subprocess.Popen([str(x) for x in args], cwd=cwd, env=env, stdin=subprocess.DEVNULL,\n                             stdout=o, stderr=e, start_new_session=True)\n        try:\n            rc = p.wait(timeout=seconds)\n        except subprocess.TimeoutExpired:\n            os.killpg(p.pid, signal.SIGTERM)\n            try:\n                p.wait(timeout=5)\n            except subprocess.TimeoutExpired:\n                os.killpg(p.pid, signal.SIGKILL)\n                p.wait()\n            rc = 124\n    RESULT[\"commands\"].append({\"label\": label, \"exit\": rc, \"allowed_exits\": list(accepted),\n                               \"stdout_sha256\": digest(out), \"stderr_sha256\": digest(err)})\n    print(\"EXIT\", label, rc, flush=True)\n    need(rc in accepted, label + \" failed (exit \" + str(rc) + \")\")\n    return rc, out\n\ndef load(p):\n    return json.loads(p.read_bytes())\n\ndef attempt(label, body):\n    try:\n        RESULT[\"stages\"][label] = body()\n    except Exception as exc:\n        RESULT[\"stages\"][label] = {\"status\": \"BLOCKED\", \"error\": str(exc)}\n        print(\"BLOCKED\", label, str(exc), flush=True)\n\n\n\ntry:\n    policy=load(INPUTS/\"policy.json\")\n    need(policy[\"scope\"]==\"qualification-only-linux-x86_64\",\"invalid policy\")\n    need(set(policy[\"input_sha256\"])=={\"package.json\",\"package-lock.json\",\"pacote-fetcher.js\",\"install.cjs\",\"audit-projections.json\"},\"input scope differs\")\n    for n,h in policy[\"input_sha256\"].items():\n        f=INPUTS/n\n        need(f.is_file() and not f.is_symlink() and digest(f)==h,\"source-controlled input differs: \"+n)\n    for path,h in policy[\"source_sha256\"].items():\n        need(digest(REPO/path)==h,\"source input differs: \"+path)\n    mgr={n:(REPO/MANAGER/n).read_bytes() for n in PINS}\n    web={n:(REPO/\"ts/webui\"/n).read_bytes() for n in PINS}\n    for graph,files in ((\"manager\",mgr),(\"webui\",web)):\n        need({n:sha(raw) for n,raw in files.items()}==policy[\"application\"][graph],\"application graph differs\")\n    accepted_trees=policy[\"trees\"]\n    historical_reports=load(INPUTS/\"audit-projections.json\")\n    prior_eq={\"control_sha256\":policy[\"bootstrap_sha256\"]}\n    runner=SCRATCH/\"runner\"\n    runner.mkdir()\n    home=SCRATCH/\"home\"\n    home.mkdir()\n    env={\"HOME\":str(home),\"PATH\":\"/usr/bin:/bin\",\"LANG\":\"C.UTF-8\",\"LC_ALL\":\"C.UTF-8\",\n         \"PYTHONDONTWRITEBYTECODE\":\"1\",\"PIP_CONFIG_FILE\":\"/dev/null\",\"PIP_DISABLE_PIP_VERSION_CHECK\":\"1\",\"PIP_NO_INPUT\":\"1\"}\n    class NoRedirect(urllib.request.HTTPRedirectHandler):\n        def redirect_request(self,*args,**kwargs):\n            raise RuntimeError(\"unexpected redirect\")\n    opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),NoRedirect())\n    def fetch(url,limit):\n        u=urlsplit(url)\n        need(u.scheme==\"https\" and u.netloc in (\"registry.npmjs.org\",\"nodejs.org\") and not u.query and not u.fragment,\"unexpected acquisition URL\")\n        with opener.open(url,timeout=60) as response:\n            need(response.geturl()==url and response.status==200,\"unexpected HTTPS response\")\n            data=response.read(limit+1)\n        need(len(data)<=limit,\"response exceeds limit\")\n        return data\n    def acquire(url,expected,algorithm,dst,limit):\n        dst.parent.mkdir(parents=True,exist_ok=True)\n        for i in range(3):\n            try:\n                raw=fetch(url,limit)\n                need(hashlib.new(algorithm,raw).hexdigest()==expected,\"download digest differs: \"+url)\n                with dst.open(\"xb\") as f:\n                    f.write(raw)\n                return dst\n            except Exception:\n                if i==2:\n                    raise\n                time.sleep(i+1)\n    node_version=\"v24.23.0\"\n    node_archive=SCRATCH/\"node-v24.23.0-linux-x64.tar.xz\"\n    need(policy[\"node_archive_sha256\"]==\"2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369\",\"qualification Node policy differs\")\n    acquire(\"https://nodejs.org/dist/v24.23.0/\"+node_archive.name,policy[\"node_archive_sha256\"],\"sha256\",node_archive,128*1024*1024)\n    key=None\n    import platform\n    need(sys.platform==\"linux\" and platform.machine()==\"x86_64\",\"Linux x86_64 required\")\n    glibc=re.fullmatch(r\"glibc (\\d+)\\.(\\d+)\",os.confstr(\"CS_GNU_LIBC_VERSION\") or \"\")\n    need(glibc and tuple(map(int,glibc.groups()))>=(2,28),\"unsupported glibc\")\n    kernel=re.match(r\"(\\d+)\\.(\\d+)\",platform.release())\n    need(kernel and tuple(map(int,kernel.groups()))>=(4,18),\"unsupported kernel\")\n    # Only the Node binary and its ordinary headers are extracted. Neither\n    # the bundled npm/npx CLI nor its packages are installed or executed.\n    node_root=SCRATCH/\"node-minimal\"\n    node_root.mkdir()\n    rootname=\"node-\"+node_version+\"-linux-x64\"\n    inventory=[]\n    with tarfile.open(node_archive,\"r:xz\") as t:\n        members=t.getmembers()\n        need(len(members)<=100000 and sum(m.size for m in members)<=512*1024*1024,\"Node archive bounds exceeded\")\n        seen=set()\n        for m in members:\n            q=PurePosixPath(m.name)\n            need(q.parts and q.parts[0]==rootname and not q.is_absolute() and \"..\" not in q.parts and\n                 \"\\\\\" not in m.name and m.name not in seen,\"invalid Node archive path\")\n            seen.add(m.name)\n            rel=PurePosixPath(*q.parts[1:])\n            if rel.as_posix()!=\"bin/node\" and not (len(rel.parts)>=2 and rel.parts[:2]==(\"include\",\"node\")):\n                continue\n            need(m.isfile() or m.isdir(),\"nonregular Node subset member\")\n            target=node_root/rel\n            if m.isdir():\n                target.mkdir(parents=True,exist_ok=True)\n            else:\n                target.parent.mkdir(parents=True,exist_ok=True)\n                with t.extractfile(m) as source,target.open(\"xb\") as dest:\n                    shutil.copyfileobj(source,dest)\n                target.chmod(0o700 if rel.as_posix()==\"bin/node\" else 0o600)\n                inventory.append({\"path\":rel.as_posix(),\"bytes\":target.stat().st_size,\"sha256\":digest(target)})\n    node=node_root/\"bin/node\"\n    need(node.is_file() and (node_root/\"include/node/node.h\").is_file() and\n         (node_root/\"include/node/common.gypi\").is_file() and not (node_root/\"lib\").exists(),\"minimal Node subset incomplete\")\n    if not key:\n        need(digest(node)==\"20cde0b1c49e2e26eb1807a4db216f18b015dd4c94e7a04fcab6b1bbaed35ec7\",\"accepted Node binary differs\")\n    write(\"minimal-node-inventory.json\",{\"version\":node_version,\"archive_sha256\":digest(node_archive),\n          \"signed_replacement\":bool(key),\"files\":sorted(inventory,key=lambda x:x[\"path\"]),\"bundled_npm_extracted\":False})\n    RESULT[\"stages\"][\"minimal-node\"]={\"status\":\"PASS\",\"version\":node_version,\"node_sha256\":digest(node),\n          \"signed_replacement\":bool(key),\"bundled_npm_present\":False}\n    def verify_build_receipts(log,err,trees):\n        # A command echo contains the JS probe's string literal. Only a\n        # complete output line can establish that the probe actually ran.\n        lines=log.splitlines()\n        expected=[\"LOCKED_RELEASE_TREE PASS \"+label+\" \"+\" \".join(map(str,trees[label]))\n                  for label in (\"manager-full\",\"manager-production\",\"webui-full\")]\n        observed=[line for line in lines if line.startswith(\"LOCKED_RELEASE_TREE PASS \")]\n        need(observed==expected,\"release tree receipt differs\")\n        native=[\"LOCKED_RELEASE_NATIVE PASS \"+target+\" \"+pkg\n                for target in (\"nni_manager\",\".locked-production\") for pkg in (\"cpu-features\",\"ssh2\")]\n        need([line for line in lines if line.startswith(\"LOCKED_RELEASE_NATIVE PASS \")]==native,\"release native receipts differ\")\n        for marker,count in ((\"LOCKED_RELEASE_COMPILER PASS\",2),(\"LOCKED_RELEASE_NATIVE_LOAD PASS\",2),\n                             (\"LOCKED_RELEASE_SASS PASS\",1),(\"Compiled successfully.\",1),\n                             (\"LOCKED_RELEASE_BUILD_TS PASS\",1),(\"LOCKED_INSTALLER_REIFY PASS\",3),\n                             (\"POST_REIFY_TREE_TRANSITION PASS\",3)):\n            need(lines.count(marker)==count,\"release marker count differs: \"+marker)\n        need(\"FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE\" not in err and \"FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE\" not in log,\"forbidden npm fallback\")\n        need(err.count(\"gyp info using node-gyp@13.2.0\")==4 and err.count(\"gyp info ok\")==4,\"native tool completion receipts differ\")\n        return {\"trees\":observed,\"native\":native,\"compiler\":2,\"native_load\":2,\"sass\":1,\"build_ts\":1}\n    def bootstrap():\n        graph=SCRATCH/\"installer-input\"\n        graph.mkdir()\n        for n,h in ((\"package.json\",\"c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477\"),\n                    (\"package-lock.json\",\"4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73\")):\n            raw=(INPUTS/n).read_bytes()\n            need(sha(raw)==h,\"exact installer graph differs\")\n            (graph/n).write_bytes(raw)\n        lock=load(graph/\"package-lock.json\")\n        pkgs=lock[\"packages\"]\n        need(lock[\"lockfileVersion\"]==3 and len(pkgs)==114 and\n             not any(v.get(\"hasInstallScript\") or v.get(\"link\") or v.get(\"inBundle\") for v in pkgs.values()),\"installer lifecycle/link/bundle boundary differs\")\n        # Fresh audit target files are exact published bytes. The old npm\n        # controls are sealed R2 evidence, not executed again.\n        for label,files in ((\"manager\",mgr),(\"webui\",web)):\n            target=SCRATCH/(label+\"-audit\")\n            target.mkdir()\n            for n,raw in files.items():\n                (target/n).write_bytes(raw)\n        requests={}\n        for loc,v in pkgs.items():\n            if not loc:\n                continue\n            u=urlsplit(v[\"resolved\"])\n            need(u.scheme==\"https\" and u.netloc==\"registry.npmjs.org\" and not u.query and not u.fragment and u.path.endswith(\".tgz\"),\"nonregistry installer tarball\")\n            h=base64.b64decode(v[\"integrity\"].removeprefix(\"sha512-\"),validate=True).hex()\n            need(re.fullmatch(r\"[a-f0-9]{128}\",h),\"invalid installer SRI\")\n            requests.setdefault(h,v[\"resolved\"])\n        need(len(requests)==112,\"installer acquisition membership differs\")\n        archives={}\n        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:\n            jobs={pool.submit(acquire,url,h,\"sha512\",SCRATCH/\"installer-tarballs\"/h,64*1024*1024):h for h,url in requests.items()}\n            for future in concurrent.futures.as_completed(jobs):\n                archives[jobs[future]]=future.result()\n        proposed=SCRATCH/\"direct-bootstrap\"\n        proposed.mkdir()\n        for n in PINS:\n            shutil.copyfile(graph/n,proposed/n)\n        # Exact node_modules paths, ordinary archive files/directories only.\n        # Reject nested bundled trees, links, special files, traversal,\n        # duplicates and package overlays. Do not run any package code.\n        def checked_loc(loc):\n            parts=PurePosixPath(loc).parts\n            need(parts and parts[0]==\"node_modules\" and \"..\" not in parts and not PurePosixPath(loc).is_absolute() and\n                 all(p not in (\"\",\".\",\"..\") for p in parts) and \"/\".join(parts)==loc,\"unsafe installer package path\")\n            return proposed/loc\n        for loc in sorted((k for k in pkgs if k),key=lambda k:(k.count(\"/\"),k)):\n            v=pkgs[loc]\n            dst=checked_loc(loc)\n            need(not dst.exists(),\"package overlay: \"+loc)\n            dst.mkdir(parents=True)\n            h=base64.b64decode(v[\"integrity\"].removeprefix(\"sha512-\"),validate=True).hex()\n            with tarfile.open(archives[h],\"r:gz\") as t:\n                members=t.getmembers()\n                need(0<len(members)<=50000 and sum(m.size for m in members)<=256*1024*1024,\"tool tarball bounds exceeded\")\n                roots={PurePosixPath(m.name).parts[0] for m in members if PurePosixPath(m.name).parts}\n                need(len(roots)==1,\"tool tarball root differs\")\n                seen=set()\n                for m in members:\n                    q=PurePosixPath(m.name)\n                    need(q.parts and not q.is_absolute() and \"..\" not in q.parts and \"\\\\\" not in m.name and\n                         (m.isfile() or m.isdir()) and m.name not in seen,\"unsafe tool tarball member: \"+m.name)\n                    seen.add(m.name)\n                npmignores={PurePosixPath(m.name).as_posix() for m in members if m.isfile() and PurePosixPath(m.name).name==\".npmignore\"}\n                mapped=set()\n                for m in members:\n                    q=PurePosixPath(*PurePosixPath(m.name).parts[1:])\n                    if not q.parts:\n                        need(m.isdir(),\"invalid root entry\")\n                        continue\n                    need(\"node_modules\" not in q.parts,\"bundled subtree not admitted: \"+loc)\n                    if m.isfile() and q.name==\".gitignore\":\n                        q=q.with_name(\".npmignore\")\n                        if next(iter(roots))+\"/\"+q.as_posix() in npmignores:\n                            continue\n                    need(q.as_posix() not in mapped,\"mapped duplicate: \"+loc+\"/\"+q.as_posix())\n                    mapped.add(q.as_posix())\n                    f=dst/q\n                    if m.isdir():\n                        f.mkdir(parents=True,exist_ok=True)\n                    else:\n                        f.parent.mkdir(parents=True,exist_ok=True)\n                        with t.extractfile(m) as source,f.open(\"xb\") as target:\n                            shutil.copyfileobj(source,target)\n                        # No setuid/setgid or ownership restoration.\n                        # The controller and control inherit umask 077.\n                        f.chmod(0o600|(m.mode&0o100))\n            manifest=load(dst/\"package.json\")\n            need(manifest[\"version\"]==v[\"version\"] and manifest[\"name\"]==loc.rsplit(\"node_modules/\",1)[-1],\"tool package identity differs: \"+loc)\n        # Reproduce only declared package bin symlinks; no bin code runs.\n        binlinks=[]\n        for loc in sorted(k for k in pkgs if k):\n            v=pkgs[loc]\n            dst=checked_loc(loc)\n            for name,rel in (v.get(\"bin\") or {}).items():\n                q=PurePosixPath(rel)\n                need(PurePosixPath(name).name==name and name not in (\"\",\".\",\"..\") and not q.is_absolute() and \"..\" not in q.parts,\"unsafe bin declaration\")\n                target=dst/q\n                need(target.is_file() and target.resolve().is_relative_to(dst.resolve()),\"missing bin target\")\n                modules=dst.parent.parent if dst.parent.name.startswith(\"@\") else dst.parent\n                bindir=modules/\".bin\"\n                bindir.mkdir(exist_ok=True)\n                link=bindir/name\n                reltarget=os.path.relpath(target,bindir)\n                if link.is_symlink():\n                    need(os.readlink(link)==reltarget,\"bin collision\")\n                else:\n                    need(not link.exists(),\"bin collision\")\n                    link.symlink_to(reltarget)\n                target.chmod((target.stat().st_mode&0o700)|0o100)\n                binlinks.append(str(link.relative_to(proposed)))\n        write(\"direct-bootstrap-bin-links.json\",sorted(set(binlinks)))\n        # Execute the accepted tree only in a fresh network-unshared sandbox.\n        bwrap=shutil.which(\"bwrap\",path=\"/usr/bin:/bin\")\n        need(bwrap,\"bubblewrap missing\")\n        base=[bwrap,\"--unshare-all\",\"--die-with-parent\",\"--new-session\",\"--clearenv\",\"--ro-bind\",\"/usr\",\"/usr\"]\n        for q in (\"/bin\",\"/lib\",\"/lib64\",\"/sbin\"):\n            if Path(q).exists():\n                base+=([\"--symlink\",os.readlink(q),q] if Path(q).is_symlink() else [\"--ro-bind\",q,q])\n        base+=[\"--proc\",\"/proc\",\"--dev\",\"/dev\",\"--tmpfs\",\"/tmp\",\"--dir\",\"/home\",\"--dir\",\"/home/runner\",\n               \"--ro-bind\",str(node_root),\"/toolchain\",\"--setenv\",\"HOME\",\"/home/runner\",\n               \"--setenv\",\"PATH\",\"/toolchain/bin:/usr/bin:/bin\",\"--setenv\",\"LANG\",\"C.UTF-8\"]\n        _,out=command(\"minimal-node-version\",base+[\"--chdir\",\"/tmp\",\"/toolchain/bin/node\",\"--version\"],SCRATCH,env,seconds=30)\n        need(out.read_text().strip()==node_version,\"minimal Node version differs\")\n        def fingerprint(root):\n            records={}\n            def visit(directory):\n                for child in sorted(directory.iterdir()):\n                    rel=child.relative_to(root).as_posix()\n                    if rel==\"node_modules/.package-lock.json\":\n                        continue\n                    if child.is_symlink():\n                        need(child.resolve(strict=True).is_relative_to(root),\"escaping or dangling bin\")\n                        records[rel]=[\"link\",os.readlink(child)]\n                    elif child.is_dir():\n                        records[rel]=[\"dir\"]\n                        visit(child)\n                    elif child.is_file():\n                        records[rel]=[\"file\",digest(child),child.stat().st_mode&0o111]\n                    else:\n                        raise RuntimeError(\"unexpected installed file type\")\n            visit(root/\"node_modules\")\n            return records\n        a=fingerprint(proposed)\n        h=sha(json.dumps(a,sort_keys=True).encode())\n        need(len(a)==2868 and h==prior_eq[\"control_sha256\"],\"R2 accepted bootstrap fingerprint differs\")\n        need(all((proposed/n).read_bytes()==(graph/n).read_bytes() for n in PINS),\"installer inputs changed\")\n        write(\"bootstrap-tree-equivalence.json\",{\"entries\":len(a),\"sha256\":h,\"accepted_R2_sha256\":prior_eq[\"control_sha256\"],\n              \"new_npm_control_executed\":False})\n        RESULT[\"stages\"][\"direct-bootstrap-tree\"]={\"status\":\"PASS\",\"entries\":len(a),\"packages\":113,\"full_npm_cli_used_for_candidate\":False}\n        # Exact previously audited/accepted code bytes are the bootstrap\n        # trust anchor. Its first execution is confined; fresh direct audits\n        # must pass before any application installation or build.\n        fetcher=proposed/\"node_modules/pacote/lib/fetcher.js\"\n        need(blob(fetcher.read_bytes())==\"20c0d67548a7d2d8b1614289c8917ba864f15bb7\",\"Pacote original differs\")\n        patched=(INPUTS/\"pacote-fetcher.js\").read_bytes()\n        need(sha(patched)==\"011b18b367fcdb77183ef23758a9b602cb824651d43f01fcbc887e17131cd44b\",\"Pacote adapter differs\")\n        fetcher.write_bytes(patched)\n        js=r\"\"\"const assert=require('node:assert/strict');\nconst fs=require('node:fs');\nconst Arborist=require('/installer/node_modules/@npmcli/arborist');\n(async()=>{\n for(const root of ['/manager','/webui']){\n  const lock=JSON.parse(fs.readFileSync(root+'/package-lock.json','utf8'));\n  const tree=await new Arborist({path:root,offline:true,ignoreScripts:true,strictPeerDeps:true,cache:'/tmp/cache'}).loadVirtual();\n  const actual=new Map([...tree.inventory.values()].map(n=>[n.location,n.version]));\n  assert.equal(actual.size,Object.keys(lock.packages).length);\n  for(const [loc,pkg] of Object.entries(lock.packages))assert.equal(actual.get(loc),pkg.version,loc);\n  console.log('DIRECT_BOOTSTRAP_VIRTUAL PASS '+root+' '+actual.size);\n }\n})().catch(e=>{console.error(e);process.exitCode=1;});\n\"\"\"\n        probe=SCRATCH/\"bootstrap-probe.cjs\"\n        probe.write_text(js)\n        (E/\"bootstrap-probe.cjs\").write_text(js)\n        _,out=command(\"direct-bootstrap-probe\",base+[\"--ro-bind\",str(proposed),\"/installer\",\n               \"--ro-bind\",str(SCRATCH/\"manager-audit\"),\"/manager\",\"--ro-bind\",str(SCRATCH/\"webui-audit\"),\"/webui\",\n               \"--ro-bind\",str(probe),\"/probe.cjs\",\"--chdir\",\"/tmp\",\"/toolchain/bin/node\",\"/probe.cjs\"],\n               SCRATCH,env,seconds=90)\n        need(out.read_text().count(\"DIRECT_BOOTSTRAP_VIRTUAL PASS \")==2,\"bootstrap virtual load markers differ\")\n        # Direct audit qualification is independent of the bootstrap stage.\n        # Preserve its success even if registry parity cannot be established.\n        def direct_audit():\n            import http.client, http.server, socket, socketserver, threading, urllib.parse\n            baseline=SCRATCH/\"manager-baseline\"\n            baseline.mkdir()\n            base_sha=\"0366684888961b4071fdf80ebf79a4cd91a7502b\"\n            for n in PINS:\n                (baseline/n).write_bytes(git(\"show\",base_sha+\":\"+MANAGER+n))\n            targets={\"installer\":graph,\"manager\":SCRATCH/\"manager-audit\",\"webui\":SCRATCH/\"webui-audit\",\"baseline\":baseline}\n            need(set(historical_reports)=={label+\"-\"+scope for label in targets for scope in (\"production\",\"full\")},\"audit projection scope differs\")\n            # No candidate external network access. The only bridge is a\n            # fixed Unix socket to an HTTPS registry relay outside bwrap.\n            # Allow the public advisory POST and package metadata GET only.\n            bridge=SCRATCH/\"registry-bridge\"\n            bridge.mkdir()\n            fd=os.open(bridge,os.O_RDONLY|os.O_DIRECTORY)\n            sockpath=\"/proc/self/fd/\"+str(fd)+\"/registry.sock\"\n            traffic=[]\n            lock_traffic=threading.Lock()\n            endpoint=\"/-/npm/v1/security/advisories/bulk\"\n            class RegistryHandler(http.server.BaseHTTPRequestHandler):\n                protocol_version=\"HTTP/1.0\"\n                def log_message(self,*args):\n                    pass\n                def do_POST(self):\n                    self.forward()\n                def do_GET(self):\n                    self.forward()\n                def forward(self):\n                    status=502\n                    try:\n                        decoded=urllib.parse.unquote(self.path)\n                        if self.command==\"POST\":\n                            need(self.path==endpoint,\"registry POST denied\")\n                            size=int(self.headers.get(\"Content-Length\",\"0\"))\n                            need(0<size<=8*1024*1024,\"registry request size differs\")\n                            body=self.rfile.read(size)\n                            need(len(body)==size,\"truncated request\")\n                        else:\n                            need(re.fullmatch(r\"/(?:@[a-zA-Z0-9._-]+/)?[a-zA-Z0-9._-]+\",decoded) and\n                                 all(x not in (\".\",\"..\") for x in decoded.split(\"/\")) and\n                                 not any(x in self.path for x in (\"?\",\"#\",\"\\\\\",\"//\")),\"registry metadata GET denied\")\n                            body=None\n                        headers={k:self.headers[k] for k in (\"Accept\",\"Content-Type\",\"Content-Encoding\") if self.headers.get(k)}\n                        request=urllib.request.Request(\"https://registry.npmjs.org\"+self.path,data=body,\n                            headers=headers,method=self.command)\n                        try:\n                            response=opener.open(request,timeout=40)\n                        except urllib.error.HTTPError as ex:\n                            response=ex\n                        with response:\n                            status=response.code\n                            payload=response.read(64*1024*1024+1)\n                            need(len(payload)<=64*1024*1024,\"registry response too large\")\n                            self.send_response(status)\n                            for key in (\"Content-Type\",\"Content-Encoding\"):\n                                if response.headers.get(key):\n                                    self.send_header(key,response.headers[key])\n                            self.send_header(\"Content-Length\",str(len(payload)))\n                            self.end_headers()\n                            self.wfile.write(payload)\n                        with lock_traffic:\n                            traffic.append({\"method\":self.command,\"path\":self.path,\"status\":status,\n                                \"response_sha256\":sha(payload),\"request_sha256\":sha(body) if body is not None else None})\n                    except Exception as exc:\n                        with lock_traffic:\n                            traffic.append({\"method\":self.command,\"path\":self.path,\"status\":502,\"error\":str(exc)})\n                        try:\n                            self.send_error(502)\n                        except OSError:\n                            pass\n            class RegistryServer(socketserver.ThreadingUnixStreamServer):\n                daemon_threads=True\n            # Inside the network-unshared namespace the listener is loopback\n            # only. It simply relays HTTP to the fixed Unix socket.\n            relay=r'''import http.client,http.server,socket,subprocess,sys,threading\nclass UnixHTTP(http.client.HTTPConnection):\n    def connect(self):\n        self.sock=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM)\n        self.sock.settimeout(45)\n        self.sock.connect('/bridge/registry.sock')\nclass Handler(http.server.BaseHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def do_GET(self): self.forward()\n    def do_POST(self): self.forward()\n    def forward(self):\n        conn=UnixHTTP('registry',timeout=50)\n        try:\n            n=int(self.headers.get('Content-Length','0'))\n            if not 0<=n<=8*1024*1024: raise ValueError('invalid length')\n            body=self.rfile.read(n) if n else None\n            headers={k:self.headers[k] for k in ('Accept','Content-Type','Content-Encoding') if self.headers.get(k)}\n            conn.request(self.command,self.path,body=body,headers=headers)\n            res=conn.getresponse()\n            data=res.read(64*1024*1024+1)\n            if len(data)>64*1024*1024: raise ValueError('response too large')\n            self.send_response(res.status)\n            for k in ('Content-Type','Content-Encoding'):\n                if res.getheader(k): self.send_header(k,res.getheader(k))\n            self.send_header('Content-Length',str(len(data)))\n            self.end_headers()\n            self.wfile.write(data)\n        except Exception:\n            self.send_error(502)\n        finally:\n            conn.close()\nassert {n for _,n in socket.if_nameindex()}=={'lo'}\nwith http.server.ThreadingHTTPServer(('127.0.0.1',18765),Handler) as server:\n    t=threading.Thread(target=server.serve_forever,daemon=True)\n    t.start()\n    try:\n        rc=subprocess.run(['/toolchain/bin/node','/audit.cjs',sys.argv[1]],check=False,timeout=240).returncode\n    finally:\n        server.shutdown()\n        t.join(timeout=5)\nsys.exit(rc)\n'''\n            auditjs=r\"\"\"const assert=require('node:assert/strict');\nconst Arborist=require('/installer/node_modules/@npmcli/arborist');\nconst fs=require('node:fs');\n(async()=>{\n const scope=process.argv[2];assert.ok(['production','full'].includes(scope));\n const lock=JSON.parse(fs.readFileSync('/graph/package-lock.json','utf8'));\n const arb=new Arborist({path:'/graph',registry:'http://127.0.0.1:18765/',auditRegistry:'http://127.0.0.1:18765/',\n  cache:'/tmp/audit-cache',audit:true,offline:false,packageLock:true,ignoreScripts:true,fix:false,\n  workspacesEnabled:true,workspaces:[],omit:scope==='production'?['dev']:[],\n  fetchRetries:0,fetchTimeout:45000,allowGit:'none',allowFile:'none',allowDirectory:'none'});\n const report=await arb.audit({fix:false});\n assert.ok(report&&!report.error&&report.report&&typeof report.report==='object'&&!Array.isArray(report.report),'missing real advisory response');\n assert.equal(report.tree.inventory.size,Object.keys(lock.packages).length,'virtual lock inventory differs');\n const data=report.toJSON();\n assert.equal(data.metadata.vulnerabilities.total,Object.keys(data.vulnerabilities).length);\n console.log(JSON.stringify({report:data,bulk:report.prepareBulkData(),registryResponse:report.report}));\n})().catch(e=>{console.error(e);process.exitCode=1;});\n\"\"\"\n            relayfile=SCRATCH/\"registry-relay.py\"\n            auditfile=SCRATCH/\"direct-audit.cjs\"\n            relayfile.write_text(relay)\n            compile(relay,str(relayfile),\"exec\")\n            auditfile.write_text(auditjs)\n            (E/\"registry-relay.py\").write_text(relay)\n            (E/\"direct-audit.cjs\").write_text(auditjs)\n            comparisons={}\n            def normalized(obj):\n                return {\"counts\":obj[\"metadata\"][\"vulnerabilities\"],\n                   \"packages\":{name:{\"severity\":v[\"severity\"],\"nodes\":sorted(v[\"nodes\"]),\n                       \"via\":sorted(str(x[\"source\"]) if isinstance(x,dict) else \"meta:\"+x for x in v[\"via\"])}\n                   for name,v in obj[\"vulnerabilities\"].items()}}\n            try:\n                with RegistryServer(sockpath,RegistryHandler) as server:\n                    thread=threading.Thread(target=server.serve_forever,daemon=True)\n                    thread.start()\n                    try:\n                        for label,target in targets.items():\n                            hashes={n:digest(target/n) for n in PINS}\n                            for scope in (\"production\",\"full\"):\n                                k=label+\"-\"+scope\n                                before_requests=len(traffic)\n                                _,out=command(k+\"-direct-audit\",base+[\"--ro-bind\",str(proposed),\"/installer\",\n                                    \"--ro-bind\",str(target),\"/graph\",\"--ro-bind\",str(bridge),\"/bridge\",\n                                    \"--ro-bind\",str(relayfile),\"/relay.py\",\"--ro-bind\",str(auditfile),\"/audit.cjs\",\n                                    \"--chdir\",\"/tmp\",\"/usr/bin/python3\",\"-I\",\"-B\",\"/relay.py\",scope],\n                                    SCRATCH,env,seconds=270)\n                                obj=load(out)\n                                calls=traffic[before_requests:]\n                                need(sum(x[\"method\"]==\"POST\" and x[\"path\"]==endpoint and x[\"status\"]==200 for x in calls)==1 and\n                                     not any(x[\"status\"]>=400 for x in calls),\"direct audit registry receipt differs\")\n                                need(isinstance(obj[\"bulk\"],dict) and obj[\"bulk\"],\"empty direct audit inventory\")\n                                aa=normalized(obj[\"report\"])\n                                historical_report=historical_reports[k]\n                                bb=historical_report[\"normalized\"]\n                                canon=lambda p:{name:sorted(set(versions)) for name,versions in p.items()}\n                                need(canon(obj[\"bulk\"])==canon(historical_report[\"bulk\"]),\"exact audit inventory differs: \"+k)\n                                def direct_ids(v):\n                                    return {x for p in v[\"packages\"].values() for x in p[\"via\"] if not x.startswith(\"meta:\")}\n                                if label==\"baseline\":\n                                    passed=aa[\"counts\"][\"total\"]>0 and bool(direct_ids(aa)&direct_ids(bb))\n                                else:\n                                    passed=not aa[\"packages\"] and all(c==0 for c in aa[\"counts\"].values())\n                                comparisons[k]={\"fresh\":aa,\"historical_R3\":bb,\"pass\":passed,\n                                    \"historical_equal\":aa==bb,\"registry_requests\":len(calls),\"inventory_equal\":True}\n                                write(\"direct-audit-comparison.json\",comparisons)\n                            need(hashes=={n:digest(target/n) for n in PINS},\"direct audit altered lock\")\n                    finally:\n                        server.shutdown()\n                        thread.join(timeout=5)\n            finally:\n                os.close(fd)\n                write(\"direct-audit-registry-traffic.json\",traffic)\n            need(len(comparisons)==8 and all(v[\"pass\"] for v in comparisons.values()),\"fresh direct audit or positive control gate failed\")\n            return {\"status\":\"PASS\",\"reports\":8,\"positive_baseline_scopes\":2,\"zero_candidate_scopes\":6,\n                    \"full_npm_cli_used_for_candidate_audit\":False,\"network_namespace_preserved\":True,\n                    \"scope\":\"fresh direct audit, exact R3 projected inventory and historical positive controls; no fresh npm comparison\"}\n        attempt(\"direct-arborist-audit\",direct_audit)\n        RESULT[\"stages\"][\"independent-bootstrap\"]={\"status\":\"PASS\",\"packages\":113,\"tree_entries\":len(a),\n              \"candidate_full_npm_cli_used\":False,\"virtual_graphs\":2,\"scope\":\"direct bootstrap and virtual lock loading\"}\n        need(RESULT[\"stages\"][\"direct-arborist-audit\"][\"status\"]==\"PASS\",\"fresh direct audit blocks build\")\n        return proposed\n\n\n    p=bootstrap()\n    script=INPUTS/\"install.cjs\"\n    # Cold acquisition directly from the locked registry URLs. The graph\n    # excludes only the exact accepted platform omissions/bundled entries.\n    content=SCRATCH/\"application-content\"\n    content.mkdir()\n    requests={}\n    expected_omissions=set(policy[\"webui_optional_omissions\"])\n    for graph,files in ((\"manager\",mgr),(\"webui\",web)):\n        for loc,v in json.loads(files[\"package-lock.json\"])[\"packages\"].items():\n            if not loc or v.get(\"inBundle\") or (graph==\"webui\" and loc in expected_omissions):\n                continue\n            u=urlsplit(v.get(\"resolved\",\"\"))\n            need(u.scheme==\"https\" and u.netloc==\"registry.npmjs.org\" and not u.query and not u.fragment and u.path.endswith(\".tgz\"),\"nonregistry application tarball\")\n            choices=[base64.b64decode(x.removeprefix(\"sha512-\"),validate=True).hex() for x in v[\"integrity\"].split() if x.startswith(\"sha512-\")]\n            need(len(choices)==1 and re.fullmatch(r\"[a-f0-9]{128}\",choices[0]),\"application SHA512 differs\")\n            h=choices[0]\n            rel=Path(\"sha512\",h[:2],h[2:4],h[4:]).as_posix()\n            requests.setdefault(rel,(h,v[\"resolved\"]))\n    need(set(requests)==set(policy[\"application_cache\"]) and len(requests)==1503,\"application cache membership differs\")\n    verified={}\n    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:\n        jobs={pool.submit(acquire,url,h,\"sha512\",content/rel,64*1024*1024):rel for rel,(h,url) in requests.items()}\n        for future in concurrent.futures.as_completed(jobs):\n            rel=jobs[future]\n            q=future.result()\n            verified[rel]={\"algorithm\":\"sha512\",\"digest\":requests[rel][0],\"bytes\":q.stat().st_size}\n    need(verified==policy[\"application_cache\"],\"application cache identity differs\")\n    write(\"application-cache-integrity.json\",verified)\n    RESULT[\"stages\"][\"cold-cache\"]={\"status\":\"PASS\",\"application_tarballs\":len(verified),\"installer_tarballs\":112}\n    def release_packaging():\n        need(shutil.disk_usage(ROOT).free>=5*1024**3,\"less than 5 GiB free before release build\")\n        checkout=REPO\n        need(not any((checkout/q).exists() for q in (\"nni_node\",\".locked-production\",\"ts/nni_manager/node_modules\",\"ts/nni_manager/dist\",\"ts/webui/node_modules\",\"ts/webui/build\")),\"release source must be clean\")\n        buildvenv=runner/\"build-python\"\n        command(\"release-build-venv\",[\"/usr/bin/python3\",\"-m\",\"venv\",buildvenv],runner,env,seconds=180)\n        command(\"release-build-python-deps\",[buildvenv/\"bin/python\",\"-m\",\"pip\",\"install\",\"--only-binary=:all:\",\"--no-deps\",\n             \"setuptools==84.2.1\",\"wheel==0.48.0\",\"packaging==26.4\",\"requests==2.34.2\",\"certifi==2026.11.20\",\n             \"charset-normalizer==3.5.3\",\"idna==3.22\",\"urllib3==2.8.1\"],runner,env,seconds=300)\n        command(\"release-build-pip-check\",[buildvenv/\"bin/python\",\"-m\",\"pip\",\"check\"],runner,env)\n        command(\"release-build-pip-freeze\",[buildvenv/\"bin/python\",\"-m\",\"pip\",\"freeze\"],runner,env)\n        out=runner/\"release-out\"\n        out.mkdir()\n        # Release inputs are written after fresh manager control installs.\n        (out/\"passwd\").write_text(\"root:x:0:0:root:/root:/bin/sh\\nrunner:x:\"+str(os.getuid())+\":\"+str(os.getgid())+\":runner:/home/runner:/bin/sh\\n\")\n        (out/\"group\").write_text(\"root:x:0:\\nrunner:x:\"+str(os.getgid())+\":\\n\")\n        cache=runner/\"release-cache\"\n        (cache/\"_cacache/content-v2\").mkdir(parents=True)\n        bwrap=shutil.which(\"bwrap\",path=\"/usr/bin:/bin\")\n        need(bwrap,\"bubblewrap missing\")\n        base=[bwrap,\"--unshare-all\",\"--die-with-parent\",\"--new-session\",\"--clearenv\",\"--ro-bind\",\"/usr\",\"/usr\"]\n        for q in (\"/bin\",\"/lib\",\"/lib64\",\"/sbin\"):\n            if Path(q).exists():\n                base+=([\"--symlink\",os.readlink(q),q] if Path(q).is_symlink() else [\"--ro-bind\",q,q])\n        base+=[\"--proc\",\"/proc\",\"--dev\",\"/dev\",\"--tmpfs\",\"/tmp\",\"--dir\",\"/home\",\"--dir\",\"/home/runner\",\n            \"--dir\",\"/etc\",\"--ro-bind\",str(out/\"passwd\"),\"/etc/passwd\",\"--ro-bind\",str(out/\"group\"),\"/etc/group\",\n            \"--dir\",\"/etc/alternatives\",\"--ro-bind\",str(node_root),\"/toolchain\",\"--ro-bind\",str(p),\"/installer\",\n            \"--ro-bind\",str(script),\"/install.cjs\",\"--bind\",str(checkout),\"/source\",\"--bind\",str(out),\"/out\",\n            \"--bind\",str(cache),\"/cache\",\"--ro-bind\",str(content),\"/cache/_cacache/content-v2\",\n            \"--ro-bind\",str(buildvenv),\"/venv\",\"--chdir\",\"/source\",\"--setenv\",\"HOME\",\"/home/runner\",\n            \"--setenv\",\"TMPDIR\",\"/tmp\",\"--setenv\",\"PATH\",\"/out/bin:/usr/bin:/bin\",\"--setenv\",\"LANG\",\"C.UTF-8\",\n            \"--setenv\",\"NNI_RELEASE\",\"999.0.0\",\"--setenv\",\"NNI_LOCKED_RELEASE\",\"1\",\n            \"--setenv\",\"CI\",\"true\",\"--setenv\",\"BROWSERSLIST_IGNORE_OLD_DATA\",\"1\",\"--setenv\",\"PYTHONDONTWRITEBYTECODE\",\"1\"]\n        compilers={}\n        for name,var in ((\"gcc\",\"CC\"),(\"g++\",\"CXX\")):\n            real=(Path(\"/usr/bin\")/name).resolve(strict=True)\n            need(real.is_relative_to(Path(\"/usr/bin\")) and real.is_file() and os.access(real,os.X_OK),\"compiler unavailable\")\n            compilers[name]={\"path\":str(real),\"sha256\":digest(real)}\n            base+=[\"--setenv\",var,str(real)]\n        for alias,name in ((\"cc\",\"gcc\"),(\"c++\",\"g++\")):\n            q=Path(\"/usr/bin\")/alias\n            if q.is_symlink() and os.path.abspath(q.parent/os.readlink(q))==\"/etc/alternatives/\"+alias:\n                base+=[\"--symlink\",compilers[name][\"path\"],\"/etc/alternatives/\"+alias]\n        write(\"release-compilers.json\",compilers)\n        release_trees=dict(accepted_trees)\n        write(\"release-tree-pins.json\",release_trees)\n        (out/\"release-inputs.json\").write_text(json.dumps({\"trees\":release_trees,\"manager\":{n:sha(v) for n,v in mgr.items()},\n             \"webui\":{n:sha(v) for n,v in web.items()},\"node_sha256\":digest(node)}))\n        # The prototype creates failing npm/npx PATH shims; these guard\n        # accidental use, not malicious code with an absolute CLI path.\n        command(\"release-build-ts\",base+[\"/venv/bin/python\",\"setup.py\",\"build_ts\"],checkout,env,seconds=4800)\n        log=(E/\"release-build-ts.stdout\").read_text()\n        build_receipts=verify_build_receipts(log,(E/\"release-build-ts.stderr\").read_text(),release_trees)\n        write(\"release-build-receipts.json\",build_receipts)\n        RESULT[\"stages\"][\"locked-build-ts\"]={\"status\":\"PASS\",\"three_exact_trees\":True,\"native_builds\":4,\n            \"native_loads\":2,\"manager_webui_compiled\":True,\"actual_entrypoint\":True,\"stage_verified\":False}\n        stage=checkout/\"nni_node\"\n        need(stage.is_dir() and not stage.is_symlink(),\"release stage missing\")\n        for target,files in ((checkout/MANAGER,mgr),(checkout/\"ts/webui\",web)):\n            need(all((target/n).read_bytes()==raw for n,raw in files.items()),\"source application lock changed\")\n        for path,h in policy[\"source_sha256\"].items():\n            need(digest(checkout/path)==h,\"source modified during build\")\n        lock=json.loads(mgr[\"package-lock.json\"])\n        staged_lock=load(stage/\"package-lock.json\")\n        staged_lock[\"version\"]=lock[\"version\"]\n        staged_lock[\"packages\"][\"\"][\"version\"]=lock[\"packages\"][\"\"][\"version\"]\n        need(staged_lock==lock,\"staged lock changed beyond root release version\")\n        staged_manifest=load(stage/\"package.json\")\n        staged_manifest[\"version\"]=json.loads(mgr[\"package.json\"])[\"version\"]\n        need(staged_manifest==json.loads(mgr[\"package.json\"]),\"staged manifest changed beyond release version\")\n        checked=0\n        for loc,v in lock[\"packages\"].items():\n            if not loc: continue\n            q=stage/loc/\"package.json\"\n            if v.get(\"dev\"):\n                need(not q.exists(),\"development package in release stage\")\n            else:\n                need(q.is_file() and load(q)[\"version\"]==v[\"version\"],\"production version differs\")\n                checked+=1\n        need(checked==193,\"production count differs\")\n        static=stage/\"static\"\n        inventory=[{\"path\":q.relative_to(static).as_posix(),\"sha256\":digest(q),\"bytes\":q.stat().st_size} for q in sorted(static.rglob(\"*\")) if q.is_file() and not q.is_symlink()]\n        need(len(inventory)==84,\"WebUI output count differs\")\n        sw=(static/\"service-worker.js\").read_text()\n        large=[x[\"path\"] for x in inventory if x[\"path\"].startswith(\"static/\") and x[\"path\"].endswith(\".js\") and x[\"bytes\"]>2*1024*1024]\n        need(large and all(x in sw for x in large) and \"index.html\" in sw,\"WebUI precache differs\")\n        write(\"release-webui-inventory.json\",inventory)\n        RESULT[\"stages\"][\"locked-build-ts\"][\"stage_verified\"]=True\n        return {\"status\":\"PASS\",\"actual_build_ts\":True,\"production_versions\":193,\"webui_files\":84,\n                \"three_exact_trees\":True,\"full_npm_cli_invoked_by_prototype\":False}\n\n    if not args.prepare_only:\n        RESULT[\"stages\"][\"locked-release\"]=release_packaging()\n    RESULT[\"status\"]=\"PASS\"\nexcept Exception as exc:\n    RESULT[\"errors\"].append(str(exc))\n    print(\"INCOMPLETE:\",str(exc),flush=True)\nfinally:\n    write(\"summary.json\",RESULT)\nraise SystemExit(0 if RESULT[\"status\"]==\"PASS\" else 1)\n"
CI_PROPOSAL = "#!/usr/bin/env bash\n# Copyright (c) Microsoft Corporation.\n# Licensed under the MIT license.\n# CI-only disposable source checkout; never execute on a maintainer checkout.\nset -euo pipefail\n[[ \"${GITHUB_ACTIONS:-}\" == true && \"${RUNNER_OS:-}\" == Linux ]]\nrepo=$(git rev-parse --show-toplevel)\nwork=\"$repo/ts/nni_manager\"\npipeline=\"${NNI_LOCKED_PIPELINE_OUTPUT:?}\"\nnode_root=\"$pipeline/work/node-minimal\"\nnode=\"$node_root/bin/node\"\npython=\"${NNI_FINAL_PYTHON:?}\"\nout=\"${NNI_FINAL_OUTPUT:?}\"\n[[ \"$out\" == \"$RUNNER_TEMP/\"* && \"$python\" == \"$RUNNER_TEMP/\"* && \"$pipeline\" == \"$RUNNER_TEMP/\"* ]]\n[[ ! -e \"$out\" && ! -L \"$out\" ]]\nmkdir \"$out\"\ntest -x \"$python\"\ntest \"$( \"$node\" --version )\" = v24.23.0\ntest ! -e \"$node_root/lib/node_modules/npm\"\n\"$python\" -I -B - \"$pipeline/evidence/summary.json\" <<'PY'\nimport json,sys\nfrom pathlib import Path\ns=json.loads(Path(sys.argv[1]).read_text())\nassert s[\"status\"]==\"PASS\" and not s[\"errors\"]\nfor label in (\"minimal-node\",\"independent-bootstrap\",\"direct-arborist-audit\",\"cold-cache\",\"locked-build-ts\",\"locked-release\"):\n    assert s[\"stages\"][label][\"status\"]==\"PASS\",label\nassert s[\"stages\"][\"locked-build-ts\"][\"stage_verified\"]\nassert s[\"stages\"][\"locked-build-ts\"][\"native_builds\"]==4\nassert s[\"stages\"][\"direct-arborist-audit\"][\"zero_candidate_scopes\"]==6\nprint(\"LOCKED_PIPELINE_CI_INPUTS PASS\")\nPY\nmkdir \"$out/bin\"\nfor x in npm npx; do\n    printf '#!/bin/sh\\nprintf \"FULL_NPM_CLI_FORBIDDEN_IN_CI\\\\n\" >&2\\nexit 99\\n' > \"$out/bin/$x\"\n    chmod 700 \"$out/bin/$x\"\ndone\nexport PATH=\"$out/bin:$node_root/bin:$(dirname \"$python\"):/usr/bin:/bin\"\nexport PYTHONPATH=\"$repo\" PYTHONDONTWRITEBYTECODE=1\ncd \"$work\"\ntest -f dist/main.js\ntest -f \"$repo/nni_node/main.js\"\n\"$node\" - <<'JS'\nconst assert=require('node:assert/strict');\nconst fs=require('node:fs');\nconst lock=require('./package-lock.json');\nlet full=0,prod=0;\nfor(const [loc,pkg] of Object.entries(lock.packages)){\n  if(!loc)continue;\n  assert.equal(JSON.parse(fs.readFileSync(loc+'/package.json')).version,pkg.version);\n  full++;\n  const target='../../nni_node/'+loc+'/package.json';\n  if(pkg.dev)assert.ok(!fs.existsSync(target),loc);\n  else {assert.equal(JSON.parse(fs.readFileSync(target)).version,pkg.version,loc);prod++;}\n}\nassert.equal(full,527);assert.equal(prod,193);\nJS\n# Only loopback is available; namespace creation is privileged, test code is not.\n# The explicit environment contains no GitHub credentials or inherited secrets.\nisolated() {\n    local label=$1 seconds=$2; shift 2\n    local h=\"$out/$label-home\" t=\"$out/$label-tmp\" fixture=none\n    if [[ \"$label\" == ipv4-route ]]; then fixture=ipv4-route; fi\n    mkdir \"$h\" \"$t\"\n    sudo timeout --kill-after=10s \"${seconds}s\" unshare --net --pid --fork --mount-proc --kill-child -- \\\n      /bin/bash -c '\n        set -euo pipefail\n        /usr/sbin/ip link set lo up\n        test \"$(/usr/sbin/ip -o link show | wc -l)\" = 1\n        test -z \"$(/usr/sbin/ip -4 route show default)\"\n        test -z \"$(/usr/sbin/ip -6 route show default)\"\n        uid=$1; gid=$2; fixture=$3; shift 3\n        if [[ \"$fixture\" == ipv4-route ]]; then\n          /usr/sbin/ip -4 route add 192.0.2.0/32 dev lo src 127.0.0.1\n          /usr/sbin/ip -4 route get 192.0.2.0 | grep -Eq \"dev lo .*src 127[.]0[.]0[.]1\"\n          test \"$(/usr/sbin/ip -o link show | wc -l)\" = 1\n          test -z \"$(/usr/sbin/ip -4 route show default)\"\n          test -z \"$(/usr/sbin/ip -6 route show default)\"\n        else\n          test \"$fixture\" = none\n        fi\n        exec /usr/bin/setpriv --reuid \"$uid\" --regid \"$gid\" --clear-groups --no-new-privs \\\n          /usr/bin/env -i \"$@\"\n      ' bash \"$(id -u)\" \"$(id -g)\" \"$fixture\" \\\n      \"HOME=$h\" \"TMPDIR=$t\" \"PATH=$PATH\" \"LANG=C.UTF-8\" \"LC_ALL=C.UTF-8\" \\\n      \"PYTHONPATH=$repo\" PYTHONDONTWRITEBYTECODE=1 \"NNI_TEST_HOME=$h\" \"NNI_TEST_PYTHON=$python\" \\\n      CI_CHECK_FAIL=ssh2 \"$@\"\n}\nrc=0\necho \"STAGE lint-launcher-durable\"\nisolated lint 300 \"$node\" node_modules/eslint/bin/eslint.js . --ext .ts --max-warnings=0 || rc=1\nisolated launcher 90 \"$node\" --test test/run.test.js || rc=1\n# Exercise the upgraded nyc/Mocha integration and real TS coverage, in the same\n# loopback-only sandbox. All existing per-file and HPO gates remain mandatory.\necho \"STAGE coverage-compatibility\"\nif isolated coverage 300 \"$node\" test/run.js nyc --temp-dir \"$out/coverage-raw\" \\\n    --report-dir \"$out/coverage\" --reporter=json --reporter=cobertura --reporter=text-summary \\\n    \"$node\" node_modules/mocha/bin/mocha.js test/common/execCommand.test.ts; then\n    \"$python\" -I -B - \"$out/coverage\" <<'PY' || rc=1\nimport json\nfrom pathlib import Path\nimport sys\nimport xml.etree.ElementTree as ET\nroot = Path(sys.argv[1])\nreport = json.loads((root / \"coverage-final.json\").read_text())\nmatches = [v for k, v in report.items() if k.endswith(\"/common/exec_command.ts\")]\nassert len(matches) == 1 and any(v > 0 for v in matches[0][\"s\"].values()), \"missing executed TS coverage\"\nxml = ET.parse(root / \"cobertura-coverage.xml\").getroot()\nassert xml.tag == \"coverage\" and int(xml.attrib[\"lines-covered\"]) > 0, \"empty Cobertura coverage\"\nprint(\"COVERAGE_COMPATIBILITY PASS\")\nPY\nelse\n    rc=1\nfi\nmkdir \"$out/durable\"\nisolated durable 3000 \"$python\" -I -B test/integration/httpMigration/run.py \"$node\" \"$out/durable\" || rc=1\n\n# Run repository tests in separate isolated processes to avoid shared global state.\n# import_all is a coverage-only import shim, not a test. The existing Kubeflow\n# test silently returns without a real cluster; keep live applicability OPEN.\nindex=0\nwhile IFS= read -r -d '' file; do\n    case \"$file\" in\n      test/core/import_all.test.ts) echo \"Coverage-only shim: $file\"; continue;;\n      test/training_service/kubeflowTrainingService.test.ts)\n        echo \"LIVE_CLUSTER_REQUIRED (not counted): $file\"; continue;;\n    esac\n    index=$((index+1))\n    label=$(printf 'suite-%03d' \"$index\")\n    if [[ \"$file\" == test/common/getIpv4Address.test.ts ]]; then label=ipv4-route; fi\n    echo \"SUITE $label $file\"\n    status=0\n    isolated \"$label\" 360 \"$node\" test/run.js mocha \"$file\" > \"$out/$label.stdout\" 2> \"$out/$label.stderr\" || status=$?\n    cat \"$out/$label.stdout\" \"$out/$label.stderr\"\n    printf '%s\\t%s\\t%s\\n' \"$label\" \"$file\" \"$status\" >> \"$out/suites.tsv\"\n    echo \"SUITE_EXIT $label $status\"\n    if [[ \"$status\" != 0 ]]; then rc=1; fi\n    plain=$(sed -E 's/\\x1B\\[[0-9;]*m//g' \"$out/$label.stdout\")\n    if ! grep -Eq '[1-9][0-9]* passing' <<< \"$plain\" ||\n       grep -Eq '[1-9][0-9]* (pending|failing)' <<< \"$plain\"; then rc=1; fi\ndone < <(find test -type f -name '*.test.ts' -print0 | sort -z)\n\ncd \"$repo\"\necho \"STAGE real-hpo\"\nisolated real-hpo 300 \"$python\" \"$work/test/integration/httpMigration/hpo-smoke.py\" \"$out/hpo\" || rc=1\ngit diff --exit-code\nprintf 'Manager suite files executed: %s\\n' \"$index\"\necho \"Source CI and prior separately accepted wheel/browser scope; live provider/cluster/storage applicability remains open.\"\nexit \"$rc\"\n"
WORKFLOW_PROPOSAL = "name: Modernization manager acceptance\n\non:\n  pull_request:\n    branches:\n      - modernization/python-compatibility\n  workflow_dispatch:\n\npermissions:\n  contents: read\n\njobs:\n  manager:\n    name: Manager / Python ${{ matrix.python-version }}\n    runs-on: ubuntu-24.04\n    timeout-minutes: 90\n    strategy:\n      fail-fast: false\n      matrix:\n        python-version: ['3.11', '3.14']\n    steps:\n      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1\n        with:\n          persist-credentials: false\n          fetch-depth: 0\n      - uses: actions/setup-python@6d4fd22b20465ccc0f7354476588e8df7c9ca0e0 # v7.1.0\n        with:\n          python-version: ${{ matrix.python-version }}\n      - name: Prepare isolated Python and system sandbox prerequisites\n        run: |\n          sudo apt-get update\n          sudo apt-get install -y bubblewrap python3-venv\n          python -m venv \"$RUNNER_TEMP/nni-manager-python\"\n          \"$RUNNER_TEMP/nni-manager-python/bin/python\" -m pip install -r dependencies/required.txt pytest==9.2.0\n          \"$RUNNER_TEMP/nni-manager-python/bin/python\" -m pip check\n          \"$RUNNER_TEMP/nni-manager-python/bin/python\" -m pip freeze\n      - name: Independent bootstrap, direct audits, locked native and application build\n        run: |\n          /usr/bin/python3 -I -B modernization/environment/locked_pipeline.py \\\n            --qualification --repo \"$PWD\" --output \"$RUNNER_TEMP/nni-locked-pipeline\"\n      - name: Manager lint, coverage, durable suites and real HPO\n        env:\n          NNI_FINAL_PYTHON: ${{ runner.temp }}/nni-manager-python/bin/python\n          NNI_FINAL_OUTPUT: ${{ runner.temp }}/nni-manager-results\n          NNI_LOCKED_PIPELINE_OUTPUT: ${{ runner.temp }}/nni-locked-pipeline\n        run: bash ts/nni_manager/test/integration/httpMigration/ci-final.sh\n      - name: Report direct audit and build receipts\n        if: ${{ !cancelled() }}\n        shell: bash\n        run: |\n          set -euo pipefail\n          root=\"$RUNNER_TEMP/nni-locked-pipeline/evidence\"\n          test -f \"$root/summary.json\"\n          cat \"$root/summary.json\"\n          for file in release-build-receipts.json bootstrap-tree-equivalence.json release-build-ts.stdout release-build-ts.stderr; do\n            if [[ -f \"$root/$file\" ]]; then cat \"$root/$file\"; fi\n          done\n          for file in \"$root\"/{installer,manager,webui,baseline}-{production,full}-direct-audit.stdout; do\n            if [[ -f \"$file\" ]]; then\n              echo \"$file\"\n              python - \"$file\" <<'PY'\n          import json,sys\n          from pathlib import Path\n          o=json.loads(Path(sys.argv[1]).read_text())[\"report\"]\n          print(json.dumps({\"counts\":o[\"metadata\"][\"vulnerabilities\"],\"vulnerabilities\":o[\"vulnerabilities\"]},sort_keys=True))\n          PY\n            fi\n          done\n"

try:
    hist=historical()
    before=snapshot()
    write("historical-before.json",hist)
    write("repository-before.json",before)
    need(git("status","--porcelain=v1","-z","--untracked-files=all")==b"","local checkout is not clean")
    raw=ROOT/PRIOR[-1][0]
    prev=load(safe(raw,"evidence/summary.json"))
    need(blob(safe(raw,"driver.py").read_bytes())=="0614e912efcbd939441a17c13cb8da54f52925a4" and
         prev["head"]==PARENT and prev["preservation"]=="PASS" and not prev["errors"],"R3 identity differs")
    for label in ("minimal-node","independent-bootstrap","direct-arborist-audit","locked-build-ts","new-wheel-verified","wheel-build-install","installed-runtime"):
        need(prev["stages"][label]["status"]=="PASS","R3 gate differs: "+label)
    need(prev["stages"]["locked-build-ts"]["stage_verified"] and prev["stages"]["installed-runtime"]["installed_hpo"] and
         prev["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6,"R3 receipts differ")
    for c in prev["commands"]:
        need(c["exit"]==0 and all(digest(safe(raw,"evidence/"+c["label"]+"."+stream))==c[stream+"_sha256"] for stream in ("stdout","stderr")),"R3 command receipt differs")
    wheel=load(safe(raw,"evidence/release-wheel-identity.json"))
    need(wheel["sha256"]=="fff6a35645698b1511cd8d99fccd9acf752141c210bb94527f65ce1bb7cf0a4d" and
         wheel["bytes"]==77600661 and wheel["members"]==11303,"R3 wheel receipt differs")
    reference(safe(ROOT,wheel["retained_archive"]),wheel["sha256"])
    r14=ROOT/"milestone8-release-packaging-r14-v_to2uzn"
    r2dir=ROOT/"milestone7-integrated-wheel-browser-r2-jx9zqybp"
    pub=ROOT/"milestone9-application-publication-qq9tnnmi"
    ps=load(safe(pub,"evidence/summary.json"))
    need(ps["candidate"]==ps["remote_after"]==PARENT,"published parent differs")
    files={}
    prefix="modernization/environment/"
    ip=prefix+"locked-inputs/"
    files[prefix+"locked_pipeline.py"]=PIPELINE.encode()
    files[prefix+"locked_release.py"]=safe(raw,"evidence/locked_release-proposed.py").read_bytes()
    files["setup_ts.py"]=safe(raw,"evidence/setup_ts-proposed.py").read_bytes()
    files[CI]=CI_PROPOSAL.encode()
    files[".github/workflows/modernization-manager.yml"]=WORKFLOW_PROPOSAL.encode()
    for path,oid in ((CI,"1c2fde7616b9c1eeda41e898e5d954e603065f69"),(".github/workflows/modernization-manager.yml","eb2225254fccef10e0d7686fdd4268eaba5a6e80"),("setup_ts.py",SOURCE_PINS["setup_ts.py"])):
        need(blob(git("show",PARENT+":"+path))==oid,"parent source differs: "+path)
    for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
        data=safe(r14,"evidence/arborist10-r9-exact/"+n).read_bytes()
        need(sha(data)==h,"installer input differs")
        files[ip+n]=data
    files[ip+"pacote-fetcher.js"]=safe(r14,"evidence/pacote-fetcher-patched.js").read_bytes()
    need(sha(files[ip+"pacote-fetcher.js"])=="011b18b367fcdb77183ef23758a9b602cb824651d43f01fcbc887e17131cd44b","adapter differs")
    files[ip+"install.cjs"]=safe(raw,"evidence/locked-installer-proposal.cjs").read_bytes()
    def normalized(obj):
        return {"counts":obj["metadata"]["vulnerabilities"],
                "packages":{name:{"severity":v["severity"],"nodes":sorted(v["nodes"]),
                  "via":sorted(str(x["source"]) if isinstance(x,dict) else "meta:"+x for x in v["via"])}
                  for name,v in obj["vulnerabilities"].items()}}
    projections={}
    for label in ("installer","manager","webui","baseline"):
        for scope in ("production","full"):
            k=label+"-"+scope
            obj=load(safe(raw,"evidence/"+k+"-direct-audit.stdout"))
            projections[k]={"bulk":obj["bulk"],"normalized":normalized(obj["report"])}
            need((projections[k]["normalized"]["counts"]["total"]>0)==(label=="baseline"),"R3 audit disposition differs")
    files[ip+"audit-projections.json"]=(json.dumps(projections,sort_keys=True,indent=2)+"\n").encode()
    graph=load(safe(raw,"evidence/release-application-inputs.json"))
    source_sha={path:row["sha256"] for path,row in ps["paths"].items()}
    for path,h in source_sha.items():
        need(sha(git("show",PARENT+":"+path))==h,"published source differs: "+path)
    source_sha.update({path:sha(files[path]) for path in ("setup_ts.py",prefix+"locked_release.py")})
    source_sha["setup.py"]=sha(git("show",PARENT+":setup.py"))
    policy={"scope":"qualification-only-linux-x86_64","input_sha256":{n:sha(files[ip+n]) for n in ("package.json","package-lock.json","pacote-fetcher.js","install.cjs","audit-projections.json")},
          "source_sha256":source_sha,"application":{k:graph[k] for k in ("manager","webui")},
          "trees":load(safe(raw,"evidence/release-tree-pins.json")),
          "bootstrap_sha256":"3248a1c86a75e16d3f5742479345f41084a08b451659a91a5ef8dd05c84dfedc",
          "node_archive_sha256":ARCHIVE_SHA,
          "webui_optional_omissions":load(safe(r2dir,"evidence/summary.json"))["stages"]["selected-build"]["optional_omissions"],
          "application_cache":load(safe(raw,"evidence/application-cache-integrity.json"))}
    need(len(policy["application_cache"])==1503,"R3 cache count differs")
    files[ip+"policy.json"]=(json.dumps(policy,sort_keys=True,indent=2)+"\n").encode()
    files[prefix+"LOCKED-TOOLCHAIN.md"]=b"""# Locked Linux qualification toolchain

This candidate replaces npm CLI use in the modernization manager CI workflow only.
It uses exact source-controlled locks and adapter, cold SHA-verified public registry
acquisition, a minimal pinned Node binary/headers, isolated direct Arborist audits
and installations, the previously qualified locked build_ts helper and the existing
manager test matrix. The historical vulnerable baseline is a positive control.
The application graph and installed tree fingerprints are deliberately pinned;
dependency updates require review and regeneration of the policy.

Run only in a clean disposable Linux x86_64 checkout:

    /usr/bin/python3 -I -B modernization/environment/locked_pipeline.py --qualification --repo "$PWD" --output /absolute/fresh/output

The output path must be outside the checkout. Use --prepare-only to test acquisition
and audits without compiling. Requires Python 3.11+, bubblewrap, GCC/G++, local
Node headers (acquired by the runner), Python venv, and network access to the
public npm registry and nodejs.org. Build Python dependencies are separately
version-pinned, not a fully hash-locked Python supply chain.

This is NOT production release authorization. The current qualification binary is
Node 24.23.0, pinned by SHA-256 but not freshly signature-qualified. The opt-in
build_ts helper accepts only the test release version 999.0.0. Legacy development
and other platform paths remain unchanged and are not security-cleared. Do not
publish wheels or enable the default production packaging path until the signed
Node upgrade, packaging/platform policy and all required validation gates pass.
The isolated registry relay is restricted to public advisory and metadata requests.
No full npm CLI is invoked by this candidate; PATH guards prevent accidental
fallback, not arbitrary absolute host executable access. Live provider and cluster
applicability remains open.
"""
    need(len(files)==12,"candidate path count differs")
    for path,data in sorted(files.items()):
        target=E/"proposed-source"/path
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(data)
        if path.endswith(".py"):
            compile(data,path,"exec")
        if path.endswith(".json"):
            json.loads(data)
    # Private Git index: stage exact reviewed source candidate without touching
    # the user's source worktree, then exercise a fresh disposable checkout.
    index=SCRATCH/"private.index"
    private=dict(ENV,GIT_INDEX_FILE=str(index))
    git("read-tree",PARENT,env=private)
    identities={}
    for path,data in sorted(files.items()):
        oid=git("hash-object","-w","--stdin",data=data).decode().strip()
        need(oid==blob(data),"Git blob differs")
        existing=git("ls-tree",PARENT,"--",path).decode().strip()
        mode=existing.split()[0] if existing else "100644"
        need(mode in ("100644","100755"),"unexpected source mode")
        git("update-index","--add","--cacheinfo",mode+","+oid+","+path,env=private)
        identities[path]={"blob":oid,"sha256":sha(data),"bytes":len(data),"mode":mode}
    tree=git("write-tree",env=private).decode().strip()
    need(set(git("diff","--name-only",PARENT,tree).decode().splitlines())==set(files),"candidate scope differs")
    for path,data in files.items():
        need(git("show",tree+":"+path)==data,"candidate tree readback differs")
    commit=git("commit-tree",tree,"-p",PARENT,"-m","ci: qualify independent locked Linux toolchain without npm CLI").decode().strip()
    write("candidate-identities.json",identities)
    RESULT.update(candidate=commit,tree=tree,publication="STAGED_NOT_PUBLISHED")
    checkout=SCRATCH/"qualification-source"
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8","PYTHONDONTWRITEBYTECODE":"1"}
    command("candidate-clone",["/usr/bin/git","-c","core.hooksPath=/dev/null","clone","--shared","--no-checkout","--",REPO,checkout],SCRATCH,env,seconds=300)
    command("candidate-checkout",["/usr/bin/git","-C",checkout,"-c","core.hooksPath=/dev/null","checkout","--detach",commit],SCRATCH,env,seconds=300)
    command("candidate-ci-shell-syntax",["/bin/bash","-n",checkout/CI],checkout,env,seconds=30)
    # Validate the workflow as YAML when system PyYAML is available. The
    # accepted source Python wheelhouse provides the exact fallback.
    import importlib.util
    if importlib.util.find_spec("yaml") is not None:
        import yaml
        wf=yaml.safe_load(files[".github/workflows/modernization-manager.yml"])
        need(wf["jobs"]["manager"]["strategy"]["matrix"]["python-version"]==["3.11","3.14"],"CI matrix differs")
    else:
        write("workflow-yaml-check.json",{"status":"NOT_AVAILABLE","reason":"system PyYAML not installed; GitHub workflow parsing remains a gate"})
    out=SCRATCH/"cold-qualification"
    # Retain nested audit and acquisition receipts even on a failed cold
    # run. Never authorize publication on an incomplete child result.
    rc,_=command("cold-source-controlled-prepare",["/usr/bin/python3","-I","-B",checkout/prefix/"locked_pipeline.py",
            "--qualification","--prepare-only","--repo",checkout,"--output",out],checkout,env,seconds=3600,accepted=tuple(range(256)))
    if (out/"evidence").is_dir():
        shutil.copytree(out/"evidence",E/"cold-qualification")
    need(rc==0,"cold-source-controlled-prepare failed (exit "+str(rc)+")")
    cold=load(out/"evidence/summary.json")
    need(cold["status"]=="PASS" and not cold["errors"] and
         all(cold["stages"][k]["status"]=="PASS" for k in ("minimal-node","independent-bootstrap","direct-arborist-audit","cold-cache")),"cold qualification differs")
    need(cold["stages"]["cold-cache"]["application_tarballs"]==1503 and
         cold["stages"]["cold-cache"]["installer_tarballs"]==112 and cold["stages"]["direct-arborist-audit"]["zero_candidate_scopes"]==6,"cold qualification scope differs")
    for c in cold["commands"]:
        need(c["exit"]==0 and all(digest(out/"evidence"/(c["label"]+"."+stream))==c[stream+"_sha256"] for stream in ("stdout","stderr")),"cold command receipt differs")
    RESULT["stages"]["cold-source-controlled-prepare"]={"status":"PASS","application_tarballs":1503,"installer_tarballs":112,
         "direct_audits":8,"full_build_deferred_to_ci":True}
    need(snapshot()==before and historical()==hist and oom()==oom_before and all(digest(p)==h for p,h in reference_files.items()),"preservation before publication differs")
    if os.environ.get("NNI_APPROVE_M9_TOOLCHAIN_CI_PUBLICATION")=="1":
        url=git("remote","get-url","--push","origin").decode().strip()
        need(url in {"https://github.com/2103simon/nni","https://github.com/2103simon/nni.git","git@github.com:2103simon/nni.git","git@github.com:2103simon/nni","ssh://git@github.com/2103simon/nni.git","ssh://git@github.com/2103simon/nni"},"unexpected remote")
        def remote_head():
            row=git("-c","http.version=HTTP/1.1","ls-remote","--refs",url,BRANCH,timeout=180).decode().strip().split()
            need(len(row)==2 and row[1]==BRANCH and re.fullmatch(r"[0-9a-f]{40}",row[0]),"invalid remote readback")
            return row[0]
        RESULT["remote_before"]=remote_head()
        need(RESULT["remote_before"]==PARENT,"topic head changed")
        RESULT["publication"]="PUSH_ATTEMPTED_NOT_VERIFIED"
        (E/"push.stdout").write_bytes(git("-c","http.version=HTTP/1.1","push","--porcelain",url,commit+":"+BRANCH,timeout=180))
        RESULT["remote_after"]=remote_head()
        need(RESULT["remote_after"]==commit,"remote publication differs")
        RESULT["publication"]="PUBLISHED_FOR_CI"
    RESULT["status"]="COLLECTED_NOT_ACCEPTED"
    RESULT["limits"]=["Source-controlled qualification candidate and cold-cache preflight only; full new CI and locked build remain mandatory.",
         "Pinned old Node for qualification only; signed replacement and production packaging policy still open.",
         "Development/non-Linux paths unchanged; no security clearance for them. Live applicability open."]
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
    RESULT["limits"].append("Only explicitly approved draft CI publication; no merge, release or security waiver.")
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
