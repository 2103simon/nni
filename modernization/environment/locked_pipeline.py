#!/usr/bin/env python3
"""Source-controlled Linux x86_64 locked toolchain CI qualification.

No full npm CLI. Exact input policy, public registry acquisition with SRI,
confined bootstrap/audit/install/build. The pinned Node is a qualification
binary qualified against signed release bytes; not production release authorization.
"""
import argparse
import base64
import concurrent.futures
import errno
import http.client
import socket
import threading
import urllib.error
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import subprocess
import sys
import tarfile
import time
import urllib.request
from urllib.parse import urlsplit

os.umask(0o077)
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--repo",required=True,type=Path)
parser.add_argument("--output",required=True,type=Path)
mode=parser.add_mutually_exclusive_group(required=True)
mode.add_argument("--qualification",action="store_true")
mode.add_argument("--release")
parser.add_argument("--prepare-only",action="store_true")
args=parser.parse_args()
REPO=args.repo.resolve(strict=True)
ROOT=args.output.resolve()
if ROOT.is_relative_to(REPO) or ROOT.exists() or args.output.is_symlink():
    raise RuntimeError("fresh output outside source checkout required")
ROOT.mkdir(parents=True)
E=ROOT/"evidence"
E.mkdir()
SCRATCH=ROOT/"work"
SCRATCH.mkdir()
INPUTS=REPO/"modernization/environment/locked-inputs"
MANAGER="ts/nni_manager/"
PINS=("package.json","package-lock.json")
RESULT={"status":"INCOMPLETE","stages":{},"commands":[],"errors":[]}
ENV={k:v for k,v in os.environ.items() if not k.startswith("GIT_")}
ENV["GIT_OPTIONAL_LOCKS"]="0"

def need(ok,message):
    if not ok:
        raise RuntimeError(message)
def sha(b):
    return hashlib.sha256(b).hexdigest()
