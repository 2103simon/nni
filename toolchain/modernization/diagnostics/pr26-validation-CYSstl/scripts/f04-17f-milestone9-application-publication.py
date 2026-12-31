#!/usr/bin/env python3
"""Milestone 9: publish exact accepted manager/WebUI inputs for draft PR CI only.
Fresh six zero audits, retained R14 wheel receipt, private index and explicit approval.
No merge, release, packaging prototype promotion or security waiver.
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



APPROVED = os.environ.get("NNI_APPROVE_M9_APPLICATION_PUBLICATION") == "1"
need(ROOT.is_dir() and not ROOT.is_symlink(),"missing diagnostics root")
RUN=Path(tempfile.mkdtemp(prefix="milestone9-application-publication-",dir=ROOT))
E=RUN/"evidence"
E.mkdir()
SCRATCH=RUN/"scratch"
SCRATCH.mkdir()
(RUN/"driver.py").write_bytes(Path(__file__).read_bytes())
RESULT={"parent":PARENT,"approval":APPROVED,"publication":"NOT_ATTEMPTED","status":"INCOMPLETE","errors":[],"commands":[]}
hist=before=None
oom_before=oom()
references={}
print("Evidence directory:",RUN,flush=True)

def write(name,value):
    (E/name).write_text(json.dumps(value,sort_keys=True,indent=2)+"\n")

def load(path):
    return json.loads(path.read_bytes())

def command(label,args,cwd,env,seconds=180,accepted=(0,)):
    out,err=E/(label+".stdout"),E/(label+".stderr")
    need(not out.exists() and not err.exists(),"duplicate command label")
    print("RUN",label,flush=True)
    with out.open("xb") as o,err.open("xb") as e:
        p=subprocess.Popen([str(x) for x in args],cwd=cwd,env=env,stdin=subprocess.DEVNULL,
                           stdout=o,stderr=e,start_new_session=True)
        try:
            rc=p.wait(timeout=seconds)
        except subprocess.TimeoutExpired:
            os.killpg(p.pid,signal.SIGTERM)
            try:
                p.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(p.pid,signal.SIGKILL)
                p.wait()
            rc=124
    RESULT["commands"].append({"label":label,"exit":rc,"allowed_exits":list(accepted),
                                "stdout_sha256":digest(out),"stderr_sha256":digest(err)})
    need(rc in accepted,label+" failed (exit "+str(rc)+")")
    return rc,out

try:
    hist=historical()
    write("historical-before.json",hist)
    before=snapshot()
    write("repository-before.json",before)
    need(git("status","--porcelain=v1","-z","--untracked-files=all")==b"","local checkout is not clean")
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"pinned parent unavailable")
    raw=ROOT/PRIOR[-1][0]
    need(blob(safe(raw,"driver.py").read_bytes())=="6ae389e24bd5fc12c402d14c6029f4d6041d1388","R14 driver differs")
    prior=load(safe(raw,"evidence/summary.json"))
    need(prior["head"]==PARENT and prior["status"]=="INCOMPLETE" and prior["preservation"]=="PASS" and
         not prior["errors"] and prior["selected_installer_for_review"]=="arborist10-r9-exact","R14 disposition differs")
    for label in ("locked-build-ts","new-wheel-verified","wheel-build-install","installed-runtime","pacote-adapter-fixtures"):
        need(prior["stages"][label]["status"]=="PASS","R14 mandatory stage differs: "+label)
    need(prior["stages"]["locked-build-ts"]["stage_verified"] and prior["stages"]["wheel-build-install"]["production_versions"]==193 and
         prior["stages"]["installed-runtime"]["installed_hpo"] and prior["stages"]["installed-runtime"]["static_routes"],"R14 stage details differ")
    for c in prior["commands"]:
        for stream in ("stdout","stderr"):
            need(digest(safe(raw,"evidence/"+c["label"]+"."+stream))==c[stream+"_sha256"],"R14 command receipt differs")
    for label in ("release-manager","release-webui","arborist10-r9-exact"):
        for scope in ("production","full"):
            report=load(safe(raw,"evidence/"+label+"-"+scope+"-audit.stdout"))
            need("error" not in report and report["vulnerabilities"]=={} and all(v==0 for v in report["metadata"]["vulnerabilities"].values()),"R14 audit differs")
    wheel=load(safe(raw,"evidence/release-wheel-identity.json"))
    whash="1f9eeaca19d7de30e20142a1c71c5da069688a7506259136de9b9a2278664e5a"
    need(wheel["sha256"]==whash and wheel["bytes"]==77600662 and wheel["members"]==11303 and
         wheel["webui_files"]==84 and wheel["production_versions"]==193 and wheel["test_only"] is True,"R14 wheel receipt differs")
    wheelpath=safe(ROOT,wheel["retained_archive"])
    need(digest(wheelpath)==whash and wheelpath.stat().st_size==wheel["bytes"],"retained R14 wheel bytes differ")
    references[wheelpath]=whash
    # Independently reverify the actual retained wheel, including RECORD.
    import csv,io
    with zipfile.ZipFile(wheelpath) as z:
        names=z.namelist()
        need(len(names)==len(set(names))==11303 and z.testzip() is None,"wheel ZIP integrity differs")
        need(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe wheel member")
        rec=[n for n in names if n.endswith(".dist-info/RECORD")]
        need(len(rec)==1,"wheel RECORD missing")
        rows=list(csv.reader(io.StringIO(z.read(rec[0]).decode())))
        need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
        for n,h,size in rows:
            if n==rec[0]:
                need(not h and not size,"RECORD self entry differs")
            else:
                data=z.read(n)
                need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs: "+n)
        need(sha(z.read("nni_node/node"))==wheel["node_sha256"],"wheel Node bytes differ")
        assets=load(safe(raw,"evidence/release-webui-inventory.json"))
        need(len(assets)==84,"WebUI inventory differs")
        for asset in assets:
            data=z.read("nni_node/static/"+asset["path"])
            need(sha(data)==asset["sha256"] and len(data)==asset["bytes"],"wheel static asset differs")
        mgrlock=load(safe(raw,"evidence/manager-security-repair/package-lock.json"))
        count=0
        for loc,v in mgrlock["packages"].items():
            if not loc: continue
            n="nni_node/"+loc+"/package.json"
            if v.get("dev"):
                need(n not in names,"dev package in wheel")
            else:
                need(json.loads(z.read(n))["version"]==v["version"],"wheel production version differs")
                count+=1
        need(count==193 and not any(n.endswith("/npm/bin/npm-cli.js") or n.endswith("/npm/bin/npx-cli.js") for n in names),"wheel production boundary differs")
    write("wheel-reverification.json",{"sha256":whash,"members":len(names),"record":"PASS","production":count,"webui_assets":len(assets),"test_only":True})
    files={}
    graphs={}
    mgrpins={"package.json":("80d7a997587ad2442259319f66fa1e6039e2a9f3c984898a7c7290478a428f0c","949723578fa66935fafdf9a7b7d4fb1902bc9c4a"),
             "package-lock.json":("b0a79f91bce4be5525c2557d92b39588d9372341e35f94b636f756a609951cc6","ac44228783c884dca08eb97efa5b23176f273a5e")}
    graphs["manager"]={}
    for n,(h,oid) in mgrpins.items():
        data=safe(raw,"evidence/manager-security-repair/"+n).read_bytes()
        need(sha(data)==h and blob(data)==oid,"manager candidate differs")
        need(blob(git("show",PARENT+":"+MANAGER+n))==PINS[n][1],"manager parent differs")
        files[MANAGER+n]=graphs["manager"][n]=data
    old=json.loads(git("show",PARENT+":"+MANAGER+"package-lock.json"))["packages"]
    new=mgrlock["packages"]
    need(set(old)==set(new) and {k for k in old if old[k]!=new[k]}=={"","node_modules/js-yaml","node_modules/ws","node_modules/express-ws/node_modules/ws"},"manager graph delta differs")
    need({k:v["version"] for k,v in new.items() if v.get("hasInstallScript")}==HOOKS,"native hook inventory differs")
    webbase=ROOT/"milestone7-integrated-wheel-browser-r2-jx9zqybp"
    graphs["webui"]={}
    for n,h,old_oid in (("package.json","14fe00ff4f1949e025d1f1ffbf9b0c3f3de3b53b518582030ecb1f8f3a19a75a","7dc6d2c3f25f40cd59c716a99a04e78de7789093"),
                        ("package-lock.json","7fef0af70a85725a3e00c8746cfe8b42a108cfc9c3a8efba57e37b3aa81edd7c","335c8351b4c8996883ee23db9a6c728c57b544e6")):
        data=safe(webbase,"evidence/cache-ready-webui/"+n).read_bytes()
        need(sha(data)==h and blob(git("show",PARENT+":ts/webui/"+n))==old_oid,"WebUI graph identity differs")
        files["ts/webui/"+n]=graphs["webui"][n]=data
    r9=ROOT/"milestone6-webui-html-security-r9-tfww73pd"
    source_specs={
        "src/components/experiment/overview/basic/BasicInfo.tsx":("61e534b67bafe9b435c679f7b6e002aaff6fb953","f8cdd6aaa8a9b241047d599874f531a1593799fb"),
        "src/index.tsx":("d3c0c0e1d5eb6f8796a0ef8b25061cfad384e8af","d168dbfc0609b8fdf682e5ac67ce1a0364863a4f"),
        "src/App.tsx":("3d331ad9d4e79135d325ac10e2e4b8b83851c146","13fd0626ecfadf0b8f9640747c16d683b177a83d"),
        "scripts/config/webpack.config.js":("33e5f814ae8ab140ca403fc0b89b1128b4a7baf0","4e38775413b79b665622a630d5c5260890d3d9be"),
        "scripts/config/webpack.config.dev.js":("3bc18ffb790593218ce89bb49db9d280c247a8dd","ad35988e81e2b240e051211c8d2aad025fb232be"),
        "scripts/config/static-html-plugin.js":(None,"63ad5bce58b2bb12db150fcecb91d5196b7b01f0")}
    for rel,(old_oid,new_oid) in source_specs.items():
        path="ts/webui/"+rel
        observed=git("ls-tree",PARENT,"--",path).decode().strip()
        need((not observed) if old_oid is None else blob(git("show",PARENT+":"+path))==old_oid,"WebUI parent differs: "+path)
        data=safe(r9,"evidence/proposed-source/"+rel).read_bytes()
        need(blob(data)==new_oid,"WebUI source differs: "+path)
        files[path]=data
    need(len(files)==10,"publication scope differs")
    graphs["installer"]={}
    for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
        data=safe(raw,"evidence/arborist10-r9-exact/"+n).read_bytes()
        need(sha(data)==h,"installer graph differs")
        graphs["installer"][n]=data
    # Refresh six exact graph audits using the previously verified npm
    # solely as audit tooling; no dependency installs or lifecycle execution.
    # No claim of full npm or Node security clearance.
    import runpy
    tool_source=git("show",PARENT+":modernization/environment/node_toolchain.py")
    need(blob(tool_source)=="a1dfa0ccb8b77318ea09b21eddf3fecf43b68c3a","toolchain source differs")
    toolfile=SCRATCH/"node_toolchain.py"
    toolfile.write_bytes(tool_source)
    module=runpy.run_path(str(toolfile))
    module["verify_platform"]()
    nodearchive=safe(ROOT,"milestone7-integrated-wheel-browser-r3-4yccpjx6/scratch/node-cache/node-v24.23.0-linux-x64.tar.xz")
    archivehash="2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369"
    need(digest(nodearchive)==archivehash,"Node archive differs")
    references[nodearchive]=archivehash
    extracted=SCRATCH/"node"
    extracted.mkdir()
    module["verify_archive"](nodearchive)
    node_root=module["extract_archive"](nodearchive,extracted)
    node=node_root/"bin/node"
    cli=node_root/"lib/node_modules/npm/bin/npm-cli.js"
    need(digest(node)==wheel["node_sha256"],"verified Node binary differs")
    home=SCRATCH/"audit-home"
    home.mkdir()
    for n in ("user.npmrc","global.npmrc"):
        (home/n).touch()
    audit_env={"HOME":str(home),"PATH":str(node_root/"bin")+":/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
               "npm_config_userconfig":str(home/"user.npmrc"),"npm_config_globalconfig":str(home/"global.npmrc"),
               "npm_config_cache":str(home/"cache"),"npm_config_registry":"https://registry.npmjs.org/",
               "npm_config_ignore_scripts":"true","npm_config_audit_level":"low","npm_config_fund":"false",
               "npm_config_update_notifier":"false","npm_config_fetch_retries":"1","npm_config_fetch_timeout":"45000"}
    for label,args,expected in (("node-version",[node,"--version"],"v24.23.0"),("npm-version",[node,cli,"--version"],"11.21.3")):
        _,out=command(label,args,SCRATCH,audit_env,seconds=30)
        need(out.read_text().strip()==expected,"verified tool version differs")
    audits={}
    for label,graph in graphs.items():
        target=SCRATCH/label
        target.mkdir()
        for n,data in graph.items():
            (target/n).write_bytes(data)
        for scope in ("production","full"):
            flags=["--omit=dev"] if scope=="production" else []
            rc,out=command(label+"-"+scope+"-audit",[node,cli,"audit","--package-lock-only","--json",*flags],target,audit_env,seconds=120,accepted=(0,1))
            report=load(out)
            need("error" not in report and isinstance(report["vulnerabilities"],dict),"invalid audit")
            counts=report["metadata"]["vulnerabilities"]
            need(counts["total"]==len(report["vulnerabilities"]) and rc==(1 if counts["total"] else 0),"audit count/exit differs")
            audits[label+"-"+scope]={"exit":rc,"counts":counts}
        need(all((target/n).read_bytes()==data for n,data in graph.items()),"audit changed graph")
    write("fresh-audits.json",audits)
    need(len(audits)==6 and all(v["exit"]==0 and all(c==0 for c in v["counts"].values()) for v in audits.values()),"fresh zero-audit gate failed")
    # Stage only reviewed source and lock bytes, no generated release helper,
    # wheel, cache, CI edits or default packaging changes.
    index=SCRATCH/"private.index"
    private=dict(ENV,GIT_INDEX_FILE=str(index))
    git("read-tree",PARENT,env=private)
    identities={}
    for path,data in sorted(files.items()):
        oid=git("hash-object","-w","--stdin",data=data).decode().strip()
        need(oid==blob(data),"Git object identity differs")
        git("update-index","--add","--cacheinfo","100644,"+oid+","+path,env=private)
        identities[path]={"blob":oid,"sha256":sha(data),"bytes":len(data)}
    tree=git("write-tree",env=private).decode().strip()
    need(set(git("diff","--name-only",PARENT,tree).decode().splitlines())==set(files),"staged scope differs")
    for path,data in files.items():
        need(git("show",tree+":"+path)==data,"tree readback differs")
    commit=git("commit-tree",tree,"-p",PARENT,"-m","security: integrate validated manager repairs and WebUI dependency modernization").decode().strip()
    need(git("rev-parse",commit+"^").decode().strip()==PARENT and git("rev-parse",commit+"^{tree}").decode().strip()==tree,"commit identity differs")
    RESULT.update(candidate=commit,tree=tree,paths=identities,publication="STAGED_NOT_PUBLISHED")
    write("candidate-identities.json",identities)
    (E/"candidate-diff-stat.txt").write_bytes(git("diff","--stat",PARENT,commit))
    print("Exact candidate commit:",commit,flush=True)
    need(snapshot()==before and historical()==hist and oom()==oom_before and all(digest(p)==h for p,h in references.items()),"preservation before publication differs")
    if APPROVED:
        url=git("remote","get-url","--push","origin").decode().strip()
        need(url in {"https://github.com/2103simon/nni","https://github.com/2103simon/nni.git","git@github.com:2103simon/nni.git","git@github.com:2103simon/nni","ssh://git@github.com/2103simon/nni.git","ssh://git@github.com/2103simon/nni"},"unexpected push remote")
        def remote_head():
            row=git("-c","http.version=HTTP/1.1","ls-remote","--refs",url,BRANCH,timeout=180).decode().strip().split()
            need(len(row)==2 and row[1]==BRANCH and re.fullmatch(r"[0-9a-f]{40}",row[0]),"invalid remote readback")
            return row[0]
        observed=remote_head()
        RESULT["remote_before"]=observed
        need(observed==PARENT,"topic head changed; refusing publication")
        RESULT["publication"]="PUSH_ATTEMPTED_NOT_VERIFIED"
        # Normal fast-forward only. A concurrent change is not overwritten.
        output=git("-c","http.version=HTTP/1.1","push","--porcelain",url,commit+":"+BRANCH,timeout=180)
        (E/"push.stdout").write_bytes(output)
        observed=remote_head()
        RESULT["remote_after"]=observed
        need(observed==commit,"remote readback differs")
        RESULT["publication"]="PUBLISHED_FOR_CI"
    RESULT["status"]="COLLECTED_NOT_ACCEPTED"
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:",str(exc),flush=True)
finally:
    try:
        after_hist=historical()
        after_repo=snapshot()
        write("historical-after.json",after_hist)
        write("repository-after.json",after_repo)
        need(hist is not None and after_hist==hist and before is not None and after_repo==before,"preservation differs")
        need(oom()==oom_before and all(digest(p)==h for p,h in references.items()),"OOM or reference identity differs")
        RESULT["preservation"]="PASS"
    except Exception as exc:
        RESULT["preservation"]="FAIL"
        RESULT["errors"].append(str(exc))
        RESULT["status"]="INCOMPLETE"
    RESULT["oom_before"]=oom_before
    RESULT["oom_after"]=oom()
    RESULT["limits"]=["Exact ten application paths only; no default release helper or CI changes.",
                      "Full manager/core CI matrix on new head mandatory; WebUI fresh audits and R14 exact-source build evidence.",
                      "Browser, signed Node, standalone npm bootstrap/audit security, production packaging policy and live applicability remain open.",
                      "Approval covers draft PR update for CI, not merge, release or waiver."]
    write("summary.json",RESULT)
    complete=RESULT["status"]=="COLLECTED_NOT_ACCEPTED"
    (RUN/"test-exits.tsv").write_text("controller\t"+("0" if complete else "1")+"\n")
    members=sorted([p for p in RUN.rglob("*") if p.is_file() and not p.is_relative_to(SCRATCH)])
    manifest=RUN/"runtime-evidence.sha256"
    manifest.write_text("".join(digest(p)+"  "+p.relative_to(RUN).as_posix()+"\n" for p in members))
    members.append(manifest)
    archive=RUN.with_suffix(".zip")
    with zipfile.ZipFile(archive,"x",compression=zipfile.ZIP_DEFLATED) as z:
        for p in members:
            z.write(p,p.relative_to(RUN).as_posix())
    with zipfile.ZipFile(archive) as z:
        need(set(z.namelist())=={p.relative_to(RUN).as_posix() for p in members} and z.testzip() is None,"archive integrity differs")
        for p in members:
            with z.open(p.relative_to(RUN).as_posix()) as f:
                need(hashlib.file_digest(f,"sha256").hexdigest()==digest(p),"archive member differs")
    if RESULT["preservation"]=="PASS" and os.environ.get("NNI_KEEP_SCRATCH")!="1":
        shutil.rmtree(SCRATCH)
    print("UPLOAD:",archive,flush=True)
raise SystemExit(0 if complete else 1)
