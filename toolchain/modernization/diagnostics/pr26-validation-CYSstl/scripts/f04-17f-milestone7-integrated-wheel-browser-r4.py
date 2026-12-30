#!/usr/bin/env python3
"""Milestone 7 R4: exact previously verified wheel, offline reinstall and confined installed runtime.
Preserve R3 native/build/audit credit; no rebuild, publication or security waiver.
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
RUN = Path(tempfile.mkdtemp(prefix="milestone7-integrated-wheel-browser-r4-", dir=ROOT))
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
    hist=historical()
    write("historical-before.json",hist)
    before=snapshot()
    write("repository-before.json",before)
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"pinned source unavailable")
    for name,(h,oid) in PINS.items():
        raw=git("show",PARENT+":"+MANAGER+name)
        need(sha(raw)==h and blob(raw)==oid,"manager identity differs")
    config_src=git("show",PARENT+":nni/runtime/config.py")
    need(blob(config_src)=="10f077cb927250e03515293ed2797f77853e505c","runtime config source differs")
    (E/"runtime-config-source.py").write_bytes(config_src)
    prior=ROOT/PRIOR[-1][0]
    prev=load(safe(prior,"evidence/summary.json"))
    need(blob(safe(prior,"driver.py").read_bytes())=="e84245ddc870212530428debc55eff8321b9b58e","R3 driver differs")
    need(prev["status"]=="INCOMPLETE" and prev["preservation"]=="PASS" and not prev["errors"] and
         prev["incomplete_gates"]==["installed-runtime","browser"],"R3 disposition differs")
    need(b"Read-only file system: '/venv/nni'" in safe(prior,"evidence/installed-hpo-browser.stderr").read_bytes() and
         b"INSTALLED_PROVENANCE PASS" in safe(prior,"evidence/installed-hpo-browser.stdout").read_bytes(),"R3 runtime failure differs")
    need(prev["stages"]["manager-integration"]["status"]=="PASS" and
         prev["stages"]["wheel-build-install"]["status"]=="PASS" and
         prev["stages"]["manager-full-compiler"]["status"]=="PASS" and
         prev["stages"]["manager-production-compiler"]["status"]=="PASS","R3 build gates differ")
    for label in ("html-static","cache-ready-webui-audits","manager-audits"):
        row=prev["stages"][label]
        need(row["status"]=="COLLECTED" and all(row["audits"][scope]["counts"]["total"]==0 and
             row["audits"][scope]["exit"]==0 for scope in ("production","full")),"R3 audit differs: "+label)
    for label in ("html-static","cache-ready-webui","manager-exact"):
        for scope in ("production","full"):
            name=label+"-"+scope+"-audit.stdout"
            report=load(safe(prior,"evidence/"+name))
            need(report["vulnerabilities"]=={} and report["metadata"]["vulnerabilities"]["total"]==0 and "error" not in report,"R3 audit report differs")
            shutil.copyfile(safe(prior,"evidence/"+name),E/("prior-"+name))
    write("accepted-prior-gates.json",{"origin":prior.name,"manager":prev["stages"]["manager-integration"],
          "webui":prev["stages"]["selected-build"],"wheel":prev["stages"]["wheel-build-install"],
          "audits":{k:prev["stages"][k] for k in ("html-static","cache-ready-webui-audits","manager-audits")},
          "fresh_audit_this_run":False,"new_build_credit":False})
    runner=SCRATCH/"runner"
    runner.mkdir()
    installed=runner/"installed-python"
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","PIP_CONFIG_FILE":"/dev/null","PIP_NO_INDEX":"1",
         "PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    def reinstall():
        wheel=load(safe(prior,"evidence/wheel-identity.json"))
        need(wheel["sha256"]=="1bcb0370ed5035315fdcf6e7007f3584b694277e1738390699e0b0f9cf6a63cd" and
             wheel["name"]=="nni-999.0.0-py3-none-linux_x86_64.whl" and wheel["bytes"]==77618472 and
             wheel["members"]==11304 and wheel["production_versions"]==193,"wheel receipt differs")
        original=safe(prior,"scratch/runner/wheel-dist/"+wheel["name"])
        need(original.stat().st_size==wheel["bytes"] and digest(original)==wheel["sha256"],"R3 wheel bytes differ")
        whl=runner/wheel["name"]
        shutil.copyfile(original,whl)
        need(digest(whl)==wheel["sha256"],"copied wheel differs")
        import csv,io
        lock=json.loads(git("show",PARENT+":"+MANAGER+"package-lock.json"))
        inventory=load(safe(prior,"evidence/selected-build-build-inventory.json"))
        with zipfile.ZipFile(whl) as w:
            names=w.namelist()
            need(len(names)==len(set(names))==11304 and w.testzip() is None,"wheel integrity differs")
            need(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe wheel member")
            record=[n for n in names if n.endswith(".dist-info/RECORD")]
            need(len(record)==1,"wheel RECORD missing")
            rows=list(csv.reader(io.StringIO(w.read(record[0]).decode())))
            need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
            for n,h,size in rows:
                if n==record[0]:
                    need(not h and not size,"RECORD self entry differs")
                    continue
                data=w.read(n)
                need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs: "+n)
            checked=0
            for loc,v in lock["packages"].items():
                if not loc: continue
                n="nni_node/"+loc+"/package.json"
                if v.get("dev"):
                    need(n not in names,"dev package in wheel")
                else:
                    need(json.loads(w.read(n))["version"]==v["version"],"wheel package differs")
                    checked+=1
            need(checked==193 and len(inventory)==84,"wheel component count differs")
            for x in inventory:
                need(sha(w.read("nni_node/static/"+x["path"]))==x["sha256"],"wheel WebUI asset differs")
            node_sha=sha(w.read("nni_node/node"))
        # Reinstall exact local wheelhouse, never reuse the old executable venv.
        wheelhouse=runner/"python-wheelhouse"
        wheelhouse.mkdir()
        receipt=load(safe(prior,"evidence/python-wheelhouse-inventory.json"))
        need(receipt and len({x["name"] for x in receipt})==len(receipt),"wheelhouse receipt differs")
        for x in receipt:
            n=x["name"]
            need(Path(n).name==n and n.endswith(".whl"),"unsafe wheelhouse name")
            p=safe(prior,"scratch/runner/python-wheelhouse/"+n)
            need(p.stat().st_size==x["bytes"] and digest(p)==x["sha256"],"wheelhouse bytes differ: "+n)
            shutil.copyfile(p,wheelhouse/n)
            need(digest(wheelhouse/n)==x["sha256"],"copied Python wheel differs")
        req=runner/"required.txt"
        raw=git("show",PARENT+":dependencies/required.txt")
        need(blob(raw)=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
        req.write_bytes(raw)
        command("installed-venv",[sys.executable,"-m","venv",installed],runner,env,seconds=180)
        ip=installed/"bin/python"
        command("installed-python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,"--only-binary=:all:","-r",req],runner,env,seconds=300)
        command("install-wheel",[ip,"-m","pip","install","--no-index","--no-deps",whl],runner,env,seconds=180)
        command("installed-pip-check",[ip,"-m","pip","check"],runner,env)
        _,freeze=command("installed-pip-freeze",[ip,"-m","pip","freeze"],runner,env)
        def canonical(raw):
            # pip freeze direct URL for NNI points to this run's copied wheel.
            lines=raw.decode().splitlines()
            return sorted("nni==999.0.0" if l.startswith("nni @ file://") else l for l in lines)
        need(canonical(freeze.read_bytes())==canonical(safe(prior,"evidence/installed-pip-freeze.stdout").read_bytes()),"installed Python package freeze differs")
        write("reused-wheel-identity.json",{**wheel,"node_sha256":node_sha,"wheelhouse_files":len(receipt),"new_build_credit":False})
        write("python-wheelhouse-inventory.json",receipt)
        return {"status":"PASS","wheel_sha256":wheel["sha256"],"production_versions":checked,
                "webui_bytes_verified":True,"new_build_credit":False,"offline_reinstall":True}
    attempt("wheel-build-install",reinstall)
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
                assert response.status==200 and len(response.read())>0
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
        browser=None
        for name in ("chromium","chromium-browser","google-chrome","google-chrome-stable"):
            q=shutil.which(name,path="/usr/bin:/bin")
            if q:
                resolved=Path(q).resolve()
                if resolved.is_relative_to(Path("/usr")):
                    browser=q;break
                if resolved.is_relative_to(Path("/opt/google/chrome")):
                    base+=["--ro-bind","/opt/google/chrome","/opt/google/chrome"]
                    browser=q;break
        if browser:
            base+=["--setenv","NNI_BROWSER",browser]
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
    RESULT["limits"]=["Exact R3 wheel and Python wheelhouse verified and reinstalled offline; no new native/build/audit credit.",
        "R3 six zero audits are retained as previously completed exact-graph gates; final publication requires fresh audits.",
        "NNI_CONFIG_DIR points to a dedicated writable sandbox directory; installed venv remains read-only.",
        "Browser sandbox must remain enabled; unavailable supported browser remains an explicit blocker.",
        "Legacy release packaging, standalone Node/npm security and live-service applicability remain open."]
    missing=[]
    for label in ("wheel-build-install","installed-runtime"):
        if RESULT["stages"].get(label,{}).get("status")!="PASS":
            missing.append(label)
    if RESULT["stages"].get("installed-runtime",{}).get("browser",{}).get("status")!="PASS":
        missing.append("browser")
    RESULT["incomplete_gates"]=missing
    RESULT["status"]="INCOMPLETE" if missing else "COLLECTED_NOT_ACCEPTED"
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
