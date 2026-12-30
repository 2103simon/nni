#!/usr/bin/env python3
"""Milestone 6 R3: router/React compatibility and build-tool remediation; npm rebuild feasibility.
No candidate code execution, publication, lifecycle execution or security waiver.
"""
import hashlib
import base64
import tarfile
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import sys
import urllib.request
import subprocess
import tempfile
import zipfile

os.umask(0o077)
ROOT = Path.home() / "code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
REPO = Path.home() / "code/nni"
PARENT = "53683aa6bd535ec7bc069c559642c3a2f4760d57"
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
RUN = Path(tempfile.mkdtemp(prefix="milestone6-security-r3-", dir=ROOT))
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

def write(name, value):
    (E / name).write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")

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

try:
    hist = historical()
    write("historical-before.json", hist)
    before = snapshot()
    write("repository-before.json", before)
    need(git("rev-parse", PARENT + "^{commit}").decode().strip() == PARENT, "pinned published commit unavailable")
    pub = json.loads(safe(ROOT / PRIOR[-3][0], "summary.json").read_bytes())
    need(pub["publication"] == "PUBLISHED_FOR_CI" and pub["remote_after"] == PARENT and
         pub["preservation"] == "PASS" and pub["approval"] is True and not pub["errors"], "R6 publication receipt differs")
    preflight = load(safe(ROOT / PRIOR[-2][0], "evidence/summary.json"))
    need(preflight["status"] == "COLLECTED_NOT_ACCEPTED" and preflight["preservation"] == "PASS" and preflight["stages"]["webui-clean-install"]["status"] == "PASS" and not preflight["errors"], "preflight disposition differs")
    r2 = load(safe(ROOT / PRIOR[-1][0], "evidence/summary.json"))
    need(r2["status"] == "COLLECTED_NOT_ACCEPTED" and r2["preservation"] == "PASS" and r2["selected_webui_for_review"] == "webui-standalone-npm" and r2["stages"]["selected-webui-install"]["status"] == "PASS" and not r2["errors"], "R2 disposition differs")
    for name, (h, oid) in PINS.items():
        b = git("show", PARENT + ":" + MANAGER + name)
        need(sha(b) == h and blob(b) == oid, "published manager identity differs: " + name)
    sources = {}
    for path, oid in SOURCE_PINS.items():
        b = git("show", PARENT + ":" + path)
        need(blob(b) == oid, "source identity differs: " + path)
        sources[path] = b
    for path, b in sources.items():
        dst = E / "source" / path
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_bytes(b)
    write("source-identities.json", {p: {"blob": blob(b), "sha256": sha(b)} for p, b in sources.items()})
    setup = sources["setup_ts.py"].decode()
    packaging = {
        "node_version_declarations": re.findall(r"^node_version\s*=\s*['\"]([^'\"]+)['\"]", setup, re.M),
        "manager_install_unlocked": "_npm('ts/nni_manager', 'install')" in setup,
        "webui_install_unlocked": "_npm('ts/webui', 'install')" in setup,
        "production_install_unlocked": "_npm(str(prod_path), 'install', '--omit', 'dev')" in setup,
        "production_lock_renamed": "'nni_node/package-lock.lock'" in setup,
        "legacy_extraction_without_integrity_check": "tarball.extractall('toolchain')" in setup,
        "setup_requirements": sources["dependencies/setup.txt"].decode().splitlines(),
        "status": "SOURCE_PREFLIGHT_ONLY",
    }
    write("packaging-preflight.json", packaging)
    RESULT["stages"]["packaging"] = packaging
    home, temp, cache, node_cache = (SCRATCH / n for n in ("home", "tmp", "npm-cache", "node-cache"))
    for p in (home, temp, cache, node_cache):
        p.mkdir()
    user_rc, global_rc = SCRATCH / "user.npmrc", SCRATCH / "global.npmrc"
    user_rc.touch()
    global_rc.touch()
    env = {"HOME": str(home), "TMPDIR": str(temp), "PATH": "/usr/bin:/bin",
           "LANG": "C.UTF-8", "LC_ALL": "C.UTF-8", "PYTHONDONTWRITEBYTECODE": "1",
           "npm_config_userconfig": str(user_rc), "npm_config_globalconfig": str(global_rc),
           "npm_config_cache": str(cache), "npm_config_registry": "https://registry.npmjs.org/",
           "npm_config_ignore_scripts": "true", "npm_config_strict_peer_deps": "true",
           "npm_config_legacy_peer_deps": "false", "npm_config_force": "false",
           "npm_config_fund": "false", "npm_config_update_notifier": "false",
           "npm_config_audit_level": "low", "npm_config_fetch_retries": "2",
           "npm_config_fetch_timeout": "60000"}
    for archive in (REPO / "toolchain/modernization" / ARCHIVE,
                    Path.home() / "code/nni-build/toolchain/modernization" / ARCHIVE):
        if archive.is_file() and not archive.is_symlink() and digest(archive) == ARCHIVE_SHA:
            shutil.copyfile(archive, node_cache / ARCHIVE)
            break
    helper = E / "source/modernization/environment/node_toolchain.py"
    command("verified-toolchain", [sys.executable, "-I", "-B", "-c",
        "import runpy,sys; runpy.run_path(sys.argv[1])['ensure_toolchain'](sys.argv[2])",
        helper, node_cache], SCRATCH, env)
    node_root = node_cache / "node-v24.23.0-linux-x64"
    node = node_root / "bin/node"
    cli = node_root / "lib/node_modules/npm/bin/npm-cli.js"
    env["PATH"] = str(node_root / "bin") + ":/usr/bin:/bin"
    def npm(label, args, cwd, accepted=(0,), seconds=900):
        return command(label, [node, cli, *args], cwd, env, seconds, accepted)
    registry = {}
    def resolve(label, name, spec):
        _, out = npm("versions-" + label, ["view", name + "@" + spec, "version", "--json"], SCRATCH)
        versions = load(out)
        if isinstance(versions, str):
            versions = [versions]
        versions = [v for v in versions if isinstance(v, str) and re.fullmatch(r"\d+\.\d+\.\d+", v)]
        need(versions, "no stable version for " + label)
        version = max(versions, key=lambda x: tuple(map(int, x.split("."))))
        _, out = npm("registry-" + label, ["view", name + "@" + version, "version", "dist.integrity",
                    "dist.tarball", "engines", "dependencies", "peerDependencies", "--json"], SCRATCH)
        info = load(out)
        url = info.get("dist.tarball", "")
        integrity = info.get("dist.integrity", "")
        need(info.get("version") == version and url.startswith("https://registry.npmjs.org/")
             and integrity.startswith("sha512-"), "invalid registry identity: " + label)
        registry[label] = {"name": name, "version": version, "resolved": url,
                           "integrity": integrity, "metadata": info}
        return registry[label]

    # Pin the exact R2 selected graph; retain the unmodified accepted manager.
    reference = SCRATCH / "webui-reference"
    reference.mkdir()
    prior = ROOT / PRIOR[-1][0]
    for name, h, oid in (
        ("package.json","6fd935fabcba5f952882926e241f9ce7b09b151cd82d6c0ee99aa75a919da88c","9e540396e7233924721b6af1b0808a6c5f62a8da"),
        ("package-lock.json","e0d58f9113b672b76cb0b96b53dcf0e0d0856bd5d7f93150460d6f5cbab94de4","bd1134faee3cea03482a85c2e249e139532b024a")):
        b = safe(prior, "evidence/webui-standalone-npm/" + name).read_bytes()
        need(sha(b) == h and blob(b) == oid, "R2 selected graph identity differs: " + name)
        (reference / name).write_bytes(b)
    original, old_lock = load(reference / "package.json"), load(reference / "package-lock.json")
    old_hooks = {k:v["version"] for k,v in old_lock["packages"].items() if v.get("hasInstallScript")}
    opts = ["--package-lock-only","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"]
    paths = {}
    def copy_graph(src,dst):
        dst.mkdir()
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(src/n,dst/n)
    def prod(lock):
        return {k:v for k,v in lock["packages"].items() if k and not v.get("dev")}
    def identity(v):
        return {k:v.get(k) for k in ("version","resolved","integrity")}
    def get(label,name,spec):
        if label not in registry:
            resolve(label,name,spec)
        return registry[label]["version"]
    def collect_usage():
        pattern = r"@uifabric/react-hooks|@fluentui/react-hooks|react-router-dom|ReactDOM[.]render|createRoot|html-minifier-terser|HtmlWebpackPlugin|SVGR|@svgr/webpack|Workbox|GenerateSW|InjectManifest|css-minimizer"
        rc,out = command("webui-source-usage",["/usr/bin/git","-C",REPO,"grep","-n","-I","-E",pattern,PARENT,
            "--","ts/webui/src","ts/webui/scripts"],REPO,ENV,seconds=120,accepted=(0,1))
        lines = out.read_text().splitlines()
        return {"status":"COLLECTED","matching_lines":len(lines),
                "legacy_hooks_source_references":sum("@uifabric/react-hooks" in l for l in lines)}
    attempt("webui-source-usage",collect_usage)
    def audit(label, path):
        hashes = {n: digest(path / n) for n in ("package.json", "package-lock.json")}
        results = {}
        for scope in ("production", "full"):
            flags = ["--omit=dev"] if scope == "production" else []
            rc, output = npm(label + "-" + scope + "-audit", ["audit", "--package-lock-only", "--json", *flags],
                             path, accepted=(0, 1))
            report = load(output)
            need("error" not in report and isinstance(report.get("vulnerabilities"), dict), "invalid audit")
            counts = report["metadata"]["vulnerabilities"]
            observed = {k: 0 for k in ("critical", "high", "moderate", "low", "info")}
            for v in report["vulnerabilities"].values():
                observed[v["severity"]] += 1
            need(all(observed[k] == counts[k] for k in observed) and sum(observed.values()) == counts["total"],
                 "audit counts differ")
            need(rc == (1 if counts["total"] else 0), "audit exit differs")
            results[scope] = {"counts": counts, "exit": rc, "critical": sorted(k for k, v in report["vulnerabilities"].items() if v["severity"] == "critical")}
        need(hashes == {n: digest(path / n) for n in hashes}, "audit changed graph")
        return results

    def assess(label,path,expected,allow_runtime):
        manifest,lock=load(path/"package.json"),load(path/"package-lock.json")
        export=E/label
        export.mkdir()
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(path/n,export/n)
        issues=[]
        if manifest != expected:
            issues.append("manifest differs from explicit proposed declarations")
        for sec in ("dependencies","devDependencies"):
            if lock["packages"][""].get(sec) != manifest[sec]:
                issues.append("root lock mismatch: "+sec)
        old,new=old_lock["packages"],lock["packages"]
        hooks={k:v["version"] for k,v in new.items() if v.get("hasInstallScript")}
        if hooks!=old_hooks:
            issues.append("lifecycle inventory differs from R2")
        if "npm" in manifest["devDependencies"]:
            issues.append("project npm reintroduced")
        runtime_delta=[k for k in sorted(set(prod(old_lock))|set(prod(lock))) if prod(old_lock).get(k)!=prod(lock).get(k)]
        if runtime_delta and not allow_runtime:
            issues.append("development-only candidate changes production projection")
        for k,v in new.items():
            if k and (k not in old or identity(v)!=identity(old[k])) and not v.get("inBundle"):
                if not (str(v.get("resolved","")).startswith("https://registry.npmjs.org/") and str(v.get("integrity","")).startswith("sha512-")):
                    issues.append("changed package lacks registry SHA512 identity: "+k)
        # Exact registry identities for all explicitly pinned direct upgrades.
        for sec in ("dependencies","devDependencies"):
            for name,version in manifest[sec].items():
                if original[sec].get(name)==version:
                    continue
                matching=[v for v in registry.values() if v["name"]==name and v["version"]==version]
                if not matching or identity(new.get("node_modules/"+name,{}))!={k:matching[0][k] for k in ("version","resolved","integrity")}:
                    issues.append("direct registry identity differs: "+name)
        changed=[{"path":k,"before":old.get(k),"after":new.get(k)} for k in sorted(set(old)|set(new)) if old.get(k)!=new.get(k)]
        write(label+"-delta.json",changed)
        paths[label]=path
        return {"status":"COLLECTED","guard_issues":sorted(set(issues)),
                "runtime_delta":runtime_delta,"changed_lock_entries":len(changed),"hooks":hooks,
                "review_only":True,"audits":audit(label,path)}
    attempt("r2-reference",lambda:assess("r2-reference",reference,original,False))
    def propose(label,parent,updates,overrides,allow_runtime,remove=()):
        p=SCRATCH/label
        copy_graph(parent,p)
        manifest=load(p/"package.json")
        for sec,items in updates.items():
            manifest[sec].update(items)
        for name in remove:
            need(name in manifest["dependencies"],"unknown removed dependency")
            del manifest["dependencies"][name]
        if overrides:
            manifest["overrides"]={**manifest.get("overrides",{}),**overrides}
        (p/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
        write(label+"-proposed-manifest.json",manifest)
        try:
            npm(label+"-resolve",["install",*opts],p)
        except Exception:
            failed=E/(label+"-failed-resolution")
            failed.mkdir()
            for n in ("package.json","package-lock.json"):
                shutil.copyfile(p/n,failed/n)
            raise
        return assess(label,p,manifest,allow_runtime)

    # First attempt router 7 without changing React, preserving strict peers.
    def router_only():
        v=get("router7","react-router-dom","7")
        return propose("router-only",reference,{"dependencies":{"react-router-dom":v}}, {},True)
    attempt("router-only",router_only)
    def react18(label,remove_legacy=False):
        dep={name:get("react18-"+name,name,"18") for name in ("react","react-dom")}
        dep["react-router-dom"]=get("router7","react-router-dom","7")
        dev={name:get("react18-"+name.replace("@","").replace("/","-"),name,"18") for name in ("@types/react","@types/react-dom")}
        if not remove_legacy:
            dep["@uifabric/react-hooks"]=get("legacy-hooks","@uifabric/react-hooks","latest")
        else:
            need(RESULT["stages"].get("webui-source-usage",{}).get("legacy_hooks_source_references")==0,
                 "legacy hooks imported; source migration required before removing")
        return propose(label,reference,{"dependencies":dep,"devDependencies":dev},{},True,
                       ("@uifabric/react-hooks",) if remove_legacy else ())
    attempt("router-react18",lambda:react18("router-react18"))
    if RESULT["stages"].get("webui-source-usage",{}).get("legacy_hooks_source_references")==0:
        attempt("router-react18-no-legacy-hooks",lambda:react18("router-react18-no-legacy-hooks"))

    # Two independent development candidates. All new overrides are review-only;
    # reject any production drift in these variants.
    def small_overrides():
        patch=get("picomatch2","picomatch","2")
        glob=get("glob13","glob","13")
        return {"picomatch@2":patch,"workbox-build":{"glob":glob}}
    def large_overrides():
        result=small_overrides()
        for name,selector in (("css-select","<=6.0.0"),("css-what","<8.1.0"),
                               ("domutils","<=4.0.2"),("htmlparser2","<=10.1.0"),
                               ("html-minifier-terser","<=8.0.0")):
            result[name+"@"+selector]=get("build-"+name,name,"latest")
        return result
    attempt("build-small",lambda:propose("build-small",reference,{},small_overrides(),False))
    attempt("build-major",lambda:propose("build-major",reference,{},large_overrides(),False))
    # Combine only successfully guarded branches, without silently accepting
    # a failed production graph or additional dependency declarations.
    def counts(row):
        return tuple(row["audits"][scope]["counts"][sev] for scope in ("production","full")
                     for sev in ("critical","high","moderate","low","total"))
    def valid(label):
        row=RESULT["stages"].get(label,{})
        return label in paths and not row.get("guard_issues") and "audits" in row
    routers=[x for x in ("router-only","router-react18","router-react18-no-legacy-hooks") if valid(x)]
    builds=[x for x in ("build-small","build-major") if valid(x)]
    if routers and builds:
        rl=min(routers,key=lambda x:counts(RESULT["stages"][x]))
        bl=min(builds,key=lambda x:counts(RESULT["stages"][x]))
        extra=load(paths[bl]/"package.json")["overrides"]
        attempt("combined",lambda:propose("combined",paths[rl],{},extra,True))
    options=[x for x in paths if valid(x)]
    if options:
        selected=min(options,key=lambda x:(counts(RESULT["stages"][x]),RESULT["stages"][x]["changed_lock_entries"]))
        RESULT["selected_webui_for_review"]=selected
        def clean_install():
            path=SCRATCH/"selected-install"
            copy_graph(paths[selected],path)
            hashes={n:digest(path/n) for n in ("package.json","package-lock.json")}
            npm("selected-webui-ci",["ci","--ignore-scripts","--no-audit","--no-fund","--strict-peer-deps"],path,seconds=1200)
            npm("selected-webui-ls",["ls","--all","--json"],path)
            checked,omitted=0,[]
            for k,v in load(path/"package-lock.json")["packages"].items():
                if not k:
                    continue
                package=path/k/"package.json"
                if not package.is_file():
                    need(v.get("optional") or v.get("devOptional"),"missing nonoptional package: "+k)
                    omitted.append(k)
                else:
                    need(load(package).get("version")==v.get("version"),"installed version differs: "+k)
                    checked+=1
            need(hashes=={n:digest(path/n) for n in hashes},"locked install changed graph")
            return {"status":"PASS","checked_installed_versions":checked,"optional_omissions":omitted,
                    "hashes":hashes,"lifecycle_executed":False,"build_executed":False}
        attempt("selected-webui-install",clean_install)
    else:
        RESULT["selected_webui_for_review"]=None

    # Toolchain feasibility only: model the actual bundled npm runtime
    # declarations in a disposable private graph, not a replacement npm.
    # Do not execute or overwrite the original CLI or candidate packages.
    bundled_manifest=load(node_root/"lib/node_modules/npm/package.json")
    write("bundled-npm-manifest.json",bundled_manifest)
    def toolchain_model(label,latest):
        p=SCRATCH/label
        p.mkdir()
        deps=dict(bundled_manifest["dependencies"])
        optional=dict(bundled_manifest.get("optionalDependencies",{}))
        overrides={}
        targets={"tar":"7","glob":"13","minimatch":"10","postcss-selector-parser":"7","promzard":"3"}
        for name,major in targets.items():
            spec="latest" if latest else major
            v=get("tool-"+name+"-"+spec,name,spec)
            if name in deps:
                deps[name]=v
            if name in optional:
                optional[name]=v
            if name not in deps and name not in optional:
                overrides[name]=v
            else:
                overrides[name]="$"+name
        manifest={"name":"nni-npm-rebuild-feasibility","version":"0.0.0","private":True,
                  "dependencies":deps,"optionalDependencies":optional,"overrides":overrides}
        (p/"package.json").write_text(json.dumps(manifest,indent=2)+"\n")
        write(label+"-manifest.json",manifest)
        npm(label+"-resolve",["install",*opts],p)
        export=E/label
        export.mkdir()
        for n in ("package.json","package-lock.json"):
            shutil.copyfile(p/n,export/n)
        lock=load(p/"package-lock.json")
        need(load(p/"package.json")==manifest,"toolchain model manifest changed")
        need(not any(v.get("hasInstallScript") for v in lock["packages"].values()),"new toolchain model lifecycle hook")
        return {"status":"COLLECTED","audits":audit(label,p),"candidate_code_executed":False,
                "scope":"synthetic private graph only; not a patched npm distribution, not clearance"}
    attempt("npm-compatible-model",lambda:toolchain_model("npm-compatible-model",False))
    attempt("npm-latest-model",lambda:toolchain_model("npm-latest-model",True))
    write("registry-candidate-identities.json",registry)
    RESULT["limits"]=["Candidate collection only; no source changes or publication.",
                      "No candidate dependency execution, native lifecycle, WebUI build, wheel or live tests.",
                      "React upgrades, removal, overrides and any new runtime projection require explicit approval.",
                      "Synthetic toolchain models do not validate npm behavior or authorize replacing the bundled npm.",
                      "Node24.24.0 signed release verification and binary applicability remain open."]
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
    RESULT["oom_before"], RESULT["oom_after"] = oom_before, oom()
    RESULT.setdefault("limits", ["Incomplete candidate exploration; blocked stages are not accepted.",
                        "No candidate code, build, wheel install, lifecycle or live services executed."])
    RESULT["limits"].append("No merge, release, publication or security waiver.")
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
    print("UPLOAD:", archive, flush=True)
raise SystemExit(0 if complete else 1)
