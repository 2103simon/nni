#!/usr/bin/env python3
"""M9 Windows-host browser rendering against exact retained Linux wheel, confined manager.
Temporary loopback-only read-only HTTP relay and actual browser DOM observations; no publication."""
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



need(ROOT.is_dir() and not ROOT.is_symlink(),"missing diagnostics root")
RUN=Path(tempfile.mkdtemp(prefix="milestone9-wsl-browser-",dir=ROOT))
E=RUN/"evidence"
E.mkdir()
SCRATCH=RUN/"scratch"
SCRATCH.mkdir()
(RUN/"driver.py").write_bytes(Path(__file__).read_bytes())
RESULT={"head":PARENT,"publication":"NOT_AUTHORIZED","status":"INCOMPLETE","errors":[],"commands":[],"stages":{}}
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


import http.client
import http.server
import secrets
import socket
import threading
import urllib.parse

BROWSER_HTML=r"""<!doctype html><meta charset="utf-8"><title>NNI Windows browser verification</title>
<style>body{font:16px system-ui;margin:16px;background:#fff;color:#222}iframe{width:100%;height:72vh;border:1px solid #bbb}pre{white-space:pre-wrap}button{padding:10px}</style>
<h2>NNI installed-wheel browser verification</h2>
<p>This page checks the actual installed NNI UI in a same-origin frame. No external services are used. Keep this tab open. You may open DevTools to inspect console messages.</p>
<pre id="status">Preparing verification...</pre>
<iframe id="app" title="Actual NNI WebUI"></iframe>
<script>
const data=__FIXTURE__;
const token=__TOKEN__;
const status=document.getElementById('status'),frame=document.getElementById('app');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const observe=async(route,check)=>{
  frame.src=route;
  let last={route,actualPath:null,title:null,text:"",resources:[],rootPresent:false};
  for(let i=0;i<60;i++){
    await sleep(1000);
    try {
      const w=frame.contentWindow,d=w.document,root=d.getElementById('root');
      last={route,actualPath:w.location.pathname,title:d.title,rootPresent:!!root,
        text:root?root.innerText.slice(0,80000):"",
        resources:w.performance.getEntriesByType('resource').slice(0,200).map(e=>({name:e.name,status:e.responseStatus??null,type:e.initiatorType}))};
      if(last.actualPath===route&&last.rootPresent&&check(last.text))return {...last,pass:true};
    } catch(e) {last.error=String(e);}
  }
  return {...last,pass:false};
};
(async()=>{
 const platform=navigator.userAgentData?.platform||navigator.platform;
 const obs=[];
 const checks=[
   ['/oview',t=>t.includes(data.name)&&/\bDONE\b/i.test(t)],
   ['/detail',t=>/\bSUCCEEDED\b/i.test(t)&&data.trialIds.every(id=>t.includes(id))],
   ['/experiment',t=>t.includes(data.id)&&t.includes(data.name)]
 ];
 for(const [route,check] of checks){
   status.textContent='Testing '+route+' ...\n'+obs.map(o=>o.route+': '+(o.pass?'PASS':'FAIL')).join('\n');
   obs.push(await observe(route,check));
 }
 const result={token,platform,userAgent:navigator.userAgent,origin:location.origin,
   experiment:data.id,observations:obs,scope:'same-origin framed DOM smoke; no automatic console or click-navigation coverage'};
 const response=await fetch('/__nni_browser_report__',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(result)});
 if(!response.ok)throw Error('Evidence submission failed: '+response.status);
 status.textContent=obs.map(o=>o.route+': '+(o.pass?'PASS':'FAIL')).join('\n')+'\nEvidence submitted. Return to the WSL terminal. Console errors, if any, should be reported separately.';
})().catch(e=>{status.textContent='Verification failed: '+e;});
</script>"""