def digest(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()
def blob(b):
    return hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest()
def write(name,value):
    (E/name).write_text(json.dumps(value,sort_keys=True,indent=2)+"\n")
def git(*args):
    return subprocess.run(["/usr/bin/git","-C",str(REPO),*args],check=True,capture_output=True,env=ENV,timeout=120).stdout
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



acquisition_events=[]
acquisition_lock=threading.Lock()

try:
    import runpy
    packaging=runpy.run_path(str(REPO/"modernization/environment/locked_packaging.py"))
    release="999.0.0" if args.qualification else args.release
    packaging["release_version"](release)
    packaging["supported_host"]()
    need(args.qualification or not args.prepare_only,"release mode cannot skip build")
    policy=load(INPUTS/"policy.json")
    need(policy["scope"]=="locked-linux-x86_64-packaging","invalid policy")
    need(set(policy["input_sha256"])=={"package.json","package-lock.json","pacote-fetcher.js","install.cjs","audit-projections.json"},"input scope differs")
    for n,h in policy["input_sha256"].items():
        f=INPUTS/n
        need(f.is_file() and not f.is_symlink() and digest(f)==h,"source-controlled input differs: "+n)
    for path,h in policy["source_sha256"].items():
        need(digest(REPO/path)==h,"source input differs: "+path)
    mgr={n:(REPO/MANAGER/n).read_bytes() for n in PINS}
    web={n:(REPO/"ts/webui"/n).read_bytes() for n in PINS}
    for graph,files in (("manager",mgr),("webui",web)):
        need({n:sha(raw) for n,raw in files.items()}==policy["application"][graph],"application graph differs")
    accepted_trees=policy["trees"]
    historical_reports=load(INPUTS/"audit-projections.json")
    prior_eq={"control_sha256":policy["bootstrap_sha256"]}
    runner=SCRATCH/"runner"
    runner.mkdir()
    home=SCRATCH/"home"
    home.mkdir()
    env={"HOME":str(home),"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","LC_ALL":"C.UTF-8",
         "PYTHONDONTWRITEBYTECODE":"1","PIP_CONFIG_FILE":"/dev/null","PIP_DISABLE_PIP_VERSION_CHECK":"1","PIP_NO_INPUT":"1"}
    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self,*args,**kwargs):
            raise RuntimeError("unexpected redirect")
    opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),NoRedirect())
    def fetch(url,limit):
        u=urlsplit(url)
        need(u.scheme=="https" and u.netloc in ("registry.npmjs.org","nodejs.org") and not u.query and not u.fragment,"unexpected acquisition URL")
        with opener.open(url,timeout=60) as response:
            need(response.geturl()==url and response.status==200,"unexpected HTTPS response")
            data=response.read(limit+1)
        need(len(data)<=limit,"response exceeds limit")
        return data
    def is_transient(exc):
        if isinstance(exc,urllib.error.HTTPError):
            return exc.code in (408,429,500,502,503,504)
        reason=exc.reason if isinstance(exc,urllib.error.URLError) else exc
        if isinstance(reason,socket.gaierror):
            return reason.errno==socket.EAI_AGAIN
        if isinstance(reason,(TimeoutError,ConnectionError,http.client.IncompleteRead)):
            return True
        return isinstance(reason,OSError) and reason.errno in (
            errno.ETIMEDOUT,errno.ECONNRESET,errno.ECONNABORTED,errno.EPIPE,
            errno.ECONNREFUSED,errno.EHOSTUNREACH,errno.ENETUNREACH)
    def acquire(url,expected,algorithm,dst,limit):
        dst.parent.mkdir(parents=True,exist_ok=True)
        for i in range(6):
            try:
                raw=fetch(url,limit)
            except Exception as exc:
                retry=is_transient(exc) and i<5
                delay=min(2**(i+1),32)+int(expected[:2],16)/255 if retry else 0
                event={"url":url,"attempt":i+1,"error_type":type(exc).__name__,
                       "error":str(exc),"retry":retry,"delay_seconds":delay}
                with acquisition_lock:
                    acquisition_events.append(event)
                if not retry:
                    raise RuntimeError("acquisition failed: "+url+" (attempt "+str(i+1)+"): "+str(exc)) from exc
                time.sleep(delay)
                continue
            # Integrity and local write failures are terminal, not network retries.
            need(hashlib.new(algorithm,raw).hexdigest()==expected,"download digest differs: "+url)
            with dst.open("xb") as f:
                f.write(raw)
            return dst
    node_version="v24.24.0"
    node_archive=SCRATCH/"node-v24.24.0-linux-x64.tar.xz"
    need(policy["node_archive_sha256"]=="e18f625c59096773a08eabc889e41a9b44a265478ca3ad36441b66f8216dde17","qualification Node policy differs")
    acquire("https://nodejs.org/dist/v24.24.0/"+node_archive.name,policy["node_archive_sha256"],"sha256",node_archive,128*1024*1024)
    key=None
    import platform
    need(sys.platform=="linux" and platform.machine()=="x86_64","Linux x86_64 required")
    glibc=re.fullmatch(r"glibc (\d+)\.(\d+)",os.confstr("CS_GNU_LIBC_VERSION") or "")
    need(glibc and tuple(map(int,glibc.groups()))>=(2,28),"unsupported glibc")
    kernel=re.match(r"(\d+)\.(\d+)",platform.release())
    need(kernel and tuple(map(int,kernel.groups()))>=(4,18),"unsupported kernel")
    # Only the Node binary and its ordinary headers are extracted. Neither
    # the bundled npm/npx CLI nor its packages are installed or executed.
    node_root=SCRATCH/"node-minimal"
    node_root.mkdir()
    rootname="node-"+node_version+"-linux-x64"
    inventory=[]
    with tarfile.open(node_archive,"r:xz") as t:
        members=t.getmembers()
        need(len(members)<=100000 and sum(m.size for m in members)<=512*1024*1024,"Node archive bounds exceeded")
        seen=set()
        for m in members:
            q=PurePosixPath(m.name)
            need(q.parts and q.parts[0]==rootname and not q.is_absolute() and ".." not in q.parts and
                 "\\" not in m.name and m.name not in seen,"invalid Node archive path")
            seen.add(m.name)
            rel=PurePosixPath(*q.parts[1:])
            if rel.as_posix()!="bin/node" and not (len(rel.parts)>=2 and rel.parts[:2]==("include","node")):
                continue
            need(m.isfile() or m.isdir(),"nonregular Node subset member")
            target=node_root/rel
            if m.isdir():
                target.mkdir(parents=True,exist_ok=True)
            else:
                target.parent.mkdir(parents=True,exist_ok=True)
                with t.extractfile(m) as source,target.open("xb") as dest:
                    shutil.copyfileobj(source,dest)
                target.chmod(0o700 if rel.as_posix()=="bin/node" else 0o600)
                inventory.append({"path":rel.as_posix(),"bytes":target.stat().st_size,"sha256":digest(target)})
    node=node_root/"bin/node"
    need(node.is_file() and (node_root/"include/node/node.h").is_file() and
         (node_root/"include/node/common.gypi").is_file() and not (node_root/"lib").exists(),"minimal Node subset incomplete")
    if not key:
        need(digest(node)=="33a44002e9325102d5c6b62ded489d780fa5de598991538bc3c83187718ce48f","accepted Node binary differs")
    write("minimal-node-inventory.json",{"version":node_version,"archive_sha256":digest(node_archive),
          "signed_replacement":False,"prior_signature_qualification":True,"files":sorted(inventory,key=lambda x:x["path"]),"bundled_npm_extracted":False})
    RESULT["stages"]["minimal-node"]={"status":"PASS","version":node_version,"node_sha256":digest(node),
          "signed_replacement":False,"prior_signature_qualification":True,"bundled_npm_present":False}
    def verify_build_receipts(log,err,trees):
        # A command echo contains the JS probe's string literal. Only a
        # complete output line can establish that the probe actually ran.
        lines=log.splitlines()
        expected=["LOCKED_RELEASE_TREE PASS "+label+" "+" ".join(map(str,trees[label]))
                  for label in ("manager-full","manager-production","webui-full")]
        observed=[line for line in lines if line.startswith("LOCKED_RELEASE_TREE PASS ")]
        need(observed==expected,"release tree receipt differs")
        native=["LOCKED_RELEASE_NATIVE PASS "+target+" "+pkg
                for target in ("nni_manager",".locked-production") for pkg in ("cpu-features","ssh2")]
        need([line for line in lines if line.startswith("LOCKED_RELEASE_NATIVE PASS ")]==native,"release native receipts differ")
        for marker,count in (("LOCKED_RELEASE_COMPILER PASS",2),("LOCKED_RELEASE_NATIVE_LOAD PASS",2),
                             ("LOCKED_RELEASE_SASS PASS",1),("Compiled successfully.",1),
                             ("LOCKED_RELEASE_BUILD_TS PASS",1),("LOCKED_INSTALLER_REIFY PASS",3),
                             ("POST_REIFY_TREE_TRANSITION PASS",3)):
            need(lines.count(marker)==count,"release marker count differs: "+marker)
        need("FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE" not in err and "FULL_NPM_CLI_FORBIDDEN_IN_LOCKED_RELEASE" not in log,"forbidden npm fallback")
        need(err.count("gyp info using node-gyp@13.2.0")==4 and err.count("gyp info ok")==4,"native tool completion receipts differ")
        return {"trees":observed,"native":native,"compiler":2,"native_load":2,"sass":1,"build_ts":1}
    def bootstrap():
        graph=SCRATCH/"installer-input"
        graph.mkdir()
        for n,h in (("package.json","c8114f86dccf1c12a0d5a146363e7fff90740a174cdd1ef6e702d657852cd477"),
                    ("package-lock.json","4d17149b987c88f4524b6493ac2ed33a063f0451fa48c5aaf3e9edaa05fe1b73")):
            raw=(INPUTS/n).read_bytes()
            need(sha(raw)==h,"exact installer graph differs")
            (graph/n).write_bytes(raw)
        lock=load(graph/"package-lock.json")
        pkgs=lock["packages"]
        need(lock["lockfileVersion"]==3 and len(pkgs)==114 and
             not any(v.get("hasInstallScript") or v.get("link") or v.get("inBundle") for v in pkgs.values()),"installer lifecycle/link/bundle boundary differs")
        # Fresh audit target files are exact published bytes. The old npm
        # controls are sealed R2 evidence, not executed again.
        for label,files in (("manager",mgr),("webui",web)):
            target=SCRATCH/(label+"-audit")
            target.mkdir()
            for n,raw in files.items():
                (target/n).write_bytes(raw)
        requests={}
        for loc,v in pkgs.items():
            if not loc:
                continue
            u=urlsplit(v["resolved"])
            need(u.scheme=="https" and u.netloc=="registry.npmjs.org" and not u.query and not u.fragment and u.path.endswith(".tgz"),"nonregistry installer tarball")
            h=base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex()
            need(re.fullmatch(r"[a-f0-9]{128}",h),"invalid installer SRI")
            requests.setdefault(h,v["resolved"])
        need(len(requests)==112,"installer acquisition membership differs")
        archives={}
        with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
            jobs={pool.submit(acquire,url,h,"sha512",SCRATCH/"installer-tarballs"/h,64*1024*1024):h for h,url in requests.items()}
            try:
                for future in concurrent.futures.as_completed(jobs):
                    archives[jobs[future]]=future.result()
            except BaseException:
                for future in jobs:
                    future.cancel()
                raise
        proposed=SCRATCH/"direct-bootstrap"
        proposed.mkdir()
        for n in PINS:
            shutil.copyfile(graph/n,proposed/n)
        # Exact node_modules paths, ordinary archive files/directories only.
        # Reject nested bundled trees, links, special files, traversal,
        # duplicates and package overlays. Do not run any package code.
        def checked_loc(loc):
            parts=PurePosixPath(loc).parts
            need(parts and parts[0]=="node_modules" and ".." not in parts and not PurePosixPath(loc).is_absolute() and
                 all(p not in ("",".","..") for p in parts) and "/".join(parts)==loc,"unsafe installer package path")
            return proposed/loc
        for loc in sorted((k for k in pkgs if k),key=lambda k:(k.count("/"),k)):
            v=pkgs[loc]
            dst=checked_loc(loc)
            need(not dst.exists(),"package overlay: "+loc)
            dst.mkdir(parents=True)
            h=base64.b64decode(v["integrity"].removeprefix("sha512-"),validate=True).hex()
            with tarfile.open(archives[h],"r:gz") as t:
                members=t.getmembers()
                need(0<len(members)<=50000 and sum(m.size for m in members)<=256*1024*1024,"tool tarball bounds exceeded")
                roots={PurePosixPath(m.name).parts[0] for m in members if PurePosixPath(m.name).parts}
                need(len(roots)==1,"tool tarball root differs")
                seen=set()
                for m in members:
                    q=PurePosixPath(m.name)
                    need(q.parts and not q.is_absolute() and ".." not in q.parts and "\\" not in m.name and
                         (m.isfile() or m.isdir()) and m.name not in seen,"unsafe tool tarball member: "+m.name)
                    seen.add(m.name)
                npmignores={PurePosixPath(m.name).as_posix() for m in members if m.isfile() and PurePosixPath(m.name).name==".npmignore"}
                mapped=set()
                for m in members:
                    q=PurePosixPath(*PurePosixPath(m.name).parts[1:])
                    if not q.parts:
                        need(m.isdir(),"invalid root entry")
                        continue
                    need("node_modules" not in q.parts,"bundled subtree not admitted: "+loc)
                    if m.isfile() and q.name==".gitignore":
                        q=q.with_name(".npmignore")
                        if next(iter(roots))+"/"+q.as_posix() in npmignores:
                            continue
                    need(q.as_posix() not in mapped,"mapped duplicate: "+loc+"/"+q.as_posix())
                    mapped.add(q.as_posix())
                    f=dst/q
                    if m.isdir():
                        f.mkdir(parents=True,exist_ok=True)
                    else:
                        f.parent.mkdir(parents=True,exist_ok=True)
                        with t.extractfile(m) as source,f.open("xb") as target:
                            shutil.copyfileobj(source,target)
                        # No setuid/setgid or ownership restoration.
                        # The controller and control inherit umask 077.
                        f.chmod(0o600|(m.mode&0o100))
            manifest=load(dst/"package.json")
            need(manifest["version"]==v["version"] and manifest["name"]==loc.rsplit("node_modules/",1)[-1],"tool package identity differs: "+loc)
        # Reproduce only declared package bin symlinks; no bin code runs.
        binlinks=[]
        for loc in sorted(k for k in pkgs if k):
            v=pkgs[loc]
            dst=checked_loc(loc)
            for name,rel in (v.get("bin") or {}).items():
                q=PurePosixPath(rel)
                need(PurePosixPath(name).name==name and name not in ("",".","..") and not q.is_absolute() and ".." not in q.parts,"unsafe bin declaration")
                target=dst/q
                need(target.is_file() and target.resolve().is_relative_to(dst.resolve()),"missing bin target")
                modules=dst.parent.parent if dst.parent.name.startswith("@") else dst.parent
                bindir=modules/".bin"
                bindir.mkdir(exist_ok=True)
                link=bindir/name
                reltarget=os.path.relpath(target,bindir)
                if link.is_symlink():
                    need(os.readlink(link)==reltarget,"bin collision")
                else:
                    need(not link.exists(),"bin collision")
                    link.symlink_to(reltarget)
                target.chmod((target.stat().st_mode&0o700)|0o100)
                binlinks.append(str(link.relative_to(proposed)))
        write("direct-bootstrap-bin-links.json",sorted(set(binlinks)))
        # Execute the accepted tree only in a fresh network-unshared sandbox.
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for q in ("/bin","/lib","/lib64","/sbin"):
            if Path(q).exists():
                base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
               "--ro-bind",str(node_root),"/toolchain","--setenv","HOME","/home/runner",
               "--setenv","PATH","/toolchain/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8"]
        _,out=command("minimal-node-version",base+["--chdir","/tmp","/toolchain/bin/node","--version"],SCRATCH,env,seconds=30)
        need(out.read_text().strip()==node_version,"minimal Node version differs")
        def fingerprint(root):
            records={}
            def visit(directory):
                for child in sorted(directory.iterdir()):
                    rel=child.relative_to(root).as_posix()
                    if rel=="node_modules/.package-lock.json":
                        continue
                    if child.is_symlink():
                        need(child.resolve(strict=True).is_relative_to(root),"escaping or dangling bin")
                        records[rel]=["link",os.readlink(child)]
                    elif child.is_dir():
                        records[rel]=["dir"]
                        visit(child)
                    elif child.is_file():
                        records[rel]=["file",digest(child),child.stat().st_mode&0o111]
                    else:
                        raise RuntimeError("unexpected installed file type")
            visit(root/"node_modules")
            return records
        a=fingerprint(proposed)
        h=sha(json.dumps(a,sort_keys=True).encode())
        need(len(a)==2868 and h==prior_eq["control_sha256"],"R2 accepted bootstrap fingerprint differs")
        need(all((proposed/n).read_bytes()==(graph/n).read_bytes() for n in PINS),"installer inputs changed")
        write("bootstrap-tree-equivalence.json",{"entries":len(a),"sha256":h,"accepted_R2_sha256":prior_eq["control_sha256"],
              "new_npm_control_executed":False})
        RESULT["stages"]["direct-bootstrap-tree"]={"status":"PASS","entries":len(a),"packages":113,"full_npm_cli_used_for_candidate":False}
        # Exact previously audited/accepted code bytes are the bootstrap
        # trust anchor. Its first execution is confined; fresh direct audits
        # must pass before any application installation or build.
        fetcher=proposed/"node_modules/pacote/lib/fetcher.js"
        need(blob(fetcher.read_bytes())=="20c0d67548a7d2d8b1614289c8917ba864f15bb7","Pacote original differs")
        patched=(INPUTS/"pacote-fetcher.js").read_bytes()
        need(sha(patched)=="011b18b367fcdb77183ef23758a9b602cb824651d43f01fcbc887e17131cd44b","Pacote adapter differs")
        fetcher.write_bytes(patched)
        js=r"""const assert=require('node:assert/strict');
const fs=require('node:fs');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
(async()=>{
 for(const root of ['/manager','/webui']){
  const lock=JSON.parse(fs.readFileSync(root+'/package-lock.json','utf8'));
  const tree=await new Arborist({path:root,offline:true,ignoreScripts:true,strictPeerDeps:true,cache:'/tmp/cache'}).loadVirtual();
  const actual=new Map([...tree.inventory.values()].map(n=>[n.location,n.version]));
  assert.equal(actual.size,Object.keys(lock.packages).length);
  for(const [loc,pkg] of Object.entries(lock.packages))assert.equal(actual.get(loc),pkg.version,loc);
  console.log('DIRECT_BOOTSTRAP_VIRTUAL PASS '+root+' '+actual.size);
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
"""
        probe=SCRATCH/"bootstrap-probe.cjs"
        probe.write_text(js)
        (E/"bootstrap-probe.cjs").write_text(js)
        _,out=command("direct-bootstrap-probe",base+["--ro-bind",str(proposed),"/installer",
               "--ro-bind",str(SCRATCH/"manager-audit"),"/manager","--ro-bind",str(SCRATCH/"webui-audit"),"/webui",
               "--ro-bind",str(probe),"/probe.cjs","--chdir","/tmp","/toolchain/bin/node","/probe.cjs"],
               SCRATCH,env,seconds=90)
        need(out.read_text().count("DIRECT_BOOTSTRAP_VIRTUAL PASS ")==2,"bootstrap virtual load markers differ")
        # Direct audit qualification is independent of the bootstrap stage.
        # Preserve its success even if registry parity cannot be established.
        def direct_audit():
            import http.client, http.server, socket, socketserver, threading, urllib.parse
            baseline=SCRATCH/"manager-baseline"
            baseline.mkdir()
            base_sha="0366684888961b4071fdf80ebf79a4cd91a7502b"
            for n in PINS:
                (baseline/n).write_bytes(git("show",base_sha+":"+MANAGER+n))
            targets={"installer":graph,"manager":SCRATCH/"manager-audit","webui":SCRATCH/"webui-audit","baseline":baseline}
            need(set(historical_reports)=={label+"-"+scope for label in targets for scope in ("production","full")},"audit projection scope differs")
            # No candidate external network access. The only bridge is a
            # fixed Unix socket to an HTTPS registry relay outside bwrap.
            # Allow the public advisory POST and package metadata GET only.
            bridge=SCRATCH/"registry-bridge"
            bridge.mkdir()
            fd=os.open(bridge,os.O_RDONLY|os.O_DIRECTORY)
            sockpath="/proc/self/fd/"+str(fd)+"/registry.sock"
            traffic=[]
            lock_traffic=threading.Lock()
            endpoint="/-/npm/v1/security/advisories/bulk"
            class RegistryHandler(http.server.BaseHTTPRequestHandler):
                protocol_version="HTTP/1.0"
                def log_message(self,*args):
                    pass
                def do_POST(self):
                    self.forward()
                def do_GET(self):
                    self.forward()
                def forward(self):
                    status=502
                    try:
                        decoded=urllib.parse.unquote(self.path)
                        if self.command=="POST":
                            need(self.path==endpoint,"registry POST denied")
                            size=int(self.headers.get("Content-Length","0"))
                            need(0<size<=8*1024*1024,"registry request size differs")
                            body=self.rfile.read(size)
                            need(len(body)==size,"truncated request")
                        else:
                            need(re.fullmatch(r"/(?:@[a-zA-Z0-9._-]+/)?[a-zA-Z0-9._-]+",decoded) and
                                 all(x not in (".","..") for x in decoded.split("/")) and
                                 not any(x in self.path for x in ("?","#","\\","//")),"registry metadata GET denied")
                            body=None
                        headers={k:self.headers[k] for k in ("Accept","Content-Type","Content-Encoding") if self.headers.get(k)}
                        request=urllib.request.Request("https://registry.npmjs.org"+self.path,data=body,
                            headers=headers,method=self.command)
                        try:
                            response=opener.open(request,timeout=40)
                        except urllib.error.HTTPError as ex:
                            response=ex
                        with response:
                            status=response.code
                            payload=response.read(64*1024*1024+1)
                            need(len(payload)<=64*1024*1024,"registry response too large")
                            self.send_response(status)
                            for key in ("Content-Type","Content-Encoding"):
                                if response.headers.get(key):
                                    self.send_header(key,response.headers[key])
                            self.send_header("Content-Length",str(len(payload)))
                            self.end_headers()
                            self.wfile.write(payload)
                        with lock_traffic:
                            traffic.append({"method":self.command,"path":self.path,"status":status,
                                "response_sha256":sha(payload),"request_sha256":sha(body) if body is not None else None})
                    except Exception as exc:
                        with lock_traffic:
                            traffic.append({"method":self.command,"path":self.path,"status":502,"error":str(exc)})
                        try:
                            self.send_error(502)
                        except OSError:
                            pass
            class RegistryServer(socketserver.ThreadingUnixStreamServer):
                daemon_threads=True
            # Inside the network-unshared namespace the listener is loopback
            # only. It simply relays HTTP to the fixed Unix socket.
            relay=r'''import http.client,http.server,socket,subprocess,sys,threading
class UnixHTTP(http.client.HTTPConnection):
    def connect(self):
        self.sock=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM)
        self.sock.settimeout(45)
        self.sock.connect('/bridge/registry.sock')
class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_GET(self): self.forward()
    def do_POST(self): self.forward()
    def forward(self):
        conn=UnixHTTP('registry',timeout=50)
        try:
            n=int(self.headers.get('Content-Length','0'))
            if not 0<=n<=8*1024*1024: raise ValueError('invalid length')
            body=self.rfile.read(n) if n else None
            headers={k:self.headers[k] for k in ('Accept','Content-Type','Content-Encoding') if self.headers.get(k)}
            conn.request(self.command,self.path,body=body,headers=headers)
            res=conn.getresponse()
            data=res.read(64*1024*1024+1)
            if len(data)>64*1024*1024: raise ValueError('response too large')
            self.send_response(res.status)
            for k in ('Content-Type','Content-Encoding'):
                if res.getheader(k): self.send_header(k,res.getheader(k))
            self.send_header('Content-Length',str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except Exception:
            self.send_error(502)
        finally:
            conn.close()
assert {n for _,n in socket.if_nameindex()}=={'lo'}
with http.server.ThreadingHTTPServer(('127.0.0.1',18765),Handler) as server:
    t=threading.Thread(target=server.serve_forever,daemon=True)
    t.start()
    try:
        rc=subprocess.run(['/toolchain/bin/node','/audit.cjs',sys.argv[1]],check=False,timeout=240).returncode
    finally:
        server.shutdown()
        t.join(timeout=5)
sys.exit(rc)
'''
            auditjs=r"""const assert=require('node:assert/strict');
const Arborist=require('/installer/node_modules/@npmcli/arborist');
const fs=require('node:fs');
(async()=>{
 const scope=process.argv[2];assert.ok(['production','full'].includes(scope));
 const lock=JSON.parse(fs.readFileSync('/graph/package-lock.json','utf8'));
 const arb=new Arborist({path:'/graph',registry:'http://127.0.0.1:18765/',auditRegistry:'http://127.0.0.1:18765/',
  cache:'/tmp/audit-cache',audit:true,offline:false,packageLock:true,ignoreScripts:true,fix:false,
  workspacesEnabled:true,workspaces:[],omit:scope==='production'?['dev']:[],
  fetchRetries:0,fetchTimeout:45000,allowGit:'none',allowFile:'none',allowDirectory:'none'});
 const report=await arb.audit({fix:false});
 assert.ok(report&&!report.error&&report.report&&typeof report.report==='object'&&!Array.isArray(report.report),'missing real advisory response');
 assert.equal(report.tree.inventory.size,Object.keys(lock.packages).length,'virtual lock inventory differs');
 const data=report.toJSON();
 assert.equal(data.metadata.vulnerabilities.total,Object.keys(data.vulnerabilities).length);
 console.log(JSON.stringify({report:data,bulk:report.prepareBulkData(),registryResponse:report.report}));
})().catch(e=>{console.error(e);process.exitCode=1;});
"""
            relayfile=SCRATCH/"registry-relay.py"
            auditfile=SCRATCH/"direct-audit.cjs"
            relayfile.write_text(relay)
            compile(relay,str(relayfile),"exec")
            auditfile.write_text(auditjs)
            (E/"registry-relay.py").write_text(relay)
            (E/"direct-audit.cjs").write_text(auditjs)
            comparisons={}
            def normalized(obj):
                return {"counts":obj["metadata"]["vulnerabilities"],
                   "packages":{name:{"severity":v["severity"],"nodes":sorted(v["nodes"]),
                       "via":sorted(str(x["source"]) if isinstance(x,dict) else "meta:"+x for x in v["via"])}
                   for name,v in obj["vulnerabilities"].items()}}
            try:
                with RegistryServer(sockpath,RegistryHandler) as server:
                    thread=threading.Thread(target=server.serve_forever,daemon=True)
                    thread.start()
                    try:
                        for label,target in targets.items():
                            hashes={n:digest(target/n) for n in PINS}
                            for scope in ("production","full"):
                                k=label+"-"+scope
                                before_requests=len(traffic)
                                _,out=command(k+"-direct-audit",base+["--ro-bind",str(proposed),"/installer",
                                    "--ro-bind",str(target),"/graph","--ro-bind",str(bridge),"/bridge",
                                    "--ro-bind",str(relayfile),"/relay.py","--ro-bind",str(auditfile),"/audit.cjs",
                                    "--chdir","/tmp","/usr/bin/python3","-I","-B","/relay.py",scope],
                                    SCRATCH,env,seconds=270)
                                obj=load(out)
                                calls=traffic[before_requests:]
                                need(sum(x["method"]=="POST" and x["path"]==endpoint and x["status"]==200 for x in calls)==1 and
                                     not any(x["status"]>=400 for x in calls),"direct audit registry receipt differs")
                                need(isinstance(obj["bulk"],dict) and obj["bulk"],"empty direct audit inventory")
                                aa=normalized(obj["report"])
                                historical_report=historical_reports[k]
                                bb=historical_report["normalized"]
                                canon=lambda p:{name:sorted(set(versions)) for name,versions in p.items()}
                                need(canon(obj["bulk"])==canon(historical_report["bulk"]),"exact audit inventory differs: "+k)
                                def direct_ids(v):
                                    return {x for p in v["packages"].values() for x in p["via"] if not x.startswith("meta:")}
                                if label=="baseline":
                                    passed=aa["counts"]["total"]>0 and bool(direct_ids(aa)&direct_ids(bb))
                                else:
                                    passed=not aa["packages"] and all(c==0 for c in aa["counts"].values())
                                comparisons[k]={"fresh":aa,"historical_R3":bb,"pass":passed,
                                    "historical_equal":aa==bb,"registry_requests":len(calls),"inventory_equal":True}
                                write("direct-audit-comparison.json",comparisons)
                            need(hashes=={n:digest(target/n) for n in PINS},"direct audit altered lock")
                    finally:
                        server.shutdown()
                        thread.join(timeout=5)
            finally:
                os.close(fd)
                write("direct-audit-registry-traffic.json",traffic)
            need(len(comparisons)==8 and all(v["pass"] for v in comparisons.values()),"fresh direct audit or positive control gate failed")
            return {"status":"PASS","reports":8,"positive_baseline_scopes":2,"zero_candidate_scopes":6,
                    "full_npm_cli_used_for_candidate_audit":False,"network_namespace_preserved":True,
                    "scope":"fresh direct audit, exact R3 projected inventory and historical positive controls; no fresh npm comparison"}
        attempt("direct-arborist-audit",direct_audit)
        RESULT["stages"]["independent-bootstrap"]={"status":"PASS","packages":113,"tree_entries":len(a),
              "candidate_full_npm_cli_used":False,"virtual_graphs":2,"scope":"direct bootstrap and virtual lock loading"}
        need(RESULT["stages"]["direct-arborist-audit"]["status"]=="PASS","fresh direct audit blocks build")
        return proposed


    p=bootstrap()
    script=INPUTS/"install.cjs"
    # Cold acquisition directly from the locked registry URLs. The graph
    # excludes only the exact accepted platform omissions/bundled entries.
    content=SCRATCH/"application-content"
    content.mkdir()
    requests={}
    expected_omissions=set(policy["webui_optional_omissions"])
    for graph,files in (("manager",mgr),("webui",web)):
        for loc,v in json.loads(files["package-lock.json"])["packages"].items():
            if not loc or v.get("inBundle") or (graph=="webui" and loc in expected_omissions):
                continue
            u=urlsplit(v.get("resolved",""))
            need(u.scheme=="https" and u.netloc=="registry.npmjs.org" and not u.query and not u.fragment and u.path.endswith(".tgz"),"nonregistry application tarball")
            choices=[base64.b64decode(x.removeprefix("sha512-"),validate=True).hex() for x in v["integrity"].split() if x.startswith("sha512-")]
            need(len(choices)==1 and re.fullmatch(r"[a-f0-9]{128}",choices[0]),"application SHA512 differs")
            h=choices[0]
            rel=Path("sha512",h[:2],h[2:4],h[4:]).as_posix()
            requests.setdefault(rel,(h,v["resolved"]))
    need(set(requests)==set(policy["application_cache"]) and len(requests)==1503,"application cache membership differs")
    verified={}
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        jobs={pool.submit(acquire,url,h,"sha512",content/rel,64*1024*1024):rel for rel,(h,url) in requests.items()}
        try:
            for future in concurrent.futures.as_completed(jobs):
                rel=jobs[future]
                q=future.result()
                verified[rel]={"algorithm":"sha512","digest":requests[rel][0],"bytes":q.stat().st_size}
        except BaseException:
            for future in jobs:
                future.cancel()
            raise
    need(verified==policy["application_cache"],"application cache identity differs")
    write("application-cache-integrity.json",verified)
    RESULT["stages"]["cold-cache"]={"status":"PASS","application_tarballs":len(verified),"installer_tarballs":112}
    def release_packaging():
        need(shutil.disk_usage(ROOT).free>=5*1024**3,"less than 5 GiB free before release build")
        checkout=REPO
        need(not any((checkout/q).exists() for q in ("nni_node",".locked-production","ts/nni_manager/node_modules","ts/nni_manager/dist","ts/webui/node_modules","ts/webui/build")),"release source must be clean")
        buildvenv=runner/"build-python"
        command("release-build-venv",["/usr/bin/python3","-m","venv",buildvenv],runner,env,seconds=180)
        command("release-build-pip-bootstrap",[buildvenv/"bin/python","-I","-B",checkout/"modernization/environment/bootstrap_pip.py"],runner,env,seconds=420)
        command("release-build-python-deps",[buildvenv/"bin/python","-m","pip","install","--only-binary=:all:","--no-deps",
             "setuptools==84.2.1","wheel==0.48.0","packaging==26.4","requests==2.34.2","certifi==2026.11.20",
             "charset-normalizer==3.5.3","idna==3.22","urllib3==2.8.1"],runner,env,seconds=300)
        command("release-build-pip-check",[buildvenv/"bin/python","-m","pip","check"],runner,env)
        command("release-build-pip-freeze",[buildvenv/"bin/python","-m","pip","freeze"],runner,env)
        out=runner/"release-out"
        out.mkdir()
        # Release inputs are written after fresh manager control installs.
        (out/"passwd").write_text("root:x:0:0:root:/root:/bin/sh\nrunner:x:"+str(os.getuid())+":"+str(os.getgid())+":runner:/home/runner:/bin/sh\n")
        (out/"group").write_text("root:x:0:\nrunner:x:"+str(os.getgid())+":\n")
        cache=runner/"release-cache"
        (cache/"_cacache/content-v2").mkdir(parents=True)
        bwrap=shutil.which("bwrap",path="/usr/bin:/bin")
        need(bwrap,"bubblewrap missing")
        base=[bwrap,"--unshare-all","--die-with-parent","--new-session","--clearenv","--ro-bind","/usr","/usr"]
        for q in ("/bin","/lib","/lib64","/sbin"):
            if Path(q).exists():
                base+=(["--symlink",os.readlink(q),q] if Path(q).is_symlink() else ["--ro-bind",q,q])
        base+=["--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/home","--dir","/home/runner",
            "--dir","/etc","--ro-bind",str(out/"passwd"),"/etc/passwd","--ro-bind",str(out/"group"),"/etc/group",
            "--dir","/etc/alternatives","--ro-bind",str(node_root),"/toolchain","--ro-bind",str(p),"/installer",
            "--ro-bind",str(script),"/install.cjs","--bind",str(checkout),"/source","--bind",str(out),"/out",
            "--bind",str(cache),"/cache","--ro-bind",str(content),"/cache/_cacache/content-v2",
            "--ro-bind",str(buildvenv),"/venv","--chdir","/source","--setenv","HOME","/home/runner",
            "--setenv","TMPDIR","/tmp","--setenv","PATH","/out/bin:/usr/bin:/bin","--setenv","LANG","C.UTF-8",
            "--setenv","NNI_RELEASE",release,"--setenv","NNI_LOCKED_RELEASE","1",
            "--setenv","CI","true","--setenv","BROWSERSLIST_IGNORE_OLD_DATA","1","--setenv","PYTHONDONTWRITEBYTECODE","1"]
        compilers={}
        for name,var in (("gcc","CC"),("g++","CXX")):
            real=(Path("/usr/bin")/name).resolve(strict=True)
            need(real.is_relative_to(Path("/usr/bin")) and real.is_file() and os.access(real,os.X_OK),"compiler unavailable")
            compilers[name]={"path":str(real),"sha256":digest(real)}
            base+=["--setenv",var,str(real)]
        for alias,name in (("cc","gcc"),("c++","g++")):
            q=Path("/usr/bin")/alias
            if q.is_symlink() and os.path.abspath(q.parent/os.readlink(q))=="/etc/alternatives/"+alias:
                base+=["--symlink",compilers[name]["path"],"/etc/alternatives/"+alias]
        write("release-compilers.json",compilers)
        release_trees=dict(accepted_trees)
        write("release-tree-pins.json",release_trees)
        (out/"release-inputs.json").write_text(json.dumps({"trees":release_trees,"manager":{n:sha(v) for n,v in mgr.items()},
             "webui":{n:sha(v) for n,v in web.items()},"node_sha256":digest(node),"release":release}))
        # The prototype creates failing npm/npx PATH shims; these guard
        # accidental use, not malicious code with an absolute CLI path.
        command("release-build-ts",base+["/venv/bin/python","setup.py","build_ts"],checkout,env,seconds=4800)
        log=(E/"release-build-ts.stdout").read_text()
        build_receipts=verify_build_receipts(log,(E/"release-build-ts.stderr").read_text(),release_trees)
        write("release-build-receipts.json",build_receipts)
        RESULT["stages"]["locked-build-ts"]={"status":"PASS","three_exact_trees":True,"native_builds":4,
            "native_loads":2,"manager_webui_compiled":True,"actual_entrypoint":True,"stage_verified":False}
        stage=checkout/"nni_node"
        need(stage.is_dir() and not stage.is_symlink(),"release stage missing")
        for target,files in ((checkout/MANAGER,mgr),(checkout/"ts/webui",web)):
            need(all((target/n).read_bytes()==raw for n,raw in files.items()),"source application lock changed")
        for path,h in policy["source_sha256"].items():
            need(digest(checkout/path)==h,"source modified during build")
        lock=json.loads(mgr["package-lock.json"])
        staged_lock=load(stage/"package-lock.json")
        staged_lock["version"]=lock["version"]
        staged_lock["packages"][""]["version"]=lock["packages"][""]["version"]
        need(staged_lock==lock,"staged lock changed beyond root release version")
        staged_manifest=load(stage/"package.json")
        staged_manifest["version"]=json.loads(mgr["package.json"])["version"]
        need(staged_manifest==json.loads(mgr["package.json"]),"staged manifest changed beyond release version")
        checked=0
        for loc,v in lock["packages"].items():
            if not loc: continue
            q=stage/loc/"package.json"
            if v.get("dev"):
                need(not q.exists(),"development package in release stage")
            else:
                need(q.is_file() and load(q)["version"]==v["version"],"production version differs")
                checked+=1
        need(checked==193,"production count differs")
        static=stage/"static"
        inventory=[{"path":q.relative_to(static).as_posix(),"sha256":digest(q),"bytes":q.stat().st_size} for q in sorted(static.rglob("*")) if q.is_file() and not q.is_symlink()]
        need(len(inventory)==84,"WebUI output count differs")
        sw=(static/"service-worker.js").read_text()
        large=[x["path"] for x in inventory if x["path"].startswith("static/") and x["path"].endswith(".js") and x["bytes"]>2*1024*1024]
        need(large and all(x in sw for x in large) and "index.html" in sw,"WebUI precache differs")
        write("release-webui-inventory.json",inventory)
        RESULT["stages"]["locked-build-ts"]["stage_verified"]=True
        return {"status":"PASS","actual_build_ts":True,"production_versions":193,"webui_files":84,
                "three_exact_trees":True,"full_npm_cli_invoked_by_prototype":False}

    if not args.prepare_only:
        RESULT["stages"]["locked-release"]=release_packaging()
        if not args.qualification:
            identity=packaging["seal_stage"](REPO,release)
            write("locked-stage-receipt.json",identity)
            RESULT["stages"]["locked-stage-sealed"]={"status":"PASS",**identity}
    RESULT["status"]="PASS"
except Exception as exc:
    RESULT["errors"].append(str(exc))
    print("INCOMPLETE:",str(exc),flush=True)
finally:
    write("acquisition-recovery.json",{"max_attempts":6,"workers":6,"events":acquisition_events})
    write("summary.json",RESULT)
raise SystemExit(0 if RESULT["status"]=="PASS" else 1)