# The only network bridge is a fixed Unix socket -> manager loopback port
# inside the existing unshared network namespace. The outer HTTP server
# forwards GET/HEAD only; mutation requests are never forwarded.
try:
    hist=historical()
    before=snapshot()
    write("historical-before.json",hist)
    write("repository-before.json",before)
    need(git("rev-parse",PARENT+"^{commit}").decode().strip()==PARENT,"published commit unavailable")
    pub=ROOT/PRIOR[-1][0]
    prior=ROOT/PRIOR[-2][0]
    m7=ROOT/"milestone7-integrated-wheel-browser-r3-4yccpjx6"
    ps=load(safe(pub,"evidence/summary.json"))
    need(blob(safe(pub,"driver.py").read_bytes())=="263fc690c0b6dc650ecc27d18608b6c2220bb5fa" and
         ps["publication"]=="PUBLISHED_FOR_CI" and ps["candidate"]==ps["remote_after"]==PARENT and ps["preservation"]=="PASS" and
         not ps["errors"] and len(ps["paths"])==10,"M9 publication receipt differs")
    for path,row in ps["paths"].items():
        raw=git("show",PARENT+":"+path)
        need(sha(raw)==row["sha256"] and blob(raw)==row["blob"],"published source differs: "+path)
    need(blob(safe(prior,"driver.py").read_bytes())=="6ae389e24bd5fc12c402d14c6029f4d6041d1388","R14 driver differs")
    wheel=load(safe(prior,"evidence/release-wheel-identity.json"))
    whash="1f9eeaca19d7de30e20142a1c71c5da069688a7506259136de9b9a2278664e5a"
    need(wheel["sha256"]==whash and wheel["test_only"] is True and wheel["members"]==11303,"R14 wheel receipt differs")
    whl=safe(ROOT,wheel["retained_archive"])
    need(digest(whl)==whash and whl.stat().st_size==77600662,"retained wheel differs")
    references[whl]=whash
    need(load(safe(pub,"evidence/wheel-reverification.json"))["record"]=="PASS","M9 wheel RECORD differs")
    import csv,io
    with zipfile.ZipFile(whl) as w:
        names=w.namelist()
        need(len(names)==len(set(names))==11303 and w.testzip() is None,"wheel archive differs")
        records=[n for n in names if n.endswith(".dist-info/RECORD")]
        need(len(records)==1,"wheel RECORD missing")
        rows=list(csv.reader(io.StringIO(w.read(records[0]).decode())))
        need(len(rows)==len(names) and {r[0] for r in rows}==set(names),"wheel RECORD coverage differs")
        for n,h,size in rows:
            need(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts,"unsafe wheel path")
            if n==records[0]:
                need(not h and not size,"RECORD self entry differs")
            else:
                data=w.read(n)
                need(h=="sha256="+base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=") and int(size)==len(data),"wheel RECORD differs")
    write("wheel-identity.json",wheel)
    wheelhouse=m7/"scratch/runner/python-wheelhouse"
    inventory=load(safe(m7,"evidence/python-wheelhouse-inventory.json"))
    need({x["name"] for x in inventory}=={p.name for p in wheelhouse.iterdir()},"wheelhouse membership differs")
    for row in inventory:
        q=safe(m7,"scratch/runner/python-wheelhouse/"+row["name"])
        need(q.stat().st_size==row["bytes"] and digest(q)==row["sha256"],"wheelhouse identity differs")
        references[q]=row["sha256"]
    need(shutil.disk_usage(ROOT).free>=2*1024**3,"less than 2 GiB free")
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","PIP_CONFIG_FILE":"/dev/null","PIP_NO_INDEX":"1",
         "PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    req=SCRATCH/"required.txt"
    raw=git("show",PARENT+":dependencies/required.txt")
    need(blob(raw)=="284aca6568c01a81d81195674d0ea9adab537dde","Python requirements differ")
    req.write_bytes(raw)
    installed=SCRATCH/"installed"
    command("venv",[sys.executable,"-m","venv",installed],SCRATCH,env,seconds=180)
    ip=installed/"bin/python"
    command("python-deps",[ip,"-m","pip","install","--no-index","--find-links",wheelhouse,"--only-binary=:all:","-r",req],SCRATCH,env,seconds=300)
    command("wheel-install",[ip,"-m","pip","install","--no-index","--no-deps",whl],SCRATCH,env,seconds=180)
    command("pip-check",[ip,"-m","pip","check"],SCRATCH,env)
    _,freeze=command("pip-freeze",[ip,"-m","pip","freeze"],SCRATCH,env)
    def canonical(raw):
        return sorted("nni==999.0.0" if l.startswith("nni @ file://") else l for l in raw.decode().splitlines())
    need(canonical(freeze.read_bytes())==canonical(safe(prior,"evidence/release-installed-pip-freeze.stdout").read_bytes()),"installed Python freeze differs")
    RESULT["stages"]["offline-wheel-install"]={"status":"PASS","wheel_sha256":whash}
    # Reuse the exact accepted R14 installed HPO program up to its browser
    # discovery branch; replace only that branch with a bounded relay.
    original=safe(prior,"evidence/installed-hpo.py").read_text()
    start=original.index("    browser=os.environ.get('NNI_BROWSER')")
    end=original.index("\nfinally:",start)
    replacement=r"""
    import socketserver, threading, select
    class Relay(socketserver.BaseRequestHandler):
        def handle(self):
            with socket.create_connection(('127.0.0.1',port),timeout=10) as dest:
                self.request.settimeout(30)
                dest.settimeout(30)
                sockets=[self.request,dest]
                while sockets:
                    ready,_,_=select.select(sockets,[],[],30)
                    if not ready:
                        return
                    for src in ready:
                        data=src.recv(65536)
                        if not data:
                            return
                        (dest if src is self.request else self.request).sendall(data)
    class Server(socketserver.ThreadingUnixStreamServer):
        daemon_threads=True
    with Server('/results/browser.sock',Relay) as server:
        thread=threading.Thread(target=server.serve_forever,daemon=True)
        thread.start()
        fixture={'id':experiment.id,'name':'http-migration-final-hpo','trialIds':sorted(ids),
                 'metrics':sorted(row.value for row in exported)}
        temp=Path('/results/fixture.tmp')
        temp.write_text(json.dumps(fixture))
        temp.rename('/results/fixture.json')
        print('BROWSER_BRIDGE_READY',flush=True)
        deadline=time.monotonic()+480
        while not Path('/results/browser-done').exists() and time.monotonic()<deadline:
            time.sleep(.2)
        server.shutdown()
        thread.join(timeout=5)
        assert Path('/results/browser-done').exists(),'browser observation timed out'
    print('BROWSER_BRIDGE_CLOSED',flush=True)
"""
    text=original[:start]+replacement+original[end:]
    script=SCRATCH/"hpo.py"
    script.write_text(text)
    compile(text,str(script),"exec")
    (E/"installed-hpo-browser.py").write_text(text)
    resultdir=SCRATCH/"runtime"
    resultdir.mkdir()
    for n in ("home","config"):
        (resultdir/n).mkdir()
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
           "--ro-bind",str(resultdir/"hosts"),"/etc/hosts","--ro-bind",str(resultdir/"passwd"),"/etc/passwd",
           "--ro-bind",str(resultdir/"group"),"/etc/group","--ro-bind",str(resultdir/"nsswitch.conf"),"/etc/nsswitch.conf",
           "--setenv","NNI_CONFIG_DIR","/results/config","--ro-bind",str(script),"/test.py","--chdir","/results",
           "--setenv","HOME","/home/runner","--setenv","TMPDIR","/tmp",
           "--setenv","PATH","/venv/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8","--setenv","PYTHONDONTWRITEBYTECODE","1"]
    # /proc/self/fd/<dirfd> keeps the Unix socket pathname under Linux's
    # sockaddr_un size limit even with long diagnostics directory names.
    dirfd=os.open(resultdir,os.O_RDONLY|os.O_DIRECTORY)
    unixpath="/proc/self/fd/"+str(dirfd)+"/browser.sock"
    received=[]
    event=threading.Event()
    server=None
    thread=None
    proc=None
    token=secrets.token_urlsafe(24)
    out,err=E/"installed-hpo.stdout",E/"installed-hpo.stderr"
    try:
        with out.open("xb") as o,err.open("xb") as e:
            proc=subprocess.Popen(base+["/venv/bin/python","/test.py","/results/hpo"],cwd=resultdir,env=env,
                                  stdin=subprocess.DEVNULL,stdout=o,stderr=e,start_new_session=True)
            deadline=time.monotonic()+300
            while not (resultdir/"fixture.json").is_file() and proc.poll() is None and time.monotonic()<deadline:
                time.sleep(.2)
            need((resultdir/"fixture.json").is_file() and proc.poll() is None,"isolated HPO/bridge not ready; inspect logs")
            fixture=load(resultdir/"fixture.json")
            need(fixture["metrics"]==[14,15,24,25,34,35] and len(set(fixture["trialIds"]))==6,"HPO fixture differs")
            write("browser-fixture.json",fixture)
            html=BROWSER_HTML.replace("__FIXTURE__",json.dumps(fixture).replace("<","\\u003c")).replace("__TOKEN__",json.dumps(token)).encode()
            (E/"browser-harness.html").write_bytes(html)
            class UnixHTTP(http.client.HTTPConnection):
                def connect(self):
                    self.sock=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM)
                    self.sock.settimeout(self.timeout)
                    self.sock.connect(unixpath)
            class Handler(http.server.BaseHTTPRequestHandler):
                protocol_version="HTTP/1.0"
                def log_message(self,fmt,*args):
                    pass
                def local(self):
                    port=self.server.server_port
                    return self.headers.get("Host") in ("localhost:"+str(port),"127.0.0.1:"+str(port))
                def send_bytes(self,status,body,ctype):
                    self.send_response(status)
                    self.send_header("Content-Type",ctype)
                    self.send_header("Content-Length",str(len(body)))
                    self.send_header("Cache-Control","no-store")
                    self.end_headers()
                    if self.command!="HEAD":
                        self.wfile.write(body)
                def do_POST(self):
                    if not self.local() or self.path!="/__nni_browser_report__" or self.headers.get("Content-Type")!="application/json":
                        self.send_error(403)
                        return
                    try:
                        length=int(self.headers.get("Content-Length","0"))
                        need(0<length<=1024*1024,"report size differs")
                        report=json.loads(self.rfile.read(length))
                        need(report.get("token")==token and report.get("experiment")==fixture["id"] and not event.is_set(),"browser report identity differs")
                        received.append(report)
                        self.send_bytes(200,b"OK","text/plain")
                        event.set()
                    except Exception:
                        self.send_error(400)
                def do_HEAD(self):
                    self.do_GET()
                def do_GET(self):
                    if not self.local() or not self.path.startswith("/") or self.path.startswith("//"):
                        self.send_error(403)
                        return
                    if self.path=="/__nni_browser_validation__":
                        self.send_bytes(200,html,"text/html; charset=utf-8")
                        return
                    # No credentials or cookies from the Windows browser;
                    # fixed upstream only, never proxy an absolute URL.
                    conn=UnixHTTP("127.0.0.1",18080,timeout=30)
                    try:
                        conn.request(self.command,self.path,headers={"Host":"127.0.0.1:18080","Accept-Encoding":"identity","Connection":"close"})
                        response=conn.getresponse()
                        body=response.read(32*1024*1024+1)
                        need(len(body)<=32*1024*1024,"upstream body too large")
                        self.send_response(response.status)
                        excluded={"connection","transfer-encoding","content-length","keep-alive","proxy-authenticate","proxy-authorization","trailer","upgrade","server","date","set-cookie"}
                        for k,v in response.getheaders():
                            if k.lower() not in excluded:
                                self.send_header(k,v)
                        self.send_header("Content-Length",str(len(body)))
                        self.end_headers()
                        if self.command!="HEAD":
                            self.wfile.write(body)
                    except (BrokenPipeError,ConnectionResetError):
                        pass
                    except Exception:
                        self.send_error(502)
                    finally:
                        conn.close()
            server=http.server.ThreadingHTTPServer(("127.0.0.1",0),Handler)
            server.daemon_threads=True
            thread=threading.Thread(target=server.serve_forever,daemon=True)
            thread.start()
            port=server.server_port
            # Verify actual manager HTML over the relay before inviting Windows.
            conn=http.client.HTTPConnection("127.0.0.1",port,timeout=10)
            try:
                conn.request("GET","/oview")
                response=conn.getresponse()
                need(response.status==200 and b'id="root"' in response.read(),"loopback HTTP relay preflight differs")
            finally:
                conn.close()
            print("\nOPEN IN YOUR WINDOWS CHROME OR EDGE:\nhttp://localhost:"+str(port)+"/__nni_browser_validation__\n",flush=True)
            print("Keep this WSL terminal running. Browser observations have a 6-minute deadline.",flush=True)
            write("bridge-identity.json",{"bind":"127.0.0.1","port":port,"upstream":"isolated loopback:18080","read_only_http":True,"network_namespace_preserved":True})
            deadline=time.monotonic()+360
            while not event.is_set() and proc.poll() is None and time.monotonic()<deadline:
                event.wait(.25)
            if received:
                write("browser-observations.json",received[0])
            # Always allow the HPO script to stop its manager normally.
            (resultdir/"browser-done").touch()
            rc=proc.wait(timeout=45)
    finally:
        if server is not None:
            server.shutdown()
            server.server_close()
        if thread is not None:
            thread.join(timeout=5)
        if proc is not None and proc.poll() is None:
            (resultdir/"browser-done").touch()
            try:
                proc.wait(timeout=30)
            except subprocess.TimeoutExpired:
                os.killpg(proc.pid,signal.SIGTERM)
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    os.killpg(proc.pid,signal.SIGKILL)
                    proc.wait()
        os.close(dirfd)
        if proc is not None and out.is_file() and err.is_file():
            RESULT["commands"].append({"label":"installed-hpo","exit":proc.returncode,"allowed_exits":[0],
                                      "stdout_sha256":digest(out),"stderr_sha256":digest(err)})
    need(proc.returncode==0,"installed HPO/shutdown failed")
    log=out.read_text()
    need(all(m in log for m in ("INSTALLED_PROVENANCE PASS","WRITABLE_CONFIG_READONLY_VENV PASS","INSTALLED_STATIC_ROUTES PASS",
         '"final_metrics": [14, 15, 24, 25, 34, 35]',"BROWSER_BRIDGE_READY","BROWSER_BRIDGE_CLOSED")),"HPO receipts differ")
    RESULT["stages"]["installed-hpo"]={"status":"PASS","experiment":fixture["id"],"metrics":fixture["metrics"],"shutdown":True}
    need(len(received)==1,"no Windows browser evidence submitted")
    report=received[0]
    need("win" in report["platform"].lower() and "Windows" in report["userAgent"],"browser platform is not Windows")
    need(report["origin"] in ("http://localhost:"+str(port),"http://127.0.0.1:"+str(port)),"browser origin differs")
    obs=report["observations"]
    need([o["route"] for o in obs]==["/oview","/detail","/experiment"],"browser route coverage differs")
    for row in obs:
        need(row["pass"] and row["rootPresent"] and row["actualPath"]==row["route"] and row["text"],"browser rendering failed: "+row["route"])
        text=row["text"]
        if row["route"]=="/oview":
            need(fixture["name"] in text and re.search(r"\bDONE\b",text,re.I),"overview data differs")
        elif row["route"]=="/detail":
            need(re.search(r"\bSUCCEEDED\b",text,re.I) and all(t in text for t in fixture["trialIds"]),"trial rendering differs")
        else:
            need(fixture["id"] in text and fixture["name"] in text,"experiment listing differs")
        failures=[v for v in row["resources"] if isinstance(v["status"],int) and v["status"]>=400]
        need(not failures,"browser resource failures: "+row["route"])
    RESULT["stages"]["windows-browser-dom"]={"status":"PASS","platform":report["platform"],"user_agent":report["userAgent"],
          "routes":[o["route"] for o in obs],"trial_ids":fixture["trialIds"],
          "scope":"same-origin framed actual React DOM smoke; no automatic console or click-navigation coverage"}
    RESULT["status"]="COLLECTED_NOT_ACCEPTED"
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:",str(exc),flush=True)
finally:
    try:
        ah=historical()
        ar=snapshot()
        write("historical-after.json",ah)
        write("repository-after.json",ar)
        need(hist is not None and ah==hist and before is not None and ar==before,"preservation differs")
        need(oom()==oom_before and all(digest(p)==h for p,h in references.items()),"OOM or reference identity differs")
        RESULT["preservation"]="PASS"
    except Exception as exc:
        RESULT["preservation"]="FAIL"
        RESULT["errors"].append(str(exc))
        RESULT["status"]="INCOMPLETE"
    RESULT["oom_before"]=oom_before
    RESULT["oom_after"]=oom()
    RESULT["limits"]=["Windows-host browser only; Linux-native browser not tested.",
       "Read-only same-origin framed actual UI rendering; browser console and interaction tests not automated.",
       "No source changes, application builds, publication, merge, release or waiver."]
    write("summary.json",RESULT)
    complete=RESULT["status"]=="COLLECTED_NOT_ACCEPTED"
    (RUN/"test-exits.tsv").write_text("controller\t"+("0" if complete else "1")+"\n")
    members=sorted(p for p in RUN.rglob("*") if p.is_file() and not p.is_relative_to(SCRATCH))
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
